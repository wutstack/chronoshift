import 'package:chronoshifts/app.dart';
import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_form_sheet.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_tabs.dart';
import 'package:chronoshifts/features/splash/presentation/pages/splash_page.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/app_widget_fixture.dart';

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

      await tester.tap(find.text('บันทึก'));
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
      await tester.tap(find.text('บันทึก'));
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

    appTestWidgets('ใส่รหัสสีเองได้', (tester) async {
      ProjectDraft? draft;
      await pumpInApp(
        tester,
        ProjectFormSheet(onSave: (value) => draft = value),
      );

      await tester.enterText(find.byType(TextField).first, 'สีเอง');
      await tester.ensureVisible(find.bySemanticsLabel('กำหนดเอง'));
      await tester.tap(find.bySemanticsLabel('กำหนดเอง'));
      await tester.pump();
      await tester.enterText(find.byType(TextField).last, '#7B61E0');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(draft?.color, '#7B61E0');
    });
  });

  group('ProjectTabs', () {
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

      await tester.tap(find.text('โปรเจกต์'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'แอปมือถือ Q3');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pumpAndSettle();

      // โปรเจกต์ที่ยังไม่มีงานโผล่แค่ในแถบกรอง หัวกลุ่มจะมาเมื่อมีงาน
      // (กติกาการจัดกลุ่มของ ticket 04)
      expect(find.text('แอปมือถือ Q3'), findsOneWidget);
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

      // ถ้าตัวกรองไม่ถูกล้าง จอจะว่างเปล่าโดยไม่มี empty state ให้ผู้ใช้เห็น
      expect(find.text('ยังไม่มีงาน'), findsOneWidget);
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

  await tester.tap(find.text('โปรเจกต์'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).first, name);
  await tester.pump();
  await tester.tap(find.text('บันทึก'));
  await tester.pumpAndSettle();

  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
}
