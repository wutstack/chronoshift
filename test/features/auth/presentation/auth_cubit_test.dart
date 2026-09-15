import 'dart:async';

import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/features/auth/domain/auth_user.dart';
import 'package:chronoshifts/features/auth/domain/repositories/auth_repository.dart';
import 'package:chronoshifts/features/auth/domain/repositories/guest_data_claim_repository.dart';
import 'package:chronoshifts/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:chronoshifts/features/space/data/repositories/project_repository_impl.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthRepository implements AuthRepository {
  AppAuthUser? user;
  AuthSignInOutcome signInOutcome = AuthSignInOutcome.success;
  Object? signInError;
  Exception? signOutError;
  int signInCalls = 0;
  int signOutCalls = 0;
  final _changes = StreamController<AppAuthUser?>.broadcast();

  @override
  AppAuthUser? get currentUser => user;

  @override
  Stream<AppAuthUser?> watchUser() => _changes.stream;

  void emitUser(AppAuthUser? value) {
    user = value;
    _changes.add(value);
  }

  @override
  Future<AuthSignInOutcome> signInWithGoogle() async {
    signInCalls++;
    final error = signInError;
    if (error is Exception) throw error;
    if (error is Error) throw error;
    return signInOutcome;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    final error = signOutError;
    if (error != null) throw error;
    emitUser(null);
  }

  Future<void> close() => _changes.close();
}

class _FakeGuestDataClaims implements GuestDataClaimRepository {
  GuestDataSummary summary = const GuestDataSummary(
    projects: 0,
    tasks: 0,
    events: 0,
    subscriptions: 0,
  );
  Object? inspectError;
  Object? claimError;
  Completer<GuestDataSummary>? inspectCompleter;
  int inspectCalls = 0;
  int claimCalls = 0;
  String? claimedUserId;

  @override
  Future<GuestDataSummary> inspectGuestData() async {
    inspectCalls++;
    final completer = inspectCompleter;
    if (completer != null) return completer.future;
    final error = inspectError;
    if (error is Exception) throw error;
    if (error is Error) throw error;
    return summary;
  }

  @override
  Future<void> claimAll(String userId) async {
    claimCalls++;
    claimedUserId = userId;
    final error = claimError;
    if (error is Exception) throw error;
    if (error is Error) throw error;
  }
}

const _userA = AppAuthUser(
  id: 'user-a',
  email: 'a@example.com',
  displayName: 'A',
);

void main() {
  late ActiveOwner owner;
  late _FakeAuthRepository repository;
  late AuthCubit cubit;
  late _FakeGuestDataClaims claims;

  setUp(() {
    owner = ActiveOwner();
    repository = _FakeAuthRepository();
    claims = _FakeGuestDataClaims();
    cubit = AuthCubit(repository, owner, claims);
  });

  tearDown(() async {
    await cubit.close();
    await repository.close();
    await owner.close();
  });

  test(
    'restore session selects cached User when no Guest data remains',
    () async {
      repository.user = _userA;

      await cubit.initialize();

      expect(claims.inspectCalls, 1);
      expect(cubit.state.user, same(_userA));
      expect(owner.userId, 'user-a');
      expect(cubit.state.needsGuestDecision, isFalse);
    },
  );

  test(
    'restore session with Guest data keeps Guest active and resumes decision',
    () async {
      repository.user = _userA;
      claims.summary = const GuestDataSummary(
        projects: 1,
        tasks: 1,
        events: 0,
        subscriptions: 0,
      );

      await cubit.initialize();

      expect(cubit.state.user, same(_userA));
      expect(cubit.state.status, AuthActionStatus.claimPending);
      expect(cubit.state.needsGuestDecision, isTrue);
      expect(owner.isGuest, isTrue);
    },
  );

  test(
    'auth changes switch active dataset without mutating ownership',
    () async {
      await cubit.initialize();
      expect(owner.isGuest, isTrue);

      repository.emitUser(_userA);
      await Future<void>.delayed(Duration.zero);
      expect(owner.userId, 'user-a');

      repository.emitUser(null);
      await Future<void>.delayed(Duration.zero);
      expect(owner.isGuest, isTrue);
    },
  );

  test(
    'cancelled Google sign-in stays Guest and exposes cancel feedback',
    () async {
      repository.signInOutcome = AuthSignInOutcome.cancelled;
      await cubit.initialize();

      await cubit.signInWithGoogle();

      expect(repository.signInCalls, 1);
      expect(owner.isGuest, isTrue);
      expect(cubit.state.status, AuthActionStatus.cancelled);
      expect(cubit.state.message, 'ยกเลิกการเข้าสู่ระบบแล้ว');
    },
  );

  test('sign-in failure is retryable and does not change owner', () async {
    repository.signInError = Exception('offline');
    await cubit.initialize();

    await cubit.signInWithGoogle();

    expect(owner.isGuest, isTrue);
    expect(cubit.state.status, AuthActionStatus.error);
    expect(cubit.state.message, contains('ลองใหม่'));

    repository
      ..signInError = null
      ..signInOutcome = AuthSignInOutcome.cancelled;
    await cubit.signInWithGoogle();
    expect(repository.signInCalls, 2);
  });

  test(
    'cancel, unexpected failure and real user event preserve Guest rows',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final projects = ProjectRepositoryImpl(db, activeOwner: owner);
      final project = await projects.create(name: 'Guest data', color: 'green');
      await cubit.initialize();

      repository.signInOutcome = AuthSignInOutcome.cancelled;
      await cubit.signInWithGoogle();
      expect(owner.isGuest, isTrue);
      repository.signInError = StateError('unexpected provider failure');
      await cubit.signInWithGoogle();
      expect(owner.isGuest, isTrue);
      expect(cubit.state.status, AuthActionStatus.error);
      expect(
        cubit.state.message,
        'เข้าสู่ระบบไม่สำเร็จ กรุณาตรวจสอบอินเทอร์เน็ตแล้วลองใหม่',
      );

      repository
        ..signInError = null
        ..signInOutcome = AuthSignInOutcome.success;
      await cubit.signInWithGoogle();
      expect(owner.isGuest, isTrue);
      repository.emitUser(_userA);
      await pumpEventQueue();
      expect(owner.userId, 'user-a');
      final row = await db.select(db.projects).getSingle();
      expect(row.id, project.id);
      expect(row.userId, isNull);
    },
  );

  test(
    'interactive sign-in keeps Guest active until claim is resolved',
    () async {
      claims.summary = const GuestDataSummary(
        projects: 1,
        tasks: 1,
        events: 1,
        subscriptions: 1,
      );
      await cubit.initialize();

      await cubit.signInWithGoogle();
      repository.emitUser(_userA);
      await pumpEventQueue();

      expect(claims.inspectCalls, 1);
      expect(cubit.state.user, same(_userA));
      expect(cubit.state.status, AuthActionStatus.claimPending);
      expect(cubit.state.guestData?.total, 4);
      expect(owner.isGuest, isTrue);
    },
  );

  test(
    'duplicate auth events cannot bypass a pending claim decision',
    () async {
      claims.summary = const GuestDataSummary(
        projects: 1,
        tasks: 0,
        events: 0,
        subscriptions: 0,
      );
      await cubit.initialize();
      await cubit.signInWithGoogle();
      repository.emitUser(_userA);
      await pumpEventQueue();

      repository.emitUser(_userA);
      await pumpEventQueue();

      expect(claims.inspectCalls, 1);
      expect(cubit.state.status, AuthActionStatus.claimPending);
      expect(cubit.state.hasPendingGuestData, isTrue);
      expect(owner.isGuest, isTrue);
    },
  );

  test('claim activates User only after atomic claim succeeds', () async {
    claims.summary = const GuestDataSummary(
      projects: 1,
      tasks: 0,
      events: 0,
      subscriptions: 0,
    );
    await cubit.initialize();
    await cubit.signInWithGoogle();
    repository.emitUser(_userA);
    await pumpEventQueue();

    await cubit.claimGuestData();

    expect(claims.claimCalls, 1);
    expect(claims.claimedUserId, 'user-a');
    expect(owner.userId, 'user-a');
    expect(cubit.state.hasPendingGuestData, isFalse);
    expect(cubit.state.needsGuestDecision, isFalse);
    expect(cubit.state.status, AuthActionStatus.idle);
  });

  test(
    'failed claim stays Guest, retries safely, then activates User',
    () async {
      claims.summary = const GuestDataSummary(
        projects: 1,
        tasks: 0,
        events: 0,
        subscriptions: 0,
      );
      await cubit.initialize();
      await cubit.signInWithGoogle();
      repository.emitUser(_userA);
      await pumpEventQueue();
      claims.claimError = Exception('forced failure');

      await cubit.claimGuestData();

      expect(owner.isGuest, isTrue);
      expect(cubit.state.hasPendingGuestData, isTrue);
      expect(cubit.state.needsGuestDecision, isTrue);
      expect(cubit.state.message, contains('ลองใหม่'));

      claims.claimError = null;
      await cubit.claimGuestData();
      expect(claims.claimCalls, 2);
      expect(owner.userId, 'user-a');
    },
  );

  test('decline preserves Guest rows and activates User dataset', () async {
    claims.summary = const GuestDataSummary(
      projects: 1,
      tasks: 0,
      events: 0,
      subscriptions: 0,
    );
    await cubit.initialize();
    await cubit.signInWithGoogle();
    repository.emitUser(_userA);
    await pumpEventQueue();

    cubit.declineGuestData();

    expect(claims.claimCalls, 0);
    expect(owner.userId, 'user-a');
    expect(cubit.state.hasPendingGuestData, isFalse);
    expect(cubit.state.needsGuestDecision, isFalse);
  });

  test(
    'inspection failure keeps Guest active and can be retried',
    () async {
      claims.inspectError = Exception('sqlite busy');
      await cubit.initialize();
      await cubit.signInWithGoogle();
      repository.emitUser(_userA);
      await pumpEventQueue();

      expect(owner.isGuest, isTrue);
      expect(cubit.state.needsGuestDecision, isTrue);
      expect(cubit.state.status, AuthActionStatus.error);
      expect(cubit.state.message, contains('ลองใหม่'));

      claims.inspectError = null;
      await cubit.retryGuestDataInspection();

      expect(claims.inspectCalls, 2);
      expect(owner.userId, 'user-a');
      expect(cubit.state.needsGuestDecision, isFalse);
    },
  );

  test(
    'stale Guest inspection cannot resurrect User after auth signs out',
    () async {
      final pendingInspection = Completer<GuestDataSummary>();
      claims.inspectCompleter = pendingInspection;
      await cubit.initialize();
      await cubit.signInWithGoogle();
      repository.emitUser(_userA);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.status, AuthActionStatus.checkingGuestData);

      repository.emitUser(null);
      await Future<void>.delayed(Duration.zero);
      pendingInspection.complete(
        const GuestDataSummary(
          projects: 0,
          tasks: 0,
          events: 0,
          subscriptions: 0,
        ),
      );
      await pumpEventQueue();

      expect(cubit.state.user, isNull);
      expect(owner.isGuest, isTrue);
    },
  );

  test(
    'interactive sign-in with no Guest data activates User immediately',
    () async {
      await cubit.initialize();
      await cubit.signInWithGoogle();
      repository.emitUser(_userA);
      await pumpEventQueue();

      expect(claims.inspectCalls, 1);
      expect(owner.userId, 'user-a');
      expect(cubit.state.status, AuthActionStatus.idle);
    },
  );

  test(
    'sign out clears the session owner but does not delete local data',
    () async {
      repository.user = _userA;
      await cubit.initialize();
      expect(owner.userId, 'user-a');

      await cubit.signOut();

      expect(repository.signOutCalls, 1);
      expect(owner.isGuest, isTrue);
      expect(cubit.state.user, isNull);
    },
  );
}
