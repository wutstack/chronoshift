# 02: เพิ่ม Google sign-in และ Account UI แบบไม่บังคับล็อกอิน

**What to build:** ให้ผู้ใช้เลือกเข้าสู่ระบบด้วย Google ผ่าน Supabase Auth บน Android ได้จาก Account/Settings โดย Guest ยังใช้งานแอปได้เต็มรูปแบบ ไม่เพิ่ม startup login gate และยังไม่มีการ sync ข้อมูลหลักขึ้น cloud ใน ticket นี้

**Blocked by:** 01: เพิ่ม local ownership โดยไม่ทำข้อมูล v1 หาย

**Status:** done

- [x] ใช้ Supabase Auth เป็น identity provider ของแอปและใช้ Google OAuth เป็นวิธี sign-in แรก
- [x] เพิ่ม configuration ของ Supabase URL และ publishable/anon key ผ่าน `--dart-define`/environment configuration โดยไม่ hardcode secret/config environment ลง source
- [x] เพิ่ม auth/session boundary ที่ UI ใช้ผ่าน `AuthRepository` เพื่อไม่ให้ presentation ผูกกับ Supabase SDK โดยตรง
- [x] หน้าเริ่มต้นยังเป็น splash → Space ตามเดิมเมื่อไม่มี session; Guest ไม่ถูกบังคับให้เปิดหน้า Login
- [x] ผู้ใช้เปิดหน้าเข้าสู่บัญชีจาก Account/Settings ได้ และ UI ยึด visual language ของ prototype เดิมโดยไม่เพิ่ม redesign ที่ไม่จำเป็น
- [x] Google sign-in มี loading state, cancel state, retryable error และปุ่มกลับโดยไม่แก้ owner/data เมื่อ auth ยังไม่สำเร็จ
- [x] เมื่อ sign-in สำเร็จ ให้ได้ User identity ที่มี stable Supabase user id, display name, email และ avatar URL เท่าที่ provider มีให้
- [x] ticket นี้ห้ามเปลี่ยน ownership ของ Guest rows แบบเงียบ ๆ; ข้อมูล Guest ต้องคงเป็น Guest จน ticket 03 เพิ่ม flow claim/decline ที่ผู้ใช้ตัดสินใจเอง
- [x] Settings แสดง profile แบบ read-only: avatar → name → email; avatar โหลดไม่ได้ต้องมี fallback ที่เข้าถึงได้
- [x] session ที่ Supabase SDK เก็บไว้ต้อง restore ได้เมื่อเปิดแอปใหม่
- [x] ปุ่มออกจากระบบต้องมี confirmation ก่อน เพราะการ logout จะเปลี่ยน active dataset
- [x] logout ล้าง auth session แต่ไม่ลบ local data ของ User
- [x] ไม่มี Delete Account, profile editing, password/email auth, account linking, remote data sync, Realtime หรือ RLS rollout ใน ticket นี้
- [x] Terms/Privacy ที่ยังไม่มีเอกสารจริงต้องไม่แสดงเป็นลิงก์ปลอมหรือ dead link
- [x] widget/bloc tests ใช้ fake `AuthRepository`; deterministic test suite ไม่ยิง Google/Supabase จริง
- [x] มี manual Android smoke-test checklist สำหรับ Google sign-in จริงบนเครื่องหรือ build tester และบันทึกผลผ่านครบ

**Manual smoke checklist:** `docs/done-tickets/auth-tickets/02-google-signin-android-smoke.md`

**เสร็จเมื่อ:** Guest flow เดิมยังใช้ได้ · Google sign-in บน Android ใช้ได้จริง · session restore/profile/logout ทำงาน · analyze/test ผ่าน · coverage ยัง ≥ 80%
