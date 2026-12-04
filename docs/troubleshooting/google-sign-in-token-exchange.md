# Google chooser สำเร็จ แต่ Supabase session ไม่เกิด

วันที่: 2026-09-15 · สถานะ: แก้แล้ว; automated tests ผ่าน และผู้ใช้ยืนยัน Android login สำเร็จ

## อาการและหลักฐาน

Ticket 02: เลือกบัญชี Google แล้วกลับ Account พร้อมข้อความ “เข้าสู่ระบบไม่สำเร็จ กรุณาตรวจสอบอินเทอร์เน็ตแล้วลองใหม่” Log เดิมมี Credential Manager response แต่ไม่มี Dart exception จึงยังระบุสาเหตุของเครื่องจริงไม่ได้

พบ bug ใน repository: หลังได้ ID token แล้ว โค้ดเรียก `authorizationForScopes([])` และบังคับว่าต้องได้ access token ก่อนเรียก Supabase Regression จำลองกรณี Google authenticate สำเร็จ แต่ไม่มี cached authorization แล้วโค้ดเดิม fail ด้วย `Google did not return an access token.` โค้ดใหม่ผ่านกรณีนี้

หลังใช้วิธีแก้นี้ ผู้ใช้ยืนยันเมื่อ 2026-09-15 ว่า “login ได้แล้ว” จึงยืนยันได้ว่าการแก้ flow ทำให้ login บน Android ที่ทดสอบสำเร็จ สาเหตุในโค้ดคือการผูก identity sign-in เข้ากับ Google API authorization ที่ไม่จำเป็นและไม่รับประกันว่าจะมี access token ส่วน exception ดั้งเดิมบนเครื่องไม่มี log จึงยังแยกไม่ได้ว่า native authorization คืน null หรือ throw ในครั้งนั้น Firebase warning เรื่อง default options ไม่ใช่สิ่งที่ต้องแก้เพื่อให้ login รอบนี้ผ่าน

## บทเรียนสำหรับครั้งถัดไป

- สำหรับ flow และเวอร์ชันที่ตรวจนี้ ให้ใช้ `authenticate()` → `account.authentication.idToken` → Supabase `signInWithIdToken` โดยไม่บังคับ `authorizationForScopes([])` ก่อนแลก session
- ขอ Google API authorization เมื่อมีการใช้ API/scopes นั้นจริง ไม่ใช้การไม่มี cached access token เป็นเหตุปฏิเสธ identity sign-in
- เมื่อแพ็กเกจเปลี่ยน major version ให้เทียบตัวอย่างกับ installed source และ backend requirements ก่อนใช้ โดยเฉพาะ authentication กับ authorization
- เก็บ safe stage/type/code diagnostics เพื่อแยก Google failure, missing ID token และ Supabase rejection; คงข้อมูล Guest จนเกิด auth success จริง

## API ที่ตรวจจริง

Flutter 3.44.0 / Dart 3.12.0; package source ใน pub cache ตาม lock:

- `google_sign_in 7.2.0`: `lib/google_sign_in.dart`, `lib/src/token_types.dart`
- `google_sign_in_android 7.2.17`: `GoogleSignInPlugin.java`
- `supabase_flutter 2.17.2` → `supabase 2.16.1` → `gotrue 2.27.2`: `lib/src/gotrue_client.dart`

`authenticate()` ส่งกลับ account; `account.authentication.idToken` เป็น identity token แบบ nullable ไม่ใช่ Google API access token ใน 7.x

`authorizationForScopes` เรียก authorization แบบ `promptIfUnauthorized: false` และคืน null ได้ ถ้าต้องให้ผู้ใช้ consent ส่วน `authorizeScopes` เปิด prompt ได้ เหมาะเมื่อแอปต้องใช้ Google API scopes จริง แอปนี้ยังไม่มีความต้องการนั้น [Google 7.2 API](https://pub.dev/documentation/google_sign_in/7.2.0/google_sign_in/GoogleSignInAuthorizationClient-class.html)

Empty scope list ผ่าน Dart wrapper ไป Android `AuthorizationRequest.builder().setRequestedScopes(...)` ตามเดิม ไม่มีการเติม default scopes ใน plugin; มันไม่ใช่คำสั่งรับประกันว่าจะได้ cached token การทดสอบรอบนี้ยืนยัน null path ไม่ได้อ้างว่า native SDK ทุกเครื่องจะคืน null หรือ throw แบบเดียวกัน [Android authorization request](https://developers.google.com/android/reference/com/google/android/gms/auth/api/identity/AuthorizationRequest.Builder)

GoTrue SDK รับ `accessToken` เป็น optional และไม่มี check ว่า Google ต้องส่งเสมอ แต่ comment ระบุว่าถ้า ID token มี `at_hash` ให้ส่ง access token คู่กัน ฝั่ง [Supabase Auth server ที่ตรวจ](https://github.com/supabase/auth/blob/master/internal/api/token_oidc.go) รองรับกรณีไม่มี access token โดยยังตรวจ identity token และ audience; ถ้ามี `at_hash` แต่ไม่ได้ส่ง access token ปัจจุบันเตือนใน log พร้อมระบุว่าอนาคตอาจบังคับ ข้อมูลนี้ไม่ยืนยันเวอร์ชันที่ deploy ใน Supabase project ของผู้ใช้

[Supabase Dart reference](https://supabase.com/docs/reference/dart/auth-signinwithidtoken) ยังเขียนว่า access token required สำหรับ Google และตัวอย่างใช้ `GoogleSignIn()`/`signIn()` API เก่า ซึ่งไม่ตรงกับ 7.2.0 การแก้รอบนี้ยึด installed client source และ server implementation ที่ตรวจ ไม่คัดลอกตัวอย่างเก่า

บน Android `serverClientId` ต้องเป็น **Web OAuth client ID** ใช้ explicit Dart config ได้โดยไม่ต้องอาศัย Firebase options และต้องสอดคล้องกับ audience ที่ Supabase อนุญาต ส่วน Android OAuth client ต้องตรง package/signing SHA [Android plugin setup](https://pub.dev/packages/google_sign_in_android/versions/7.2.17)

## วิธีแก้และขอบเขต

- [Repository](../../lib/features/auth/data/supabase_auth_repository.dart) ส่ง native Google ID token ตรงเข้า Supabase `signInWithIdToken` โดยไม่ขอ Google API authorization/scopes เพิ่ม
- ตรวจ missing ID token ก่อนส่ง และตรวจ session/user ก่อนรายงาน success ให้ Supabase เป็นผู้ตรวจและสร้าง session จริง
- Initialization อยู่ใน error boundary ด้วย; cancelled/interrupted ยังคงคืน cancelled
- [Diagnostics](../../lib/features/auth/data/auth_diagnostics.dart) แสดง stage/type/code และ normalized message ใน debug เท่านั้น ข้อความ SDK ดิบ, details, tokens, client IDs และ payload จะไม่ถูกพิมพ์ Unknown message/code ถูก withheld
- [AuthCubit](../../lib/features/auth/presentation/cubit/auth_cubit.dart) คงข้อความไทยและ retry เดิม เพิ่มเพียง safe failure log ไม่เพิ่มการแก้ ownership
- Guest rows ไม่ถูก claim; active owner ยังเปลี่ยนผ่าน auth user event เท่านั้น ไม่เปลี่ยนจากการได้ Google account หรือ outcome อย่างเดียว
- ไม่เปลี่ยน Android config, dependencies หรือเพิ่ม browser/password auth

## อ่าน log แล้วตรวจต่อ

ใช้ debug build ที่มี config จริง แล้วเก็บเฉพาะบรรทัด `[auth]` จาก run console; อย่าส่ง token หรือ auth payload เพื่อ debug

| Stage / code | สิ่งที่ตรวจ |
| --- | --- |
| `configuration / missing_google_configuration` | Build มี `GOOGLE_WEB_CLIENT_ID` หรือไม่ |
| `googleInitialize` หรือ `googleAuthenticate / clientConfigurationError` | Web serverClientId, Android package และ signing SHA |
| `googleAuthenticate / canceled` | อาจเป็น user cancel; Android SDK บาง config error ก็คืน cancelled ได้ ต้องเทียบการกดจริงกับ provider setup |
| `googleIdToken / missing_id_token` | Google authenticate กลับมาแต่ไม่มี ID token |
| `supabaseExchange idToken=present accessToken=not_requested` | ได้ ID token และเริ่ม exchange แล้ว; ไม่ใช่ missing-access-token error |
| `supabaseExchange` พร้อม audience / nonce / provider message | ตรวจ Supabase Google provider และ token requirements ตาม error; อย่าข้าม validation |
| `missing_access_token` หรือ access-token requirement message | เป็น error แยกจาก missing ID token; ถ้า server จริงต้องใช้คู่ token ให้ตรวจข้อกำหนดนั้นก่อนเปลี่ยน flow |
| `supabaseExchange session=established` | Repository ได้ Supabase session/user แล้ว; ตรวจ profile, restore และ logout ต่อ |
| `code=unexpected` หรือ `unclassified` | ดู stage/type และ provider-side logs อย่างปลอดภัย; raw message ถูกซ่อนไว้โดยตั้งใจ |

## ทดสอบ

```powershell
fvm flutter test test/features/auth
fvm flutter analyze
fvm flutter test --coverage
fvm dart run tool/check_coverage.dart
fvm flutter build apk --debug
```

รอบแก้: targeted auth **23 ผ่าน**, full suite **481 ผ่าน**, coverage **96.2%** ≥ 80%, analyze **ไม่มี issue** APK build result บันทึกใน [smoke checklist](../done-tickets/auth-tickets/02-google-signin-android-smoke.md)

Regression อยู่ใน [repository tests](../../test/features/auth/data/supabase_auth_repository_test.dart), [log privacy tests](../../test/features/auth/data/auth_diagnostics_test.dart) และ [Cubit tests](../../test/features/auth/presentation/auth_cubit_test.dart) ทั้งหมด offline/fake SDK ไม่ติดต่อ Google/Supabase จริง จึงยังแทน manual smoke ไม่ได้

Manual result: ผู้ใช้ยืนยัน login ผ่านแล้วเมื่อ 2026-09-15; ยังไม่ได้รายงานรุ่นอุปกรณ์/Android, build SHA หรือ log เพิ่มเติม การยืนยันนี้ครอบคลุม login เท่านั้น ก่อนปิด Ticket 02 ให้ตรวจ profile, Guest data, cancel/error, session restore และ logout ให้ครบใน [Android smoke](../done-tickets/auth-tickets/02-google-signin-android-smoke.md) ไม่มีการ commit จากรอบแก้หรือรอบบันทึกผลนี้
