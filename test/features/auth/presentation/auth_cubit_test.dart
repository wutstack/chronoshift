import 'dart:async';

import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/features/auth/domain/auth_session.dart';
import 'package:chronoshifts/features/auth/domain/auth_user.dart';
import 'package:chronoshifts/features/auth/domain/repositories/auth_repository.dart';
import 'package:chronoshifts/features/auth/domain/repositories/guest_claim_decision_store.dart';
import 'package:chronoshifts/features/auth/domain/repositories/guest_data_claim_repository.dart';
import 'package:chronoshifts/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:chronoshifts/features/space/data/repositories/project_repository_impl.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthRepository implements AuthRepository {
  AppAuthSession session = const AppAuthSession.signedOut();
  AppAuthSession? refreshResult;
  AuthSignInOutcome signInOutcome = AuthSignInOutcome.success;
  Object? signInError;
  Object? refreshError;
  Exception? signOutError;
  Completer<AuthSignInOutcome>? signInCompleter;
  int restoreCalls = 0;
  int refreshCalls = 0;
  int signInCalls = 0;
  int signOutCalls = 0;
  final _changes = StreamController<AppAuthSession>.broadcast();

  AppAuthUser? get user => session.user;
  set user(AppAuthUser? value) {
    session = value == null
        ? const AppAuthSession.signedOut()
        : AppAuthSession.authenticated(value);
  }

  @override
  AppAuthSession get currentSession => session;

  @override
  Future<AppAuthSession> restoreSession() async {
    restoreCalls++;
    return session;
  }

  @override
  Stream<AppAuthSession> watchSession() => _changes.stream;

  void emitSession(AppAuthSession value) {
    session = value;
    _changes.add(value);
  }

  void emitUser(AppAuthUser? value) {
    emitSession(
      value == null
          ? const AppAuthSession.revoked()
          : AppAuthSession.authenticated(value),
    );
  }

  @override
  Future<AppAuthSession> refreshSession() async {
    refreshCalls++;
    final error = refreshError;
    if (error is Exception) throw error;
    if (error is Error) throw error;
    final result = refreshResult ?? session;
    session = result;
    return result;
  }

  @override
  Future<AuthSignInOutcome> signInWithGoogle() async {
    signInCalls++;
    final completer = signInCompleter;
    if (completer != null) return completer.future;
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
    emitSession(const AppAuthSession.signedOut());
  }

  Future<void> close() => _changes.close();
}

class _FakeGuestClaimDecisions implements GuestClaimDecisionStore {
  final declinedByUser = <String, String>{};
  Object? readError;
  Object? saveError;
  int readCalls = 0;
  int saveCalls = 0;

  @override
  Future<String?> readDeclinedFingerprint(String userId) async {
    readCalls++;
    final error = readError;
    if (error is Exception) throw error;
    if (error is Error) throw error;
    return declinedByUser[userId];
  }

  @override
  Future<void> saveDeclinedFingerprint(
    String userId,
    String fingerprint,
  ) async {
    saveCalls++;
    final error = saveError;
    if (error is Exception) throw error;
    if (error is Error) throw error;
    declinedByUser[userId] = fingerprint;
  }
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
    if (!summary.hasData || summary.fingerprint.isNotEmpty) return summary;
    return GuestDataSummary(
      projects: summary.projects,
      tasks: summary.tasks,
      events: summary.events,
      subscriptions: summary.subscriptions,
      fingerprint: 'fake-guest-fingerprint',
    );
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
  late _FakeGuestClaimDecisions decisions;

  setUp(() {
    owner = ActiveOwner();
    repository = _FakeAuthRepository();
    claims = _FakeGuestDataClaims();
    decisions = _FakeGuestClaimDecisions();
    cubit = AuthCubit(repository, owner, claims, decisions);
  });

  tearDown(() async {
    await cubit.close();
    await repository.close();
    await owner.close();
  });

  test(
    'restore authenticated session selects cached User when no Guest data '
    'remains',
    () async {
      repository.user = _userA;

      await cubit.initialize();

      expect(repository.restoreCalls, 1);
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
    'offline cached session restores User dataset without requiring network',
    () async {
      repository.session = const AppAuthSession.offline(_userA);

      await cubit.initialize();

      expect(owner.userId, 'user-a');
      expect(cubit.state.user, same(_userA));
      expect(cubit.state.sessionStatus, AppAuthSessionStatus.offline);
      expect(claims.inspectCalls, 1);
    },
  );

  test(
    'transient refresh failure keeps current User dataset active',
    () async {
      repository.session = const AppAuthSession.offline(_userA);
      await cubit.initialize();
      repository.refreshResult = const AppAuthSession.offline(_userA);

      await cubit.refreshSession();

      expect(repository.refreshCalls, 1);
      expect(owner.userId, 'user-a');
      expect(cubit.state.user, same(_userA));
      expect(cubit.state.sessionStatus, AppAuthSessionStatus.offline);
      expect(cubit.state.message, contains('ข้อมูลในเครื่อง'));
    },
  );

  test(
    'successful refresh keeps same owner and clears offline feedback',
    () async {
      repository.session = const AppAuthSession.offline(_userA);
      await cubit.initialize();
      repository.refreshResult = const AppAuthSession.authenticated(_userA);

      await cubit.refreshSession();

      expect(owner.userId, 'user-a');
      expect(cubit.state.sessionStatus, AppAuthSessionStatus.authenticated);
      expect(cubit.state.message, isNull);
    },
  );

  test(
    'confirmed revoke switches to Guest with re-auth guidance but keeps local '
    'User rows',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      repository.user = _userA;
      await cubit.initialize();
      final projects = ProjectRepositoryImpl(db, activeOwner: owner);
      final userProject = await projects.create(
        name: 'User private',
        color: 'green',
      );
      repository.refreshResult = const AppAuthSession.revoked();

      await cubit.refreshSession();

      expect(owner.isGuest, isTrue);
      expect(cubit.state.user, isNull);
      expect(cubit.state.sessionStatus, AppAuthSessionStatus.revoked);
      expect(cubit.state.message, contains('เข้าสู่ระบบอีกครั้ง'));
      final stored = await db.select(db.projects).getSingle();
      expect(stored.id, userProject.id);
      expect(stored.userId, 'user-a');
      expect(await projects.watchAll().first, isEmpty);
    },
  );

  test(
    'restart after offline state restores same local User identity',
    () async {
      repository.session = const AppAuthSession.offline(_userA);
      await cubit.initialize();
      expect(owner.userId, 'user-a');

      await cubit.close();
      cubit = AuthCubit(repository, owner, claims, decisions);
      await cubit.initialize();

      expect(owner.userId, 'user-a');
      expect(cubit.state.sessionStatus, AppAuthSessionStatus.offline);
    },
  );

  test('restart after transient refresh failure still restores User', () async {
    repository.session = const AppAuthSession.authenticated(_userA);
    await cubit.initialize();
    repository.refreshResult = const AppAuthSession.offline(_userA);
    await cubit.refreshSession();

    await cubit.close();
    cubit = AuthCubit(repository, owner, claims, decisions);
    await cubit.initialize();

    expect(owner.userId, 'user-a');
    expect(cubit.state.sessionStatus, AppAuthSessionStatus.offline);
  });

  test(
    'restart after successful refresh restores authenticated User',
    () async {
      repository.session = const AppAuthSession.offline(_userA);
      await cubit.initialize();
      repository.refreshResult = const AppAuthSession.authenticated(_userA);
      await cubit.refreshSession();

      await cubit.close();
      cubit = AuthCubit(repository, owner, claims, decisions);
      await cubit.initialize();

      expect(owner.userId, 'user-a');
      expect(cubit.state.sessionStatus, AppAuthSessionStatus.authenticated);
    },
  );

  test('restart after revoked state remains Guest', () async {
    repository.session = const AppAuthSession.revoked();
    await cubit.initialize();
    expect(owner.isGuest, isTrue);

    await cubit.close();
    cubit = AuthCubit(repository, owner, claims, decisions);
    await cubit.initialize();

    expect(owner.isGuest, isTrue);
    expect(cubit.state.sessionStatus, AppAuthSessionStatus.revoked);
  });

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
    'resume refresh during interactive sign-in cannot bypass Guest claim '
    'decision',
    () async {
      claims.summary = const GuestDataSummary(
        projects: 1,
        tasks: 0,
        events: 0,
        subscriptions: 0,
      );
      await cubit.initialize();
      final signInCompleter = Completer<AuthSignInOutcome>();
      repository.signInCompleter = signInCompleter;

      final signInFuture = cubit.signInWithGoogle();
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.status, AuthActionStatus.signingIn);

      repository.refreshResult = const AppAuthSession.signedOut();
      await cubit.refreshSession();

      expect(repository.refreshCalls, 0);
      expect(cubit.state.status, AuthActionStatus.signingIn);
      expect(owner.isGuest, isTrue);

      repository.session = const AppAuthSession.authenticated(_userA);
      signInCompleter.complete(AuthSignInOutcome.success);
      await signInFuture;

      expect(claims.inspectCalls, 1);
      expect(cubit.state.status, AuthActionStatus.claimPending);
      expect(cubit.state.needsGuestDecision, isTrue);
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

    await cubit.declineGuestData();

    expect(claims.claimCalls, 0);
    expect(owner.userId, 'user-a');
    expect(cubit.state.hasPendingGuestData, isFalse);
    expect(cubit.state.needsGuestDecision, isFalse);
  });

  test(
    'declined Guest dataset stays hidden after offline restart',
    () async {
      claims.summary = const GuestDataSummary(
        projects: 1,
        tasks: 0,
        events: 0,
        subscriptions: 0,
        fingerprint: 'guest-v1',
      );
      await cubit.initialize();
      await cubit.signInWithGoogle();
      repository.emitUser(_userA);
      await pumpEventQueue();
      expect(cubit.state.status, AuthActionStatus.claimPending);

      await cubit.declineGuestData();
      expect(owner.userId, 'user-a');
      expect(decisions.declinedByUser['user-a'], 'guest-v1');

      repository.session = const AppAuthSession.offline(_userA);
      await cubit.close();
      cubit = AuthCubit(repository, owner, claims, decisions);
      await cubit.initialize();

      expect(owner.userId, 'user-a');
      expect(cubit.state.sessionStatus, AppAuthSessionStatus.offline);
      expect(cubit.state.needsGuestDecision, isFalse);
    },
  );

  test(
    'unresolved Guest decision stays Guest after offline restart',
    () async {
      claims.summary = const GuestDataSummary(
        projects: 1,
        tasks: 0,
        events: 0,
        subscriptions: 0,
        fingerprint: 'guest-v1',
      );
      repository.session = const AppAuthSession.offline(_userA);

      await cubit.initialize();

      expect(owner.isGuest, isTrue);
      expect(cubit.state.status, AuthActionStatus.claimPending);
      expect(cubit.state.sessionStatus, AppAuthSessionStatus.offline);
      expect(cubit.state.needsGuestDecision, isTrue);
    },
  );

  test(
    'decline decision for User A does not suppress claim prompt for User B',
    () async {
      claims.summary = const GuestDataSummary(
        projects: 1,
        tasks: 0,
        events: 0,
        subscriptions: 0,
        fingerprint: 'guest-v1',
      );
      decisions.declinedByUser['user-a'] = 'guest-v1';
      const userB = AppAuthUser(
        id: 'user-b',
        email: 'b@example.com',
        displayName: 'B',
      );
      repository.session = const AppAuthSession.authenticated(userB);

      await cubit.initialize();

      expect(owner.isGuest, isTrue);
      expect(cubit.state.user, userB);
      expect(cubit.state.status, AuthActionStatus.claimPending);
      expect(cubit.state.needsGuestDecision, isTrue);
    },
  );

  test(
    'decline persistence failure keeps Guest active and decision pending',
    () async {
      claims.summary = const GuestDataSummary(
        projects: 1,
        tasks: 0,
        events: 0,
        subscriptions: 0,
        fingerprint: 'guest-v1',
      );
      await cubit.initialize();
      await cubit.signInWithGoogle();
      repository.emitUser(_userA);
      await pumpEventQueue();
      decisions.saveError = StateError('disk write failed');

      await cubit.declineGuestData();

      expect(owner.isGuest, isTrue);
      expect(cubit.state.needsGuestDecision, isTrue);
      expect(cubit.state.status, AuthActionStatus.error);
      expect(cubit.state.message, contains('ลองใหม่'));
      expect(decisions.declinedByUser['user-a'], isNull);
    },
  );

  test(
    'new Guest dataset after decline asks the same User again',
    () async {
      claims.summary = const GuestDataSummary(
        projects: 1,
        tasks: 0,
        events: 0,
        subscriptions: 0,
        fingerprint: 'guest-v1',
      );
      await cubit.initialize();
      await cubit.signInWithGoogle();
      repository.emitUser(_userA);
      await pumpEventQueue();
      await cubit.declineGuestData();

      claims.summary = const GuestDataSummary(
        projects: 2,
        tasks: 0,
        events: 0,
        subscriptions: 0,
        fingerprint: 'guest-v2',
      );
      repository.session = const AppAuthSession.authenticated(_userA);
      await cubit.close();
      cubit = AuthCubit(repository, owner, claims, decisions);
      await cubit.initialize();

      expect(owner.isGuest, isTrue);
      expect(cubit.state.status, AuthActionStatus.claimPending);
      expect(cubit.state.guestData?.fingerprint, 'guest-v2');
    },
  );

  test('inspection failure keeps Guest active and can be retried', () async {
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
  });

  test(
    'stale Guest inspection cannot resurrect User after auth is revoked',
    () async {
      final pendingInspection = Completer<GuestDataSummary>();
      claims.inspectCompleter = pendingInspection;
      await cubit.initialize();
      await cubit.signInWithGoogle();
      repository.emitUser(_userA);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.status, AuthActionStatus.checkingGuestData);

      repository.emitSession(const AppAuthSession.revoked());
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
      expect(cubit.state.sessionStatus, AppAuthSessionStatus.revoked);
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
    'explicit sign out clears owner without showing revoked-session guidance',
    () async {
      repository.user = _userA;
      await cubit.initialize();
      expect(owner.userId, 'user-a');

      await cubit.signOut();

      expect(repository.signOutCalls, 1);
      expect(owner.isGuest, isTrue);
      expect(cubit.state.user, isNull);
      expect(cubit.state.sessionStatus, AppAuthSessionStatus.signedOut);
      expect(cubit.state.message, isNull);
    },
  );
}
