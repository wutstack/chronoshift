import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/page_enter.dart';
import 'package:chronoshifts/features/space/presentation/cubit/project_filter_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/projects_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/tasks_cubit.dart';
import 'package:chronoshifts/features/time/presentation/cubit/day_cubit.dart';
import 'package:chronoshifts/features/time/presentation/cubit/time_view_cubit.dart';
import 'package:chronoshifts/features/time/presentation/pages/time_page.dart';
import 'package:chronoshifts/features/time/presentation/widgets/time_view_toggle.dart';
import 'package:chronoshifts/features/time/presentation/widgets/week_strip.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/app_widget_fixture.dart';

/// หัวข้อของมุมมองวันบอกว่าเป็นวันนี้ (คำอ่านของหัวข้อลงท้ายด้วย "วันนี้")
Finder todayHeading() => find.descendant(
  of: find.byType(DayHeading),
  matching: find.bySemanticsLabel(RegExp(r'^วัน\S+ที่ .+ วันนี้$')),
);

/// วางหน้า Time เดี่ยว ๆ นอก shell เพื่อฉีด [TimePage.todayProvider] เข้าไปได้
/// — router สร้างหน้านี้เป็น `const TimePage()` จึงส่งค่าผ่าน app_test ไม่ได้
Future<void> pumpTimePage(
  WidgetTester tester, {
  required DateTime Function() todayProvider,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: buildLightTheme(),
      locale: const Locale('th'),
      home: Scaffold(
        body: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: getIt<ProjectsCubit>()..start()),
            BlocProvider.value(value: getIt<TasksCubit>()..start()),
            BlocProvider.value(value: getIt<DayCubit>()..start()),
            BlocProvider.value(value: getIt<ProjectFilterCubit>()),
            BlocProvider.value(value: getIt<TimeViewCubit>()),
          ],
          child: TimePage(todayProvider: todayProvider),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('th');
  });

  setUp(() async {
    await getIt.reset();
    configureDependencies(database: AppDatabase(NativeDatabase.memory()));
  });


  appTestWidgets('แอปกลับมา foreground ข้ามคืน แล้ว "วันนี้" ขยับตาม', (
    tester,
  ) async {
    // ผู้ใช้เปิดแอปค้างไว้ตั้งแต่คืนวันที่ 24 พอเช้าวันที่ 25 หยิบเครื่องขึ้นมา
    // หน้าจอต้องไม่ยังบอกว่าวันที่ 24 คือวันนี้
    var now = DateTime(2026, 8, 24);
    // ตรึง cubit ไว้ที่วันที่ 24 ด้วย เพื่อให้เห็นว่าปุ่ม "กลับมาวันนี้" โผล่มา
    // เพราะวันที่ที่เปิดอยู่ไม่ใช่วันนี้อีกแล้ว
    getIt<DayCubit>().selectDate(now);

    await pumpTimePage(tester, todayProvider: () => now);
    getIt<TimeViewCubit>().select(TimeView.agenda);
    await tester.pumpAndSettle();

    expect(todayHeading(), findsOneWidget);
    expect(find.text('กลับมาวันนี้'), findsNothing);

    now = DateTime(2026, 8, 25);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    // หัวข้อยังเป็นวันที่ 24 ที่เปิดค้างไว้ แต่ไม่ใช่ "วันนี้" แล้ว
    expect(todayHeading(), findsNothing);
    expect(find.text('จันทร์ 24'), findsOneWidget);
    expect(find.text('กลับมาวันนี้'), findsOneWidget);
  });

  appTestWidgets('สถานะ lifecycle อื่นไม่ทำให้จอวาดใหม่', (tester) async {
    var now = DateTime(2026, 8, 24);
    // ตรึง cubit ไว้ที่วันเดียวกับ todayProvider ไม่งั้น cubit จะตั้งต้นที่วัน
    // ตามนาฬิกาจริง แล้วหัวจอจะไม่ขึ้น "วันนี้" ตั้งแต่แรก — เทสต์จะแดงเองเมื่อ
    // เวลาเดินผ่านวันที่ 24 ไป ทั้งที่โค้ดไม่ได้พัง
    getIt<DayCubit>().selectDate(now);

    await pumpTimePage(tester, todayProvider: () => now);
    getIt<TimeViewCubit>().select(TimeView.agenda);
    await tester.pumpAndSettle();

    now = DateTime(2026, 8, 25);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pumpAndSettle();

    expect(todayHeading(), findsOneWidget);
  });

  group('สลับมุมมอง', () {
    final now = DateTime(2026, 8, 24);

    /// ความทึบกับระยะที่เนื้อของมุมมองถูกขยับลงอยู่ตอนนี้ — PageEnter ตัวนอก
    /// สุดคือของการสลับมุมมอง ตัวในเป็นของการเปลี่ยนวันใน DayView
    (double, double) content(WidgetTester tester) {
      final page = find.byType(PageEnter).first;
      final fade = tester.widget<FadeTransition>(
        find.descendant(of: page, matching: find.byType(FadeTransition)).first,
      );
      final shift = tester.widget<Transform>(
        find.descendant(of: page, matching: find.byType(Transform)).first,
      );
      return (fade.opacity.value, shift.transform.getTranslation().y);
    }

    /// เปิดหน้าที่มุมมองนัดหมาย แล้วแตะ "วันนี้" บนตัวสลับ
    Future<void> openThenSwitchToToday(WidgetTester tester) async {
      getIt<DayCubit>().selectDate(now);
      await pumpTimePage(tester, todayProvider: () => now);
      expect(getIt<TimeViewCubit>().state, TimeView.agenda);

      await tester.tap(
        find.descendant(
          of: find.byType(TimeViewToggle),
          matching: find.text(TimeView.today.label),
        ),
      );
      await tester.pump();
    }

    appTestWidgets('ลดการเคลื่อนไหว สลับมุมมองแล้วเนื้อขึ้นเต็มทันที', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );

      await openThenSwitchToToday(tester);

      expect(find.text('ไม่มีงานที่ต้องทำในวันนี้'), findsOneWidget);
      expect(content(tester), (1.0, 0.0));
      expect(tester.binding.transientCallbackCount, 0);
    });

    appTestWidgets('ปิดหน้าระหว่างสลับมุมมอง ไม่มี ticker หรือ error ค้าง', (
      tester,
    ) async {
      await openThenSwitchToToday(tester);
      await tester.pump(motionPage * 0.4);
      final (opacity, _) = content(tester);
      expect(opacity, inExclusiveRange(0, 1));

      await tester.pumpWidget(const SizedBox.shrink());

      expect(tester.takeException(), isNull);
      expect(tester.binding.transientCallbackCount, 0);
    });
  });
}
