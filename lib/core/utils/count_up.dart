/// ตัวเลขในข้อความ: แบบมีจุลภาคคั่นหลักพัน หรือแบบไม่มี ทศนิยมได้
///
/// แยกสองแบบเพื่อไม่ให้จุลภาคท้ายประโยค เช่น "3, 4" ติดไปกับตัวเลข
final _number = RegExp(r'\d{1,3}(?:,\d{3})+(?:\.\d+)?|\d+(?:\.\d+)?');

/// [text] ที่ทุกตัวเลขข้างในนับขึ้นจากศูนย์ไปได้ [progress] (0–1) ของค่าจริง
///
/// รูปแบบของตัวเลขคงเดิม: จุลภาคคั่นหลักพัน จำนวนทศนิยม และจำนวนหลักของเลข
/// ที่มีศูนย์นำหน้าหรือติดกับ ":" (เวลา "09:30" นับจาก "00:00") ข้อความรอบ
/// ตัวเลขไม่เปลี่ยน
/// [progress] ตั้งแต่ 1 ขึ้นไปคืน [text] ตัวเดิม
String countUpText(String text, double progress) {
  if (progress >= 1) return text;
  final fraction = progress < 0 ? 0.0 : progress;
  return text.replaceAllMapped(_number, (match) {
    final raw = match[0]!;
    final grouped = raw.contains(',');
    final plain = raw.replaceAll(',', '');
    final point = plain.indexOf('.');
    final decimals = point < 0 ? 0 : plain.length - point - 1;
    final integerDigits = point < 0 ? plain.length : point;
    final value = double.parse(plain) * fraction;

    final digits = value.toStringAsFixed(decimals);
    var integer = decimals == 0
        ? digits
        : digits.substring(0, digits.length - decimals - 1);
    final rest = digits.substring(integer.length);
    // "09" และนาทีของเวลานับแล้วยังกว้างเท่าเดิม ตัวเลขทั่วไปไม่เติมศูนย์
    final clock =
        (match.start > 0 && text[match.start - 1] == ':') ||
        (match.end < text.length && text[match.end] == ':');
    if ((plain.startsWith('0') || clock) && integerDigits > 1) {
      integer = integer.padLeft(integerDigits, '0');
    }
    if (grouped) integer = _groupThousands(integer);
    return '$integer$rest';
  });
}

String _groupThousands(String digits) {
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}
