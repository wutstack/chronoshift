import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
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

import '../../../core/widgets/text_width_test.dart' show NonlinearScaler;
import '../../../helpers/app_widget_fixture.dart';

final _today = DateTime(2026, 8, 24);

Future<void> _pumpSpace(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double scale = 1,
  TextScaler? scaler,
  ThemeData? theme,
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
      theme: theme ?? buildLightTheme(),
      locale: const Locale('th'),
      // ตัวอักษรขยายแบบไม่เป็นเส้นตรงของ Android 14 ขึ้นไป
      builder: scaler == null
          ? null
          : (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: scaler),
              child: child!,
            ),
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

Finder _inGroup(String label) =>
    find.descendant(of: find.byType(TaskGroupCard), matching: find.text(label));

/// รอให้การเขียนลง drift ไหลกลับขึ้นจอ — stream ของ drift ใช้ async จริง
Future<void> _settleWrite(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pump();
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pump();
}

Finder _cardOf(String project) =>
    find.ancestor(of: find.text(project), matching: find.byType(TaskGroupCard));

Finder _doneBoxOf(String title) => find.descendant(
  of: find.ancestor(of: find.text(title), matching: find.byType(TaskCard)),
  matching: find.byType(TaskDoneBox),
);

void _reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// พื้นและเส้นขอบของชิปกรองที่มีข้อความ [label]
BoxDecoration _chip(WidgetTester tester, String label) =>
    tester
            .widget<AnimatedContainer>(
              find.ancestor(
                of: _inTabs(label),
                matching: find.byType(AnimatedContainer),
              ),
            )
            .decoration!
        as BoxDecoration;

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
      expect(_inGroup('2 งาน'), findsOneWidget);
      // บนจอย่อเป็นไอคอนกับตัวเลข แต่ screen reader ต้องได้ยินคำเต็ม
      // จากป้ายของหัวการ์ด
      final header = tester.getSemantics(_inGroup('2 งาน'));
      expect(header.getSemanticsData().label, contains('เลยกำหนด 1'));
      expect(header.getSemanticsData().label, contains('ค้าง 2 งาน'));
      expect(
        header.getSemanticsData().hasAction(SemanticsAction.tap),
        isTrue,
        reason: 'หัวกลุ่มต้องกดยุบ/กางได้จาก screen reader',
      );
      expect(
        header.getSemanticsData().hasAction(SemanticsAction.expand),
        isTrue,
        reason: 'ยุบอยู่ ต้องสั่งกางได้และ Android อ่านว่าหุบอยู่',
      );
      expect(header, isSemantics(hasExpandedState: true, isExpanded: false));
      expect(
        find.descendant(
          of: find.byType(TaskGroupCard),
          matching: find.byIcon(Icons.error_outline_rounded),
        ),
        findsOneWidget,
      );
    });

    for (final (label, size, scaler) in [
      (
        '320 ตัวอักษร 1.3 เท่า',
        const Size(320, 640),
        const TextScaler.linear(1.3),
      ),
      ('320 แบบ Android 14', const Size(320, 640), const NonlinearScaler()),
    ]) {
      appTestWidgets('จอ $label จำนวนงานลงไปอยู่ใต้ชื่อ ไม่บีบชื่อโปรเจกต์', (
        tester,
      ) async {
        final project = await getIt<ProjectRepository>().create(
          name: 'เว็บ',
          color: 'purple',
          startDate: DateTime(2026, 8, 3),
          endDate: DateTime(2026, 10, 30),
        );
        await _addTask('งาน', projectId: project.id);
        await _pumpSpace(tester, size: size, scaler: scaler);

        final name = tester.getRect(_inGroup('เว็บ'));
        final count = tester.getRect(_inGroup('1 งาน'));
        expect(tester.takeException(), isNull);
        // อยู่บรรทัดย่อยใต้ชื่อ เริ่มที่แนวเดียวกับชื่อ ไม่ได้อยู่ขวาของชื่อ
        expect(count.left, closeTo(name.left, 1));
        expect(count.top, greaterThanOrEqualTo(name.bottom - 1));
        // ช่วงวันที่ไม่หักกลางก้อนตรวจด้วยฟอนต์จริงใน ui_regression_test
      });
    }

    appTestWidgets('จอกว้าง จำนวนงานอยู่ขวาของชื่อตามดีไซน์', (tester) async {
      final project = await _addProject('เว็บ');
      await _addTask('งาน', projectId: project.id);
      await _pumpSpace(tester);

      final name = tester.getRect(_inGroup('เว็บ'));
      final count = tester.getRect(_inGroup('1 งาน'));
      expect(count.left, greaterThan(name.right));
      expect(count.center.dy, closeTo(name.center.dy, 4));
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

      await tester.tap(find.bySemanticsLabel('ปิด'));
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
      expect(find.bySemanticsLabel('เสร็จแล้ว 1 งานใน เว็บ'), findsOneWidget);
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
      await tester.tap(find.bySemanticsLabel('ปิด'));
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

      // ระยะศูนย์ทำให้ทั้งสองตัวพัง จึงไม่ใช้เลยเมื่อลดการเคลื่อนไหว
      // (docs/troubleshooting/animated-size-zero-duration-layout-error.md,
      // animated-switcher-zero-duration-overlap.md)
      expect(find.byType(AnimatedSize), findsNothing);
      expect(find.byType(AnimatedSwitcher), findsNothing);
    });

    appTestWidgets('ลดการเคลื่อนไหว ยุบและกางการ์ดทันทีโดยไม่ล้ม', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final project = await _addProject('เว็บ');
      await _addTask('งานในเว็บ', projectId: project.id);
      await _addTask('งานในกล่องเข้า');
      await _pumpSpace(tester);

      await tester.tap(_inGroup('เว็บ'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('งานในเว็บ'), findsNothing);

      await tester.tap(_inGroup('เว็บ'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('งานในเว็บ'), findsOneWidget);
    });

    appTestWidgets('ลดการเคลื่อนไหว เพิ่มงานแรกแล้วจอว่างหายทันที', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await _pumpSpace(tester);
      expect(find.text('ยังไม่มีงาน'), findsOneWidget);

      await _addTask('งานแรก');
      await _settleWrite(tester);

      expect(find.text('งานแรก'), findsOneWidget);
      expect(find.text('ยังไม่มีงาน'), findsNothing);
    });
  });

  group('Pop Bento', () {
    appTestWidgets(
      'การ์ดโปรเจกต์มุม 28 หัวการ์ดเป็น heading บอกชื่อและงานค้าง',
      (tester) async {
        final semantics = tester.ensureSemantics();
        final project = await _addProject('เว็บ');
        await _addTask('ก', projectId: project.id);
        await _addTask('ข', projectId: project.id, end: DateTime(2026, 8, 20));
        await _addTask('ค', projectId: project.id, done: true);
        await _pumpSpace(tester);

        final material = tester.widget<Material>(
          find
              .descendant(of: _cardOf('เว็บ'), matching: find.byType(Material))
              .first,
        );
        expect(material.borderRadius, BorderRadius.circular(radiusTile));
        expect(radiusTile, 28);

        final header = tester.getSemantics(_inGroup('เว็บ')).getSemanticsData();
        // Android ประกาศ heading จาก headingLevel เท่านั้น
        expect(header.headingLevel, greaterThan(0));
        expect(header.label, 'เว็บ ค้าง 2 งาน เลยกำหนด 1');
        expect(_inGroup('2 งาน'), findsOneWidget);
        semantics.dispose();
      },
    );

    appTestWidgets('การ์ดงานเดียว แถวงานเป็นโหนดของตัวเอง ไม่กินทั้งการ์ด', (
      tester,
    ) async {
      // ListView ทำให้การ์ดแต่ละใบเป็นโหนด ถ้าแถวไม่ใช่ container แถวจะรวม
      // เข้ากับโหนดของการ์ด TalkBack ไฮไลต์ทั้งการ์ดและอ่านงานก่อนหัวการ์ด
      final semantics = tester.ensureSemantics();
      final project = await _addProject('เว็บ');
      await _addTask('งานเดียว', projectId: project.id);
      await _pumpSpace(tester);

      final row = tester.getSemantics(find.text('งานเดียว'));
      expect(row.label, contains('งานเดียว'));
      expect(
        row.rect.height,
        lessThan(tester.getSize(_cardOf('เว็บ')).height - 40),
      );
      expect(row.rect.height, tester.getSize(find.byType(TaskCard)).height);
      semantics.dispose();
    });

    appTestWidgets('กล่องเข้าเป็นการ์ดสีเทาของตัวเอง ปักบนสุด มีไอคอนกำกับ', (
      tester,
    ) async {
      final project = await _addProject('เว็บ');
      await _addTask('งานในเว็บ', projectId: project.id);
      await _addTask('งานในกล่องเข้า');
      await _pumpSpace(tester);

      final cards = find.byType(TaskGroupCard);
      expect(cards, findsNWidgets(2));
      expect(
        find.descendant(of: cards.first, matching: find.text('กล่องเข้า')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: cards.first,
          matching: find.byIcon(Icons.inbox_outlined),
        ),
        findsOneWidget,
      );
    });

    appTestWidgets('แถบเสร็จแล้วบอกจำนวน ชื่อโปรเจกต์ และสถานะกาง/หุบ', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final project = await _addProject('เว็บ');
      await _addTask('ยังค้าง', projectId: project.id);
      await _addTask('เสร็จหนึ่ง', projectId: project.id, done: true);
      await _addTask('เสร็จสอง', projectId: project.id, done: true);
      await _addTask('เสร็จในกล่องเข้า', done: true);
      await _pumpSpace(tester);

      final bar = find.bySemanticsLabel('เสร็จแล้ว 2 งานใน เว็บ');
      expect(bar, findsOneWidget);
      expect(
        find.bySemanticsLabel('เสร็จแล้ว 1 งานในกล่องเข้า'),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(bar),
        isSemantics(
          label: 'เสร็จแล้ว 2 งานใน เว็บ',
          isButton: true,
          hasExpandedState: true,
          isExpanded: false,
          hasTapAction: true,
        ),
      );

      final closed = tester.getSemantics(bar).getSemanticsData();
      expect(closed.hasAction(SemanticsAction.expand), isTrue);
      expect(closed.hasAction(SemanticsAction.collapse), isFalse);

      await tester.tap(bar);
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(bar),
        isSemantics(hasExpandedState: true, isExpanded: true),
      );
      // Android 16 อ่านสถานะจาก action คู่กับสถานะ: หุบอยู่มี expand
      // กางอยู่มี collapse
      final open = tester.getSemantics(bar).getSemanticsData();
      expect(open.hasAction(SemanticsAction.collapse), isTrue);
      expect(open.hasAction(SemanticsAction.expand), isFalse);
      semantics.dispose();
    });

    appTestWidgets('กางแถบ งานที่เสร็จอยู่ในการ์ดเดียวกัน ขยายตาม motionPage', (
      tester,
    ) async {
      final web = await _addProject('เว็บ');
      final app = await _addProject('แอป');
      await _addTask('งานเว็บ', projectId: web.id);
      await _addTask('เว็บที่เสร็จ', projectId: web.id, done: true);
      await _addTask('งานแอป', projectId: app.id);
      await _pumpSpace(tester);

      final before = tester.getSize(_cardOf('เว็บ')).height;
      await tester.tap(find.bySemanticsLabel('เสร็จแล้ว 1 งานใน เว็บ'));
      await tester.pump();
      // ทีละเฟรมเหมือนบนเครื่อง การ์ดซ้อน AnimatedSize ไว้สองชั้น (ยุบการ์ด
      // กับกางแถบ) ชั้นนอกตามชั้นในช้าไปหนึ่งเฟรม ถ้ากระโดดทีเดียวจะวัดไม่เห็น
      for (var elapsed = Duration.zero; elapsed < motionPage * 0.5;) {
        const frame = Duration(milliseconds: 16);
        await tester.pump(frame);
        elapsed += frame;
      }
      final halfway = tester.getSize(_cardOf('เว็บ')).height;
      await tester.pumpAndSettle();
      final after = tester.getSize(_cardOf('เว็บ')).height;

      expect(halfway, greaterThan(before));
      expect(halfway, lessThan(after));
      // แถบกางด้วย AnimatedSize ของตัวเองตาม motionPage ไม่ใช่ได้ผลพลอยได้
      // จากตัวที่ยุบทั้งการ์ด (ตัวนั้นครอบแถวงานที่ยังไม่เสร็จด้วย)
      final own = find
          .ancestor(
            of: find.text('เว็บที่เสร็จ'),
            matching: find.byType(AnimatedSize),
          )
          .first;
      expect(tester.widget<AnimatedSize>(own).duration, motionPage);
      expect(
        find.descendant(of: own, matching: find.text('งานเว็บ')),
        findsNothing,
      );
      expect(
        find.descendant(
          of: _cardOf('เว็บ'),
          matching: find.text('เว็บที่เสร็จ'),
        ),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(find.text('เว็บที่เสร็จ')).dy,
        lessThan(tester.getTopLeft(_cardOf('แอป')).dy),
        reason: 'งานที่เสร็จอยู่ท้ายการ์ดของมันเอง ไม่ลอยไปที่อื่น',
      );
    });

    appTestWidgets('ลดการเคลื่อนไหว แถบกางเต็มทันที', (tester) async {
      _reduceMotion(tester);
      final web = await _addProject('เว็บ');
      await _addTask('งานเว็บ', projectId: web.id);
      await _addTask('เว็บที่เสร็จ', projectId: web.id, done: true);
      await _pumpSpace(tester);

      await tester.tap(find.bySemanticsLabel('เสร็จแล้ว 1 งานใน เว็บ'));
      await tester.pump();
      final now = tester.getSize(_cardOf('เว็บ')).height;
      await tester.pumpAndSettle();

      expect(tester.getSize(_cardOf('เว็บ')).height, now);
      expect(find.text('เว็บที่เสร็จ'), findsOneWidget);
    });

    appTestWidgets(
      'ติ๊กงาน ช่องติ๊กเด้ง ค้างให้เห็น แล้วย้ายไปใต้แถบของการ์ดนั้น',
      (tester) async {
        final web = await _addProject('เว็บ');
        final app = await _addProject('แอป');
        await _addTask('ทำหน้าแรก', projectId: web.id);
        await _addTask('ทำหน้าติดต่อ', projectId: web.id);
        await _addTask('งานแอป', projectId: app.id);
        await _pumpSpace(tester);

        await tester.tap(_doneBoxOf('ทำหน้าแรก'));
        await _settleWrite(tester);

        // บันทึกแล้ว แต่แถวยังค้างที่เดิมพร้อมเครื่องหมายถูกที่เด้ง
        expect(
          tester.widget<TaskDoneBox>(_doneBoxOf('ทำหน้าแรก')).done,
          isTrue,
        );
        // ตัวนอกสุดคือการเด้งของช่อง ตัวในคือเครื่องหมายถูกที่ค่อย ๆ ขยาย
        final pop = tester.widget<ScaleTransition>(
          find
              .descendant(
                of: _doneBoxOf('ทำหน้าแรก'),
                matching: find.byType(ScaleTransition),
              )
              .first,
        );
        expect(pop.scale.value, isNot(1), reason: 'ช่องติ๊กกำลังเด้ง');
        expect(find.bySemanticsLabel('เสร็จแล้ว 1 งานใน เว็บ'), findsOneWidget);

        final slot = find
            .ancestor(
              of: find.text('ทำหน้าแรก'),
              matching: find.byType(ClipRect),
            )
            .first;
        final rowHeight = tester.getSize(slot).height;
        await tester.pump(motionCollapseHold * 0.9);
        expect(tester.getSize(slot).height, rowHeight, reason: 'ยังค้างอยู่');
        await tester.pump(motionCollapseHold * 0.1 + motionCollapse * 0.5);
        expect(tester.getSize(slot).height, lessThan(rowHeight));

        await tester.pumpAndSettle();
        expect(find.text('ทำหน้าแรก'), findsNothing);
        expect(find.text('ทำหน้าติดต่อ'), findsOneWidget);
        expect(find.text('งานแอป'), findsOneWidget);

        await tester.tap(find.bySemanticsLabel('เสร็จแล้ว 1 งานใน เว็บ'));
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: _cardOf('เว็บ'),
            matching: find.text('ทำหน้าแรก'),
          ),
          findsOneWidget,
        );
      },
    );

    appTestWidgets('ติ๊กตอนแถบกางอยู่ งานไม่ขึ้นซ้ำสองที่ระหว่างค้าง', (
      tester,
    ) async {
      final web = await _addProject('เว็บ');
      await _addTask('ทำหน้าแรก', projectId: web.id);
      await _addTask('เสร็จก่อน', projectId: web.id, done: true);
      await _pumpSpace(tester);
      await tester.tap(find.bySemanticsLabel('เสร็จแล้ว 1 งานใน เว็บ'));
      await tester.pumpAndSettle();

      await tester.tap(_doneBoxOf('ทำหน้าแรก'));
      await _settleWrite(tester);

      expect(find.text('ทำหน้าแรก'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('ทำหน้าแรก'), findsOneWidget, reason: 'ย้ายลงไปใต้แถบ');
      expect(find.bySemanticsLabel('เสร็จแล้ว 2 งานใน เว็บ'), findsOneWidget);
    });

    appTestWidgets('ลดการเคลื่อนไหว ติ๊กแล้วงานย้ายใต้แถบทันที ไม่ค้าง', (
      tester,
    ) async {
      _reduceMotion(tester);
      final web = await _addProject('เว็บ');
      await _addTask('ทำหน้าแรก', projectId: web.id);
      await _addTask('ทำหน้าติดต่อ', projectId: web.id);
      await _pumpSpace(tester);

      await tester.tap(_doneBoxOf('ทำหน้าแรก'));
      await _settleWrite(tester);

      expect(find.text('ทำหน้าแรก'), findsNothing);
      expect(find.bySemanticsLabel('เสร็จแล้ว 1 งานใน เว็บ'), findsOneWidget);
    });

    appTestWidgets('ปิดหน้าระหว่างงานที่ติ๊กกำลังค้าง ไม่มีตัวจับเวลาค้าง', (
      tester,
    ) async {
      final web = await _addProject('เว็บ');
      await _addTask('ทำหน้าแรก', projectId: web.id);
      await _pumpSpace(tester);

      await tester.tap(_doneBoxOf('ทำหน้าแรก'));
      await _settleWrite(tester);
      await tester.pump(motionCollapseHold * 0.5);

      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    });

    for (final (name, theme) in [
      ('สว่าง', buildLightTheme()),
      ('มืด', buildDarkTheme()),
    ]) {
      appTestWidgets('ธีม$name ชิปที่เลือกพื้นสี Space ชิปอื่นโปร่งมีเส้นขอบ', (
        tester,
      ) async {
        final t = theme.extension<AppTokens>()!;
        await _addTask('งาน');
        await _pumpSpace(tester, theme: theme);

        final selected = _chip(tester, 'ทั้งหมด');
        expect(selected.color, spaceAccent.hex);
        expect(
          tester.widget<Text>(_inTabs('ทั้งหมด')).style!.color,
          t.inkOnAccent,
        );
        final other = _chip(tester, 'กล่องเข้า');
        expect(other.color, isNull);
        expect((other.border! as Border).top.color, t.line);
        expect(tester.widget<Text>(_inTabs('กล่องเข้า')).style!.color, t.ink);
      });

      appTestWidgets('ธีม$name การ์ดสรุปพื้นทึบสี Space ไม่กลืนกับพื้นจอ', (
        tester,
      ) async {
        final t = theme.extension<AppTokens>()!;
        await _addTask('งาน', end: DateTime(2026, 8, 20));
        await _pumpSpace(tester, theme: theme);

        final card = tester.widget<Container>(
          find
              .descendant(
                of: find.byType(SpaceOverviewCard),
                matching: find.byType(Container),
              )
              .first,
        );
        expect((card.decoration! as BoxDecoration).color, spaceAccent.hex);
        expect(
          tester.widget<Text>(find.text('เหลืออีก 1 งาน')).style!.color,
          t.inkOnAccent,
        );
      });

      appTestWidgets('ธีม$name การ์ดพื้น surface แถบเสร็จแล้วพื้นจมกว่า', (
        tester,
      ) async {
        final t = theme.extension<AppTokens>()!;
        final web = await _addProject('เว็บ');
        await _addTask('งาน', projectId: web.id);
        await _addTask('เสร็จ', projectId: web.id, done: true);
        await _pumpSpace(tester, theme: theme);

        final materials = tester
            .widgetList<Material>(
              find.descendant(
                of: _cardOf('เว็บ'),
                matching: find.byType(Material),
              ),
            )
            .map((m) => m.color)
            .toList();
        expect(materials.first, t.surface);
        expect(materials, contains(t.cardBand));
        expect(t.cardBand, isNot(t.surface));
      });
    }

    for (final (themeName, theme) in [
      ('สว่าง', buildLightTheme()),
      ('มืด', buildDarkTheme()),
    ]) {
      for (final width in [320.0, 360.0]) {
        for (final (scaleName, scaler) in [
          ('1.0', TextScaler.noScaling),
          ('1.3', const TextScaler.linear(1.3)),
          ('แบบ Android 14', const NonlinearScaler()),
        ]) {
          appTestWidgets('ธีม$themeName จอ $width ตัวอักษร $scaleName ไม่ล้น', (
            tester,
          ) async {
            final project = await getIt<ProjectRepository>().create(
              name: 'รีแบรนด์เว็บไซต์บริษัทและหน้าร้านออนไลน์',
              color: 'green',
              startDate: DateTime(2026, 8, 3),
              endDate: DateTime(2026, 10, 30),
            );
            await _addTask(
              'ส่งแบบร่างหน้าแรกให้ลูกค้าตรวจก่อนประชุมใหญ่',
              projectId: project.id,
              end: DateTime(2026, 8, 20),
            );
            await _addTask(
              'ทดสอบซิงก์ข้ามเครื่อง',
              projectId: project.id,
              start: _today,
              end: DateTime(2026, 9, 2),
            );
            await _addTask(
              'งานเสร็จแล้ว',
              projectId: project.id,
              end: DateTime(2026, 7, 31),
              done: true,
            );
            await _addTask('ซื้อของขวัญวันเกิดแม่');
            await _pumpSpace(
              tester,
              size: Size(width, 900),
              scaler: scaler,
              theme: theme,
            );
            expect(tester.takeException(), isNull);

            await tester.tap(
              find.bySemanticsLabel(RegExp('^เสร็จแล้ว 1 งานใน ')),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  });
  group('การเคลื่อนไหว', () {
    /// มุมที่ลูกศร [icon] หมุนไปแล้ว (รอบ)
    double turns(WidgetTester tester, IconData icon) => tester
        .widget<RotationTransition>(
          find.ancestor(
            of: find.byIcon(icon),
            matching: find.byType(RotationTransition),
          ),
        )
        .turns
        .value;

    /// ค่าที่วงความคืบหน้าของการ์ดสรุปวาดอยู่ตอนนี้
    double? ring(WidgetTester tester) => tester
        .widget<CircularProgressIndicator>(
          find.descendant(
            of: find.byType(SpaceOverviewCard),
            matching: find.byType(CircularProgressIndicator),
          ),
        )
        .value;

    appTestWidgets('ลดการเคลื่อนไหว ลูกศรแถบเสร็จแล้วและหัวการ์ดหมุนทันที', (
      tester,
    ) async {
      _reduceMotion(tester);
      final web = await _addProject('เว็บ');
      await _addTask('งานเว็บ', projectId: web.id);
      await _addTask('เว็บที่เสร็จ', projectId: web.id, done: true);
      await _pumpSpace(tester);

      await tester.tap(find.bySemanticsLabel('เสร็จแล้ว 1 งานใน เว็บ'));
      await tester.pump();
      expect(turns(tester, Icons.keyboard_arrow_down_rounded), 0.5);

      await tester.tap(_inGroup('เว็บ'));
      await tester.pump();
      expect(
        turns(tester, Icons.expand_more_rounded),
        -0.25,
        reason: 'การ์ดยุบแล้ว ลูกศรชี้ข้าง',
      );
    });

    appTestWidgets('ปิดหน้าระหว่างการ์ดยุบและลูกศรหมุน ไม่มีอะไรค้าง', (
      tester,
    ) async {
      final web = await _addProject('เว็บ');
      await _addTask('งานเว็บ', projectId: web.id);
      await _pumpSpace(tester);

      await tester.tap(_inGroup('เว็บ'));
      await tester.pump();
      await tester.pump(motionPage * 0.4);
      expect(tester.hasRunningAnimations, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    });

    appTestWidgets('ลดการเคลื่อนไหว แท็บที่เลือกเลื่อนเข้าจอเปลี่ยนสีทันที', (
      tester,
    ) async {
      _reduceMotion(tester);
      Project? last;
      for (var i = 0; i < 12; i++) {
        last = await _addProject('โปรเจกต์ที่ $i');
      }
      await _pumpSpace(tester);
      expect(tester.getTopLeft(_inTabs(last!.name)).dx, greaterThan(390));

      getIt<ProjectFilterCubit>().select(last.id);
      await tester.pump();
      // เลื่อนหลังวาดเฟรมที่แท็บถูกเลือก
      await tester.pump();

      final box = tester.getRect(_inTabs(last.name));
      expect(box.left, greaterThanOrEqualTo(0));
      expect(box.right, lessThanOrEqualTo(390));
      // สีที่วาดจริง ไม่ใช่ค่าปลายทางที่ส่งให้ AnimatedContainer
      final painted = tester.widget<DecoratedBox>(
        find
            .ancestor(
              of: _inTabs(last.name),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect((painted.decoration as BoxDecoration).color, spaceAccent.hex);
      expect(tester.hasRunningAnimations, isFalse);
    });

    appTestWidgets('ปิดหน้าระหว่างแท็บกำลังเลื่อนเข้าจอ ไม่มีอะไรค้าง', (
      tester,
    ) async {
      Project? last;
      for (var i = 0; i < 12; i++) {
        last = await _addProject('โปรเจกต์ที่ $i');
      }
      await _pumpSpace(tester);

      getIt<ProjectFilterCubit>().select(last!.id);
      await tester.pump();
      await tester.pump(motionPage * 0.4);
      expect(tester.hasRunningAnimations, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    });

    appTestWidgets('ลดการเคลื่อนไหว วงความคืบหน้าเติมถึงค่าใหม่ทันที', (
      tester,
    ) async {
      _reduceMotion(tester);
      await _addTask('ทำหน้าแรก', start: _today, end: _today);
      await _addTask('ทำหน้าติดต่อ', start: _today, end: _today);
      await _pumpSpace(tester);
      expect(ring(tester), 0);

      await tester.tap(_doneBoxOf('ทำหน้าแรก'));
      await _settleWrite(tester);

      expect(ring(tester), 0.5);
      expect(tester.hasRunningAnimations, isFalse);
    });

    appTestWidgets('ปิดหน้าระหว่างวงความคืบหน้ากำลังเติม ไม่มีอะไรค้าง', (
      tester,
    ) async {
      await _addTask('ทำหน้าแรก', start: _today, end: _today);
      await _addTask('ทำหน้าติดต่อ', start: _today, end: _today);
      await _pumpSpace(tester);

      await tester.tap(_doneBoxOf('ทำหน้าแรก'));
      await _settleWrite(tester);
      await tester.pump(motionCount * 0.3);
      expect(ring(tester), inExclusiveRange(0, 0.5));

      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    });

    appTestWidgets('ปิดหน้าระหว่างจอว่างกำลังสลับเป็นรายการ ไม่มีอะไรค้าง', (
      tester,
    ) async {
      await _pumpSpace(tester);
      expect(find.text('ยังไม่มีงาน'), findsOneWidget);

      await _addTask('งานแรก');
      await _settleWrite(tester);
      await tester.pump(motionPage * 0.4);
      expect(tester.hasRunningAnimations, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    });
  });
}
