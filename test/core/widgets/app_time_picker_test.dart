import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/widgets/app_time_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/time_picker_helpers.dart';

Duration _at(int hour, [int minute = 0]) =>
    Duration(hours: hour, minutes: minute);

/// วงล้อที่ถือค่าเอง แบบที่ตัวเลือกเวลาใช้ คืนรายการค่าที่วงล้อแจ้งออกมา
Future<List<Duration>> _pumpWheel(
  WidgetTester tester, {
  required Duration value,
  bool disableAnimations = false,
  TextScaler textScaler = TextScaler.noScaling,
  ValueNotifier<Duration>? external,
}) async {
  final changes = <Duration>[];
  final notifier = external ?? ValueNotifier(value);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildDarkTheme(),
      home: MediaQuery(
        data: MediaQueryData(
          disableAnimations: disableAnimations,
          textScaler: textScaler,
        ),
        child: Scaffold(
          body: Center(
            child: ValueListenableBuilder(
              valueListenable: notifier,
              builder: (context, current, _) => TimeWheel(
                value: current,
                accent: timeAccent,
                onChanged: (next) {
                  changes.add(next);
                  notifier.value = next;
                },
              ),
            ),
          ),
        ),
      ),
    ),
  );
  return changes;
}

Future<void> _pumpTiles(
  WidgetTester tester, {
  required double width,
  required ValueChanged<TimeRangeField> onTap,
  TimeRangeField? active,
  TimeRangeField? warn,
  String? note,
}) => tester.pumpWidget(
  MaterialApp(
    theme: buildDarkTheme(),
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: width,
          child: TimeRangeTiles(
            start: _at(9),
            end: _at(10, 30),
            accent: timeAccent,
            active: active,
            warn: warn,
            note: note,
            onTap: onTap,
          ),
        ),
      ),
    ),
  ),
);

void main() {
  group('TimeWheel', () {
    testWidgets('screen reader อ่านชั่วโมงกับนาทีที่เลือกอยู่', (tester) async {
      final handle = tester.ensureSemantics();
      await _pumpWheel(tester, value: _at(9, 30));

      expect(wheelValue(tester, 'ชั่วโมง'), '09');
      expect(wheelValue(tester, 'นาที'), '30');
      handle.dispose();
    });

    testWidgets('เพิ่ม/ลดผ่าน screen reader แล้วแจ้งค่าใหม่', (tester) async {
      final handle = tester.ensureSemantics();
      final changes = await _pumpWheel(tester, value: _at(9, 30));

      await stepWheel(tester, 'ชั่วโมง', 2);
      await stepWheel(tester, 'นาที', -1);

      expect(changes.last, _at(11, 25));
      expect(wheelValue(tester, 'ชั่วโมง'), '11');
      expect(wheelValue(tester, 'นาที'), '25');
      handle.dispose();
    });

    testWidgets('สุดวงแล้วไม่มีให้เพิ่มหรือลดต่อ', (tester) async {
      final handle = tester.ensureSemantics();
      await _pumpWheel(tester, value: _at(23, 55));

      final hour = tester.getSemantics(wheel('ชั่วโมง')).getSemanticsData();
      final minute = tester.getSemantics(wheel('นาที')).getSemanticsData();
      expect(hour.hasAction(SemanticsAction.increase), isFalse);
      expect(hour.hasAction(SemanticsAction.decrease), isTrue);
      expect(minute.hasAction(SemanticsAction.increase), isFalse);
      handle.dispose();
    });

    testWidgets('นาทีเดิมที่ไม่ลงทีละ 5 อยู่ในวง ไม่ถูกปัดตอนเปิด', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final changes = await _pumpWheel(tester, value: _at(9, 7));

      expect(wheelValue(tester, 'นาที'), '07');
      expect(changes, isEmpty, reason: 'แค่เปิดดูต้องไม่เปลี่ยนเวลา');

      await stepWheel(tester, 'นาที', 1);
      expect(wheelValue(tester, 'นาที'), '10');
      await stepWheel(tester, 'นาที', -2);
      expect(wheelValue(tester, 'นาที'), '05', reason: '07 ยังอยู่ระหว่างทาง');
      await stepWheel(tester, 'นาที', 1);
      expect(changes.last, _at(9, 7));
      handle.dispose();
    });

    testWidgets('ค่าเปลี่ยนจากข้างนอก วงล้อหมุนไปหาค่านั้นโดยไม่แจ้งกลับ', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final external = ValueNotifier(_at(9));
      final changes = await _pumpWheel(
        tester,
        value: _at(9),
        external: external,
      );

      external.value = _at(14, 37);
      await tester.pumpAndSettle();

      expect(wheelValue(tester, 'ชั่วโมง'), '14');
      expect(wheelValue(tester, 'นาที'), '37');
      expect(changes, isEmpty);

      await stepWheel(tester, 'ชั่วโมง', 1);
      expect(changes.single, _at(15, 37));
      handle.dispose();
    });

    testWidgets('ลากวงล้อแล้วค่าเปลี่ยน สั่นครั้งเดียวตอนหยุดที่ค่าใหม่', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      final changes = await _pumpWheel(tester, value: _at(9));

      await tester.timedDrag(
        find.byType(ListWheelScrollView).first,
        const Offset(0, -100),
        const Duration(milliseconds: 600),
      );
      await tester.pumpAndSettle();

      expect(changes, isNotEmpty);
      expect(changes.last.inHours, greaterThan(9));
      expect(haptics, ['HapticFeedbackType.selectionClick']);
    });

    testWidgets('ลากกลับมาที่ค่าเดิมไม่สั่น', (tester) async {
      final haptics = recordHaptics(tester);
      await _pumpWheel(tester, value: _at(9));
      final hours = find.byType(ListWheelScrollView).first;

      final gesture = await tester.startGesture(tester.getCenter(hours));
      await gesture.moveBy(const Offset(0, -30));
      await gesture.moveBy(const Offset(0, -30));
      await gesture.moveBy(const Offset(0, 60));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(haptics, isEmpty);
    });

    testWidgets('ลดการเคลื่อนไหวแล้วไม่สั่น', (tester) async {
      final haptics = recordHaptics(tester);
      final changes = await _pumpWheel(
        tester,
        value: _at(9),
        disableAnimations: true,
      );

      await tester.timedDrag(
        find.byType(ListWheelScrollView).first,
        const Offset(0, -100),
        const Duration(milliseconds: 600),
      );
      await tester.pumpAndSettle();

      expect(changes, isNotEmpty);
      expect(haptics, isEmpty);
    });

    testWidgets('วงล้อแบนตามดีไซน์ ตัวเลขห่างเท่ากัน', (tester) async {
      await _pumpWheel(tester, value: _at(9));

      final centers = [
        for (final hour in ['07', '08', '09', '10', '11'])
          // วงชั่วโมงมาก่อน นาทีก็มี 10 เหมือนกัน
          tester.getCenter(find.text(hour).first).dy,
      ];
      final gaps = [
        for (var i = 1; i < centers.length; i++) centers[i] - centers[i - 1],
      ];
      for (final gap in gaps) {
        expect(gap, closeTo(gaps.first, 1), reason: '$gaps');
      }
    });

    testWidgets('ตัวอักษร 200% ไม่ล้น วงล้อจำกัดไว้ที่ 130%', (tester) async {
      await _pumpWheel(
        tester,
        value: _at(9),
        textScaler: const TextScaler.linear(2),
      );

      expect(tester.takeException(), isNull);
      final text = tester.widget<Text>(find.text('09'));
      expect(
        MediaQuery.textScalerOf(tester.element(find.byWidget(text))).scale(10),
        13,
      );
    });
  });

  group('TimeRangeTiles', () {
    testWidgets('screen reader อ่านชื่อช่องกับเวลา และช่องที่กำลังตั้ง', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pumpTiles(
        tester,
        width: 600,
        active: TimeRangeField.end,
        onTap: (_) {},
      );

      expect(
        tester.getSemantics(find.bySemanticsLabel('เวลาเริ่ม 09:00')),
        isSemantics(isButton: true, isSelected: false),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('เวลาจบ 10:30')),
        isSemantics(isButton: true, isSelected: true),
      );
      handle.dispose();
    });

    testWidgets('แตะช่องแล้วบอกว่าแตะช่องไหน', (tester) async {
      final tapped = <TimeRangeField>[];
      await _pumpTiles(tester, width: 600, onTap: tapped.add);

      await tester.tap(find.text('10:30'));
      await tester.tap(find.text('09:00'));

      expect(tapped, [TimeRangeField.end, TimeRangeField.start]);
    });

    testWidgets('มีความยาวคั่นกลางเมื่อพอ ไม่มีก็เป็นลูกศร', (tester) async {
      await _pumpTiles(
        tester,
        width: 600,
        note: '1 ชม. 30 นาที',
        onTap: (_) {},
      );
      expect(find.text('1 ชม. 30 นาที'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_forward_rounded), findsNothing);

      await _pumpTiles(tester, width: 600, onTap: (_) {});
      expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);
    });

    testWidgets('จอแคบ ช่องซ้อนกันโดยไม่ล้น ความยาวต่อท้ายชื่อช่องเวลาจบ', (
      tester,
    ) async {
      await _pumpTiles(tester, width: 200, note: '1 ชม.', onTap: (_) {});

      expect(tester.takeException(), isNull);
      expect(find.text('เวลาจบ · 1 ชม.'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('10:30')).dy,
        greaterThan(tester.getBottomLeft(find.text('09:00')).dy),
      );
    });
  });
}
