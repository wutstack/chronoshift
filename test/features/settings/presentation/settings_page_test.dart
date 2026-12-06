import 'package:bloc_test/bloc_test.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/features/auth/domain/auth_session.dart';
import 'package:chronoshifts/features/auth/domain/auth_user.dart';
import 'package:chronoshifts/features/auth/domain/repositories/guest_data_claim_repository.dart';
import 'package:chronoshifts/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:chronoshifts/features/export/domain/export_file_saver.dart';
import 'package:chronoshifts/features/export/domain/repositories/export_repository.dart';
import 'package:chronoshifts/features/export/presentation/cubit/export_cubit.dart';
import 'package:chronoshifts/features/import/domain/import_file_picker.dart';
import 'package:chronoshifts/features/import/domain/repositories/import_repository.dart';
import 'package:chronoshifts/features/import/presentation/cubit/import_cubit.dart';
import 'package:chronoshifts/features/settings/domain/repositories/settings_repository.dart';
import 'package:chronoshifts/features/settings/domain/theme_preference.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/sub_visibility_cubit.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/theme_cubit.dart';
import 'package:chronoshifts/features/settings/presentation/pages/settings_page.dart';
import 'package:chronoshifts/features/sync/data/project_sync_service.dart';
import 'package:chronoshifts/features/sync/presentation/sync_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../core/widgets/text_width_test.dart' show NonlinearScaler;
import '../../../helpers/app_fonts.dart';

class _MockAuthCubit extends MockCubit<AuthState> implements AuthCubit {}

/// หน้านี้ไม่ได้สั่งส่งออก/นำเข้าในเทสต์ชุดนี้
class _Unused
    implements
        ExportRepository,
        ExportFileSaver,
        ImportRepository,
        ImportFilePicker {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _MemorySettings implements SettingsRepository {
  ThemePreference theme = ThemePreference.system;
  bool hideSub = false;

  @override
  Future<ThemePreference> readThemePreference() async => theme;

  @override
  Future<void> saveThemePreference(ThemePreference preference) async =>
      theme = preference;

  @override
  Future<bool> readHideSub() async => hideSub;

  @override
  Future<void> saveHideSub({required bool hidden}) async => hideSub = hidden;
}

const _user = AppAuthUser(
  id: 'user-a',
  email: 'somchai.jaidee@example.com',
  displayName: 'สมชาย ใจดี',
);

const _guest = AuthState();
const _signedIn = AuthState(
  user: _user,
  sessionStatus: AppAuthSessionStatus.authenticated,
);

/// คำที่ต้องอยู่บรรทัดเดียวทุกขนาดจอ หักกลางคำแล้วอ่านไม่ออก
const _words = [
  'ตั้งค่า',
  'Guest',
  'เข้าสู่ระบบ',
  'ซิงก์ล่าสุด',
  'ซิงก์ตอนนี้',
  'ข้อมูล',
  'ส่งออกข้อมูล',
  'นำเข้าข้อมูล',
  'ตัว\u2060ตน',
  'การแสดงผล',
  'ตามระบบ',
  'Subscription',
  'แถบ\u2060ล่าง',
  'เกี่ยวกับแอป',
  'เวอร์ชันแอป',
  'ออกจากระบบ',
];

void main() {
  late ThemeCubit themeCubit;
  late SubVisibilityCubit subCubit;

  setUpAll(() async {
    await initializeDateFormatting('th');
    // เช็กเรื่องความกว้างต้องใช้ฟอนต์จริง
    await loadAppFonts();
  });

  setUp(() {
    final settings = _MemorySettings();
    themeCubit = ThemeCubit(settings);
    subCubit = SubVisibilityCubit(settings);
  });

  tearDown(() async {
    await themeCubit.close();
    await subCubit.close();
  });

  Future<void> pump(
    WidgetTester tester, {
    AuthState auth = _signedIn,
    ThemeData? theme,
    double width = 390,
    TextScaler scaler = TextScaler.noScaling,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = Size(width, 800);
    addTearDown(tester.view.reset);
    final authCubit = _MockAuthCubit();
    whenListen(authCubit, const Stream<AuthState>.empty(), initialState: auth);
    final unused = _Unused();

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>.value(value: authCubit),
          BlocProvider(
            create: (_) => SyncCubit.forTest(
              () async => const ProjectSyncResult(rejected: 0, skippedOwner: 0),
            ),
          ),
          BlocProvider.value(value: themeCubit),
          BlocProvider.value(value: subCubit),
          BlocProvider(create: (_) => ExportCubit(unused, unused)),
          BlocProvider(create: (_) => ImportCubit(unused, unused)),
        ],
        child: MaterialApp(
          theme: theme ?? buildLightTheme(),
          locale: const Locale('th'),
          supportedLocales: const [Locale('th')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: scaler),
            child: child!,
          ),
          home: const SettingsView(),
        ),
      ),
    );
    await tester.pump();
  }

  /// [word] ทุกที่ที่อยู่บนจออยู่บรรทัดเดียว
  void expectWordsWhole(WidgetTester tester) {
    final paragraphs = tester.allRenderObjects.whereType<RenderParagraph>();
    for (final paragraph in paragraphs) {
      final full = paragraph.text.toPlainText();
      for (final word in _words) {
        final at = full.indexOf(word);
        if (at < 0) continue;
        final lines = paragraph
            .getBoxesForSelection(
              TextSelection(baseOffset: at, extentOffset: at + word.length),
            )
            .map((box) => box.top.round())
            .toSet();
        expect(lines, hasLength(1), reason: '"$word" ใน "$full" หักกลางคำ');
      }
    }
  }

  group('จอแคบและตัวอักษรใหญ่', () {
    final scalers = {
      '1.0': TextScaler.noScaling,
      '1.3': const TextScaler.linear(1.3),
      '1.3 ไม่เป็นเส้นตรง': const NonlinearScaler(),
    };
    final themes = {'สว่าง': buildLightTheme(), 'มืด': buildDarkTheme()};
    final auths = {'User': _signedIn, 'Guest': _guest};

    for (final width in [320.0, 360.0]) {
      for (final MapEntry(key: scaleName, value: scaler) in scalers.entries) {
        for (final MapEntry(key: themeName, value: theme) in themes.entries) {
          for (final MapEntry(key: who, value: auth) in auths.entries) {
            testWidgets(
              '$who ธีม$themeName $width × $scaleName ไม่ล้น ไม่ตัด ไม่หักคำ',
              (tester) async {
                await pump(
                  tester,
                  auth: auth,
                  theme: theme,
                  width: width,
                  scaler: scaler,
                );

                expect(tester.takeException(), isNull);
                final cut = tester.allRenderObjects
                    .whereType<RenderParagraph>()
                    .where((paragraph) => paragraph.didExceedMaxLines)
                    .map((paragraph) => paragraph.text.toPlainText());
                expect(cut, isEmpty);
                expectWordsWhole(tester);
              },
            );
          }
        }
      }
    }
  });

  group('ธีม', () {
    testWidgets('จอกว้างพอ สามช่องเรียงแถวเดียว ไอคอนอยู่บนชื่อ', (
      tester,
    ) async {
      await pump(tester);

      final system = tester.getRect(find.text('ตามระบบ'));
      final dark = tester.getRect(find.text('มืด'));
      expect(dark.center.dy, closeTo(system.center.dy, 0.5));
      expect(dark.left, greaterThan(system.right));
      final icon = tester.getRect(find.byIcon(Icons.contrast_rounded));
      expect(icon.bottom, lessThanOrEqualTo(system.top));
    });

    testWidgets('สามช่องกว้างเท่ากันเต็มแถว ไม่หดตามความยาวชื่อ', (
      tester,
    ) async {
      await pump(tester);

      // พื้นของช่องคือ Container ที่ใกล้ชื่อที่สุด
      Rect tile(String label) => tester.getRect(
        find
            .ancestor(of: find.text(label), matching: find.byType(Container))
            .first,
      );
      final system = tile('ตามระบบ');
      final light = tile('สว่าง');
      final dark = tile('มืด');
      expect(light.width, closeTo(system.width, 0.5));
      expect(dark.width, closeTo(system.width, 0.5));
      // ระยะห่างระหว่างช่อง 8 ตามดีไซน์
      expect(light.left - system.right, closeTo(8, 0.5));
      expect(dark.left - light.right, closeTo(8, 0.5));
    });

    testWidgets('จอแคบจนชื่อไม่พอ เรียงลงมาแทนการย่อ', (tester) async {
      await pump(tester, width: 320, scaler: const TextScaler.linear(2));

      final system = tester.getRect(find.text('ตามระบบ'));
      final light = tester.getRect(find.text('สว่าง'));
      expect(light.top, greaterThan(system.bottom));
      expect(tester.takeException(), isNull);
    });

    testWidgets('ช่องที่เลือกพื้นทึบสี Space และ screen reader รู้ว่าเลือก', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester);

      await tester.tap(find.text('มืด'));
      await tester.pump();

      expect(themeCubit.state, ThemePreference.dark);
      final fill = tester.widget<Container>(
        find
            .ancestor(of: find.text('มืด'), matching: find.byType(Container))
            .first,
      );
      expect((fill.decoration! as BoxDecoration).color, spaceAccent.hex);
      expect(
        tester.getSemantics(find.text('มืด')),
        isSemantics(isSelected: true, isButton: true, hasTapAction: true),
      );
      expect(
        tester.getSemantics(find.text('สว่าง')),
        isSemantics(isSelected: false, isButton: true, hasTapAction: true),
      );
      handle.dispose();
    });
  });

  group('บัญชี', () {
    testWidgets('User: ปุ่มออกจากระบบอยู่ท้ายหน้า ต่อจากเกี่ยวกับแอป', (
      tester,
    ) async {
      await pump(tester);

      expect(find.text('ซิงก์ตอนนี้'), findsOneWidget);
      final signOut = tester.getRect(find.text('ออกจากระบบ'));
      expect(
        signOut.top,
        greaterThan(tester.getRect(find.text('1.0.0')).bottom),
      );
    });

    testWidgets('Guest: ไม่มีแถวซิงก์และปุ่มออกจากระบบ', (tester) async {
      await pump(tester, auth: _guest);

      expect(find.text('เข้าสู่ระบบ'), findsOneWidget);
      expect(find.text('ซิงก์ตอนนี้'), findsNothing);
      expect(find.text('ออกจากระบบ'), findsNothing);
    });

    testWidgets('ต้องเข้าสู่ระบบอีกครั้ง บอกบนการ์ดพร้อมปุ่มเข้าสู่ระบบ', (
      tester,
    ) async {
      await pump(
        tester,
        auth: const AuthState(
          sessionStatus: AppAuthSessionStatus.revoked,
          message: 'เซสชันของบัญชีนี้สิ้นสุดแล้ว',
        ),
      );

      expect(
        find.text('ต้องเข้าสู่ระบบอีกครั้งเพื่อเข้าถึงข้อมูลของบัญชีเดิม'),
        findsOneWidget,
      );
      expect(find.text('เข้าสู่ระบบ'), findsOneWidget);
      // บรรทัดรองบอกแล้ว ไม่พูดซ้ำ
      expect(find.text('เซสชันของบัญชีนี้สิ้นสุดแล้ว'), findsNothing);
    });

    testWidgets('รอตัดสินใจเชื่อมข้อมูล Guest มีแถวเชื่อมแทนแถวซิงก์', (
      tester,
    ) async {
      await pump(
        tester,
        auth: const AuthState(
          user: _user,
          sessionStatus: AppAuthSessionStatus.authenticated,
          guestDecisionPending: true,
          guestData: GuestDataSummary(
            projects: 1,
            tasks: 0,
            events: 0,
            subscriptions: 0,
          ),
        ),
      );

      expect(find.text('เชื่อมข้อมูล Guest'), findsOneWidget);
      expect(find.text('ซิงก์ตอนนี้'), findsNothing);
      expect(find.text('ออกจากระบบ'), findsNothing);
    });

    testWidgets('ออฟไลน์อยู่ บอกในการ์ดบัญชี', (tester) async {
      await pump(
        tester,
        auth: const AuthState(
          user: _user,
          sessionStatus: AppAuthSessionStatus.offline,
          message: 'ออฟไลน์อยู่ ข้อมูลในเครื่องของบัญชีนี้ยังใช้งานได้',
        ),
      );

      final message = find.text(
        'ออฟไลน์อยู่ ข้อมูลในเครื่องของบัญชีนี้ยังใช้งานได้',
      );
      expect(message, findsOneWidget);
      expect(
        tester.getRect(message).bottom,
        lessThan(tester.getRect(find.text('ข้อมูล')).top),
      );
    });
  });

  testWidgets('หน้าไม่ใช่รายการ screen reader ไม่บอกลำดับหรือจำนวน', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pump(tester);

    final counted = <SemanticsNode>[];
    bool visit(SemanticsNode node) {
      final data = node.getSemanticsData();
      if (data.scrollChildCount != null || node.indexInParent != null) {
        counted.add(node);
      }
      node.visitChildren(visit);
      return true;
    }

    final owner = tester.binding.renderViews.first.owner!.semanticsOwner!;
    visit(owner.rootSemanticsNode!);
    expect(counted, isEmpty);
    semantics.dispose();
  });

  testWidgets('ปุ่มกลับเป็นวงกลมมุมซ้ายบน เป้าแตะอย่างน้อย 48', (tester) async {
    await pump(tester);

    final back = find.bySemanticsLabel('กลับ');
    final rect = tester.getRect(back);
    expect(rect.width, greaterThanOrEqualTo(48));
    expect(rect.height, greaterThanOrEqualTo(48));
    expect(rect.left, lessThan(20));
    expect(rect.bottom, lessThan(tester.getRect(find.text('ตั้งค่า')).top));
  });
}
