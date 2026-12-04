# 02: Lens Today เป็นหน้าแรก + แถบล่างสี่ช่อง

**What to build:** เพิ่ม `Lens.today` เป็นช่องแรกของแถบล่าง และให้ splash เข้า Today หน้า Today แสดงหัวจอวันที่แบบ พ.ศ. พร้อมคำทักทาย ตัวเลขสรุปสามช่อง การ์ดนัดถัดไป และหมวดงานวันนี้ / นัดหมาย / ใกล้ตัดเงิน จาก `TodayDigest` ของ ticket 01 ติ๊กงานเสร็จได้ แตะแถวเพื่อเปิดฟอร์มแก้ไข และแตะหัวหมวดเพื่อไป Lens นั้น แถบล่างเปลี่ยนเป็นไอคอนเหนือชื่อให้สี่ช่องพอบนจอแคบ ปุ่ม + บน Today ใน ticket นี้ยังเปิดฟอร์มงานไปก่อน ตัวเลือกจริงมาใน ticket 03

**Blocked by:** 01

**Status:** done (2026-12-04)

- [x] `Lens.today` (`/today`, `Today`) เป็นค่าแรกของ enum, router มีสาขาใหม่, splash ไป `Lens.today.path`
- [x] Today ไม่มีสีข้อมูลประจำ Lens: ช่องที่ถูกเลือกและปุ่ม + ใช้ token `solid` / `solidFg` / `sunk` ไม่เช็ก `isDark` ในวิดเจ็ต
- [x] ซ่อน Sub: แถบล่างเหลือสามช่อง และถ้าอยู่ที่ Sub ตอนซ่อนให้กลับไป Today, Today ไม่แสดงหมวดบริการและตัวเลขสรุปของบริการ
- [x] `TodayCubit` ฟังสามสตรีม รับนาฬิกาที่ฉีดเข้าไป มีตัวจับเวลารายนาที เปลี่ยนวันเมื่อข้ามเที่ยงคืน และยกเลิกทุกอย่างใน `close()`
- [x] การ์ดนัดถัดไป: นับเวลาถอยหลัง, ออนไซต์แสดงเวลาออกเดินทาง, ออนไลน์ที่มีลิงก์มีปุ่ม "เข้าประชุม" (ใช้ `url_launcher` ที่มีอยู่) และซ่อนเมื่อไม่มีนัดถัดไป
- [x] ติ๊กงานผ่าน cubit/use case เดิมของ Space พร้อม haptic, แตะงาน/นัด/บริการเปิดฟอร์มแก้ไขเดิม
- [x] หัวหมวด: งาน → Space ตัวกรอง "ทั้งหมด", นัดหมาย → Time มุมมอง `นัดหมาย` ที่วันนี้, บริการ → Sub และแถว "อีก N รายการ" ไปที่เดียวกัน
- [x] หน้าว่างทั้งหน้า และข้อความว่างรายหมวด ("วันนี้ไม่มีงานค้าง", "ไม่มีนัดหมายวันนี้") ส่วนหมวดบริการซ่อนเมื่อไม่มีรายการ
- [x] แถบล่าง: ไอคอนเหนือชื่อ ตัวชี้เลื่อนก้อนเดียว พื้นที่เต็มของช่องกดได้ ช่องที่เลือกมี `selected` ใน semantics
- [x] semantics: หัวหมวดเป็น heading, ตัวเลขสรุปอ่านเป็นประโยค, ช่องติ๊กมีชื่องาน
- [x] จอ 320/360 ที่ตัวอักษร 1.0/1.3 ไม่ล้น ทั้ง Today และแถบล่างสี่ช่อง (ฟอนต์จริง)
- [x] แก้เทสต์เดิมที่คาดว่า splash ไป Space หรืออ้างลำดับ Lens ให้ตรงพฤติกรรมใหม่
- [x] Android smoke ตาม [02-today-lens-and-four-slot-nav-android-smoke.md](02-today-lens-and-four-slot-nav-android-smoke.md) — PASS ทั้ง 13 scenario บน Pixel AVD Android 16 หลังแก้ 3 จุดที่ smoke เจอ
- [x] `flutter analyze` สะอาด · tests ผ่าน · coverage ≥ 80%

**หลักฐาน (2026-12-04):**

- `flutter analyze` ทั้งโปรเจกต์: No issues found · `flutter test --coverage --timeout 60s`: +1030 ~2 All tests passed · `dart run tool/check_coverage.dart`: 95.6% (รอบหลังแก้จาก smoke)
- เทสต์ใหม่: `test/features/today/presentation/today_cubit_test.dart` (9), `today_page_test.dart` (20), `today_sections_test.dart` (1) และ `test/core/widgets/text_width_test.dart` (3) — ไฟล์ใหม่ใน `lib/features/today/presentation/` ถูกเทสต์ทุกบรรทัด ยกเว้นการแตะปุ่มเข้าประชุมในการ์ดนัดถัดไป (ปุ่มเดียวกับ Time ซึ่งมีเทสต์อยู่แล้ว)
- พิสูจน์ว่าเทสต์จับได้จริง: เอา `refresh()` ตอนกลับจากเบื้องหลังออก → 1 ล้ม · ไม่ส่งค่าซ่อน Sub เข้า digest → 1 ล้ม · คอลัมน์เวลากลับไปใช้ `scale(40)` → ล้ม · ถอด `container` ของปุ่ม "ดูทั้งหมด" → ล้ม
- `flutter build apk --debug` ผ่าน
- เทสต์เดิมที่คาดว่าแอปเปิดมาที่ Space เปลี่ยนไปใช้ `tapLens(tester, Lens.space)` ใน `test/helpers/app_widget_fixture.dart` เทสต์ที่ตรวจหน้าแรกและการซ่อน Sub เปลี่ยนความคาดหวังเป็น Today ไม่ได้ลบเทสต์ใดทิ้ง

**สิ่งที่ทำต่างจากที่เขียนไว้ตอนวางแผน:**

- ปุ่มท้ายหัวหมวดเป็น "ดูทั้งหมด" ไม่ใช่ชื่อ Lens เพราะชื่อซ้ำกับแถบล่าง (screen reader ได้ยิน "เปิด Space/Time/Sub")
- หัวข้อของ Today เป็นวันที่ (`4 ธ.ค. 2569`) ส่วนวันในสัปดาห์ย้ายไปอยู่คำบรรยายคู่คำทักทาย ไม่งั้นหัวข้อถูกตัดบนจอ 320
- ตัวจับเวลารายนาทีผูกกับอายุของ `TodayPage` ไม่ใช่ของ `TodayCubit` — ดู `docs/troubleshooting/timer-pending-after-widget-tree-disposed.md`
- ย้ายปุ่มเข้าประชุมและการเปิดลิงก์ออกจาก Time ไปที่ `time/presentation/widgets/join_meeting.dart` ให้ Today ใช้ร่วม และเปิด `TaskDoneBox` ของ Space เป็น public พฤติกรรมของ Time และ Space เหมือนเดิม
- ลบ token `dotIdle` ที่ไม่มีใครใช้แล้วหลังแถบล่างเปลี่ยนเป็นไอคอน
- จาก Android smoke: เกณฑ์ความกว้างทั้งแอป 7 จุดเปลี่ยนจาก `TextScaler.scale(ความยาว)` เป็น `scaledLength` เพราะใช้ไม่ได้กับตัวอักษรขยายไม่เป็นเส้นตรงของ Android 14+ — แก้หัวจอ Space ที่ถูกตัดอยู่ก่อนแล้วด้วย (`docs/troubleshooting/nonlinear-font-scale-layout-thresholds.md`)
- จาก Android smoke: ปุ่ม "ดูทั้งหมด" ได้โหนด semantics ของตัวเอง และ `TaskDoneBox` รับ `taskTitle` ให้ช่องติ๊กใน Today บอกชื่องาน (Space อ่านเหมือนเดิม)

**ดีไซน์อ้างอิง (ชั่วคราว):** `mockup.html` สองจอแรก — ในเอกสาร หัวข้อของ Today คือวันที่และคำบรรยายคือคำทักทาย ถ้าภาพขัดกับ `spec.md` ให้ถือ `spec.md`
