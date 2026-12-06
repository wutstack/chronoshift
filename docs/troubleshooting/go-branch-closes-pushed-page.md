# เปลี่ยนสาขาของ shell แล้วหน้าที่ push ทับถูกปิด

วันที่ตรวจ: 2026-12-07 · สถานะ: แก้ + automated regression (notification ticket 03)

## อาการ

อยู่ที่ Lens Sub แล้วเปิดหน้าตั้งค่า (`/settings` เต็มจอเหนือ shell) แตะ "ซ่อนแท็บ Subscription" หน้าตั้งค่าปิดเองทันทีและกลับไปที่ Today ทั้งที่ผู้ใช้ยังใช้หน้าตั้งค่าอยู่

ตอนตั้งค่าเป็น bottom sheet ไม่เกิด เพราะ sheet เป็น route แบบไม่มี page ที่เกาะ page ของ shell ไว้ เปลี่ยนสาขาแล้ว page ของ shell เป็นตัวเดิม sheet จึงอยู่ต่อ

## วิธีทำซ้ำ

เอาเงื่อนไข `if (!(_route?.isCurrent ?? true)) return;` ออกจาก `_leaveHiddenSub` ใน `app_shell.dart` แล้วรัน

```powershell
fvm flutter test test/app_test.dart --plain-name "ตั้งค่า"
```

## หลักฐาน

รอบที่เอาเงื่อนไขออก (2026-12-07): `อยู่ที่ Sub แล้วซ่อนแท็บ หน้าตั้งค่ายังเปิดอยู่ กลับออกมาแล้วเป็น Today` และ `ซ่อนแล้วเลิกซ่อนก่อนออก ยังอยู่ที่ Sub` แดง ข้อความ `Found 0 widgets with type "SettingsPage"` คือหน้าตั้งค่าหายไปทันทีหลังแตะสวิตช์

## สาเหตุที่ยืนยัน

listener ของ `SubVisibilityCubit` ใน shell เรียก `StatefulNavigationShell.goBranch(Lens.today.index)` ซึ่งใน go_router เรียก `restore` (หรือ `go`) ด้วยรายการเส้นทางของสาขานั้น รายการนี้แทนที่ทั้งกองของ root navigator หน้า `/settings` ที่ `push` ทับไว้จึงหลุดออกไปด้วย

## วิธีแก้

`_leaveHiddenSub` ใน `AppShell` เปลี่ยนสาขาเฉพาะตอนที่ page ของ shell อยู่บนสุด (`ModalRoute.isCurrent`) ถ้ามีหน้าทับอยู่ก็รอไว้ก่อน shell ลงทะเบียน `ModalRoute.isCurrentOf(context)` ใน `didChangeDependencies` จึงถูกเรียกอีกครั้งตอนหน้าตั้งค่าเริ่มปิด แล้วเปลี่ยนสาขาในเฟรมถัดไป (เปลี่ยนระหว่าง build ไม่ได้ เพราะ router จะ `notifyListeners` ระหว่าง build) ผู้ใช้เห็นหน้าตั้งค่าจางออกพร้อม Today ขึ้นมาแทน Sub

## แนวทางที่ไม่ใช้

- `go` ไป Today แล้ว `push('/settings')` ใหม่ — หน้าตั้งค่าสร้างใหม่ ตำแหน่งที่เลื่อนไว้หายและ cubit ส่งออก/นำเข้าที่กำลังทำงานถูกปิด
- เปิดหน้าตั้งค่าด้วย `Navigator.push` ตรง ๆ แทนเส้นทางของ go_router — ticket 04 ต้องมีเส้นทางย่อย `/settings/notifications`

## ข้อควรรู้

การเปลี่ยนสาขาจากที่อื่นตอนหน้าตั้งค่าเปิดอยู่ก็ปิดหน้าตั้งค่าเหมือนกัน เช่น แตะแจ้งเตือนนัดแล้ว shell พาไป Time ตอนนี้ถือว่าถูกแล้ว เพราะผู้ใช้ต้องการเห็นนัดนั้น

## ไฟล์ที่เกี่ยวข้อง

- [app_shell.dart](../../lib/features/shell/app_shell.dart) (`_leaveHiddenSub`)
- [app_router.dart](../../lib/core/router/app_router.dart)
- [settings_page.dart](../../lib/features/settings/presentation/pages/settings_page.dart)
- [app_test.dart](../../test/app_test.dart) กลุ่ม "ตั้งค่า"

## การตรวจยืนยัน

```powershell
fvm flutter test test/app_test.dart --plain-name "ตั้งค่า"
```

- 2026-12-07 ผ่าน 10 ตัว · เอาเงื่อนไข `isCurrent` ออก: แดง 2 ตัว · เอาการเรียกใน `didChangeDependencies` ออก: แดง 1 ตัว (กลับออกมาแล้วยังอยู่ที่ Sub ไม่เจอ `TodayPage`)
