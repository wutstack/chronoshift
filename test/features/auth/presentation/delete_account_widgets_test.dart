import 'dart:async';

import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/features/auth/domain/auth_session.dart';
import 'package:chronoshifts/features/auth/domain/auth_user.dart';
import 'package:chronoshifts/features/auth/domain/repositories/auth_repository.dart';
import 'package:chronoshifts/features/auth/domain/repositories/guest_claim_decision_store.dart';
import 'package:chronoshifts/features/auth/domain/repositories/guest_data_claim_repository.dart';
import 'package:chronoshifts/features/auth/domain/repositories/local_account_data_repository.dart';
import 'package:chronoshifts/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:chronoshifts/features/auth/presentation/widgets/account_sheet.dart';
import 'package:chronoshifts/features/auth/presentation/widgets/delete_account_sheet.dart';
import 'package:chronoshifts/features/export/domain/export_file_saver.dart';
import 'package:chronoshifts/features/export/domain/repositories/export_repository.dart';
import 'package:chronoshifts/features/export/presentation/cubit/export_cubit.dart';
import 'package:chronoshifts/features/sync/data/project_sync_service.dart';
import 'package:chronoshifts/features/sync/presentation/sync_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

class _FakeAuthRepository implements AuthRepository {
  AppAuthSession session = const AppAuthSession.signedOut();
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

  @override
  Future<AppAuthSession> refreshSession() async => session;

  @override
  Future<AuthSignInOutcome> signInWithGoogle() async =>
      AuthSignInOutcome.success;

  @override
  Future<void> signOut() async => emitSession(const AppAuthSession.signedOut());

  /// เหมือนของจริง: ลบบน server แล้วล้าง session ซึ่งแจ้งออกมาเป็น revoked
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

class _NoGuestData implements GuestDataClaimRepository {
  GuestDataSummary summary = const GuestDataSummary(
    projects: 0,
    tasks: 0,
    events: 0,
    subscriptions: 0,
  );

  @override
  Future<GuestDataSummary> inspectGuestData() async => summary;

  @override
  Future<void> claimAll(String userId) async {}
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

class _LocalData implements LocalAccountDataRepository {
  final deleted = <String>[];

  @override
  Future<void> deleteAllOf(String userId) async => deleted.add(userId);
}

class _ExportRepository implements ExportRepository {
  int calls = 0;

  @override
  Future<String> exportJson() async {
    calls++;
    return '{"format":"chronoshifts-export"}';
  }
}

class _Saver implements ExportFileSaver {
  @override
  Future<ExportSaveResult> saveJson({
    required String fileName,
    required String contents,
  }) async => ExportSaveResult.saved;
}

const _user = AppAuthUser(
  id: 'user-a',
  email: 'user@example.com',
  displayName: 'ผู้ใช้ทดสอบ',
);

Widget _host(
  AuthCubit cubit, {
  TextScaler textScaler = TextScaler.noScaling,
  bool disableAnimations = true,
}) {
  return MultiBlocProvider(
    providers: [
      BlocProvider.value(value: cubit),
      BlocProvider(
        create: (_) => SyncCubit.forTest(
          () async => const ProjectSyncResult(rejected: 0, skippedOwner: 0),
        ),
      ),
    ],
    child: MaterialApp(
      theme: buildLightTheme(),
      // ครอบทั้งแอป sheet ที่เปิดบน Navigator รากจะได้ค่าเดียวกัน
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: disableAnimations,
          textScaler: textScaler,
        ),
        child: child!,
      ),
      home: const Scaffold(body: AccountSheet()),
    ),
  );
}

final Finder _deleteRow = find.bySemanticsLabel('ลบบัญชี');
final Finder _sheet = find.byType(DeleteAccountSheet);

/// ข้อความใน sheet ลบบัญชี ไม่นับแผงบัญชีที่อยู่ข้างใต้
Finder _inSheet(String text) =>
    find.descendant(of: _sheet, matching: find.text(text));
final Finder _deleteButton = find.widgetWithText(FilledButton, 'ลบบัญชีถาวร');

FilledButton _filled(WidgetTester tester, String label) =>
    tester.widget<FilledButton>(find.widgetWithText(FilledButton, label));

void main() {
  late ActiveOwner owner;
  late _FakeAuthRepository repository;
  late _NoGuestData claims;
  late _LocalData localData;
  late _ExportRepository exports;
  late AuthCubit cubit;

  setUpAll(() async {
    await initializeDateFormatting('th');
  });

  setUp(() async {
    owner = ActiveOwner();
    repository = _FakeAuthRepository();
    claims = _NoGuestData();
    localData = _LocalData();
    exports = _ExportRepository();
    await getIt.reset();
    getIt.registerFactory<ExportCubit>(() => ExportCubit(exports, _Saver()));
    cubit = AuthCubit(
      repository,
      owner,
      claims,
      _Decisions(),
      localAccountData: localData,
    );
    await cubit.initialize();
  });

  tearDown(() async {
    await cubit.close();
    await repository.close();
    await owner.close();
    await getIt.reset();
  });

  /// ต้องเรียกก่อน pumpWidget: ตัวฟัง session ของ cubit ผูกไว้ตั้งแต่ setUp
  /// นอก fake async ถ้าเปลี่ยนหลังวาดจอแล้ว จอจะไม่ได้รับ state ใหม่
  void signIn(AppAuthSession session) => repository.emitSession(session);

  Future<void> openFlow(WidgetTester tester) async {
    await tester.tap(_deleteRow);
    await tester.pumpAndSettle();
  }

  Future<void> goToConfirm(WidgetTester tester) async {
    await openFlow(tester);
    await tester.tap(find.text('ต่อไป'));
    await tester.pumpAndSettle();
  }

  testWidgets('Guest ไม่เห็นปุ่มลบบัญชี', (tester) async {
    await tester.pumpWidget(_host(cubit));

    expect(find.text('ลบบัญชี'), findsNothing);
  });

  testWidgets('ยังไม่ได้ตัดสินใจเรื่องข้อมูล Guest ไม่เห็นปุ่มลบบัญชี', (
    tester,
  ) async {
    claims.summary = const GuestDataSummary(
      projects: 1,
      tasks: 0,
      events: 0,
      subscriptions: 0,
      fingerprint: 'guest',
    );
    await tester.pumpWidget(_host(cubit));
    await cubit.signInWithGoogle();
    await tester.runAsync(() async {
      repository.emitSession(const AppAuthSession.authenticated(_user));
      await Future<void>.delayed(Duration.zero);
    });
    await tester.pump();

    expect(cubit.state.needsGuestDecision, isTrue);
    expect(find.text('ลบบัญชี'), findsNothing);
  });

  testWidgets('ออฟไลน์ แถวลบบัญชีบอกเหตุผลและกดไม่ได้', (tester) async {
    signIn(const AppAuthSession.offline(_user));
    await tester.pumpWidget(_host(cubit));

    expect(
      find.text('ออฟไลน์อยู่ ต้องเชื่อมต่ออินเทอร์เน็ตก่อนจึงจะลบบัญชีได้'),
      findsOneWidget,
    );
    await tester.tap(find.text('ลบบัญชี'));
    await tester.pumpAndSettle();

    expect(find.text('สิ่งที่จะถูกลบถาวร'), findsNothing);
    expect(repository.deleteAccountCalls, 0);
  });

  testWidgets(
    'อธิบายสิ่งที่จะถูกลบ → เสนอส่งออก → ยืนยันซ้ำ → ลบ แล้วกลับเป็น Guest',
    (tester) async {
      signIn(const AppAuthSession.authenticated(_user));
      await tester.pumpWidget(_host(cubit));
      expect(find.text('ลบบัญชีและข้อมูลของบัญชีนี้ถาวร'), findsOneWidget);

      await openFlow(tester);
      expect(find.text('สิ่งที่จะถูกลบถาวร'), findsOneWidget);
      expect(find.text('สิ่งที่ไม่ถูกลบ'), findsOneWidget);
      expect(
        find.text('ข้อมูล Guest และบัญชีอื่นบนเครื่องนี้'),
        findsOneWidget,
      );
      expect(find.text('เก็บสำเนาไว้ก่อนไหม?'), findsOneWidget);
      expect(_deleteButton, findsNothing);

      await tester.tap(find.text('ต่อไป'));
      await tester.pumpAndSettle();
      expect(find.text('ยืนยันการลบบัญชี'), findsOneWidget);
      // ยังไม่ติ๊กว่าเข้าใจ ปุ่มลบยังกดไม่ได้
      expect(_filled(tester, 'ลบบัญชีถาวร').onPressed, isNull);
      await tester.tap(_deleteButton, warnIfMissed: false);
      await tester.pump();
      expect(repository.deleteAccountCalls, 0);

      await tester.tap(find.text('ฉันเข้าใจว่าบัญชีและข้อมูลจะถูกลบถาวร'));
      await tester.pump();
      await tester.tap(_deleteButton);
      await tester.pumpAndSettle();

      expect(repository.deleteAccountCalls, 1);
      expect(localData.deleted, ['user-a']);
      expect(owner.isGuest, isTrue);
      expect(find.text('ยืนยันการลบบัญชี'), findsNothing);
      expect(find.text('ลบบัญชีแล้ว ตอนนี้ใช้แอปแบบ Guest'), findsOneWidget);
      expect(find.text('เข้าสู่ระบบด้วย Google'), findsOneWidget);
    },
  );

  testWidgets('ระหว่างลบ ปุ่มทุกปุ่มปิดและบอกว่ากำลังลบ', (tester) async {
    final gate = Completer<void>();
    repository.deleteAccountCompleter = gate;
    signIn(const AppAuthSession.authenticated(_user));
    await tester.pumpWidget(_host(cubit));
    await goToConfirm(tester);
    await tester.tap(find.text('ฉันเข้าใจว่าบัญชีและข้อมูลจะถูกลบถาวร'));
    await tester.pump();

    await tester.tap(_deleteButton);
    await tester.pump();

    expect(find.text('กำลังลบบัญชี…'), findsOneWidget);
    expect(_filled(tester, 'กำลังลบบัญชี…').onPressed, isNull);
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'ย้อนกลับ'),
          )
          .onPressed,
      isNull,
    );

    gate.complete();
    await tester.pumpAndSettle();
    expect(owner.isGuest, isTrue);
  });

  testWidgets('ยกเลิกที่ขั้นอธิบาย ไม่ลบอะไร', (tester) async {
    signIn(const AppAuthSession.authenticated(_user));
    await tester.pumpWidget(_host(cubit));
    await openFlow(tester);

    await tester.tap(find.text('ยกเลิก'));
    await tester.pumpAndSettle();

    expect(find.text('สิ่งที่จะถูกลบถาวร'), findsNothing);
    expect(repository.deleteAccountCalls, 0);
    expect(owner.userId, 'user-a');
  });

  testWidgets('ย้อนกลับจากขั้นยืนยัน แล้วปิด ไม่ลบอะไร', (tester) async {
    signIn(const AppAuthSession.authenticated(_user));
    await tester.pumpWidget(_host(cubit));
    await goToConfirm(tester);
    await tester.tap(find.text('ฉันเข้าใจว่าบัญชีและข้อมูลจะถูกลบถาวร'));
    await tester.pump();

    await tester.tap(find.text('ย้อนกลับ'));
    await tester.pumpAndSettle();
    expect(find.text('สิ่งที่จะถูกลบถาวร'), findsOneWidget);
    await tester.tap(find.text('ยกเลิก'));
    await tester.pumpAndSettle();

    expect(repository.deleteAccountCalls, 0);
    expect(owner.userId, 'user-a');
  });

  testWidgets('server ไม่ยืนยัน บอกผลและลองอีกครั้งได้ ข้อมูลยังอยู่', (
    tester,
  ) async {
    repository.deleteAccountError = Exception('PostgrestException 500');
    signIn(const AppAuthSession.authenticated(_user));
    await tester.pumpWidget(_host(cubit));
    await goToConfirm(tester);
    await tester.tap(find.text('ฉันเข้าใจว่าบัญชีและข้อมูลจะถูกลบถาวร'));
    await tester.pump();

    await tester.tap(_deleteButton);
    await tester.pumpAndSettle();

    const failure =
        'ลบบัญชีไม่สำเร็จ บัญชีและข้อมูลยังอยู่ครบ '
        'กรุณาตรวจ\u2060สอบอินเทอร์เน็ตแล้วลองอีกครั้ง';
    expect(_inSheet(failure), findsOneWidget);
    expect(
      find.descendant(
        of: _sheet,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.liveRegion == true &&
              widget.child is Text &&
              (widget.child! as Text).data == failure,
        ),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Exception'), findsNothing);
    expect(localData.deleted, isEmpty);
    expect(owner.userId, 'user-a');

    repository.deleteAccountError = null;
    await tester.tap(find.widgetWithText(FilledButton, 'ลองอีกครั้ง'));
    await tester.pumpAndSettle();

    expect(repository.deleteAccountCalls, 2);
    expect(owner.isGuest, isTrue);
  });

  testWidgets('ปิดขั้นตอนหลังลบไม่สำเร็จ ข้อความผิดพลาดไม่ค้าง', (
    tester,
  ) async {
    repository.deleteAccountError = Exception('offline');
    signIn(const AppAuthSession.authenticated(_user));
    await tester.pumpWidget(_host(cubit));
    await goToConfirm(tester);
    await tester.tap(find.text('ฉันเข้าใจว่าบัญชีและข้อมูลจะถูกลบถาวร'));
    await tester.pump();
    await tester.tap(_deleteButton);
    await tester.pumpAndSettle();

    await tester.tap(find.text('ย้อนกลับ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ยกเลิก'));
    await tester.pumpAndSettle();

    expect(cubit.state.status, AuthActionStatus.idle);
    expect(find.textContaining('ลบบัญชีไม่สำเร็จ'), findsNothing);
  });

  testWidgets('ส่งออกข้อมูลจากขั้นตอนลบบัญชีได้', (tester) async {
    signIn(const AppAuthSession.authenticated(_user));
    await tester.pumpWidget(_host(cubit));
    await openFlow(tester);

    final export = find.widgetWithText(OutlinedButton, 'ส่งออกข้อมูล');
    await tester.ensureVisible(export);
    await tester.pumpAndSettle();
    await tester.tap(export);
    await tester.pumpAndSettle();

    expect(exports.calls, 1);
    expect(find.text('ส่งออกข้อมูลแล้ว'), findsOneWidget);
    expect(repository.deleteAccountCalls, 0);
  });

  testWidgets('ตัวอักษรใหญ่ ทุกขั้นไม่ล้น ปุ่มแตะได้อย่างน้อย 48', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    signIn(const AppAuthSession.authenticated(_user));
    await tester.pumpWidget(
      _host(cubit, textScaler: const TextScaler.linear(2)),
    );
    await tester.ensureVisible(_deleteRow);
    await tester.pumpAndSettle();
    expect(tester.getSize(_deleteRow).height, greaterThanOrEqualTo(48));

    await openFlow(tester);
    expect(tester.takeException(), isNull);
    for (final label in ['ยกเลิก', 'ต่อไป']) {
      final size = tester.getSize(find.bySemanticsLabel(label));
      expect(size.height, greaterThanOrEqualTo(48), reason: label);
    }

    await tester.tap(find.text('ต่อไป'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final checkbox = find.byType(CheckboxListTile);
    expect(tester.getSize(checkbox).height, greaterThanOrEqualTo(48));
    for (final label in ['ย้อนกลับ', 'ลบบัญชีถาวร']) {
      final size = tester.getSize(find.bySemanticsLabel(label));
      expect(size.height, greaterThanOrEqualTo(48), reason: label);
    }
  });

  testWidgets('หัวข้อทุกขั้นเป็น heading ที่ TalkBack ประกาศได้', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    signIn(const AppAuthSession.authenticated(_user));
    await tester.pumpWidget(_host(cubit));

    // Android ตั้ง isHeading จาก headingLevel เท่านั้น ไม่ดู flag header
    int headingLevelOf(String text) =>
        tester.getSemantics(_inSheet(text)).getSemanticsData().headingLevel;

    await openFlow(tester);
    expect(headingLevelOf('สิ่งที่จะถูกลบถาวร'), greaterThan(0));
    expect(headingLevelOf('สิ่งที่ไม่ถูกลบ'), greaterThan(0));

    await tester.tap(find.text('ต่อไป'));
    await tester.pumpAndSettle();
    expect(headingLevelOf('ยืนยันการลบบัญชี'), greaterThan(0));
    semantics.dispose();
  });

  testWidgets('screen reader อ่านหัวข้อ ช่องยืนยัน และสถานะปุ่มได้', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    signIn(const AppAuthSession.authenticated(_user));
    await tester.pumpWidget(_host(cubit));

    expect(
      tester.getSemantics(_deleteRow),
      isSemantics(
        label: 'ลบบัญชี',
        isButton: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );

    await goToConfirm(tester);
    expect(
      tester.getSemantics(find.text('ยืนยันการลบบัญชี')),
      isSemantics(label: 'ยืนยันการลบบัญชี', isHeader: true),
    );
    expect(
      tester.getSemantics(find.byType(Checkbox)),
      isSemantics(
        label: 'ฉันเข้าใจว่าบัญชีและข้อมูลจะถูกลบถาวร',
        hasCheckedState: true,
        isChecked: false,
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('ลบบัญชีถาวร')),
      isSemantics(isButton: true, isEnabled: false),
    );

    await tester.tap(find.text('ฉันเข้าใจว่าบัญชีและข้อมูลจะถูกลบถาวร'));
    await tester.pump();
    expect(
      tester.getSemantics(find.bySemanticsLabel('ลบบัญชีถาวร')),
      isSemantics(isButton: true, isEnabled: true, hasTapAction: true),
    );
    semantics.dispose();
  });

  testWidgets('ลดการเคลื่อนไหว เปลี่ยนขั้นทันทีไม่มีอนิเมชัน', (tester) async {
    signIn(const AppAuthSession.authenticated(_user));
    await tester.pumpWidget(_host(cubit));
    await openFlow(tester);

    await tester.tap(find.text('ต่อไป'));
    await tester.pump();

    expect(find.text('ยืนยันการลบบัญชี'), findsOneWidget);
    expect(find.text('สิ่งที่จะถูกลบถาวร'), findsNothing);
  });

  testWidgets('ขั้นใหม่จางเข้าแทนขั้นเดิม ไม่วาดสองขั้นซ้อน', (tester) async {
    signIn(const AppAuthSession.authenticated(_user));
    await tester.pumpWidget(_host(cubit, disableAnimations: false));
    await openFlow(tester);

    await tester.tap(find.text('ต่อไป'));
    await tester.pump();
    await tester.pump(motionPage * 0.4);

    expect(find.text('ยืนยันการลบบัญชี'), findsOneWidget);
    expect(find.text('สิ่งที่จะถูกลบถาวร'), findsNothing);
    final fade = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: find.text('ยืนยันการลบบัญชี'),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    expect(fade.opacity.value, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(fade.opacity.value, 1);
  });

  testWidgets('ปิดแอประหว่างเปลี่ยนขั้น ไม่มีอะไรค้าง', (tester) async {
    signIn(const AppAuthSession.authenticated(_user));
    await tester.pumpWidget(_host(cubit, disableAnimations: false));
    await openFlow(tester);

    await tester.tap(find.text('ต่อไป'));
    await tester.pump();
    await tester.pump(motionPage * 0.4);
    expect(tester.hasRunningAnimations, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });

  testWidgets('ลดการเคลื่อนไหว ไม่สั่นตอนแตะ', (tester) async {
    final haptics = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') haptics.add(call);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    signIn(const AppAuthSession.authenticated(_user));
    await tester.pumpWidget(_host(cubit));
    await goToConfirm(tester);
    expect(haptics, isEmpty);

    await tester.pumpWidget(_host(cubit, disableAnimations: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ย้อนกลับ'));
    await tester.pumpAndSettle();
    expect(haptics, isNotEmpty);
  });
}
