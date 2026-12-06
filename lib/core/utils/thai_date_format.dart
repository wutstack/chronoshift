/// จุดเดียวในแอปที่แปลงวันที่เป็นข้อความภาษาไทย
///
/// ข้อมูลถูกเก็บและคำนวณเป็น ค.ศ. เสมอ การบวก 543 เกิดขึ้นที่นี่เท่านั้น
/// วิดเจ็ตห้ามบวกเอง และห้ามประกอบชื่อเดือน/ชื่อวันเอง
///
/// ต้องเรียก `initializeDateFormatting('th')` ก่อนใช้งาน (ทำใน main.dart)
library;

import 'package:intl/intl.dart';

const _thai = 'th';

/// ปี พ.ศ. ของวันที่นี้
int buddhistYear(DateTime date) => date.year + 543;

/// วันที่แบบสั้น เช่น `9 มิ.ย.`
String thaiDay(DateTime date) => DateFormat('d MMM', _thai).format(date);

/// วันที่เต็มพร้อมปี พ.ศ. เช่น `9 มิ.ย. 2569`
String thaiFullDate(DateTime date) => '${thaiDay(date)} ${buddhistYear(date)}';

/// ชื่อเดือนแบบสั้น เช่น `มิ.ย.` ใช้กำกับหัวตารางไทม์ไลน์
String thaiMonth(DateTime date) => DateFormat('MMM', _thai).format(date);

/// ชื่อวันเต็ม เช่น `วันอังคาร`
String thaiWeekday(DateTime date) => DateFormat('EEEE', _thai).format(date);

/// ชื่อวันเต็มโดยไม่มีคำว่า "วัน" นำหน้า เช่น `อังคาร`
String thaiWeekdayName(DateTime date) =>
    thaiWeekday(date).replaceFirst(RegExp('^วัน'), '');

/// หัวข้อของวัน: ชื่อวันกับวันที่ เช่น `ศุกร์ 4` คู่กับ [thaiMonthYear]
String thaiWeekdayDay(DateTime date) =>
    '${thaiWeekdayName(date)} ${date.day}';

/// ชื่อวันแบบย่อ เช่น `พฤ.` ใช้เป็นหัวคอลัมน์ของไทม์ไลน์
String thaiWeekdayShort(DateTime date) => DateFormat('E', _thai).format(date);

/// ชื่อวันแบบสั้นที่สุด เช่น `พฤ` ใช้เป็นหัวคอลัมน์ของปฏิทิน
String thaiWeekdayNarrow(DateTime date) =>
    DateFormat('EEEEE', _thai).format(date);

/// ชื่อเดือนเต็ม เช่น `ธันวาคม`
String thaiMonthName(DateTime date) => DateFormat('MMMM', _thai).format(date);

/// เดือนเต็มพร้อมปี พ.ศ. เช่น `ธันวาคม 2569` ใช้เป็นหัวของปฏิทิน
String thaiMonthYear(DateTime date) =>
    '${thaiMonthName(date)} ${buddhistYear(date)}';

/// วันที่ที่อ่านออกเสียงได้ครบ เช่น `วันพฤหัสบดีที่ 3 ธันวาคม 2569`
/// ใช้กับ screen reader ไม่ใช่ข้อความบนจอ
String thaiSpokenDate(DateTime date) =>
    "${DateFormat("EEEE'ที่' d MMMM", _thai).format(date)} "
    '${buddhistYear(date)}';

/// วันที่แบบสั้น ใส่ปี พ.ศ. เมื่อไม่ใช่ปีของ [today] เช่น `3 ธ.ค.` หรือ
/// `1 ม.ค. 2570`
String thaiDayOfYear(DateTime date, {required DateTime today}) =>
    date.year == today.year
    ? thaiDay(date)
    : '${thaiDay(date)} ${buddhistYear(date)}';

/// วันที่พร้อมชื่อวันแบบสั้น เช่น `พฤ. 3 ธ.ค.` ใส่ปี พ.ศ. เมื่อไม่ใช่ปีของ
/// [today] เช่น `ศ. 1 ม.ค. 2570`
String thaiWeekdayDate(DateTime date, {required DateTime today}) =>
    '${DateFormat('E', _thai).format(date)} '
    '${thaiDayOfYear(date, today: today)}';

/// ช่วงวันที่แบบย่อ คืน `null` เมื่อไม่มีวันที่ทั้งสองฝั่ง
///
/// - `9 มิ.ย.` — มีข้างเดียว หรือเป็นวันเดียวกัน
/// - `9–14 มิ.ย.` — เดือนและปีเดียวกัน ยุบชื่อเดือนเหลือครั้งเดียว
/// - `30 พ.ค. – 4 มิ.ย.` — คนละเดือน
///
// ponytail: ข้ามปีแล้วยังไม่มีปีกำกับ ตามต้นแบบ ถ้าเจอเคสที่กำกวมจริงบนจอ
// ให้เติมปี พ.ศ. เฉพาะตอนปีไม่ตรงกัน แล้วแก้เทสต์คู่กัน
String? thaiRange(DateTime? start, DateTime? end) {
  if (start == null && end == null) return null;
  if (start == null) return thaiDay(end!);
  if (end == null) return thaiDay(start);

  if (start.year == end.year && start.month == end.month) {
    return start.day == end.day
        ? thaiDay(start)
        : '${start.day}–${thaiDay(end)}';
  }
  return '${thaiDay(start)} – ${thaiDay(end)}';
}

/// ช่วงวันที่แบบ [thaiRange] ที่ใส่ปี พ.ศ. ให้วันที่ไม่ใช่ปีของ [today]
/// ตามกติกาเดียวกับ [thaiDayOfYear] คืน `null` เมื่อไม่มีวันที่ทั้งสองฝั่ง
///
/// - `3–8 ธ.ค.` — ปีนี้
/// - `3–8 ม.ค. 2570` — ปีอื่นทั้งช่วง ใส่ปีครั้งเดียวท้ายช่วง
/// - `28 ธ.ค. – 3 ม.ค. 2570` — ข้ามปี ใส่ปีเฉพาะฝั่งที่ไม่ใช่ปีนี้
String? thaiRangeOfYear(
  DateTime? start,
  DateTime? end, {
  required DateTime today,
}) {
  if (start == null || end == null) {
    final day = start ?? end;
    return day == null ? null : thaiDayOfYear(day, today: today);
  }
  if (start.year != end.year) {
    return '${thaiDayOfYear(start, today: today)} – '
        '${thaiDayOfYear(end, today: today)}';
  }
  final range = thaiRange(start, end)!;
  return start.year == today.year ? range : '$range ${buddhistYear(start)}';
}

/// ตัดเวลาออกจาก [DateTime] เหลือแต่วันในปฏิทิน
///
/// กติกาเรื่องวันแทบทุกข้อในแอปต้องเทียบกันที่ระดับวัน ไม่ใช่ระดับวินาที
/// จึงต้องผ่านตัวนี้ก่อนเสมอ ไม่ใช่ต่างคนต่างตัดเอง
DateTime dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

/// วันปัจจุบันแบบตัดเวลาออก
///
/// อ่านใหม่ทุกครั้งที่ต้องใช้ ห้ามเก็บผลลัพธ์ไว้ในตัวแปรระดับโมดูล — แอปถูกเปิด
/// ค้างข้ามคืนได้ ถ้า cache ไว้ สถานะ "วันนี้" จะค้างอยู่ที่เมื่อวาน
DateTime today() => dateOnly(DateTime.now());
