import 'dart:async';

import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/features/auth/domain/auth_session.dart';
import 'package:chronoshifts/features/auth/domain/auth_user.dart';
import 'package:chronoshifts/features/auth/domain/repositories/auth_repository.dart';
import 'package:chronoshifts/features/auth/domain/repositories/guest_claim_decision_store.dart';
import 'package:chronoshifts/features/auth/domain/repositories/guest_data_claim_repository.dart';
import 'package:chronoshifts/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:chronoshifts/features/space/domain/repositories/project_repository.dart';
import 'package:chronoshifts/features/space/domain/repositories/task_repository.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/repositories/subscription_repository.dart';
import 'package:chronoshifts/features/sync/application/auto_sync_coordinator.dart';
import 'package:chronoshifts/features/sync/domain/sync_remote.dart';
import 'package:chronoshifts/features/sync/presentation/sync_cubit.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/domain/repositories/event_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _userA = AppAuthUser(id: 'user-a', email: 'a@example.com');

class _AuthRepository implements AuthRepository {
  _AuthRepository(this.session);

  AppAuthSession session;
  bool serverDeleted = false;
  final _changes = StreamController<AppAuthSession>.broadcast();

  @override
  AppAuthSession get currentSession => session;

  @override
  Future<AppAuthSession> restoreSession() async => session;

  @override
  Stream<AppAuthSession> watchSession() => _changes.stream;

  @override
  Future<AppAuthSession> refreshSession() async => session;

  @override
  Future<AuthSignInOutcome> signInWithGoogle() async =>
      AuthSignInOutcome.success;

  @override
  Future<void> signOut() async {}

  @override
  Future<void> deleteAccount() async {
    serverDeleted = true;
    session = const AppAuthSession.revoked();
    _changes.add(session);
  }

  Future<void> close() => _changes.close();
}

/// จดว่ามีการ push แถวของใครบ้าง หลังบัญชีถูกลบบน server แล้วหรือยัง
class _Remote implements SyncRemote {
  _Remote(this._auth);

  final _AuthRepository _auth;
  final pushedAfterDelete = <String>[];
  int pushes = 0;

  @override
  Future<List<SyncPushOutcome>> push(
    SyncTable table,
    List<SyncProject> rows,
  ) async {
    pushes++;
    if (_auth.serverDeleted) {
      pushedAfterDelete.addAll(rows.map((row) => row.id));
    }
    return rows.map((row) => SyncPushOutcome.accepted(row.id)).toList();
  }

  @override
  Future<SyncPullPage> pullSince(SyncTable table, DateTime? cursor) async =>
      const SyncPullPage(projects: [], hasMore: false);
}

final _day = DateTime(2026, 12, 3);

Future<void> _seed(String label, String? userId) async {
  getIt<ActiveOwner>().setUserId(userId);
  final project = await getIt<ProjectRepository>().create(
    name: '$label PROJECT',
    color: 'green',
  );
  await getIt<TaskRepository>().create(
    title: '$label TASK',
    projectId: project.id,
  );
  await getIt<EventRepository>().create(
    title: '$label EVENT',
    date: _day,
    start: const Duration(hours: 9),
    end: const Duration(hours: 10),
    kind: EventKind.online,
    projectId: project.id,
  );
  await getIt<SubscriptionRepository>().create(
    name: '$label SUB',
    category: SubCategory.other,
    billingCycle: BillingCycle.monthly,
    price: 99,
    nextBillingDate: _day,
  );
}

Future<Map<String?, int>> _rowsByOwner(AppDatabase db) async {
  final counts = <String?, int>{};
  void count(Iterable<String?> owners) {
    for (final userId in owners) {
      counts[userId] = (counts[userId] ?? 0) + 1;
    }
  }

  count((await db.select(db.projects).get()).map((row) => row.userId));
  count((await db.select(db.tasks).get()).map((row) => row.userId));
  count((await db.select(db.events).get()).map((row) => row.userId));
  count((await db.select(db.subscriptions).get()).map((row) => row.userId));
  return counts;
}

void main() {
  late _AuthRepository auth;
  late _Remote remote;
  late AppDatabase db;

  setUp(() async {
    await getIt.reset();
    SharedPreferences.setMockInitialValues({});
    auth = _AuthRepository(const AppAuthSession.authenticated(_userA));
    remote = _Remote(auth);
    db = AppDatabase(NativeDatabase.memory());
    configureDependencies(
      database: db,
      authRepository: auth,
      syncRemote: remote,
    );
  });

  tearDown(() async {
    await getIt.reset();
    await auth.close();
  });

  test(
    'ลบบัญชีผ่าน DI จริง: ลบเฉพาะแถวของ User นั้น หยุดซิงก์ แล้วกลับเป็น Guest',
    () async {
      await _seed('GUEST', null);
      await _seed('USER A', 'user-a');
      await _seed('USER B', 'user-b');
      getIt<ActiveOwner>().setUserId(null);
      // ข้อมูล Guest ถูกปฏิเสธการเชื่อมไว้แล้ว เข้าสู่ระบบจึงใช้บัญชี A ทันที
      final guest = await getIt<GuestDataClaimRepository>().inspectGuestData();
      await getIt<GuestClaimDecisionStore>().saveDeclinedFingerprint(
        'user-a',
        guest.fingerprint,
      );

      final cubit = getIt<AuthCubit>();
      await cubit.initialize();
      getIt<AutoSyncCoordinator>().start();
      await pumpEventQueue();
      await getIt<SyncCubit>().whenIdle();
      expect(getIt<ActiveOwner>().userId, 'user-a');
      expect(remote.pushes, greaterThan(0));
      await db
          .into(db.syncPullCursors)
          .insertOnConflictUpdate(
            SyncPullCursorsCompanion.insert(
              userId: 'user-a',
              syncTable: SyncTable.projects.name,
              cursor: DateTime.utc(2026, 12),
            ),
          );

      await cubit.deleteAccount();

      expect(auth.serverDeleted, isTrue);
      expect(getIt<ActiveOwner>().isGuest, isTrue);
      expect(cubit.state.user, isNull);
      expect(cubit.state.message, 'ลบบัญชีแล้ว ตอนนี้ใช้แอปแบบ Guest');
      expect(await _rowsByOwner(db), {null: 4, 'user-b': 4});
      expect(
        (await db.select(db.syncPullCursors).get()).where(
          (row) => row.userId == 'user-a',
        ),
        isEmpty,
      );

      // หลังลบ งานของ Guest ไม่ถูกส่งขึ้น cloud และไม่มีอะไรของ A ถูกส่ง
      await getIt<ProjectRepository>().create(
        name: 'GUEST AFTER',
        color: 'green',
      );
      getIt<AutoSyncCoordinator>().onResume();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(remote.pushedAfterDelete, isEmpty);
      expect(getIt<SyncCubit>().state.status, isNot(SyncStatus.syncing));
    },
  );
}
