# 04: Harden offline session และ revoked-session behavior

**What to build:** ให้ User ที่เคยล็อกอินยังเปิด ChronoShift แบบออฟไลน์และใช้ local dataset ของตัวเองต่อได้โดยไม่ถูกเด้งเป็น Guest เพียงเพราะ refresh network ล้มเหลว แต่เมื่อระบบยืนยันได้จริงว่า session ถูก revoke หรือใช้ต่อไม่ได้แล้ว จึงกลับ Guest อย่างปลอดภัยโดยไม่ลบข้อมูล local ของ User

**Blocked by:** 02: เพิ่ม Google sign-in และ Account UI แบบไม่บังคับล็อกอิน

**Status:** done

- [x] แยกสถานะ cached/offline authenticated ออกจาก confirmed signed-out/revoked อย่างชัดเจน
- [x] เปิดแอปแบบออฟไลน์โดยมี cached User session ต้องยัง activate dataset ของ User เดิมได้
- [x] network timeout, DNS failure หรือ refresh failure ชั่วคราวต้องไม่ทำให้สลับ dataset ไป Guest อัตโนมัติ
- [x] เมื่อกลับออนไลน์ให้ retry/refresh session ได้โดยไม่รบกวน local usage ที่กำลังทำอยู่
- [x] เมื่อ Supabase ยืนยันว่า session ถูก revoke/invalid จริง ให้สิ้นสุด auth session และกลับ Guest state
- [x] confirmed revoke ต้องไม่ลบ local data ของ User และ Guest ต้องไม่เห็นข้อมูลของ User ที่ถูก revoke
- [x] UI ต้องบอกผู้ใช้ชัดว่าต้องเข้าสู่ระบบใหม่เพื่อเข้าถึงข้อมูลของบัญชีนั้น โดยไม่ใช้ข้อความ error ทางเทคนิคจาก SDK ตรง ๆ
- [x] logout ที่ผู้ใช้กดยังเป็น explicit action แยกจาก revoke/network failure และรักษากติกา confirmation เดิม
- [x] มี auth-state tests ครอบ cached session + offline, transient refresh failure, successful refresh, confirmed revoke และ restart หลังแต่ละสถานะ
- [x] router/shell tests ยืนยันว่าไม่มี login gate และ dataset ไม่เปลี่ยนเพราะ transient network state
- [x] Manual Android smoke ตาม `04-offline-session-hardening-android-smoke.md` ผ่านครบ

**Manual smoke checklist:** `docs/done-tickets/auth-tickets/04-offline-session-hardening-android-smoke.md`

**เสร็จเมื่อ:** offline-first ยังเป็นจริงหลังเพิ่ม Auth · transient failure ไม่ทำให้ User หลุด dataset · confirmed revoke ปลอดภัย · analyze/test ผ่าน · coverage ยัง ≥ 80% · manual Android smoke ผ่าน
