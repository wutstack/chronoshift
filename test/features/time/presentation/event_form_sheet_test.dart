import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/presentation/widgets/event_form_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

final _defaultDate = DateTime(2026, 8, 26);
final _utc = DateTime.utc(2026, 8, 23);

Project _project({String id = 'p1', String name = 'รีแบรนด์เว็บไซต์'}) =>
    Project(
      id: id,
      name: name,
      color: 'purple',
      createdAt: _utc,
      updatedAt: _utc,
    );

Event _event({
  String title = 'สแตนด์อัพทีม',
  String? projectId = 'p1',
  EventKind kind = EventKind.online,
  String meetingLink = 'https://meet.example.com/a',
}) => Event(
  id: 'e1',
  title: title,
  projectId: projectId,
  date: DateTime(2026, 8, 20),
  start: const Duration(hours: 14),
  end: const Duration(hours: 15),
  kind: kind,
  meetingLink: meetingLink,
  createdAt: _utc,
  updatedAt: _utc,
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('th');
  });

  late List<EventDraft> saved;

  setUp(() => saved = []);

  Future<void> pump(
    WidgetTester tester, {
    List<Project> projects = const [],
    Event? event,
    VoidCallback? onDelete,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: buildLightTheme(),
      locale: const Locale('th'),
      // ต้องมีชุดเดียวกับใน app.dart ไม่งั้น picker ของ Material จะขึ้นปุ่ม
      // ภาษาอังกฤษ ซึ่งไม่ใช่สิ่งที่ผู้ใช้เห็นจริง
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('th')],
      home: Scaffold(
        body: EventFormSheet(
          projects: projects,
          defaultDate: _defaultDate,
          event: event,
          onSave: saved.add,
          onDelete: onDelete,
        ),
      ),
    ),
  );

  group('นัดใหม่', () {
    testWidgets('ค่าตั้งต้น: วันที่ที่เปิดอยู่ 09:00–10:00 และออนไลน์', (
      tester,
    ) async {
      await pump(tester, projects: [_project()]);

      expect(find.text('นัดหมายใหม่'), findsOneWidget);
      expect(find.text('26 ส.ค. 2569'), findsOneWidget);
      expect(find.text('09:00'), findsOneWidget);
      expect(find.text('10:00'), findsOneWidget);
      // ประเภทออนไลน์ถูกเลือกไว้ จึงมีช่องลิงก์ประชุมโผล่มาด้วย
      expect(find.text('ลิงก์ประชุม'), findsOneWidget);
    });

    testWidgets('ค่าตั้งต้นของโปรเจกต์คือใบแรก ไม่ใช่กล่องเข้า', (
      tester,
    ) async {
      await pump(
        tester,
        projects: [
          _project(name: 'ใบแรก'),
          _project(id: 'p2', name: 'ใบสอง'),
        ],
      );

      expect(find.text('กล่องเข้า'), findsNothing, reason: 'นัดไม่มีกล่องเข้า');

      await tester.enterText(find.byType(TextField).first, 'พบลูกค้า');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));

      expect(saved.single.projectId, 'p1');
    });

    testWidgets('ยังไม่มีโปรเจกต์เลย ก็ยังบันทึกได้โดยไม่มีโปรเจกต์', (
      tester,
    ) async {
      await pump(tester);

      // ไม่มีตัวเลือกให้เลือก หัวข้อว่าง ๆ ก็ไม่ต้องขึ้นให้ผู้ใช้งง
      expect(find.text('โปรเจกต์'), findsNothing);

      await tester.enterText(find.byType(TextField).first, 'ไปหาหมอ');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));

      expect(saved.single.projectId, isNull);
      expect(saved.single.date, _defaultDate);
    });

    testWidgets('ชื่อยังว่าง กดบันทึกไม่ได้', (tester) async {
      await pump(tester);

      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(saved, isEmpty);
    });

    testWidgets('ชื่อที่มีแต่ช่องว่างก็ยังกดบันทึกไม่ได้', (tester) async {
      await pump(tester);

      await tester.enterText(find.byType(TextField).first, '   ');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));

      expect(saved, isEmpty);
    });

    testWidgets('เลือกโปรเจกต์ใบอื่นแล้วค่าที่บันทึกเปลี่ยนตาม', (
      tester,
    ) async {
      await pump(
        tester,
        projects: [
          _project(name: 'ใบแรก'),
          _project(id: 'p2', name: 'ใบสอง'),
        ],
      );

      await tester.enterText(find.byType(TextField).first, 'พบลูกค้า');
      await tester.pump();
      await tester.tap(find.text('ใบสอง'));
      await tester.pump();
      await tester.tap(find.text('บันทึก'));

      expect(saved.single.projectId, 'p2');
    });

    testWidgets('เปลี่ยนวันที่ของนัดได้', (tester) async {
      await pump(tester);
      await tester.enterText(find.byType(TextField).first, 'พบลูกค้า');
      await tester.pump();

      await tester.tap(
        find.bySemanticsLabel('เลือกวันที่ ปัจจุบันคือ 26 ส.ค. 2569'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('28'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ตกลง'));
      await tester.pumpAndSettle();

      expect(find.text('28 ส.ค. 2569'), findsOneWidget);

      await tester.ensureVisible(find.text('บันทึก'));
      await tester.tap(find.text('บันทึก'));
      expect(saved.single.date, DateTime(2026, 8, 28));
    });

    testWidgets('เลื่อนเวลาจบได้', (tester) async {
      await pump(tester);
      await tester.enterText(find.byType(TextField).first, 'พบลูกค้า');
      await tester.pump();

      await tester.tap(find.bySemanticsLabel('เลือกเวลา ปัจจุบันคือ 10:00'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.keyboard_outlined));
      await tester.pumpAndSettle();
      await tester.enterText(
        find
            .descendant(
              of: find.byType(TimePickerDialog),
              matching: find.byType(TextField),
            )
            .first,
        '11',
      );
      await tester.tap(find.text('ตกลง'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('บันทึก'));
      await tester.tap(find.text('บันทึก'));

      expect(saved.single.end, const Duration(hours: 11));
    });

    testWidgets('ไม่มีปุ่มลบตอนสร้างใหม่', (tester) async {
      await pump(tester);

      expect(find.bySemanticsLabel('ลบ'), findsNothing);
    });
  });

  group('ประเภทของนัด', () {
    testWidgets('เลือกออนไซต์แล้วช่องลิงก์ประชุมหายไป', (tester) async {
      await pump(tester);

      await tester.tap(find.text('ออนไซต์'));
      await tester.pump();

      expect(find.text('ลิงก์ประชุม'), findsNothing);
    });

    testWidgets('สลับเป็นออนไซต์แล้วลิงก์ที่พิมพ์ไว้ต้องไม่ถูกลบทิ้ง', (
      tester,
    ) async {
      // ผู้ใช้สลับประเภทดูเล่นแล้วบันทึก ต้องไม่เสียลิงก์ที่พิมพ์ไว้ถาวร
      // ปุ่ม "เข้าประชุม" ไม่โผล่บนนัดออนไซต์อยู่แล้วเพราะ meetingUri กรองให้
      await pump(tester);

      await tester.enterText(find.byType(TextField).first, 'พบลูกค้า');
      await tester.enterText(
        find.byType(TextField).last,
        'https://meet.example.com/a',
      );
      await tester.pump();
      await tester.ensureVisible(find.text('ออนไซต์'));
      await tester.tap(find.text('ออนไซต์'));
      await tester.pump();
      await tester.tap(find.text('บันทึก'));

      expect(saved.single.kind, EventKind.onsite);
      expect(saved.single.meetingLink, 'https://meet.example.com/a');
    });
  });

  group('แก้ไขนัด', () {
    testWidgets('เติมค่าเดิมของนัด ไม่ใช่ค่าตั้งต้นของนัดใหม่', (tester) async {
      await pump(tester, projects: [_project()], event: _event());

      expect(find.text('แก้ไขนัดหมาย'), findsOneWidget);
      expect(find.text('สแตนด์อัพทีม'), findsOneWidget);
      expect(find.text('20 ส.ค. 2569'), findsOneWidget);
      expect(find.text('14:00'), findsOneWidget);
      expect(find.text('15:00'), findsOneWidget);
    });

    testWidgets('นัดเดิมที่ไม่มีโปรเจกต์ต้องไม่ถูกยัดเข้าใบแรกตอนบันทึก', (
      tester,
    ) async {
      // ค่าตั้งต้น "โปรเจกต์ใบแรก" มีไว้สำหรับนัดใหม่เท่านั้น
      await pump(
        tester,
        projects: [_project()],
        event: _event(projectId: null),
      );

      await tester.tap(find.text('บันทึกการแก้ไข'));

      expect(saved.single.projectId, isNull);
    });

    testWidgets('มีปุ่มลบตอนแก้ไข', (tester) async {
      var deleted = false;
      await pump(tester, event: _event(), onDelete: () => deleted = true);

      await tester.tap(find.bySemanticsLabel('ลบ'));
      await tester.pump();

      expect(deleted, isTrue);
    });
  });

  group('เวลาจบต้องไม่มาก่อนเวลาเริ่ม', () {
    testWidgets('ตั้งเวลาจบก่อนเวลาเริ่มแล้วขึ้นคำเตือนและบันทึกไม่ได้', (
      tester,
    ) async {
      await pump(tester);
      await tester.enterText(find.byType(TextField).first, 'พบลูกค้า');
      await tester.pump();
      expect(find.text('เวลาจบต้องไม่มาก่อนเวลาเริ่ม'), findsNothing);

      // เลื่อนเวลาเริ่มไปหลังเวลาจบผ่าน picker ของ Material — เข้าโหมดพิมพ์
      // ก่อน เพราะการลากหน้าปัดนาฬิกาในเทสต์ให้ค่าที่เดาไม่ได้
      await tester.tap(find.bySemanticsLabel('เลือกเวลา ปัจจุบันคือ 09:00'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.keyboard_outlined));
      await tester.pumpAndSettle();
      // เจาะจงช่องในกล่อง picker — ช่องชื่อนัดของฟอร์มยังอยู่ในต้นไม้ข้างหลัง
      // และมาก่อนในลำดับ ถ้าใช้ .first เฉย ๆ จะไปพิมพ์ทับชื่อนัดแทน
      await tester.enterText(
        find
            .descendant(
              of: find.byType(TimePickerDialog),
              matching: find.byType(TextField),
            )
            .first,
        '11',
      );
      await tester.tap(find.text('ตกลง'));
      await tester.pumpAndSettle();

      expect(find.text('เวลาจบต้องไม่มาก่อนเวลาเริ่ม'), findsOneWidget);

      // ensureVisible ก่อน ไม่งั้นถ้าปุ่มถูกอะไรบังอยู่ การกดที่พลาดเป้าจะทำให้
      // เทสต์ผ่านด้วยเหตุผลผิด ๆ แทนที่จะผ่านเพราะปุ่มถูกปิดจริง
      await tester.ensureVisible(find.text('บันทึก'));
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(saved, isEmpty);
    });
  });
}
