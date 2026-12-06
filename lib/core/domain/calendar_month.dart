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

/// วันจันทร์ถึงอาทิตย์ของสัปดาห์ที่มี [date] อยู่ ตัดเวลาออกแล้ว
///
/// นับวันตามปฏิทินด้วย [DateTime.new] ไม่ใช่บวก 24 ชั่วโมง วันที่ข้ามช่วง
/// เปลี่ยนเวลาออมแสงจะได้เที่ยงคืนของวันถัดไปจริง ไม่ใช่ 23:00 ของวันเดิม
List<DateTime> weekOf(DateTime date) {
  // DateTime.weekday: จันทร์ = 1 … อาทิตย์ = 7
  final monday = DateTime(date.year, date.month, date.day - (date.weekday - 1));
  return [
    for (var i = 0; i < DateTime.daysPerWeek; i++)
      DateTime(monday.year, monday.month, monday.day + i),
  ];
}

/// [a] กับ [b] อยู่สัปดาห์เดียวกัน (จันทร์–อาทิตย์) ไหม
bool sameWeek(DateTime a, DateTime b) => weekOf(a).first == weekOf(b).first;
