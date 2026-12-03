import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/repositories/project_repository.dart';
import 'package:chronoshifts/features/space/domain/repositories/task_repository.dart';
import 'package:chronoshifts/features/space/domain/task_grouping.dart';
import 'package:chronoshifts/features/space/presentation/cubit/project_filter_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/projects_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/tasks_cubit.dart';
import 'package:chronoshifts/features/space/presentation/pages/space_page.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_tabs.dart';
import 'package:chronoshifts/features/space/presentation/widgets/space_overview_card.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_card.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_form_sheet.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_group_card.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/app_widget_fixture.dart';

final _today = DateTime(2026, 8, 24);

Future<void> _pumpSpace(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double scale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final projects = getIt<ProjectsCubit>()..start();
  final tasks = getIt<TasksCubit>()..start();
  await tester.pumpWidget(
    MaterialApp(
      theme: buildLightTheme(),
      locale: const Locale('th'),
      home: Scaffold(
        body: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: projects),
            BlocProvider.value(value: tasks),
            BlocProvider.value(value: getIt<ProjectFilterCubit>()),
          ],
          child: SpacePage(todayProvider: () => _today),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<Project> _addProject(String name, {String color = 'purple'}) =>
    getIt<ProjectRepository>().create(name: name, color: color);

Future<void> _addTask(
  String title, {
  String? projectId,
  DateTime? start,
  DateTime? end,
  bool done = false,
}) async {
  final repository = getIt<TaskRepository>();
  final task = await repository.create(
    title: title,
    projectId: projectId,
    startDate: start,
    endDate: end,
    detail: '',
    note: '',
  );
  if (done) await repository.update(task.copyWith(done: true));
}

Finder _inTabs(String label) =>
    find.descendant(of: find.byType(ProjectTabs), matching: find.text(label));

Finder _inGroup(String label) => find.descendant(
  of: find.byType(TaskGroupCard),
  matching: find.text(label),
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('th');
  });

  setUp(() async {
    await getIt.reset();
    configureDependencies(database: AppDatabase(NativeDatabase.memory()));
  });

  group('การ์ดสรุป', () {
    appTestWidgets('รวมงานทุกกลุ่ม นับสถานะเฉพาะงานที่ยังไม่เสร็จ', (
      tester,
    ) async {
      final project = await _addProject('เว็บ');
      await _addTask(
        'เลยกำหนด',
        projectId: project.id,
        end: DateTime(2026, 8, 20),
      );
      await _addTask('วันนี้', start: _today, end: _today);
      await _addTask(
        'เสร็จแล้วแต่เลยกำหนด',
        end: DateTime(2026, 8),
        done: true,
      );
      await _pumpSpace(tester);

      expect(find.byType(SpaceOverviewCard), findsOneWidget);
      expect(find.text('เหลืออีก 2 งาน'), findsOneWidget);
      expect(find.text('ทำไปแล้ว 1 จาก 3 งาน'), findsOneWidget);
      expect(find.text('33%'), findsOneWidget);
    });

    appTestWidgets('เคลียร์งานหมดแล้วเปลี่ยนคำ ไม่โชว์ว่าเหลือศูนย์งาน', (
      tester,
    ) async {
      await _addTask('เสร็จแล้ว', done: true);
      await _pumpSpace(tester);

      expect(find.text('เคลียร์งานหมดแล้ว'), findsOneWidget);
      expect(find.text('ทำครบทั้ง 1 งาน'), findsOneWidget);
      expect(find.textContaining('เหลืออีก'), findsNothing);
    });

    appTestWidgets('ไม่มีงานเลยไม่ต้องมีการ์ดสรุป', (tester) async {
      await _pumpSpace(tester);

      expect(find.byType(SpaceOverviewCard), findsNothing);
    });

    appTestWidgets('กรองเหลือกลุ่มเดียว ซ่อนการ์ดสรุปเพราะซ้ำกับหัวกลุ่ม', (
      tester,
    ) async {
      final project = await _addProject('เว็บ');
      await _addTask('งาน', projectId: project.id);
      await _pumpSpace(tester);
      expect(find.byType(SpaceOverviewCard), findsOneWidget);

      getIt<ProjectFilterCubit>().select(project.id);
      await tester.pumpAndSettle();

      expect(find.byType(SpaceOverviewCard), findsNothing);
    });

    appTestWidgets('screen reader ได้ยินสรุปครบในก้อนเดียว', (tester) async {
      final semantics = tester.ensureSemantics();
      await _addTask('งาน', end: DateTime(2026, 8, 20));
      await _pumpSpace(tester);

      final label = tester.getSemantics(find.byType(SpaceOverviewCard)).label;
      expect(label, contains('เหลืออีก 1 งาน'));
      expect(label, contains('เลยกำหนด 1'));
      semantics.dispose();
    });
  });

  group('แถบกรอง', () {
    appTestWidgets('นับเฉพาะงานที่ยังไม่เสร็จ แท็บที่ไม่มีงานค้างไม่ขึ้นเลข', (
      tester,
    ) async {
      final project = await _addProject('เว็บ');
      await _addProject('ว่าง');
      await _addTask('ก', projectId: project.id);
      await _addTask('ข', projectId: project.id);
      await _addTask('ค', projectId: project.id, done: true);
      await _addTask('ง');
      await _pumpSpace(tester);

      expect(_inTabs('3'), findsOneWidget, reason: 'ทั้งหมด');
      expect(_inTabs('2'), findsOneWidget, reason: 'โปรเจกต์เว็บ');
      expect(_inTabs('1'), findsOneWidget, reason: 'กล่องเข้า');
      expect(_inTabs('0'), findsNothing);
    });

    appTestWidgets('แท็บน้อยยังชิดซ้าย ไม่ลอยไปกลางจอ', (tester) async {
      await _pumpSpace(tester);

      expect(tester.getTopLeft(_inTabs('ทั้งหมด')).dx, lessThan(40));
      expect(tester.getSize(find.byType(ProjectTabs)).width, 390);
    });

    appTestWidgets('กรองจาก Lens อื่น แท็บที่อยู่นอกจอเลื่อนเข้ามาเอง', (
      tester,
    ) async {
      Project? last;
      for (var i = 0; i < 12; i++) {
        last = await _addProject('โปรเจกต์ที่ $i');
      }
      await _pumpSpace(tester);
      expect(
        tester.getTopLeft(_inTabs(last!.name)).dx,
        greaterThan(390),
        reason: 'ตอนเริ่มต้องอยู่นอกจอ เทสต์นี้ถึงจะมีความหมาย',
      );

      getIt<ProjectFilterCubit>().select(last.id);
      await tester.pumpAndSettle();

      final box = tester.getRect(_inTabs(last.name));
      expect(box.left, greaterThanOrEqualTo(0));
      expect(box.right, lessThanOrEqualTo(390));
    });
  });

  group('การ์ดกลุ่ม', () {
    appTestWidgets('แตะหัวกลุ่มแล้วงานถูกยุบ แตะซ้ำแล้วกางกลับ', (
      tester,
    ) async {
      final project = await _addProject('เว็บ');
      await _addTask('งานในเว็บ', projectId: project.id);
      await _addTask('งานในกล่องเข้า');
      await _pumpSpace(tester);

      await tester.tap(_inGroup('เว็บ'));
      await tester.pumpAndSettle();
      expect(find.text('งานในเว็บ'), findsNothing);
      expect(find.text('งานในกล่องเข้า'), findsOneWidget);

      await tester.tap(_inGroup('เว็บ'));
      await tester.pumpAndSettle();
      expect(find.text('งานในเว็บ'), findsOneWidget);
    });

    appTestWidgets('กลุ่มที่ยุบยังบอกงานเหลือและงานเลยกำหนด', (tester) async {
      final project = await _addProject('เว็บ');
      await _addTask(
        'งานค้างนาน',
        projectId: project.id,
        end: DateTime(2026, 8, 20),
      );
      await _addTask('ยังไม่ถึง', projectId: project.id);
      await _pumpSpace(tester);

      await tester.tap(_inGroup('เว็บ'));
      await tester.pumpAndSettle();

      expect(find.text('งานค้างนาน'), findsNothing, reason: 'งานถูกซ่อนอยู่');
      expect(_inGroup('เหลือ 2 งาน'), findsOneWidget);
      // บนจอย่อเป็นไอคอนกับตัวเลข แต่ screen reader ต้องได้ยินคำเต็ม
      // ป้ายถูกรวมเข้าโหนดเดียวกับปุ่มหัวกลุ่ม จึงอ่านจากโหนดนั้น
      final header = tester.getSemantics(_inGroup('เหลือ 2 งาน'));
      expect(header.getSemanticsData().label, contains('เลยกำหนด 1'));
      expect(header.getSemanticsData().label, contains('เหลือ 2 งาน'));
      expect(
        header.getSemanticsData().hasAction(SemanticsAction.tap),
        isTrue,
        reason: 'หัวกลุ่มต้องกดยุบ/กางได้จาก screen reader',
      );
      expect(
        find.descendant(
          of: find.byType(TaskGroupCard),
          matching: find.byIcon(Icons.error_outline_rounded),
        ),
        findsOneWidget,
      );
    });

    appTestWidgets('ช่วงวันที่ที่วางต่อท้ายไม่พอ ย้ายลงบรรทัดใหม่ทั้งก้อน', (
      tester,
    ) async {
      final project = await getIt<ProjectRepository>().create(
        name: 'เว็บ',
        color: 'purple',
        startDate: DateTime(2026, 8, 3),
        endDate: DateTime(2026, 10, 30),
      );
      await _addTask(
        'งานค้างนาน',
        projectId: project.id,
        end: DateTime(2026, 8, 20),
      );
      // กว้างพอให้ช่วงวันที่อยู่ในบรรทัดเดียว แต่ไม่พอวางต่อจากจำนวนงาน
      // คิดจากฟอนต์ทดสอบซึ่งกว้างกว่าฟอนต์จริง
      await _pumpSpace(tester, size: const Size(420, 800));

      final range = thaiRange(project.startDate, project.endDate)!;
      final count = _inGroup('เหลือ 1 งาน');
      expect(
        tester.getTopLeft(_inGroup(range)).dy,
        greaterThan(tester.getTopLeft(count).dy),
        reason: 'ต้องขึ้นบรรทัดใหม่ เทสต์นี้ถึงจะมีความหมาย',
      );
      expect(
        tester.getSize(_inGroup(range)).height,
        tester.getSize(count).height,
        reason: 'ขึ้นบรรทัดใหม่ทั้งก้อน ไม่แตกเป็นสองบรรทัดในตัวเอง',
      );
      expect(tester.takeException(), isNull);
    });

    appTestWidgets('ยุบไว้แล้วกรองกลุ่มนั้น ต้องเห็นงาน ไม่ใช่จอว่าง', (
      tester,
    ) async {
      final project = await _addProject('เว็บ');
      await _addTask('งานในเว็บ', projectId: project.id);
      await _pumpSpace(tester);
      await tester.tap(_inGroup('เว็บ'));
      await tester.pumpAndSettle();
      expect(find.text('งานในเว็บ'), findsNothing);

      getIt<ProjectFilterCubit>().select(project.id);
      await tester.pumpAndSettle();

      expect(find.text('งานในเว็บ'), findsOneWidget);
      expect(
        find.byIcon(Icons.expand_more_rounded),
        findsNothing,
        reason: 'กลุ่มเดียวบนจอไม่ต้องยุบ',
      );
    });

    appTestWidgets('แตะดินสอแก้โปรเจกต์ ไม่เผลอยุบกลุ่มไปด้วย', (tester) async {
      final project = await _addProject('เว็บ');
      await _addTask('งานในเว็บ', projectId: project.id);
      await _pumpSpace(tester);

      expect(
        find.bySemanticsLabel('แก้ไขโปรเจกต์ เว็บ'),
        findsOneWidget,
        reason: 'ปุ่มซ้อนในหัวกลุ่มต้องแยกให้ screen reader อ่านเป็นคนละปุ่ม',
      );

      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      expect(find.text('แก้ไขโปรเจกต์'), findsOneWidget);

      await tester.tap(find.text('ยกเลิก'));
      await tester.pumpAndSettle();
      expect(find.text('งานในเว็บ'), findsOneWidget);
    });

    appTestWidgets('ช่องติ๊กใช้สีของโปรเจกต์ และงานยังติ๊กเสร็จได้จากในการ์ด', (
      tester,
    ) async {
      final project = await _addProject('เว็บ');
      await _addTask('งานในเว็บ', projectId: project.id);
      await _pumpSpace(tester);

      final card = tester.widget<TaskCard>(find.byType(TaskCard));
      expect(card.accent.id, 'purple');

      await tester.tap(find.bySemanticsLabel('ยังไม่เสร็จ'));
      await tester.pumpAndSettle();

      expect(find.text('งานในเว็บ'), findsNothing);
      expect(find.text('เสร็จแล้ว 1 รายการ'), findsOneWidget);
    });

    appTestWidgets('กรองโปรเจกต์ที่ว่าง แตะเพิ่มงานแล้วฟอร์มเลือกโปรเจกต์ให้', (
      tester,
    ) async {
      final project = await _addProject('เว็บ');
      await _pumpSpace(tester);
      getIt<ProjectFilterCubit>().select(project.id);
      await tester.pumpAndSettle();

      await tester.tap(find.text('เพิ่มงาน'));
      await tester.pumpAndSettle();

      final form = tester.widget<TaskFormSheet>(find.byType(TaskFormSheet));
      expect(form.defaultProjectId, project.id);
    });

    appTestWidgets('กลุ่มกล่องเข้าไม่มีปุ่มแก้ไข', (tester) async {
      await _addTask('งาน');
      await _pumpSpace(tester);
      expect(
        find.descendant(
          of: find.byType(TaskGroupCard),
          matching: find.byIcon(Icons.edit_outlined),
        ),
        findsNothing,
      );
      expect(getIt<ProjectFilterCubit>().state, isNot(inboxFilterId));
    });
  });

  group('จอว่าง', () {
    appTestWidgets('มีปุ่มเริ่มต้นสองทาง กดแล้วเปิดฟอร์มถูกตัว', (
      tester,
    ) async {
      await _pumpSpace(tester);
      expect(find.text('ยังไม่มีงาน'), findsOneWidget);

      await tester.tap(find.text('เพิ่มงานแรก'));
      await tester.pumpAndSettle();
      expect(find.text('งานใหม่'), findsOneWidget);
      await tester.tap(find.text('ยกเลิก'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('สร้างโปรเจกต์'));
      await tester.pumpAndSettle();
      expect(find.text('โปรเจกต์ใหม่'), findsOneWidget);
    });

    appTestWidgets('จอเตี้ยตัวอักษรใหญ่ เนื้อหาเลื่อนได้ ไม่ล้น', (
      tester,
    ) async {
      await _pumpSpace(tester, size: const Size(320, 420), scale: 2);

      expect(tester.takeException(), isNull);
      expect(find.text('เพิ่มงานแรก'), findsOneWidget);
    });
  });

  group('รายการหนาแน่น', () {
    Future<void> seedDense() async {
      for (var p = 0; p < 12; p++) {
        final project = await _addProject(
          'โปรเจกต์ชื่อยาวที่ควรถูกตัดท้ายเมื่อจอแคบมาก ๆ ลำดับที่ $p',
          color: p.isEven ? 'orange' : '#C2388F',
        );
        for (var t = 0; t < 8; t++) {
          await _addTask(
            'งานที่ $t ของโปรเจกต์ $p ซึ่งชื่อยาวจนขึ้นบรรทัดที่สองแน่นอน',
            projectId: project.id,
            start: DateTime(2026, 8, 20 + t),
            end: DateTime(2026, 8, 21 + t),
            done: t == 7,
          );
        }
      }
    }

    for (final (size, scale) in [
      (const Size(390, 844), 1.0),
      (const Size(320, 568), 1.3),
      (const Size(320, 568), 2.0),
    ]) {
      appTestWidgets('12 โปรเจกต์ 96 งาน ไม่ล้นที่ $size ตัวอักษร $scale', (
        tester,
      ) async {
        await seedDense();
        await _pumpSpace(tester, size: size, scale: scale);
        expect(tester.takeException(), isNull);

        await tester.drag(find.byType(ListView), Offset(0, -size.height * 3));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(TaskGroupCard), findsWidgets);
      });
    }

    appTestWidgets('ชื่องานยาวมากถูกตัดที่สองบรรทัด ไม่ดันแถวสูงเกินจอ', (
      tester,
    ) async {
      // ไม่เกิน 200 หน่วยที่คอลัมน์ title รับ
      final longTitle = 'ชื่องานที่ยาวมาก ' * 11;
      await _addTask(longTitle.trim());
      await _pumpSpace(tester);

      expect(tester.getSize(find.byType(TaskCard)).height, lessThan(120));
    });

    appTestWidgets('ลดการเคลื่อนไหว แอนิเมชันของการ์ดกลุ่มจบทันที', (
      tester,
    ) async {
      await _addTask('งาน');
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await _pumpSpace(tester);

      expect(
        tester.widget<AnimatedSize>(find.byType(AnimatedSize)).duration,
        Duration.zero,
      );
      expect(
        tester.widget<AnimatedSwitcher>(find.byType(AnimatedSwitcher)).duration,
        Duration.zero,
      );
    });
  });
}
