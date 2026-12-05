import 'package:chronoshifts/core/widgets/app_date_picker.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// เลขวัน [day] ในตารางของตัวเลือกวันที่ที่เปิดอยู่
///
/// จำกัดไว้ในตัวเลือก หน้าข้างใต้อาจมีตัวเลขเดียวกันอยู่
Finder pickerDay(String day) => find.descendant(
  of: find.byType(AppDatePickerSheet),
  matching: find.text(day),
);

/// ปุ่มยืนยันของตัวเลือกวันที่ เช่น "ใช้ 28 ส.ค." หรือ "ใช้ 3–8 ธ.ค."
Finder get pickerConfirm => find.descendant(
  of: find.byType(AppDatePickerSheet),
  matching: find.byWidgetPredicate(
    (widget) => widget is Text && (widget.data?.startsWith('ใช้') ?? false),
  ),
);

/// แตะวัน [day] ในเดือนที่ตัวเลือกเปิดอยู่ แล้วกดยืนยัน
Future<void> pickDayAndConfirm(WidgetTester tester, String day) async {
  await tester.ensureVisible(pickerDay(day).first);
  await tester.pumpAndSettle();
  await tester.tap(pickerDay(day).first);
  await tester.pumpAndSettle();
  await tester.tap(pickerConfirm);
  await tester.pumpAndSettle();
}
