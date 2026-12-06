# Flutter widget test ค้างตอน teardown

วันที่ตรวจ: 2026-09-14 · สถานะ: แก้และตรวจผ่านใน working tree ของรอบนั้น

## อาการและวิธีทำซ้ำ

Flutter 3.44.0 บน Windows, Drift 2.34.0, Bloc 9.2.1 หลังเพิ่ม local ownership ใน Auth Ticket 01

```powershell
fvm flutter test test/features/time/presentation/time_widgets_test.dart `
  --plain-name "ตัวสลับมุมมอง กดวันนี้ซ้ำพากลับมาวันปัจจุบัน"
```

Flow: เข้า Lens Time → เปิดวันนี้ → เลื่อนไปวันถัดไป → กดวันนี้ซ้ำ → assert `DayCubit.state.date` กลับเป็นวันนี้ ตัว test ทำงานและ assertion ผ่าน แต่ process ไม่จบ

ถ้า shell ไม่มี `fvm` ให้ใช้ Flutter SDK รุ่นที่โปรเจกต์กำหนดโดยตรง รอบนี้ตรวจรุ่นจาก `.dart_tool/package_config.json` แล้วใช้ SDK ที่ติดตั้งอยู่ ไม่ต้องเปลี่ยน dependency เพื่อรัน test

## หลักฐานและสาเหตุที่ยืนยัน

รายงานเริ่มต้นระบุว่าค้างใน `DayCubit.close()` และสงสัยการ cancel Drift stream ผ่าน `ActiveOwner.bind()` แต่ diagnostic เพิ่มเติมแยกได้ว่า:

- `await subscription.cancel()` ใน DayCubit จบแล้ว แต่รอบแรกค้างต่อใน `super.close()` ของ Bloc
- เมื่อ cleanup ยังสามารถ pump microtask ได้ `super.close()` และ `ActiveOwner.close()` จบ แต่ยังค้างที่การปิดฐานข้อมูล
- Drift `StreamQueryStore.markAsClosed` ใช้ `Timer.run` เก็บ query cache ชั่วคราว และ `StreamQueryStore.close` รอ timer เหล่านี้
- `tester.pump()` ที่ไม่ได้ส่ง duration ระบาย microtask แต่ไม่เลื่อน fake timer การใช้ `tester.pump(Duration.zero)` ระหว่าง cleanup ทำให้ test เดิมจบและ process ออกได้

สาเหตุของอาการที่ทดสอบรอบนี้คือการรอ cleanup ใน `tearDown` หลังโซนเวลาปลอมของ widget test หยุดทำงาน ทั้ง Bloc completion และ Drift timer ยังต้องได้รับการระบาย การเห็น log หยุดที่ `DayCubit.close()` เพียงอย่างเดียวจึงยังระบุไม่ได้ว่าค้างที่ repository cancellation

## อาการใกล้เคียง: ค้างกลางเทสต์เพราะรอ stream

2026-11-06 เทสต์ใน `space_page_test.dart` ที่มี `await repository.watchAll().first` ในตัวเทสต์ ทำให้ `flutter test` ค้างเกิน 10 นาที log หยุดที่ชื่อเทสต์นั้น เปลี่ยนไปใช้ค่าที่ `create()` คืนมาแล้วจบใน 5 วินาที

ยืนยันแล้วว่าบรรทัดนั้นทำให้ค้าง ส่วนสาเหตุยังเป็นข้อสันนิษฐาน: stream ของ Drift น่าจะรอ timer ที่ไม่เดินเองภายใต้ fake async เหมือนด้านบน

ในตัวเทสต์ให้อ่านค่าจาก `create()` หรือจาก cubit หลัง `pumpAndSettle` และตอนรันชุดใหญ่ให้ใส่ `--timeout 60s` เทสต์ที่ค้างจะได้ล้มพร้อมชื่อแทนการรอไม่มีกำหนด

## อาการใกล้เคียง: เรนเดอร์ภาพทั้งแอปแล้วค้าง

2026-11-07 ไฟล์เทสต์ชั่วคราวที่ pump `ChronoShiftApp` ทั้งตัวพร้อมข้อมูลตัวอย่าง แล้วเรียก `RepaintBoundary.toImage` log หยุดที่ชื่อเทสต์แรกสองรอบ รอบหลังรันเกิน 7 นาทีทั้งที่ใส่ `--timeout 60s` ย้ายการโหลดฟอนต์ออกไป `setUpAll` แล้วก็ยังค้าง

ยังไม่รู้สาเหตุ และไม่ได้ไล่ต่อ อย่าเชื่อว่า `--timeout` จะหยุดเคสนี้ได้ ให้จำกัดเวลาที่คำสั่งข้างนอกแทน

ทางที่ใช้ได้คือเรนเดอร์ระดับวิดเจ็ตโดยไม่มีฐานข้อมูล: `MaterialApp` ครอบวิดเจ็ตที่ต้องการดู โหลดฟอนต์ใน `setUpAll` แล้ว `toImage` ใน `tester.runAsync` รอบนั้นได้ 30 ภาพใน 2 วินาที

จอที่ต้องใช้ shell จริงก็เรนเดอร์ได้ ถ้าตัดฐานข้อมูลออก: `createAppRouter()` กับ cubit จริงบน repository ปลอมที่คืน `Stream.value` เปิด sheet ผ่าน launcher จริง และแทน `pumpAndSettle` ด้วย `pump` เป็นรอบ ๆ เพราะวงหมุนไม่มีวันหยุด รอบ second pass ได้ 328 ภาพใน 34 วินาที ไม่ค้าง

เทสต์ที่วัดความกว้างข้อความต้องโหลด `assets/fonts/Anuphan.ttf` เอง ฟอนต์ตั้งต้นของเทสต์กว้างหนึ่ง em ทุกตัวอักษร จะเห็นว่าข้อความถูกตัดทั้งที่ของจริงไม่ถูก และหลังเปิด sheet ต้อง `pump()` ก่อนหนึ่งครั้งแล้วค่อย `pump(duration)` เฟรมแรกแค่เริ่มอนิเมชัน sheet ยังอยู่นอกจอ `tap` จะไม่โดน

## วิธีแก้ที่ใช้

ใช้ [appTestWidgets](../../test/helpers/app_widget_fixture.dart) สำหรับ widget tests ที่ใช้ GetIt ของแอป โดย wrapper ลงทะเบียน `addTearDown` ภายใน callback ของ `testWidgets` เพื่อให้ cleanup เกิดก่อน binding ถูกปิด:

1. Unmount widget ด้วย `SizedBox.shrink()` เพื่อตัด listener ของ UI
2. เริ่มและเก็บ Future ของ `getIt.reset()`
3. ระหว่างรอ ให้ `tester.pump(Duration.zero)` ระบาย microtask และ fake timer พร้อม `tester.runAsync` เปิดโอกาสให้ async งานจริงเดินต่อ
4. รอ reset จบจริง และมีขอบเขตเวลาจริง 10 วินาทีเพื่อให้ cleanup ที่เสีย fail แทนการค้างไม่มีกำหนด

แก้ lifecycle ของ [ActiveOwner](../../lib/core/ownership/active_owner.dart) ประกอบด้วย:

- `onCancel` รอ source cleanup ได้ แต่ไม่รอ `controller.close()` ของตัวเอง เพื่อเลี่ยงวงจรรอ
- การสลับ owner เปิด stream ใหม่ทันที ใช้ generation/disposed guard กัน event ของ owner เก่า
- เก็บ Future การ cancel ไว้รอใน cleanup แทนการปล่อย resource cleanup ทิ้งไป
- ลงทะเบียน disposer เมื่อมี listener จริง เพื่อให้ binding ที่ยังไม่มี listener ไม่ขวาง owner shutdown

## แนวทางที่ลองแล้วและข้อจำกัดของหลักฐาน

- ปล่อย inner cancellation ด้วย `unawaited` อย่างเดียวไม่แก้การค้างใน Bloc/Drift teardown และไม่รับประกันว่า resource cleanup จบ
- Serialize การเปลี่ยนวันที่โดยรอ cancellation ก่อนเปิด stream ใหม่เคยทำให้ DayCubit test เรื่อง event เก่ามาช้าค้าง จึงใช้การสลับทันทีพร้อม generation guard
- สร้าง DayCubit ล่วงหน้าใน `setUp` ไม่ทำให้ test เดิมจบ
- Pump ใน `tearDown` ชั้นนอกเจอ assertion `inTest` เป็น false ต้องลงทะเบียน cleanup ภายใน widget-test callback
- Pump เฉพาะ microtask ยังเหลือ Drift timer ค้าง ต้องส่ง `Duration.zero` อย่างชัดเจน
- การ bypass `ActiveOwner.bind()` เป็นข้อเสนอสำหรับแยกสาเหตุจากรายงานเริ่มต้น ไม่ได้ใช้เป็นหลักฐานยืนยันหรือเป็นวิธีแก้สุดท้ายของรอบนี้

## Widget test รอ Drift `watch().first` ก่อน pump

อีกอาการหนึ่งที่อยู่ในกลุ่มเดียวกันคือ test เริ่มทำงานแล้วค้างที่ `await repository.watch...().first` ก่อนจะ pump widget/fake clock แม้ query และ owner scope จะถูกต้อง ตัว initial emission ของ Drift stream อาจต้องพึ่งงานที่ถูก schedule ไว้ จึงไม่ควรให้ presentation test รอ stream ตรง ๆ โดยไม่ขยับ binding

ถ้า assertion นั้นซ้ำกับ data/repository tests และ UI ถัดไปยืนยันข้อมูลชุดเดียวกันอยู่แล้ว ให้ตัด assertion stream ที่ซ้ำออกจาก widget test เพื่อให้ test รับผิดชอบเฉพาะ presentation behavior หากจำเป็นต้องรอ stream จริงใน widget test ให้เริ่ม Future ก่อน แล้ว pump/run async ตาม pattern ของ fixture แทนการ `await ...first` ตรง ๆ

เคสนี้พบซ้ำใน `offline_session_app_test.dart` ระหว่าง Auth Ticket 05: test พิสูจน์ offline UI อยู่แล้ว แต่มี repository `watchAll().first` ก่อน pump ซึ่งทำให้ full suite ค้างโดยไม่มี assertion fail

พบซ้ำ 2026-12-06 (pop-bento ticket 11) ในเทสต์โฟลว์จริงของ `sub_widgets_test.dart` ที่ `await getIt<SubscriptionRepository>().watchAll().first` หลังบันทึกผ่านฟอร์ม เพื่อดูว่า `icon` ลงฐานข้อมูล รันเดี่ยวค้างจน `timeout 300` ตัด ("did not complete") แก้โดยตรวจจากการ์ดแทน การ์ดอ่านจาก stream ของฐานข้อมูลผ่าน cubit ไอคอนบนการ์ดจึงพิสูจน์ว่าบันทึกลงจริงแล้ว รันแล้วจบใน 1 วินาที

พบซ้ำอีกครั้งระหว่าง pop-bento ticket 08 (2026-12-06): เทสต์แอปเต็มใน `time_widgets_test.dart` ที่ `await getIt<EventRepository>().watchBetween(day, day).first` หลังบันทึกนัด ค้างจน `flutter test` จบเองเมื่อครบ 10 นาที (`--timeout 120s` ไม่ช่วย) แก้โดยตรวจจากสิ่งที่จอแสดงและ `DayCubit.state.date` แทนการอ่านสตรีมในเทสต์

## อาการใกล้เคียง: ตัวเทสต์ await การยกเลิก StreamSubscription (2026-12-06)

พบตอนทำ notification ticket 01: เทสต์ของ `ReminderScheduler` ใน `testWidgets` ที่จบด้วย `await scheduler.close()` (ข้างในคือ `await subscription.cancel()`) ไม่จบเลย `--timeout 30s` ไม่ช่วย ต้องให้ `timeout` ของคำสั่งข้างนอกตัด

ยืนยันด้วยเทสต์ทดลองที่ไม่มี Drift, GetIt หรือวิดเจ็ตเลย (Flutter 3.44.0, Windows):

| ตัวเทสต์ | ผล |
| --- | --- |
| `testWidgets`: `listen` แล้ว `await sub.cancel()` | ไม่จบ ทั้งที่ `print` หลังบรรทัดนั้นขึ้น — ตัวเทสต์วิ่งจนจบแต่เทสต์ไม่จบ |
| `testWidgets`: `await sub.cancel()` แล้ว `await tester.pump()` | ไม่จบ |
| `testWidgets`: `await sub.cancel()` แล้ว `await controller.close()` | ไม่จบ |
| `testWidgets`: broadcast controller แล้ว `await sub.cancel()` | ไม่จบ |
| `testWidgets`: `unawaited(sub.cancel())` แล้ว `await tester.pump()` | จบ |
| `testWidgets`: สร้าง `Timer` 15 ชั่วโมงแล้ว `cancel()` | จบ |
| `test()` ธรรมดา: ขั้นตอนเดียวกับเทสต์แรกของ scheduler | จบ |

สาเหตุยังไม่ยืนยัน ข้อสันนิษฐาน: `cancel()` คืน Future ที่เสร็จแล้วซึ่งสร้างนอกโซนเวลาปลอม การ `await` มันในโซนเวลาปลอมทิ้งงานค้างที่ binding รอไม่จบ

วิธีที่ใช้: โค้ดที่ต้องเลื่อนเวลาในเทสต์ให้ฉีดตัวสร้าง `Timer` เข้ามา (`TimerFactory` ของ `ReminderScheduler`) แล้วเทสต์ด้วย `test()` ธรรมดากับตัวจับเวลาปลอมที่เทสต์สั่งยิงเอง ไม่ต้องใช้ `testWidgets` หรือเพิ่มแพ็กเกจ `fake_async` ส่วนเทสต์แอปเต็มที่ปิด cubit ผ่าน `getIt.reset()` ยังใช้ `appTestWidgets` ได้ตามเดิม เพราะ teardown ของมันวน `pump(Duration.zero)` กับ `runAsync`

ตรวจซ้ำ:

```bash
timeout 300 .fvm/flutter_sdk/bin/flutter test test/features/reminders/application/reminder_scheduler_test.dart --timeout 30s
```

## Windows: sqlite3.dll ถูกล็อก

อาจเจอ `PathAccessException: Deletion failed, build/native_assets/windows/sqlite3.dll (Access is denied, errno = 5)` เมื่อ `flutter_tester.exe` ยังโหลด DLL อยู่ ให้ตรวจ process และ command line ว่าเป็น test ที่ค้างของโปรเจกต์นี้ แล้วหยุดเฉพาะ process นั้นก่อนรันใหม่

DLL lock อาจเป็นผลตามมาจาก test ไม่จบ อย่าใช้การลบ build ซ้ำเป็นหลักฐานว่าแก้ lifecycle แล้ว อาการ lock ที่ยังอยู่หลัง test จบต้องตรวจแยกตาม process ที่ถือไฟล์จริง

พบซ้ำ 2026-12-06 (pop-bento ticket 12) ด้วยสาเหตุที่ไม่เกี่ยวกับเทสต์: ใน PowerShell ส่งผลของ `fvm flutter test` เข้า `Select-Object -First N` แล้ว pipeline หยุดทันทีที่ได้ครบ N บรรทัด `flutter` ถูกตัด แต่ `flutter_tester.exe` ที่มันเปิดไว้ค้างอยู่ (parent หายไปแล้ว) และถือ DLL ไว้ คำสั่งถัดไปล้มด้วย `PathAccessException` ทันที ให้กรองผลด้วย `Select-String` ทั้งก้อนหรือเก็บเป็น `Out-String` ก่อน อย่าตัดด้วย `-First` · ตรวจหา process ค้างด้วย

```powershell
Get-CimInstance Win32_Process -Filter "Name='flutter_tester.exe'" |
  ForEach-Object { "$($_.ProcessId) parentAlive=$([bool](Get-CimInstance Win32_Process -Filter "ProcessId=$($_.ParentProcessId)")) $($_.CreationDate)" }
```

ตัวที่ parent หายแล้วและ command line ชี้ `chronoshifts\.dart_tool` คือตัวที่ค้างของโปรเจกต์นี้ หยุดเฉพาะตัวนั้น

## ไฟล์สำหรับตรวจต่อ

- [Fixture cleanup](../../test/helpers/app_widget_fixture.dart)
- [ActiveOwner.bind / close](../../lib/core/ownership/active_owner.dart)
- [DayCubit](../../lib/features/time/presentation/cubit/day_cubit.dart)
- [EventRepositoryImpl](../../lib/features/time/data/repositories/event_repository_impl.dart)
- [GetIt registrations และ disposers](../../lib/core/di/injection.dart)
- [Time widget tests](../../test/features/time/presentation/time_widgets_test.dart)
- [DayCubit tests](../../test/features/time/presentation/day_cubit_test.dart)
- [Ownership regression tests](../../test/core/ownership/local_ownership_test.dart)

## การตรวจยืนยัน

รัน test เดิมด้านบนก่อน แล้วตรวจทั้งชุดด้วย SDK รุ่นของโปรเจกต์:

```powershell
fvm flutter test --coverage
fvm dart run tool/check_coverage.dart
fvm flutter analyze
```

ผลรอบที่แก้: **458 tests ผ่าน**, **coverage 97.5%** ผ่านเกณฑ์ 80%, **analyze ไม่มี issue** และ process ของ test จบ ผลนี้เป็นผลของ working tree ณ รอบนั้น ไม่ใช่การรับรองโค้ดในอนาคต และไม่มี commit hash อ้างอิงจากรอบแก้

Regression ครอบคลุมการ cancel stream, cleanup ที่ยังไม่เสร็จ, binding ที่ยังไม่มี listener, การสลับ owner ก่อน cleanup เก่าจบ และการกัน event ของ owner เก่าที่อยู่ในคิว
