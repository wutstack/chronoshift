import 'dart:async';

import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/presentation/widgets/event_form_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/date_picker_helpers.dart';
import '../../../helpers/time_picker_helpers.dart';

final _defaultDate = DateTime(2026, 8, 26);
final _utc = DateTime.utc(2026, 8, 23);

Duration _at(int hour, [int minute = 0]) =>
    Duration(hours: hour, minutes: minute);

Project _project({String id = 'p1', String name = 'รีแบรนด์เว็บไซต์'}) =>
    Project(
      id: id,
      name: name,
      color: 'purple',
      createdAt: _utc,
      updatedAt: _utc,
    );

Event _event({
  String id = 'e1',
  String title = 'สแตนด์อัพทีม',
  String? projectId = 'p1',
  EventKind kind = EventKind.online,
  String meetingLink = 'https://meet.example.com/a',
  DateTime? date,
  Duration start = const Duration(hours: 14),
  Duration end = const Duration(hours: 15),
  int travelMinutes = 30,
}) => Event(
  id: id,
  title: title,
  projectId: projectId,
  date: date ?? DateTime(2026, 8, 20),
  start: start,
  end: end,
  kind: kind,
  meetingLink: meetingLink,
  travelMinutes: travelMinutes,
  createdAt: _utc,
  updatedAt: _utc,
);

/// นัดอื่นในวันตั้งต้นของฟอร์ม
Event _other(
  String title, {
  required Duration start,
  required Duration end,
  EventKind kind = EventKind.online,
  DateTime? date,
}) => _event(
  id: title,
  title: title,
  date: date ?? _defaultDate,
  start: start,
  end: end,
  kind: kind,
);

/// ชิปหรือปุ่มที่ screen reader อ่านชื่อนี้
Finder _node(String label) => find.bySemanticsLabel(label);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('th');
  });

  late List<EventDraft> saved;
  late List<DateTime> watched;

  setUp(() {
    saved = [];
    watched = [];
  });

  Future<void> pump(
    WidgetTester tester, {
    List<Project> projects = const [],
    Event? event,
    VoidCallback? onDelete,
    VoidCallback? onCancel,

    /// นัดทั้งหมดในฐานข้อมูล ฟอร์มได้เฉพาะของวันที่ขอ
    List<Event> events = const [],
    bool disableAnimations = false,
    Size size = const Size(400, 1400),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(),
        locale: const Locale('th'),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('th')],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: disableAnimations),
          child: child!,
        ),
        home: Scaffold(
          body: EventFormSheet(
            projects: projects,
            defaultDate: _defaultDate,
            event: event,
            watchDay: (date) {
              watched.add(date);
              return Stream.value([
                for (final e in events)
                  if (dateOnly(e.date) == dateOnly(date)) e,
              ]);
            },
            onSave: saved.add,
            onDelete: onDelete,
            onCancel: onCancel,
          ),
        ),
      ),
    );
    // นัดของวันมาทาง stream หลังเฟรมแรก
    await tester.pump();
  }

  Future<void> typeTitle(WidgetTester tester, String title) async {
    await tester.enterText(find.byType(TextField).first, title);
    await tester.pump();
  }

  Future<void> chooseOnsite(WidgetTester tester) async {
    await tester.ensureVisible(find.text('ออนไซต์'));
    await tester.tap(find.text('ออนไซต์'));
    await tester.pump();
  }

  group('นัดใหม่', () {
    testWidgets('ค่าตั้งต้น: วันที่ที่เปิดอยู่ 09:00–10:00 และออนไลน์', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester, projects: [_project()]);

      expect(find.text('นัดหมายใหม่'), findsOneWidget);
      expect(find.text('26 ส.ค. 2569'), findsOneWidget);
      expect(_node('เวลาเริ่ม 09:00'), findsOneWidget);
      expect(_node('เวลาจบ 10:00'), findsOneWidget);
      expect(find.text('ระยะเวลา 1 ชม.'), findsOneWidget);
      expect(
        tester.getSemantics(_node('ออนไลน์')),
        isSemantics(isSelected: true),
      );
      // ประเภทออนไลน์ถูกเลือกไว้ จึงมีช่องลิงก์ประชุมโผล่มาด้วย
      expect(find.text('ลิงก์ประชุม'), findsOneWidget);
      handle.dispose();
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

      await typeTitle(tester, 'พบลูกค้า');
      await tester.tap(find.text('บันทึก'));

      expect(saved.single.projectId, 'p1');
    });

    testWidgets('ยังไม่มีโปรเจกต์เลย ก็ยังบันทึกได้โดยไม่มีโปรเจกต์', (
      tester,
    ) async {
      await pump(tester);

      // ไม่มีตัวเลือกให้เลือก หัวข้อว่าง ๆ ก็ไม่ต้องขึ้นให้ผู้ใช้งง
      expect(find.text('โปรเจกต์'), findsNothing);

      await typeTitle(tester, 'ไปหาหมอ');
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

      await typeTitle(tester, '   ');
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

      await typeTitle(tester, 'พบลูกค้า');
      await tester.tap(find.text('ใบสอง'));
      await tester.pump();
      await tester.tap(find.text('บันทึก'));

      expect(saved.single.projectId, 'p2');
    });

    testWidgets('เลือกกล่องเข้าแล้วบันทึกนัดโดยไม่มีโปรเจกต์', (tester) async {
      await pump(tester, projects: [_project(name: 'ใบแรก')]);

      await typeTitle(tester, 'ไปหาหมอ');
      await tester.tap(find.text('กล่องเข้า'));
      await tester.pump();
      await tester.tap(find.text('บันทึก'));

      expect(saved.single.projectId, isNull);
    });

    testWidgets('เปลี่ยนวันที่ของนัดได้', (tester) async {
      await pump(tester);
      await typeTitle(tester, 'พบลูกค้า');

      await tester.tap(
        find.bySemanticsLabel('เลือกวันที่ ปัจจุบันคือ 26 ส.ค. 2569'),
      );
      await tester.pumpAndSettle();
      expect(find.text('วันที่ของนัด'), findsOneWidget);
      await pickDayAndConfirm(tester, '28');

      expect(find.text('28 ส.ค. 2569'), findsOneWidget);

      await tester.tap(find.text('บันทึก'));
      expect(saved.single.date, DateTime(2026, 8, 28));
    });

    testWidgets('แตะช่องเวลาแล้วเลือกเวลาในตัวเลือกเวลา ค่าที่บันทึกตาม', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester);
      await typeTitle(tester, 'พบลูกค้า');

      await tester.tap(_node('เวลาจบ 10:00'));
      await tester.pumpAndSettle();
      expect(find.text('เวลาของนัด'), findsOneWidget);
      await stepWheel(tester, 'ชั่วโมง', 1);
      await tester.tap(find.text('ใช้ 09:00–11:00'));
      await tester.pumpAndSettle();

      expect(_node('เวลาจบ 11:00'), findsOneWidget);
      expect(find.text('ระยะเวลา 2 ชม.'), findsOneWidget);
      await tester.tap(find.text('บันทึก'));
      expect(saved.single.start, _at(9));
      expect(saved.single.end, _at(11));
      handle.dispose();
    });

    testWidgets('ปิดตัวเลือกเวลาโดยไม่ยืนยัน เวลาไม่เปลี่ยน', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester);

      await tester.tap(_node('เวลาเริ่ม 09:00'));
      await tester.pumpAndSettle();
      await stepWheel(tester, 'ชั่วโมง', 3);
      await tester.tap(find.bySemanticsLabel('ปิด').last);
      await tester.pumpAndSettle();

      expect(_node('เวลาเริ่ม 09:00'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('ไม่มีปุ่มลบตอนสร้างใหม่', (tester) async {
      await pump(tester);

      expect(find.bySemanticsLabel('ลบ'), findsNothing);
    });
  });

  group('ประเภทของนัด', () {
    testWidgets('เลือกออนไซต์แล้วช่องลิงก์ประชุมหายไป', (tester) async {
      await pump(tester);

      await chooseOnsite(tester);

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
      await chooseOnsite(tester);
      await tester.tap(find.text('บันทึก'));

      expect(saved.single.kind, EventKind.onsite);
      expect(saved.single.meetingLink, 'https://meet.example.com/a');
    });
  });

  group('แก้ไขนัด', () {
    testWidgets('เติมค่าเดิมของนัด ไม่ใช่ค่าตั้งต้นของนัดใหม่', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, projects: [_project()], event: _event());

      expect(find.text('แก้ไขนัดหมาย'), findsOneWidget);
      expect(find.text('สแตนด์อัพทีม'), findsOneWidget);
      expect(find.text('20 ส.ค. 2569'), findsOneWidget);
      expect(_node('เวลาเริ่ม 14:00'), findsOneWidget);
      expect(_node('เวลาจบ 15:00'), findsOneWidget);
      handle.dispose();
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

      await typeTitle(tester, 'ที่' * 67);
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

    testWidgets('ปุ่มปิดบนหัวเรียก onCancel และไม่บันทึก', (tester) async {
      var cancelled = 0;
      await pump(tester, onCancel: () => cancelled++);
      await typeTitle(tester, 'พบลูกค้า');

      await tester.tap(find.bySemanticsLabel('ปิด'));
      await tester.pump();

      expect(cancelled, 1);
      expect(saved, isEmpty);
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
    testWidgets(
      'กว้าง 320 ตัวอักษร 1.3 เท่า ไม่ล้นทั้งออนไลน์ ออนไซต์ และตอนชน',
      (tester) async {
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
                watchDay: (_) => Stream.value([
                  _other('ชื่อนัดที่ชนยาวมาก' * 8, start: _at(9), end: _at(18)),
                ]),
                onSave: saved.add,
                onCancel: () {},
                onDelete: () {},
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'ออนไลน์');

        await chooseOnsite(tester);
        expect(tester.takeException(), isNull, reason: 'ออนไซต์');
      },
    );
  });

  group('เวลาเดินทาง', () {
    testWidgets('ช่องเวลาเดินทางโผล่เฉพาะนัดออนไซต์ ค่าตั้งต้น 30 นาที', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester);

      expect(find.text('ล็อกเวลาเดินทาง'), findsNothing);

      await chooseOnsite(tester);

      expect(find.text('ล็อกเวลาเดินทาง'), findsOneWidget);
      expect(find.text('นาทีก่อนนัด'), findsOneWidget);
      expect(
        tester.getSemantics(_node('เวลาเดินทาง 30 นาที')),
        isSemantics(isSelected: true),
      );
      expect(find.text('ต้องออกเดินทาง 08:30'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('พิมพ์เวลาเดินทางเองได้ ค่าที่บันทึกและเวลาออกเดินทางตาม', (
      tester,
    ) async {
      await pump(tester);
      await typeTitle(tester, 'พบลูกค้า');
      await chooseOnsite(tester);

      await tester.enterText(find.byType(TextField).last, '50');
      await tester.pump();
      expect(find.text('ต้องออกเดินทาง 08:10'), findsOneWidget);

      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(saved.single.travelMinutes, 50);
    });

    testWidgets('พิมพ์ค่าติดลบหรือตัวอักษรไม่ได้ แป้นรับแต่ตัวเลข', (
      tester,
    ) async {
      await pump(tester);
      await typeTitle(tester, 'พบลูกค้า');
      await chooseOnsite(tester);

      await tester.enterText(find.byType(TextField).last, '-15');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      // เครื่องหมายลบถูกกรองทิ้ง เหลือแต่ 15 — ชั้น domain กันซ้ำอีกชั้น
      expect(saved.single.travelMinutes, 15);
    });

    testWidgets('ลบจนช่องว่างแล้วบันทึก ได้ศูนย์นาที ไม่ใช่พัง', (
      tester,
    ) async {
      await pump(tester);
      await typeTitle(tester, 'พบลูกค้า');
      await chooseOnsite(tester);

      await tester.enterText(find.byType(TextField).last, '');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(saved.single.travelMinutes, 0);
    });

    testWidgets('แก้นัดออนไซต์เดิม ช่องเติมค่าเดิมไม่ใช่ 30', (tester) async {
      await pump(
        tester,
        event: _event(kind: EventKind.onsite, travelMinutes: 60),
      );

      expect(find.text('60'), findsWidgets);
      expect(find.text('ต้องออกเดินทาง 13:00'), findsOneWidget);
    });

    testWidgets('ปุ่มเวลาเดินทางเติมช่อง และบอกเวลาที่ต้องออกเดินทาง', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester);
      await typeTitle(tester, 'พบลูกค้า');
      await chooseOnsite(tester);

      final preset = _node('เวลาเดินทาง 45 นาที');
      await tester.ensureVisible(preset);
      await tester.tap(preset);
      await tester.pump();

      expect(tester.getSemantics(preset), isSemantics(isSelected: true));
      expect(find.text('ต้องออกเดินทาง 08:15'), findsOneWidget);

      await tester.tap(_node('ไม่เผื่อเวลาเดินทาง').first);
      await tester.pump();

      expect(find.text('ไม่เผื่อเวลาเดินทาง'), findsOneWidget);
      await tester.tap(find.text('บันทึก'));
      await tester.pump();
      expect(saved.single.travelMinutes, 0);
      handle.dispose();
    });
  });

  group('เตือนนัดชนในฟอร์ม', () {
    testWidgets('ฟอร์มฟังนัดของวันในฟอร์ม เปลี่ยนวันแล้วฟังวันใหม่', (
      tester,
    ) async {
      await pump(tester);
      expect(watched, [_defaultDate]);

      await tester.tap(
        find.bySemanticsLabel('เลือกวันที่ ปัจจุบันคือ 26 ส.ค. 2569'),
      );
      await tester.pumpAndSettle();
      await pickDayAndConfirm(tester, '28');

      expect(watched.last, DateTime(2026, 8, 28));
    });

    testWidgets('เวลาว่าง ไม่มีคำเตือน กดบันทึกแล้วบันทึกเลย', (tester) async {
      await pump(
        tester,
        events: [_other('ประชุมบ่าย', start: _at(13), end: _at(14))],
      );
      await typeTitle(tester, 'พบลูกค้า');

      expect(find.text('เวลานี้ทับกับนัดเดิม'), findsNothing);
      expect(find.text('บันทึกซ้อน'), findsNothing);
      await tester.tap(find.text('บันทึก'));

      expect(saved, hasLength(1));
    });

    testWidgets('เวลาชน เตือนทันทีโดยไม่ต้องกดบันทึก พร้อมชื่อ เวลา และนาที', (
      tester,
    ) async {
      await pump(
        tester,
        events: [
          _other('พบลูกค้าที่สยามพารากอน', start: _at(8, 30), end: _at(9, 30)),
        ],
      );

      expect(find.text('เวลานี้ทับกับนัดเดิม'), findsOneWidget);
      expect(
        find.text('ชนกับ “พบลูกค้าที่สยามพารากอน” 08:30–09:30 ทับกัน 30 นาที'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
      expect(find.text('นัดเดิม'), findsOneWidget);
      expect(find.text('นัดนี้'), findsOneWidget);
      // ปุ่มล่างเปลี่ยน ไม่มีกล่องยืนยันเด้ง และไม่มีปุ่มบันทึกแข่ง
      expect(find.text('ปรับเวลา'), findsOneWidget);
      expect(find.text('บันทึกซ้อน'), findsOneWidget);
      expect(find.text('บันทึก'), findsNothing);
      expect(saved, isEmpty);
    });

    testWidgets('screen reader ได้ยินคำเตือนทันทีที่ขึ้น', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(
        tester,
        events: [_other('ประชุมทีม', start: _at(9), end: _at(10))],
      );

      final warning = find.bySemanticsLabel(RegExp('เวลานี้ทับกับนัดเดิม'));
      expect(tester.getSemantics(warning), isSemantics(isLiveRegion: true));
      handle.dispose();
    });

    testWidgets('กด "บันทึกซ้อน" แล้วบันทึกจริง — คำเตือนไม่บล็อก', (
      tester,
    ) async {
      await pump(
        tester,
        events: [_other('ประชุมทีม', start: _at(9), end: _at(10))],
      );
      await typeTitle(tester, 'พบลูกค้า');

      await tester.tap(find.text('บันทึกซ้อน'));

      expect(saved.single.title, 'พบลูกค้า');
      expect(saved.single.start, _at(9));
    });

    testWidgets('"ปรับเวลา" เปิดตัวเลือกเวลา เลือกเวลาว่างแล้วกลับเป็นบันทึก', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(
        tester,
        events: [_other('ประชุมทีม', start: _at(9), end: _at(10))],
      );
      await typeTitle(tester, 'พบลูกค้า');

      await tester.tap(find.text('ปรับเวลา'));
      await tester.pumpAndSettle();
      expect(find.text('เวลาของนัด'), findsOneWidget);
      expect(find.text('ชนกับ “ประชุมทีม” 60 นาที'), findsOneWidget);

      await stepWheel(tester, 'ชั่วโมง', 1);
      await tester.tap(find.text('ใช้ 10:00–11:00'));
      await tester.pumpAndSettle();

      expect(find.text('เวลานี้ทับกับนัดเดิม'), findsNothing);
      await tester.tap(find.text('บันทึก'));
      expect(saved.single.start, _at(10));
      handle.dispose();
    });

    testWidgets('ต่อกันพอดีไม่ถือว่าชน', (tester) async {
      await pump(
        tester,
        events: [_other('ประชุมทีม', start: _at(10), end: _at(11))],
      );

      expect(find.text('เวลานี้ทับกับนัดเดิม'), findsNothing);
      expect(find.text('บันทึก'), findsOneWidget);
    });

    testWidgets('ชนเพราะเวลาเดินทางเท่านั้น เตือนทันทีที่เลือกออนไซต์', (
      tester,
    ) async {
      await pump(
        tester,
        events: [_other('ประชุมเช้า', start: _at(8), end: _at(8, 45))],
      );
      expect(find.text('เวลานี้ทับกับนัดเดิม'), findsNothing);

      await chooseOnsite(tester);

      expect(
        find.text(
          'ชนกับ “ประชุมเช้า” 08:00–08:45 ทับกัน 15 นาที รวมเวลาเดินทาง',
        ),
        findsOneWidget,
      );

      final none = _node('ไม่เผื่อเวลาเดินทาง');
      await tester.ensureVisible(none.first);
      await tester.tap(none.first);
      await tester.pump();
      expect(find.text('เวลานี้ทับกับนัดเดิม'), findsNothing);
    });

    testWidgets('นัดคนละวันไม่ชน เปลี่ยนวันมาตรงกันแล้วจึงเตือน', (
      tester,
    ) async {
      await pump(
        tester,
        events: [
          _other(
            'นัดวันศุกร์',
            start: _at(9),
            end: _at(10),
            date: DateTime(2026, 8, 28),
          ),
        ],
      );
      expect(find.text('เวลานี้ทับกับนัดเดิม'), findsNothing);

      await tester.tap(
        find.bySemanticsLabel('เลือกวันที่ ปัจจุบันคือ 26 ส.ค. 2569'),
      );
      await tester.pumpAndSettle();
      await pickDayAndConfirm(tester, '28');

      expect(find.text('เวลานี้ทับกับนัดเดิม'), findsOneWidget);
    });

    testWidgets('แก้นัดเดิมไม่ถือว่าชนกับตัวเอง', (tester) async {
      final mine = _event(date: _defaultDate, start: _at(9), end: _at(10));
      await pump(tester, event: mine, events: [mine]);

      expect(find.text('เวลานี้ทับกับนัดเดิม'), findsNothing);
      expect(find.text('บันทึกการแก้ไข'), findsOneWidget);
    });

    testWidgets('แก้นัดที่ชนอยู่แล้ว เปิดมาก็เตือน และยังมีปุ่มลบ', (
      tester,
    ) async {
      final mine = _event(date: _defaultDate, start: _at(9), end: _at(10));
      await pump(
        tester,
        event: mine,
        onDelete: () {},
        events: [
          mine,
          _other('ประชุมทีม', start: _at(9, 30), end: _at(11)),
        ],
      );

      expect(find.text('เวลานี้ทับกับนัดเดิม'), findsOneWidget);
      expect(find.bySemanticsLabel('ลบ'), findsOneWidget);
      expect(find.text('บันทึกซ้อน'), findsOneWidget);
    });

    testWidgets('กดบันทึกรัว ๆ สองครั้ง ต้องได้นัดใบเดียว', (tester) async {
      await pump(tester);
      await typeTitle(tester, 'พบลูกค้า');

      await tester.tap(find.text('บันทึก'));
      await tester.tap(find.text('บันทึก'));

      expect(saved, hasLength(1));
    });

    testWidgets('ค่าที่บันทึกคือค่าที่กรอกอยู่จริง รวมเวลาเดินทาง', (
      tester,
    ) async {
      await pump(tester);
      await typeTitle(tester, 'พบลูกค้า');
      await chooseOnsite(tester);
      await tester.enterText(find.byType(TextField).last, '45');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));

      expect(saved.single.kind, EventKind.onsite);
      expect(saved.single.travelMinutes, 45);
      expect(saved.single.date, _defaultDate);
    });

    testWidgets('ลบชื่อระหว่างชนอยู่ บันทึกซ้อนไม่ได้และบอกว่าขาดอะไร', (
      tester,
    ) async {
      await pump(
        tester,
        events: [_other('ประชุมทีม', start: _at(9), end: _at(10))],
      );
      await typeTitle(tester, '   ');

      await tester.tap(find.text('บันทึกซ้อน'));
      await tester.pump();

      expect(saved, isEmpty);
      expect(find.text('ใส่ชื่อนัดหมายก่อนบันทึก'), findsOneWidget);
    });
  });

  group('กล่องเตือนสั่น', () {
    double shift(WidgetTester tester) => tester
        .widget<Transform>(
          find
              .ancestor(
                of: find.text('เวลานี้ทับกับนัดเดิม'),
                matching: find.byType(Transform),
              )
              .first,
        )
        .transform
        .getTranslation()
        .x;

    testWidgets('สั่นครั้งเดียวตอนเปลี่ยนจากไม่ชนเป็นชน ไม่สั่นซ้ำ', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      await pump(
        tester,
        events: [_other('ประชุมเช้า', start: _at(8), end: _at(8, 45))],
      );

      await chooseOnsite(tester);
      await tester.pump(const Duration(milliseconds: 64));

      // การแตะปุ่มออนไซต์สั่นแบบเลือก นับเฉพาะการสั่นเตือน
      List<String> warns() => [
        for (final haptic in haptics)
          if (haptic == 'HapticFeedbackType.mediumImpact') haptic,
      ];
      expect(shift(tester), isNot(0));
      expect(warns(), hasLength(1));

      await tester.pumpAndSettle();
      expect(shift(tester), 0);
      // วาดใหม่ระหว่างที่ยังชนอยู่ ต้องไม่สั่นอีก
      await typeTitle(tester, 'พบลูกค้า');
      await tester.pump(const Duration(milliseconds: 64));
      expect(shift(tester), 0);
      expect(warns(), hasLength(1));
    });

    testWidgets('เปิดฟอร์มที่ชนอยู่แล้วไม่สั่น', (tester) async {
      final haptics = recordHaptics(tester);
      await pump(
        tester,
        events: [_other('ประชุมทีม', start: _at(9), end: _at(10))],
      );
      await tester.pump(const Duration(milliseconds: 64));

      expect(find.text('เวลานี้ทับกับนัดเดิม'), findsOneWidget);
      expect(shift(tester), 0);
      expect(haptics, isEmpty);
    });

    testWidgets('ลดการเคลื่อนไหวแล้วไม่สั่นทั้งกล่องและเครื่อง', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      await pump(
        tester,
        disableAnimations: true,
        events: [_other('ประชุมเช้า', start: _at(8), end: _at(8, 45))],
      );

      await chooseOnsite(tester);
      await tester.pump(const Duration(milliseconds: 64));

      expect(find.text('เวลานี้ทับกับนัดเดิม'), findsOneWidget);
      expect(shift(tester), 0);
      expect(haptics, isEmpty);
    });

    testWidgets('ปิดฟอร์มระหว่างกล่องกำลังสั่น ไม่มี ticker หรือ error ค้าง', (
      tester,
    ) async {
      await pump(
        tester,
        events: [_other('ประชุมเช้า', start: _at(8), end: _at(8, 45))],
      );
      await chooseOnsite(tester);
      await tester.pump(motionShake * 0.4);
      expect(shift(tester), isNot(0));

      await tester.pumpWidget(const SizedBox.shrink());

      expect(tester.takeException(), isNull);
      expect(tester.binding.transientCallbackCount, 0);
    });
  });
}
