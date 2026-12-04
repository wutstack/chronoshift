# 02: CI พร้อม gate coverage 80%

**What to build:** ทุก push และ pull request รัน codegen + analyze + test อัตโนมัติ แล้วปิดกั้นถ้า line coverage ของโค้ดที่เขียนเองต่ำกว่า 80% ทำให้ทุก ticket หลังจากนี้ต้องมาพร้อมเทสต์โดยไม่ต้องเตือนกันเอง

**Blocked by:** 01

**Status:** verification-needed

- [x] GitHub Actions workflow รัน `dart run build_runner build --delete-conflicting-outputs` **ก่อน** `flutter analyze` และ `flutter test --coverage` — ไฟล์ที่ codegen สร้างไม่ได้ commit ลง git ถ้าไม่รันขั้นนี้ CI จะแดงทันทีที่มีคลาส freezed ตัวแรก
- [x] ตัด `*.g.dart`, `*.freezed.dart`, `*.drift.dart`, l10n ที่ gen มา และ `main.dart` ออกจากการวัด coverage — ถ้า action ที่ใช้รับ input `exclude` เป็น glob ได้ ให้ใช้ทางนั้น จะได้ไม่ต้องพึ่งว่า runner มี `lcov` ติดตั้งมาให้
- [x] บังคับ min_coverage 80 และ job แดงเมื่อต่ำกว่า
- [x] README บอกวิธีรัน codegen, เทสต์ และดู coverage ในเครื่อง
- [ ] พิสูจน์ว่า gate ทำงานจริง: workflow บนโค้ดปัจจุบันของ ticket 01 ผ่าน
  - **Audit note:** implementation ของ gate อยู่ครบใน repo แต่ repo อย่างเดียวพิสูจน์ historical GitHub Actions run ของ ticket 01 ไม่ได้ จึงยังไม่ติ๊กข้อนี้จนกว่าจะมี run/link ที่ยืนยัน

**ดีไซน์อ้างอิง:** ไม่มี — ticket นี้ไม่แตะ UI

**เสร็จเมื่อ:** `flutter analyze` สะอาด · `flutter test` ผ่านทั้งหมด · coverage ยัง ≥ 80%
