import 'dart:async';

import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/features/auth/domain/auth_session.dart';
import 'package:chronoshifts/features/auth/domain/auth_user.dart';
import 'package:chronoshifts/features/auth/domain/repositories/auth_repository.dart';
import 'package:chronoshifts/features/auth/domain/repositories/guest_claim_decision_store.dart';
import 'package:chronoshifts/features/auth/domain/repositories/guest_data_claim_repository.dart';
import 'package:chronoshifts/features/auth/domain/repositories/local_account_data_repository.dart';
import 'package:chronoshifts/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:chronoshifts/features/sync/application/auto_sync_coordinator.dart';
import 'package:chronoshifts/features/sync/data/project_sync_service.dart';
import 'package:chronoshifts/features/sync/domain/sync_remote.dart';
import 'package:chronoshifts/features/sync/domain/sync_write_notifier.dart';
import 'package:chronoshifts/features/sync/presentation/sync_cubit.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

const _userA = AppAuthUser(id: 'user-a', email: 'a@example.com');
const _userB = AppAuthUser(id: 'user-b', email: 'b@example.com');

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this.session);
  AppAuthSession session;
  AppAuthSession? refreshResult;
  final changes = StreamController<AppAuthSession>.broadcast();

  @override
  AppAuthSession get currentSession => session;

  @override
  Future<AppAuthSession> restoreSession() async => session;

  @override
  Future<AppAuthSession> refreshSession() async => refreshResult ?? session;

  @override
  Future<AuthSignInOutcome> signInWithGoogle() async =>
      AuthSignInOutcome.success;

  @override
  Future<void> signOut() async {
    session = const AppAuthSession.signedOut();
    changes.add(session);
  }

  /// สถานะซิงก์ตอนที่ server ถูกสั่งลบบัญชี
  final syncStatusAtDelete = <SyncStatus>[];
  SyncStatus Function()? readSyncStatus;

  @override
  Future<void> deleteAccount() async {
    syncStatusAtDelete.add(readSyncStatus!());
    session = const AppAuthSession.revoked();
    changes.add(session);
  }

  @override
  Stream<AppAuthSession> watchSession() => changes.stream;

  void emit(AppAuthSession next) {
    session = next;
    changes.add(next);
  }

  Future<void> close() => changes.close();
}

class _FakeSyncRemote implements SyncRemote {
  int calls = 0;

  @override
  Future<List<SyncPushOutcome>> push(
    SyncTable table,
    List<SyncProject> rows,
  ) async {
    calls++;
    return rows.map((row) => SyncPushOutcome.accepted(row.id)).toList();
  }

  @override
  Future<SyncPullPage> pullSince(SyncTable table, DateTime? cursor) async {
    calls++;
    return const SyncPullPage(projects: [], hasMore: false);
  }
}

class _NoGuestData implements GuestDataClaimRepository {
  @override
  Future<void> claimAll(String userId) async {}

  @override
  Future<GuestDataSummary> inspectGuestData() async => const GuestDataSummary(
    projects: 0,
    tasks: 0,
    events: 0,
    subscriptions: 0,
  );
}

class _LocalData implements LocalAccountDataRepository {
  final deleted = <String>[];

  @override
  Future<void> deleteAllOf(String userId) async => deleted.add(userId);
}

class _Decisions implements GuestClaimDecisionStore {
  @override
  Future<String?> readDeclinedFingerprint(String userId) async => null;

  @override
  Future<void> saveDeclinedFingerprint(
    String userId,
    String fingerprint,
  ) async {}
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  late ActiveOwner owner;
  late _FakeAuthRepository repository;
  late AuthCubit auth;
  late SyncWriteNotifier writes;
  late SyncCubit sync;
  late AutoSyncCoordinator coordinator;
  late int calls;
  late _LocalData localData;
  Completer<ProjectSyncResult>? blocker;

  Future<void> build(AppAuthSession initial) async {
    owner = ActiveOwner();
    repository = _FakeAuthRepository(initial);
    localData = _LocalData();
    auth = AuthCubit(
      repository,
      owner,
      _NoGuestData(),
      _Decisions(),
      localAccountData: localData,
      waitForSyncIdle: () => sync.whenIdle(),
    );
    repository.readSyncStatus = () => sync.state.status;
    await auth.initialize();
    writes = SyncWriteNotifier();
    calls = 0;
    sync = SyncCubit.forTest(() async {
      calls++;
      final pending = blocker;
      if (pending != null) return pending.future;
      return const ProjectSyncResult(rejected: 0, skippedOwner: 0);
    });
    coordinator = AutoSyncCoordinator(
      auth,
      owner,
      sync,
      writes,
    );
    addTearDown(() async {
      await coordinator.close();
      await sync.close();
      await writes.close();
      await auth.close();
      await repository.close();
      await owner.close();
    });
  }

  test('cached session waits for refresh before startup auto-sync', () async {
    await build(const AppAuthSession.authenticated(_userA));
    repository.refreshResult = const AppAuthSession.offline(_userA);

    coordinator.start(syncCurrentSession: false);
    expect(calls, 0);

    await auth.refreshSession();
    await _flush();

    expect(calls, 0);
    expect(auth.state.sessionStatus, AppAuthSessionStatus.offline);
    expect(sync.state.status, SyncStatus.idle);
  });

  test(
    'startup trigger reaches a fake SyncRemote through the sync service',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      final serviceOwner = ActiveOwner('user-a');
      final remote = _FakeSyncRemote();
      final serviceSync = SyncCubit(
        ProjectSyncService(db, serviceOwner, remote),
      );
      final serviceWrites = SyncWriteNotifier();
      final serviceRepository = _FakeAuthRepository(
        const AppAuthSession.authenticated(_userA),
      );
      final serviceAuth = AuthCubit(
        serviceRepository,
        serviceOwner,
        _NoGuestData(),
        _Decisions(),
      );
      await serviceAuth.initialize();
      final serviceCoordinator = AutoSyncCoordinator(
        serviceAuth,
        serviceOwner,
        serviceSync,
        serviceWrites,
      );
      addTearDown(() async {
        await serviceCoordinator.close();
        await serviceSync.close();
        await serviceWrites.close();
        await serviceAuth.close();
        await serviceRepository.close();
        await serviceOwner.close();
        await db.close();
      });

      serviceCoordinator.start();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(remote.calls, greaterThan(0));
    },
  );

  test('startup syncs only after an authenticated User is resolved', () async {
    await build(const AppAuthSession.authenticated(_userA));

    coordinator.start();
    await _flush();

    expect(calls, 1);
  });

  test(
    'Guest and cached offline User do not auto-sync or report failure',
    () async {
      await build(const AppAuthSession.offline(_userA));

      coordinator
        ..start()
        ..onResume();
      writes.notify('user-a');
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(calls, 0);
      expect(sync.state.status, SyncStatus.idle);
    },
  );

  testWidgets('local writes debounce from the latest write using fake time', (
    tester,
  ) async {
    await build(const AppAuthSession.authenticated(_userA));

    coordinator.start();
    await tester.pump();
    expect(calls, 1);

    writes.notify('user-a');
    await tester.pump(const Duration(seconds: 2));
    writes.notify('user-a');
    await tester.pump(const Duration(seconds: 2));
    expect(calls, 1);

    await tester.pump(const Duration(seconds: 1));
    expect(calls, 2);
  });

  test('resume requests sync for the active authenticated User', () async {
    await build(const AppAuthSession.authenticated(_userA));
    coordinator.start();
    await _flush();
    expect(calls, 1);

    coordinator.onResume();
    await _flush();

    expect(calls, 2);
  });

  test(
    'triggers during a sync coalesce into exactly one following round',
    () async {
      await build(const AppAuthSession.authenticated(_userA));
      blocker = Completer<ProjectSyncResult>();
      coordinator.start();
      await _flush();
      expect(calls, 1);

      coordinator
        ..onResume()
        ..onResume();
      writes.notify('user-a');

      blocker!.complete(
        const ProjectSyncResult(rejected: 0, skippedOwner: 0),
      );
      blocker = null;
      await _flush();
      await _flush();

      expect(calls, 2);
    },
  );

  test('owner change cancels queued and debounced work immediately', () async {
    await build(const AppAuthSession.authenticated(_userA));
    blocker = Completer<ProjectSyncResult>();
    coordinator.start();
    await _flush();
    expect(calls, 1);

    coordinator.onResume();
    writes.notify('user-a');
    owner.setUserId('user-b');
    blocker!.complete(
      const ProjectSyncResult(rejected: 0, skippedOwner: 0),
    );
    blocker = null;
    await _flush();
    await Future<void>.delayed(const Duration(seconds: 3));

    expect(calls, 1);
  });

  test('confirmed revoke and sign-out stop future automatic sync', () async {
    await build(const AppAuthSession.authenticated(_userA));
    coordinator.start();
    await _flush();
    expect(calls, 1);

    repository.emit(const AppAuthSession.revoked());
    await _flush();
    coordinator.onResume();
    writes.notify('user-a');
    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(owner.isGuest, isTrue);
    expect(calls, 1);
  });

  test('a later authenticated owner starts one fresh sync', () async {
    await build(const AppAuthSession.authenticated(_userA));
    coordinator.start();
    await _flush();
    expect(calls, 1);

    repository.emit(const AppAuthSession.revoked());
    await _flush();
    repository.emit(const AppAuthSession.authenticated(_userB));
    await _flush();
    await _flush();

    expect(owner.userId, 'user-b');
    expect(calls, 2);
  });

  test(
    'ลบบัญชี รอซิงก์ที่วิ่งอยู่จบก่อนเรียก server และไม่มีซิงก์ใหม่หลังลบ',
    () async {
      blocker = Completer<ProjectSyncResult>();
      addTearDown(() => blocker = null);
      await build(const AppAuthSession.authenticated(_userA));
      coordinator.start();
      await _flush();
      expect(calls, 1);
      expect(sync.state.status, SyncStatus.syncing);

      final deleting = auth.deleteAccount();
      await _flush();
      // ระหว่างรอ ทริกเกอร์อื่นต้องไม่เริ่มซิงก์รอบใหม่
      writes.notify('user-a');
      coordinator.onResume();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(repository.syncStatusAtDelete, isEmpty);
      expect(calls, 1);

      blocker!.complete(const ProjectSyncResult(rejected: 0, skippedOwner: 0));
      await deleting;

      expect(repository.syncStatusAtDelete, [SyncStatus.idle]);
      expect(localData.deleted, ['user-a']);
      expect(owner.isGuest, isTrue);

      writes.notify('user-a');
      coordinator.onResume();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(calls, 1);
    },
  );
}
