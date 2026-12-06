# 01: ฐานของ theme — สี ฟอนต์ มุมโค้ง และการเคลื่อนไหว

**What to build:** เปลี่ยน token ใน `core/theme` เป็นชุด Pop Bento ทั้งธีมมืดและสว่าง ได้แก่ พื้นและตัวอักษร สีประจำ Lens สีสถานะ สีโปรเจกต์และหมวดหมู่ ฟอนต์ Prompt สำหรับหัวข้อและตัวเลข มุมโค้ง และ token การเคลื่อนไหวพร้อมตัวช่วยที่เคารพการลดการเคลื่อนไหว ทุกจอเปลี่ยนสีตามทันทีโดยยังไม่แก้โครงหน้า จบแล้วทุก Lens ต้องใช้งานได้ ไม่ล้น และ contrast ผ่าน

**Blocked by:** —

**Status:** done (2026-12-05)

- [x] token พื้นและตัวอักษรทั้งสองธีมตามตารางใน `spec.md` หัวข้อ Theme โดยใช้ชื่อฟิลด์เดิมของ `AppTokens`
- [x] สีประจำ Lens: Today เหลือง, Space เขียวมะนาว, Time ฟ้าม่วง, Sub ชมพู พร้อมสีตัวอักษรบนพื้นมืดและ `deep` สำหรับพื้นสว่าง Today มี accent แล้ว (ADR-0009) แต่ยังไม่มีสีข้อมูล
- [x] สีสถานะและชิปสถานะทั้งสองธีมตาม spec ข้อความบนชิปเหมือนเดิม
- [x] `projectColors` เปลี่ยน `hex` โดยคง id เดิม `soft` / `deep` / `light` ผ่าน 4.5:1 และสีของหมวดหมู่ Subscription ปรับเข้าชุด โปรเจกต์ที่มีอยู่เปลี่ยนสีเองโดยไม่แก้ข้อมูล
- [x] การ์ด "ถัดไป" ใช้พื้นทึบสี Time ลบ `heroGradient` และ token ชั่วคราวที่ไม่มีที่ใช้แล้ว อัปเดตหัวข้อ "ค่าที่เป็นดีไซน์ชั่วคราว" ต้นไฟล์ `app_tokens.dart` ให้ชี้ไป ADR-0009
- [x] ฟอนต์ Prompt 600/700/800 เป็นไฟล์ใน `assets/fonts` พร้อมไฟล์ OFL ของ Prompt ประกาศใน `pubspec.yaml` ไม่เพิ่มแพ็กเกจ บทบาทตัวอักษรทั้งหมดนิยามใน `TextTheme` ของ `AppTheme` วิดเจ็ตไม่ระบุขนาดเอง
- [x] มุมโค้งเป็น token ตาม spec (`radiusCard` 22 คงเดิม, เพิ่มค่าของ bento/การ์ดเด่น 28, sheet 32, ช่องกรอก 18, ปุ่มหลัก 20, pill แถบล่าง 30, ช่องที่เลือก/ปุ่ม + 24)
- [x] token การเคลื่อนไหวทุกตัวในตารางของ spec พร้อม curve และตัวช่วยเดียวที่คืน `Duration.zero` เมื่อ `MediaQuery.disableAnimationsOf` เป็นจริง ย้ายการใช้ `motionTick` / `motionCollapse` เดิมมาผ่านตัวช่วยนี้
- [x] `contrast_test` ครอบทุกคู่ใหม่ทั้งสองธีม: ตัวอักษร 4.5:1, ขอบตัวควบคุมและเครื่องหมาย 3:1 รวมตัวอักษร `#0D0D12` บนสีทุก Lens และสีโปรเจกต์ทุกสี
- [x] ทุก Lens แผงตั้งค่า และหน้าบัญชีไม่มี overflow ที่ 320/360 × 1.0/1.3 รวม `TextScaler` แบบไม่เป็นเส้นตรง (ฟอนต์จริง) และ `ui_regression_test.dart` เดิมผ่าน
- [x] ไม่มีสีหรือขนาดตัวอักษร hardcode ใหม่ในวิดเจ็ต
- [x] Android smoke: ทุก Lens ธีมมืด/สว่าง ตัวอักษร 1.3 เท่า
- [x] `flutter analyze` สะอาด · tests ผ่าน · coverage ≥ 80%

**หลักฐาน (2026-12-05):**

- `flutter analyze` ทั้งโปรเจกต์: No issues found · `flutter test --coverage --timeout 60s`: +1109 ~2 All tests passed · `dart run tool/check_coverage.dart`: 95.8%
- โค้ด: ค่าทั้งหมดอยู่ใน `lib/core/theme/app_palette.dart`, `app_tokens.dart`, `app_theme.dart` — ตัวช่วย `context.motion(...)` (`MotionContext` ใน `app_tokens.dart`) และ `displayFontFamily` (`app_theme.dart`)
- เทสต์ใหม่: `test/core/theme/app_theme_test.dart` (บทบาทที่ใช้ Prompt/Anuphan ทั้งสองธีม, น้ำหนัก Prompt มีไฟล์รองรับ, `context.motion` ปกติ/ลดการเคลื่อนไหว) · `contrast_test.dart` เพิ่ม 3 ตัวต่อธีม (ตัวอักษรเกือบดำบนพื้นทึบสีสดทุกสี, สีของ Lens เป็นตัวอักษรบนพื้นของธีม, ขอบตัวควบคุมบนทุกพื้น) และเขียนเทสต์การ์ด "ถัดไป" ใหม่สำหรับพื้นทึบ
- เทสต์เดิมที่แก้ให้ตรงค่าใหม่: `app_test.dart` (สีพื้นของสองธีม, ธีมมืดใช้สีสดเป็นตัวอักษรบนพื้นอ่อนได้ตรง ๆ แทนที่จะต้องสว่างขึ้น), `subscription_summary_card_test.dart` (`subSummaryInk` ธีมมืด), `time_widgets_test.dart` (หาเครื่องหมายวันนี้บนไทม์ไลน์จากสี Time ใหม่)
- เทสต์ที่ใช้ฟอนต์จริงย้ายมาโหลดผ่าน `test/helpers/app_fonts.dart` ซึ่งโหลดทั้ง Anuphan และ Prompt (`ui_regression_test.dart`, `auth_widgets_test.dart`, `today_page_test.dart`, `today_sections_test.dart`)
- พิสูจน์ว่าเทสต์จับได้จริง: `controlBorder` ธีมสว่างเป็น `#8F8DA0` ตามตารางเดิมใน spec → "ขอบของตัวควบคุม…" ล้ม · `inkOnAccent` กลับเป็นขาว → 10 ล้ม · ไม่ใส่ Prompt หลังสร้าง `ThemeData` → "หัวข้อและตัวเลขใช้ Prompt…" ล้มทั้งสองธีม · `heroInk2` ทึบ 80% → การ์ด "ถัดไป" ล้มทั้งสองธีม (4.43:1)
- `flutter build apk --release --split-per-abi --target-platform android-x64` ผ่าน (24.6MB)
- Android smoke ตาม [01-theme-foundation-android-smoke.md](01-theme-foundation-android-smoke.md) — PASS หลังแก้ 1 จุดที่ smoke เจอ

**สิ่งที่ทำต่างจาก spec / ตัดสินใจระหว่างทำ:**

- `controlBorder` ธีมสว่างเป็น `#7C7A90` ไม่ใช่ `#8F8DA0` ค่าเดิมได้ 2.7:1 บนพื้น `inset` แก้ตารางใน `spec.md` แล้ว
- `heroInk2` เป็น `#0D0D12` ทึบ 90% และ `heroSunk` เป็นดำ 14% ทับพื้นสี Time ที่ 80% ตัวอักษรรองได้ 4.43:1 บนพื้นจม ส่วน `heroButtonInk` เป็นสี Time บนปุ่มพื้น `heroInk`
- `inkOnAccent` เป็นเกือบดำ `#0D0D12` ทั้งสองธีมตามดีไซน์ จุดที่เคยวางตัวอักษรขาวบน `timeAccent.deep` (ชิป "ไปวันนี้" และเลขวันนี้บนไทม์ไลน์, ปุ่มเข้าประชุม) เปลี่ยนเป็นพื้น `timeAccent.hex` และ `inkOnFill` เลือกระหว่างเกือบดำกับขาวตัวที่ contrast สูงกว่า สีเข้มที่ผู้ใช้กำหนดเองจึงยังได้ตัวขาว
- `onSecondary` / `onTertiary` / `onError` ของ `ColorScheme` ใช้ `inkOnFill` แทนขาวตายตัว
- `radiusStatusChip` เป็น 999 (pill) ตาม "ชิป 999" ของ spec ส่วนการ์ดเด่น (`radiusTile` 28) ใช้กับการ์ด "ถัดไป" แล้ว ที่เหลือมาใน ticket ของแต่ละจอ
- บทบาท Prompt: `displayLarge` 64, `displayMedium` 52, `displaySmall` 30, `headlineLarge` 34, `headlineSmall` 20 เป็นบทบาทใหม่ที่จอยังไม่ได้ใช้ ส่วน `headlineMedium` (ชื่อแบรนด์บน splash) และ `titleLarge` (หัวข้อ Lens) ย้ายมาเป็น Prompt ขนาดเดิม `titleMedium` ยังเป็น Anuphan เพราะใช้กับชื่อในการ์ดและหัวข้อ dialog `ThemeData.fontFamily` ทับฟอนต์ทุกบทบาทตอนสร้าง จึงใส่ Prompt ทีหลังด้วย `copyWith`
- token การเคลื่อนไหวเพิ่ม `motionCollapseHold` 650ms ตามตาราง แต่การค้างก่อนยุบใน Today เป็นงานของ ticket 02 ตอนนี้การยุบยังใช้ช่วงเดิม (Interval 0.4–1) แค่เปลี่ยนไปใช้ `curveCollapse`
- จาก Android smoke: สีสดบางสี (เขียวมะนาว เหลือง) ต่ำกว่า 3:1 บนพื้นขาว วงความคืบหน้าของโปรเจกต์ในธีมสว่างแทบมองไม่เห็น จุดที่ใช้ `hex` ตรง ๆ เป็นเส้นหรือตัวอักษรบนพื้นของธีมจึงเปลี่ยนเป็น `inkOf` (ผ่าน 3:1 บนทุกพื้นตาม `contrast_test` เดิม): วงความคืบหน้าในการ์ดโปรเจกต์และการ์ดภาพรวมของ Space, ขอบชิปที่เลือกของตัวเลือกโปรเจกต์และหมวดหมู่, แถบสีโปรเจกต์ของนัดใน Time และ Today, คำว่า "Shift" บน splash จุดสีเล็กที่มีชื่อกำกับอยู่ข้าง ๆ คงใช้ `hex`
- ปุ่ม + ของ Today ยังเป็นพื้น `solid` และช่องที่เลือกในแถบล่างยังเป็นพื้นอ่อนของ Lens ตามโครงเดิม การเปลี่ยนเป็นพื้นทึบสีของ Lens อยู่ใน ticket 02

**ดีไซน์อ้างอิง:** artboard "Token ของธีม" และ "Today · ธีมสว่าง" · `spec.md` หัวข้อ Theme · ADR-0009
