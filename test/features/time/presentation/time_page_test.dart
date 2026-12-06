import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/features/space/presentation/cubit/project_filter_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/projects_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/tasks_cubit.dart';
import 'package:chronoshifts/features/time/presentation/cubit/day_cubit.dart';
import 'package:chronoshifts/features/time/presentation/cubit/time_view_cubit.dart';
import 'package:chronoshifts/features/time/presentation/pages/time_page.dart';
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
}
