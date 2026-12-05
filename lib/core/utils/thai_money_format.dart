/// จุดเดียวในแอปที่แปลงราคาบริการเป็นข้อความบาท ทั้งตอนแสดงและในช่องกรอก
///
/// v1 รองรับสกุลเงินเดียวคือบาท (ดู `docs/spec-v1.md`) จึงมีสัญลักษณ์เดียวให้
/// เลือก ต่างจากช่องกรอกวันที่ที่ต้องบวก พ.ศ. แต่หลักการเดียวกัน: ห้าม widget
/// ไหนประกอบตัวคั่นหลักพันหรือปัดเศษเอง
library;

import 'package:intl/intl.dart';

/// ปัดเศษก่อนใส่ตัวคั่นหลักพัน เช่น `419.5` → `฿420` — พอร์ตกติกาเดียวกับ
/// `Math.round` ในต้นแบบ เพราะราคาที่ตัดจริงไม่มีทศนิยมให้ผู้ใช้สนใจ
String formatBaht(num amount) =>
    '฿${NumberFormat('#,##0', 'en_US').format(amount)}';

/// ใส่ตัวคั่นหลักพันให้ราคาที่กำลังพิมพ์ เช่น `1234.5` → `1,234.5`
///
/// รับข้อความ ไม่ใช่ตัวเลข เพราะระหว่างพิมพ์ยังเป็น `12.` ได้ ส่วนหลังจุด
/// ไม่ถูกแตะ [formatBaht] ใช้ไม่ได้เพราะปัดทศนิยมทิ้ง
String groupThousands(String digits) {
  final dot = digits.indexOf('.');
  final whole = dot < 0 ? digits : digits.substring(0, dot);
  final buffer = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) buffer.write(',');
    buffer.write(whole[i]);
  }
  return '$buffer${dot < 0 ? '' : digits.substring(dot)}';
}

/// ราคาที่เก็บไว้ในรูปที่ช่องกรอกราคาแสดง: เลขเต็มไม่มี `.0` และไม่ปัดทศนิยม
String priceInputText(double price) => groupThousands(
  price == price.roundToDouble() ? '${price.round()}' : '$price',
);

/// อ่านราคาจากช่องกรอกที่มีตัวคั่นหลักพัน ช่องว่างหรืออ่านไม่ได้เป็น 0
double parsePriceInput(String text) =>
    double.tryParse(text.replaceAll(',', '')) ?? 0;
