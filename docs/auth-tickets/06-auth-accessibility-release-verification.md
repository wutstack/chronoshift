# 06: ปิดงาน Auth ด้วย accessibility, CI config และ real-device verification

**What to build:** ทำให้ Account/Auth flow พร้อมใช้งานจริงบน Android tester build ทั้งด้าน accessibility, configuration และ release verification โดยยังไม่ขยายไปทำ remote sync หรือแพลตฟอร์มอื่น

**Blocked by:** 05: พิสูจน์ multi-user isolation และ ownership integrity

**Status:** ready-for-agent

- [ ] Account/Login/claim/logout UI ต้องไม่มี overflow ที่ text scale ปกติและ 1.3 เท่า
- [ ] ปุ่ม sign-in, back, retry, claim/decline, logout และ confirmation มี Semantics ที่สื่อความหมายและ tap target ตามเกณฑ์เดิมของแอป
- [ ] เคารพ reduced motion ใน Auth UI และไม่เพิ่ม animation ที่จำเป็นต่อการเข้าใช้งาน
- [ ] Firebase App Distribution workflow รับ Supabase URL และ publishable/anon key จาก GitHub Secrets/Variables แล้วส่งเข้า build ผ่าน `--dart-define` โดยไม่ hardcode environment config ลง repo
- [ ] ไม่มี secret ที่ต้องปกปิดจริงถูก commit ลง source; publishable/anon key ใช้ตาม model ของ Supabase และค่าของแต่ละ environment มาจาก CI configuration
- [ ] deterministic CI รัน codegen, analyze, tests และ coverage gate เดิมได้หลังเพิ่ม Auth dependencies/config
- [ ] มี manual smoke-test checklist บน Android จริงหรือ tester build: Guest startup, Google sign-in, session restore หลังปิดแอป, claim/decline, offline reopen, logout และ login User เดิมกลับมา
- [ ] ตรวจ Google OAuth/Supabase redirect/configuration บน release build จริง ไม่อาศัย debug-only setup
- [ ] profile avatar failure/fallback, network error และ cancelled sign-in แสดงผลเข้าถึงได้และ retry ได้
- [ ] อัปเดตเอกสารสถานะ Auth ให้ชัดว่า Sync/RLS remote data rollout, Delete Account, iOS/Web/macOS/Windows auth และ Terms/Privacy จริงยังอยู่นอก scope

**เสร็จเมื่อ:** CI ผ่านพร้อม coverage ≥ 80% · tester APK รับ config ถูกต้อง · smoke test Android ผ่านครบ flow ที่กำหนด · accessibility regression ไม่มี blocker
