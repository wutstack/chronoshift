import 'dart:async';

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
  late List<EventDraft> asked;

  setUp(() {
    saved = [];
    asked = [];
  });

  Future<void> pump(
    WidgetTester tester, {
    List<Project> projects = const [],
    Event? event,
    VoidCallback? onDelete,

    /// นัดที่ฟอร์มจะได้คำตอบว่า "ชนกับใบนี้" — null = เวลาว่าง
    Event? conflict,

    /// หน่วงคำตอบไว้จนกว่าเทสต์จะ complete เอง ใช้จำลองช่วงที่กำลังอ่าน
    /// ฐานข้อมูลอยู่ ซึ่งเป็นช่วงที่ผู้ใช้กดปุ่มซ้ำได้
    Completer<Event?>? gate,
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
          findConflict: (draft) {
            asked.add(draft);
            return gate?.future ?? Future<Event?>.value(conflict);
          },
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

      // มีกล่องเข้าให้เลือก แต่ไม่ได้ถูกเลือกไว้ตั้งแต่แรก
      expect(find.text('กล่องเข้า'), findsOneWidget);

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

    testWidgets('เลือกกล่องเข้าแล้วบันทึกนัดโดยไม่มีโปรเจกต์', (tester) async {
      await pump(tester, projects: [_project(name: 'ใบแรก')]);

      await tester.enterText(find.byType(TextField).first, 'ไปหาหมอ');
      await tester.pump();
      await tester.tap(find.text('กล่องเข้า'));
      await tester.pump();
      await tester.tap(find.text('บันทึก'));

      expect(saved.single.projectId, isNull);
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

      await tester.ensureVisible(find.text('ออนไซต์'));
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

      // ชิปกล่องเข้าขึ้นเป็นตัวที่เลือกอยู่ ไม่ใช่ไม่มีชิปไหนถูกเลือกเลย
      final semantics = tester.ensureSemantics();
      expect(
        tester.getSemantics(find.text('กล่องเข้า')),
        isSemantics(label: 'กล่องเข้า', isButton: true, isSelected: true),
      );
      semantics.dispose();

      await tester.tap(find.text('บันทึกการแก้ไข'));

      expect(saved.single.projectId, isNull);
    });

    testWidgets('ลบต้องยืนยันก่อน กดยกเลิกแล้วนัดยังอยู่', (tester) async {
      var deleted = false;
      await pump(tester, event: _event(), onDelete: () => deleted = true);

      await tester.tap(find.bySemanticsLabel('ลบ'));
      await tester.pumpAndSettle();
      expect(deleted, isFalse, reason: 'ยังไม่ยืนยัน');
      expect(find.text('ลบนัดหมายนี้?'), findsOneWidget);

      await tester.tap(find.text('ยกเลิก'));
      await tester.pumpAndSettle();
      expect(deleted, isFalse);
      expect(find.text('แก้ไขนัดหมาย'), findsOneWidget);
    });

    testWidgets('ยืนยันแล้วจึงลบจริง', (tester) async {
      var deleted = false;
      await pump(tester, event: _event(), onDelete: () => deleted = true);

      await tester.tap(find.bySemanticsLabel('ลบ'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ลบนัดหมาย'));
      await tester.pumpAndSettle();

      expect(deleted, isTrue);
    });
  });

  group('ช่องชื่อ', () {
    testWidgets('ชื่อไทยนับตามที่ฐานข้อมูลนับ เกินแล้วบอกและบันทึกไม่ได้', (
      tester,
    ) async {
      // "ที่" เห็นตัวเดียวแต่นับ 3 หน่วย ถ้าใช้ maxLength จะผ่านช่องกรอกไปได้
      // แล้วโดนปฏิเสธตอน insert นัดหายเงียบ ๆ
      await pump(tester);

      await tester.enterText(find.byType(TextField).first, 'ที่' * 67);
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(find.text('ชื่อนัดหมายยาวเกิน 200 ตัวอักษร'), findsOneWidget);
      expect(find.text('201/200'), findsOneWidget);
      expect(saved, isEmpty);
    });

    testWidgets('แตะบันทึกตอนชื่อว่าง บอกว่าขาดอะไร ฟอร์มใหม่ยังไม่แดง', (
      tester,
    ) async {
      await pump(tester);
      expect(find.text('ใส่ชื่อนัดหมายก่อนบันทึก'), findsNothing);

      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(find.text('ใส่ชื่อนัดหมายก่อนบันทึก'), findsOneWidget);
    });

    testWidgets('ปุ่มล้างชื่อล้างข้อความและเตือนว่าต้องกรอก', (tester) async {
      await pump(tester, event: _event());

      await tester.tap(find.bySemanticsLabel('ล้างชื่อนัดหมาย'));
      await tester.pump();

      expect(find.text('สแตนด์อัพทีม'), findsNothing);
      expect(find.text('ใส่ชื่อนัดหมายก่อนบันทึก'), findsOneWidget);
    });

    testWidgets('ปุ่มยกเลิกเรียก onCancel และไม่บันทึก', (tester) async {
      var cancelled = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildLightTheme(),
          home: Scaffold(
            body: EventFormSheet(
              projects: const [],
              defaultDate: _defaultDate,
              findConflict: (_) => Future<Event?>.value(),
              onSave: saved.add,
              onCancel: () => cancelled++,
            ),
          ),
        ),
      );

      await tester.tap(find.text('ยกเลิก'));
      await tester.pump();

      expect(cancelled, 1);
      expect(saved, isEmpty);
    });
  });

  group('เวลาและระยะเวลา', () {
    Future<void> typeTimeHour(WidgetTester tester, String hour) async {
      await tester.tap(find.byIcon(Icons.keyboard_outlined));
      await tester.pumpAndSettle();
      await tester.enterText(
        find
            .descendant(
              of: find.byType(TimePickerDialog),
              matching: find.byType(TextField),
            )
            .first,
        hour,
      );
      await tester.tap(find.text('ตกลง'));
      await tester.pumpAndSettle();
    }

    testWidgets('เลื่อนเวลาเริ่มแล้วคงระยะเวลาเดิม ไม่ต้องตามแก้เวลาจบ', (
      tester,
    ) async {
      await pump(tester);

      await tester.tap(find.bySemanticsLabel('เลือกเวลา ปัจจุบันคือ 09:00'));
      await tester.pumpAndSettle();
      await typeTimeHour(tester, '11');

      expect(find.text('11:00'), findsOneWidget);
      expect(find.text('12:00'), findsOneWidget);
      expect(find.text('เวลาจบต้องไม่มาก่อนเวลาเริ่ม'), findsNothing);
    });

    testWidgets('เลื่อนเวลาเริ่มจนชนสิ้นวัน เวลาจบหยุดที่ 23:59', (
      tester,
    ) async {
      await pump(tester);

      await tester.tap(find.bySemanticsLabel('เลือกเวลา ปัจจุบันคือ 09:00'));
      await tester.pumpAndSettle();
      await typeTimeHour(tester, '23');
      await tester.tap(find.bySemanticsLabel('ระยะเวลา 2 ชม.'));
      await tester.pump();

      expect(find.text('23:00'), findsOneWidget);
      expect(find.text('23:59'), findsOneWidget);
    });

    testWidgets('ปุ่มระยะเวลาตั้งเวลาจบให้ และบอกระยะที่ตั้งอยู่', (
      tester,
    ) async {
      await pump(tester);
      await tester.enterText(find.byType(TextField).first, 'พบลูกค้า');
      await tester.pump();

      await tester.tap(find.bySemanticsLabel('ระยะเวลา 2 ชม.'));
      await tester.pump();

      expect(find.text('11:00'), findsOneWidget);
      // ป้ายมุมขวาของหัวข้อ + ตัวปุ่มที่ถูกเลือก
      expect(find.text('2 ชม.'), findsNWidgets(2));

      await tester.tap(find.text('บันทึก'));
      expect(saved.single.end, const Duration(hours: 11));
    });

    testWidgets('นาฬิกาแสดงแบบ 24 ชั่วโมงเหมือนทุกจอในแอป', (tester) async {
      await pump(tester);

      await tester.tap(find.bySemanticsLabel('เลือกเวลา ปัจจุบันคือ 09:00'));
      await tester.pumpAndSettle();

      // ภาษาไทยของ Material ตั้งต้นเป็น 12 ชั่วโมง และใช้ป้าย AM/PM
      expect(find.text('AM'), findsNothing);
      expect(find.text('PM'), findsNothing);
    });
  });

  group('ลิงก์ประชุม', () {
    testWidgets('ลิงก์เปิดไม่ได้ เตือนแต่ยังบันทึกได้', (tester) async {
      await pump(tester);
      await tester.enterText(find.byType(TextField).first, 'พบลูกค้า');
      await tester.enterText(find.byType(TextField).last, 'ห้องประชุมชั้น 3');
      await tester.pump();

      expect(
        find.text('ลิงก์นี้เปิดไม่ได้ จะไม่มีปุ่มเข้าประชุม'),
        findsOneWidget,
      );

      await tester.tap(find.text('บันทึก'));
      expect(saved.single.meetingLink, 'ห้องประชุมชั้น 3');
    });

    testWidgets('ลิงก์ใช้ได้ไม่มีคำเตือน และล้างด้วยปุ่มได้', (tester) async {
      await pump(tester);
      await tester.enterText(find.byType(TextField).last, 'meet.google.com/a');
      await tester.pump();

      expect(find.textContaining('เปิดไม่ได้'), findsNothing);

      final clear = find.bySemanticsLabel('ล้างลิงก์ประชุม');
      await tester.ensureVisible(clear);
      await tester.tap(clear);
      await tester.pump();

      expect(find.text('meet.google.com/a'), findsNothing);
    });
  });

  group('จอแคบ', () {
    testWidgets('กว้าง 320 ตัวอักษร 1.3 เท่า ไม่ล้นทั้งออนไลน์และออนไซต์', (
      tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildLightTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: Scaffold(
            body: EventFormSheet(
              projects: [_project(name: 'ชื่อโปรเจกต์ยาวมาก' * 6)],
              defaultDate: _defaultDate,
              event: _event(),
              findConflict: (_) => Future<Event?>.value(),
              onSave: saved.add,
              onCancel: () {},
              onDelete: () {},
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull, reason: 'ออนไลน์');

      await tester.ensureVisible(find.text('ออนไซต์'));
      await tester.tap(find.text('ออนไซต์'));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'ออนไซต์');
    });
  });

  group('เวลาเดินทาง', () {
    testWidgets('ช่องเวลาเดินทางโผล่เฉพาะนัดออนไซต์ ค่าตั้งต้น 30 นาที', (
      tester,
    ) async {
      await pump(tester);

      expect(find.text('ล็อกเวลาเดินทาง'), findsNothing);

      await tester.ensureVisible(find.text('ออนไซต์'));
      await tester.tap(find.text('ออนไซต์'));
      await tester.pump();

      expect(find.text('ล็อกเวลาเดินทาง'), findsOneWidget);
      expect(find.text('นาทีก่อนนัด'), findsOneWidget);
      expect(find.text('30'), findsOneWidget);
    });

    testWidgets('พิมพ์เวลาเดินทางใหม่แล้วค่าที่บันทึกเปลี่ยนตาม', (
      tester,
    ) async {
      await pump(tester);
      await tester.enterText(find.byType(TextField).first, 'พบลูกค้า');
      await tester.pump();
      await tester.ensureVisible(find.text('ออนไซต์'));
      await tester.tap(find.text('ออนไซต์'));
      await tester.pump();

      await tester.enterText(find.byType(TextField).last, '45');
      await tester.pump();
      await tester.ensureVisible(find.text('บันทึก'));
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(saved.single.travelMinutes, 45);
    });

    testWidgets('พิมพ์ค่าติดลบหรือตัวอักษรไม่ได้ แป้นรับแต่ตัวเลข', (
      tester,
    ) async {
      await pump(tester);
      await tester.enterText(find.byType(TextField).first, 'พบลูกค้า');
      await tester.pump();
      await tester.ensureVisible(find.text('ออนไซต์'));
      await tester.tap(find.text('ออนไซต์'));
      await tester.pump();

      await tester.enterText(find.byType(TextField).last, '-15');
      await tester.pump();
      await tester.ensureVisible(find.text('บันทึก'));
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      // เครื่องหมายลบถูกกรองทิ้ง เหลือแต่ 15 — ชั้น domain กันซ้ำอีกชั้น
      expect(saved.single.travelMinutes, 15);
    });

    testWidgets('ลบจนช่องว่างแล้วบันทึก ได้ศูนย์นาที ไม่ใช่พัง', (
      tester,
    ) async {
      await pump(tester);
      await tester.enterText(find.byType(TextField).first, 'พบลูกค้า');
      await tester.pump();
      await tester.ensureVisible(find.text('ออนไซต์'));
      await tester.tap(find.text('ออนไซต์'));
      await tester.pump();

      await tester.enterText(find.byType(TextField).last, '');
      await tester.pump();
      await tester.ensureVisible(find.text('บันทึก'));
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(saved.single.travelMinutes, 0);
    });

    testWidgets('แก้นัดออนไซต์เดิม ช่องเติมค่าเดิมไม่ใช่ 30', (tester) async {
      await pump(
        tester,
        event: _event(kind: EventKind.onsite).copyWith(travelMinutes: 60),
      );

      expect(find.text('60'), findsOneWidget);
    });

    testWidgets('ปุ่มเวลาเดินทางเติมช่อง และบอกเวลาที่ต้องออกเดินทาง', (
      tester,
    ) async {
      await pump(tester);
      await tester.enterText(find.byType(TextField).first, 'พบลูกค้า');
      await tester.pump();
      await tester.ensureVisible(find.text('ออนไซต์'));
      await tester.tap(find.text('ออนไซต์'));
      await tester.pump();
      expect(find.text('ต้องออกเดินทาง 08:30'), findsOneWidget);

      final preset = find.bySemanticsLabel('เวลาเดินทาง 45 นาที');
      await tester.ensureVisible(preset);
      await tester.tap(preset);
      await tester.pump();

      expect(find.text('45'), findsOneWidget);
      expect(find.text('ต้องออกเดินทาง 08:15'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('ไม่เผื่อเวลาเดินทาง').first);
      await tester.pump();

      expect(find.text('0'), findsOneWidget);
      expect(find.text('ไม่เผื่อเวลาเดินทาง'), findsOneWidget);

      await tester.ensureVisible(find.text('บันทึก'));
      await tester.tap(find.text('บันทึก'));
      await tester.pump();
      expect(saved.single.travelMinutes, 0);
    });
  });

  group('เตือนนัดชน', () {
    testWidgets('เวลาว่าง บันทึกไปเลยไม่ต้องถาม', (tester) async {
      await pump(tester);
      await tester.enterText(find.byType(TextField).first, 'พบลูกค้า');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(asked, hasLength(1), reason: 'ต้องถามก่อนบันทึกทุกครั้ง');
      expect(saved, hasLength(1));
      expect(find.text('บันทึกซ้อน'), findsNothing);
    });

    testWidgets('เวลาชน ขึ้นกล่องยืนยันพร้อมชื่อนัดที่ชน และยังไม่บันทึก', (
      tester,
    ) async {
      await pump(tester, conflict: _event(title: 'ประชุมทีม'));
      await tester.enterText(find.byType(TextField).first, 'พบลูกค้า');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pumpAndSettle();

      expect(find.text('ชนกับ "ประชุมทีม"'), findsOneWidget);
      expect(
        find.text('เวลานี้ทับกับนัดเดิม ต้องการบันทึกซ้อนหรือไม่?'),
        findsOneWidget,
      );
      expect(saved, isEmpty, reason: 'ยังไม่ยืนยัน ต้องยังไม่บันทึก');
      expect(
        find.text('บันทึก'),
        findsNothing,
        reason: 'ซ่อนแถบบันทึกไว้ ไม่ให้มีปุ่มแข่งกับ "บันทึกซ้อน"',
      );
    });

    testWidgets('กด "บันทึกซ้อน" แล้วบันทึกจริง — คำเตือนไม่บล็อก', (
      tester,
    ) async {
      await pump(tester, conflict: _event(title: 'ประชุมทีม'));
      await tester.enterText(find.byType(TextField).first, 'พบลูกค้า');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('บันทึกซ้อน'));
      await tester.pump();

      expect(saved.single.title, 'พบลูกค้า');
    });

    testWidgets('กดยกเลิกแล้วกลับไปแก้เวลาต่อได้ ฟอร์มไม่ปิด', (tester) async {
      await pump(tester, conflict: _event(title: 'ประชุมทีม'));
      await tester.enterText(find.byType(TextField).first, 'พบลูกค้า');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('ยกเลิก'));
      await tester.pumpAndSettle();

      expect(find.text('ชนกับ "ประชุมทีม"'), findsNothing);
      expect(saved, isEmpty);
      // ฟอร์มยังอยู่ครบ พร้อมให้แก้เวลาแล้วลองใหม่
      expect(find.text('พบลูกค้า'), findsOneWidget);
      expect(find.text('บันทึก'), findsOneWidget);
    });

    testWidgets('กดบันทึกรัว ๆ สองครั้ง ต้องได้นัดใบเดียว', (tester) async {
      // การตรวจนัดชนต้องอ่านฐานข้อมูลก่อน ระหว่างนั้นปุ่มยังกดได้ ถ้าไม่กันไว้
      // จะได้นัดสองใบและ Navigator ถูก pop สองที
      final gate = Completer<Event?>();
      await pump(tester, gate: gate);
      await tester.enterText(find.byType(TextField).first, 'พบลูกค้า');
      await tester.pump();

      // สองครั้งนี้เกิดระหว่างที่คำตอบยังไม่มา = สถานการณ์จริงตอนกดรัว ๆ
      await tester.tap(find.text('บันทึก'));
      await tester.tap(find.text('บันทึก'));
      gate.complete(null);
      await tester.pumpAndSettle();

      expect(saved, hasLength(1));
      expect(asked, hasLength(1), reason: 'ถามครั้งเดียวพอ');
    });

    testWidgets('ค่าที่ส่งไปถามคือค่าที่กรอกอยู่จริง รวมเวลาเดินทาง', (
      tester,
    ) async {
      await pump(tester);
      await tester.enterText(find.byType(TextField).first, 'พบลูกค้า');
      await tester.pump();
      await tester.ensureVisible(find.text('ออนไซต์'));
      await tester.tap(find.text('ออนไซต์'));
      await tester.pump();
      await tester.enterText(find.byType(TextField).last, '45');
      await tester.pump();
      await tester.ensureVisible(find.text('บันทึก'));
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(asked.single.kind, EventKind.onsite);
      expect(asked.single.travelMinutes, 45);
      expect(asked.single.date, _defaultDate);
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

      // เลื่อนเวลาจบไปก่อนเวลาเริ่มผ่าน picker ของ Material — เข้าโหมดพิมพ์
      // ก่อน เพราะการลากหน้าปัดนาฬิกาในเทสต์ให้ค่าที่เดาไม่ได้
      await tester.tap(find.bySemanticsLabel('เลือกเวลา ปัจจุบันคือ 10:00'));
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
        '8',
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

  group('กล่องยืนยันนัดชนไม่ข้ามกติกาของฟอร์ม', () {
    testWidgets('ลบชื่อระหว่างกล่องยืนยันเปิดอยู่ ต้องบันทึกซ้อนไม่ได้', (
      tester,
    ) async {
      await pump(tester, conflict: _event(title: 'ประชุมทีม'));
      await tester.enterText(find.byType(TextField).first, 'พบลูกค้า');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, '   ');
      await tester.pump();
      await tester.tap(find.text('บันทึกซ้อน'));
      await tester.pump();

      expect(saved, isEmpty);
      expect(find.text('ใส่ชื่อนัดหมายก่อนบันทึก'), findsOneWidget);
      expect(find.text('บันทึกซ้อน'), findsNothing);
    });
  });
}
