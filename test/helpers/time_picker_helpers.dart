import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// วงล้อ "ชั่วโมง" หรือ "นาที" ของตัวเลือกเวลาที่เปิดอยู่
Finder wheel(String label) => find.bySemanticsLabel(label);

/// หมุนวงล้อ [label] ทีละช่องผ่าน semantics แบบที่ screen reader ทำ
///
/// [steps] บวก = เพิ่มค่า ลบ = ลดค่า ต้องเปิด `tester.ensureSemantics()` ก่อน
Future<void> stepWheel(WidgetTester tester, String label, int steps) async {
  final owner = tester.binding.renderViews.first.owner!.semanticsOwner!;
  for (var i = 0; i < steps.abs(); i++) {
    owner.performAction(
      tester.getSemantics(wheel(label)).id,
      steps > 0 ? SemanticsAction.increase : SemanticsAction.decrease,
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

/// ค่าที่วงล้อ [label] เลือกอยู่ ตามที่ screen reader อ่าน
String wheelValue(WidgetTester tester, String label) =>
    tester.getSemantics(wheel(label)).getSemanticsData().value;

/// ดักคำสั่งสั่นที่ยิงออกช่อง platform คืนรายการชนิดการสั่นตามลำดับ
List<String> recordHaptics(WidgetTester tester) {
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
