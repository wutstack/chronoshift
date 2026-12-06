# 12: ฉลองเคลียร์งานวันนี้ครบ และตรวจการเคลื่อนไหวทั้งแอป

**What to build:** เมื่อผู้ใช้ติ๊กงานสุดท้ายในหมวดงานวันนี้บนหน้า Today ให้มีพลุกระดาษและสติกเกอร์ "เคลียร์งานวันนี้ครบแล้ว!" แล้วไล่ตรวจการเคลื่อนไหวทุกจุดที่ ticket 01–11 เพิ่มว่าใช้ token เดียวกัน สั้นตามที่กำหนด ปิดได้ทั้งหมดเมื่อลดการเคลื่อนไหว และไม่มีอะไรค้างหลังปิดหน้า เป็นใบสุดท้ายของชุด

**Blocked by:** 02, 03, 05, 06, 07, 08, 09, 11

**Status:** done (2026-12-06)

> จาก ticket 08 (2026-12-06): ปฏิทินใช้การเคลื่อนไหวเดิมสามจุด ตารางเดือน `PageEnter(trigger: month)` และรายการของวัน `PageEnter(trigger: date)` (`motionPage`) กับช่องวันที่เลือก `AnimatedContainer` ระยะ `context.motion(motionNav)` curve `curveNavFill` แบบแถบสัปดาห์ (`calendar_view.dart`) เทสต์ลดการเคลื่อนไหวของเปลี่ยนเดือนอยู่ใน `calendar_view_test.dart`

> จาก ticket 09 (2026-12-06): หน้า Sub ไล่รายการขึ้นทีละชิ้นด้วยตัวช่วยใหม่ `core/widgets/rise_in.dart` (`RiseIn`, `staggerSlot`, `staggerTotal` ใช้ `motionPage` / `motionStagger` / `curvePage`) controller ตัวเดียวใน `_SubPageState` เล่นทุกครั้งที่ `TickerMode` ของ Lens เปลี่ยนเป็นเปิด และตอนรายการมาถึงครั้งแรก ห้าชิ้นรวม 500ms (`SubPage.enterSlots`) ลูกศรยุบหมวดยกเลิกแล้วเป็น `AnimatedRotation` ตาม `motionPage` เทสต์ลดการเคลื่อนไหวและปิดหน้ากลางทางอยู่ใน `sub_page_test.dart` กลุ่ม "รายการค่อย ๆ ขึ้น" · ตัวที่ทำงานแบบเดียวกันแต่เขียนแยกยังมี `_Rise` ใน `add_chooser_sheet.dart` และ `_Enter` ใน `app_shell.dart` ตอนตรวจทั้งแอปรวมมาใช้ `RiseIn` ได้

> จาก ticket 11 (2026-12-06): ฟอร์ม Subscription และตัวเลือกไอคอนไม่มีการเคลื่อนไหวของตัวเอง นอกจาก sheet (`motionSheet` ผ่าน `showAppSheet`) และก้อนสีของ `ChoiceRail` ซึ่งสลับทันที (ไม่มี `AnimatedPositioned` แบบ `SegmentToggle`) ตัวเลือกในตัวเลือกไอคอนไม่ไล่ขึ้นตาม `motionStagger` ไอคอนที่เปลี่ยนตอนแอปใส่ให้เปลี่ยนทันที ถ้าจะเพิ่มให้ใช้ token เดิมและเทสต์ลดการเคลื่อนไหว

- [x] พลุกระดาษ 24 ชิ้นด้วย `CustomPainter` + `AnimationController` (`motionCelebrate`) และสติกเกอร์ "เคลียร์งานวันนี้ครบแล้ว!" / "ไปพักได้เลย" ในที่ของหมวดงาน ไม่เพิ่มแพ็กเกจ
- [x] ฉลองเฉพาะเมื่อจำนวนงานในหมวดเปลี่ยนจาก ≥ 1 เป็น 0 เพราะการติ๊กบนหน้านี้ งานหายด้วยเหตุอื่น (เลื่อนวัน ลบ ติ๊กจาก Lens อื่น) ไม่ฉลอง ออกจากหน้าแล้วกลับมาไม่เล่นซ้ำ หมวดงานกลับเป็นข้อความว่างเดิม
- [x] ลดการเคลื่อนไหว: ไม่มีพลุ สติกเกอร์ขึ้นทันที
- [x] semantics ประกาศ "เคลียร์งานวันนี้ครบแล้ว" ครั้งเดียว
- [x] ตรวจทั้งแอป: ทุกการเคลื่อนไหวใช้ token และตัวช่วยของ ticket 01 ไม่มีระยะเวลาหรือ curve ตั้งเองในวิดเจ็ต (ค้นทั้ง `lib/`) ทุกจุดมีเทสต์ว่าลดการเคลื่อนไหวแล้วสถานะสุดท้ายเกิดทันที และไม่มี ticker หรือตัวจับเวลาค้างหลังปิดหน้า
- [x] สรุปรายการการเคลื่อนไหวทั้งหมดของแอปพร้อมที่อยู่ในโค้ดไว้ท้าย ticket นี้ เพื่อให้รอบถัดไปหาเจอ
- [x] Android smoke: ใช้ทุก Lens ทั้งเปิดและปิด "ลบภาพเคลื่อนไหว" ของเครื่อง, ติ๊กงานสุดท้ายของวัน, เครื่องที่ช้า (Profile GPU rendering หรือ `flutter run --profile`) ไม่มีเฟรมกระตุกชัดเจนตอนเปลี่ยน Lens และตอนพลุ — ผ่าน ดู [smoke](12-celebration-and-motion-audit-android-smoke.md)
- [x] `flutter analyze` สะอาด · tests ผ่าน · coverage ≥ 80% — 1989 ผ่าน 2 ข้าม (เท่าเดิม) coverage 97.1% (`tool/check_coverage.dart`)

**ดีไซน์อ้างอิง:** artboard "Motion · กดเล่นได้" · `spec.md` หัวข้อ Theme (การเคลื่อนไหว) และเคลียร์งานวันนี้ครบ

## สิ่งที่ตัดสินใจระหว่างทำ (2026-12-06)

### เคลียร์งานวันนี้ครบ

- **กติกาอยู่ใน domain:** `clearedByTicking` ใน `features/today/domain/today_digest.dart` จริงเมื่อรายการเปลี่ยนจากมีงานเป็นว่าง และงานที่หลุดไป *ในการเปลี่ยนครั้งนั้น* มีงานที่ผู้ใช้ติ๊กจากหน้านี้ ติ๊กงานก่อนหน้าไปแล้วแต่งานสุดท้ายหายเพราะเลื่อนวันจากที่อื่นจึงไม่ฉลอง
- **สถานะอยู่ที่หน้า ไม่ใช่ที่หมวดงาน:** `_TodayPageState` ถือ controller ของพลุ (`_burst`), id ที่ติ๊กจากหน้านี้ และว่ากำลังฉลองไหม เพราะ (1) งานสุดท้ายหายแล้ววันนี้อาจว่างทั้งหน้า ซึ่งปกติ Today จะสลับเป็นหน้าว่างและทิ้งหมวดงานไป ระหว่างฉลองจึงคงโครงหน้าเดิมไว้ (2) หมวดงานอยู่ใน `ListView` ที่ทิ้งวิดเจ็ตนอกจอได้ `TodayTaskList` แค่รับ `celebration` มาวางแทนข้อความว่าง และแจ้ง `onTicked` กลับ
- **จบการฉลอง:** ออกจาก Today (`TickerMode` ของสาขาปิด แบบเดียวกับ Sub) หรือมีงานวันนี้เข้ามาใหม่ กลับมาแล้วเป็นข้อความ "วันนี้ไม่มีงานค้าง" เดิม หรือหน้าว่างของวันนี้ถ้าไม่มีอะไรเลย
- **งานสุดท้ายไม่ค้าง 650ms:** แถวงานอื่นค้างให้เห็นเครื่องหมายถูกก่อนยุบ แต่แถวสุดท้ายยุบจางใต้สติกเกอร์ทันที (ตาม artboard ที่แถวจางพร้อมสติกเกอร์เด้ง) ถ้าค้าง แถวจะซ้อนอยู่ใต้สติกเกอร์ทั้งแถว ช่องติ๊กยังเด้งเป็นติ๊กแล้วเพราะ `TodayTaskList` ห่อรายการด้วย `Stack` เสมอ element ของแถวจึงเป็นตัวเดิมตอนสติกเกอร์ขึ้น
- **จังหวะ:** พลุ 900ms ชิ้นพุ่งตาม `curveCelebrate` (easeOutQuint) จางตาม `curveCelebrateFade` (easeInCubic) ทิศ ระยะ ขนาด สีตายตัวตามสูตรของ artboard ไม่สุ่ม (`ConfettiPainter`) สติกเกอร์เริ่มที่ `celebrateStickerDelay` 120ms เด้ง `motionCelebrateSticker` 360ms ตาม `curveCelebrateSticker` (easeOutBack) จากขนาด 0.4 เอียง −14° ไปนิ่งที่ −4° สีพลุอยู่ใน `confettiColors` (`app_palette.dart`) สติกเกอร์พื้น `spaceAccent` ตัวอักษร `inkOnAccent` จำกัดการขยายตัวอักษร 1.3 เท่าแบบตัวเลขเด่น หัวสติกเกอร์เป็นสองชิ้น "เคลียร์งานวันนี้" + "ครบแล้ว!" จอแคบขึ้นบรรทัดใหม่ตรงรอยต่อ ไม่หักกลางคำ
- **ประกาศครั้งเดียว:** สติกเกอร์เป็น live region เฉพาะเฟรมแรกของการฉลอง (`_announced` ที่หน้า) ถูกวาดใหม่ทีหลังไม่ประกาศซ้ำ คำที่อ่านคือ "เคลียร์งานวันนี้ครบแล้ว ไปพักได้เลย"

### ตรวจการเคลื่อนไหวทั้งแอป

- ค่าที่ตั้งเองในวิดเจ็ตย้ายเป็น token: วงความคืบหน้าของการ์ดสรุป Space (420ms → `motionCount`/`curveCount`), ขั้นของการลบบัญชี (`AnimatedSwitcher` 180ms → `PageEnter`), splash (`motionSplashPulse`, `splashFadeStart`, `motionSplashFade`), กล่องเตือนนัดชนได้ `curveShake` ต่อช่วงตาม `ease-in-out` ของ artboard, ข้อความในแถบสัปดาห์ใช้ `curveNavFill` คู่กับช่อง
- `_Rise` (ตัวเลือกของปุ่ม +) และ `_Enter` (shell) รวมมาใช้ `RiseIn` แล้ว `staggerSlot` / `staggerTotal` รับ `step` และ `curve` ได้ (`motionSheet`/`curveSheet` สำหรับตัวเลือกใน sheet)
- จุดที่ใช้ `MediaQuery.disableAnimationsOf` ตรง ๆ (splash, การสั่นของกล่องเตือน) ย้ายมาผ่าน `context.motion` ตัวเดียวกัน
- **ค่าตั้งต้นของ Material ที่ไม่สนการลดการเคลื่อนไหว** (เจอตอนตรวจ ดู [เคส](../../troubleshooting/material-transitions-ignore-reduced-motion.md)): เปลี่ยนหน้าจาก splash เข้า shell ใช้ `_enterPage` (`RiseIn` ตาม `motionPage`) · sheet กล่องยืนยัน และแถบแจ้งผลใช้ `modalAnimation(context)` ตาม `motionSheet` ตัวเดียวกัน · สลับธีมใช้ `themeAnimation` ตาม `motionPage` · ระลอกวงขยายตอนแตะปิดด้วย `motionAwareInk` (`builder` ของ `MaterialApp`) เมื่อลดการเคลื่อนไหว
- ทุกการเปลี่ยนในโค้ดและเทสต์ใหม่พิสูจน์แล้วว่าจับได้จริง: แก้ทีละจุดให้ไม่สนการลดการเคลื่อนไหว หรือไม่ dispose controller แล้วเทสต์ที่เกี่ยวแดงทุกครั้ง (ฉลอง 8 กติกา · ตรวจทั้งแอป 29 จุด)

### ข้อจำกัดที่เหลือ (ของ Flutter ไม่ใช่ของแอป)

ลดการเคลื่อนไหวแล้วยังมี: สีตอนกดของ `InkWell` จางเข้า 200ms (ค่าตายตัวใน `InkResponse`), ก้อนของ `Switch` เลื่อนและ `Checkbox` ติ๊ก, วงหมุนตอนรอ (`CircularProgressIndicator` แบบไม่รู้ค่า), แถบเลื่อนจางหาย, เคอร์เซอร์กะพริบ, overscroll ยืด ทั้งหมดเป็นการตอบสนองของ control เอง ไม่ใช่การเคลื่อนไหวของดีไซน์ จึงไม่ได้ครอบด้วย token

## รายการการเคลื่อนไหวทั้งหมดของแอป (ณ 2026-12-06)

token และ curve อยู่ใน `lib/core/theme/app_tokens.dart` ทุกตัวผ่าน `context.motion(...)` ที่คืนศูนย์เมื่อลดการเคลื่อนไหว ตัวช่วยร่วมอยู่ใน `lib/core/widgets/` (path ด้านล่างนับจาก `lib/`) · เทสต์ (A) = ลดการเคลื่อนไหวแล้วสถานะสุดท้ายเกิดในเฟรมเดียว (B) = ปิดหน้ากลางทางแล้วไม่มี ticker/ตัวจับเวลาค้าง

| การเคลื่อนไหว | token · curve | ที่อยู่ในโค้ด | เทสต์ (A) / (B) |
|---|---|---|---|
| ช่องติ๊กเด้งเป็นสีเต็ม | `motionTick` · `curveTick` | `features/space/presentation/widgets/task_card.dart` `TaskDoneBox` | `task_done_box_test.dart` "ลดการเคลื่อนไหว ไม่เด้งและไม่สั่น" / "ปิดหน้าระหว่างช่องกำลังเด้ง…" |
| งานที่ติ๊กค้างแล้วยุบ | `motionCollapseHold` + `motionCollapse` · `curveCollapse` | `core/widgets/collapsing_row.dart` (`LeavingRow`, `CollapsingRow`) ใช้ใน `features/today/presentation/widgets/today_sections.dart` `TodayTaskList` และ `features/space/presentation/widgets/task_group_card.dart` | `today_page_test.dart` "ลดการเคลื่อนไหว งานที่ติ๊กหายทันที" / "ปิดแอประหว่างงานที่ติ๊กกำลังค้าง…" · `space_page_test.dart` "ลดการเคลื่อนไหว ติ๊กแล้วงานย้ายใต้แถบทันที…" / "ปิดหน้าระหว่างงานที่ติ๊กกำลังค้าง…" |
| ก้อนสีในแถบล่างเลื่อน | `motionNav` · `curveNav` (ตำแหน่ง) / `curveNavFill` (สี) | `features/shell/widgets/lens_nav_bar.dart` `_Pill._segments` | `app_test.dart` "ลดการเคลื่อนไหว เปลี่ยน Lens แล้วก้อนสีอยู่ช่องใหม่ทันที" / "ปิดแอประหว่างก้อนสีเลื่อนและปุ่มหมุน…" |
| ปุ่ม + หมุนเป็น × | `motionFab` · `curveFab` | `features/shell/widgets/lens_nav_bar.dart` | `app_test.dart` "ลดการเคลื่อนไหว ปุ่ม + หมุนเป็น × ทันที" / ตัวเดียวกับแถวบน |
| เปลี่ยน Lens จางเข้าขยับขึ้น 12 | `motionPage` · `curvePage` | `features/shell/app_shell.dart` `_enter` + `RiseIn` | `today_page_test.dart` กลุ่ม "เปลี่ยน Lens" |
| เปลี่ยนหน้าจาก splash เข้า shell | `motionPage` · `curvePage` | `core/router/app_router.dart` `_enterPage` | `app_test.dart` "ปิดอนิเมชันไว้ splash ไม่เต้นและไม่จาง…" / "ปิดแอประหว่างเปลี่ยนหน้าเข้า Today…" |
| เนื้อหาที่เปลี่ยนแทนที่เดิม (มุมมองย่อยของ Time, เปลี่ยนวัน, เดือนและวันของปฏิทิน, ขั้นของการลบบัญชี) | `motionPage` · `curvePage` | `core/widgets/page_enter.dart` ใช้ใน `features/time/presentation/pages/time_page.dart`, `…/widgets/day_view.dart`, `…/widgets/calendar_view.dart` (สองจุด), `features/auth/presentation/widgets/delete_account_sheet.dart` | `test/core/widgets/page_enter_test.dart` · `time_page_test.dart` · `day_view_test.dart` · `calendar_view_test.dart` · `delete_account_widgets_test.dart` |
| รายการของ Sub ไล่ขึ้นทีละชิ้น | `motionPage` + `motionStagger` · `curvePage` | `core/widgets/rise_in.dart` ใช้ใน `features/sub/presentation/pages/sub_page.dart` | `sub_page_test.dart` กลุ่ม "รายการค่อย ๆ ขึ้น" |
| ตัวเลือกของปุ่ม + ไล่ขึ้น | `motionSheet` + `motionStagger` · `curveSheet` | `features/shell/widgets/add_chooser_sheet.dart` (`RiseIn` + `staggerSlot`) | `today_page_test.dart` กลุ่ม "ปุ่ม + และตัวเลือก" |
| sheet, กล่องยืนยัน, แถบแจ้งผล | `motionSheet` · `curveSheet` | `core/widgets/app_sheet.dart` `modalAnimation` (ใช้ใน `showAppSheet`, `confirmSheetDelete`, `showAppMessage`) และ `features/auth/presentation/widgets/auth_settings_section.dart` | `test/core/widgets/app_sheet_test.dart` · `modal_animation_test.dart` |
| สลับธีมทั้งแอป | `motionPage` · `curvePage` | `core/theme/app_theme.dart` `themeAnimation` (ส่งให้ `MaterialApp` ใน `app.dart`) | `app_test.dart` "ลดการเคลื่อนไหว สลับธีมแล้วสีทั้งแอปเปลี่ยนทันที" / "ปิดแอประหว่างสลับธีม…" |
| ระลอกตอนแตะ (ปิดเมื่อลดการเคลื่อนไหว) | — | `core/theme/app_theme.dart` `motionAwareInk` (`builder` ของ `MaterialApp`) | `app_test.dart` "ลดการเคลื่อนไหว แตะแล้วไม่มีระลอกวงขยาย" |
| splash จุดเต้นและจางออก | `motionSplashPulse`, `splashFadeStart`, `motionSplashFade` | `features/splash/presentation/pages/splash_page.dart` | `app_test.dart` "ปิดอนิเมชันไว้ splash…" / "ปิดแอประหว่างจุดเต้น…", "…ระหว่างจางออก…" |
| ตัวเลขใน bento นับขึ้น | `motionCount` · `curveCount` | `features/today/presentation/pages/today_page.dart` `_count`, `…/widgets/today_bento.dart` | `today_page_test.dart` "ลดการเคลื่อนไหว ตัวเลขขึ้นค่าจริงทันที" / "ปิดแอประหว่างตัวเลขกำลังนับ…" |
| วงความคืบหน้าของการ์ดสรุป Space | `motionCount` · `curveCount` | `features/space/presentation/widgets/space_overview_card.dart` | `space_page_test.dart` กลุ่ม "การเคลื่อนไหว" |
| กล่องเตือนนัดชนสั่น | `motionShake` · `curveShake` | `features/time/presentation/widgets/event_form_sheet.dart` `_ConflictWarning` | `event_form_sheet_test.dart` "ลดการเคลื่อนไหวแล้วไม่สั่น…" / "ปิดฟอร์มระหว่างกล่องกำลังสั่น…" |
| ตัวสลับแบบก้อนสี (`SegmentToggle`) | `motionNav` · `curveNav` (ก้อน) / `curvePage` (เลื่อนแถบให้เห็นช่อง) | `core/widgets/segment_toggle.dart` (ตัวสลับมุมมองของ Time) | `test/core/widgets/segment_toggle_test.dart` |
| แท็บโปรเจกต์ของ Space | `motionPage` · `curvePage` (สีชิปและเลื่อนเข้าจอ) | `features/space/presentation/widgets/project_tabs.dart` | `space_page_test.dart` กลุ่ม "การเคลื่อนไหว" |
| ยุบ/กางตามขนาด | `motionPage` · `curvePage` | `core/widgets/motion_size.dart` ใช้ใน `task_group_card.dart` (การ์ด, แถบเสร็จแล้ว) และ `features/space/presentation/widgets/project_color_picker.dart` (แผงกำหนดเอง) | `test/core/widgets/motion_size_test.dart` · `space_page_test.dart` · `project_widgets_test.dart` กลุ่ม "แผงสีกำหนดเองกางและหุบ" |
| ลูกศรยุบ/กาง | `motionPage` · `curvePage` | `task_group_card.dart` (หัวการ์ด, แถบเสร็จแล้ว), `sub_page.dart` (หมวดยกเลิกแล้ว) | `space_page_test.dart` กลุ่ม "การเคลื่อนไหว" · `sub_page_test.dart` กลุ่ม "ลูกศรหมวดยกเลิกแล้ว" |
| จอว่างของ Space สลับเป็นรายการ | `motionPage` · `curvePage` | `features/space/presentation/pages/space_page.dart` `_EmptySwap` | `space_page_test.dart` "ลดการเคลื่อนไหว เพิ่มงานแรกแล้วจอว่างหายทันที" / "ปิดหน้าระหว่างจอว่างกำลังสลับ…" |
| ช่องวันที่เลือก | `motionNav` · `curveNavFill` | `features/time/presentation/widgets/week_strip.dart`, `calendar_view.dart` `_DayCell` | `day_view_test.dart` · `calendar_view_test.dart` |
| ไทม์ไลน์เลื่อนไปวันนี้/ไปหาแถบ | `motionPage` · `curvePage` | `features/time/presentation/widgets/gantt_view.dart` `_scrollTo` | `gantt_view_test.dart` |
| ฉลองเคลียร์งานวันนี้ครบ | `motionCelebrate` · `curveCelebrate` / `curveCelebrateFade`, สติกเกอร์ `celebrateStickerDelay` + `motionCelebrateSticker` · `curveCelebrateSticker` | `features/today/presentation/widgets/today_celebration.dart`, `…/pages/today_page.dart` `_burst` | `today_page_test.dart` กลุ่ม "เคลียร์งานวันนี้ครบ" |

ตัวจับเวลาที่ไม่ใช่การเคลื่อนไหว: เวลาอ่านของแถบแจ้งผล (`_ReadingTimeMessage` ใน `app_sheet.dart` นับเฉพาะตอนมองเห็น), นาฬิกาต้นนาทีของ Today (`today_cubit.dart`), หน่วงซิงก์อัตโนมัติ (`auto_sync_coordinator.dart`) — มีเทสต์ปิดกลางทางของตัวเองอยู่แล้ว
