# 01: tracer — แจ้งเตือนนัดหมายเด้งบนเครื่องจริง

**What to build:** ต่อสายตั้งแต่ข้อมูลนัดไปจนถึงแจ้งเตือนบน Android ให้ครบหนึ่งเส้น นัดทุกนัดเตือนก่อนเริ่ม 15 นาที (ออนไซต์ที่เผื่อเวลาเดินทางนับจากเวลาออกเดินทาง) เป็นค่าคงที่ไปก่อน ค่ารายนัดมาใน 05 ค่าตั้งมาใน 04 ticket นี้วางฐานที่ทุกใบถัดไปใช้: dependency, Android config, `NotificationGateway`, domain ของเวลาเตือน และ `ReminderScheduler`

**Blocked by:** —

**Status:** done (2026-12-06) — เหลือดูผล workflow `ci` หลัง push

- [x] เพิ่ม `flutter_local_notifications`, `timezone`, `flutter_timezone` (รุ่นล่าสุดที่เข้ากับ Flutter 3.44 และ minSdk ของแอป) เปิด core library desugaring ใน `android/app/build.gradle.kts` · `AndroidManifest.xml` มี `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, `RECEIVE_BOOT_COMPLETED`, `VIBRATE` และ receiver ของ plugin (รวม boot receiver)
- [x] เริ่ม timezone ตอนเปิดแอปจากเขตเวลาของเครื่อง (`flutter_timezone`) ก่อนจัดคิว
- [x] `lib/core/notifications/`: `NotificationGateway` (จัดคิวทั้งชุดแทนของเดิม, แสดงทันที, อ่าน/ขอสิทธิ์แจ้งเตือนและสิทธิ์ตรงเวลา, stream ของการแตะ) ตัวจริงห่อ plugin, ตัวที่ไม่ทำอะไรสำหรับแพลตฟอร์มอื่น, ลงทะเบียนใน get_it · build web/Windows ยังผ่าน — "แสดงทันที" ยังไม่มี ยกไป 04 พร้อมปุ่ม "ลองส่งแจ้งเตือน" ที่เป็นที่เดียวที่ใช้
- [x] domain ใน `lib/features/reminders/domain/`: การเตือนของนัด (key `event:{id}`, เวลาเตือน, หัวข้อ, เนื้อหา, ปลายทางเมื่อแตะ) ตามหัวข้อ "เวลาเตือนและเนื้อหา" ของ `spec.md` และฟังก์ชันที่คืนการเตือนในช่วงเวลา เรียงตามเวลา ตัดตามเพดาน รับตอนนี้เป็นพารามิเตอร์
- [x] `ReminderScheduler`: จัดคิวการเตือนใน 14 วัน ไม่เกิน 64 รายการ เมื่อแอปเริ่ม, resumed, นัดของเจ้าของที่ใช้อยู่เปลี่ยน, เปลี่ยนเจ้าของ (`ActiveOwner.changes`) และข้ามวัน รวบการเปลี่ยนที่ติดกัน ไม่เตือนย้อนหลัง ไม่มีสิทธิ์ตรงเวลาแล้วจัดแบบไม่ตรงนาที
- [x] channel "นัดหมาย" (สำคัญสูง) ไอคอนเล็กสีเดียวของแอป สีกำกับเป็นสี Time
- [x] แตะแจ้งเตือนเปิด Time มุมมอง "นัดหมาย" ของวันนั้น ทั้งตอนแอปปิดอยู่ (launch details) และเปิดค้างอยู่
- [x] ขอสิทธิ์แจ้งเตือนด้วยกล่องของระบบครั้งแรกที่เปิดแอป (ชั่วคราว แผงขออนุญาตมาแทนใน 04)
- [x] เทสต์ domain (ออนไลน์, ออนไซต์, ไม่เผื่อเวลาเดินทาง, ข้ามเที่ยงคืนย้อนไปวันก่อน, ผ่านไปแล้ว, ขอบ 14 วัน, เพดาน 64, ข้อความ) และ scheduler กับ fake gateway (ทุกตัวกระตุ้น, การรวบ, สลับ Guest/User, ไม่มีสิทธิ์ตรงเวลา) ไม่มีตัวจับเวลาค้าง
- [x] Android smoke: นัดอีก 17 นาทีเด้งตอน 15 นาทีขณะจอล็อก, ออนไซต์เผื่อ 30 นาทีเด้งก่อนออกเดินทาง, แก้เวลานัดแล้วเวลาเตือนตาม, ลบนัดแล้วไม่เด้ง, รีบูตแล้วยังเด้ง, สลับ Guest/User แล้วเตือนเฉพาะข้อมูลของตัวตนนั้น, ปฏิเสธสิทธิ์แจ้งเตือนแล้วแอปไม่ล้ม, แตะแจ้งเตือนเปิดวันที่ถูก — ผ่าน 11 ข้อ รีบูตจริงกับสลับ Guest/User เจ้าของงานให้ไม่ต้องทำ (ใช้การติดตั้งทับแทนรีบูต และเทสต์อัตโนมัติแทนการสลับตัวตน) ดู [smoke](01-tracer-event-reminder-android-smoke.md)
- [ ] `flutter analyze` สะอาด · tests ผ่าน · coverage ≥ 80% · workflow `ci` ผ่าน — ผ่านในเครื่องทุกข้อ ยังไม่ได้ push จึงยังไม่มีผล CI

**สิ่งที่ทำ:**

- **รุ่นของ plugin:** `flutter_local_notifications` ค้างที่ `^22.3.3` เพราะรุ่น 23 ต้องใช้ compileSdk 37 กับ AGP 9.1.1 แต่ Flutter 3.44 ตั้ง compileSdk 36 และเครื่องไม่มี platform 37 รุ่น 22.3 มี `openAppNotificationSettings()` แล้ว ticket 04 จึงไม่ต้องเขียน MethodChannel (แก้ `spec.md` แล้ว) `timezone` 0.11.2 · `flutter_timezone` 5.1.1
- **gateway** (`lib/core/notifications/`): `NotificationGateway` คือ interface ที่ทั้งแอปคุยด้วย มี `ScheduledNotification` กับ `NotificationChannelKind` เป็นชนิดข้อมูลของ core ไม่รู้จัก domain ของ feature `LocalNotificationGateway` คุยกับ `AndroidFlutterLocalNotificationsPlugin` ตรง ๆ (ฉีดตัวปลอมแทนได้ทั้งตัว) `replaceAll` ยกเลิก id ที่ไม่อยู่ในชุดใหม่แล้วจัดทุกตัวซ้ำ (id เดิมทับตัวเดิม) ใช้ `exactAllowWhileIdle` เมื่อมีสิทธิ์ ไม่งั้น `inexactAllowWhileIdle` ข้ามตัวที่เวลาผ่านไประหว่างคำนวณ ทุกเมธอดไม่โยนข้อผิดพลาดของเครื่องออกมา (ล็อกด้วย `dart:developer`) อ่านเขตเวลาไม่ได้ใช้ UTC แทนได้เพราะจัดคิวเป็นจุดเวลา (`TZDateTime.from`) `NoopNotificationGateway` ใช้กับทุกแพลตฟอร์มนอกจาก Android
- **domain** (`lib/features/reminders/domain/`): `Reminder` (key, ชนิด, เวลาเตือน, ข้อความ, ปลายทาง) · `ReminderTarget` เป็น sealed class แปลงเป็น payload ไปกลับได้ ตอนนี้มี `AgendaTarget` (`agenda:YYYY-MM-DD`) อ่านข้อความที่ไม่รู้จักแล้วคืน `null` · `reminderId` เป็น FNV-1a 32 บิตตัดเหลือ 31 บิต ไม่ใช้ `String.hashCode` เพราะไม่คงที่ข้ามรอบ · `eventReminderAt` นับจาก `busy.from` (ออนไซต์หักเวลาเดินทางแล้ว) สร้างด้วยส่วนประกอบวันเวลาจึงย้อนข้ามวัน/เดือน/ปีได้ถูก · ข้อความตาม `spec.md` ระยะใช้ `formatDayLength` เดิม · `upcomingReminders` กรองหลัง now ถึง 14 วัน เรียงตามเวลาแล้วตาม key ตัดที่ 64
- **scheduler** (`lib/features/reminders/application/reminder_scheduler.dart`): ฟัง `WatchEventsBetween` ช่วงวันนี้ถึง +15 วัน (นัดเช้ามืดวันสุดท้ายเตือนคืนก่อนหน้า) สลับ Guest/User ไม่ต้องฟัง `ActiveOwner` เอง เพราะ repository สลับ query ให้ผ่าน `bind` แล้วส่งรายการนัดใหม่มา (ว่างก็ล้างคิว) รวบการเปลี่ยนภายใน 300ms ไม่ซ้อนการจัดคิว (ข้อมูลที่มาระหว่างจัดรอทำรอบถัดไป) ตั้งตัวจับเวลาถึงเที่ยงคืนเพื่อเลื่อนช่วงวัน `onResume` จัดใหม่หรือเลื่อนช่วงถ้าข้ามวัน ตัวจับเวลาฉีดเข้ามาได้ (`TimerFactory`)
- **เปิดแอปจากแจ้งเตือน:** `ReminderTapCubit` เก็บปลายทางจาก launch details (อ่านก่อน `runApp`) และจาก stream ของการแตะ `AppShell` หยิบหลังเฟรมแรกและฟังต่อ แล้วเลือกวันใน `DayCubit` + `TimeView.agenda` + `goBranch(Lens.time)` แบบเดียวกับการเข้า Time จากแถบล่าง
- **main / app:** `main()` เตรียม gateway → `attach` → `start` ก่อน `runApp` (หลังเลือกเจ้าของข้อมูลแล้ว คิวแรกจึงเป็นของตัวตนที่ถูก) แล้วถามสิทธิ์ครั้งเดียวหลัง `runApp` (`notifications.system_prompt_asked`) · `app.dart` เรียก `onResume` เมื่อ resumed
- **Android:** desugaring (`desugar_jdk_libs` 2.1.4) · สิทธิ์และ receiver สองตัวตาม README ของ plugin · ไอคอนเล็ก `ic_stat_chronoshift` (รูป `event_available` ของ Material Icons สีขาว) พร้อม `res/raw/keep.xml` กัน R8 ตัดทิ้ง
- **ไม่ได้ทำ (ไม่ใช่ขอบเขตใบนี้):** เมธอด "แสดงทันที" ยกไป 04 · ข้อความ/ปุ่มบนแจ้งเตือนมาใน 05

**หลักฐาน (2026-12-06):**

- `flutter analyze`: No issues found · `flutter test --coverage --timeout 60s`: +2100 ~2 All tests passed (สองตัวที่ข้ามคือ contract test ที่ต้องมี Supabase) · `dart run tool/check_coverage.dart`: 97.1% ไฟล์ใหม่ขาดแค่ 2 บรรทัด (`_deviceTimezone` ที่เรียก plugin จริง ใน `local_notification_gateway.dart`) ที่เหลือครบ: `reminder.dart` 42/42, `event_reminder.dart` 27/27, `reminder_scheduler.dart` 58/58, `reminder_tap_cubit.dart` 12/12, `notification_gateway.dart` 20/20, `notification_permission_prompt.dart` 5/5
- เทสต์ใหม่: `event_reminder_test.dart`, `reminder_test.dart`, `reminder_scheduler_test.dart` (เป็น `test()` กับตัวจับเวลาปลอม ดูด้านล่าง), `notification_permission_prompt_test.dart`, `reminder_tap_cubit_test.dart`, `reminder_navigation_test.dart` (แอปเต็ม: เปิดจากแจ้งเตือน, แตะตอนเปิดอยู่, เปิดเองตามปกติ), `local_notification_gateway_test.dart` (plugin ปลอม)
- พิสูจน์ว่าเทสต์จับได้จริง (แก้ทีละข้อแล้วรันไฟล์เทสต์ของมัน แดงครบ 12 ข้อ): นับจากเวลาเริ่มแทนเวลาออกเดินทาง · เตือนย้อนหลัง · ไม่ตัดเพดาน · รับวันที่ที่ไม่มีจริง · ไม่ตั้งตัวจับเวลาเที่ยงคืน · resume ไม่เลื่อนช่วงวัน · ทิ้งการเปลี่ยนที่มาระหว่างจัดคิว · ไม่ยกเลิกตัวเก่า · ไม่มีสิทธิ์ตรงเวลาก็ยังจัดตรงนาที · ไม่ข้ามตัวที่เลยเวลา · shell ไม่ฟังการแตะ · shell ไม่หยิบปลายทางตอนเปิดแอป
- build: `flutter build apk --release --split-per-abi --target-platform android-x64` (25.1MB) · `flutter build web --release` · `flutter build windows --release` ผ่านทั้งหมด
- เจอระหว่างทาง: เทสต์ของ scheduler ใน `testWidgets` ไม่จบเมื่อตัวเทสต์ `await` การยกเลิก StreamSubscription (`--timeout` ไม่ช่วย) พิสูจน์ด้วยเทสต์ทดลองที่ไม่มี Drift และบันทึกเป็นอาการใหม่ใน [flutter-widget-test-teardown-hang.md](../troubleshooting/flutter-widget-test-teardown-hang.md) แก้โดยฉีด `TimerFactory` แล้วเทสต์ด้วย `test()` ธรรมดา
- `dart format` จัดบรรทัดเดิมใน `injection.dart` ด้วย คืนเป็นของเดิมแล้วใส่เฉพาะบรรทัดใหม่ ตาม [dart-format-reformats-untouched-code.md](../troubleshooting/dart-format-reformats-untouched-code.md)
- Android smoke ตาม [01-tracer-event-reminder-android-smoke.md](01-tracer-event-reminder-android-smoke.md) — PASS 11 ข้อ อีก 2 ข้อเจ้าของงานให้ไม่ต้องทำ ข้อสังเกตเรื่องช่วงเตือน 1 ชั่วโมงเมื่อไม่มีสิทธิ์ตรงเวลา เจ้าของงานเลือกให้แผงขออนุญาตของ 04 แก้ (ไม่ใช้ `USE_EXACT_ALARM`)

**ดีไซน์อ้างอิง:** artboard "แจ้งเตือนบนเครื่อง" (การ์ดนัดสองใบบน ไม่รวมปุ่ม ปุ่มมาใน 05) · `spec.md` หัวข้อ โครงโค้ด, เวลาเตือนและเนื้อหา, การจัดคิว, Android · ADR-0010
