# Signed-in Settings เปิด Account/Sync ซ้ำไม่ได้

**วันที่/สถานะ:** 2026-09-29 — แก้แล้วและ automated verification ผ่าน

## อาการ

หลัง Google sign-in และปิด Account sheet แล้ว ผู้ใช้ที่ signed in กลับเข้า Settings ได้ แต่ไม่มี action สำหรับเปิด Account sheet อีกครั้ง จึงกด `ซิงก์ตอนนี้` สำหรับ Ticket 03 ไม่ได้ แม้ sync control จะมีอยู่ใน `AccountSheet`.

## วิธีทำซ้ำ

1. Sign in ให้สำเร็จและให้ active owner เป็น User
2. ปิด Account sheet
3. เปิด Settings
4. แถว signed-in profile แสดงชื่อ/email และมี `ออกจากระบบ` แต่ profile ไม่มี tap action เปิด Account

## หลักฐานและสาเหตุที่ยืนยัน

`AuthSettingsSection` มี `openAccountSheet(context)` เฉพาะสถานะ Guest และ `needsGuestDecision`. สถานะ signed-in ปกติ render profile ด้วย `Padding/Row` ที่ไม่มี `onTap` จึงไม่มี navigation path กลับไปยัง `AccountSheet`. Ticket 03 กำหนดให้ manual sync อยู่ใน Account จึงทำให้ manual smoke ใช้งานไม่ได้จริง.

## วิธีแก้

ทำ signed-in profile row ใน `AuthSettingsSection` ให้เป็น action `บัญชี` ที่เปิด `AccountSheet`, มี chevron, semantics แบบ button และใช้ `MinTapTarget`. ไม่ย้าย sync control ออกจาก Account และไม่เปลี่ยน Guest behavior.

เพิ่ม regression widget test `signed-in Settings can reopen Account and manual sync` เพื่อพิสูจน์ว่า Settings → บัญชี → `ซิงก์ตอนนี้` เปิดได้หลัง signed in และ tap target อย่างน้อย 48px.

## แนวทางที่ไม่ใช้

ไม่เพิ่มปุ่ม Sync ในหน้า Project/Lens เพราะ requirement ของ Ticket 03 ระบุว่า manual sync อยู่ใน Account. ไม่พึ่ง Account sheet ที่ค้างอยู่หลัง login เพราะผู้ใช้ต้องกลับมา sync ภายหลังได้.

## ไฟล์ที่เกี่ยวข้อง

- `lib/features/auth/presentation/widgets/account_card.dart` — แผงตั้งค่าแบบ bottom sheet ถูกแทนด้วยหน้าเต็ม `settings_page.dart` ใน notification ticket 03 (2026-12-07) `AuthSettingsSection` กลายเป็นการ์ดบัญชี แตะหัวการ์ดยังเปิด `AccountSheet` และแถวซิงก์พร้อมปุ่ม "ซิงก์ตอนนี้" ย้ายมาอยู่บนการ์ดด้วย regression เดิมเปลี่ยนชื่อเป็น `signed-in Settings syncs from the card and reopens Account`
- `lib/features/auth/presentation/widgets/account_sheet.dart`
- `test/features/auth/presentation/auth_widgets_test.dart`
- `docs/done-tickets/syncrls-tickets/03-tracer-sync-now-projects-android-smoke.md`

## คำสั่งตรวจซ้ำและผล

- `fvm flutter test test/features/auth/presentation/auth_widgets_test.dart` — 19 tests passed
- `fvm flutter analyze` — No issues found
- `fvm flutter test --coverage` — 562 passed, 1 skipped; all tests passed
- `fvm dart run tool/check_coverage.dart` — 94.4%, ผ่านเกณฑ์ 80%
- `git diff --check` — exit 0; มีเพียง LF/CRLF warnings
