import 'dart:async';

import 'package:chronoshifts/app.dart';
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
import 'package:chronoshifts/features/space/presentation/pages/space_page.dart';
import 'package:chronoshifts/features/splash/presentation/pages/splash_page.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/app_widget_fixture.dart';

class _OfflineAuthRepository implements AuthRepository {
  _OfflineAuthRepository(this.session);

  AppAuthSession session;
  AppAuthSession? refreshResult;
  int refreshCalls = 0;
  final _changes = StreamController<AppAuthSession>.broadcast();

  @override
  AppAuthSession get currentSession => session;

  @override
  Future<AppAuthSession> restoreSession() async => session;

  @override
  Stream<AppAuthSession> watchSession() => _changes.stream;

  @override
  Future<AppAuthSession> refreshSession() async {
    refreshCalls++;
    return session = refreshResult ?? session;
  }

  @override
  Future<AuthSignInOutcome> signInWithGoogle() async =>
      AuthSignInOutcome.cancelled;

  @override
  Future<void> signOut() async {
    session = const AppAuthSession.signedOut();
    _changes.add(session);
  }

  Future<void> close() => _changes.close();
}

const _user = AppAuthUser(
  id: 'user-a',
  email: 'a@example.com',
  displayName: 'A',
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('th');
  });

  setUp(() async {
    await getIt.reset();
    SharedPreferences.setMockInitialValues({});
  });

  appTestWidgets(
    'declined Guest dataset stays hidden on offline cold start',
    (tester) async {
      final authRepository = _OfflineAuthRepository(
        const AppAuthSession.offline(_user),
      );
      addTearDown(authRepository.close);
      configureDependencies(
        database: AppDatabase(NativeDatabase.memory()),
        authRepository: authRepository,
      );

      final owner = getIt<ActiveOwner>();
      final projects = getIt<ProjectRepository>();
      final guestProject = await projects.create(
        name: 'T4 GUEST ONLY',
        color: 'red',
      );
      final guestSnapshot = await getIt<GuestDataClaimRepository>()
          .inspectGuestData();
      expect(guestSnapshot.hasData, isTrue);
      await getIt<GuestClaimDecisionStore>().saveDeclinedFingerprint(
        _user.id,
        guestSnapshot.fingerprint,
      );

      owner.setUserId(_user.id);
      final userProject = await projects.create(
        name: 'T4 USER A ONLY',
        color: 'green',
      );
      owner.setUserId(null);

      await getIt<AuthCubit>().initialize();

      expect(owner.userId, _user.id);
      expect(
        getIt<AuthCubit>().state.sessionStatus,
        AppAuthSessionStatus.offline,
      );
      final visibleProjects = await projects.watchAll().first;
      expect(
        visibleProjects.map((project) => project.id),
        contains(userProject.id),
      );
      expect(
        visibleProjects.map((project) => project.id),
        isNot(contains(guestProject.id)),
      );

      await tester.pumpWidget(const ChronoShiftApp());
      await tester.pump(SplashPage.total + const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(SpacePage), findsOneWidget);
      expect(find.text('T4 USER A ONLY'), findsOneWidget);
      expect(find.text('T4 GUEST ONLY'), findsNothing);
      expect(find.text('เข้าสู่ระบบด้วย Google'), findsNothing);
    },
  );

  appTestWidgets(
    'offline cached User reaches Space without login gate and keeps dataset '
    'on transient refresh',
    (tester) async {
      final authRepository = _OfflineAuthRepository(
        const AppAuthSession.offline(_user),
      );
      addTearDown(authRepository.close);
      configureDependencies(
        database: AppDatabase(NativeDatabase.memory()),
        authRepository: authRepository,
      );
      await getIt<AuthCubit>().initialize();
      expect(getIt<ActiveOwner>().userId, 'user-a');
      await getIt<ProjectRepository>().create(
        name: 'OFFLINE USER PROJECT',
        color: 'green',
      );

      await tester.pumpWidget(const ChronoShiftApp());
      await tester.pump(SplashPage.total + const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(SpacePage), findsOneWidget);
      expect(find.text('OFFLINE USER PROJECT'), findsOneWidget);

      authRepository.refreshResult = const AppAuthSession.offline(_user);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump();

      expect(authRepository.refreshCalls, 1);
      expect(getIt<ActiveOwner>().userId, 'user-a');
      expect(find.byType(SpacePage), findsOneWidget);
      expect(find.text('OFFLINE USER PROJECT'), findsOneWidget);
      expect(find.text('เข้าสู่ระบบด้วย Google'), findsNothing);
    },
  );
}
