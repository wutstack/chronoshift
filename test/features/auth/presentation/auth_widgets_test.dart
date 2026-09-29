import 'dart:async';

import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/features/auth/domain/auth_session.dart';
import 'package:chronoshifts/features/auth/domain/auth_user.dart';
import 'package:chronoshifts/features/auth/domain/repositories/auth_repository.dart';
import 'package:chronoshifts/features/auth/domain/repositories/guest_claim_decision_store.dart';
import 'package:chronoshifts/features/auth/domain/repositories/guest_data_claim_repository.dart';
import 'package:chronoshifts/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:chronoshifts/features/auth/presentation/widgets/account_sheet.dart';
import 'package:chronoshifts/features/auth/presentation/widgets/auth_settings_section.dart';
import 'package:chronoshifts/features/sync/data/project_sync_service.dart';
import 'package:chronoshifts/features/sync/presentation/sync_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthRepository implements AuthRepository {
  AppAuthSession session = const AppAuthSession.signedOut();
  AppAuthSession? refreshResult;
  AuthSignInOutcome signInOutcome = AuthSignInOutcome.success;
  Exception? signInError;
  Exception? signOutError;
  int signOutCalls = 0;
  final _changes = StreamController<AppAuthSession>.broadcast(sync: true);

  @override
  AppAuthSession get currentSession => session;

  @override
  Future<AppAuthSession> restoreSession() async => session;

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
    final result = refreshResult ?? session;
    session = result;
    return result;
  }

  @override
  Future<AuthSignInOutcome> signInWithGoogle() async {
    final error = signInError;
    if (error != null) throw error;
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

  @override
  Future<String?> readDeclinedFingerprint(String userId) async =>
      declinedByUser[userId];

  @override
  Future<void> saveDeclinedFingerprint(
    String userId,
    String fingerprint,
  ) async {
    declinedByUser[userId] = fingerprint;
  }
}

class _FakeGuestDataClaims implements GuestDataClaimRepository {
  Exception? inspectError;
  GuestDataSummary summary = const GuestDataSummary(
    projects: 0,
    tasks: 0,
    events: 0,
    subscriptions: 0,
  );

  @override
  Future<GuestDataSummary> inspectGuestData() async {
    final error = inspectError;
    if (error != null) throw error;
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
  Future<void> claimAll(String userId) async {}
}

const _signedInUser = AppAuthUser(
  id: 'user-a',
  email: 'user@example.com',
  displayName: 'ผู้ใช้ทดสอบ',
);

Widget _host(
  AuthCubit cubit,
  Widget child, {
  TextScaler textScaler = TextScaler.noScaling,
  SyncCubit? syncCubit,
}) {
  return MultiBlocProvider(
    providers: [
      BlocProvider.value(value: cubit),
      BlocProvider(
        create: (_) =>
            syncCubit ??
            SyncCubit.forTest(
              () async => const ProjectSyncResult(rejected: 0, skippedOwner: 0),
            ),
      ),
    ],
    child: MaterialApp(
      theme: buildLightTheme(),
      home: Scaffold(
        body: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: true,
              textScaler: textScaler,
            ),
            child: child,
          ),
        ),
      ),
    ),
  );
}

void _expectAtLeast48(WidgetTester tester, Finder finder) {
  final size = tester.getSize(finder);
  expect(size.width, greaterThanOrEqualTo(48));
  expect(size.height, greaterThanOrEqualTo(48));
}

Future<void> _pumpAuthAtScale(
  WidgetTester tester,
  AuthCubit cubit,
  Widget child, {
  double scale = 1.3,
}) async {
  tester.view.physicalSize = const Size(372, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    _host(
      cubit,
      child,
      textScaler: TextScaler.linear(scale),
    ),
  );
  await tester.pump();
  expect(tester.takeException(), isNull);
}

void main() {
  late ActiveOwner owner;
  late _FakeAuthRepository repository;
  late AuthCubit cubit;
  late _FakeGuestDataClaims claims;
  late _FakeGuestClaimDecisions decisions;

  setUp(() async {
    owner = ActiveOwner();
    repository = _FakeAuthRepository();
    claims = _FakeGuestDataClaims();
    decisions = _FakeGuestClaimDecisions();
    cubit = AuthCubit(repository, owner, claims, decisions);
    await cubit.initialize();
  });

  tearDown(() async {
    await cubit.close();
    await repository.close();
    await owner.close();
  });

  testWidgets('Guest Account UI keeps sign-in optional', (tester) async {
    await tester.pumpWidget(_host(cubit, const AccountSheet()));

    expect(find.text('ใช้แบบ Guest ต่อได้เต็มรูปแบบ'), findsOneWidget);
    expect(find.text('เข้าสู่ระบบด้วย Google'), findsOneWidget);
    expect(find.text('กลับ'), findsOneWidget);
    expect(find.textContaining('user@example.com'), findsNothing);
  });

  testWidgets('Auth controls remain readable and accessible at 1.3x text', (
    tester,
  ) async {
    await _pumpAuthAtScale(tester, cubit, const AccountSheet());

    _expectAtLeast48(
      tester,
      find.bySemanticsLabel('เข้าสู่ระบบด้วย Google'),
    );
    _expectAtLeast48(tester, find.bySemanticsLabel('กลับ'));

    claims.summary = const GuestDataSummary(
      projects: 1,
      tasks: 0,
      events: 0,
      subscriptions: 0,
    );
    await cubit.signInWithGoogle();
    await tester.runAsync(() async {
      repository.emitUser(_signedInUser);
      await Future<void>.delayed(Duration.zero);
    });
    await tester.pump();

    expect(tester.takeException(), isNull);
    _expectAtLeast48(tester, find.bySemanticsLabel('เชื่อมข้อมูล Guest'));
    _expectAtLeast48(
      tester,
      find.bySemanticsLabel('ใช้บัญชีโดยไม่เชื่อมข้อมูล'),
    );
  });

  testWidgets('cancelled Google flow shows feedback and stays Guest', (
    tester,
  ) async {
    repository.signInOutcome = AuthSignInOutcome.cancelled;
    await tester.pumpWidget(_host(cubit, const AccountSheet()));

    await tester.tap(find.text('เข้าสู่ระบบด้วย Google'));
    await tester.pump();

    expect(find.text('ยกเลิกการเข้าสู่ระบบแล้ว'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.liveRegion == true &&
            widget.child is Text &&
            (widget.child! as Text).data == 'ยกเลิกการเข้าสู่ระบบแล้ว',
      ),
      findsOneWidget,
    );
    expect(owner.isGuest, isTrue);
    expect(find.text('เข้าสู่ระบบด้วย Google'), findsOneWidget);
  });

  testWidgets('sign-in network error is announced and remains retryable', (
    tester,
  ) async {
    repository.signInError = Exception('offline');
    await tester.pumpWidget(_host(cubit, const AccountSheet()));

    await tester.tap(find.text('เข้าสู่ระบบด้วย Google'));
    await tester.pump();

    expect(
      find.text('เข้าสู่ระบบไม่สำเร็จ กรุณาตรวจสอบอินเทอร์เน็ตแล้วลองใหม่'),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.liveRegion == true &&
            widget.child is Text &&
            (widget.child! as Text).data ==
                'เข้าสู่ระบบไม่สำเร็จ กรุณาตรวจสอบอินเทอร์เน็ตแล้วลองใหม่',
      ),
      findsOneWidget,
    );
    expect(owner.isGuest, isTrue);
    expect(find.text('เข้าสู่ระบบด้วย Google'), findsOneWidget);

    repository.signInError = null;
    await tester.tap(find.text('เข้าสู่ระบบด้วย Google'));
    await tester.pump();
    expect(cubit.state.status, AuthActionStatus.signingIn);
  });

  testWidgets('claim prompt names the target User and keeps Guest active', (
    tester,
  ) async {
    claims.summary = const GuestDataSummary(
      projects: 1,
      tasks: 1,
      events: 0,
      subscriptions: 0,
    );
    await cubit.signInWithGoogle();
    await tester.runAsync(() async {
      repository.emitUser(_signedInUser);
      await Future<void>.delayed(Duration.zero);
    });
    expect(cubit.state.status, AuthActionStatus.claimPending);
    expect(cubit.state.hasPendingGuestData, isTrue);
    await tester.pumpWidget(_host(cubit, const AccountSheet()));

    expect(find.text('เชื่อมข้อมูล Guest กับบัญชีนี้ไหม?'), findsOneWidget);
    expect(find.textContaining('ผู้ใช้ทดสอบ'), findsWidgets);
    expect(find.textContaining('user@example.com'), findsWidgets);
    expect(find.text('เชื่อมข้อมูล Guest'), findsOneWidget);
    expect(find.text('ใช้บัญชีโดยไม่เชื่อมข้อมูล'), findsOneWidget);
    expect(owner.isGuest, isTrue);

    await tester.tap(find.text('ใช้บัญชีโดยไม่เชื่อมข้อมูล'));
    await tester.pump();
    expect(owner.userId, 'user-a');
    expect(find.text('เชื่อมข้อมูล Guest กับบัญชีนี้ไหม?'), findsNothing);
  });

  testWidgets(
    'pending claim can be reopened from Settings after sheet closes',
    (
      tester,
    ) async {
      claims.summary = const GuestDataSummary(
        projects: 1,
        tasks: 0,
        events: 0,
        subscriptions: 0,
      );
      await cubit.signInWithGoogle();
      await tester.runAsync(() async {
        repository.emitUser(_signedInUser);
        await Future<void>.delayed(Duration.zero);
      });
      await tester.pumpWidget(_host(cubit, const AuthSettingsSection()));

      expect(find.text('เชื่อมข้อมูล Guest'), findsOneWidget);
      expect(owner.isGuest, isTrue);

      await tester.tap(find.text('เชื่อมข้อมูล Guest'));
      await tester.pumpAndSettle();
      expect(find.text('เชื่อมข้อมูล Guest กับบัญชีนี้ไหม?'), findsOneWidget);

      await tester.tap(find.text('กลับ'));
      await tester.pumpAndSettle();
      expect(find.text('เชื่อมข้อมูล Guest'), findsOneWidget);
      expect(owner.isGuest, isTrue);

      await tester.tap(find.text('เชื่อมข้อมูล Guest'));
      await tester.pumpAndSettle();
      expect(find.text('เชื่อมข้อมูล Guest กับบัญชีนี้ไหม?'), findsOneWidget);
    },
  );

  testWidgets('claim inspection error exposes accessible retry control', (
    tester,
  ) async {
    claims.inspectError = Exception('offline');
    await cubit.signInWithGoogle();
    await tester.runAsync(() async {
      repository.emitUser(_signedInUser);
      await Future<void>.delayed(Duration.zero);
    });
    await tester.pumpWidget(_host(cubit, const AccountSheet()));
    await tester.pump();

    expect(find.text('ลองตรวจสอบอีกครั้ง'), findsOneWidget);
    _expectAtLeast48(
      tester,
      find.bySemanticsLabel('ลองตรวจสอบอีกครั้ง'),
    );
    expect(owner.isGuest, isTrue);
  });

  testWidgets('signed-in Account UI renders read-only profile fallback', (
    tester,
  ) async {
    repository.emitUser(_signedInUser);
    await tester.pump();
    await tester.pumpWidget(_host(cubit, const AccountSheet()));

    expect(find.text('ผู้ใช้ทดสอบ'), findsOneWidget);
    expect(find.text('user@example.com'), findsOneWidget);
    expect(find.text('ผู้'), findsOneWidget);
    expect(
      find.bySemanticsLabel('รูปบัญชีของ ผู้ใช้ทดสอบ'),
      findsOneWidget,
    );
    expect(
      find.text('ข้อมูลบัญชีเป็นแบบอ่านอย่างเดียวในเวอร์ชันนี้'),
      findsOneWidget,
    );
    expect(find.text('เข้าสู่ระบบด้วย Google'), findsNothing);
  });

  testWidgets('signed-in settings and logout dialog do not overflow at 1.3x', (
    tester,
  ) async {
    repository.emitUser(_signedInUser);
    await tester.pump();
    await _pumpAuthAtScale(tester, cubit, const AuthSettingsSection());

    expect(tester.takeException(), isNull);
    _expectAtLeast48(tester, find.bySemanticsLabel('ออกจากระบบ'));

    await tester.tap(find.text('ออกจากระบบ'));
    await tester.pump();

    expect(tester.takeException(), isNull);
    _expectAtLeast48(tester, find.widgetWithText(TextButton, 'ยกเลิก'));
    _expectAtLeast48(
      tester,
      find.widgetWithText(FilledButton, 'ออกจากระบบ'),
    );
  });

  testWidgets('Settings requires confirmation before sign out', (tester) async {
    repository.emitUser(_signedInUser);
    await tester.pump();
    await tester.pumpWidget(_host(cubit, const AuthSettingsSection()));

    expect(find.text('ผู้ใช้ทดสอบ'), findsOneWidget);
    expect(find.text('user@example.com'), findsOneWidget);

    await tester.tap(find.text('ออกจากระบบ'));
    await tester.pump();

    expect(find.text('ออกจากระบบ?'), findsOneWidget);
    expect(find.text('ยกเลิก'), findsOneWidget);
    expect(owner.userId, 'user-a');

    await tester.tap(find.text('ยกเลิก'));
    await tester.pump();

    expect(repository.signOutCalls, 0);
    expect(owner.userId, 'user-a');
    expect(find.text('ผู้ใช้ทดสอบ'), findsOneWidget);
  });

  testWidgets('signed-in Settings can reopen Account and manual sync', (
    tester,
  ) async {
    repository.emitUser(_signedInUser);
    await tester.pump();
    await tester.pumpWidget(_host(cubit, const AuthSettingsSection()));

    expect(find.bySemanticsLabel('บัญชี'), findsOneWidget);
    _expectAtLeast48(tester, find.bySemanticsLabel('บัญชี'));

    await tester.tap(find.bySemanticsLabel('บัญชี'));
    await tester.pumpAndSettle();

    expect(find.text('ซิงก์ล่าสุด ยังไม่เคย'), findsOneWidget);
    expect(find.text('ซิงก์ตอนนี้'), findsOneWidget);
    _expectAtLeast48(tester, find.bySemanticsLabel('ซิงก์ตอนนี้'));
  });

  testWidgets('sign-out and confirmation controls expose 48px tap targets', (
    tester,
  ) async {
    repository.emitUser(_signedInUser);
    await tester.pump();
    await tester.pumpWidget(_host(cubit, const AuthSettingsSection()));

    _expectAtLeast48(tester, find.bySemanticsLabel('ออกจากระบบ'));
    await tester.tap(find.text('ออกจากระบบ'));
    await tester.pump();

    expect(
      find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.label == 'ยกเลิก',
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics && widget.properties.label == 'ออกจากระบบ',
      ),
      findsWidgets,
    );
    _expectAtLeast48(tester, find.widgetWithText(TextButton, 'ยกเลิก'));
    _expectAtLeast48(
      tester,
      find.widgetWithText(FilledButton, 'ออกจากระบบ'),
    );
  });

  testWidgets('confirmed sign out switches back to Guest', (tester) async {
    repository.emitUser(_signedInUser);
    await tester.pump();
    await tester.pumpWidget(_host(cubit, const AuthSettingsSection()));

    await tester.tap(find.text('ออกจากระบบ'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'ออกจากระบบ'));
    await tester.pump();
    await tester.pump();

    expect(repository.signOutCalls, 1);
    expect(owner.isGuest, isTrue);
    expect(cubit.state.user, isNull);
  });

  testWidgets('sign-out failure keeps user dataset and shows feedback', (
    tester,
  ) async {
    repository
      ..emitUser(_signedInUser)
      ..signOutError = Exception('offline');
    await tester.pump();
    await tester.pumpWidget(_host(cubit, const AuthSettingsSection()));

    await tester.tap(find.text('ออกจากระบบ'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'ออกจากระบบ'));
    await tester.pump();
    await tester.pump();

    expect(repository.signOutCalls, 1);
    expect(owner.userId, 'user-a');
    expect(find.text('ผู้ใช้ทดสอบ'), findsOneWidget);
    expect(find.text('ออกจากระบบไม่สำเร็จ กรุณาลองใหม่'), findsOneWidget);
  });

  testWidgets('offline session keeps profile and local-usage guidance', (
    tester,
  ) async {
    repository.emitSession(const AppAuthSession.offline(_signedInUser));
    await tester.pump();
    await tester.pumpWidget(_host(cubit, const AuthSettingsSection()));

    expect(owner.userId, 'user-a');
    expect(find.text('ผู้ใช้ทดสอบ'), findsOneWidget);
    expect(
      find.text('ออฟไลน์อยู่ ข้อมูลในเครื่องของบัญชีนี้ยังใช้งานได้'),
      findsOneWidget,
    );
  });

  testWidgets('revoked session asks for sign-in again without SDK error text', (
    tester,
  ) async {
    repository.emitSession(const AppAuthSession.revoked());
    await tester.pump();
    await tester.pumpWidget(_host(cubit, const AuthSettingsSection()));

    expect(owner.isGuest, isTrue);
    expect(
      find.text('ต้องเข้าสู่ระบบอีกครั้งเพื่อเข้าถึงข้อมูลของบัญชีเดิม'),
      findsOneWidget,
    );

    await tester.tap(find.text('บัญชี'));
    await tester.pumpAndSettle();
    expect(find.text('เข้าสู่ระบบด้วย Google'), findsOneWidget);
    expect(find.textContaining('เซสชันของบัญชีนี้สิ้นสุดแล้ว'), findsOneWidget);
    expect(find.textContaining('AuthException'), findsNothing);
  });

  testWidgets(
    'signed-in Account shows sync idle, running, success and failure',
    (
      tester,
    ) async {
      repository.emitUser(_signedInUser);
      await tester.pump();

      final pending = Completer<ProjectSyncResult>();
      final sync = SyncCubit.forTest(() => pending.future);
      await tester.pumpWidget(
        _host(cubit, const AccountSheet(), syncCubit: sync),
      );

      expect(find.text('ซิงก์ล่าสุด ยังไม่เคย'), findsOneWidget);
      expect(find.text('ซิงก์ตอนนี้'), findsOneWidget);
      _expectAtLeast48(tester, find.bySemanticsLabel('ซิงก์ตอนนี้'));

      await tester.tap(find.text('ซิงก์ตอนนี้'));
      await tester.pump();
      expect(find.text('กำลังซิงก์…'), findsOneWidget);

      pending.complete(
        const ProjectSyncResult(rejected: 0, skippedOwner: 0),
      );
      await tester.pump();
      expect(find.textContaining('ซิงก์ล่าสุด '), findsOneWidget);
      expect(find.text('กำลังซิงก์…'), findsNothing);

      final failing = SyncCubit.forTest(() async => throw Exception('offline'));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        _host(cubit, const AccountSheet(), syncCubit: failing),
      );
      await tester.tap(find.text('ซิงก์ตอนนี้'));
      await tester.pump();
      await tester.pump();
      expect(find.text('ซิงก์ไม่สำเร็จ · ลองอีกครั้ง'), findsOneWidget);
      expect(owner.userId, 'user-a');
    },
  );

  testWidgets(
    'sync controls remain usable with large text and reduced motion',
    (tester) async {
      repository.emitUser(_signedInUser);
      await tester.pump();
      final sync = SyncCubit.forTest(
        () async => const ProjectSyncResult(rejected: 0, skippedOwner: 0),
      );

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            textScaler: TextScaler.linear(2),
            disableAnimations: true,
          ),
          child: _host(cubit, const AccountSheet(), syncCubit: sync),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('ซิงก์ตอนนี้'), findsOneWidget);
      _expectAtLeast48(tester, find.bySemanticsLabel('ซิงก์ตอนนี้'));
    },
  );

  testWidgets('Guest Account does not expose sync controls', (tester) async {
    await tester.pumpWidget(_host(cubit, const AccountSheet()));

    expect(find.text('ซิงก์ตอนนี้'), findsNothing);
  });
}
