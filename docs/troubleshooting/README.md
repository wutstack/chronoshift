# ปัญหาและวิธีแก้ของ ChronoShift

อ่านดัชนีนี้ก่อนเริ่มงาน แล้วเปิดรายละเอียดเฉพาะเคสที่เกี่ยวข้อง เมื่อเจอปัญหาให้ค้นอาการ ชื่อ test หรือ error ที่นี่ก่อนเริ่มวิเคราะห์ใหม่

| อาการ / คำค้น | เคส | สถานะ |
| --- | --- | --- |
| widget test ค้างหลัง assertion ผ่าน, `DayCubit.close`, `getIt.reset`, `ActiveOwner.bind`, Drift, fake async, `sqlite3.dll`, `PathAccessException` | [Widget test ค้างตอน teardown](flutter-widget-test-teardown-hang.md) | แก้และตรวจผ่าน 2026-09-14 |
| เลือก Google account แล้ว login ล้มเหลว, Supabase session, `authorizationForScopes`, missing access token, `serverClientId` | [Google → Supabase token exchange](google-sign-in-token-exchange.md) | ผู้ใช้ยืนยัน Android login ผ่าน 2026-09-15 |
| signed-in แล้วปิด Account sheet, กลับมากด `ซิงก์ตอนนี้` ไม่ได้, Settings ไม่มีทางเปิด Account | [Signed-in Settings เปิด Account/Sync ซ้ำไม่ได้](signed-in-settings-account-entry.md) | แก้และตรวจผ่าน 2026-09-29 |
| สองเครื่อง, ลบ Project + child, อีกเครื่องเหลือ Task/Event ghost ใน Inbox, child tombstone ไม่ชนะ | [Sync ghost Inbox หลัง Project + child delete](sync-ghost-inbox-after-project-child-delete.md) | แก้ + automated regression + Android rerun ผ่าน 2026-09-30 |
| Import JSON, parser helper ซ้ำ, `expected_executable`, duplicate definition, timestamp `\$field`, valid export ถูก reject | [Import parser source corruption](import-parser-source-corruption.md) | แก้ + automated regression 2026-10-01 |

## วิธีใช้และบันทึกเคสใหม่

1. ค้นอาการในโฟลเดอร์นี้ เช่น `rg -n 'DayCubit|sqlite3.dll|teardown' docs/troubleshooting`
2. อ่านเคสที่ตรง แล้วเทียบ SDK, dependency, lifecycle และโค้ดปัจจุบันก่อนใช้วิธีแก้ ผลตรวจในเอกสารเป็นหลักฐาน ณ วันที่บันทึก
3. ถ้าอาการเดิมแต่สาเหตุต่าง ให้บันทึกความแตกต่าง ถ้าเป็นเคสใหม่ให้สร้างไฟล์ชื่ออาการแบบ kebab-case และเพิ่มแถวในดัชนีนี้
4. เคสต้องมี: วันที่/สถานะ, อาการ, วิธีทำซ้ำ, หลักฐาน, สาเหตุที่ยืนยัน, วิธีแก้, แนวทางที่ลองแล้วไม่ได้ผล, ไฟล์ที่เกี่ยวข้อง และคำสั่งกับผลตรวจจริง ระบุสิ่งที่ยังไม่ยืนยันตรง ๆ

รายละเอียดปัญหาอยู่ที่นี่; `AGENTS.md` เก็บกติกาและลิงก์เข้าดัชนี; `docs/adr/` เก็บการตัดสินใจเชิงสถาปัตยกรรม; spec ยังคงเป็นข้อกำหนดผลิตภัณฑ์
