import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/app_time_picker.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/presentation/widgets/event_time_sheet.dart';
import 'package:chronoshifts/features/time/presentation/widgets/schedule_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/time_picker_helpers.dart';

final _date = DateTime(2026, 12, 4);
final _utc = DateTime.utc(2026, 12);

Duration _at(int hour, [int minute = 0]) =>
    Duration(hours: hour, minutes: minute);

Event _event(
  String title, {
  required Duration start,
  required Duration end,
  EventKind kind = EventKind.online,
  int travelMinutes = 30,
  DateTime? date,
}) => Event(
  id: title,
  title: title,
  date: date ?? _date,
  start: start,
  end: end,
  kind: kind,
  travelMinutes: travelMinutes,
  createdAt: _utc,
  updatedAt: _utc,
);

/// เปิดตัวเลือกด้วยปุ่มจริง คืนรายการผล (`null` = ปิดไปเฉย ๆ)
Future<List<TimeRange?>> _open(
  WidgetTester tester, {
  Duration start = const Duration(hours: 9),
  Duration end = const Duration(hours: 10),
  TimeRangeField field = TimeRangeField.start,
  EventKind kind = EventKind.online,
  int travelMinutes = 30,
  List<Event> others = const [],
}) async {
  tester.view
    ..physicalSize = const Size(390, 1200)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final results = <TimeRange?>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: buildDarkTheme(),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async => results.add(
              await showEventTimeSheet(
                context,
                value: (start: start, end: end),
                field: field,
                kind: kind,
                travelMinutes: travelMinutes,
                day: DayEvents(
                  date: _date,
                  others: others,
                  projects: const <Project>[],
                ),
              ),
            ),
            child: const Text('เปิด'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('เปิด'));
  await tester.pumpAndSettle();
  return results;
}

Finder _confirm(String label) =>
    find.descendant(of: find.byType(SheetSaveBar), matching: find.text(label));

void main() {
  setUpAll(() async {
    await initializeDateFormatting('th');
  });

  testWidgets('เปิดที่ช่องเวลาเริ่ม หัวข้อ ความยาว และปุ่มยืนยันบอกช่วง', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _open(tester);

    expect(find.text('เวลาของนัด'), findsOneWidget);
    expect(find.text('1 ชม.'), findsWidgets);
    expect(_confirm('ใช้ 09:00–10:00'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('เวลาเริ่ม 09:00')),
      isSemantics(isSelected: true),
    );
    expect(wheelValue(tester, 'ชั่วโมง'), '09');
    handle.dispose();
  });

  testWidgets('เลื่อนเวลาเริ่มแล้วคงความยาวเดิม ยืนยันแล้วได้ช่วงใหม่', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final results = await _open(tester);

    await stepWheel(tester, 'ชั่วโมง', 2);

    expect(find.bySemanticsLabel('เวลาเริ่ม 11:00'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^เวลาจบ.* 12:00$')), findsOneWidget);
    await tester.tap(_confirm('ใช้ 11:00–12:00'));
    await tester.pumpAndSettle();

    expect(results.single, (start: _at(11), end: _at(12)));
    handle.dispose();
  });

  testWidgets('เลื่อนเวลาเริ่มจนชนสิ้นวัน เวลาจบหยุดที่ 23:59', (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester, start: _at(22), end: _at(23, 30));

    await stepWheel(tester, 'ชั่วโมง', 1);

    expect(find.bySemanticsLabel('เวลาเริ่ม 23:00'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^เวลาจบ.* 23:59$')), findsOneWidget);
    handle.dispose();
  });

  testWidgets('แตะช่องเวลาจบแล้ววงล้อตั้งเวลาจบ', (tester) async {
    final handle = tester.ensureSemantics();
    final results = await _open(tester);

    await tester.tap(find.bySemanticsLabel(RegExp('^เวลาจบ')));
    await tester.pumpAndSettle();
    expect(wheelValue(tester, 'ชั่วโมง'), '10');

    await stepWheel(tester, 'นาที', 6);
    await tester.tap(_confirm('ใช้ 09:00–10:30'));
    await tester.pumpAndSettle();

    expect(results.single, (start: _at(9), end: _at(10, 30)));
    handle.dispose();
  });

  testWidgets('เปิดจากช่องเวลาจบ วงล้อตั้งเวลาจบตั้งแต่แรก', (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester, field: TimeRangeField.end);

    expect(
      tester.getSemantics(find.bySemanticsLabel(RegExp('^เวลาจบ'))),
      isSemantics(isSelected: true),
    );
    expect(wheelValue(tester, 'ชั่วโมง'), '10');
    handle.dispose();
  });

  testWidgets('เวลาจบก่อนเวลาเริ่ม เตือนและยืนยันไม่ได้', (tester) async {
    final handle = tester.ensureSemantics();
    final results = await _open(tester, field: TimeRangeField.end);

    await stepWheel(tester, 'ชั่วโมง', -2);

    expect(find.text('เวลาจบต้องไม่มาก่อนเวลาเริ่ม'), findsOneWidget);
    await tester.tap(_confirm('ใช้เวลานี้'));
    await tester.pumpAndSettle();
    expect(results, isEmpty, reason: 'ตัวเลือกยังเปิดอยู่');

    // ปุ่มความยาวแก้ให้ถูกได้ทันที
    await tester.tap(find.bySemanticsLabel('ระยะเวลา 30 นาที'));
    await tester.pumpAndSettle();
    expect(find.text('เวลาจบต้องไม่มาก่อนเวลาเริ่ม'), findsNothing);
    expect(_confirm('ใช้ 09:00–09:30'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('ปุ่มความยาวตั้งเวลาจบจากเวลาเริ่ม และบอกปุ่มที่ตรงอยู่', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _open(tester);

    expect(
      tester.getSemantics(find.bySemanticsLabel('ระยะเวลา 1 ชม.')),
      isSemantics(isSelected: true),
    );
    await tester.tap(find.bySemanticsLabel('ระยะเวลา 1.5 ชม.'));
    await tester.pumpAndSettle();

    expect(_confirm('ใช้ 09:00–10:30'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('ระยะเวลา 1.5 ชม.')),
      isSemantics(isSelected: true),
    );
    handle.dispose();
  });

  testWidgets('ปุ่มความยาวที่จะข้ามเที่ยงคืนกดไม่ได้', (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester, start: _at(23), end: _at(23, 15));

    for (final (label, enabled) in [
      ('30 นาที', true),
      ('1 ชม.', false),
      ('1.5 ชม.', false),
      ('2 ชม.', false),
    ]) {
      expect(
        tester.getSemantics(find.bySemanticsLabel('ระยะเวลา $label')),
        isSemantics(isEnabled: enabled),
        reason: label,
      );
    }
    await tester.tap(find.bySemanticsLabel('ระยะเวลา 2 ชม.'));
    await tester.pumpAndSettle();
    expect(_confirm('ใช้ 23:00–23:15'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('นาทีเดิมที่ไม่ลงทีละ 5 คงไว้ทั้งสองช่อง', (tester) async {
    final handle = tester.ensureSemantics();
    final results = await _open(tester, start: _at(9, 7), end: _at(10, 22));

    expect(wheelValue(tester, 'นาที'), '07');
    await tester.tap(find.bySemanticsLabel(RegExp('^เวลาจบ')));
    await tester.pumpAndSettle();
    expect(wheelValue(tester, 'นาที'), '22');

    await tester.tap(_confirm('ใช้ 09:07–10:22'));
    await tester.pumpAndSettle();
    expect(results.single, (start: _at(9, 7), end: _at(10, 22)));
    handle.dispose();
  });

  testWidgets('ปุ่มปิดคืน null', (tester) async {
    final results = await _open(tester);

    await tester.tap(find.bySemanticsLabel('ปิด'));
    await tester.pumpAndSettle();

    expect(results, [null]);
  });

  group('ตารางของวัน', () {
    testWidgets('หัวข้อบอกวัน ไม่ชนไม่มีข้อความเตือน', (tester) async {
      await _open(
        tester,
        others: [_event('ประชุมทีม', start: _at(13), end: _at(14))],
      );

      expect(find.text('ตารางวันศุกร์ 4 ธ.ค.'), findsOneWidget);
      expect(find.byType(ScheduleBar), findsOneWidget);
      expect(find.textContaining('ชนกับ'), findsNothing);
    });

    Finder hourLabel(String text) => find.descendant(
      of: find.byType(ScheduleBar),
      matching: find.text(text),
    );

    testWidgets('วาด 08:00–16:00 เป็นอย่างน้อย ถึงนัดจะอยู่ช่วงสั้น ๆ', (
      tester,
    ) async {
      await _open(
        tester,
        others: [_event('ประชุมทีม', start: _at(13), end: _at(14))],
      );

      expect(hourLabel('08:00'), findsOneWidget);
      expect(hourLabel('16:00'), findsOneWidget);
    });

    testWidgets('ขยายให้ครอบนัดที่ดึกกว่า จนถึง 24:00 ไม่ใช่ 00:00', (
      tester,
    ) async {
      await _open(
        tester,
        others: [_event('ดูหนังรอบดึก', start: _at(22), end: _at(23, 30))],
      );

      expect(hourLabel('08:00'), findsOneWidget);
      expect(hourLabel('24:00'), findsOneWidget);
      expect(hourLabel('00:00'), findsNothing);
    });

    testWidgets('ทับกันบอกชื่อนัดและนาทีที่ทับ', (tester) async {
      await _open(
        tester,
        others: [
          _event('พบลูกค้าที่สยามพารากอน', start: _at(9, 30), end: _at(11)),
        ],
      );

      expect(
        find.text('ชนกับ “พบลูกค้าที่สยามพารากอน” 30 นาที'),
        findsOneWidget,
      );
    });

    testWidgets('ต่อกันพอดีไม่ชน', (tester) async {
      await _open(
        tester,
        others: [_event('ประชุมทีม', start: _at(10), end: _at(11))],
      );

      expect(find.textContaining('ชนกับ'), findsNothing);
    });

    testWidgets('ชนเพราะเวลาเดินทางของนัดเดิมเท่านั้น', (tester) async {
      await _open(
        tester,
        others: [
          _event(
            'ไปหาหมอ',
            start: _at(10, 15),
            end: _at(11),
            kind: EventKind.onsite,
          ),
        ],
      );

      // 09:45–10:15 เป็นเวลาเดินทาง ทับกับ 09:00–10:00 อยู่ 15 นาที
      expect(
        find.text('ชนกับ “ไปหาหมอ” 15 นาที รวมเวลาเดินทาง'),
        findsOneWidget,
      );
    });

    testWidgets('ชนเพราะเวลาเดินทางของนัดนี้เท่านั้น', (tester) async {
      await _open(
        tester,
        kind: EventKind.onsite,
        others: [_event('ประชุมเช้า', start: _at(8), end: _at(8, 45))],
      );

      expect(
        find.text('ชนกับ “ประชุมเช้า” 15 นาที รวมเวลาเดินทาง'),
        findsOneWidget,
      );
    });

    testWidgets('เลื่อนเวลาออกจากช่วงที่ชน ข้อความหายทันที', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(
        tester,
        others: [_event('ประชุมทีม', start: _at(9), end: _at(10))],
      );
      expect(find.text('ชนกับ “ประชุมทีม” 60 นาที'), findsOneWidget);

      await stepWheel(tester, 'ชั่วโมง', 1);

      expect(find.textContaining('ชนกับ'), findsNothing);
      handle.dispose();
    });
  });
}
