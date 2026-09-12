# 01: โครงแอป ธีม เราต์ และ shell พร้อม splash

**What to build:** เปิดแอปบน Android แล้วเห็น splash เล่นอนิเมชันจุดเขียว/น้ำเงินกับคำว่า ChronoShift ประมาณ 2 วินาที แล้วเข้าหน้า Space ที่มีหัวข้อ "งานของฉัน" กับคำบรรยายใต้หัวข้อที่เปลี่ยนตาม Lens แถบล่างสลับ Space / Time / Sub ได้พร้อม haptic และปุ่ม + ที่เปลี่ยนสีตาม Lens (ยังกดแล้วไม่มีอะไรเกิดขึ้น) สลับธีมสว่าง/มืดตามระบบได้ ยังไม่มีข้อมูลจริง แต่ละ Lens แสดง empty state ของตัวเอง

**Blocked by:** None (can start immediately)

**Status:** needs-decision

- [ ] เพิ่ม dependency: flutter_bloc, get_it, go_router, freezed_annotation, intl, flutter_localizations, shared_preferences, drift + sqlite3_flutter_libs + path_provider + path, uuid; dev: build_runner, freezed, drift_dev, bloc_test, mocktail, very_good_analysis — ไม่เพิ่มตัวอื่นนอกรายการนี้ (url_launcher เพิ่มได้ที่ ticket 08 เท่านั้น)
  - **Audit note:** implementation ปัจจุบันใช้ `drift_flutter` และรับ `sqlite3_flutter_libs`/`path_provider`/`path` แบบ transitive แทนการประกาศ direct dependency ตามข้อความเดิม จึงคงข้อนี้ไว้เป็น `[ ]` จนกว่าจะตัดสินว่า implementation ปัจจุบันถือว่า supersede requirement เดิมหรือควรแก้ dependency ให้ตรง ticket
- [x] ฟอนต์ **Anuphan** (Google Fonts, OFL) ตามดีไซน์ — โหลดไฟล์ .ttf ใส่ `assets/fonts` แล้วประกาศใน pubspec **ห้ามใช้แพ็กเกจ google_fonts** เพราะมันโหลดฟอนต์ตอนรันไทม์ ซึ่งขัดกับ offline-first
- [x] ไอคอน: ใช้ Material Icons แบบ outlined/rounded ที่ใกล้เคียงกับไอคอนในดีไซน์ **ไม่ต้องแปลง SVG 28 ตัวใน `ui.jsx` เป็น CustomPainter** วาดเองเฉพาะตัวที่ Material ไม่มีของใกล้เคียงจริง ๆ
- [x] `analysis_options.yaml` include very_good_analysis, ใส่ `analyzer: exclude:` ตัดไฟล์ที่ codegen สร้าง (`*.g.dart`, `*.freezed.dart`, `*.drift.dart`) และ `flutter analyze` ผ่านสะอาด — ถ้ามีกฎที่รบกวนงานแอป (เช่น การบังคับ doc comment ของสมาชิก public) ให้ปิดเฉพาะกฎนั้นพร้อมคอมเมนต์เหตุผล
- [x] `.gitignore` ตัดไฟล์ที่ codegen สร้างออก (จะให้ CI รัน build_runner เองใน ticket 02)
- [x] AppTheme ให้ ThemeData ทั้ง light และ dark จาก token ใน `spec/project/app/data.jsx` (สีพื้น/พื้นผิว/เส้น/ตัวอักษร/เงา/มุมโค้ง) โดยไม่มีสีหรือขนาดตัวอักษร hardcode ใน widget
- [x] จานสีของข้อมูล (หกสีโปรเจกต์ + สีกล่องเข้า + เจ็ดสีหมวดหมู่ Sub + accent ของสาม Lens) อยู่ที่เดียวใน `core/theme` อ้างถึงด้วย id
- [x] **ธีมมืดใช้ accent ผสมความโปร่งใส ไม่ใช่สี soft ของธีมสว่าง** (ต้นแบบใช้ `hex + '24'` และสลับเฉดตัวอักษรจาก deep เป็น hex) — ให้ AppTheme จ่ายคู่สีนี้ให้ ไม่ใช่ให้วิดเจ็ตเช็ก isDark เอง
- [x] MaterialApp.router ตั้ง localizationsDelegates + supportedLocales เป็น th และเรียก `initializeDateFormatting('th')` ก่อน runApp
- [x] **แถบล่างใช้ `StatefulShellRoute.indexedStack` สามสาขา** (space / time / sub) — header, แถบล่าง และ FAB สร้างครั้งเดียวที่ shell และแต่ละ Lens จำ state กับ scroll position ของตัวเองตอนสลับไปมา; `/splash` เป็น route นอก shell และเป็นหน้าเริ่มต้น
- [x] มุมมองย่อยของ Time (ไทม์ไลน์/วัน) และวันที่ที่เปิดค้างอยู่เป็น state ของ bloc ไม่ใช่ route
- [x] ปุ่ม + บน shell ส่งงานตาม Lens ที่เปิดอยู่ (Space → งาน, Time → นัดหมาย, Sub → บริการ) — ticket นี้วางกลไกส่งงานไว้ ส่วนฟอร์มจริงมาที่ ticket 04 / 08 / 10
- [ ] get_it: cubit ระดับ shell (ธีม, ตัวกรองโปรเจกต์ของ Space) เป็น lazy singleton เพราะต้องอยู่ข้าม Lens; bloc ของแต่ละหน้าเป็น factory
  - **Audit note:** implementation ปัจจุบันยกระดับ `ProjectsCubit`, `TasksCubit`, `DayCubit`, `SubscriptionsCubit` และ state ที่ shell/FAB ใช้ร่วมกันเป็น lazy singleton ด้วย ไม่ได้เป็น factory ตามข้อความเดิม จึงคง `[ ]` จนกว่าจะตัดสินว่า architecture ปัจจุบัน supersede requirement เดิมหรือควรแยก lifecycle กลับ
- [x] ตัวช่วยฟอร์แมตวันที่ตัวเดียวใน core: วันเดี่ยว ("9 มิ.ย."), ช่วงวันที่แบบย่อ ("9–14 มิ.ย.", "30 พ.ค. – 4 มิ.ย."), วันที่เต็มแบบ พ.ศ. และชื่อวันภาษาไทย — เก็บ/คำนวณเป็น ค.ศ. บวก 543 เฉพาะตอนแสดงผล และ **ห้าม cache "วันนี้" ไว้ในตัวแปรระดับโมดูล**
- [x] `android:label` เป็น "ChronoShift"
- [x] unit test ครอบตัวช่วยฟอร์แมตวันที่ทุกรูปแบบ รวมช่วงข้ามเดือน ข้ามปี และวันเดียว
- [x] widget test: splash เปลี่ยนไป `/space` เมื่อครบเวลา, แตะแถบล่างแล้ว Lens เปลี่ยนโดยที่ Lens เดิมยังจำ state ไว้, ปุ่ม + เปลี่ยนสีตาม Lens, และ pump ทั้งธีมสว่างและมืด (ให้ทั้งสอง ThemeData ถูกรันจริงเพื่อให้ผ่าน gate ของ ticket 02)
- [x] เคารพ MediaQuery.disableAnimations: ข้ามอนิเมชัน splash แล้วเข้า Space เลย

**ดีไซน์อ้างอิง:** `app.jsx` → `StatusBar` `ModeBadge` `BottomNav` `Splash` (ข้าม `Login`) · `data.jsx` → `LIGHT` `DARK` `RADII` `SPACE` `TIME` `SUB` `TH_MONTH` `TH_DOW` `fmtDay` `fmtRange` · `ui.jsx` → `haptic` `RevealView` · `Space Time.html` → บรรทัด `font-family`

**เสร็จเมื่อ:** `flutter analyze` สะอาด · `flutter test` ผ่านทั้งหมด · coverage ยัง ≥ 80%
