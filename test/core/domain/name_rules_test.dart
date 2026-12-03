import 'package:chronoshifts/core/domain/name_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ว่างหรือมีแต่ช่องว่างใช้ไม่ได้', () {
    expect(validateName('', maxLength: 10), NameError.empty);
    expect(validateName('  \n ', maxLength: 10), NameError.empty);
  });

  test('ความยาวนับหลังตัดช่องว่างหัวท้าย', () {
    expect(validateName('  งาน  ', maxLength: 3), isNull);
  });

  test('นับ UTF-16 เหมือน drift ไม่ใช่ตัวที่ตาเห็น', () {
    // "ที่" เห็นตัวเดียวแต่นับ 3 หน่วย
    expect(validateName('ที่', maxLength: 3), isNull);
    expect(validateName('ที่', maxLength: 2), NameError.tooLong);
  });

  test('เพดานตรงกับคอลัมน์ในฐานข้อมูล', () {
    expect(projectNameMaxLength, 120);
    expect(taskTitleMaxLength, 200);
  });
}
