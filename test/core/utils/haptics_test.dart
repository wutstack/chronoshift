import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// ดักข้อความที่ยิงออกช่อง platform เพื่อดูว่ามีคำสั่งสั่นออกไปจริงไหม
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

Future<void> _pumpButton(
  WidgetTester tester, {
  required bool disableAnimations,
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Builder(
          builder: (context) => GestureDetector(
            onTap: () => hapticSelect(context),
            child: const Text('กด'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('กดแล้วสั่น', (tester) async {
    final calls = _recordHaptics(tester);

    await _pumpButton(tester, disableAnimations: false);
    await tester.tap(find.text('กด'));
    await tester.pump();

    expect(calls, isNotEmpty);
  });

  testWidgets('เปิดโหมดลดการเคลื่อนไหวไว้ ต้องไม่สั่น', (tester) async {
    final calls = _recordHaptics(tester);

    await _pumpButton(tester, disableAnimations: true);
    await tester.tap(find.text('กด'));
    await tester.pump();

    expect(
      calls,
      isEmpty,
      reason: 'คนที่ตั้งค่านี้ไว้มักไวต่อสิ่งเร้า การสั่นก็นับด้วย',
    );
  });
}
