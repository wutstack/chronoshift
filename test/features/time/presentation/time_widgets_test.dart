import 'package:chronoshifts/app.dart';
import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/space/domain/repositories/project_repository.dart';
import 'package:chronoshifts/features/space/domain/repositories/task_repository.dart';
import 'package:chronoshifts/features/space/presentation/cubit/project_filter_cubit.dart';
import 'package:chronoshifts/features/space/presentation/pages/space_page.dart';
import 'package:chronoshifts/features/splash/presentation/pages/splash_page.dart';
import 'package:chronoshifts/features/time/presentation/widgets/gantt_view.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// เปิดแอปแล้วสลับไป Lens Time
Future<void> pumpToTime(WidgetTester tester) async {
  await tester.pumpWidget(const ChronoShiftApp());
  await tester.pump(SplashPage.total + const Duration(milliseconds: 100));
  await tester.pumpAndSettle();
  await tester.tap(find.text(Lens.time.label));
  await tester.pumpAndSettle();
}

/// วงกลมสีน้ำเงินรอบเลขวันของ "วันนี้" บนหัวตาราง
Finder todayMarker() => find.descendant(
  of: find.byType(GanttView),
  matching: find.byWidgetPredicate(
    (w) =>
        w is Container &&
        w.decoration is BoxDecoration &&
        (w.decoration! as BoxDecoration).shape == BoxShape.circle &&
        (w.decoration! as BoxDecoration).color == timeAccent.hex,
  ),
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('th');
  });

  setUp(() async {
    await getIt.reset();
    configureDependencies(database: AppDatabase(NativeDatabase.memory()));
  });

  group('ตัวสลับมุมมอง', () {
    testWidgets('เริ่มที่ไทม์ไลน์ และคำบรรยายใต้หัวข้อเปลี่ยนตามมุมมอง', (
      tester,
    ) async {
      await pumpToTime(tester);

      expect(find.text('ภาพรวมทั้งโครงการ'), findsOneWidget);
      expect(find.text('นัดหมายรายวัน'), findsNothing);

      await tester.tap(find.text('วัน'));
      await tester.pumpAndSettle();

      expect(find.text('นัดหมายรายวัน'), findsOneWidget);
      expect(find.text('ภาพรวมทั้งโครงการ'), findsNothing);
    });

    testWidgets('มุมมองวันยังว่างไว้ให้ ticket 08', (tester) async {
      await pumpToTime(tester);

      await tester.tap(find.text('วัน'));
      await tester.pumpAndSettle();

      expect(find.byType(GanttView), findsNothing);
      expect(find.text('มุมมองรายวันยังไม่พร้อม'), findsOneWidget);
    });
  });

  group('ไทม์ไลน์', () {
    testWidgets('ยังไม่มีโปรเจกต์และงานที่มีวันที่ ขึ้น empty state', (
      tester,
    ) async {
      await pumpToTime(tester);

      expect(find.text('ยังไม่มีอะไรในตาราง'), findsOneWidget);
      expect(find.byType(GanttView), findsNothing);
    });

    testWidgets('งานที่ไม่มีวันที่ทั้งคู่ ไม่ขึ้นบนไทม์ไลน์', (tester) async {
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

    testWidgets('งานในกล่องเข้าที่มีวันที่ อยู่เป็นกลุ่มท้ายสุด', (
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

    testWidgets('งานที่เสร็จแล้วชื่อถูกขีดฆ่าบนคอลัมน์ซ้าย', (tester) async {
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

    testWidgets('เปิดมาแล้วเส้นวันนี้อยู่ในจอ ถึงช่วงเวลาจะยาวเป็นเดือน', (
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

    testWidgets('หัวตารางกับรางกว้างเท่ากันเป๊ะ ช่องวันจะได้ไม่เหลื่อม', (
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

    testWidgets('ลากคอลัมน์ชื่อแนวนอนแล้วรางเลื่อนตาม ไม่ใช่เด้งไป Space', (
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

  group('กระโดดไป Space', () {
    testWidgets('แตะชื่อโปรเจกต์แล้วไป Space ที่กรองโปรเจกต์นั้นไว้', (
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
}
