# ChronoShift

แอปจัดการงานและเวลาส่วนตัว (ภาษาไทย) — ข้อมูลชุดเดียว เปิดมาเจอ **Today**
(งาน นัดหมาย และค่าบริการของวันนี้) แล้วมองต่อผ่านสามมุม:
**Space** (งานตามโปรเจกต์) · **Time** (ไทม์ไลน์กับรายวัน) · **Sub** (ค่าบริการรายรอบ)

ทำงานบนเครื่องเป็นหลัก ไม่ต่อเน็ตก็ใช้ได้ครบ เริ่มใช้แบบ Guest ได้ทันที
เข้าสู่ระบบด้วย Google เพื่อซิงก์ข้ามเครื่องได้ตามต้องการ — เหตุผลอยู่ใน [`docs/adr/`](docs/adr)
ขอบเขตอยู่ใน [`docs/spec-v1.md`](docs/spec-v1.md), [`docs/spec-auth.md`](docs/spec-auth.md),
[`docs/done-tickets/syncrls-tickets/spec.md`](docs/done-tickets/syncrls-tickets/spec.md)
และ [`docs/done-tickets/today-tickets/spec.md`](docs/done-tickets/today-tickets/spec.md)

## เริ่มต้น

ต้องใช้ **Flutter 3.44.0** (ตรงกับที่ CI ใช้) โปรเจกต์นี้ใช้ [fvm](https://fvm.app)
เลือกเวอร์ชันให้ ถ้าใช้ fvm อยู่แล้วเติม `fvm` นำหน้าคำสั่งทั้งหมดข้างล่างได้เลย

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```

> **Windows**: ถ้า `flutter run` ฟ้อง `Building with plugins requires symlink support`
> ให้เปิด Developer Mode ก่อน (`start ms-settings:developers`) — เฉพาะตอน build
> ลงเครื่อง ส่วน `flutter test` รันได้โดยไม่ต้องเปิด

## คำสั่งที่ใช้บ่อย

```bash
# สร้างโค้ดใหม่หลังแก้คลาส freezed หรือตาราง drift
dart run build_runner build --delete-conflicting-outputs

# ระหว่างแก้โค้ดต่อเนื่อง ให้มันเฝ้าสร้างให้เอง
dart run build_runner watch --delete-conflicting-outputs

flutter analyze                 # lint (very_good_analysis)
flutter test                    # เทสต์ทั้งหมด
flutter test path/to/file_test.dart   # เฉพาะไฟล์เดียว
```

## Coverage

เกณฑ์คือ **80% ของโค้ดที่เขียนเอง** ไฟล์ที่ codegen สร้างกับ `main.dart`
ไม่ถูกนับ (ดูรายการยกเว้นใน `tool/check_coverage.dart`)

```bash
flutter test --coverage
dart run tool/check_coverage.dart      # บอกว่าผ่านไหม และไฟล์ไหนยังขาด
```

อยากดูเป็นหน้าเว็บก็ `genhtml coverage/lcov.info -o coverage/html` (ต้องมี lcov)

## CI

[`.github/workflows/ci.yml`](.github/workflows/ci.yml) รันทุก push เข้า `main`
และทุก pull request ตามลำดับ: `pub get` → `build_runner` → `analyze` →
`test --coverage` → เกณฑ์ coverage — ตกข้อไหน job แดงทันที

ไฟล์ที่ codegen สร้าง (`*.g.dart`, `*.freezed.dart`, `*.drift.dart`)
ไม่ได้ commit ลง git จึงต้องให้ CI สร้างเองก่อน analyze เสมอ

อีก job คือ `database-tests` รันเทสต์ pgTAP และ contract test ของการซิงก์กับ Supabase
ที่เปิดในเครื่องของ CI ถ้ารันเองในเครื่องต้องเปิด Docker Desktop และ `supabase db reset` ก่อน
ดู [`docs/troubleshooting/contract-test-pkce-async-storage.md`](docs/troubleshooting/contract-test-pkce-async-storage.md)

## แผนงาน

ตั๋วงานที่ปิดแล้วอยู่ใน [`docs/done-tickets/`](docs/done-tickets) (v1, Auth/Account, Phase 2 foundation,
หน้า Today + ปรับหน้าตา ซึ่งดีไซน์ยังเป็นทิศทางชั่วคราว) ตอนนี้ยังไม่มีชุดตั๋วที่เปิดอยู่
สถานะล่าสุดและขั้นต่อไปอยู่ใน [`docs/NEXT.md`](docs/NEXT.md)
กติกาสำหรับ agent ที่มาทำต่ออยู่ใน [`AGENTS.md`](AGENTS.md) และคำศัพท์ของโดเมน
อยู่ใน [`CONTEXT.md`](CONTEXT.md)
