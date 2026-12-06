import 'package:chronoshifts/app.dart';
import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/project_dot.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/task_grouping.dart';
import 'package:chronoshifts/features/space/presentation/cubit/projects_cubit.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_color_picker.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_form_sheet.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_picker.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_tabs.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_group_card.dart';
import 'package:chronoshifts/features/splash/presentation/pages/splash_page.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/app_widget_fixture.dart';
import '../../../helpers/date_picker_helpers.dart';

List<String> _recordHaptics(WidgetTester tester) {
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
  return calls;
}

Project _project({
  String id = 'p1',
  String name = 'รีแบรนด์เว็บไซต์',
  DateTime? startDate,
  DateTime? endDate,
}) {
  final now = DateTime.utc(2026, 8, 23);
  return Project(
    id: id,
    name: name,
    color: 'purple',
    createdAt: now,
    updatedAt: now,
    startDate: startDate,
    endDate: endDate,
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

const _nameRequired = 'ใส่ชื่อโปรเจกต์ก่อนบันทึก';
const _nameTooLong = 'ชื่อยาวเกิน 120 ตัวอักษร';

Finder get _nameField => find.byType(TextField).first;

/// ปุ่มหลักของฟอร์มโปรเจกต์ใหม่ จอว่างของ Space มีปุ่มชื่อเดียวกันอยู่ใต้ sheet
Finder get _createButton => find.descendant(
  of: find.byType(ProjectFormSheet),
  matching: find.text('สร้างโปรเจกต์'),
);

EditableText _editable(WidgetTester tester, Finder field) =>
    tester.widget<EditableText>(
      find.descendant(of: field, matching: find.byType(EditableText)),
    );

bool _hasFocus(WidgetTester tester, Finder field) =>
    _editable(tester, field).focusNode.hasFocus;

InputDecoration _decoration(WidgetTester tester, Finder field) => tester
    .widget<InputDecorator>(
      find.descendant(of: field, matching: find.byType(InputDecorator)),
    )
    .decoration;

Future<void> _openCustomColor(WidgetTester tester) async {
  await tester.ensureVisible(find.bySemanticsLabel('กำหนดเอง'));
  await tester.tap(find.bySemanticsLabel('กำหนดเอง'));
  await tester.pumpAndSettle();
}

/// จอสูงพอที่ฟอร์มกางแผงเลือกสีแล้วไม่ต้องเลื่อน เทสต์จะได้แตะปุ่มตรง ๆ
Future<void> _pumpTallForm(WidgetTester tester, Widget form) {
  tester.view.physicalSize = const Size(390, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return pumpInApp(tester, form);
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('th');
  });

  group('ProjectFormSheet', () {
    appTestWidgets('ชื่อยังว่าง กดบันทึกไม่ได้', (tester) async {
      var saved = 0;
      await pumpInApp(
        tester,
        ProjectFormSheet(onSave: (_) => saved++),
      );

      await tester.tap(_createButton);
      await tester.pump();

      expect(saved, 0);
    });

    appTestWidgets('พิมพ์ชื่อแล้วบันทึกได้ และชื่อถูกตัดช่องว่าง', (
      tester,
    ) async {
      ProjectDraft? draft;
      await pumpInApp(
        tester,
        ProjectFormSheet(onSave: (value) => draft = value),
      );

      await tester.enterText(find.byType(TextField).first, '  งานบ้าน  ');
      await tester.pump();
      await tester.tap(_createButton);
      await tester.pump();

      expect(draft?.name, 'งานบ้าน');
      expect(draft?.color, 'green');
    });

    appTestWidgets('ตอนแก้ไขมีปุ่มลบ ตอนสร้างใหม่ไม่มี', (tester) async {
      await pumpInApp(
        tester,
        ProjectFormSheet(project: _project(), onSave: (_) {}),
      );
      expect(find.text('บันทึกการแก้ไข'), findsOneWidget);
      expect(find.bySemanticsLabel('ลบ'), findsNothing);

      await pumpInApp(
        tester,
        ProjectFormSheet(
          project: _project(),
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
        ProjectFormSheet(
          project: _project(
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

    appTestWidgets('สีกำหนดเองมีแถบเฉดสีกับความเข้มสามระดับ ไม่มีช่องรหัสสี', (
      tester,
    ) async {
      ProjectDraft? draft;
      await _pumpTallForm(
        tester,
        ProjectFormSheet(onSave: (value) => draft = value),
      );

      await tester.enterText(_nameField, 'สีเอง');
      await _openCustomColor(tester);

      expect(
        find.byType(TextField),
        findsOneWidget,
        reason: 'ผู้ใช้ทั่วไปไม่ต้องรู้จักรหัสสี',
      );
      expect(find.byType(Slider), findsOneWidget);
      for (final tone in ['อ่อน', 'กลาง', 'เข้ม']) {
        expect(find.text(tone), findsOneWidget);
      }

      await tester.tap(_createButton);
      await tester.pump();
      final opened = draft!.color;
      expect(isCustomColor(opened), isTrue);

      await tester.drag(find.byType(Slider), const Offset(-90, 0));
      await tester.pumpAndSettle();
      await tester.tap(_createButton);
      await tester.pump();
      final afterHue = draft!.color;
      expect(isCustomColor(afterHue), isTrue);
      expect(afterHue, isNot(opened), reason: 'ลากเฉดสีแล้วสีต้องเปลี่ยน');

      final hue = HSLColor.fromColor(paletteColorOf(afterHue).hex).hue;
      for (final (label, tone) in [('อ่อน', 0.0), ('เข้ม', 1.0)]) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        await tester.tap(_createButton);
        await tester.pump();
        expect(
          draft!.color,
          colorToHex(customColorFrom(hue: hue, tone: tone)),
          reason: '$label ใช้กติกาเดิมของ customColorFrom และเฉดเดิม',
        );
      }
    });

    appTestWidgets('เปิดแผงกำหนดเอง เริ่มจากสีเดิม ไม่กระโดดไปสีอื่น', (
      tester,
    ) async {
      await _pumpTallForm(
        tester,
        ProjectFormSheet(
          project: _project(),
          onSave: (_) {},
        ),
      );

      await _openCustomColor(tester);

      final picked = tester
          .widget<ProjectColorPicker>(find.byType(ProjectColorPicker))
          .value;
      final hue = HSLColor.fromColor(paletteColorOf(picked).hex).hue;
      final purple = HSLColor.fromColor(paletteColorOf('purple').hex).hue;
      expect(hue, closeTo(purple, 2));
    });

    appTestWidgets('แตะสีสำเร็จรูปแล้วแผงกำหนดเองปิด', (tester) async {
      ProjectDraft? draft;
      await _pumpTallForm(
        tester,
        ProjectFormSheet(onSave: (value) => draft = value),
      );

      await tester.enterText(_nameField, 'สี');
      await _openCustomColor(tester);
      expect(find.byType(Slider), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('ม่วง'));
      await tester.pumpAndSettle();

      expect(find.byType(Slider), findsNothing);
      await tester.tap(_createButton);
      await tester.pump();
      expect(draft?.color, 'purple');
    });

    appTestWidgets('เปิดแผงกำหนดเองซ้ำ สีที่เลือกไว้กลับมา', (tester) async {
      ProjectDraft? draft;
      await _pumpTallForm(
        tester,
        ProjectFormSheet(onSave: (value) => draft = value),
      );

      await tester.enterText(_nameField, 'สีเอง');
      await _openCustomColor(tester);
      await tester.drag(find.byType(Slider).first, const Offset(-90, 0));
      await tester.pumpAndSettle();
      await tester.tap(_createButton);
      await tester.pump();
      final picked = draft!.color;

      await tester.tap(find.bySemanticsLabel('ม่วง'));
      await tester.pumpAndSettle();
      await _openCustomColor(tester);

      await tester.tap(_createButton);
      await tester.pump();
      expect(draft!.color, picked);
    });

    appTestWidgets('โปรเจกต์สีกำหนดเองเดิม เปิดแล้วบันทึกเลย สีต้องไม่เพี้ยน', (
      tester,
    ) async {
      ProjectDraft? draft;
      await _pumpTallForm(
        tester,
        ProjectFormSheet(
          // สีเก่าที่อยู่นอกช่วงของแถบเลื่อน
          project: _project().copyWith(color: '#111111'),
          onSave: (value) => draft = value,
        ),
      );

      expect(find.byType(Slider), findsOneWidget);
      await tester.tap(find.text('บันทึกการแก้ไข'));
      await tester.pump();

      expect(draft?.color, '#111111');
    });

    appTestWidgets('สีเสียจากบั๊กเก่า เปิดแล้วตั้งต้นเป็นสีแรก บันทึกแล้วหาย', (
      tester,
    ) async {
      ProjectDraft? draft;
      await _pumpTallForm(
        tester,
        ProjectFormSheet(
          project: _project().copyWith(color: '#ZZZZZZ'),
          onSave: (value) => draft = value,
        ),
      );

      expect(find.byType(Slider), findsNothing);
      await tester.tap(find.text('บันทึกการแก้ไข'));
      await tester.pump();

      expect(draft?.color, projectColors.first.id);
    });

    appTestWidgets('แถบเลื่อนบอกชื่อและค่าให้ screen reader', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpTallForm(
        tester,
        ProjectFormSheet(
          project: _project().copyWith(color: '#34A878'),
          onSave: (_) {},
        ),
      );

      // ค่าอยู่ในโหนดลูกที่ถูก merge อ่านแบบเดียวกับที่ screen reader ได้
      final hue = tester
          .getSemantics(find.byType(Slider).first)
          .getSemanticsData();
      expect(hue.label, contains('เฉดสี'));
      expect(hue.value, 'เขียว');
      semantics.dispose();
    });

    appTestWidgets('การ์ดตัวอย่างเป็นหัวการ์ดจริงของ Space ตามชื่อและสีทันที', (
      tester,
    ) async {
      await _pumpTallForm(tester, ProjectFormSheet(onSave: (_) {}));
      final preview = find.byType(ProjectCardHeader);
      expect(preview, findsOneWidget);
      Finder inPreview(Finder finder) =>
          find.descendant(of: preview, matching: finder);
      Finder swatchOf(Color color) => inPreview(
        find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration! as BoxDecoration).color == color,
        ),
      );

      expect(find.text('ตัวอย่างใน Space'), findsOneWidget);
      expect(inPreview(find.text('โปรเจกต์ของคุณ')), findsOneWidget);
      expect(swatchOf(projectColors.first.hex), findsOneWidget);
      expect(
        inPreview(find.byIcon(Icons.edit_outlined)),
        findsNothing,
        reason: 'การ์ดตัวอย่างแก้ไม่ได้',
      );

      await tester.enterText(_nameField, 'งานบ้าน');
      await tester.pump();
      expect(inPreview(find.text('งานบ้าน')), findsOneWidget);
      expect(find.text('โปรเจกต์ของคุณ'), findsNothing);

      await tester.tap(find.bySemanticsLabel('ม่วง'));
      await tester.pump();
      expect(swatchOf(paletteColorOf('purple').hex), findsOneWidget);

      await _openCustomColor(tester);
      final custom = tester
          .widget<ProjectColorPicker>(find.byType(ProjectColorPicker))
          .value;
      expect(swatchOf(paletteColorOf(custom).hex), findsOneWidget);
    });

    appTestWidgets('ตั้งวันที่โปรเจกต์ผ่านตัวเลือกโหมดช่วง แล้วบันทึกตามนั้น', (
      tester,
    ) async {
      ProjectDraft? draft;
      await _pumpTallForm(
        tester,
        ProjectFormSheet(
          project: _project(startDate: DateTime(2026, 6, 9)),
          onSave: (value) => draft = value,
        ),
      );
      expect(find.text('สัปดาห์หน้า'), findsNothing, reason: 'ไม่มีปุ่มลัด');

      await tester.tap(find.bySemanticsLabel(RegExp('^วันจบ ')));
      await tester.pumpAndSettle();
      expect(find.text('วันที่ของโปรเจกต์'), findsOneWidget);
      await pickDayAndConfirm(tester, '20');
      await tester.tap(find.text('บันทึกการแก้ไข'));

      expect(draft?.startDate, DateTime(2026, 6, 9));
      expect(draft?.endDate, DateTime(2026, 6, 20));
    });

    appTestWidgets('การ์ดตัวอย่างมีช่วงวันที่ของโปรเจกต์ แต่ไม่ถูกอ่านซ้ำ', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pumpTallForm(
        tester,
        ProjectFormSheet(
          project: _project(
            startDate: DateTime(2026, 6, 9),
            endDate: DateTime(2026, 6, 14),
          ),
          onSave: (_) {},
        ),
      );

      expect(
        find.descendant(
          of: find.byType(ProjectCardHeader),
          matching: find.text('9–14 มิ.ย.'),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp('^รีแบรนด์เว็บไซต์')),
        findsNothing,
        reason: 'ข้อมูลซ้ำกับช่องกรอก',
      );
      semantics.dispose();
    });

    appTestWidgets('ช่องกรอกเป็นกล่องแบบเดียวกับช่องวันที่ ไม่ใช่เส้นใต้', (
      tester,
    ) async {
      await pumpInApp(tester, ProjectFormSheet(onSave: (_) {}));

      final tokens = tester.element(_nameField).tokens;
      final decoration = _decoration(tester, _nameField);
      expect(decoration.filled, isTrue);
      expect(decoration.fillColor, tokens.inset);
      expect(decoration.enabledBorder, isA<OutlineInputBorder>());
      expect(decoration.enabledBorder?.borderSide.width, 1.5);
      // ธีมสว่างเขียวมะนาวจางเกินบนพื้นช่อง ขอบที่โฟกัสใช้เฉดเข้ม
      expect(decoration.focusedBorder?.borderSide.color, spaceAccent.deep);
      expect(decoration.focusedBorder?.borderSide.width, 2);
      expect(
        tester.getSize(_nameField).height,
        greaterThanOrEqualTo(inputControlHeight),
      );
    });

    appTestWidgets('ตัวหนังสือในช่องไม่หนาเท่าปุ่ม และ hint จางกว่าค่าจริง', (
      tester,
    ) async {
      await pumpInApp(tester, ProjectFormSheet(onSave: (_) {}));

      final context = tester.element(_nameField);
      expect(
        _editable(tester, _nameField).style.fontWeight,
        Theme.of(context).textTheme.bodyMedium!.fontWeight,
      );
      expect(
        _decoration(tester, _nameField).hintStyle?.color,
        context.tokens.ink2,
      );
    });

    appTestWidgets('เปิดฟอร์มใหม่ เคอร์เซอร์รอที่ช่องชื่อ และยังไม่เตือนอะไร', (
      tester,
    ) async {
      await pumpInApp(tester, ProjectFormSheet(onSave: (_) {}));
      await tester.pump();

      expect(_hasFocus(tester, _nameField), isTrue);
      expect(find.text(_nameRequired), findsNothing);
    });

    appTestWidgets('เปิดฟอร์มแก้ไขสีกำหนดเอง คีย์บอร์ดไม่เด้งขึ้นมาเอง', (
      tester,
    ) async {
      await pumpInApp(
        tester,
        ProjectFormSheet(
          project: _project().copyWith(color: '#7B61E0'),
          onSave: (_) {},
        ),
      );
      await tester.pump();

      expect(_hasFocus(tester, _nameField), isFalse);
    });

    appTestWidgets(
      'แตะบันทึกตอนชื่อว่าง บอกเหตุผลและพาไปช่องชื่อ พิมพ์แล้วหาย',
      (
        tester,
      ) async {
        var saved = 0;
        await pumpInApp(tester, ProjectFormSheet(onSave: (_) => saved++));
        await tester.pump();
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump();

        await tester.tap(_createButton);
        await tester.pump();

        expect(saved, 0);
        expect(find.text(_nameRequired), findsOneWidget);
        expect(_hasFocus(tester, _nameField), isTrue);

        await tester.enterText(_nameField, 'งานบ้าน');
        await tester.pumpAndSettle();
        expect(find.text(_nameRequired), findsNothing);

        await tester.tap(_createButton);
        await tester.pump();
        expect(saved, 1);
      },
    );

    appTestWidgets('ชื่อเป็นช่องว่างล้วน เตือนและบันทึกไม่ได้', (tester) async {
      var saved = 0;
      await pumpInApp(tester, ProjectFormSheet(onSave: (_) => saved++));

      await tester.enterText(_nameField, '   ');
      await tester.pump();
      expect(find.text(_nameRequired), findsOneWidget);

      await tester.tap(_createButton);
      await tester.pump();
      expect(saved, 0);
    });

    appTestWidgets('ปุ่มล้างชื่อ ล้างแล้วเตือนทันที เคอร์เซอร์อยู่ในช่องเดิม', (
      tester,
    ) async {
      await pumpInApp(
        tester,
        ProjectFormSheet(project: _project(), onSave: (_) {}),
      );
      final clear = find.bySemanticsLabel('ล้างชื่อ');
      expect(clear, findsOneWidget);
      expect(tester.getSize(clear).height, greaterThanOrEqualTo(48));
      expect(tester.getSize(clear).width, greaterThanOrEqualTo(48));

      await tester.tap(clear);
      await tester.pump();

      expect(_editable(tester, _nameField).controller.text, isEmpty);
      expect(clear, findsNothing);
      expect(find.text(_nameRequired), findsOneWidget);
      expect(_hasFocus(tester, _nameField), isTrue);
    });

    appTestWidgets('ชื่อไทยนับตามที่ฐานข้อมูลนับ 120 หน่วยผ่าน เกินแล้วเตือน', (
      tester,
    ) async {
      // "ที่" เห็นเป็นตัวเดียวแต่ฐานข้อมูลนับ 3 หน่วย
      ProjectDraft? draft;
      await pumpInApp(
        tester,
        ProjectFormSheet(onSave: (value) => draft = value),
      );

      await tester.enterText(_nameField, 'ที่' * 41);
      await tester.pump();
      expect(find.text(_nameTooLong), findsOneWidget);
      expect(find.text('123/120'), findsOneWidget);
      expect(
        _editable(tester, _nameField).controller.text.length,
        123,
        reason: 'ไม่ตัดข้อความทิ้งเงียบ ๆ ให้ผู้ใช้เลือกแก้เอง',
      );

      await tester.tap(_createButton);
      await tester.pump();
      expect(draft, isNull);

      await tester.enterText(_nameField, 'ที่' * 40);
      await tester.pumpAndSettle();
      expect(find.text(_nameTooLong), findsNothing);

      await tester.tap(_createButton);
      await tester.pump();
      expect(draft?.name.length, 120);
    });

    appTestWidgets('ตัวนับโผล่เมื่อชื่อใกล้เต็มเท่านั้น', (tester) async {
      await pumpInApp(tester, ProjectFormSheet(onSave: (_) {}));

      await tester.enterText(_nameField, 'ก' * 99);
      await tester.pump();
      expect(find.textContaining('/120'), findsNothing);

      await tester.enterText(_nameField, 'ก' * 100);
      await tester.pump();
      expect(find.text('100/120'), findsOneWidget);
    });

    appTestWidgets('กด Done ปิดคีย์บอร์ดเฉย ๆ ไม่บันทึกแทนผู้ใช้', (
      tester,
    ) async {
      var saved = 0;
      await pumpInApp(tester, ProjectFormSheet(onSave: (_) => saved++));

      await tester.enterText(_nameField, 'งานบ้าน');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      expect(saved, 0);
      expect(_hasFocus(tester, _nameField), isFalse);
    });

    appTestWidgets('แตะนอกช่องแล้วคีย์บอร์ดปิด ข้อความยังอยู่', (tester) async {
      await pumpInApp(tester, ProjectFormSheet(onSave: (_) {}));
      await tester.enterText(_nameField, 'งานบ้าน');
      await tester.pump();
      expect(_hasFocus(tester, _nameField), isTrue);

      await tester.tap(find.text('สี'));
      await tester.pump();

      expect(_hasFocus(tester, _nameField), isFalse);
      expect(_editable(tester, _nameField).controller.text, 'งานบ้าน');
    });

    appTestWidgets(
      'ตอนแก้ไขแถบล่างเป็น ลบ · บันทึกเต็มความกว้าง ปุ่มปิดอยู่บนหัว',
      (
        tester,
      ) async {
        var saved = 0;
        var cancelled = 0;
        await pumpInApp(
          tester,
          ProjectFormSheet(
            project: _project(),
            onSave: (_) => saved++,
            onCancel: () => cancelled++,
            onDelete: () {},
          ),
        );

        final delete = tester.getRect(find.bySemanticsLabel('ลบ'));
        final save = tester.getRect(find.bySemanticsLabel('บันทึกการแก้ไข'));
        final close = tester.getRect(find.bySemanticsLabel('ปิด'));
        expect(delete.right, lessThan(save.left));
        expect(find.text('ยกเลิก'), findsNothing);
        expect(
          close.bottom,
          lessThan(tester.getTopLeft(find.text('ชื่อโปรเจกต์')).dy),
        );
        expect(save.height, greaterThanOrEqualTo(primaryButtonHeight));

        await tester.tap(find.bySemanticsLabel('ปิด'));
        await tester.pump();
        expect(cancelled, 1);
        expect(saved, 0);
      },
    );

    appTestWidgets('ฟอร์มใหม่มีปุ่มปิดแต่ไม่มีปุ่มลบ', (tester) async {
      await pumpInApp(
        tester,
        ProjectFormSheet(onSave: (_) {}, onCancel: () {}),
      );

      expect(find.bySemanticsLabel('ปิด'), findsOneWidget);
      expect(find.bySemanticsLabel('ลบ'), findsNothing);
    });

    appTestWidgets('กดลบต้องยืนยันก่อน และบอกว่างานจะไปอยู่ไหน', (
      tester,
    ) async {
      var deleted = 0;
      await pumpInApp(
        tester,
        ProjectFormSheet(
          project: _project(),
          onSave: (_) {},
          onDelete: () => deleted++,
        ),
      );

      await tester.tap(find.bySemanticsLabel('ลบ'));
      await tester.pumpAndSettle();
      expect(deleted, 0);
      expect(find.text('ลบโปรเจกต์นี้?'), findsOneWidget);
      expect(find.textContaining('กล่องเข้า'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('ยกเลิก'),
        ),
      );
      await tester.pumpAndSettle();
      expect(deleted, 0);
      expect(find.byType(AlertDialog), findsNothing);

      await tester.tap(find.bySemanticsLabel('ลบ'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ลบโปรเจกต์'));
      await tester.pumpAndSettle();
      expect(deleted, 1);
    });

    appTestWidgets(
      'จอ 320 ตัวอักษร 1.3 เท่า คีย์บอร์ดเปิด ไม่ล้น ปุ่มอยู่เหนือคีย์บอร์ด',
      (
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
                builder: (_) => ProjectFormSheet(
                  project: _project().copyWith(color: '#7B61E0'),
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
      },
    );

    group('แผงสีกำหนดเองกางและหุบ', () {
      Finder panel() => find.byType(ProjectColorPicker);

      appTestWidgets('ลดการเคลื่อนไหว แผงกางเต็มทันที', (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        await _pumpTallForm(tester, ProjectFormSheet(onSave: (_) {}));

        await tester.tap(find.bySemanticsLabel('กำหนดเอง'));
        await tester.pump();
        final opened = tester.getSize(panel()).height;
        expect(find.byType(Slider), findsOneWidget);
        expect(find.byType(AnimatedSize), findsNothing);

        await tester.pumpAndSettle();
        expect(tester.getSize(panel()).height, opened);
      });

      appTestWidgets('ปิดฟอร์มระหว่างแผงกำลังกาง ไม่มีอะไรค้าง', (
        tester,
      ) async {
        await _pumpTallForm(tester, ProjectFormSheet(onSave: (_) {}));

        await tester.tap(find.bySemanticsLabel('กำหนดเอง'));
        await tester.pump();
        await tester.pump(motionPage * 0.4);
        expect(tester.hasRunningAnimations, isTrue);

        await tester.pumpWidget(const SizedBox.shrink());
        expect(tester.takeException(), isNull);
      });
    });
  });

  group('ProjectPicker', () {
    appTestWidgets('ชื่อยาวสุดเท่าที่ฐานข้อมูลรับ ไม่ overflow บนจอแคบ', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await pumpInApp(
        tester,
        ProjectPicker(
          projects: [_project(name: 'ชื่อยาว' * 17)],
          selectedId: null,
          onSelect: (_) {},
        ),
      );

      expect(tester.takeException(), isNull);
    });

    appTestWidgets('เลือกโปรเจกต์แล้วสั่นเบา ๆ', (tester) async {
      final haptics = _recordHaptics(tester);
      await pumpInApp(
        tester,
        ProjectPicker(
          projects: [_project()],
          selectedId: null,
          onSelect: (_) {},
        ),
      );

      await tester.tap(find.text('รีแบรนด์เว็บไซต์'));

      expect(haptics, ['HapticFeedbackType.selectionClick']);
    });
  });

  group('ProjectTabs', () {
    appTestWidgets('กล่องเข้าปักถัดจากทั้งหมด และแตะแล้วได้ตัวกรองกล่องเข้า', (
      tester,
    ) async {
      String? selected = 'ยังไม่ถูกเรียก';
      await pumpInApp(
        tester,
        ProjectTabs(
          projects: [_project()],
          selectedId: null,
          onSelect: (id) => selected = id,
        ),
      );

      final all = tester.getCenter(find.text('ทั้งหมด')).dx;
      final inbox = tester.getCenter(find.text('กล่องเข้า')).dx;
      final project = tester.getCenter(find.text('รีแบรนด์เว็บไซต์')).dx;
      expect(all, lessThan(inbox));
      expect(inbox, lessThan(project));

      await tester.tap(find.text('กล่องเข้า'));
      expect(selected, inboxFilterId);
    });

    appTestWidgets('เป้าแตะของแท็บสูงอย่างน้อย 48px', (tester) async {
      await pumpInApp(
        tester,
        ProjectTabs(
          projects: [_project()],
          selectedId: null,
          onSelect: (_) {},
        ),
      );

      final target = find.ancestor(
        of: find.text('รีแบรนด์เว็บไซต์'),
        matching: find.byType(MinTapTarget),
      );
      expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
    });

    appTestWidgets('ชื่อยาวถูกตัดท้าย แท็บเดียวไม่กินทั้งแถบ', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final name = 'ชื่อยาว' * 17;
      await pumpInApp(
        tester,
        ProjectTabs(
          projects: [_project(name: name)],
          selectedId: null,
          onSelect: (_) {},
        ),
      );

      expect(tester.getSize(find.text(name)).width, lessThan(320));
      expect(tester.takeException(), isNull);
    });

    appTestWidgets('แตะแท็บแล้วสั่นเบา ๆ', (tester) async {
      final haptics = _recordHaptics(tester);
      await pumpInApp(
        tester,
        ProjectTabs(
          projects: [_project()],
          selectedId: null,
          onSelect: (_) {},
        ),
      );

      await tester.tap(find.text('รีแบรนด์เว็บไซต์'));

      expect(haptics, ['HapticFeedbackType.selectionClick']);
    });

    appTestWidgets('มีแท็บทั้งหมดนำหน้า และแตะแล้วแจ้งกลับ', (tester) async {
      String? selected = 'ยังไม่ถูกเรียก';
      await pumpInApp(
        tester,
        ProjectTabs(
          projects: [
            _project(),
            _project(id: 'p2', name: 'สุขภาพ'),
          ],
          selectedId: null,
          onSelect: (id) => selected = id,
        ),
      );

      expect(find.text('ทั้งหมด'), findsOneWidget);
      expect(find.text('รีแบรนด์เว็บไซต์'), findsOneWidget);
      expect(find.text('สุขภาพ'), findsOneWidget);

      await tester.tap(find.text('สุขภาพ'));
      expect(selected, 'p2');

      await tester.tap(find.text('ทั้งหมด'));
      expect(selected, isNull);
    });
  });

  group('โฟลว์จริงทั้งเส้น', () {
    setUp(() async {
      await getIt.reset();
      configureDependencies(database: AppDatabase(NativeDatabase.memory()));
    });

    appTestWidgets('สร้างโปรเจกต์จากหัวจอ แล้วมันโผล่ในรายการและในแถบกรอง', (
      tester,
    ) async {
      await tester.pumpWidget(const ChronoShiftApp());
      await tester.pump(SplashPage.total + const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      await tapLens(tester, Lens.space);

      await tester.tap(find.text('โปรเจกต์'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'แอปมือถือ Q3');
      await tester.pump();
      await tester.tap(_createButton);
      await tester.pumpAndSettle();

      // โปรเจกต์ที่ยังไม่มีงานโผล่แค่ในแถบกรอง หัวกลุ่มจะมาเมื่อมีงาน
      // (กติกาการจัดกลุ่มของ ticket 04)
      expect(find.text('แอปมือถือ Q3'), findsOneWidget);
    });

    appTestWidgets('เลือกสีเองจากแถบ แล้วสีลงฐานข้อมูลและกลับมาแก้ต่อได้', (
      tester,
    ) async {
      // กว้างพอให้แท็บโปรเจกต์อยู่ในจอ เพราะฟอนต์ทดสอบกว้างกว่าฟอนต์จริง
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const ChronoShiftApp());
      await tester.pump(SplashPage.total + const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      await tapLens(tester, Lens.space);

      await tester.tap(find.text('โปรเจกต์'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'สีของฉัน');
      await tester.pump();
      await _openCustomColor(tester);
      await tester.drag(find.byType(Slider).first, const Offset(120, 0));
      await tester.pumpAndSettle();
      await tester.tap(_createButton);
      await tester.pumpAndSettle();

      // cubit อ่านจาก stream ของ drift ค่านี้จึงเป็นค่าที่ลงฐานข้อมูลแล้วจริง
      final saved = getIt<ProjectsCubit>().projectsOrEmpty.single;
      expect(isCustomColor(saved.color), isTrue);

      await tester.tap(find.text('สีของฉัน'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      expect(
        find.byType(Slider),
        findsOneWidget,
        reason: 'โปรเจกต์สีกำหนดเอง เปิดมาต้องเห็นแผงพร้อมปรับต่อ',
      );
      await tester.tap(find.text('บันทึกการแก้ไข'));
      await tester.pumpAndSettle();

      final again = getIt<ProjectsCubit>().projectsOrEmpty.single;
      expect(
        again.color,
        saved.color,
        reason: 'เปิดแล้วบันทึกเฉย ๆ สีต้องเดิม',
      );
    });

    appTestWidgets('แก้ชื่อจากไอคอนดินสอ แล้วรายการเปลี่ยนตามทันที', (
      tester,
    ) async {
      await pumpAppWithProject(tester, 'ชื่อเก่า');

      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'ชื่อใหม่');
      await tester.pump();
      await tester.tap(find.text('บันทึกการแก้ไข'));
      await tester.pumpAndSettle();

      expect(find.text('ชื่อใหม่'), findsNWidgets(2));
      expect(find.text('ชื่อเก่า'), findsNothing);
    });

    appTestWidgets('ลบโปรเจกต์ที่กำลังกรองอยู่ ตัวกรองต้องถูกล้างด้วย', (
      tester,
    ) async {
      await pumpAppWithProject(tester, 'สุขภาพ');

      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.delete_outline_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ลบโปรเจกต์'));
      await tester.pumpAndSettle();

      // ถ้าตัวกรองไม่ถูกล้าง จอจะว่างเปล่าโดยไม่มี empty state ให้ผู้ใช้เห็น
      expect(find.text('ยังไม่มีงาน'), findsOneWidget);
    });

    appTestWidgets('กดลบแล้วเปลี่ยนใจ โปรเจกต์ยังอยู่ ฟอร์มยังเปิดค้าง', (
      tester,
    ) async {
      await pumpAppWithProject(tester, 'สุขภาพ');

      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.delete_outline_rounded));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('ยกเลิก'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('แก้ไขโปรเจกต์'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('ปิด'));
      await tester.pumpAndSettle();
      expect(find.text('แก้ไขโปรเจกต์'), findsNothing);
      expect(find.text('สุขภาพ'), findsWidgets);
    });

    appTestWidgets('แตะปุ่มปิดแล้วฟอร์มปิด ไม่มีโปรเจกต์ใหม่', (tester) async {
      await tester.pumpWidget(const ChronoShiftApp());
      await tester.pump(SplashPage.total + const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      await tapLens(tester, Lens.space);

      await tester.tap(find.text('โปรเจกต์'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'เปลี่ยนใจ');
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('ปิด'));
      await tester.pumpAndSettle();

      expect(find.text('โปรเจกต์ใหม่'), findsNothing);
      expect(find.text('เปลี่ยนใจ'), findsNothing);
    });

    appTestWidgets('ชื่อไทยยาวเกินคอลัมน์ ต้องไม่ปิดฟอร์มแล้วหายเงียบ', (
      tester,
    ) async {
      await tester.pumpWidget(const ChronoShiftApp());
      await tester.pump(SplashPage.total + const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      await tapLens(tester, Lens.space);
      await tester.tap(find.text('โปรเจกต์'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'ที่' * 41);
      await tester.pump();
      await tester.tap(_createButton);
      await tester.pumpAndSettle();
      expect(find.text('โปรเจกต์ใหม่'), findsOneWidget);
      expect(find.text(_nameTooLong), findsOneWidget);

      final longest = 'ที่' * 40;
      await tester.enterText(find.byType(TextField).first, longest);
      await tester.pump();
      await tester.tap(_createButton);
      await tester.pumpAndSettle();

      expect(find.text('โปรเจกต์ใหม่'), findsNothing);
      expect(find.text(longest), findsOneWidget);
    });
  });
}

/// เปิดแอป สร้างโปรเจกต์หนึ่งอัน แล้วกรองไปที่มัน
///
/// ต้องกรองด้วยเพราะตั้งแต่ ticket 04 โปรเจกต์ที่ยังไม่มีงานจะไม่มีหัวกลุ่ม
/// ในมุมมอง "ทั้งหมด" — ไอคอนดินสอที่เทสต์ต้องกดอยู่บนหัวกลุ่มนั้น
Future<void> pumpAppWithProject(WidgetTester tester, String name) async {
  await tester.pumpWidget(const ChronoShiftApp());
  await tester.pump(SplashPage.total + const Duration(milliseconds: 100));
  await tester.pumpAndSettle();
  await tapLens(tester, Lens.space);

  await tester.tap(find.text('โปรเจกต์'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).first, name);
  await tester.pump();
  await tester.tap(_createButton);
  await tester.pumpAndSettle();

  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
}
