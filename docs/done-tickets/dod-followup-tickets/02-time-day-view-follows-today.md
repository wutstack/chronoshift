# 02: มุมมองวันของ Time เลื่อนตามวันใหม่เมื่อข้ามวัน

**What to build:** แก้ข้อสังเกต 3 ของ [`v1-dod-android-smoke.md`](../tickets/v1-dod-android-smoke.md) ตามที่เจ้าของงานเลือก (ทางเลือก Time-2, 2026-12-05) ถ้ามุมมอง "วันนี้"/"นัดหมาย" ของ Time เปิดวันนี้อยู่ แล้วข้ามวัน (เปิดแอปค้างข้ามเที่ยงคืน หรือกลับมาจากเบื้องหลังในวันใหม่) ให้เลื่อนเป็นวันใหม่เอง ถ้าผู้ใช้เลือกวันอื่นไว้เอง ให้คงวันนั้นไว้พร้อมปุ่ม "กลับมาวันนี้" เหมือนเดิม

**Blocked by:** —

**Status:** done (2026-12-05) · โค้ด `8d43beb` · ผ่าน Android smoke ([ผล smoke](02-time-day-view-follows-today-android-smoke.md))

- [x] `DayCubit.followToday(today)` จำวันนี้ครั้งล่าสุดที่รู้ ถ้าวันที่ที่เปิดอยู่คือวันนั้นก็เลื่อนไปวันใหม่และฟังนัดของวันใหม่ ถ้าไม่ใช่ก็ไม่ทำอะไร เลื่อนออกไปแล้วกลับมาวันนี้เองก็นับว่าเปิดวันนี้อยู่
- [x] `AppShell` ฟัง `TodayCubit` แล้วเรียก `followToday` เมื่อวันของนาฬิกาเปลี่ยน ใช้นาฬิกาของ Today ตัวเดียว ซึ่งเดินทุกต้นนาทีแม้หน้าที่เห็นอยู่เป็น Time และอ่านใหม่ตอนแอปกลับมาจากเบื้องหลัง ไม่เพิ่มตัวจับเวลาตัวที่สอง (ดู `docs/troubleshooting/timer-pending-after-widget-tree-disposed.md`)
- [x] แก้ `docs/spec-v1.md` (กติกาของ Lens Time) และ `CONTEXT.md` หัวข้อ Time
- [x] `flutter analyze` สะอาด · tests ผ่าน · coverage ≥ 80%
- [x] Android smoke ([ผล](02-time-day-view-follows-today-android-smoke.md)): เปิด Time มุมมองนัดหมายของวันนี้ค้างไว้ แล้วตั้งนาฬิกาเครื่องข้ามเที่ยงคืน (ทั้งตอนแอปอยู่หน้าจอและตอนอยู่เบื้องหลัง) ดูว่าเลื่อนเป็นวันใหม่ จากนั้นเลือกวันอื่นไว้แล้วข้ามวันอีกรอบ ดูว่ายังอยู่วันที่เลือก

**หลักฐาน (2026-12-05):**

- เทสต์: `test/features/time/presentation/day_cubit_test.dart` กลุ่ม `followToday` 6 เทสต์ · `test/features/today/presentation/today_page_test.dart` กลุ่ม "มุมมองวันของ Time ข้ามวัน" 3 เทสต์ (ข้ามเที่ยงคืนตอนเปิดค้าง, กลับมาจากเบื้องหลัง, ผู้ใช้เลือกวันอื่นไว้)
- พิสูจน์ว่าเทสต์จับได้จริง: ถอดตัวฟังใน `AppShell` ออก (2 ล้ม), ให้ `followToday` เลื่อนเสมอ (2 ล้ม)
- เทสต์กลับมาจากเบื้องหลังต้อง `pumpAndSettle` หลังสั่ง resume เหมือนเทสต์เดิมของ Today เพราะ resume สั่งรีเฟรช session ด้วย ถ้า `pump` ครั้งเดียวจะเจอ `A Timer is still pending even after the widget tree was disposed`
- `flutter analyze`: No issues found · `flutter test --coverage` ทั้งชุด: +1087 ~2 All tests passed · `dart run tool/check_coverage.dart`: 95.7% · `day_cubit.dart` 37/37 บรรทัด, `app_shell.dart` 105/105 บรรทัด

**อ้างอิง:** `docs/spec-v1.md` หัวข้อ "กติกาโดเมนที่ต้องบังคับในชั้น domain" (ข้อ Lens Time) · `lib/features/today/presentation/cubit/today_cubit.dart`
