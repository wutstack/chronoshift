# Screen reader ไม่เห็นหัวจอ และสั่งปุ่มบางตัวไม่ได้

วันที่ตรวจ: 2026-11-07 · สถานะ: แก้และมี regression test แล้ว ยังไม่ได้ลองกับ TalkBack หรือ VoiceOver บนเครื่องจริง

มีสองอาการ สาเหตุคนละอย่าง แต่พบจากการไล่ semantics tree รอบเดียวกัน

## อาการ 1: หัวจอทั้งแถบหายไปจาก screen reader

ชื่อหน้า ปุ่มตั้งค่า และปุ่มเพิ่มโปรเจกต์ ไม่อยู่ใน semantics tree เลย จึงเข้าแผงตั้งค่าด้วย screen reader ไม่ได้

### หลักฐาน

เทสต์ชั่วคราวที่ไล่ semantics tree ของแอปทั้งตัวก่อนแก้ พบแค่แท็บ เนื้อหน้า และแถบล่าง ไม่มี `งานของฉัน` หรือ `ตั้งค่า`:

```
#17 "Space" tap=true
#18 "Time" tap=true
#19 "Sub" tap=true
#20 "เพิ่มSpace" tap=true
```

### สาเหตุที่ยืนยัน

ยืนยันจากผล: ครอบ `navigationShell` ด้วย `Semantics(container: true)` แล้วหัวจอกลับมาทันที และถอดออกแล้วเทสต์ล้ม

กลไกที่อ่านจากซอร์ส ยังไม่ได้ทดลองแยก: แต่ละสาขาของ `StatefulShellRoute` มี Navigator ซ้อนอยู่ route ของมันมี `ModalBarrier` ที่ครอบด้วย `BlockSemantics` ซึ่งซ่อน semantics ของทุกอย่างที่วาดก่อนหน้าจนถึงขอบ semantics ที่ใกล้ที่สุด หัวจอถูกวาดก่อนเนื้อหน้าจึงหาย ส่วนแถบล่างถูกวาดทีหลังจึงรอด

## อาการ 2: ปุ่มที่มีชื่อแต่กดไม่ได้

`Semantics(button: true, label: ..., excludeSemantics: true)` ตัดทุกอย่างข้างในออกรวมทั้ง action แตะของ `GestureDetector` หรือ `InkWell` screen reader อ่านชื่อปุ่มได้แต่สั่งไม่ได้

พบที่แถวตั้งค่า แถวบัญชี ปุ่มในกล่องออกจากระบบ ชิปตั้งระยะเวลาและเวลาเดินทาง ปุ่มเปิดปฏิทิน ชื่องานและปุ่มไปวันนี้บนไทม์ไลน์ และหัวกลุ่มยกเลิกแล้ว (ตั้งแต่ pop-bento ticket 05 ชิประยะเวลาอยู่ในตัวเลือกเวลา และทั้งสองชุดเป็น `PillChip` ใน `core/widgets/pill_chip.dart` ซึ่งตัดแค่ข้อความด้วย `ExcludeSemantics` action แตะของ `GestureDetector` จึงยังอยู่)

วิธีแก้คือส่ง `onTap:` ให้ `Semantics` ตัวนั้นด้วย **ทุกครั้งที่ใช้ `excludeSemantics: true` กับปุ่ม**

## อาการ 3: สวิตช์ไม่มีชื่อ

`Switch` ในแถวตั้งค่าและในฟอร์มบริการถูกอ่านแค่ "สวิตช์ ปิด" `labeledTapTargetGuideline` จับได้ แก้ด้วย `MergeSemantics`

## ไม่มีแนวทางที่ลองแล้วล้มเหลว

## ไฟล์ที่เกี่ยวข้อง

- [app_shell.dart](../../lib/features/shell/app_shell.dart)
- [settings_row.dart](../../lib/core/widgets/settings_row.dart)
- [ui_regression_test.dart](../../test/ui_regression_test.dart)

## การตรวจยืนยัน

```powershell
fvm flutter test test/ui_regression_test.dart --plain-name "screen reader"
fvm flutter test test/ui_regression_test.dart --plain-name "หัวจอไม่หายไป"
```

`androidTapTargetGuideline` กับ `labeledTapTargetGuideline` ไม่จับอาการ 1 และ 2 เพราะมันตรวจเฉพาะโหนดที่มี action แตะอยู่แล้ว ต้องไล่หาโหนดที่เป็นปุ่มแต่ไม่มี action แตะเอง

## อาการ 3: ปุ่มเล็กในแถวหัวข้อได้กรอบทั้งแถว (2026-12-04)

พบใน Android smoke ของ Today: ปุ่ม "ดูทั้งหมด" ท้ายหัวหมวดเป็น `Semantics(button: true, label: 'เปิด Space')` โดยไม่มี `container` ป้ายและ action แตะจึงไปรวมกับโหนดของแถวหัวหมวดทั้งแถว `uiautomator dump` ได้กรอบ `[48,1248][1232,1440]` ทั้งที่ปุ่มกว้างแค่ ~230px TalkBack ไฮไลต์ทั้งแถว และแตะกลางกรอบนั้นแล้วไม่โดนปุ่ม

แก้: ใส่ `container: true` ให้ปุ่ม กรอบเหลือ `[1004,1290][1232,1434]` และ TalkBack อ่าน "เปิด Space, Button, Double-tap to activate" ส่วนหัวหมวดยังอ่าน "งานวันนี้ 3 รายการ, Heading"

Regression: `today_page_test.dart` ตรวจว่ากรอบของ "เปิด Space/Time/Sub" กว้างน้อยกว่า 200 ถอด `container` ออกแล้วเทสต์ล้ม (กว้าง 368)

## อาการ 4: TalkBack ไฮไลต์ทั้งการ์ดเป็นงานแถวเดียว และอ่านงานก่อนหัวการ์ด (2026-12-05)

พบใน Android smoke ของ pop-bento ticket 03 ด้วย `uiautomator dump`: การ์ดโปรเจกต์ใน Space ที่มีงานค้างแถวเดียว ได้โหนด `content-desc="ส่งแบบร่างให้ลูกค้า\n30 พ.ย. – 7 ธ.ค.\nกำลังทำ"` ที่กรอบ `[48,1467][1232,2064]` เท่าการ์ดทั้งใบ และโหนดนี้มาก่อนหัวการ์ด "ChronoShift ค้าง 1 งาน"

สาเหตุ: `ListView.builder` ห่อแต่ละรายการด้วย `IndexedSemantics` ซึ่งเป็นขอบ semantics ของการ์ด หัวการ์ดเป็น `container` จึงแยกออกไป แถวงานที่เป็น `Semantics(button: true)` เฉย ๆ แถวแรกที่ไม่ชนกับใครจึงรวมเข้ากับโหนดของการ์ด (การ์ดที่มีหลายแถว แถวที่สองเป็นต้นไปชนกันเรื่อง action แตะจึงแยกเอง อาการเลยเห็นชัดแค่การ์ดที่มีแถวเดียว)

แก้: `TaskCard` ใส่ `container: true` หลังแก้แถวได้กรอบของตัวเอง

Regression: `space_page_test.dart` "การ์ดที่มีงานเดียว แถวงานเป็นโหนดของตัวเอง ไม่กินทั้งการ์ด" ถอด `container` แล้วล้ม (`Expected: a value less than <115.0> Actual: <155.0>`)

## อาการ 5: ปฏิทินบอก "In list. 35 items" ทั้งที่เดือนมี 31 วัน (2026-12-05)

พบใน Android smoke ของ pop-bento ticket 04 ด้วย TalkBack (log `Speaking fragment text`): แตะวันที่ 10 ในตัวเลือกวันที่ของเดือนธันวาคม 2569 แล้วได้ยิน "วันพฤหัสบดีที่ 10 ธันวาคม 2569 · Button. In list. 35 items"

สาเหตุ: ตารางวันเป็น `GridView.builder` ที่มีช่องว่างก่อนวันที่ 1 และหลังวันสุดท้ายให้ครบแถว (1 + 31 + 3 = 35) `GridView` นับทุกช่องเป็นรายการและห่อแต่ละช่องด้วย `IndexedSemantics` ตามลำดับช่อง ลำดับของวันจึงเลื่อนไปตามช่องว่างด้วย

แก้: `addSemanticIndexes: false` กับ `semanticChildCount` เท่าจำนวนวัน และวาง `IndexedSemantics(index: วันที่ - 1)` ไว้ใต้ `Semantics(container: true)` ของวัน (ถ้าวางไว้นอก container ค่า index ไม่ถึงโหนดของวัน `indexInParent` เป็น `null`) build ใหม่แล้ว TalkBack อ่าน "In list. 31 items"

Regression: `app_date_picker_test.dart` "ตารางวันเป็นรายการเท่าจำนวนวัน ไม่นับช่องว่าง" ถอดสองบรรทัดนั้นแล้วล้ม


## อาการ 6: ปุ่ม "กลับมาวันนี้" ได้กรอบทั้งแถวหัวข้อของ Time (2026-12-06)

พบใน Android smoke ของ pop-bento ticket 06 ด้วย `uiautomator dump`: ปุ่ม "กลับมาวันนี้" ข้างหัวข้อวันที่ได้กรอบ `[48,540][1232,684]` เท่าทั้งแถว แตะกลางกรอบแล้วโดนหัวข้อจนตัวเลือกวันที่เปิด

สาเหตุ: อย่างเดียวกับอาการ 3 ปุ่มเป็น `Semantics(button: true)` ที่ไม่ใช่ `container` จึงรวมเข้ากับโหนดของรายการใน `ListView` ทั้งแถว

แก้: `BackToTodayButton` ใส่ `container: true` กรอบเหลือ `[931,540][1232,684]`

Regression: `day_view_test.dart` "ปุ่มกลับมาวันนี้เป็นโหนดของตัวเอง ไม่กินทั้งแถวหัวข้อ" ถอด `container` แล้วล้ม

## อาการ 7: ชื่อกล่องเข้าบนไทม์ไลน์ได้กรอบทั้งคอลัมน์ชื่อ (2026-12-06)

พบใน Android smoke ของ pop-bento ticket 07 ด้วย `uiautomator dump`: ข้อความ "กล่องเข้า" ในคอลัมน์ชื่อของไทม์ไลน์ได้กรอบ `[0,897][405,2856]` เท่าทั้งคอลัมน์ แถวอื่นในคอลัมน์เป็นปุ่ม "ดูงาน … ใน Space" ของตัวเอง มีแค่แถวกล่องเข้าที่ไม่ใช่ปุ่ม TalkBack จะไฮไลต์ทั้งคอลัมน์เมื่อแตะชื่อกล่องเข้า

สาเหตุ: คอลัมน์ชื่อห่อด้วย `GestureDetector(onHorizontalDragUpdate: …)` เพื่อให้ลากคอลัมน์แล้วรางเลื่อนตาม `GestureDetector` ที่มีตัวรับการลากแนวนอนใส่ action เลื่อนซ้าย/ขวาลง semantics จึงเกิดโหนดคลุมทั้งคอลัมน์ ข้อความที่ไม่มีโหนดของตัวเอง (แถวกล่องเข้าซึ่งแตะไม่ได้) รวมเข้าไปในโหนดนั้น มีมาตั้งแต่ก่อน ticket นี้ เห็นเพราะ smoke รอบนี้ตรวจคอลัมน์ชื่อด้วย

แก้: `excludeFromSemantics: true` ที่ `GestureDetector` ของคอลัมน์ (screen reader เลื่อนรางเองได้อยู่แล้ว) และให้แถวกล่องเข้าเป็น `Semantics(container: true, label: 'กล่องเข้า')` build ใหม่แล้วกรอบเหลือ `[0,2481][405,2625]` สูงเท่าแถว TalkBack อ่าน "กล่องเข้า"

Regression: `gantt_view_test.dart` "ชื่อกล่องเข้าเป็นโหนดของตัวเอง ไม่รวมกับทั้งคอลัมน์" ถอดสองจุดนั้นแล้วล้ม

ข้อควรรู้: `GestureDetector` ที่มี `onHorizontalDragUpdate` / `onVerticalDragUpdate` / `onScaleUpdate` สร้างโหนด semantics ของตัวเองเสมอ ถ้าการลากนั้นไม่ใช่ทางเดียวที่ screen reader ทำสิ่งนั้นได้ ให้ใส่ `excludeFromSemantics: true`

## อาการ 8: แถวเดียวในรายการได้กรอบคลุมหัวรายการ และหัวหน้าบอก "1 of 7. In list" (2026-12-06)

พบใน Android smoke ของ pop-bento ticket 08 (มุมมองปฏิทินของ Time) สองเรื่อง:

1. `uiautomator dump`: วันที่มีนัดใบเดียว แถวนัดใต้ตารางได้กรอบ `[48,1878][1232,2193]` เริ่มที่ขอบบนของหัวรายการ `[48,1878][1232,1989]` วันที่มีหลายแถวไม่เป็น แต่ละแถวได้กรอบของตัวเอง
   สาเหตุ: อย่างเดียวกับอาการ 3 และ 6 แถวเป็น `Semantics(button: true)` ที่ไม่ใช่ `container` จึงรวมเข้ากับโหนดของส่วนที่ครอบ (หัวรายการเป็น container ของตัวเองเลยไม่ถูกรวม แต่กรอบยังคลุมที่ของมัน) พอมีหลายแถว action แตะของแต่ละแถวชนกัน Flutter จึงแยกโหนดให้เอง อาการเลยโผล่แค่ตอนมีแถวเดียว
   แก้: `_RowCard` ใน `calendar_view.dart` ใส่ `container: true` build ใหม่แล้วแถวได้ `[48,1989][1232,2193]`
   Regression: `calendar_view_test.dart` "วันที่มีแถวเดียว กรอบของแถวไม่คลุมหัวรายการ" ถอด `container` แล้วล้ม
2. TalkBack (log `Speaking fragment text`): แตะหัวเดือนแล้วได้ยิน "ธันวาคม 2569, Heading. 1 of 7. In list. 7 items"
   สาเหตุ: ทั้งหน้าเป็น `ListView` ที่มีลูกเจ็ดตัว (หัว ตาราง คำอธิบาย รายการ และ `SizedBox` ที่คั่น) `ListView` ใส่ลำดับและจำนวนลง semantics ให้ลูกทุกตัว ทั้งที่หน้านี้ไม่ใช่รายการ
   แก้: เปลี่ยนเป็น `SingleChildScrollView` + `Column` build ใหม่แล้วได้ยิน "ธันวาคม 2569, Heading" มุมมองนัดหมายที่เป็น `ListView` เหมือนกันไม่ได้ยินคำนี้ (ตรวจรอบเดียวกัน) จึงไม่ได้แก้
   Regression: `calendar_view_test.dart` "หน้าไม่ใช่รายการ screen reader ไม่บอกลำดับหรือจำนวน" ไล่ทุกโหนดว่าไม่มี `scrollChildCount` หรือ `indexInParent` เปลี่ยนกลับเป็น `ListView` แล้วล้ม

## ข้อควรรู้: `sortKey` ต้องอยู่บนโหนดที่เป็น `container` (2026-12-06)

ตารางนัดรายชั่วโมงของ ticket 06 ให้ screen reader อ่านบล็อกตามเวลาเริ่มด้วย `OrdinalSortKey` รอบแรกห่อบล็อกด้วย `Semantics(sortKey: …)` อีกชั้นซึ่งไม่ใช่ `container` ส่วนโหนดของบล็อกอยู่ข้างใน ผลคือ sort key รวมขึ้นไปที่โหนดแม่ ไม่ถึงบล็อก ลำดับยังเป็นซ้ายไปขวาตามเรขาคณิต นัดที่มีเวลาเดินทางได้คอลัมน์ซ้ายทั้งที่เริ่มทีหลังจึงถูกอ่านก่อน

ย้าย `sortKey` ไปไว้ใน `Semantics(container: true, …)` ของบล็อกเองแล้วอ่านตามเวลา เทสต์ "screen reader อ่านบล็อกตามเวลาเริ่ม ไม่ใช่ซ้ายไปขวา" ใน `day_view_test.dart` ใช้ `tester.semantics.simulatedAccessibilityTraversal()` ถอด `sortKey` แล้วล้ม (ข้อสังเกต: เทสต์ที่นัดทุกใบเริ่มตามลำดับซ้ายไปขวาผ่านทั้งที่มีและไม่มี sort key ต้องใช้กรณีที่ลำดับเรขาคณิตกับลำดับเวลาต่างกัน)
