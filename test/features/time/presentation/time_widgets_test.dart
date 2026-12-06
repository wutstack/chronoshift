import 'dart:async';

import 'package:chronoshifts/app.dart';
import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/domain/calendar_month.dart';
import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/sub_visibility_cubit.dart';
import 'package:chronoshifts/features/shell/widgets/lens_nav_bar.dart';
import 'package:chronoshifts/features/space/domain/repositories/project_repository.dart';
import 'package:chronoshifts/features/space/domain/repositories/task_repository.dart';
import 'package:chronoshifts/features/space/presentation/cubit/project_filter_cubit.dart';
import 'package:chronoshifts/features/space/presentation/pages/space_page.dart';
import 'package:chronoshifts/features/splash/presentation/pages/splash_page.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/repositories/subscription_repository.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/domain/repositories/event_repository.dart';
import 'package:chronoshifts/features/time/presentation/cubit/calendar_cubit.dart';
import 'package:chronoshifts/features/time/presentation/cubit/day_cubit.dart';
import 'package:chronoshifts/features/time/presentation/cubit/time_view_cubit.dart';
import 'package:chronoshifts/features/time/presentation/widgets/calendar_view.dart';
import 'package:chronoshifts/features/time/presentation/widgets/day_view.dart';
import 'package:chronoshifts/features/time/presentation/widgets/gantt_view.dart';
import 'package:chronoshifts/features/time/presentation/widgets/time_view_toggle.dart';
import 'package:chronoshifts/features/time/presentation/widgets/week_strip.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/app_widget_fixture.dart';
import '../../../helpers/date_picker_helpers.dart';
import '../../../helpers/time_picker_helpers.dart';

/// เปิดแอปแล้วสลับไป Lens Time
Future<void> pumpToTime(
  WidgetTester tester, {
  TimeView? view = TimeView.gantt,
}) async {
  await tester.pumpWidget(const ChronoShiftApp());
  await tester.pump(SplashPage.total + const Duration(milliseconds: 100));
  await tester.pumpAndSettle();
  await tester.tap(find.text(Lens.time.label));
  await tester.pumpAndSettle();

  if (view != null && getIt<TimeViewCubit>().state != view) {
    await tester.tap(
      find.descendant(
        of: find.byType(TimeViewToggle),
        matching: find.text(view.label),
      ),
    );
    await tester.pumpAndSettle();
  }
}

/// สลับไปมุมมอง "นัดหมาย"
Future<void> openAgenda(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(TimeViewToggle),
      matching: find.text(TimeView.agenda.label),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> openToday(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(TimeViewToggle),
      matching: find.text(TimeView.today.label),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> openGantt(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(TimeViewToggle),
      matching: find.text(TimeView.gantt.label),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> openDay(WidgetTester tester) => openAgenda(tester);

/// ไปวันถัดไปผ่านแถบสัปดาห์: แตะช่องของพรุ่งนี้ ถ้าพรุ่งนี้อยู่สัปดาห์หน้า
/// (วันนี้เป็นวันอาทิตย์) ปัดแถบไปสัปดาห์ถัดไปก่อน
Future<void> goToNextDay(WidgetTester tester) async {
  final current = getIt<DayCubit>().state.date;
  final next = DateTime(current.year, current.month, current.day + 1);
  if (!sameWeek(current, next)) {
    await tester.drag(find.byType(WeekStrip), const Offset(-200, 0));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.bySemanticsLabel(RegExp('^${thaiSpokenDate(next)}')));
  await tester.pumpAndSettle();
}

/// หัวข้อของมุมมองวันบอกว่าเป็นวันนี้ (คำอ่านของหัวข้อลงท้ายด้วย "วันนี้")
Finder todayHeading() => find.descendant(
  of: find.byType(DayHeading),
  matching: find.bySemanticsLabel(RegExp(r'^วัน\S+ที่ .+ วันนี้$')),
);

/// เปิดฟอร์มนัดหมายจากปุ่ม + ที่แถบล่าง แล้วพิมพ์ชื่อให้
Future<void> openEventForm(WidgetTester tester, String title) async {
  await tester.tap(
    find.descendant(
      of: find.byType(LensNavBar),
      matching: find.byIcon(Icons.add_rounded),
    ),
  );
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).first, title);
  await tester.pump();
}

/// กดบันทึกแล้วรอจนสุดทาง
///
/// การเขียนนัดลงฐานข้อมูลเป็น future ที่ไม่ได้ผูกกับเฟรม — `pumpAndSettle`
/// จบทันทีเมื่อไม่มีเฟรมค้าง จึงกลับมาตั้งแต่นัดยังไม่ถูกเขียน ต้องหมุนคิว
/// เพิ่มให้มันเดินจนจบ
Future<void> tapSave(WidgetTester tester, [String label = 'บันทึก']) async {
  await tester.tap(find.text(label));
  // runAsync ปล่อยให้ future ของจริงเดินในโซนปกติ ไม่ใช่โซนเวลาปลอมของเทสต์
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pumpAndSettle();
}

/// กดปุ่ม + ที่แถบล่างแล้วบันทึกนัดหนึ่งนัด (ค่าที่เหลือใช้ค่าตั้งต้นของฟอร์ม)
Future<void> addEvent(WidgetTester tester, String title) async {
  await openEventForm(tester, title);
  await tapSave(tester);
}

/// วงกลมสี Today รอบเลขวันของ "วันนี้" บนหัวตาราง
Finder todayMarker() => find.descendant(
  of: find.byType(GanttView),
  matching: find.byWidgetPredicate(
    (w) =>
        w is Container &&
        w.decoration is BoxDecoration &&
        (w.decoration! as BoxDecoration).shape == BoxShape.circle &&
        (w.decoration! as BoxDecoration).color == todayAccent.hex,
  ),
);

/// ปุ่ม "ไปวันนี้" ที่เห็นและแตะได้ — ตอนวันนี้อยู่ในจอปุ่มยังจองที่ไว้
/// แต่ซ่อนและแตะไม่ได้
Finder goTodayButton() => find.text('ไปวันนี้').hitTestable();

void main() {
  late ProjectRepository projects;
  late TaskRepository tasks;

  setUpAll(() async {
    await initializeDateFormatting('th');
  });

  setUp(() async {
    await getIt.reset();
    configureDependencies(database: AppDatabase(NativeDatabase.memory()));
    projects = getIt<ProjectRepository>();
    tasks = getIt<TaskRepository>();
  });

  group('ตัวสลับมุมมอง', () {
    appTestWidgets('เข้า Time ครั้งแรกเปิดนัดหมายเป็นค่าเริ่มต้น', (
      tester,
    ) async {
      await pumpToTime(tester, view: null);

      expect(getIt<TimeViewCubit>().state, TimeView.agenda);
      expect(find.byType(DayView), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(TimeViewToggle),
          matching: find.text(TimeView.agenda.label),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(DayView),
          matching: find.text('นัดหมาย'),
        ),
        findsOneWidget,
      );
      expect(find.text('กำลังทำในวันนี้'), findsNothing);
    });

    appTestWidgets('สลับครบสามมุมมองและแยกงานออกจากนัดหมาย', (tester) async {
      final project = await projects.create(name: 'สุขภาพ', color: 'pink');
      await tasks.create(
        title: 'วิ่ง 5 กม.',
        projectId: project.id,
        startDate: today(),
        endDate: today(),
      );

      await pumpToTime(tester, view: null);
      expect(
        find.descendant(
          of: find.byType(TimeViewToggle),
          matching: find.text(TimeView.agenda.label),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(DayView),
          matching: find.text('นัดหมาย'),
        ),
        findsOneWidget,
      );
      expect(find.text('วิ่ง 5 กม.'), findsNothing);

      await openToday(tester);
      expect(find.text('วิ่ง 5 กม.'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(DayView),
          matching: find.text('นัดหมาย'),
        ),
        findsNothing,
      );

      await openGantt(tester);
      expect(find.byType(GanttView), findsOneWidget);
      expect(find.byType(DayView), findsNothing);
    });

    appTestWidgets('เลื่อนตารางนัดลงแล้วสลับมุมมอง มุมมองใหม่เริ่มที่หัวข้อ', (
      tester,
    ) async {
      await getIt<EventRepository>().create(
        title: 'นัดดึก',
        date: today(),
        start: const Duration(hours: 21),
        end: const Duration(hours: 22),
        kind: EventKind.online,
      );
      // มุมมองวันนี้ต้องยาวพอให้ค้างตำแหน่งที่เลื่อนได้
      // ไม่งั้นถูกตัดกลับไปบนสุดเองและเทสต์ไม่ได้ตรวจอะไร
      for (var i = 0; i < 8; i++) {
        await tasks.create(
          title: 'งานที่ $i',
          startDate: today(),
          endDate: today(),
        );
      }
      await pumpToTime(tester, view: null);

      await tester.drag(find.byType(DayView), const Offset(0, -900));
      await tester.pumpAndSettle();
      expect(
        find.byType(WeekStrip),
        findsNothing,
        reason: 'เลื่อนแถบสัปดาห์พ้นจอไปแล้ว',
      );

      await openToday(tester);

      expect(find.byType(WeekStrip), findsOneWidget);
      expect(
        tester.getTopLeft(find.byType(DayHeading)).dy,
        greaterThanOrEqualTo(tester.getTopLeft(find.byType(DayView)).dy),
      );
    });

    appTestWidgets('กดวันนี้ซ้ำพากลับมาวันปัจจุบัน', (tester) async {
      await pumpToTime(tester, view: null);
      await openToday(tester);

      final todayDate = dateOnly(today());
      await goToNextDay(tester);
      expect(getIt<DayCubit>().state.date, isNot(todayDate));

      await openToday(tester);

      expect(getIt<DayCubit>().state.date, todayDate);
      expect(todayHeading(), findsOneWidget);
    });
  });

  group('ไทม์ไลน์', () {
    appTestWidgets('ยังไม่มีโปรเจกต์และงานที่มีวันที่ ขึ้น empty state', (
      tester,
    ) async {
      await pumpToTime(tester);

      expect(find.text('ยังไม่มีอะไรในตาราง'), findsOneWidget);
      expect(find.byType(GanttView), findsNothing);
    });

    appTestWidgets('จอว่างมีปุ่มสร้างโปรเจกต์ที่เปิดฟอร์มได้จริง', (
      tester,
    ) async {
      await pumpToTime(tester);

      await tester.tap(find.text('สร้างโปรเจกต์'));
      await tester.pumpAndSettle();

      expect(find.text('โปรเจกต์ใหม่'), findsOneWidget);
    });

    appTestWidgets('แถบวันหยุดบนรางสูงเต็มแถว ไม่ใช่สูงศูนย์จนมองไม่เห็น', (
      tester,
    ) async {
      await projects.create(name: 'สุขภาพ', color: 'pink');

      await pumpToTime(tester);

      final tokens = Theme.of(
        tester.element(find.byType(GanttView)),
      ).extension<AppTokens>()!;
      final weekend = find.descendant(
        of: find.byType(GanttView),
        matching: find.byWidgetPredicate(
          (w) =>
              w is ColoredBox &&
              w.color == tokens.timelineWeekend &&
              w.child == null,
        ),
      );

      expect(weekend, findsWidgets);
      expect(tester.getSize(weekend.first).height, 48);
    });

    appTestWidgets('เลื่อนจนวันนี้หลุดจอ มีปุ่มพากลับ และกดแล้วกลับมาจริง', (
      tester,
    ) async {
      await projects.create(
        name: 'โครงการยาว',
        color: 'purple',
        startDate: today().subtract(const Duration(days: 90)),
        endDate: today().add(const Duration(days: 30)),
      );

      await pumpToTime(tester);
      expect(goTodayButton(), findsNothing);

      final track = tester
          .widget<Scrollable>(
            find
                .descendant(
                  of: find.byType(GanttView),
                  matching: find.byType(Scrollable),
                )
                .at(2),
          )
          .controller!;
      final atToday = track.offset;
      track.jumpTo(0);
      await tester.pump();
      expect(goTodayButton(), findsOneWidget);

      await tester.tap(goTodayButton());
      await tester.pumpAndSettle();

      expect(track.offset, atToday);
      expect(goTodayButton(), findsNothing);
    });

    appTestWidgets('แตะชื่องานแล้วไป Space ที่กรองโปรเจกต์ของงานนั้น', (
      tester,
    ) async {
      final project = await projects.create(name: 'สุขภาพ', color: 'pink');
      await tasks.create(
        title: 'วิ่ง 5 กม.',
        projectId: project.id,
        startDate: today(),
      );

      await pumpToTime(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(GanttView),
          matching: find.text('วิ่ง 5 กม.'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SpacePage), findsOneWidget);
      expect(getIt<ProjectFilterCubit>().state, project.id);
    });

    appTestWidgets('งานที่ไม่มีวันที่ทั้งคู่ ไม่ขึ้นบนไทม์ไลน์', (
      tester,
    ) async {
      final projects = getIt<ProjectRepository>();
      final tasks = getIt<TaskRepository>();
      final project = await projects.create(name: 'สุขภาพ', color: 'pink');
      await tasks.create(
        title: 'งานมีวันที่',
        projectId: project.id,
        startDate: today(),
        endDate: today(),
      );
      await tasks.create(title: 'งานไม่มีวันที่', projectId: project.id);

      await pumpToTime(tester);

      expect(find.text('งานมีวันที่'), findsOneWidget);
      expect(find.text('งานไม่มีวันที่'), findsNothing);
    });

    appTestWidgets('งานในกล่องเข้าที่มีวันที่ อยู่เป็นกลุ่มท้ายสุด', (
      tester,
    ) async {
      final projects = getIt<ProjectRepository>();
      final tasks = getIt<TaskRepository>();
      await projects.create(name: 'สุขภาพ', color: 'pink');
      await tasks.create(title: 'งานลอย', startDate: today());

      await pumpToTime(tester);

      final inbox = tester.getTopLeft(find.text('กล่องเข้า'));
      final project = tester.getTopLeft(find.text('สุขภาพ'));
      expect(inbox.dy, greaterThan(project.dy));
    });

    appTestWidgets('งานที่เสร็จแล้วชื่อถูกขีดฆ่าบนคอลัมน์ซ้าย', (tester) async {
      final tasks = getIt<TaskRepository>();
      final task = await tasks.create(
        title: 'ปิดไปแล้ว',
        startDate: today(),
        endDate: today(),
      );
      await tasks.update(task.copyWith(done: true));

      await pumpToTime(tester);

      final label = tester.widget<Text>(find.text('ปิดไปแล้ว'));
      expect(label.style?.decoration, TextDecoration.lineThrough);
    });

    appTestWidgets('เปิดมาแล้วเส้นวันนี้อยู่ในจอ ถึงช่วงเวลาจะยาวเป็นเดือน', (
      tester,
    ) async {
      // โปรเจกต์ที่เริ่มเมื่อสามเดือนก่อนดันขอบซ้ายออกไปไกล ถ้าไม่เลื่อนให้
      // ผู้ใช้จะเปิดมาเจอเดือนพฤษภาคมแล้วต้องลากเองกว่าจะถึงวันนี้
      final projects = getIt<ProjectRepository>();
      await projects.create(
        name: 'โครงการยาว',
        color: 'purple',
        startDate: today().subtract(const Duration(days: 90)),
        endDate: today().add(const Duration(days: 30)),
      );

      await pumpToTime(tester);

      expect(todayMarker(), findsOneWidget);

      // เทียบกับช่องมองของหัวตาราง ไม่ใช่กรอบของ GanttView ทั้งอัน — ถ้าเทียบ
      // กับกรอบใหญ่ marker ที่ถูก clip อยู่หลังคอลัมน์ชื่อก็ยังผ่าน
      final viewport = tester.getRect(
        find
            .descendant(
              of: find.byType(GanttView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      final marker = tester.getRect(todayMarker());
      expect(marker.left, greaterThanOrEqualTo(viewport.left));
      expect(marker.right, lessThanOrEqualTo(viewport.right));
    });

    appTestWidgets('หัวตารางกับรางกว้างเท่ากันเป๊ะ ช่องวันจะได้ไม่เหลื่อม', (
      tester,
    ) async {
      final projects = getIt<ProjectRepository>();
      await projects.create(
        name: 'โครงการยาว',
        color: 'purple',
        startDate: today().subtract(const Duration(days: 90)),
        endDate: today().add(const Duration(days: 30)),
      );

      await pumpToTime(tester);

      final scrollables = find.descendant(
        of: find.byType(GanttView),
        matching: find.byType(Scrollable),
      );
      // 0 = หัวตาราง, 1 = แนวตั้ง, 2 = ราง
      final header = tester.widget<Scrollable>(scrollables.at(0)).controller!;
      final track = tester.widget<Scrollable>(scrollables.at(2)).controller!;

      // ถ้าคอลัมน์ชื่อกับ _CornerCell กว้างไม่เท่ากัน ช่องมองสองอันจะต่างกัน
      // ทำให้ maxScrollExtent ต่างกัน แล้ววันบนหัวจะไม่ตรงกับแถบข้างล่าง
      expect(
        header.position.maxScrollExtent,
        track.position.maxScrollExtent,
      );
    });

    appTestWidgets('ลากคอลัมน์ชื่อแนวนอนแล้วรางเลื่อนตาม ไม่ใช่เด้งไป Space', (
      tester,
    ) async {
      final projects = getIt<ProjectRepository>();
      await projects.create(
        name: 'โครงการยาว',
        color: 'purple',
        startDate: today().subtract(const Duration(days: 90)),
        endDate: today().add(const Duration(days: 30)),
      );

      await pumpToTime(tester);

      final before = tester
          .widget<Scrollable>(
            find
                .descendant(
                  of: find.byType(GanttView),
                  matching: find.byType(Scrollable),
                )
                .at(2),
          )
          .controller!
          .offset;

      await tester.drag(
        find.descendant(
          of: find.byType(GanttView),
          matching: find.text('โครงการยาว'),
        ),
        const Offset(-80, 0),
      );
      await tester.pumpAndSettle();

      final after = tester
          .widget<Scrollable>(
            find
                .descendant(
                  of: find.byType(GanttView),
                  matching: find.byType(Scrollable),
                )
                .at(2),
          )
          .controller!
          .offset;

      expect(after, greaterThan(before), reason: 'รางต้องเลื่อนตามนิ้ว');
      expect(
        find.byType(SpacePage),
        findsNothing,
        reason: 'ลากแล้วปล่อยไม่ใช่การแตะ',
      );
    });
  });

  group('มุมมองวัน', () {
    appTestWidgets('สร้างนัดจากไทม์ไลน์แล้วพาไปมุมมองวันและเห็นนัดทันที', (
      tester,
    ) async {
      await projects.create(name: 'สุขภาพ', color: 'pink');

      await pumpToTime(tester);
      expect(find.byType(GanttView), findsOneWidget);

      await addEvent(tester, 'สแตนด์อัพจากไทม์ไลน์');

      expect(getIt<TimeViewCubit>().state, TimeView.agenda);
      expect(find.byType(DayView), findsOneWidget);
      expect(find.text('สแตนด์อัพจากไทม์ไลน์'), findsOneWidget);
      expect(find.text('09:00–10:00 · ออนไลน์'), findsOneWidget);
    });

    appTestWidgets('สร้างนัดจากปุ่ม + แล้วโผล่ในรายการของวันนั้น', (
      tester,
    ) async {
      await projects.create(name: 'สุขภาพ', color: 'pink');

      await pumpToTime(tester);
      await openDay(tester);
      expect(find.text('ไม่มีนัดหมายในวันนี้'), findsOneWidget);

      await addEvent(tester, 'สแตนด์อัพทีม');

      expect(find.text('สแตนด์อัพทีม'), findsOneWidget);
      // ค่าตั้งต้นของฟอร์มตามต้นแบบ: 09:00–10:00 ออนไลน์ โปรเจกต์ใบแรก
      // บล็อกบอกโปรเจกต์ด้วยสี ชื่อโปรเจกต์อยู่ในคำอ่านของบล็อก
      expect(find.text('09:00–10:00 · ออนไลน์'), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          'สแตนด์อัพทีม, 09:00 ถึง 10:00, ออนไลน์, สุขภาพ',
        ),
        findsOneWidget,
      );
      expect(find.text('ไม่มีนัดหมายในวันนี้'), findsNothing);
    });

    appTestWidgets('ยังไม่มีโปรเจกต์ก็บันทึกนัดได้ ขึ้นเป็นกล่องเข้า', (
      tester,
    ) async {
      await pumpToTime(tester);
      await openDay(tester);
      await addEvent(tester, 'ไปหาหมอ');

      expect(
        find.bySemanticsLabel('ไปหาหมอ, 09:00 ถึง 10:00, ออนไลน์, กล่องเข้า'),
        findsOneWidget,
      );
    });

    appTestWidgets('นัดที่สร้างไว้อยู่แค่วันของตัวเอง เลื่อนวันแล้วหาย', (
      tester,
    ) async {
      await pumpToTime(tester);
      await openDay(tester);
      await addEvent(tester, 'สแตนด์อัพทีม');

      await goToNextDay(tester);

      expect(find.text('สแตนด์อัพทีม'), findsNothing);
      expect(find.text('ไม่มีนัดหมายในวันที่เลือก'), findsOneWidget);
      expect(todayHeading(), findsNothing);

      await tester.tap(find.text('กลับมาวันนี้'));
      await tester.pumpAndSettle();

      expect(find.text('สแตนด์อัพทีม'), findsOneWidget);
      expect(todayHeading(), findsOneWidget);
    });

    appTestWidgets('นัดใหม่เกิดในวันที่เปิดดูอยู่ ไม่ใช่วันนี้เสมอ', (
      tester,
    ) async {
      await pumpToTime(tester);
      await openDay(tester);

      await goToNextDay(tester);
      await addEvent(tester, 'นัดพรุ่งนี้');

      expect(find.text('นัดพรุ่งนี้'), findsOneWidget);

      await tester.tap(find.text('กลับมาวันนี้'));
      await tester.pumpAndSettle();

      expect(find.text('นัดพรุ่งนี้'), findsNothing);
    });

    appTestWidgets('เปลี่ยนวันที่ในฟอร์มแล้วหลังบันทึกพาไปวันที่ของนัด', (
      tester,
    ) async {
      await pumpToTime(tester);
      await openDay(tester);
      await openEventForm(tester, 'นัดวันอื่น');

      await tester.tap(
        find.bySemanticsLabel(RegExp('^เลือกวันที่')),
      );
      await tester.pumpAndSettle();

      final currentDate = getIt<DayCubit>().state.date;
      final targetDate = DateTime(
        currentDate.year,
        currentDate.month,
        currentDate.day + 1,
      );
      if (targetDate.month != currentDate.month) {
        await tester.tap(find.bySemanticsLabel('เดือนถัดไป'));
        await tester.pumpAndSettle();
      }
      await pickDayAndConfirm(tester, '${targetDate.day}');

      await tapSave(tester);

      expect(getIt<DayCubit>().state.date, dateOnly(targetDate));
      expect(find.text('นัดวันอื่น'), findsOneWidget);
    });

    appTestWidgets('แก้นัดแล้วเปลี่ยนวันที่ พาไปวันใหม่และยังเห็นนัด', (
      tester,
    ) async {
      await pumpToTime(tester);
      await openDay(tester);
      await addEvent(tester, 'นัดเดิม');

      await tester.tap(find.text('นัดเดิม'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.bySemanticsLabel(RegExp('^เลือกวันที่')),
      );
      await tester.pumpAndSettle();

      final currentDate = getIt<DayCubit>().state.date;
      final targetDate = DateTime(
        currentDate.year,
        currentDate.month,
        currentDate.day + 1,
      );
      if (targetDate.month != currentDate.month) {
        await tester.tap(find.bySemanticsLabel('เดือนถัดไป'));
        await tester.pumpAndSettle();
      }
      await pickDayAndConfirm(tester, '${targetDate.day}');

      await tapSave(tester, 'บันทึกการแก้ไข');

      expect(getIt<DayCubit>().state.date, dateOnly(targetDate));
      expect(find.text('นัดเดิม'), findsOneWidget);
    });

    appTestWidgets('แตะนัดแล้วเปิดฟอร์มแก้ไข บันทึกแล้วชื่อเปลี่ยน', (
      tester,
    ) async {
      await pumpToTime(tester);
      await openDay(tester);
      await addEvent(tester, 'ชื่อเก่า');

      await tester.tap(find.text('ชื่อเก่า'));
      await tester.pumpAndSettle();
      expect(find.text('แก้ไขนัดหมาย'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'ชื่อใหม่');
      await tester.pump();
      await tapSave(tester, 'บันทึกการแก้ไข');

      expect(find.text('ชื่อใหม่'), findsOneWidget);
      expect(find.text('ชื่อเก่า'), findsNothing);
    });

    appTestWidgets('ลบนัดจากฟอร์มแก้ไขแล้วหายจากรายการ', (tester) async {
      await pumpToTime(tester);
      await openDay(tester);
      await addEvent(tester, 'ยกเลิกนัดนี้');

      await tester.tap(find.text('ยกเลิกนัดนี้'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('ลบ'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ลบนัดหมาย'));
      await tester.pumpAndSettle();

      expect(find.text('ยกเลิกนัดนี้'), findsNothing);
      expect(find.text('ไม่มีนัดหมายในวันนี้'), findsOneWidget);
    });

    appTestWidgets('มุมมองวันนี้แสดงงานโดยไม่มีรายการนัดหมายปน', (
      tester,
    ) async {
      final project = await projects.create(name: 'สุขภาพ', color: 'pink');
      await tasks.create(
        title: 'วิ่ง 5 กม.',
        projectId: project.id,
        startDate: today(),
        endDate: today(),
      );

      await pumpToTime(tester);
      await openToday(tester);

      expect(find.text('กำลังทำในวันนี้'), findsOneWidget);
      expect(find.text('ครบกำหนด'), findsOneWidget);
      expect(find.text('วิ่ง 5 กม.'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(DayView),
          matching: find.text('นัดหมาย'),
        ),
        findsNothing,
      );
    });

    appTestWidgets('มุมมองงานของวันอื่น กดเพิ่มงานแล้วงานเกิดในวันนั้น', (
      tester,
    ) async {
      await pumpToTime(tester);
      await openToday(tester);
      expect(find.text('ไม่มีงานที่ต้องทำในวันนี้'), findsOneWidget);

      await goToNextDay(tester);
      final tomorrow = getIt<DayCubit>().state.date;

      await tester.tap(find.text('เพิ่มงาน'));
      await tester.pumpAndSettle();
      expect(find.text('งานใหม่'), findsOneWidget);
      // วันเริ่มกับวันจบของฟอร์มที่แสดงชื่อวันแบบสั้น
      expect(
        find.text(thaiWeekdayDate(tomorrow, today: today())),
        findsNWidgets(2),
      );

      await tester.enterText(find.byType(TextField).first, 'งานของพรุ่งนี้');
      await tester.pump();
      await tapSave(tester);

      expect(find.text('งานของพรุ่งนี้'), findsOneWidget);
      expect(find.text('ไม่มีงานที่ต้องทำในวันที่เลือก'), findsNothing);
    });

    appTestWidgets('กดเพิ่มนัดหมายจากกล่องว่างแล้วบันทึกได้', (tester) async {
      await pumpToTime(tester);
      await openDay(tester);

      await tester.tap(find.text('เพิ่มนัดหมาย'));
      await tester.pumpAndSettle();
      expect(find.text('นัดหมายใหม่'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'นัดจากกล่องว่าง');
      await tester.pump();
      await tapSave(tester);

      expect(find.text('นัดจากกล่องว่าง'), findsOneWidget);
    });

    appTestWidgets('แตะวันที่แล้วเลือกวันจากปฏิทิน พาไปวันนั้นจริง', (
      tester,
    ) async {
      await pumpToTime(tester);
      await openDay(tester);
      final current = getIt<DayCubit>().state.date;

      await tester.tap(find.bySemanticsLabel('เปิดปฏิทิน เลือกวันอื่น'));
      await tester.pumpAndSettle();
      // วันที่ 15 กับ 16 มีครบทุกเดือน และอย่างน้อยหนึ่งวันไม่ใช่วันปัจจุบัน
      final target = current.day == 15 ? 16 : 15;
      await pickDayAndConfirm(tester, '$target');

      expect(
        getIt<DayCubit>().state.date,
        DateTime(current.year, current.month, target),
      );
    });

    appTestWidgets('แตะงานในรายการวันแล้วไป Space ที่กรองโปรเจกต์นั้น', (
      tester,
    ) async {
      final project = await projects.create(name: 'สุขภาพ', color: 'pink');
      await tasks.create(
        title: 'วิ่ง 5 กม.',
        projectId: project.id,
        startDate: today(),
      );

      await pumpToTime(tester);
      await openToday(tester);
      await tester.tap(find.text('วิ่ง 5 กม.'));
      await tester.pumpAndSettle();

      expect(find.byType(SpacePage), findsOneWidget);
      expect(getIt<ProjectFilterCubit>().state, project.id);
    });

    appTestWidgets('งานในกล่องเข้าไป Space แบบ "ทั้งหมด" ไม่ใช่กรองค้างไว้', (
      tester,
    ) async {
      // กล่องเข้าไม่ใช่โปรเจกต์ ถ้าไปสั่ง select() ด้วย id ที่ไม่มีจริง
      // แท็บของ Space จะไม่มีตัวไหนถูกเลือกและรายการจะว่างเปล่า
      final project = await projects.create(name: 'สุขภาพ', color: 'pink');
      await tasks.create(title: 'งานลอย', startDate: today());
      getIt<ProjectFilterCubit>().select(project.id);

      await pumpToTime(tester);
      await openToday(tester);
      await tester.tap(find.text('งานลอย'));
      await tester.pumpAndSettle();

      expect(find.byType(SpacePage), findsOneWidget);
      expect(getIt<ProjectFilterCubit>().state, isNull);
    });
  });

  group('เตือนนัดชนในฟอร์ม', () {
    appTestWidgets('ทับเวลาเดิมเตือนทันที บันทึกซ้อนแล้วเตือนทั้งคู่', (
      tester,
    ) async {
      await pumpToTime(tester);
      await openDay(tester);
      await addEvent(tester, 'สแตนด์อัพทีม');

      // นัดใหม่ใช้ค่าตั้งต้น 09:00–10:00 เหมือนกัน จึงทับกันเต็ม ๆ
      // คำเตือนขึ้นตั้งแต่ยังไม่กดอะไร
      await openEventForm(tester, 'พบลูกค้า');
      expect(find.text('เวลานี้ทับกับนัดเดิม'), findsOneWidget);
      expect(
        find.text('ชนกับ “สแตนด์อัพทีม” 09:00–10:00 ทับกัน 60 นาที'),
        findsOneWidget,
      );
      expect(find.text('บันทึก'), findsNothing);

      await tapSave(tester, 'บันทึกซ้อน');

      // บันทึกซ้อนได้จริง และรายการวันขึ้นคำเตือนที่การ์ดทั้งสองใบ
      expect(find.text('ชนกับ “สแตนด์อัพทีม”'), findsOneWidget);
      expect(find.text('ชนกับ “พบลูกค้า”'), findsOneWidget);
      expect(find.text('มีนัดชนกัน 1 คู่'), findsOneWidget);
    });

    appTestWidgets('ปรับเวลาไปช่วงที่ว่างแล้วบันทึกได้โดยไม่ซ้อน', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpToTime(tester);
      await openDay(tester);
      await addEvent(tester, 'สแตนด์อัพทีม');

      await openEventForm(tester, 'พบลูกค้า');
      await tester.tap(find.text('ปรับเวลา'));
      await tester.pumpAndSettle();
      await stepWheel(tester, 'ชั่วโมง', 1);
      await tester.tap(find.text('ใช้ 10:00–11:00'));
      await tester.pumpAndSettle();

      expect(find.text('เวลานี้ทับกับนัดเดิม'), findsNothing);
      await tapSave(tester);

      expect(find.text('พบลูกค้า'), findsOneWidget);
      expect(find.textContaining('ชนกับ'), findsNothing);
      handle.dispose();
    });

    appTestWidgets('ปิดฟอร์มตอนชนอยู่ นัดใหม่ไม่ถูกบันทึก', (tester) async {
      await pumpToTime(tester);
      await openDay(tester);
      await addEvent(tester, 'สแตนด์อัพทีม');

      await openEventForm(tester, 'พบลูกค้า');
      expect(find.text('บันทึกซ้อน'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('ปิด'));
      await tester.pumpAndSettle();

      expect(find.textContaining('ชนกับ'), findsNothing);
      expect(find.text('พบลูกค้า'), findsNothing);
    });

    appTestWidgets('แก้นัดเดิมโดยไม่เปลี่ยนเวลา ต้องไม่เตือนว่าชนกับตัวเอง', (
      tester,
    ) async {
      await pumpToTime(tester);
      await openDay(tester);
      await addEvent(tester, 'สแตนด์อัพทีม');

      await tester.tap(find.text('สแตนด์อัพทีม'));
      await tester.pumpAndSettle();
      expect(find.text('เวลานี้ทับกับนัดเดิม'), findsNothing);
      await tester.enterText(find.byType(TextField).first, 'ชื่อใหม่');
      await tester.pump();
      await tapSave(tester, 'บันทึกการแก้ไข');

      expect(find.text('บันทึกซ้อน'), findsNothing);
      expect(find.text('ชื่อใหม่'), findsOneWidget);
    });

    appTestWidgets('นัดคนละวันไม่ชนกัน ถึงเวลาบนหน้าปัดจะทับกัน', (
      tester,
    ) async {
      await pumpToTime(tester);
      await openDay(tester);
      await addEvent(tester, 'สแตนด์อัพทีม');

      await goToNextDay(tester);
      await openEventForm(tester, 'นัดพรุ่งนี้');
      expect(find.text('เวลานี้ทับกับนัดเดิม'), findsNothing);
      await tapSave(tester);

      expect(find.text('นัดพรุ่งนี้'), findsOneWidget);
      expect(find.textContaining('ชนกับ'), findsNothing);
    });

    appTestWidgets('เปลี่ยนวันในฟอร์มไปวันที่มีนัด ตรวจกับวันในฟอร์ม', (
      tester,
    ) async {
      await pumpToTime(tester);
      await openDay(tester);
      final shown = getIt<DayCubit>().state.date;
      await addEvent(tester, 'สแตนด์อัพทีม');

      // เปิดฟอร์มจากวันถัดไป แล้วเปลี่ยนวันในฟอร์มกลับมาวันที่มีนัด
      await goToNextDay(tester);
      await openEventForm(tester, 'พบลูกค้า');
      expect(find.text('เวลานี้ทับกับนัดเดิม'), findsNothing);

      final next = getIt<DayCubit>().state.date;
      await tester.tap(
        find.bySemanticsLabel('เลือกวันที่ ปัจจุบันคือ ${thaiFullDate(next)}'),
      );
      await tester.pumpAndSettle();
      if (shown.month != next.month) {
        await tester.tap(find.bySemanticsLabel('เดือนก่อนหน้า'));
        await tester.pumpAndSettle();
      }
      await pickDayAndConfirm(tester, '${shown.day}');
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();

      expect(find.text('เวลานี้ทับกับนัดเดิม'), findsOneWidget);
      expect(
        getIt<DayCubit>().state.date,
        next,
        reason: 'วันที่มุมมองวันเปิดอยู่ต้องไม่ขยับตามฟอร์ม',
      );

      // วันนี้เป็นวันอาทิตย์เมื่อไหร่ วันในฟอร์มอยู่คนละสัปดาห์กับมุมมองวัน
      // query ของฟอร์มจึงไม่ได้ใช้ร่วมกับใคร ปิดแล้ว drift ตั้ง Timer.run ไว้
      // ต้องปิดฟอร์มและเดินเวลาก่อนจบเทสต์ (flutter-widget-test-teardown-hang)
      await tester.tap(find.bySemanticsLabel('ปิด'));
      await tester.pumpAndSettle();
      await tester.pump(Duration.zero);
    });
  });

  group('กระโดดไป Space', () {
    appTestWidgets('แตะชื่อโปรเจกต์แล้วไป Space ที่กรองโปรเจกต์นั้นไว้', (
      tester,
    ) async {
      final projects = getIt<ProjectRepository>();
      final project = await projects.create(
        name: 'รีแบรนด์เว็บไซต์',
        color: 'purple',
        startDate: today(),
        endDate: today().add(const Duration(days: 5)),
      );

      await pumpToTime(tester);
      expect(getIt<ProjectFilterCubit>().state, isNull);

      await tester.tap(
        find.descendant(
          of: find.byType(GanttView),
          matching: find.text('รีแบรนด์เว็บไซต์'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SpacePage), findsOneWidget);
      expect(find.text(Lens.space.title), findsOneWidget);
      expect(
        getIt<ProjectFilterCubit>().state,
        project.id,
        reason: 'ต้องสั่ง cubit ตัวกรองเดิม ไม่ใช่สร้าง state ชุดใหม่',
      );
    });
  });

  group('ปุ่มเข้าประชุม', () {
    appTestWidgets('เปิดลิงก์ไม่ได้ ต้องบอกผู้ใช้ ไม่เงียบไปเฉย ๆ', (
      tester,
    ) async {
      await getIt<EventRepository>().create(
        title: 'ประชุมทีม',
        date: today(),
        start: const Duration(hours: 9),
        end: const Duration(hours: 10),
        kind: EventKind.online,
        meetingLink: 'https://meet.example.com/a',
      );

      await pumpToTime(tester, view: TimeView.agenda);
      await tester.tap(find.text('เข้าประชุม'));
      // ปลั๊กอินไม่มีใน widget test จึงเท่ากับเปิดลิงก์ไม่สำเร็จ
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('เปิดลิงก์ประชุมไม่ได้'), findsOneWidget);
    });
  });

  group('ปฏิทิน', () {
    setUp(() {
      // ค่าซ่อน Sub ถูกบันทึกลงที่เก็บของเครื่อง ไม่ตั้งไว้จะวิ่งไปหา platform
      // channel จริงแล้ว MissingPluginException โผล่หลังเทสต์จบ
      SharedPreferences.setMockInitialValues({});
    });

    /// จอสูงพอให้รายการใต้ตารางไม่อยู่ใต้แถบล่างที่ลอยทับก้นจอ
    void tall(WidgetTester tester) {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(800, 1800);
      addTearDown(tester.view.reset);
    }

    /// ช่องของวัน [date] บนตารางเดือน
    Finder dayCell(DateTime date) =>
        find.bySemanticsLabel(RegExp('^${thaiSpokenDate(date)}'));

    /// วันในเดือนนี้ที่ไม่ใช่วันนี้ แตะแล้ววันที่ที่เลือกเปลี่ยนแน่ ๆ
    DateTime otherDayThisMonth() {
      final now = today();
      return DateTime(now.year, now.month, now.day == 1 ? 2 : 1);
    }

    appTestWidgets('เปิดเดือนของวันที่ที่เลือก แตะวันแล้วนัดหมายเห็นวันนั้น', (
      tester,
    ) async {
      final next = addMonths(today(), 1);
      final target = DateTime(next.year, next.month, 15);
      await getIt<EventRepository>().create(
        title: 'นัดเดือนหน้า',
        date: target,
        start: const Duration(hours: 9),
        end: const Duration(hours: 10),
        kind: EventKind.online,
      );

      await pumpToTime(tester, view: TimeView.calendar);
      expect(find.byType(CalendarView), findsOneWidget);
      expect(find.text(thaiMonthYear(today())), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('เดือนถัดไป'));
      await tester.pumpAndSettle();
      expect(find.text(thaiMonthYear(next)), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('^${thaiSpokenDate(target)} มีนัดหมาย')),
        findsOneWidget,
        reason: 'เปลี่ยนเดือนแล้วฟังนัดของเดือนใหม่',
      );
      // เปลี่ยนเดือนไม่เปลี่ยนวันที่ที่เลือก
      expect(getIt<DayCubit>().state.date, today());

      await tester.tap(dayCell(target));
      await tester.pumpAndSettle();
      expect(getIt<DayCubit>().state.date, target);
      expect(find.text('นัดเดือนหน้า'), findsOneWidget);

      await openAgenda(tester);
      expect(find.text(thaiWeekdayDay(target)), findsOneWidget);
      expect(find.text('นัดเดือนหน้า'), findsOneWidget);
    });

    appTestWidgets('วันที่ที่เลือกเปลี่ยนจากที่อื่น ปฏิทินเปิดเดือนนั้นตาม', (
      tester,
    ) async {
      // เช่น บันทึกนัดวันอื่นจากฟอร์ม หรือข้ามเที่ยงคืนตอนเปิดดูวันนี้อยู่
      final later = addMonths(today(), 2);
      await pumpToTime(tester, view: TimeView.calendar);

      getIt<DayCubit>().selectDate(later);
      await tester.pumpAndSettle();

      expect(find.text(thaiMonthYear(later)), findsOneWidget);
      expect(getIt<CalendarCubit>().state.month, later);
    });

    appTestWidgets('นัดที่เพิ่มทีหลังขึ้นเครื่องหมายเองโดยไม่ต้องเปิดใหม่', (
      tester,
    ) async {
      final day = otherDayThisMonth();
      await pumpToTime(tester, view: TimeView.calendar);
      expect(
        find.bySemanticsLabel(RegExp('^${thaiSpokenDate(day)} มีนัดชนกัน')),
        findsNothing,
      );

      for (final (title, start) in [('ก', 9), ('ข', 9)]) {
        await getIt<EventRepository>().create(
          title: title,
          date: day,
          start: Duration(hours: start),
          end: Duration(hours: start + 1),
          kind: EventKind.online,
        );
      }
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsLabel('${thaiSpokenDate(day)} มีนัดหมาย มีนัดชนกัน'),
        findsOneWidget,
      );
    });

    appTestWidgets('ปุ่ม + สร้างนัดวันที่เลือก แล้วยังอยู่ปฏิทิน', (
      tester,
    ) async {
      final day = otherDayThisMonth();
      tall(tester);
      await pumpToTime(tester, view: TimeView.calendar);
      await tester.tap(dayCell(day));
      await tester.pumpAndSettle();

      await addEvent(tester, 'นัดจากปฏิทิน');

      expect(getIt<TimeViewCubit>().state, TimeView.calendar);
      expect(find.byType(CalendarView), findsOneWidget);
      // รายการใต้ตารางเป็นของวันที่เลือก นัดขึ้นตรงนี้คือถูกบันทึกวันนั้น
      expect(getIt<DayCubit>().state.date, day);
      expect(find.text('นัดจากปฏิทิน'), findsOneWidget);
    });

    appTestWidgets('แตะนัด งาน และบริการแล้วเปิดฟอร์มแก้ไขของชนิดนั้น', (
      tester,
    ) async {
      await getIt<EventRepository>().create(
        title: 'ประชุมทีม',
        date: today(),
        start: const Duration(hours: 9),
        end: const Duration(hours: 10),
        kind: EventKind.online,
      );
      await tasks.create(title: 'ส่งสไลด์', endDate: today());
      await getIt<SubscriptionRepository>().create(
        name: 'Netflix',
        category: SubCategory.entertain,
        billingCycle: BillingCycle.monthly,
        price: 419,
        nextBillingDate: today(),
      );

      tall(tester);
      await pumpToTime(tester, view: TimeView.calendar);
      await tester.tap(find.text('ประชุมทีม'));
      await tester.pumpAndSettle();
      expect(find.text('แก้ไขนัดหมาย'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('ปิด'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('ส่งสไลด์'));
      await tester.pumpAndSettle();
      expect(find.text('แก้ไขงาน'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('ปิด'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Netflix'));
      await tester.pumpAndSettle();
      expect(find.text('แก้ไข Subscription'), findsOneWidget);
    });

    appTestWidgets('ซ่อน Sub แล้วไม่มีวันตัดเงินในปฏิทิน', (tester) async {
      await getIt<SubscriptionRepository>().create(
        name: 'Netflix',
        category: SubCategory.entertain,
        billingCycle: BillingCycle.monthly,
        price: 419,
        nextBillingDate: today(),
      );

      await pumpToTime(tester, view: TimeView.calendar);
      expect(find.text('Netflix'), findsOneWidget);
      expect(find.text('ตัดเงิน'), findsOneWidget);

      unawaited(getIt<SubVisibilityCubit>().setHidden(hidden: true));
      await tester.pumpAndSettle();

      expect(find.text('Netflix'), findsNothing);
      expect(find.text('ตัดเงิน'), findsNothing);
      expect(find.bySemanticsLabel(RegExp('มีวันตัดเงิน')), findsNothing);
    });
  });
}
