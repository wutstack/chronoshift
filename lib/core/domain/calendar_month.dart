/// ตารางเดือนของปฏิทินในแอป เริ่มวันจันทร์ ใช้ทั้งตัวเลือกวันที่และมุมมองปฏิทิน
library;

/// วันที่ 1 ของเดือนที่อยู่ห่างจากเดือนของ [month] ไป [months] เดือน
DateTime addMonths(DateTime month, int months) =>
    DateTime(month.year, month.month + months);

/// ช่องของตารางเดือน [month] เรียงจันทร์ถึงอาทิตย์ทีละแถว
///
/// ช่องก่อนวันที่ 1 และหลังวันสุดท้ายของเดือนเป็น `null` จำนวนช่องจึงหาร 7
/// ลงตัวเสมอ และแถวสุดท้ายไม่ล้นไปเดือนถัดไปทั้งแถว
List<DateTime?> monthGrid(DateTime month) {
  final first = DateTime(month.year, month.month);
  final dayCount = DateTime(month.year, month.month + 1, 0).day;
  // DateTime.weekday: จันทร์ = 1 จึงเหลือช่องว่างข้างหน้า weekday - 1 ช่อง
  final leading = first.weekday - 1;
  final trailing = (7 - (leading + dayCount) % 7) % 7;
  return [
    for (var i = 0; i < leading; i++) null,
    for (var day = 1; day <= dayCount; day++)
      DateTime(month.year, month.month, day),
    for (var i = 0; i < trailing; i++) null,
  ];
}
