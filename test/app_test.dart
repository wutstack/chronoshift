import 'package:chronoshifts/app.dart';
import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/sub_visibility_cubit.dart';
import 'package:chronoshifts/features/settings/presentation/pages/settings_page.dart';
import 'package:chronoshifts/features/shell/widgets/lens_nav_bar.dart';
import 'package:chronoshifts/features/space/presentation/pages/space_page.dart';
import 'package:chronoshifts/features/splash/presentation/pages/splash_page.dart';
import 'package:chronoshifts/features/sub/presentation/pages/sub_page.dart';
import 'package:chronoshifts/features/time/presentation/cubit/day_cubit.dart';
import 'package:chronoshifts/features/time/presentation/pages/time_page.dart';
import 'package:chronoshifts/features/time/presentation/widgets/time_view_toggle.dart';
import 'package:chronoshifts/features/today/presentation/pages/today_page.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'helpers/app_widget_fixture.dart';

/// เปิดแอปแล้วรอจน splash พาเข้า Today แล้วไป Space
Future<void> pumpToSpace(WidgetTester tester) async {
  await tester.pumpWidget(const ChronoShiftApp());
  await tester.pump(SplashPage.total + const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 500));
  await tapLens(tester, Lens.space);
}

Color? decorationColorOf(WidgetTester tester, Finder icon) {
  final container = tester.widget<Container>(
    find.ancestor(of: icon, matching: find.byType(Container)).first,
  );
  return (container.decoration! as BoxDecoration).color;
}

AppTokens tokensOf(WidgetTester tester, Finder of) =>
    Theme.of(tester.element(of)).extension<AppTokens>()!;

void main() {
  setUpAll(() async {
    await initializeDateFormatting('th');
  });

  setUp(() async {
    await getIt.reset();
    // ฐานข้อมูลในหน่วยความจำ ไม่ต้องพึ่ง path_provider ที่ไม่มีใน widget test
    configureDependencies(database: AppDatabase(NativeDatabase.memory()));
  });

  group('การเปิดแอป', () {
    appTestWidgets('เริ่มที่ splash แล้วเข้า Today เองเมื่อครบเวลา', (
      tester,
    ) async {
      await tester.pumpWidget(const ChronoShiftApp());

      expect(find.byType(SplashPage), findsOneWidget);
      expect(find.byType(TodayPage), findsNothing);

      await tester.pump(SplashPage.total + const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(SplashPage), findsNothing);
      expect(find.byType(TodayPage), findsOneWidget);
      expect(find.byType(SpacePage), findsNothing);
    });

    appTestWidgets('ปิดอนิเมชันไว้ ก็ยังเข้า Today ได้', (tester) async {
      tester.view.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.view.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );

      await tester.pumpWidget(const ChronoShiftApp());
      // ไม่ต้องรอครบ 2 วินาทีของ splash — เฟรมแรกยิง timer ที่หน่วงศูนย์
      // แล้วที่เหลือคือเวลาเปลี่ยนหน้าเท่านั้น (ไม่มีอนิเมชันวนให้ค้าง)
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.byType(TodayPage), findsOneWidget);
    });

    appTestWidgets('ปิดอนิเมชันไว้ splash ไม่เต้นและไม่จาง เข้า Today ทันที', (
      tester,
    ) async {
      tester.view.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.view.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );

      await tester.pumpWidget(const ChronoShiftApp());
      expect(tester.hasRunningAnimations, isFalse);
      // วาดเฟรมต่อโดยไม่ให้เวลาเดิน — ถ้าต้องรอจุดเต้นหรือจางออก จะไม่ถึง
      for (var frame = 0; frame < 10; frame++) {
        if (find.byType(TodayPage).evaluate().isNotEmpty) break;
        await tester.pump(Duration.zero);
      }

      // เปลี่ยนหน้าจาก splash เข้า Today ไม่มีอนิเมชันค้างอยู่ด้วย
      expect(find.byType(TodayPage), findsOneWidget);
      expect(find.byType(SplashPage), findsNothing);
      expect(tester.hasRunningAnimations, isFalse);
    });

    for (final (name, at) in [
      ('ระหว่างจุดเต้น', splashFadeStart * 0.5),
      ('ระหว่างจางออก', splashFadeStart + motionSplashFade * 0.5),
      ('ระหว่างเปลี่ยนหน้าเข้า Today', SplashPage.total + motionPage * 0.5),
    ]) {
      appTestWidgets('ปิดแอป$name ไม่มีตัวจับเวลาค้าง', (tester) async {
        await tester.pumpWidget(const ChronoShiftApp());
        await tester.pump(at);
        expect(find.byType(SplashPage), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('การสลับ Lens', () {
    appTestWidgets('แตะแถบล่างแล้วหัวข้อกับป้ายบริบทเปลี่ยนตาม', (
      tester,
    ) async {
      await pumpToSpace(tester);

      expect(find.text(Lens.space.title), findsOneWidget);
      expect(find.text('ค้าง 0 งาน ·'), findsOneWidget);
      expect(find.text('0 โปรเจกต์'), findsOneWidget);

      await tester.tap(find.text(Lens.time.label));
      await tester.pumpAndSettle();

      // Time เปิดมาที่มุมมองนัดหมาย หัวข้อเป็นวันที่ที่เลือก ไม่ใช่ชื่อ Lens
      // (pop-bento ticket 06)
      expect(
        find.text(thaiWeekdayDay(getIt<DayCubit>().state.date)),
        findsOneWidget,
      );
      // Time เปิดมาที่มุมมองนัดหมายเป็นค่าเริ่มต้น — เจาะที่ toggle โดยตรง
      // เพื่อไม่ผูก regression test กับข้อความ subtitle ของ header
      expect(
        find.descendant(
          of: find.byType(TimeViewToggle),
          matching: find.text('นัดหมาย'),
        ),
        findsOneWidget,
      );
      expect(find.text(Lens.space.title), findsNothing);

      await tester.tap(find.text(Lens.sub.label));
      await tester.pumpAndSettle();

      expect(find.text(Lens.sub.title), findsOneWidget);
      expect(find.text('0 รายการ'), findsOneWidget);
    });

    appTestWidgets('Lens ที่ไม่ได้เปิดอยู่ยังอยู่ในต้นไม้ (จำ state ไว้)', (
      tester,
    ) async {
      await pumpToSpace(tester);

      // go_router สร้างสาขาแบบ lazy — สาขาที่ยังไม่เคยเปิดจะยังไม่อยู่ในต้นไม้
      expect(find.byType(SubPage, skipOffstage: false), findsNothing);

      await tester.tap(find.text(Lens.sub.label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Lens.time.label));
      await tester.pumpAndSettle();

      // เปิดครบแล้ว IndexedStack เก็บทุกสาขาไว้ ของเดิมไม่ถูกทิ้งตอนสลับ
      expect(find.byType(TimePage), findsOneWidget);
      expect(find.byType(SpacePage, skipOffstage: false), findsOneWidget);
      expect(find.byType(SubPage, skipOffstage: false), findsOneWidget);
    });

    appTestWidgets('ปุ่ม + พื้นทึบทุก Lens ส่วนช่องที่เลือกเป็นสีของ Lens', (
      tester,
    ) async {
      await pumpToSpace(tester);
      // ในหน้า Space มีปุ่มบวกสองอัน (แถบล่างกับ "+ โปรเจกต์") จึงต้องเจาะจง
      final add = find.descendant(
        of: find.byType(LensNavBar),
        matching: find.byIcon(Icons.add_rounded),
      );
      final t = tokensOf(tester, find.byType(LensNavBar));
      Color? indicator() {
        final box = tester.widget<AnimatedContainer>(
          find.descendant(
            of: find.byType(LensNavBar),
            matching: find.byType(AnimatedContainer),
          ),
        );
        return (box.decoration! as BoxDecoration).color;
      }

      Color? label(Lens lens) => tester
          .widget<Text>(
            find.descendant(
              of: find.byType(LensNavBar),
              matching: find.text(lens.label),
            ),
          )
          .style
          ?.color;

      for (final (lens, accent) in [
        (Lens.space, spaceAccent),
        (Lens.time, timeAccent),
        (Lens.sub, subAccent),
        (Lens.today, todayAccent),
      ]) {
        await tester.tap(find.text(lens.label));
        await tester.pumpAndSettle();
        expect(decorationColorOf(tester, add), t.solid, reason: lens.name);
        expect(indicator(), accent.hex, reason: lens.name);
        expect(label(lens), t.inkOnAccent, reason: lens.name);
      }
    });

    appTestWidgets(
      'ปุ่ม + เปิดฟอร์มของ Lens ที่อยู่ ไม่ใช่ฟอร์มเดียวใช้ทุกที่',
      (
        tester,
      ) async {
        await pumpToSpace(tester);

        final add = find.descendant(
          of: find.byType(LensNavBar),
          matching: find.byIcon(Icons.add_rounded),
        );

        await tester.tap(add);
        await tester.pumpAndSettle();
        expect(find.text('งานใหม่'), findsOneWidget, reason: 'ticket 04');
        Navigator.of(tester.element(find.text('งานใหม่'))).pop();
        await tester.pumpAndSettle();

        await tester.tap(find.text(Lens.time.label));
        await tester.pumpAndSettle();
        await tester.tap(add);
        await tester.pumpAndSettle();
        expect(find.text('นัดหมายใหม่'), findsOneWidget, reason: 'ticket 08');
        Navigator.of(tester.element(find.text('นัดหมายใหม่'))).pop();
        await tester.pumpAndSettle();

        await tester.tap(find.text(Lens.sub.label));
        await tester.pumpAndSettle();
        await tester.tap(add);
        await tester.pumpAndSettle();
        expect(
          find.text('Subscription ใหม่'),
          findsOneWidget,
          reason: 'ticket 10',
        );
        Navigator.of(tester.element(find.text('Subscription ใหม่'))).pop();
        await tester.pumpAndSettle();
      },
    );
  });

  group('system inset', () {
    appTestWidgets('แถบล่างเผื่อทั้ง navigation bar และ gesture inset', (
      tester,
    ) async {
      Future<double> pumpNav({
        double viewPaddingBottom = 0,
        double gestureBottom = 0,
      }) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildLightTheme(),
            home: MediaQuery(
              data: MediaQueryData(
                size: const Size(400, 800),
                viewPadding: EdgeInsets.only(bottom: viewPaddingBottom),
                systemGestureInsets: EdgeInsets.only(bottom: gestureBottom),
              ),
              child: Scaffold(
                body: Align(
                  alignment: Alignment.bottomCenter,
                  child: LensNavBar(
                    lenses: Lens.values,
                    current: Lens.space,
                    onSelect: (_) {},
                    onAdd: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        return tester.getSize(find.byType(LensNavBar)).height;
      }

      final baseHeight = await pumpNav();
      final navigationBarHeight = await pumpNav(viewPaddingBottom: 34);
      final gestureHeight = await pumpNav(gestureBottom: 24);

      expect(navigationBarHeight - baseHeight, 34);
      expect(gestureHeight - baseHeight, 24);
    });
  });

  group('ตั้งค่า', () {
    Future<void> openSettings(WidgetTester tester) async {
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
    }

    /// แตะปุ่มกลับ ซึ่งเลื่อนหายไปด้านบนเมื่อเลื่อนหน้าลงไปแล้ว
    Future<void> tapBack(WidgetTester tester) async {
      await tester.ensureVisible(find.bySemanticsLabel('กลับ'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('กลับ'));
      await tester.pumpAndSettle();
    }

    Future<void> tapOption(WidgetTester tester, Finder option) async {
      await tester.ensureVisible(option);
      await tester.pumpAndSettle();
      await tester.tap(option);
      await tester.pumpAndSettle();
    }

    appTestWidgets(
      'ปุ่มมุมขวาบนเปิดหน้าตั้งค่าเต็มจอ ไม่มีแถบล่าง และมีครบทุกหมวด',
      (tester) async {
        await pumpToSpace(tester);

        expect(find.byIcon(Icons.tune_rounded), findsOneWidget);
        expect(find.byIcon(Icons.settings_outlined), findsNothing);

        final settingsTarget = find.byIcon(Icons.tune_rounded);
        expect(tester.getTopLeft(settingsTarget).dy, greaterThanOrEqualTo(12));

        await tester.tap(settingsTarget);
        await tester.pumpAndSettle();

        expect(find.byType(SettingsPage), findsOneWidget);
        expect(find.byType(LensNavBar), findsNothing);
        expect(find.byType(SpacePage), findsNothing);
        expect(find.text('ตั้งค่า'), findsOneWidget);
        expect(find.bySemanticsLabel('กลับ'), findsOneWidget);
        expect(find.text('Guest'), findsOneWidget);
        expect(find.text('เข้าสู่ระบบ'), findsOneWidget);
        expect(find.text('ตามระบบ'), findsOneWidget);
        expect(find.text('สว่าง'), findsOneWidget);
        expect(find.text('มืด'), findsOneWidget);
        expect(find.text('ส่งออกข้อมูล'), findsOneWidget);
        expect(find.bySemanticsLabel('ส่งออกข้อมูล'), findsOneWidget);
        expect(find.text('นำเข้าข้อมูล'), findsOneWidget);
        expect(find.text('ซ่อนแท็บ Subscription'), findsOneWidget);
        expect(find.text('เวอร์ชันแอป'), findsOneWidget);
        expect(find.text('1.0.0'), findsOneWidget);
        expect(find.text('ออกจากระบบ'), findsNothing);
        expect(find.text('ซิงก์ตอนนี้'), findsNothing);
        expect(find.textContaining('@'), findsNothing);
      },
    );

    appTestWidgets('ปุ่มกลับพากลับมาที่ Lens เดิม', (tester) async {
      await pumpToSpace(tester);
      await openSettings(tester);

      await tapBack(tester);

      expect(find.byType(SettingsPage), findsNothing);
      expect(find.byType(SpacePage), findsOneWidget);
      expect(find.byType(LensNavBar), findsOneWidget);
    });

    appTestWidgets('ปุ่มย้อนกลับของเครื่องปิดหน้าตั้งค่า', (tester) async {
      await pumpToSpace(tester);
      await openSettings(tester);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(SettingsPage), findsNothing);
      expect(find.byType(SpacePage), findsOneWidget);
    });

    appTestWidgets('เข้าหน้าตั้งค่าแบบจางเข้าตาม motionPage', (tester) async {
      await pumpToSpace(tester);
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pump();
      await tester.pump(motionPage ~/ 2);

      final fading = tester.widget<FadeTransition>(
        find
            .ancestor(
              of: find.byType(SettingsPage),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(fading.opacity.value, inExclusiveRange(0, 1));

      await tester.pump(motionPage);
      expect(fading.opacity.value, 1);
    });

    appTestWidgets('ลดการเคลื่อนไหวแล้วหน้าตั้งค่าขึ้นทันที', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpToSpace(tester);

      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pump();
      await tester.pump();

      expect(find.byType(SettingsPage), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
      final fading = tester.widget<FadeTransition>(
        find
            .ancestor(
              of: find.byType(SettingsPage),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(fading.opacity.value, 1);
    });

    appTestWidgets(
      'หัวข้อและหัวหมวดในหน้าตั้งค่าเป็น heading ที่ TalkBack ประกาศได้',
      (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpToSpace(tester);
        await openSettings(tester);

        // Android ตั้ง isHeading จาก headingLevel เท่านั้น ไม่ดู flag header
        final title = tester.getSemantics(find.text('ตั้งค่า'));
        expect(title.getSemanticsData().headingLevel, 1);
        for (final label in ['ข้อมูล', 'การแสดงผล', 'เกี่ยวกับแอป']) {
          final data = tester.getSemantics(find.text(label)).getSemanticsData();
          expect(data.headingLevel, 2, reason: label);
        }
        semantics.dispose();
      },
    );

    appTestWidgets('แตะที่ชื่อแถว "ซ่อนแท็บ Subscription" ก็ซ่อน Sub', (
      tester,
    ) async {
      await pumpToSpace(tester);
      await openSettings(tester);

      await tapOption(tester, find.text('ซ่อนแท็บ Subscription'));

      expect(getIt<SubVisibilityCubit>().state, isTrue);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);

      await tapBack(tester);
      expect(
        find.descendant(
          of: find.byType(LensNavBar),
          matching: find.text(Lens.sub.label),
        ),
        findsNothing,
      );
    });

    appTestWidgets(
      'อยู่ที่ Sub แล้วซ่อนแท็บ หน้าตั้งค่ายังเปิดอยู่ กลับออกมาแล้วเป็น Today',
      (tester) async {
        await pumpToSpace(tester);

        await tester.tap(find.text(Lens.sub.label));
        await tester.pumpAndSettle();
        expect(find.text(Lens.sub.title), findsOneWidget);

        await openSettings(tester);
        await tapOption(tester, find.byType(Switch));

        // เปลี่ยนสาขาของ go_router แทนที่ทั้งกอง เปลี่ยนตอนนี้หน้าตั้งค่าจะปิด
        expect(find.byType(SettingsPage), findsOneWidget);
        expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);

        await tapBack(tester);

        expect(find.byType(SettingsPage), findsNothing);
        expect(find.byType(TodayPage), findsOneWidget);
        for (final lens in [Lens.today, Lens.space, Lens.time]) {
          expect(
            find.descendant(
              of: find.byType(LensNavBar),
              matching: find.text(lens.label),
            ),
            findsOneWidget,
          );
        }
        expect(
          find.descendant(
            of: find.byType(LensNavBar),
            matching: find.text(Lens.sub.label),
          ),
          findsNothing,
        );
      },
    );

    appTestWidgets('ซ่อนแล้วเลิกซ่อนก่อนออก ยังอยู่ที่ Sub', (tester) async {
      await pumpToSpace(tester);
      await tester.tap(find.text(Lens.sub.label));
      await tester.pumpAndSettle();

      await openSettings(tester);
      await tapOption(tester, find.byType(Switch));
      await tapOption(tester, find.byType(Switch));
      await tapBack(tester);

      expect(find.byType(SubPage), findsOneWidget);
      expect(find.text(Lens.sub.title), findsOneWidget);
    });

    appTestWidgets('เลือกธีมมืดแล้วทั้งแอปเปลี่ยนทันที', (tester) async {
      await pumpToSpace(tester);

      await openSettings(tester);
      await tapOption(tester, find.text('มืด'));

      final t = tokensOf(tester, find.byType(SettingsPage));
      expect(t.dark, isTrue);
      expect(t.bg, const Color(0xFF0D0D12));

      await tapBack(tester);
      expect(tokensOf(tester, find.byType(SpacePage)).dark, isTrue);
    });
  });

  group('ธีม', () {
    appTestWidgets('ธีมสว่างใช้ token ชุดสว่าง', (tester) async {
      await pumpToSpace(tester);

      final t = tokensOf(tester, find.byType(SpacePage));
      expect(t.dark, isFalse);
      expect(t.bg, const Color(0xFFF4F3F8));
    });

    appTestWidgets('ระบบตั้งเป็นมืด แอปใช้ token ชุดมืด', (tester) async {
      tester.view.platformDispatcher.platformBrightnessTestValue =
          Brightness.dark;
      addTearDown(
        tester.view.platformDispatcher.clearPlatformBrightnessTestValue,
      );

      await pumpToSpace(tester);

      final t = tokensOf(tester, find.byType(SpacePage));
      expect(t.dark, isTrue);
      expect(t.bg, const Color(0xFF0D0D12));
    });

    void goDark(WidgetTester tester) {
      tester.view.platformDispatcher.platformBrightnessTestValue =
          Brightness.dark;
      addTearDown(
        tester.view.platformDispatcher.clearPlatformBrightnessTestValue,
      );
    }

    void reduceMotion(WidgetTester tester) {
      tester.view.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.view.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
    }

    appTestWidgets('สลับธีมแล้วสีทั้งแอปค่อย ๆ เปลี่ยนตาม motionPage', (
      tester,
    ) async {
      // token สลับทั้งชุดที่ครึ่งทาง ดูสีพื้นของ Material ที่ไล่สีจริง
      Color background() =>
          Theme.of(tester.element(find.byType(SpacePage))).colorScheme.surface;
      final light = buildLightTheme().colorScheme.surface;
      final dark = buildDarkTheme().colorScheme.surface;
      await pumpToSpace(tester);
      goDark(tester);
      await tester.pump();
      await tester.pump(motionPage * 0.2);

      expect(background(), isNot(light));
      expect(background(), isNot(dark));
      await tester.pump(motionPage);
      expect(background(), dark);
    });

    appTestWidgets('ลดการเคลื่อนไหว สลับธีมแล้วสีทั้งแอปเปลี่ยนทันที', (
      tester,
    ) async {
      reduceMotion(tester);
      await pumpToSpace(tester);
      goDark(tester);
      await tester.pump();

      final t = tokensOf(tester, find.byType(SpacePage));
      expect(t.dark, isTrue);
      expect(t.bg, const Color(0xFF0D0D12));
    });

    appTestWidgets('ปิดแอประหว่างสลับธีม ไม่มีอะไรค้าง', (tester) async {
      await pumpToSpace(tester);
      goDark(tester);
      await tester.pump();
      await tester.pump(motionPage * 0.4);

      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    });

    appTestWidgets('ลดการเคลื่อนไหว แตะแล้วไม่มีระลอกวงขยาย', (tester) async {
      reduceMotion(tester);
      await pumpToSpace(tester);

      final theme = Theme.of(tester.element(find.byType(SpacePage)));
      expect(theme.splashFactory, NoSplash.splashFactory);
    });

    appTestWidgets('การเคลื่อนไหวปกติ ระลอกยังเป็นของ Material', (
      tester,
    ) async {
      await pumpToSpace(tester);

      final theme = Theme.of(tester.element(find.byType(SpacePage)));
      expect(theme.splashFactory, isNot(NoSplash.splashFactory));
    });
  });

  group('AppTokens', () {
    test('ธีมมืดใช้สีหลักผสมโปร่งใส ไม่ใช่เฉด soft ของธีมสว่าง', () {
      final light = buildLightTheme().extension<AppTokens>()!;
      final dark = buildDarkTheme().extension<AppTokens>()!;

      expect(light.surfaceOf(spaceAccent), spaceAccent.soft);
      expect(light.inkOf(spaceAccent), spaceAccent.deep);

      expect(dark.surfaceOf(spaceAccent), isNot(spaceAccent.soft));
      expect(dark.surfaceOf(spaceAccent).a, closeTo(0.14, 0.01));
      // สีสดของ Pop Bento เป็นตัวอักษรบนพื้นอ่อนของตัวเองในธีมมืดได้
      expect(
        contrastRatio(
          dark.inkOf(spaceAccent),
          Color.alphaBlend(dark.surfaceOf(spaceAccent), dark.sunk),
        ),
        greaterThanOrEqualTo(minTextContrast),
      );
    });

    test('lerp สลับที่ครึ่งทาง ไม่ค้างอยู่ธีมเดิม', () {
      final light = buildLightTheme().extension<AppTokens>()!;
      final dark = buildDarkTheme().extension<AppTokens>()!;

      expect(light.lerp(dark, 0.2).dark, isFalse);
      expect(light.lerp(dark, 0.8).dark, isTrue);
      expect(light.lerp(null, 0.8).dark, isFalse);
      expect(light.copyWith(), same(light));
    });
  });

  group('แถบล่าง', () {
    Widget bar({
      required Lens current,
      bool addOpen = false,
      bool reduceMotion = false,
    }) => MaterialApp(
      theme: buildLightTheme(),
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Scaffold(
          body: LensNavBar(
            lenses: Lens.values,
            current: current,
            addOpen: addOpen,
            onSelect: (_) {},
            onAdd: () {},
          ),
        ),
      ),
    );

    /// มุมที่ปุ่ม + หมุนไปแล้ว (รอบ)
    double fabTurns(WidgetTester tester) => tester
        .widget<RotationTransition>(
          find.ancestor(
            of: find.byIcon(Icons.add_rounded),
            matching: find.byType(RotationTransition),
          ),
        )
        .turns
        .value;

    Color? indicatorColor(WidgetTester tester) {
      final box = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(AnimatedPositioned),
          matching: find.byType(DecoratedBox),
        ),
      );
      return (box.decoration as BoxDecoration).color;
    }

    appTestWidgets('ลดการเคลื่อนไหว เปลี่ยน Lens แล้วก้อนสีอยู่ช่องใหม่ทันที', (
      tester,
    ) async {
      await tester.pumpWidget(bar(current: Lens.today, reduceMotion: true));
      await tester.pumpWidget(bar(current: Lens.time, reduceMotion: true));

      final indicator = tester.getRect(find.byType(AnimatedPositioned));
      final label = tester.getRect(find.text(Lens.time.label));
      expect(indicator.center.dx, moreOrLessEquals(label.center.dx));
      expect(indicatorColor(tester), timeAccent.hex);
      expect(tester.hasRunningAnimations, isFalse);
    });

    appTestWidgets('ลดการเคลื่อนไหว ปุ่ม + หมุนเป็น × ทันที', (tester) async {
      await tester.pumpWidget(bar(current: Lens.today, reduceMotion: true));
      await tester.pumpWidget(
        bar(current: Lens.today, addOpen: true, reduceMotion: true),
      );

      expect(fabTurns(tester), 0.125);
      expect(tester.hasRunningAnimations, isFalse);
    });

    appTestWidgets('ปิดแอประหว่างก้อนสีเลื่อนและปุ่มหมุน ไม่มีอะไรค้าง', (
      tester,
    ) async {
      await tester.pumpWidget(bar(current: Lens.today));
      await tester.pumpWidget(bar(current: Lens.time, addOpen: true));
      await tester.pump(motionFab * 0.4);
      expect(tester.hasRunningAnimations, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    });

    appTestWidgets('ปิดอนิเมชันไว้ ตัวชี้ไม่ต้องเลื่อน', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildLightTheme(),
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: LensNavBar(
                lenses: Lens.values,
                current: Lens.space,
                onSelect: (_) {},
                onAdd: () {},
              ),
            ),
          ),
        ),
      );

      final indicator = tester.widget<AnimatedPositioned>(
        find.byType(AnimatedPositioned),
      );
      expect(indicator.duration, Duration.zero);
    });

    appTestWidgets('ซ่อน Lens ได้ ตัวชี้ยังอยู่ถูกช่อง', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildLightTheme(),
          home: Scaffold(
            body: LensNavBar(
              lenses: const [Lens.space, Lens.time],
              current: Lens.time,
              onSelect: (_) {},
              onAdd: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(Lens.sub.label), findsNothing);

      final box = tester.getRect(find.byType(AnimatedPositioned));
      final bar = tester.getRect(find.byType(LensNavBar));
      expect(box.center.dx, greaterThan(bar.center.dx * 0.5));
    });
  });
}
