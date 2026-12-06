import 'dart:async';

import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/features/auth/domain/auth_session.dart';
import 'package:chronoshifts/features/auth/domain/auth_user.dart';
import 'package:chronoshifts/features/auth/domain/repositories/auth_repository.dart';
import 'package:chronoshifts/features/auth/domain/repositories/guest_claim_decision_store.dart';
import 'package:chronoshifts/features/auth/domain/repositories/guest_data_claim_repository.dart';
import 'package:chronoshifts/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:chronoshifts/features/auth/presentation/widgets/account_card.dart';
import 'package:chronoshifts/features/auth/presentation/widgets/account_sheet.dart';
import 'package:chronoshifts/features/sync/data/project_sync_service.dart';
import 'package:chronoshifts/features/sync/presentation/sync_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/app_fonts.dart';

class _FakeAuthRepository implements AuthRepository {
  AppAuthSession session = const AppAuthSession.signedOut();
  AppAuthSession? refreshResult;
  AuthSignInOutcome signInOutcome = AuthSignInOutcome.success;
  Exception? signInError;
  Exception? signOutError;
  int signOutCalls = 0;
  Exception? deleteAccountError;
  Completer<void>? deleteAccountCompleter;
  int deleteAccountCalls = 0;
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

  @override
  Future<void> deleteAccount() async {
    deleteAccountCalls++;
    await deleteAccountCompleter?.future;
    final error = deleteAccountError;
    if (error != null) throw error;
    emitSession(const AppAuthSession.revoked());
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

/// เข้าสู่ระบบค้างจนกว่า [gate] จะจบ
class _SlowSignInRepository extends _FakeAuthRepository {
  _SlowSignInRepository(this.gate);

  final Future<void> gate;

  @override
  Future<AuthSignInOutcome> signInWithGoogle() async {
    await gate;
    return AuthSignInOutcome.cancelled;
  }
}

class _SlowGuestDataClaims implements GuestDataClaimRepository {
  @override
  Future<GuestDataSummary> inspectGuestData() =>
      Completer<GuestDataSummary>().future;

  @override
  Future<void> claimAll(String userId) async {}
}

const _signedInUser = AppAuthUser(
  id: 'user-a',
  email: 'user@example.com',
  displayName: 'ผู้ใช้ทดสอบ',
);

/// การ์ดบัญชีกับปุ่มออกจากระบบ แบบที่วางบนหน้าตั้งค่า
const _accountSettings = SingleChildScrollView(
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [AccountCard(), SignOutButton()],
  ),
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

  setUpAll(() async {
    await initializeDateFormatting('th');
  });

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
      await tester.pumpWidget(_host(cubit, _accountSettings));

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
    await _pumpAuthAtScale(tester, cubit, _accountSettings);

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
    await tester.pumpWidget(_host(cubit, _accountSettings));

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

  testWidgets('signed-in Settings syncs from the card and reopens Account', (
    tester,
  ) async {
    repository.emitUser(_signedInUser);
    await tester.pump();
    await tester.pumpWidget(_host(cubit, _accountSettings));

    expect(find.text('ซิงก์ล่าสุด'), findsOneWidget);
    expect(find.text('ยังไม่เคย'), findsOneWidget);
    expect(find.text('ซิงก์ตอนนี้'), findsOneWidget);
    _expectAtLeast48(tester, find.bySemanticsLabel('ซิงก์ตอนนี้'));

    expect(find.bySemanticsLabel('บัญชี'), findsOneWidget);
    _expectAtLeast48(tester, find.bySemanticsLabel('บัญชี'));

    await tester.tap(find.bySemanticsLabel('บัญชี'));
    await tester.pumpAndSettle();

    // แผงบัญชีเดิมที่มีลบบัญชี
    expect(find.byType(AccountSheet), findsOneWidget);
    expect(find.text('ลบบัญชี'), findsOneWidget);
  });

  testWidgets('sign-out and confirmation controls expose 48px tap targets', (
    tester,
  ) async {
    repository.emitUser(_signedInUser);
    await tester.pump();
    await tester.pumpWidget(_host(cubit, _accountSettings));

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
    await tester.pumpWidget(_host(cubit, _accountSettings));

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
    await tester.pumpWidget(_host(cubit, _accountSettings));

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
    await tester.pumpWidget(_host(cubit, _accountSettings));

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
    await tester.pumpWidget(_host(cubit, _accountSettings));

    expect(owner.isGuest, isTrue);
    expect(
      find.text('ต้องเข้าสู่ระบบอีกครั้งเพื่อเข้าถึงข้อมูลของบัญชีเดิม'),
      findsOneWidget,
    );

    await tester.tap(find.bySemanticsLabel('บัญชี'));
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
      // วันที่บนจอเป็น พ.ศ. เหมือนทุกที่ในแอป
      final buddhistYear = DateTime.now().year + 543;
      expect(find.textContaining('ซิงก์ล่าสุด '), findsOneWidget);
      expect(find.textContaining('$buddhistYear'), findsOneWidget);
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

  group('สถานะที่ตกหล่นของแผงบัญชี', () {
    Future<void> failInspection(WidgetTester tester) async {
      claims.inspectError = Exception('offline');
      await cubit.signInWithGoogle();
      await tester.runAsync(() async {
        repository.emitUser(_signedInUser);
        await Future<void>.delayed(Duration.zero);
      });
    }

    testWidgets(
      'ตรวจข้อมูล Guest ไม่สำเร็จ ไม่มีปุ่มข้ามที่กดแล้วไม่เกิดอะไร',
      (
        tester,
      ) async {
        await failInspection(tester);
        await tester.pumpWidget(_host(cubit, const AccountSheet()));
        await tester.pump();

        expect(cubit.state.guestData, isNull);
        expect(find.text('ใช้บัญชีโดยไม่เชื่อมข้อมูล'), findsNothing);
        expect(find.text('ลองตรวจสอบอีกครั้ง'), findsOneWidget);
        expect(find.textContaining('ข้ามการเชื่อม'), findsNothing);
      },
    );

    testWidgets('ตรวจข้อมูล Guest ไม่สำเร็จ บอกครั้งเดียว ไม่พูดซ้ำสองที่', (
      tester,
    ) async {
      await failInspection(tester);
      await tester.pumpWidget(_host(cubit, const AccountSheet()));
      await tester.pump();

      expect(
        find.textContaining('ตรวจสอบข้อมูล Guest ไม่สำเร็จ'),
        findsOneWidget,
      );
    });

    testWidgets('ตรวจไม่สำเร็จ บอกว่าใช้ต่อได้ และลองใหม่แล้วไปต่อได้', (
      tester,
    ) async {
      await failInspection(tester);
      await tester.pumpWidget(_host(cubit, const AccountSheet()));
      await tester.pump();

      expect(
        find.textContaining('ใช้ข้อมูล Guest ต่อได้ตามปกติ'),
        findsOneWidget,
      );
      expect(owner.isGuest, isTrue);

      claims
        ..inspectError = null
        ..summary = const GuestDataSummary(
          projects: 1,
          tasks: 0,
          events: 0,
          subscriptions: 0,
        );
      await tester.tap(find.text('ลองตรวจสอบอีกครั้ง'));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();

      expect(find.text('เชื่อมข้อมูล Guest'), findsOneWidget);
      expect(find.text('ใช้บัญชีโดยไม่เชื่อมข้อมูล'), findsOneWidget);
    });

    testWidgets('แถวในตั้งค่าบอกว่าแตะเพื่อลองใหม่ ไม่ใช่ให้ตัดสินใจ', (
      tester,
    ) async {
      await failInspection(tester);
      await tester.pumpWidget(_host(cubit, _accountSettings));
      await tester.pump();

      expect(
        find.text('ตรวจสอบข้อมูล Guest ไม่สำเร็จ แตะเพื่อลองใหม่'),
        findsOneWidget,
      );
      expect(find.text('ออกจากระบบ'), findsNothing);
    });

    testWidgets('กำลังตรวจข้อมูล ยังเห็นปุ่มข้ามแบบกดไม่ได้', (tester) async {
      final slow = AuthCubit(
        repository,
        owner,
        _SlowGuestDataClaims(),
        decisions,
      );
      addTearDown(slow.close);
      await slow.initialize();
      await slow.signInWithGoogle();
      await tester.runAsync(() async {
        repository.emitUser(_signedInUser);
        await Future<void>.delayed(Duration.zero);
      });
      await tester.pumpWidget(_host(slow, const AccountSheet()));
      await tester.pump();

      expect(slow.state.status, AuthActionStatus.checkingGuestData);
      expect(
        tester
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'ใช้บัญชีโดยไม่เชื่อมข้อมูล'),
            )
            .onPressed,
        isNull,
      );
    });

    testWidgets('ออฟไลน์อยู่ แผงบัญชีบอกสถานะด้วย ไม่ใช่แค่ในตั้งค่า', (
      tester,
    ) async {
      repository.emitSession(const AppAuthSession.offline(_signedInUser));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpWidget(_host(cubit, const AccountSheet()));
      await tester.pump();

      expect(cubit.state.isOffline, isTrue);
      expect(find.text(cubit.state.message!), findsOneWidget);
    });

    testWidgets('เปิดแผงบัญชีใหม่ ไม่เจอข้อความผิดพลาดของครั้งก่อน', (
      tester,
    ) async {
      repository.signInError = Exception('offline');
      await tester.pumpWidget(
        _host(
          cubit,
          Builder(
            builder: (context) => TextButton(
              onPressed: () => openAccountSheet(context),
              child: const Text('เปิด'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('เปิด'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('เข้าสู่ระบบด้วย Google'));
      await tester.pump();
      expect(cubit.state.status, AuthActionStatus.error);
      expect(find.textContaining('เข้าสู่ระบบไม่สำเร็จ'), findsOneWidget);

      await tester.tap(find.text('กลับ'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('เปิด'));
      await tester.pumpAndSettle();

      expect(find.textContaining('เข้าสู่ระบบไม่สำเร็จ'), findsNothing);
    });

    testWidgets('เซสชันหมดอายุ เปิดแผงใหม่ก็ยังบอกอยู่', (tester) async {
      repository.emitSession(const AppAuthSession.revoked());
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpWidget(
        _host(
          cubit,
          Builder(
            builder: (context) => TextButton(
              onPressed: () => openAccountSheet(context),
              child: const Text('เปิด'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('เปิด'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('เซสชันของบัญชีนี้สิ้นสุดแล้ว'),
        findsOneWidget,
      );
    });

    testWidgets('ปุ่มในกล่องออกจากระบบสั่งด้วย screen reader ได้', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      repository.emitUser(_signedInUser);
      await tester.pump();
      await tester.pumpWidget(_host(cubit, _accountSettings));
      await tester.tap(find.bySemanticsLabel('ออกจากระบบ'));
      await tester.pumpAndSettle();

      for (final label in ['ยกเลิก', 'ออกจากระบบ']) {
        final data = tester
            .getSemantics(
              find.descendant(
                of: find.byType(AlertDialog),
                matching: find.bySemanticsLabel(label),
              ),
            )
            .getSemanticsData();
        expect(data.hasAction(SemanticsAction.tap), isTrue, reason: label);
      }
      handle.dispose();
    });
  });

  group('อีเมลในแผงบัญชี', () {
    const longEmail =
        'somchai.rakdee.very.long.address.for.testing@'
        'some-long-company-domain.example.co.th';

    // ฟอนต์ตั้งต้นของเทสต์กว้างหนึ่ง em ทุกตัว
    // อีเมลปกติจะดูเหมือนล้นทั้งที่ไม่ล้น
    setUpAll(() async {
      await loadAppFonts();
    });

    Future<void> pumpEmail(
      WidgetTester tester,
      String email, {
      required double width,
      String? displayName = 'ผู้ใช้ทดสอบ',
    }) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = Size(width, 900);
      addTearDown(tester.view.reset);
      repository.emitUser(
        AppAuthUser(id: 'user-a', email: email, displayName: displayName),
      );
      await tester.pump();
      await tester.pumpWidget(
        _host(
          cubit,
          const AccountSheet(),
          textScaler: const TextScaler.linear(2),
        ),
      );
      await tester.pump();
    }

    Scrollbar scrollbar(WidgetTester tester) =>
        tester.widget<Scrollbar>(find.byType(Scrollbar));

    for (final width in [320.0, 360.0]) {
      testWidgets('อีเมลปกติอ่านครบบรรทัดเดียว ตัวอักษร 200% กว้าง $width', (
        tester,
      ) async {
        await pumpEmail(tester, 'somchai@example.com', width: width);

        expect(tester.takeException(), isNull);
        expect(
          tester.widget<Text>(find.text('somchai@example.com')).softWrap,
          isFalse,
        );
        expect(
          scrollbar(tester).thumbVisibility,
          isFalse,
          reason: 'ต้องอ่านครบโดยไม่ต้องเลื่อน',
        );
      });

      testWidgets(
        'อีเมลยาวมากเลื่อนดูจนสุดได้และบอกว่าเลื่อนได้ กว้าง $width',
        (
          tester,
        ) async {
          await pumpEmail(tester, longEmail, width: width);

          expect(tester.takeException(), isNull);
          expect(find.text(longEmail), findsOneWidget);
          expect(scrollbar(tester).thumbVisibility, isTrue);

          final position = tester
              .state<ScrollableState>(
                find
                    .descendant(
                      of: find.byType(Scrollbar),
                      matching: find.byType(Scrollable),
                    )
                    .first,
              )
              .position;
          expect(position.maxScrollExtent, greaterThan(0));
          // กึ่งกลางข้อความอยู่นอกจอ ต้องเริ่มลากจากต้นบรรทัด
          await tester.dragFrom(
            tester.getTopLeft(find.text(longEmail)) + const Offset(20, 10),
            const Offset(-3000, 0),
          );
          await tester.pump(const Duration(milliseconds: 400));
          expect(position.pixels, position.maxScrollExtent);
        },
      );
    }

    testWidgets('screen reader ได้ที่อยู่เต็ม แม้ส่วนท้ายอยู่นอกจอ', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpEmail(tester, longEmail, width: 320);

      expect(find.bySemanticsLabel('อีเมลบัญชี $longEmail'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('กดค้างเลือกได้ และคัดลอกได้อีเมลตรงตามจริงทุกตัวอักษร', (
      tester,
    ) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await pumpEmail(tester, longEmail, width: 320);

      await tester.longPressAt(
        tester.getTopLeft(find.text(longEmail)) + const Offset(20, 10),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(AdaptiveTextSelectionToolbar), findsOneWidget);

      final region = tester.state<SelectableRegionState>(
        find.byType(SelectableRegion),
      )..selectAll(SelectionChangedCause.keyboard);
      await tester.pump();
      // ปุ่มบนแถบเครื่องมือขึ้นกับแพลตฟอร์ม สั่งผ่าน state แน่นอนกว่า
      // ignore: deprecated_member_use
      region.copySelection(SelectionChangedCause.keyboard);
      await tester.pump();

      expect(copied.single, longEmail);
    });

    testWidgets('แถวบัญชีในตั้งค่าอ่านอีเมลครบ ตัวอักษร 200%', (tester) async {
      final handle = tester.ensureSemantics();
      const email = 'somchai@example.com';
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 900);
      addTearDown(tester.view.reset);
      repository.emitUser(
        const AppAuthUser(id: 'user-a', email: email, displayName: 'สมชาย'),
      );
      await tester.pump();
      await tester.pumpWidget(
        _host(
          cubit,
          _accountSettings,
          textScaler: const TextScaler.linear(2),
        ),
      );
      await tester.pump();

      // ขึ้นบรรทัดใหม่หลัง @ แทนการตัดท้ายหรือหักกลางชื่อโดเมน
      final shown = tester.widget<Text>(
        find.text('somchai@\u200Bexample.com'),
      );
      expect(shown.maxLines, 2);
      expect(
        tester
            .getSemantics(find.bySemanticsLabel('บัญชี'))
            .getSemanticsData()
            .value,
        contains(email),
      );
      handle.dispose();
    });

    testWidgets('บัญชีไม่มีชื่อ ไม่แสดงอีเมลซ้ำสองบรรทัด', (tester) async {
      await pumpEmail(
        tester,
        'somchai@example.com',
        width: 320,
        displayName: null,
      );

      expect(find.text('somchai@example.com'), findsOneWidget);
    });

    testWidgets('ย่อหน้าถามเชื่อมข้อมูลไม่มีอีเมลยาวให้หักกลางคำ', (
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
        repository.emitUser(
          const AppAuthUser(
            id: 'user-a',
            email: longEmail,
            displayName: 'ผู้ใช้ทดสอบ',
          ),
        );
        await Future<void>.delayed(Duration.zero);
      });
      await tester.pumpWidget(_host(cubit, const AccountSheet()));
      await tester.pump();

      expect(
        find.textContaining('ข้อมูลทั้งหมดจะเป็นของ ผู้ใช้ทดสอบ'),
        findsOneWidget,
      );
      expect(find.text(longEmail), findsOneWidget);
    });
  });

  group('การ์ดบัญชีบนหน้าตั้งค่า', () {
    testWidgets('Guest มีปุ่มเข้าสู่ระบบ ไม่มีแถวซิงก์และปุ่มออกจากระบบ', (
      tester,
    ) async {
      await tester.pumpWidget(_host(cubit, _accountSettings));

      expect(find.text('Guest'), findsOneWidget);
      expect(find.text('เข้าสู่ระบบด้วย Google ได้ตามต้องการ'), findsOneWidget);
      expect(find.text('เข้าสู่ระบบ'), findsOneWidget);
      _expectAtLeast48(
        tester,
        find.widgetWithText(FilledButton, 'เข้าสู่ระบบ'),
      );
      expect(find.text('ซิงก์ตอนนี้'), findsNothing);
      expect(find.text('ออกจากระบบ'), findsNothing);
    });

    testWidgets('แตะหัวการ์ดของ Guest เปิดแผงบัญชีเดิม', (tester) async {
      await tester.pumpWidget(_host(cubit, _accountSettings));

      await tester.tap(find.bySemanticsLabel('บัญชี'));
      await tester.pumpAndSettle();

      expect(find.byType(AccountSheet), findsOneWidget);
      expect(find.text('ใช้แบบ Guest ต่อได้เต็มรูปแบบ'), findsOneWidget);
    });

    testWidgets('ปุ่มเข้าสู่ระบบเริ่มเข้าสู่ระบบทันที ยกเลิกแล้วบอกในการ์ด', (
      tester,
    ) async {
      repository.signInOutcome = AuthSignInOutcome.cancelled;
      await tester.pumpWidget(_host(cubit, _accountSettings));

      await tester.tap(find.text('เข้าสู่ระบบ'));
      await tester.pump();

      expect(find.byType(AccountSheet), findsNothing);
      expect(find.text('ยกเลิกการเข้าสู่ระบบแล้ว'), findsOneWidget);
      expect(owner.isGuest, isTrue);
    });

    testWidgets('เข้าสู่ระบบไม่สำเร็จ บอกเป็นข้อผิดพลาดและกดใหม่ได้', (
      tester,
    ) async {
      repository.signInError = Exception('offline');
      await tester.pumpWidget(_host(cubit, _accountSettings));

      await tester.tap(find.text('เข้าสู่ระบบ'));
      await tester.pump();

      expect(
        find.text('เข้าสู่ระบบไม่สำเร็จ กรุณาตรวจสอบอินเทอร์เน็ตแล้วลองใหม่'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.ancestor(
                of: find.text('เข้าสู่ระบบ'),
                matching: find.byWidgetPredicate((w) => w is FilledButton),
              ),
            )
            .onPressed,
        isNotNull,
      );
    });

    testWidgets('ระหว่างเข้าสู่ระบบ ปุ่มกดซ้ำไม่ได้', (tester) async {
      final pending = Completer<void>();
      final slow = _SlowSignInRepository(pending.future);
      addTearDown(slow.close);
      final slowCubit = AuthCubit(slow, owner, claims, decisions);
      addTearDown(slowCubit.close);
      await slowCubit.initialize();
      await tester.pumpWidget(_host(slowCubit, _accountSettings));

      await tester.tap(find.text('เข้าสู่ระบบ'));
      await tester.pump();

      expect(find.text('กำลังเข้าสู่ระบบ…'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.ancestor(
                of: find.text('กำลังเข้าสู่ระบบ…'),
                matching: find.byWidgetPredicate((w) => w is FilledButton),
              ),
            )
            .onPressed,
        isNull,
      );
      pending.complete();
      await tester.pump();
    });

    testWidgets('User: ตัวอักษรแรกบนพื้นทึบสี Space', (tester) async {
      repository.emitUser(_signedInUser);
      await tester.pump();
      await tester.pumpWidget(_host(cubit, _accountSettings));

      final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
      expect(avatar.backgroundColor, spaceAccent.hex);
      // ตัวแรกนับเป็นกลุ่มอักขระ สระและวรรณยุกต์ติดมาด้วย
      expect(find.text('ผู้'), findsOneWidget);
      expect(find.text('ผู้ใช้ทดสอบ'), findsOneWidget);
      expect(find.text('user@example.com'), findsOneWidget);
    });

    testWidgets('User ที่มีรูปจาก Google การ์ดยังเป็นตัวอักษรแรกบนสี Space', (
      tester,
    ) async {
      repository.emitUser(
        const AppAuthUser(
          id: 'user-a',
          email: 'user@example.com',
          displayName: 'ผู้ใช้ทดสอบ',
          avatarUrl: 'https://example.com/avatar.png',
        ),
      );
      await tester.pump();
      await tester.pumpWidget(_host(cubit, _accountSettings));

      // รูปของ Google ยังอยู่ในแผงบัญชี การ์ดตามดีไซน์ใช้ตัวอักษรแรก
      expect(find.byType(Image), findsNothing);
      final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
      expect(avatar.backgroundColor, spaceAccent.hex);
    });

    testWidgets('แถวซิงก์บอกทุกสถานะของ SyncCubit', (tester) async {
      repository.emitUser(_signedInUser);
      await tester.pump();
      final pending = Completer<ProjectSyncResult>();
      final sync = SyncCubit.forTest(() => pending.future);
      await tester.pumpWidget(
        _host(cubit, _accountSettings, syncCubit: sync),
      );

      expect(find.text('ยังไม่เคย'), findsOneWidget);
      await tester.tap(find.text('ซิงก์ตอนนี้'));
      await tester.pump();
      expect(find.text('กำลังซิงก์…'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.ancestor(
                of: find.text('ซิงก์ตอนนี้'),
                matching: find.byWidgetPredicate((w) => w is FilledButton),
              ),
            )
            .onPressed,
        isNull,
      );

      pending.complete(const ProjectSyncResult(rejected: 2, skippedOwner: 0));
      await tester.pump();
      final buddhistYear = DateTime.now().year + 543;
      expect(find.textContaining('$buddhistYear'), findsOneWidget);
      expect(find.text('กำลังซิงก์…'), findsNothing);
      expect(find.text('ซิงก์ไม่สำเร็จบางรายการ · 2 รายการ'), findsOneWidget);

      final failing = SyncCubit.forTest(() async => throw Exception('offline'));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        _host(cubit, _accountSettings, syncCubit: failing),
      );
      await tester.tap(find.text('ซิงก์ตอนนี้'));
      await tester.pump();
      await tester.pump();
      expect(find.text('ซิงก์ไม่สำเร็จ · ลองอีกครั้ง'), findsOneWidget);
    });

    for (final (width, scale) in [(390.0, 1.0), (320.0, 1.3)]) {
      testWidgets('ปุ่มซิงก์อยู่ข้างข้อความเมื่อพอ ไม่พอลงไปข้างล่าง '
          '$width × $scale', (tester) async {
        await loadAppFonts();
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = Size(width, 900);
        addTearDown(tester.view.reset);
        repository.emitUser(_signedInUser);
        await tester.pump();
        final sync = SyncCubit.forTest(
          () async => const ProjectSyncResult(rejected: 0, skippedOwner: 0),
        );
        await tester.pumpWidget(
          _host(
            cubit,
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: _accountSettings,
            ),
            syncCubit: sync,
            textScaler: TextScaler.linear(scale),
          ),
        );
        // ซิงก์สำเร็จแล้ววันที่ยาวที่สุด
        await tester.tap(find.text('ซิงก์ตอนนี้'));
        await tester.pump();
        await tester.pump();

        expect(tester.takeException(), isNull);
        final button = tester.getRect(find.text('ซิงก์ตอนนี้'));
        final when = tester.getRect(find.text('ซิงก์ล่าสุด'));
        if (width == 390) {
          expect(button.left, greaterThan(when.right));
        } else {
          expect(button.top, greaterThan(when.bottom));
        }
        // วันที่ไม่ถูกบีบจนขึ้นสองบรรทัด
        final date = tester.renderObject<RenderParagraph>(
          find.textContaining('${DateTime.now().year + 543}'),
        );
        expect(
          date.getBoxesForSelection(
            TextSelection(
              baseOffset: 0,
              extentOffset: date.text.toPlainText().length,
            ),
          ).map((box) => box.top).toSet(),
          hasLength(1),
        );
      });
    }

    testWidgets('ออกจากระบบไม่สำเร็จ บอกใต้ปุ่ม ไม่ซ้ำในการ์ด', (
      tester,
    ) async {
      repository
        ..emitUser(_signedInUser)
        ..signOutError = Exception('offline');
      await tester.pump();
      await tester.pumpWidget(_host(cubit, _accountSettings));

      await tester.tap(find.text('ออกจากระบบ'));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'ออกจากระบบ'));
      await tester.pump();
      await tester.pump();

      final message = find.text('ออกจากระบบไม่สำเร็จ กรุณาลองใหม่');
      expect(message, findsOneWidget);
      expect(
        tester.getRect(message).top,
        greaterThan(tester.getRect(find.text('ออกจากระบบ')).bottom),
      );
    });
  });
}
