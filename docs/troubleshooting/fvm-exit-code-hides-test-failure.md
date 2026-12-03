# `fvm flutter test` คืน exit code 0 ทั้งที่เทสต์ล้ม

วันที่ตรวจ: 2026-11-06 · สถานะ: ยืนยันอาการแล้ว เลี่ยงได้ ไม่ได้แก้ที่ตัว `fvm` เครื่องที่ตรวจคือ Windows 11 กับ `fvm.bat` และ Flutter 3.44.0

## อาการ

รัน `fvm flutter test` แล้วเช็ก `$LASTEXITCODE` ได้ `0` แม้มีเทสต์ล้ม สคริปต์ที่ดูแค่ exit code จะรายงานว่าผ่าน

## วิธีทำซ้ำ

สร้างไฟล์เทสต์ที่ล้มแน่นอน เช่น `test('fails', () => expect(1, 2))` แล้วรันสามแบบด้านล่าง

## หลักฐาน

```
powershell direct:          fvm flutter test <file>   LASTEXITCODE=0
cmd /c with redirect:       fvm flutter test <file>   LASTEXITCODE=0
cmd /c flutter.bat directly                           LASTEXITCODE=1
```

## สาเหตุ

ยืนยันแล้วว่า exit code หายเมื่อเรียกผ่าน `fvm` และ `flutter.bat` ของ SDK รายงานถูกต้อง ยังไม่ได้ไล่ว่าหายที่จุดไหนภายใน `fvm.bat` และยังไม่ได้ลองบน macOS หรือ Linux

## วิธีเลี่ยง

- อ่านบรรทัดสรุปท้าย log: `All tests passed!` หรือ `Some tests failed.`
- ถ้าสคริปต์ต้องใช้ exit code ให้เรียก `flutter` ของ SDK ตรง ๆ เช่น `C:\Users\<user>\fvm\versions\3.44.0\bin\flutter.bat test`
- CI เรียก `flutter test` ตรง จึงไม่โดนเคสนี้

ไม่มีแนวทางที่ลองแล้วล้มเหลว

## ไฟล์ที่เกี่ยวข้อง

- [ci.yml](../../.github/workflows/ci.yml)

## การตรวจยืนยัน

คำสั่งในหัวข้อหลักฐาน ผลตามที่แสดงด้านบน
