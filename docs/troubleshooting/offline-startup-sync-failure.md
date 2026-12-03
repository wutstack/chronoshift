# เปิดแอปตอนออฟไลน์แล้วขึ้น "ซิงก์ไม่สำเร็จ" และหยุดฟัง event ของ auth

วันที่ตรวจ: 2026-12-04 · สถานะ: แก้แล้ว ตรวจบน Pixel AVD (Android 16) กับ Supabase จริง และมี automated regression

## อาการ

- User ที่มี session ใน cache เปิดแอปตอนออฟไลน์ แผงบัญชีขึ้น "ซิงก์ไม่สำเร็จ · ลองอีกครั้ง" ทันที ขัดกับ Ticket 05 Scenario 6
- logcat มี `Unhandled Exception: AuthRetryableFetchException` ราว 12 วินาทีหลังเปิดแอป
- พอเน็ตกลับมา แอปไม่ได้รับ event ของ auth อีกเลยจนกว่าจะปิดแล้วเปิดแอปใหม่ เช่น `tokenRefreshed` หรือ `signedOut` จาก SDK

## วิธีทำซ้ำ

1. เข้าสู่ระบบด้วย Google ตอนออนไลน์ ให้ซิงก์สำเร็จหนึ่งครั้ง
2. `adb shell svc wifi disable` และ `adb shell svc data disable`
3. `adb shell am force-stop com.chronoshift.chronoshifts` แล้วเปิดแอปใหม่
4. เปิด ตั้งค่า → บัญชี

บน LDPlayer อย่าใช้ `svc wifi disable` เพราะ adb ของ LDPlayer วิ่งผ่านเครือข่ายของ VM เดียวกันและจะหลุดไปด้วย

## หลักฐาน

log ชั่วคราวที่จุดรับ event, จุดเปิด auto-sync และจุดเริ่ม refresh ก่อนแก้ (release build x86_64 บน Pixel AVD):

```
00:17:39.053 [probe] startup refresh begins
00:17:39.054 [probe] sdk event=initialSession session=true
00:17:39.080 [probe] auto-sync enabled status=authenticated
00:17:51.555 Unhandled Exception: AuthRetryableFetchException(...)
```

เปิดเน็ตคืนแล้ว resume ตอน 00:18:36 refresh สำเร็จและซิงก์ได้ แต่ไม่มี `sdk event=tokenRefreshed` เลย ส่วนรอบควบคุมที่เปิดแอปตอนออนไลน์มี `tokenRefreshed` ตามมาเสมอ

build ของ `main` commit `0bad987` ก็มีอาการเดียวกัน ปัญหาจึงมีมาก่อน Ticket 09

## สาเหตุ

ยืนยันด้วย log ข้างบน:

1. `onAuthStateChange` ของ gotrue เป็น `ReplaySubject` ตัวที่ subscribe หลัง `Supabase.initialize()` จึงได้ `initialSession` ซ้ำ `watchSession()` แปลงมันเป็น authenticated ทำให้ `AuthCubit` ประกาศ User ซ้ำ และ `AutoSyncCoordinator` เปิดซิงก์ก่อน `refreshSession()` ยืนยัน session ทำให้ `start(syncCurrentSession: false)` ไม่มีผล
2. error จาก SDK ที่ refresh ใน background ล้มตอนออฟไลน์ ไหลเข้า `await for` ใน `watchSession()` ทำให้ generator จบ และ error หลุดเป็น unhandled

เทสต์ของ Ticket 05 ไม่จับข้อแรก เพราะ fake repository ไม่ส่ง event ที่ replay

## วิธีแก้

ใน `SupabaseAuthRepository.watchSession()`:

- ข้าม `initialSession` เพราะซ้ำกับสิ่งที่ `restoreSession()` คืนไปแล้ว และยังไม่ได้ยืนยันกับ server
- ครอบ stream ด้วย `handleError` แล้ว log ด้วย `logAuthFailure` error ของเครือข่ายไม่เปลี่ยน identity

สัญญาใหม่เขียนไว้ที่ `AuthRepository.watchSession()`

## หลังแก้

```
00:22:01.392 [probe] startup refresh begins
00:22:01.392 [probe] sdk event=initialSession session=true
(ออฟไลน์ราว 1 นาที ไม่มี auto-sync และไม่มี Unhandled Exception)
00:23:05.566 [probe] sdk event=tokenRefreshed session=true
00:23:05.571 [probe] auto-sync enabled status=authenticated
```

แผงบัญชีตอนออฟไลน์ขึ้นแค่ "ออฟไลน์อยู่…" กับ "ซิงก์ล่าสุด ยังไม่เคย" ตอนเปิดแอปแบบออนไลน์ auto-sync เปิดหลัง `tokenRefreshed` แทนที่จะเปิดตั้งแต่ `initialSession`

## แนวทางที่ลองแล้วไม่ได้ผล

- ตั้ง Private DNS ของ LDPlayer เป็นโฮสต์ที่ไม่มีอยู่ เพื่อตัดเน็ตเฉพาะแอปโดยไม่ทำ adb หลุด ซิงก์ยังสำเร็จอยู่ จึงใช้ทำซ้ำไม่ได้

## ไฟล์ที่เกี่ยวข้อง

- [supabase_auth_repository.dart](../../lib/features/auth/data/supabase_auth_repository.dart)
- [auth_repository.dart](../../lib/features/auth/domain/repositories/auth_repository.dart)
- [auto_sync_coordinator.dart](../../lib/features/sync/application/auto_sync_coordinator.dart)
- [main.dart](../../lib/main.dart)

## การตรวจยืนยัน

```
flutter test test/features/auth/data/supabase_auth_repository_test.dart
```

ผล 2026-12-04: เทสต์ `replayed initialSession is not a session change…` และ `transient refresh failure on the SDK stream…` ล้มที่ commit `7500a2b` และผ่านหลังแก้ ชุดเต็มผ่าน 923 ข้าม 2 coverage 95.1%
