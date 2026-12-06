# `dart format` แก้ไฟล์ที่ไม่ได้แตะจน diff บวม

วันที่ตรวจ: 2026-12-03 · สถานะ: ยืนยันแล้ว เลี่ยงได้

## อาการ

รัน `dart format lib/features/auth test/features/sync` เพื่อจัดไฟล์ที่เพิ่งแก้ แล้ว `git status` มีไฟล์ที่ไม่ได้ตั้งใจแก้โผล่มาอีก 8 ไฟล์ ไฟล์ที่แก้จริงก็มีบรรทัดเปลี่ยนเกินกว่าที่แก้หลายเท่า เช่น `auth_cubit_test.dart` เปลี่ยน 460 บรรทัด ทั้งที่เพิ่มจริงประมาณ 210

## วิธีทำซ้ำ

```
dart format lib test
git status --short
```

## หลักฐาน

- เทียบ token โดยตัดช่องว่างและ comma ท้ายออก ทั้ง 8 ไฟล์ไม่มีอะไรเปลี่ยน มีแต่การตัดบรรทัดและการลบ trailing comma
- `.github/workflows/ci.yml` ไม่มีขั้นตอนตรวจ format
- `pubspec.yaml` ตั้ง `sdk: ^3.12.0` formatter จึงใช้ tall style ซึ่งลบ trailing comma ที่โค้ดเดิมใส่ไว้

## สาเหตุ

โค้ดใน repo ไม่ได้จัดด้วย formatter ของ SDK ปัจจุบัน และ CI ไม่บังคับ format การรัน `dart format` ทั้งโฟลเดอร์จึงจัดโค้ดเดิมที่ไม่เกี่ยวด้วย

## วิธีเลี่ยง

- รัน `dart format` กับไฟล์ใหม่ที่สร้างเองเท่านั้น
- ไฟล์เดิมให้แก้ด้วยมือตามสไตล์รอบข้าง
- ถ้ารันไปแล้ว ให้เก็บเฉพาะ hunk ที่ token เปลี่ยนจริง: เทียบ `git show HEAD:<file>` กับไฟล์ปัจจุบันด้วย `difflib` ทีละ hunk ถ้าตัดช่องว่างและ comma แล้วเหมือนกัน ให้ใช้บรรทัดเดิม

## เกิดซ้ำ 2026-12-06 (pop-bento ticket 09)

รัน `dart format test/features/sub lib/features/sub …` และ `dart format test/core` แล้วมีไฟล์ที่ไม่ได้แตะโผล่ 6 ไฟล์ (`date_status_test.dart`, `local_ownership_test.dart`, `multi_user_isolation_test.dart`, `app_theme_test.dart`, `billing_countdown_test.dart`, `subscription_form_sheet.dart`) คืนด้วย `git checkout -- <file>` ได้ทันที

ข้อควรรู้ของวิธีคืน hunk: `difflib.SequenceMatcher` แบ่ง hunk ละเอียดกว่า diff ของ git hunk ที่ formatter ย้ายบรรทัดไปมาจึงถูกแบ่งเป็นหลายชิ้นที่แต่ละชิ้น token ไม่เท่ากัน และไม่ถูกคืน (รอบนี้เหลือใน `ui_regression_test.dart` กับ `subscription_summary_test.dart`) ไฟล์ที่แก้แค่ไม่กี่จุด ให้ `git checkout` แล้วทำการแก้ซ้ำบนไฟล์สะอาดด้วยสคริปต์แทน ตรวจผลด้วย `git diff -U0 <file> | grep "^@@"` ว่าเหลือเฉพาะ hunk ที่ตั้งใจแก้

## เกิดซ้ำ 2026-12-06 (notification ticket 02)

รัน `dart format` กับไฟล์เทสต์เดิมสี่ไฟล์ที่ต่อท้าย group ใหม่ (`subscription_summary_test.dart` บวม 635 บรรทัด) คืนด้วยวิธีในย่อหน้าก่อน: เก็บไฟล์ที่จัดแล้วไว้ข้างนอก `git checkout` ไฟล์ แล้วต่อเฉพาะ group ใหม่ (ที่จัดรูปแบบแล้ว) กับการแก้จุดเล็กอื่นซ้ำด้วยสคริปต์ เหลือ 3–8 hunk ต่อไฟล์ ครั้งต่อไปให้เขียน group ใหม่ในไฟล์แยกแล้ว format เฉพาะไฟล์นั้นก่อนย้ายเข้าไป

## แนวทางที่ลองแล้วไม่ได้ผล

ไม่มี

## ไฟล์ที่เกี่ยวข้อง

- [ci.yml](../../.github/workflows/ci.yml)
- [pubspec.yaml](../../pubspec.yaml)

## การตรวจยืนยัน

หลังคืน hunk ที่เป็นการจัดรูปแบบ diff ของ ticket 09 เหลือ +605/−6 ใน 11 ไฟล์เดิม และ `flutter analyze` ไม่มีปัญหา
