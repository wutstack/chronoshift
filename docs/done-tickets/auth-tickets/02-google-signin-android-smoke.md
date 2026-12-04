# Ticket 02 — Android Google sign-in smoke test

ใช้ checklist นี้กับ Android เครื่องจริงหรือ Firebase App Distribution build หลังตั้งค่า Google provider ใน Supabase แล้ว

## รอบแก้ 2026-09-15 — manual smoke ผ่านครบ

- อาการเดิม: เลือกบัญชีแล้วได้ generic sign-in error ยังไม่มี log พิสูจน์ exception จริง
- แก้: ยกเลิกการบังคับ Google API access token จาก `authorizationForScopes([])` ใช้ native ID tokenส่ง Supabase และเพิ่ม safe debug diagnostics ดู [บันทึกสาเหตุ/API/วิธีอ่าน log](../../troubleshooting/google-sign-in-token-exchange.md)
- Automated: auth 23 tests, full suite 481 tests ผ่าน; coverage 96.2%; analyze ผ่าน
- Debug APK: `flutter build apk --debug` ผ่าน ได้ `build/app/outputs/flutter-apk/app-debug.apk`; build นี้ไม่ใส่ dart-defines ใช้ตรวจ compilation เท่านั้น ต้องรันด้วย config จริงสำหรับ smoke
- Manual Android smoke: ผู้ใช้ยืนยันเมื่อ 2026-09-15 ว่าทดสอบ checklist ด้านล่างครบทุกข้อและผ่านทั้งหมด
- Credential/source check: ตรวจ repo แล้วไม่พบ Supabase URL, Supabase publishable/anon key หรือ Google OAuth client ID จริงถูก hardcode/commit ลง source; runtime config ยังรับผ่าน `--dart-define`

หลังรันด้วย config จริง ถ้าพบปัญหาในอนาคตให้ดู `[auth]` จาก run console ซึ่งระบุ stage/type/code โดยไม่พิมพ์ token, key หรือ client ID

## Provider / build configuration

- [x] Supabase Auth เปิด Google provider และใช้ Web OAuth client ID/secret ที่ถูกต้อง
- [x] Google Cloud มี Android OAuth client สำหรับ package `com.chronoshift.chronoshifts` พร้อม SHA-1/SHA-256 ของ signing key ที่ใช้ทดสอบ
- [x] Build ได้รับ `SUPABASE_URL`
- [x] Build ได้รับ `SUPABASE_PUBLISHABLE_KEY` (หรือ `SUPABASE_ANON_KEY` สำหรับ project เก่า)
- [x] Build ได้รับ `GOOGLE_WEB_CLIENT_ID` ซึ่งเป็น Web OAuth client ID
- [x] ไม่มี Supabase URL, Supabase key หรือ Google OAuth client ID จริงถูก hardcode/commit ลง source

ตัวอย่าง local run (ใส่ค่าจริงเฉพาะใน shell/local environment):

```text
flutter run --dart-define=SUPABASE_URL=<url> --dart-define=SUPABASE_PUBLISHABLE_KEY=<key> --dart-define=GOOGLE_WEB_CLIENT_ID=<web-client-id>
```

## Guest-first behavior

- [x] เปิดแอปแบบไม่มี session แล้ว splash ไป Space ตามเดิม ไม่มี Login gate
- [x] สร้าง/แก้ข้อมูลใน Guest mode ได้ตามปกติ
- [x] Settings แสดงทางเข้า Account โดยไม่แสดง profile ปลอม

## Google sign-in

- [x] Login บน Android สำเร็จหลังแก้ token exchange
- [x] เปิด Settings → Account → “เข้าสู่ระบบด้วย Google” แล้วเห็น account chooser
- [x] ระหว่าง sign-in ปุ่มแสดง loading และกดซ้ำไม่ได้
- [x] ยกเลิก chooser แล้วกลับ Account ได้ ข้อมูล Guest และ active owner ไม่เปลี่ยน
- [x] ปิดอินเทอร์เน็ต/ทำ provider error แล้วเห็นข้อความที่ retry ได้ และ Guest ยังใช้แอปต่อได้
- [x] sign-in สำเร็จแล้ว Settings แสดง name/email/avatar ของ Google เท่าที่ provider ส่งมา
- [x] ถ้า avatar โหลดไม่ได้ UI ยังมี fallback ที่อ่านได้
- [x] หลัง sign-in ข้อมูล Guest เดิมยังเป็น Guest; ticket 02 ไม่ claim rows แบบเงียบ ๆ

## Session restore / logout

- [x] ปิดและเปิดแอปใหม่หลัง sign-in แล้ว session ถูก restore และเปิด dataset ของ User เดิม
- [x] กดออกจากระบบแล้วมี confirmation ก่อน
- [x] กดยกเลิก confirmation แล้ว session/dataset ไม่เปลี่ยน
- [x] ยืนยัน logout แล้วกลับ Guest dataset
- [x] logout ไม่ลบ local rows ของ User; sign-in บัญชีเดิมอีกครั้งแล้วยังเห็น User dataset เดิม

## ผลรอบนี้

**PASS — manual Android smoke ผ่านครบทุกข้อเมื่อ 2026-09-15 ตามผลทดสอบที่ผู้ใช้ยืนยัน**
