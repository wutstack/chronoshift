# Contract test ของ sync ล้มที่ `signUp` เพราะ PKCE ไม่มีที่เก็บ

วันที่ตรวจ: 2026-12-05 · สถานะ: แก้แล้ว ผ่านทั้งในเครื่องและ CI (run `47494344040` ที่ `ca9210d`) · gotrue 2.27.2, supabase CLI 3.5.0

## อาการ

job `database-tests` ของ CI ล้มทุกรอบตั้งแต่ `d8ccae6` (2026-09-29) pgTAP ผ่าน แต่ step `Run SyncRemote contract against local Supabase` ล้มทั้ง 2 เทสต์ใน `test/features/sync/supabase_sync_remote_contract_test.dart`:

```
'package:gotrue/src/gotrue_client.dart': Failed assertion: line 478 pos 7: '_asyncStorage != null':
You need to provide asyncStorage to perform pkce flow.
GoTrueClient.signUp  ←  _authenticate
```

## วิธีทำซ้ำ

ต้องเปิด Docker Desktop ก่อน รันใน Git Bash:

```bash
npx --yes supabase start
npx --yes supabase db reset
eval "$(npx --yes supabase status -o env)"
flutter test test/features/sync/supabase_sync_remote_contract_test.dart \
  --dart-define=SUPABASE_TEST_URL="$API_URL" --dart-define=SUPABASE_TEST_ANON_KEY="$ANON_KEY"
```

ก่อนแก้ได้ assertion เดียวกับ CI ทั้ง 2 เทสต์

## สาเหตุที่ยืนยัน

- `gotrue` ใช้ PKCE เป็นค่าเริ่มต้น `_generatePKCECodeChallenge` ใน `gotrue_client.dart` (บรรทัด 470–480 ของ 2.27.2) ซึ่ง `signUp` เรียก มี `assert(_asyncStorage != null)` ก่อนเก็บ code verifier
- แอปไม่เจอปัญหานี้ เพราะ `Supabase.initialize` ของ `supabase_flutter` ใส่ `SharedPreferencesGotrueAsyncStorage` ให้เมื่อไม่ได้ส่ง `pkceAsyncStorage` มา
- เทสต์สร้าง `SupabaseClient(_url, _anonKey)` เองตรง ๆ จึงไม่มีที่เก็บ และ `flutter test` เปิด assert ไว้ เทสต์จึงล้มที่ขั้นสมัคร ก่อนถึงโค้ด sync บรรทัดแรก

ผลคือ contract test นี้ **ไม่เคยรันผ่านใน CI เลย** ตั้งแต่ถูกเพิ่มใน syncrls ticket 03 แม้เอกสาร smoke ของ ticket 03–04 จะอ้างถึงมัน

## วิธีแก้

สร้าง client ของเทสต์ผ่าน `_client()` ที่ตั้ง `AuthClientOptions(authFlowType: AuthFlowType.implicit)` เทสต์สมัครด้วยอีเมลกับ Supabase ในเครื่องโดยไม่มีการ redirect จึงไม่ต้องใช้ PKCE ไม่ได้แตะโค้ดของแอป

## ข้อควรรู้: เทสต์นี้ต้องรันบนฐานข้อมูลที่เพิ่ง reset

เทสต์ใช้ id และอีเมลตายตัว รอบแรกทิ้ง tombstone ของ project `1111…` ไว้ด้วยเวลาที่ใหม่กว่า ถ้ารันซ้ำโดยไม่ reset รอบที่สองจะล้มที่การตรวจหลังส่งข้อมูลเก่า (`expect` ราวบรรทัด 125) เพราะ last-write-wins ให้ tombstone ชนะ ซึ่งถูกต้องตามกติกา sync CI รัน `supabase db reset` ก่อนเสมอจึงไม่เจอ ในเครื่องให้ `npx --yes supabase db reset` ทุกครั้งก่อนรัน

## แนวทางที่ลองแล้วไม่ได้ผล

ไม่มี

## ไฟล์ที่เกี่ยวข้อง

- [supabase_sync_remote_contract_test.dart](../../test/features/sync/supabase_sync_remote_contract_test.dart)
- [ci.yml](../../.github/workflows/ci.yml)
- [supabase-deployment.md](../supabase-deployment.md)

## การตรวจยืนยัน

2026-12-05 บน Docker Desktop 29.10.1: ก่อนแก้ล้มทั้ง 2 เทสต์ด้วย assertion เดียวกับ CI · หลังแก้ `db reset` แล้วรัน 2 รอบ `+2: All tests passed!` ทั้งสองรอบ · `supabase test db` ผ่าน 40 ข้อ · รันซ้ำโดยไม่ reset ล้มที่บรรทัด 125 ตามที่อธิบายข้างบน
