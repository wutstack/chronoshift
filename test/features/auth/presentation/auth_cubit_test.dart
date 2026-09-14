import 'dart:async';

import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/features/auth/domain/auth_user.dart';
import 'package:chronoshifts/features/auth/domain/repositories/auth_repository.dart';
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

const _userA = AppAuthUser(
  id: 'user-a',
  email: 'a@example.com',
  displayName: 'A',
);

void main() {
  late ActiveOwner owner;
  late _FakeAuthRepository repository;
  late AuthCubit cubit;

  setUp(() {
    owner = ActiveOwner();
    repository = _FakeAuthRepository();
    cubit = AuthCubit(repository, owner);
  });

  tearDown(() async {
    await cubit.close();
    await repository.close();
    await owner.close();
  });

  test(
    'restore session selects the cached user dataset before startup',
    () async {
      repository.user = _userA;

      await cubit.initialize();

      expect(cubit.state.user, same(_userA));
      expect(owner.userId, 'user-a');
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
      expect(owner.isGuest, isTrue); // Outcome alone is not an identity.
      repository.emitUser(_userA);
      await pumpEventQueue();
      expect(owner.userId, 'user-a');
      final row = await db.select(db.projects).getSingle();
      expect(row.id, project.id);
      expect(row.userId, isNull);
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
