import 'package:chronoshifts/app.dart';
import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/app_date_picker.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/date_status_chip.dart';
import 'package:chronoshifts/features/shell/widgets/lens_nav_bar.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/domain/repositories/task_repository.dart';
import 'package:chronoshifts/features/space/presentation/cubit/project_filter_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/projects_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/tasks_cubit.dart';
import 'package:chronoshifts/features/space/presentation/pages/space_page.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_form_sheet.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_picker.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_card.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_form_sheet.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_group_card.dart';
import 'package:chronoshifts/features/splash/presentation/pages/splash_page.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../core/widgets/text_width_test.dart' show NonlinearScaler;
import '../../../helpers/app_widget_fixture.dart';

/// "วันนี้" ที่ตรึงไว้ให้เทสต์การ์ด — ไม่อ่านนาฬิกาจริง เทสต์จะได้ไม่เปลี่ยนผล
/// ตามวันที่รัน
final _fixedToday = DateTime(2026, 8, 24);

Project _project({String id = 'p1', String name = 'รีแบรนด์เว็บไซต์'}) {
  final now = DateTime.utc(2026, 8, 23);
  return Project(
    id: id,
    name: name,
    color: 'purple',
    createdAt: now,
    updatedAt: now,
  );
}

Task _task({
  String id = 't1',
  String title = 'ออกแบบหน้าแรก',
  String? projectId,
  String detail = '',
  String note = '',
  DateTime? startDate,
  DateTime? endDate,
}) {
  final now = DateTime.utc(2026, 8, 23);
  return Task(
    id: id,
    title: title,
    done: false,
    projectId: projectId,
    detail: detail,
    note: note,
    startDate: startDate,
    endDate: endDate,
    createdAt: now,
    updatedAt: now,
  );
}

Future<void> pumpInApp(WidgetTester tester, Widget child) {
  return tester.pumpWidget(
    MaterialApp(
      theme: buildLightTheme(),
      locale: const Locale('th'),
      home: Scaffold(body: child),
    ),
  );
}

/// เปิดแอปแล้วรอจน splash พาเข้า Space
Future<void> pumpToSpace(WidgetTester tester) async {
  await tester.pumpWidget(const ChronoShiftApp());
  await tester.pump(SplashPage.total + const Duration(milliseconds: 100));
  await tester.pumpAndSettle();
  await tapLens(tester, Lens.space);
}

/// กดปุ่ม + ที่แถบล่าง (คนละปุ่มกับ "+ โปรเจกต์" บนหัวจอ) แล้วบันทึกงานหนึ่งใบ
Future<void> addTask(WidgetTester tester, String title) async {
  await tester.tap(
    find.descendant(
      of: find.byType(LensNavBar),
      matching: find.byIcon(Icons.add_rounded),
    ),
  );
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).first, title);
  await tester.pump();
  await tester.tap(find.text('บันทึก'));
  await tester.pumpAndSettle();
}

Future<void> addProject(WidgetTester tester, String name) async {
  await tester.tap(find.text('โปรเจกต์'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).first, name);
  await tester.pump();
  // จอว่างของ Space มีปุ่มชื่อเดียวกันอยู่ใต้ sheet
  await tester.tap(
    find.descendant(
      of: find.byType(ProjectFormSheet),
      matching: find.text('สร้างโปรเจกต์'),
    ),
  );
  await tester.pumpAndSettle();
}

Finder get _titleField => find.byType(TextField).at(0);
Finder get _detailField => find.byType(TextField).at(1);
Finder get _noteField => find.byType(TextField).at(2);

EditableText _editable(WidgetTester tester, Finder field) =>
    tester.widget<EditableText>(
      find.descendant(of: field, matching: find.byType(EditableText)),
    );

bool _hasFocus(WidgetTester tester, Finder field) =>
    _editable(tester, field).focusNode.hasFocus;

/// จอสูงพอที่เห็นทุกช่องโดยไม่ต้องเลื่อน
Future<void> _pumpTallTaskForm(WidgetTester tester, Widget form) {
  tester.view.physicalSize = const Size(390, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return pumpInApp(tester, form);
}

Future<void> pumpSpacePage(
  WidgetTester tester, {
  required DateTime Function() todayProvider,
}) async {
  final projectsCubit = getIt<ProjectsCubit>()..start();
  final tasksCubit = getIt<TasksCubit>()..start();
  final filterCubit = getIt<ProjectFilterCubit>();

  await tester.pumpWidget(
    MaterialApp(
      theme: buildLightTheme(),
      locale: const Locale('th'),
      home: Scaffold(
        body: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: projectsCubit),
            BlocProvider.value(value: tasksCubit),
            BlocProvider.value(value: filterCubit),
          ],
          child: SpacePage(todayProvider: todayProvider),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('th');
  });

  group('TaskFormSheet', () {
    appTestWidgets('หัวฟอร์มมีไอคอนงานในสี่เหลี่ยมสี Space และปุ่มปิด', (
      tester,
    ) async {
      var cancelled = 0;
      await pumpInApp(
        tester,
        TaskFormSheet(
          projects: const [],
          onSave: (_) {},
          onCancel: () => cancelled++,
        ),
      );

      final iconBox = find.ancestor(
        of: find.byIcon(Icons.check_rounded),
        matching: find.byType(Container),
      );
      expect(
        (tester.widget<Container>(iconBox.first).decoration! as BoxDecoration)
            .color,
        spaceAccent.hex,
      );
      expect(find.text('ยกเลิก'), findsNothing);
      final save = tester.widget<Container>(
        find
            .ancestor(of: find.text('บันทึก'), matching: find.byType(Container))
            .first,
      );
      expect(
        (save.decoration! as BoxDecoration).color,
        tester.element(find.text('บันทึก')).tokens.sunk,
        reason: 'ชื่อยังว่าง ปุ่มยังเป็นสีปิด',
      );

      await tester.tap(find.bySemanticsLabel('ปิด'));
      expect(cancelled, 1);
    });

    appTestWidgets('หัวข้อฟอร์มเป็น heading ที่ TalkBack ประกาศได้', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpInApp(
        tester,
        TaskFormSheet(projects: const [], onSave: (_) {}),
      );

      final title = tester.getSemantics(find.text('งานใหม่'));
      expect(title, isSemantics(isHeader: true));
      // Android ตั้ง isHeading จาก headingLevel เท่านั้น
      // (docs/troubleshooting/talkback-heading-not-announced.md)
      expect(title.getSemanticsData().headingLevel, 2);
      handle.dispose();
    });

    appTestWidgets('ปุ่มบันทึกเต็มความกว้างเป็นสี Space เมื่อบันทึกได้', (
      tester,
    ) async {
      await pumpInApp(
        tester,
        TaskFormSheet(projects: const [], task: _task(), onSave: (_) {}),
      );

      final button = find
          .ancestor(
            of: find.text('บันทึกการแก้ไข'),
            matching: find.byType(Container),
          )
          .first;
      expect(
        (tester.widget<Container>(button).decoration! as BoxDecoration).color,
        spaceAccent.hex,
      );
      expect(tester.getSize(button).height, greaterThanOrEqualTo(56));
    });

    appTestWidgets('ปุ่มลัดตั้งวันเริ่มและวันจบในแตะเดียว แล้วบันทึกตามนั้น', (
      tester,
    ) async {
      TaskDraft? draft;
      await _pumpTallTaskForm(
        tester,
        TaskFormSheet(
          projects: const [],
          task: _task(),
          onSave: (value) => draft = value,
        ),
      );

      final tomorrow = DateTime(
        today().year,
        today().month,
        today().day + 1,
      );
      await tester.tap(find.text('พรุ่งนี้'));
      await tester.pump();
      expect(find.byType(AppDatePickerSheet), findsNothing);
      expect(
        find.text(thaiWeekdayDate(tomorrow, today: today())),
        findsNWidgets(2),
      );
      await tester.tap(find.text('บันทึกการแก้ไข'));
      expect(draft?.startDate, tomorrow);
      expect(draft?.endDate, tomorrow);

      await tester.tap(find.text('ยังไม่กำหนดวันที่'));
      await tester.pump();
      await tester.tap(find.text('บันทึกการแก้ไข'));
      expect(draft?.startDate, isNull);
      expect(draft?.endDate, isNull);
    });

    appTestWidgets('ช่องวันที่ล้างทีละข้างได้', (tester) async {
      TaskDraft? draft;
      await _pumpTallTaskForm(
        tester,
        TaskFormSheet(
          projects: const [],
          task: _task(
            startDate: DateTime(2026, 8, 24),
            endDate: DateTime(2026, 8, 28),
          ),
          onSave: (value) => draft = value,
        ),
      );

      await tester.tap(find.bySemanticsLabel('ล้างวันเริ่ม'));
      await tester.pump();
      await tester.tap(find.text('บันทึกการแก้ไข'));

      expect(draft?.startDate, isNull);
      expect(draft?.endDate, DateTime(2026, 8, 28));
    });

    appTestWidgets('ชิปโปรเจกต์ใหม่เลือกโปรเจกต์ที่เพิ่งสร้างให้ทันที', (
      tester,
    ) async {
      TaskDraft? draft;
      var asked = 0;
      final created = _project(id: 'new', name: 'โปรเจกต์ที่เพิ่งสร้าง');
      await _pumpTallTaskForm(
        tester,
        TaskFormSheet(
          projects: [_project()],
          onSave: (value) => draft = value,
          onCreateProject: () async {
            asked++;
            return created;
          },
        ),
      );

      final chip = find.bySemanticsLabel('สร้างโปรเจกต์ใหม่');
      expect(chip, findsOneWidget);
      expect(tester.getSize(chip).height, greaterThanOrEqualTo(48));
      await tester.tap(chip);
      await tester.pump();

      expect(asked, 1);
      // รายการจากฐานข้อมูลยังไม่ตามมา ชิปของโปรเจกต์ใหม่ต้องขึ้นแล้ว
      expect(find.text('โปรเจกต์ที่เพิ่งสร้าง'), findsOneWidget);
      expect(
        tester.getSemantics(
          find.ancestor(
            of: find.text('โปรเจกต์ที่เพิ่งสร้าง'),
            matching: find.byType(Semantics),
          ).first,
        ),
        isSemantics(isSelected: true),
      );

      await tester.enterText(_titleField, 'งานแรกของโปรเจกต์');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      expect(draft?.projectId, 'new');
    });

    appTestWidgets('ปิดฟอร์มโปรเจกต์ไปเฉย ๆ โปรเจกต์ที่เลือกไม่เปลี่ยน', (
      tester,
    ) async {
      TaskDraft? draft;
      await _pumpTallTaskForm(
        tester,
        TaskFormSheet(
          projects: [_project()],
          defaultProjectId: 'p1',
          onSave: (value) => draft = value,
          onCreateProject: () async => null,
        ),
      );

      await tester.tap(find.bySemanticsLabel('สร้างโปรเจกต์ใหม่'));
      await tester.pump();
      await tester.enterText(_titleField, 'งาน');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      expect(draft?.projectId, 'p1');
    });

    appTestWidgets('ปุ่มล้างชื่องาน ล้างแล้วเตือนและพาเคอร์เซอร์กลับ', (
      tester,
    ) async {
      await pumpInApp(
        tester,
        TaskFormSheet(projects: const [], task: _task(), onSave: (_) {}),
      );

      await tester.tap(find.bySemanticsLabel('ล้างชื่องาน'));
      await tester.pump();

      expect(_editable(tester, _titleField).controller.text, isEmpty);
      expect(find.text('ใส่ชื่องานก่อนบันทึก'), findsOneWidget);
      expect(_hasFocus(tester, _titleField), isTrue);
    });

    appTestWidgets('ไม่ส่ง onCreateProject มา ไม่มีชิปโปรเจกต์ใหม่', (
      tester,
    ) async {
      await pumpInApp(
        tester,
        TaskFormSheet(projects: const [], onSave: (_) {}),
      );

      expect(find.bySemanticsLabel('สร้างโปรเจกต์ใหม่'), findsNothing);
    });

    appTestWidgets('ชื่อยังว่าง กดบันทึกไม่ได้', (tester) async {
      var saved = 0;
      await pumpInApp(
        tester,
        TaskFormSheet(projects: const [], onSave: (_) => saved++),
      );

      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(saved, 0);
    });

    appTestWidgets('งานใหม่ตั้งต้นที่กล่องเข้าและวันนี้ถึงวันนี้', (
      tester,
    ) async {
      TaskDraft? draft;
      await pumpInApp(
        tester,
        TaskFormSheet(
          projects: [_project()],
          onSave: (value) => draft = value,
        ),
      );

      await tester.enterText(find.byType(TextField).first, '  จองตั๋ว  ');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(draft?.title, 'จองตั๋ว');
      expect(draft?.projectId, isNull);
      expect(draft?.startDate, today());
      expect(draft?.endDate, today());
    });

    appTestWidgets('เปิดจากโปรเจกต์ที่กรองอยู่ ฟอร์มเลือกโปรเจกต์นั้นให้เลย', (
      tester,
    ) async {
      TaskDraft? draft;
      await pumpInApp(
        tester,
        TaskFormSheet(
          projects: [_project()],
          defaultProjectId: 'p1',
          onSave: (value) => draft = value,
        ),
      );

      await tester.enterText(find.byType(TextField).first, 'ออกแบบหน้าแรก');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(draft?.projectId, 'p1');
    });

    appTestWidgets('แก้งานที่อยู่กล่องเข้า ตัวกรองห้ามลากมันเข้าโปรเจกต์', (
      tester,
    ) async {
      TaskDraft? draft;
      await pumpInApp(
        tester,
        TaskFormSheet(
          projects: [_project()],
          // งานเดิมอยู่กล่องเข้า แต่ผู้ใช้กำลังกรองโปรเจกต์ p1 อยู่
          task: _task(),
          defaultProjectId: 'p1',
          onSave: (value) => draft = value,
        ),
      );

      await tester.tap(find.text('บันทึกการแก้ไข'));
      await tester.pump();

      expect(
        draft?.projectId,
        isNull,
        reason: 'ค่าตั้งต้นใช้กับงานใหม่เท่านั้น',
      );
    });

    appTestWidgets('ย้ายงานกลับกล่องเข้าได้', (tester) async {
      TaskDraft? draft;
      await pumpInApp(
        tester,
        TaskFormSheet(
          projects: [_project()],
          task: _task(projectId: 'p1'),
          onSave: (value) => draft = value,
        ),
      );

      await tester.tap(find.text('กล่องเข้า'));
      await tester.pump();
      await tester.tap(find.text('บันทึกการแก้ไข'));
      await tester.pump();

      expect(draft?.projectId, isNull);
    });

    appTestWidgets('ตอนแก้ไขมีปุ่มลบ ตอนสร้างใหม่ไม่มี', (tester) async {
      await pumpInApp(
        tester,
        TaskFormSheet(projects: const [], task: _task(), onSave: (_) {}),
      );
      expect(find.text('แก้ไขงาน'), findsOneWidget);
      expect(find.bySemanticsLabel('ลบ'), findsNothing);

      await pumpInApp(
        tester,
        TaskFormSheet(
          projects: const [],
          task: _task(),
          onSave: (_) {},
          onDelete: () {},
        ),
      );
      expect(find.bySemanticsLabel('ลบ'), findsOneWidget);
    });

    appTestWidgets('วันจบมาก่อนวันเริ่ม เตือนและกดบันทึกไม่ได้', (
      tester,
    ) async {
      var saved = 0;
      await pumpInApp(
        tester,
        TaskFormSheet(
          projects: const [],
          task: _task().copyWith(
            startDate: DateTime(2026, 6, 14),
            endDate: DateTime(2026, 6, 9),
          ),
          onSave: (_) => saved++,
        ),
      );

      expect(find.text('วันจบต้องไม่มาก่อนวันเริ่ม'), findsOneWidget);

      await tester.tap(find.text('บันทึกการแก้ไข'));
      await tester.pump();
      expect(saved, 0);
    });

    appTestWidgets(
      'แตะบันทึกตอนชื่อว่าง บอกเหตุผลและพาไปช่องชื่อ พิมพ์แล้วหาย',
      (
        tester,
      ) async {
        var saved = 0;
        await pumpInApp(
          tester,
          TaskFormSheet(projects: const [], onSave: (_) => saved++),
        );
        await tester.pump();
        expect(find.text('ใส่ชื่องานก่อนบันทึก'), findsNothing);
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump();

        await tester.tap(find.text('บันทึก'));
        await tester.pump();

        expect(saved, 0);
        expect(find.text('ใส่ชื่องานก่อนบันทึก'), findsOneWidget);
        expect(_hasFocus(tester, _titleField), isTrue);

        await tester.enterText(_titleField, 'จองตั๋ว');
        await tester.pumpAndSettle();
        expect(find.text('ใส่ชื่องานก่อนบันทึก'), findsNothing);
      },
    );

    appTestWidgets(
      'ชื่องานไทยนับตามที่ฐานข้อมูลนับ 200 หน่วยผ่าน เกินแล้วเตือน',
      (
        tester,
      ) async {
        // "ที่" เห็นเป็นตัวเดียวแต่ฐานข้อมูลนับ 3 หน่วย
        TaskDraft? draft;
        await pumpInApp(
          tester,
          TaskFormSheet(projects: const [], onSave: (value) => draft = value),
        );

        await tester.enterText(_titleField, '${'ที่' * 66}กกก');
        await tester.pump();
        expect(find.text('ชื่องานยาวเกิน 200 ตัวอักษร'), findsOneWidget);
        await tester.tap(find.text('บันทึก'));
        await tester.pump();
        expect(draft, isNull);

        await tester.enterText(_titleField, '${'ที่' * 66}กก');
        await tester.pumpAndSettle();
        await tester.tap(find.text('บันทึก'));
        await tester.pump();
        expect(draft?.title.length, 200);
      },
    );

    appTestWidgets(
      'รายละเอียดกับหมายเหตุ พิมพ์หลายบรรทัดได้และบอกว่าไม่บังคับ',
      (
        tester,
      ) async {
        await _pumpTallTaskForm(
          tester,
          TaskFormSheet(projects: const [], onSave: (_) {}),
        );

        expect(find.text('รายละเอียดงาน'), findsOneWidget);
        expect(find.text('หมายเหตุ'), findsOneWidget);
        // วันที่ รายละเอียดงาน และหมายเหตุ
        expect(find.text('ไม่บังคับ'), findsNWidgets(3));

        for (final field in [_detailField, _noteField]) {
          final editable = _editable(tester, field);
          expect(editable.keyboardType, TextInputType.multiline);
          expect(editable.textInputAction, TextInputAction.newline);
          expect(editable.minLines, greaterThanOrEqualTo(2));
        }
        expect(
          _editable(tester, _detailField).minLines,
          greaterThan(_editable(tester, _noteField).minLines!),
          reason: 'รายละเอียดเป็นช่องหลักจึงเริ่มสูงกว่า',
        );
      },
    );

    appTestWidgets('ช่องยาวขยายตามเนื้อหา แล้วหยุดที่เพดานไม่ดันฟอร์มหลุดจอ', (
      tester,
    ) async {
      await _pumpTallTaskForm(
        tester,
        TaskFormSheet(projects: const [], onSave: (_) {}),
      );
      final empty = tester.getSize(_detailField).height;

      await tester.enterText(_detailField, List.filled(6, 'บรรทัด').join('\n'));
      await tester.pump();
      final six = tester.getSize(_detailField).height;
      expect(six, greaterThan(empty));

      await tester.enterText(
        _detailField,
        List.filled(30, 'บรรทัด').join('\n'),
      );
      await tester.pump();
      final thirty = tester.getSize(_detailField).height;
      expect(thirty, greaterThan(six));

      await tester.enterText(
        _detailField,
        List.filled(60, 'บรรทัด').join('\n'),
      );
      await tester.pump();
      expect(tester.getSize(_detailField).height, thirty);
      expect(tester.takeException(), isNull);
    });

    appTestWidgets('ปุ่มล้างรายละเอียด โผล่เมื่อมีข้อความ และคงเคอร์เซอร์ไว้', (
      tester,
    ) async {
      await _pumpTallTaskForm(
        tester,
        TaskFormSheet(projects: const [], onSave: (_) {}),
      );
      final clear = find.bySemanticsLabel('ล้างรายละเอียดงาน');
      expect(clear, findsNothing);

      await tester.enterText(_detailField, 'ทำ hero section');
      await tester.pump();
      expect(clear, findsOneWidget);
      expect(tester.getSize(clear).height, greaterThanOrEqualTo(48));

      await tester.tap(clear);
      await tester.pump();

      expect(_editable(tester, _detailField).controller.text, isEmpty);
      expect(clear, findsNothing);
      expect(_hasFocus(tester, _detailField), isTrue);
    });

    appTestWidgets('มีแต่ช่องว่างในหมายเหตุ เตือนก่อน และบันทึกเป็นค่าว่าง', (
      tester,
    ) async {
      TaskDraft? draft;
      await _pumpTallTaskForm(
        tester,
        TaskFormSheet(projects: const [], onSave: (value) => draft = value),
      );

      await tester.enterText(_titleField, 'งาน');
      await tester.enterText(_noteField, '  \n  ');
      await tester.pump();
      expect(find.text('มีแต่ช่องว่าง จะไม่ถูกบันทึก'), findsOneWidget);

      await tester.tap(find.text('บันทึก'));
      await tester.pump();
      expect(draft?.note, isEmpty);
    });

    appTestWidgets('รายละเอียดหลายบรรทัดถูกบันทึกครบ ตัดแค่ช่องว่างหัวท้าย', (
      tester,
    ) async {
      TaskDraft? draft;
      await _pumpTallTaskForm(
        tester,
        TaskFormSheet(projects: const [], onSave: (value) => draft = value),
      );

      await tester.enterText(_titleField, 'งาน');
      await tester.enterText(_detailField, '  ข้อแรก\nข้อสอง  ');
      await tester.enterText(_noteField, 'รอไฟล์');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(draft?.detail, 'ข้อแรก\nข้อสอง');
      expect(draft?.note, 'รอไฟล์');
    });

    appTestWidgets('พิมพ์ในช่องยาวแล้วแตะที่อื่น คีย์บอร์ดปิด ข้อความยังอยู่', (
      tester,
    ) async {
      await _pumpTallTaskForm(
        tester,
        TaskFormSheet(projects: const [], onSave: (_) {}),
      );

      await tester.enterText(_noteField, 'รอไฟล์');
      await tester.pump();
      expect(_hasFocus(tester, _noteField), isTrue);

      await tester.tap(find.text('ชื่องาน'));
      await tester.pump();

      expect(_hasFocus(tester, _noteField), isFalse);
      expect(_editable(tester, _noteField).controller.text, 'รอไฟล์');
    });

    appTestWidgets('ช่องยาวใช้กล่องและโฟกัสแบบเดียวกับช่องชื่อ', (
      tester,
    ) async {
      await _pumpTallTaskForm(
        tester,
        TaskFormSheet(projects: const [], onSave: (_) {}),
      );

      final decoration = tester
          .widget<InputDecorator>(
            find.descendant(
              of: _detailField,
              matching: find.byType(InputDecorator),
            ),
          )
          .decoration;
      expect(decoration.filled, isTrue);
      expect(decoration.enabledBorder, isA<OutlineInputBorder>());
      expect(
        decoration.focusedBorder?.borderSide.color,
        tester.element(_detailField).tokens.accentInk(spaceAccent),
      );
      expect(decoration.focusedBorder?.borderSide.width, 2);
    });

    appTestWidgets('กดลบต้องยืนยันก่อน', (tester) async {
      var deleted = 0;
      await pumpInApp(
        tester,
        TaskFormSheet(
          projects: const [],
          task: _task(),
          onSave: (_) {},
          onDelete: () => deleted++,
        ),
      );

      await tester.tap(find.bySemanticsLabel('ลบ'));
      await tester.pumpAndSettle();
      expect(deleted, 0);
      expect(find.text('ลบงานนี้?'), findsOneWidget);

      await tester.tap(find.text('ลบงาน'));
      await tester.pumpAndSettle();
      expect(deleted, 1);
    });

    appTestWidgets(
      'โฟกัสหมายเหตุล่างสุดตอนคีย์บอร์ดเปิด ช่องเลื่อนขึ้นมาให้เห็น',
      (
        tester,
      ) async {
        tester.view.physicalSize = const Size(360, 700);
        tester.view.devicePixelRatio = 1;
        tester.view.viewInsets = const FakeViewPadding(bottom: 280);
        addTearDown(tester.view.reset);

        await pumpInApp(
          tester,
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showAppSheet<void>(
                context: context,
                builder: (_) => TaskFormSheet(
                  projects: [_project()],
                  onSave: (_) {},
                  onCancel: () {},
                ),
              ),
              child: const Text('เปิด'),
            ),
          ),
        );
        await tester.tap(find.text('เปิด'));
        await tester.pumpAndSettle();

        await tester.showKeyboard(_noteField);
        await tester.pumpAndSettle();

        expect(_hasFocus(tester, _noteField), isTrue);
        final saveBarTop = tester.getTopLeft(find.text('บันทึก')).dy;
        expect(
          tester.getTopLeft(_noteField).dy,
          lessThan(saveBarTop),
          reason: 'ต้องเห็นช่องที่กำลังพิมพ์ ไม่ถูกแถบปุ่มหรือคีย์บอร์ดบัง',
        );
        expect(tester.takeException(), isNull);
      },
    );

    appTestWidgets('จอ 320 ตัวอักษร 1.3 เท่า คีย์บอร์ดเปิด ฟอร์มงานไม่ล้น', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 200);
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await pumpInApp(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showAppSheet<void>(
              context: context,
              builder: (_) => TaskFormSheet(
                projects: [_project()],
                task: _task(detail: 'ทำ hero section', note: 'รอไฟล์'),
                onSave: (_) {},
                onCancel: () {},
                onDelete: () {},
              ),
            ),
            child: const Text('เปิด'),
          ),
        ),
      );
      await tester.tap(find.text('เปิด'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        tester.getBottomLeft(find.text('บันทึกการแก้ไข')).dy,
        lessThan(568 - 200),
      );
    });
  });

  group('TaskCard', () {
    appTestWidgets('มีหมายเหตุขึ้นป้าย ไม่มีก็ไม่ขึ้น', (tester) async {
      await pumpInApp(
        tester,
        TaskCard(
          task: _task(note: 'รอไฟล์โลโก้'),
          today: _fixedToday,
          onTap: () {},
          onToggleDone: () {},
        ),
      );
      expect(find.text('หมายเหตุ'), findsOneWidget);

      await pumpInApp(
        tester,
        TaskCard(
          task: _task(),
          today: _fixedToday,
          onTap: () {},
          onToggleDone: () {},
        ),
      );
      expect(find.text('หมายเหตุ'), findsNothing);
    });

    appTestWidgets('งานที่เสร็จแล้วไม่มีชิปสถานะ แต่ยังเห็นช่วงวันที่', (
      tester,
    ) async {
      final overdue = _task(title: 'เลยกำหนด').copyWith(
        startDate: _fixedToday.subtract(const Duration(days: 3)),
        endDate: _fixedToday.subtract(const Duration(days: 1)),
      );
      final range = thaiRange(overdue.startDate, overdue.endDate)!;

      await pumpInApp(
        tester,
        TaskCard(
          task: overdue,
          today: _fixedToday,
          onTap: () {},
          onToggleDone: () {},
        ),
      );
      expect(find.byType(DateStatusChip), findsOneWidget);

      await pumpInApp(
        tester,
        TaskCard(
          task: overdue.copyWith(done: true),
          today: _fixedToday,
          onTap: () {},
          onToggleDone: () {},
        ),
      );

      // งานที่ปิดไปแล้วแต่เลยกำหนด ห้ามยังโชว์ชิปแดง ไม่งั้นผู้ใช้กวาดตาแล้ว
      // เห็นของค้างที่ไม่มีอยู่จริง
      expect(find.byType(DateStatusChip), findsNothing);
      expect(find.text(range), findsOneWidget);
    });

    appTestWidgets('รายละเอียดยาวถูกตัดท้ายบรรทัดเดียว', (tester) async {
      await pumpInApp(
        tester,
        TaskCard(
          task: _task(detail: 'ทำ hero section กับเมนูนำทางตาม style guide'),
          today: _fixedToday,
          onTap: () {},
          onToggleDone: () {},
        ),
      );

      final detail = tester.widget<Text>(
        find.text('ทำ hero section กับเมนูนำทางตาม style guide'),
      );
      expect(detail.maxLines, 1);
      expect(detail.overflow, TextOverflow.ellipsis);
    });

    appTestWidgets('ช่องติ๊กบอกสถานะให้ screen reader และแตะแล้วแจ้งกลับ', (
      tester,
    ) async {
      var toggled = 0;
      await pumpInApp(
        tester,
        TaskCard(
          task: _task(),
          today: _fixedToday,
          onTap: () {},
          onToggleDone: () => toggled++,
        ),
      );

      expect(find.bySemanticsLabel('ยังไม่เสร็จ'), findsOneWidget);
      expect(find.bySemanticsLabel('เสร็จแล้ว'), findsNothing);

      await tester.tap(find.bySemanticsLabel('ยังไม่เสร็จ'));
      expect(toggled, 1);

      await pumpInApp(
        tester,
        TaskCard(
          task: _task().copyWith(done: true),
          today: _fixedToday,
          onTap: () {},
          onToggleDone: () {},
        ),
      );
      expect(find.bySemanticsLabel('เสร็จแล้ว'), findsOneWidget);
    });

    appTestWidgets('แตะช่องติ๊กแล้วไม่เผลอเปิดฟอร์มแก้ไขไปด้วย', (
      tester,
    ) async {
      var opened = 0;
      await pumpInApp(
        tester,
        TaskCard(
          task: _task(),
          today: _fixedToday,
          onTap: () => opened++,
          onToggleDone: () {},
        ),
      );

      await tester.tap(find.bySemanticsLabel('ยังไม่เสร็จ'));
      expect(opened, 0, reason: 'ช่องติ๊กต้องกินคลิกไว้เอง');
    });

    appTestWidgets('งานที่เสร็จแล้วหรี่ลงและชื่อถูกขีดฆ่า', (tester) async {
      await pumpInApp(
        tester,
        TaskCard(
          task: _task(title: 'ร่างโครงเว็บใหม่').copyWith(done: true),
          today: _fixedToday,
          onTap: () {},
          onToggleDone: () {},
        ),
      );

      final title = tester.widget<Text>(find.text('ร่างโครงเว็บใหม่'));
      expect(title.style?.decoration, TextDecoration.lineThrough);
      // บอกด้วยสีรองแทนการหรี่ทั้งแถว ไม่งั้น contrast ตกเกณฑ์
      expect(find.byType(Opacity), findsNothing);
    });

    appTestWidgets('ช่วงวันที่อยู่ใต้ชื่อ ชิปบอกสถานะ อ่านรวมในแถวเดียว', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final current = _fixedToday;
      final start = current.subtract(const Duration(days: 2));
      final end = current.subtract(const Duration(days: 1));
      await pumpInApp(
        tester,
        TaskCard(
          task: _task(startDate: start, endDate: end),
          today: _fixedToday,
          onTap: () {},
          onToggleDone: () {},
        ),
      );

      final range = thaiRange(start, end)!;
      expect(find.text(range), findsOneWidget);
      expect(find.text('เลยกำหนด'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text(range)).dy,
        greaterThan(tester.getBottomLeft(find.text('ออกแบบหน้าแรก')).dy - 1),
        reason: 'วันที่อยู่ใต้ชื่องาน',
      );
      expect(
        tester.getTopLeft(find.byType(DateStatusChip)).dx,
        greaterThan(tester.getTopRight(find.text('ออกแบบหน้าแรก')).dx),
        reason: 'จอกว้าง ชิปอยู่ขวาของชื่องาน',
      );
      final row = tester.getSemantics(find.text('ออกแบบหน้าแรก')).label;
      expect(row, contains(range));
      expect(row, contains('เลยกำหนด'));
      semantics.dispose();
    });

    appTestWidgets('งานไม่มีวันที่ ชิปบอกว่าไม่มีวันที่ ไม่มีบรรทัดวันที่', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpInApp(
        tester,
        TaskCard(
          task: _task(),
          today: _fixedToday,
          onTap: () {},
          onToggleDone: () {},
        ),
      );

      expect(find.text('ไม่มีวันที่'), findsOneWidget);
      expect(
        tester.getSemantics(find.text('ออกแบบหน้าแรก')).label,
        contains('ไม่มีวันที่'),
      );
      semantics.dispose();
    });

    appTestWidgets('ชิปสถานะกำลังทำและอนาคตใช้คำเดิมของแอป', (tester) async {
      final current = _fixedToday;
      final todayRange = thaiRange(current, current)!;
      await pumpInApp(
        tester,
        TaskCard(
          task: _task(startDate: current, endDate: current),
          today: _fixedToday,
          onTap: () {},
          onToggleDone: () {},
        ),
      );
      expect(find.text(todayRange), findsOneWidget);
      expect(find.text('กำลังทำ'), findsOneWidget);

      final futureStart = current.add(const Duration(days: 1));
      final futureEnd = current.add(const Duration(days: 2));
      await pumpInApp(
        tester,
        TaskCard(
          task: _task(startDate: futureStart, endDate: futureEnd),
          today: _fixedToday,
          onTap: () {},
          onToggleDone: () {},
        ),
      );
      expect(find.text(thaiRange(futureStart, futureEnd)!), findsOneWidget);
      expect(find.text('อนาคต'), findsOneWidget);
    });

    for (final (label, scaler) in [
      ('1.3 เท่า', const TextScaler.linear(1.3)),
      ('แบบ Android 14', const NonlinearScaler()),
    ]) {
      appTestWidgets('จอ 320 ตัวอักษร $label ชิปลงไปต่อท้ายวันที่ ไม่บีบชื่อ', (
        tester,
      ) async {
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = const Size(320, 640);
        addTearDown(tester.view.reset);
        final start = _fixedToday.subtract(const Duration(days: 2));
        final end = _fixedToday.subtract(const Duration(days: 1));
        await tester.pumpWidget(
          MaterialApp(
            theme: buildLightTheme(),
            home: MediaQuery(
              data: MediaQueryData(
                size: const Size(320, 640),
                textScaler: scaler,
              ),
              child: Scaffold(
                body: Padding(
                  // ขอบของรายการและการ์ดบนจอจริง
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TaskCard(
                    task: _task(
                      title: 'ส่งแบบร่างให้ลูกค้า',
                      startDate: start,
                      endDate: end,
                    ),
                    today: _fixedToday,
                    onTap: () {},
                    onToggleDone: () {},
                  ),
                ),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        // ชิปลงไปอยู่ในบรรทัดเดียวกับวันที่ใต้ชื่อ ไม่ได้ตั้งอยู่ข้างชื่อ
        expect(
          find.ancestor(
            of: find.byType(DateStatusChip),
            matching: find.byType(Wrap),
          ),
          findsOneWidget,
          reason: 'ชิปต้องลงไปอยู่ใต้ชื่องาน',
        );
        expect(
          tester.getTopLeft(find.byType(DateStatusChip)).dy,
          greaterThan(tester.getTopLeft(find.text('ส่งแบบร่างให้ลูกค้า')).dy),
        );
      });
    }
  });

  group('โฟลว์จริงทั้งเส้น', () {
    setUp(() async {
      await getIt.reset();
      configureDependencies(database: AppDatabase(NativeDatabase.memory()));
    });

    appTestWidgets('สร้างโปรเจกต์จากในฟอร์มงาน แล้วงานไปอยู่ในโปรเจกต์นั้น', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpToSpace(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(LensNavBar),
          matching: find.byIcon(Icons.add_rounded),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(_titleField, 'ร่างหน้าแรก');
      await tester.pump();

      await tester.tap(find.bySemanticsLabel('สร้างโปรเจกต์ใหม่'));
      await tester.pumpAndSettle();
      expect(find.byType(ProjectFormSheet), findsOneWidget);
      expect(find.byType(TaskFormSheet), findsOneWidget, reason: 'ซ้อนอยู่');
      await tester.enterText(
        find
            .descendant(
              of: find.byType(ProjectFormSheet),
              matching: find.byType(TextField),
            )
            .first,
        'เว็บใหม่',
      );
      await tester.pump();
      await tester.tap(
        find.descendant(
          of: find.byType(ProjectFormSheet),
          matching: find.text('สร้างโปรเจกต์'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ProjectFormSheet), findsNothing);
      final chip = find.descendant(
        of: find.byType(ProjectPicker),
        matching: find.text('เว็บใหม่'),
      );
      expect(chip, findsOneWidget);
      expect(
        find.descendant(of: find.byType(TaskFormSheet), matching: _titleField),
        findsOneWidget,
      );
      expect(
        tester
            .widget<EditableText>(
              find.descendant(
                of: _titleField,
                matching: find.byType(EditableText),
              ),
            )
            .controller
            .text,
        'ร่างหน้าแรก',
        reason: 'ชื่องานที่พิมพ์ไว้ยังอยู่',
      );

      await tester.tap(find.text('บันทึก'));
      await tester.pumpAndSettle();

      expect(getIt<ProjectsCubit>().projectsOrEmpty.single.name, 'เว็บใหม่');
      // งานอยู่ในการ์ดของโปรเจกต์ใหม่ ไม่ใช่กล่องเข้า
      expect(
        find.descendant(
          of: find.ancestor(
            of: find.text('ร่างหน้าแรก'),
            matching: find.byType(TaskGroupCard),
          ),
          matching: find.text('เว็บใหม่'),
        ),
        findsOneWidget,
      );
    });

    appTestWidgets('เพิ่มงานจากปุ่ม + แล้วมันโผล่ใต้กล่องเข้าทันที', (
      tester,
    ) async {
      await pumpToSpace(tester);

      expect(find.text('ยังไม่มีงาน'), findsOneWidget);

      await addTask(tester, 'จองตั๋วเครื่องบิน');

      // แท็บกรองหนึ่ง + หัวกลุ่มหนึ่ง
      expect(find.text('กล่องเข้า'), findsNWidgets(2));
      expect(find.text('จองตั๋วเครื่องบิน'), findsOneWidget);
      expect(find.text('ยังไม่มีงาน'), findsNothing);
    });

    appTestWidgets('กลับมา foreground แล้วชิปสถานะยังถูกวาดใหม่', (
      tester,
    ) async {
      var current = DateTime(2026, 8, 23);
      await pumpSpacePage(tester, todayProvider: () => current);

      final repository = getIt<TaskRepository>();
      await repository.create(
        title: 'งานที่ต้องทำวันนี้',
        startDate: current,
        endDate: current,
        detail: '',
        note: '',
      );
      // stream ของ drift ส่งค่าถึง cubit ข้าม microtask ต้องรอให้จบก่อน
      // ไม่งั้นการ์ดยังไม่ถูกวาด เทสต์จะไปตกที่ finder แทนที่จะทดสอบ foreground
      await tester.pumpAndSettle();

      // การ์ดสรุปบนสุดก็มีคำเดียวกัน ดูเฉพาะชิปของแถวงาน
      Finder chip(String label) => find.descendant(
        of: find.byType(DateStatusChip),
        matching: find.text(label),
      );
      expect(chip('กำลังทำ'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      current = current.add(const Duration(days: 1));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      expect(chip('เลยกำหนด'), findsOneWidget);
    });

    appTestWidgets('งานบนจอเรียงตามสถานะและวันเริ่ม', (tester) async {
      final repository = getIt<TaskRepository>();
      final current = today();
      await repository.create(
        title: 'ไม่มีวันที่',
        detail: '',
        note: '',
      );
      await repository.create(
        title: 'เริ่มทีหลัง',
        startDate: current.add(const Duration(days: 2)),
        endDate: current.add(const Duration(days: 2)),
        detail: '',
        note: '',
      );
      await repository.create(
        title: 'เริ่มก่อน',
        startDate: current.subtract(const Duration(days: 1)),
        endDate: current,
        detail: '',
        note: '',
      );
      final doneLate = await repository.create(
        title: 'เสร็จทีหลัง',
        startDate: current.add(const Duration(days: 3)),
        endDate: current.add(const Duration(days: 3)),
        detail: '',
        note: '',
      );
      final doneEarly = await repository.create(
        title: 'เสร็จก่อน',
        startDate: current.subtract(const Duration(days: 2)),
        endDate: current.subtract(const Duration(days: 2)),
        detail: '',
        note: '',
      );
      await repository.update(doneLate.copyWith(done: true));
      await repository.update(doneEarly.copyWith(done: true));

      await pumpToSpace(tester);

      Finder cardWithTitle(String title) => find.ancestor(
        of: find.text(title).first,
        matching: find.byType(TaskCard),
      );

      expect(
        tester.getTopLeft(cardWithTitle('เริ่มก่อน')).dy,
        lessThan(
          tester.getTopLeft(cardWithTitle('เริ่มทีหลัง')).dy,
        ),
      );
      expect(
        tester.getTopLeft(cardWithTitle('เริ่มทีหลัง')).dy,
        lessThan(
          tester.getTopLeft(cardWithTitle('ไม่มีวันที่')).dy,
        ),
      );

      final doneBar = find.bySemanticsLabel('เสร็จแล้ว 2 งานในกล่องเข้า');
      expect(
        tester.getTopLeft(cardWithTitle('ไม่มีวันที่')).dy,
        lessThan(tester.getTopLeft(doneBar).dy),
      );

      // การ์ดสรุปดันแถบลงไปอยู่ใต้แถบล่างของแอปบนจอทดสอบ ต้องเลื่อนขึ้นมาก่อน
      await tester.ensureVisible(doneBar);
      await tester.pumpAndSettle();
      await tester.tap(doneBar);
      await tester.pumpAndSettle();

      expect(
        tester.getTopLeft(cardWithTitle('เสร็จก่อน')).dy,
        lessThan(tester.getTopLeft(cardWithTitle('เสร็จทีหลัง')).dy),
      );
    });

    appTestWidgets(
      'โปรเจกต์เปล่าถูกซ่อน แต่โผล่พร้อมกล่องเส้นประเมื่อกรองมัน',
      (
        tester,
      ) async {
        await pumpToSpace(tester);
        await addProject(tester, 'สุขภาพ');

        // "ทั้งหมด": ชื่อโผล่แค่ในแถบกรอง ไม่มีหัวกลุ่มให้เกะกะ
        expect(find.text('สุขภาพ'), findsOneWidget);
        expect(find.textContaining('ยังไม่มีงานในโปรเจกต์นี้'), findsNothing);

        await tester.tap(find.text('สุขภาพ'));
        await tester.pumpAndSettle();

        expect(find.text('สุขภาพ'), findsNWidgets(2));
        expect(find.textContaining('ยังไม่มีงานในโปรเจกต์นี้'), findsOneWidget);
      },
    );

    appTestWidgets('งานใหม่เกิดในโปรเจกต์ที่กรองอยู่ ไม่ตกกล่องเข้า', (
      tester,
    ) async {
      await pumpToSpace(tester);
      await addProject(tester, 'งานบ้าน');
      await tester.tap(find.text('งานบ้าน'));
      await tester.pumpAndSettle();

      await addTask(tester, 'ซ่อมก๊อกน้ำ');

      expect(find.text('ซ่อมก๊อกน้ำ'), findsOneWidget);
      // เหลือแค่แท็บกรอง ไม่มีหัวกลุ่มกล่องเข้า
      expect(find.text('กล่องเข้า'), findsOneWidget);
    });

    appTestWidgets('แท็บกล่องเข้า: เห็นเฉพาะงานไม่มีโปรเจกต์ และแก้ไม่ได้', (
      tester,
    ) async {
      await pumpToSpace(tester);
      await addProject(tester, 'งานบ้าน');
      await tester.tap(find.text('งานบ้าน'));
      await tester.pumpAndSettle();
      await addTask(tester, 'ซ่อมก๊อกน้ำ');

      await tester.tap(find.text('กล่องเข้า'));
      await tester.pumpAndSettle();

      expect(find.text('ซ่อมก๊อกน้ำ'), findsNothing);
      expect(find.textContaining('ยังไม่มีงานในกล่องเข้า'), findsOneWidget);
      expect(
        find.byIcon(Icons.edit_outlined),
        findsNothing,
        reason: 'กล่องเข้าไม่ใช่โปรเจกต์ จึงแก้ไขหรือลบไม่ได้',
      );

      // ตัวกรองกล่องเข้าไม่ใช่ id โปรเจกต์ ห้ามถูกส่งเข้าฟอร์มเป็นค่าตั้งต้น
      await addTask(tester, 'จองตั๋ว');

      expect(find.text('จองตั๋ว'), findsOneWidget);
      expect(find.textContaining('ยังไม่มีงานในกล่องเข้า'), findsNothing);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
    });

    appTestWidgets('ตัวกรองค้างเป็นโปรเจกต์ที่ไม่มีแล้ว งานใหม่ต้องไม่หาย', (
      tester,
    ) async {
      await pumpToSpace(tester);
      // เช่น โปรเจกต์ถูกลบจากอีกเครื่องผ่าน sync หรือเพิ่งสลับบัญชี
      getIt<ProjectFilterCubit>().select('โปรเจกต์ที่ไม่มีแล้ว');
      await tester.pumpAndSettle();

      await addTask(tester, 'งานที่ต้องไม่หาย');

      expect(find.text('งานที่ต้องไม่หาย'), findsOneWidget);
    });

    appTestWidgets('ย้ายงานข้ามโปรเจกต์ แล้วย้ายกลับกล่องเข้าผ่านฟอร์ม', (
      tester,
    ) async {
      Finder inPicker(String label) => find.descendant(
        of: find.byType(ProjectPicker),
        matching: find.text(label),
      );

      await pumpToSpace(tester);
      await addProject(tester, 'งานบ้าน');
      await addProject(tester, 'สุขภาพ');
      await tester.tap(find.text('งานบ้าน'));
      await tester.pumpAndSettle();
      await addTask(tester, 'งานที่ถูกย้าย');

      await tester.tap(find.byType(TaskCard));
      await tester.pumpAndSettle();
      await tester.tap(inPicker('สุขภาพ'));
      await tester.pump();
      await tester.tap(find.text('บันทึกการแก้ไข'));
      await tester.pumpAndSettle();

      expect(find.text('งานที่ถูกย้าย'), findsNothing);
      expect(find.textContaining('ยังไม่มีงานในโปรเจกต์นี้'), findsOneWidget);

      await tester.tap(find.text('สุขภาพ'));
      await tester.pumpAndSettle();
      expect(find.text('งานที่ถูกย้าย'), findsOneWidget);

      await tester.tap(find.byType(TaskCard));
      await tester.pumpAndSettle();
      await tester.tap(inPicker('กล่องเข้า'));
      await tester.pump();
      await tester.tap(find.text('บันทึกการแก้ไข'));
      await tester.pumpAndSettle();

      expect(find.text('งานที่ถูกย้าย'), findsNothing);

      await tester.tap(find.text('กล่องเข้า'));
      await tester.pumpAndSettle();
      expect(find.text('งานที่ถูกย้าย'), findsOneWidget);
    });

    appTestWidgets('หัวจอไม่มีป้าย Lens ทั้งจอกว้างและจอแคบ', (tester) async {
      // ป้ายบนหัวจอถูกเอาออกใน today-tickets/04 ชื่อ Lens เหลือแค่ในแถบล่าง
      // ชื่อหน้าไม่ถูกตัดตรวจใน ui_regression_test ซึ่งใช้ฟอนต์จริง
      await pumpToSpace(tester);
      expect(find.text(Lens.space.label), findsOneWidget);

      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpAndSettle();

      expect(find.text(Lens.space.label), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    appTestWidgets('จุดแตะหลักของ Space สั่นเบา ๆ เหมือน Lens อื่น', (
      tester,
    ) async {
      await pumpToSpace(tester);
      await addProject(tester, 'งานบ้าน');
      await tester.tap(find.text('งานบ้าน'));
      await tester.pumpAndSettle();

      final calls = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            calls.add(call.arguments as String? ?? '');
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

      Future<void> tapAndDismiss(Finder target) async {
        await tester.tap(target);
        await tester.pumpAndSettle();
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
      }

      await tapAndDismiss(find.text('โปรเจกต์'));
      expect(calls, hasLength(1), reason: 'ปุ่มสร้างโปรเจกต์');
      await tapAndDismiss(find.byIcon(Icons.edit_outlined));
      expect(calls, hasLength(2), reason: 'ดินสอแก้โปรเจกต์');
      await tapAndDismiss(
        find.descendant(
          of: find.byType(LensNavBar),
          matching: find.byIcon(Icons.add_rounded),
        ),
      );
      expect(calls, hasLength(3), reason: 'ปุ่ม +');
    });

    appTestWidgets('แตะการ์ดแล้วแก้ชื่อ รายการเปลี่ยนตามทันที', (tester) async {
      await pumpToSpace(tester);
      await addTask(tester, 'ชื่อเก่า');

      await tester.tap(find.byType(TaskCard));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'ชื่อใหม่');
      await tester.pump();
      await tester.tap(find.text('บันทึกการแก้ไข'));
      await tester.pumpAndSettle();

      expect(find.text('ชื่อใหม่'), findsOneWidget);
      expect(find.text('ชื่อเก่า'), findsNothing);
    });

    appTestWidgets('ลบงานจากในฟอร์ม แล้วกลับไปหน้าว่าง', (tester) async {
      await pumpToSpace(tester);
      await addTask(tester, 'ลบฉัน');

      await tester.tap(find.byType(TaskCard));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.delete_outline_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ลบงาน'));
      await tester.pumpAndSettle();

      expect(find.text('ลบฉัน'), findsNothing);
      expect(find.text('ยังไม่มีงาน'), findsOneWidget);
    });

    appTestWidgets('กดลบงานแล้วเปลี่ยนใจ งานยังอยู่ ฟอร์มยังเปิดค้าง', (
      tester,
    ) async {
      await pumpToSpace(tester);
      await addTask(tester, 'ยังไม่ลบ');

      await tester.tap(find.byType(TaskCard));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.delete_outline_rounded));
      await tester.pumpAndSettle();
      expect(find.text('ลบงานนี้?'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('ยกเลิก'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('แก้ไขงาน'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('ปิด'));
      await tester.pumpAndSettle();
      expect(find.text('แก้ไขงาน'), findsNothing);
      expect(find.text('ยังไม่ลบ'), findsOneWidget);
    });

    appTestWidgets('แตะปุ่มปิดในฟอร์มงาน ไม่มีงานใหม่เกิดขึ้น', (tester) async {
      await pumpToSpace(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(LensNavBar),
          matching: find.byIcon(Icons.add_rounded),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'เปลี่ยนใจ');
      await tester.pump();

      await tester.tap(find.bySemanticsLabel('ปิด'));
      await tester.pumpAndSettle();

      expect(find.text('งานใหม่'), findsNothing);
      expect(find.text('เปลี่ยนใจ'), findsNothing);
      expect(find.text('ยังไม่มีงาน'), findsOneWidget);
    });

    appTestWidgets('ลบโปรเจกต์ งานของมันตกกล่องเข้า ไม่หายไปด้วย', (
      tester,
    ) async {
      await pumpToSpace(tester);
      await addProject(tester, 'รีแบรนด์');
      await tester.tap(find.text('รีแบรนด์'));
      await tester.pumpAndSettle();
      await addTask(tester, 'ร่างโครงเว็บใหม่');

      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.delete_outline_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ลบโปรเจกต์'));
      await tester.pumpAndSettle();

      expect(find.text('ร่างโครงเว็บใหม่'), findsOneWidget);
      // แท็บกรองหนึ่ง + หัวกลุ่มหนึ่ง
      expect(find.text('กล่องเข้า'), findsNWidgets(2));
      expect(find.text('รีแบรนด์'), findsNothing);
    });
  });

  group('ติ๊กเสร็จและยุบรายการที่เสร็จแล้ว', () {
    setUp(() async {
      await getIt.reset();
      configureDependencies(database: AppDatabase(NativeDatabase.memory()));
    });

    appTestWidgets('ติ๊กแล้วงานหายจากรายการหลัก ไปโผล่ในแถบที่กางออก', (
      tester,
    ) async {
      await pumpToSpace(tester);
      await addTask(tester, 'ซ่อมก๊อกน้ำ');
      await addTask(tester, 'ซื้อของเข้าบ้าน');

      expect(find.textContaining('เสร็จแล้ว'), findsNothing);

      await tester.tap(find.bySemanticsLabel('ยังไม่เสร็จ').first);
      await tester.pumpAndSettle();

      // งานที่ติ๊กหลุดจากรายการหลัก เหลือแต่ตัวที่ยังต้องทำ
      expect(find.text('ซ่อมก๊อกน้ำ'), findsNothing);
      expect(find.text('ซื้อของเข้าบ้าน'), findsOneWidget);
      expect(
        find.bySemanticsLabel('เสร็จแล้ว 1 งานในกล่องเข้า'),
        findsOneWidget,
      );

      await tester.tap(find.bySemanticsLabel('เสร็จแล้ว 1 งานในกล่องเข้า'));
      await tester.pumpAndSettle();

      expect(find.text('ซ่อมก๊อกน้ำ'), findsOneWidget);
      expect(find.bySemanticsLabel('เสร็จแล้ว'), findsOneWidget);
    });

    appTestWidgets('ติ๊กซ้ำในแถบที่กางอยู่ งานกลับขึ้นรายการหลัก', (
      tester,
    ) async {
      await pumpToSpace(tester);
      await addTask(tester, 'ซ่อมก๊อกน้ำ');

      await tester.tap(find.bySemanticsLabel('ยังไม่เสร็จ'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('เสร็จแล้ว 1 งานในกล่องเข้า'));
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('เสร็จแล้ว'));
      await tester.pumpAndSettle();

      expect(find.textContaining('เสร็จแล้ว'), findsNothing);
      expect(find.text('ซ่อมก๊อกน้ำ'), findsOneWidget);
    });

    appTestWidgets('แถบจำสถานะกางไว้ ไม่หุบเองตอนสลับ Lens ไปกลับ', (
      tester,
    ) async {
      await pumpToSpace(tester);
      await addTask(tester, 'ซ่อมก๊อกน้ำ');
      await tester.tap(find.bySemanticsLabel('ยังไม่เสร็จ'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('เสร็จแล้ว 1 งานในกล่องเข้า'));
      await tester.pumpAndSettle();

      await tester.tap(find.text(Lens.time.label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Lens.space.label));
      await tester.pumpAndSettle();

      expect(find.text('ซ่อมก๊อกน้ำ'), findsOneWidget);
    });

    appTestWidgets(
      'งานเสร็จหมดทั้งกลุ่ม เหลือหัวกลุ่มกับแถบ ไม่ใช่กล่องเส้นประ',
      (
        tester,
      ) async {
        await pumpToSpace(tester);
        await addProject(tester, 'งานบ้าน');
        await tester.tap(find.text('งานบ้าน'));
        await tester.pumpAndSettle();
        await addTask(tester, 'ซ่อมก๊อกน้ำ');

        await tester.tap(find.bySemanticsLabel('ยังไม่เสร็จ'));
        await tester.pumpAndSettle();

        // กลุ่มยังมีงานอยู่ แค่เสร็จหมด — กล่อง "ยังไม่มีงานในโปรเจกต์นี้"
        // ที่ใช้กับกลุ่มที่ว่างจริงต้องไม่โผล่มาหลอกว่างานหายไปไหน
        expect(find.text('งานบ้าน'), findsNWidgets(2));
        expect(
          find.bySemanticsLabel('เสร็จแล้ว 1 งานใน งานบ้าน'),
          findsOneWidget,
        );
        expect(find.textContaining('ยังไม่มีงานในโปรเจกต์นี้'), findsNothing);
        expect(find.text('ยังไม่มีงาน'), findsNothing);
      },
    );

    appTestWidgets('แต่ละกลุ่มมีแถบของตัวเอง กางกลุ่มหนึ่งไม่กางอีกกลุ่ม', (
      tester,
    ) async {
      // หัวจอแบบ Pop Bento สูงกว่าเดิม ที่ความสูง 600 ช่องติ๊กของกลุ่มที่สอง
      // ไปอยู่ใต้แถบล่าง แตะแล้วโดนช่อง Today แทน
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(800, 1000);
      addTearDown(tester.view.reset);
      await pumpToSpace(tester);
      await addProject(tester, 'งานบ้าน');
      await addTask(tester, 'งานในกล่องเข้า');
      await tester.tap(find.text('งานบ้าน'));
      await tester.pumpAndSettle();
      await addTask(tester, 'งานในโปรเจกต์');
      await tester.tap(find.text('ทั้งหมด'));
      await tester.pumpAndSettle();

      // ติ๊กทั้งสองใบให้เสร็จ แล้วทั้งสองกลุ่มจะมีแถบของตัวเอง
      await tester.tap(find.bySemanticsLabel('ยังไม่เสร็จ').first);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('ยังไม่เสร็จ').first);
      await tester.pumpAndSettle();

      // แต่ละแถบบอกชื่อกลุ่มของตัวเอง
      expect(
        find.bySemanticsLabel('เสร็จแล้ว 1 งานในกล่องเข้า'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('เสร็จแล้ว 1 งานใน งานบ้าน'),
        findsOneWidget,
      );

      await tester.tap(find.bySemanticsLabel('เสร็จแล้ว 1 งานในกล่องเข้า'));
      await tester.pumpAndSettle();

      expect(find.text('งานในกล่องเข้า'), findsOneWidget);
      expect(find.text('งานในโปรเจกต์'), findsNothing);
    });
  });
}
