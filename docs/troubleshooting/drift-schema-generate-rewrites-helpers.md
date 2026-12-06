# regenerate helper ของ migration แล้ว diff หลายพันบรรทัด

วันที่ตรวจ: 2026-12-06 (pop-bento ticket 10) · สถานะ: ยืนยันสาเหตุแล้ว เลี่ยงได้

## อาการ

bump `schemaVersion` แล้วรัน `drift_dev schema generate` ตามขั้นที่ 2 ของกติกาใน `docs/NEXT.md` ได้ `schema_vN.dart` ใหม่ แต่ helper ของทุกเวอร์ชันเดิมใน `test/core/database/generated_migrations/` ถูกเขียนใหม่ด้วย (`schema_v1.dart`–`schema_v7.dart` รวม −9,080 บรรทัด) ทั้งที่ snapshot ใน `drift_schemas/` ของเวอร์ชันเหล่านั้นไม่ได้เปลี่ยน

## วิธีทำซ้ำ

```
dart run drift_dev schema generate drift_schemas/ test/core/database/generated_migrations/
git diff --stat test/core/database/generated_migrations
```

## หลักฐาน

- diff ของ `schema_v1.dart` เปลี่ยน `class Projects extends Table with TableInfo<Projects, ProjectsData>` เป็น `with TableInfo` และลบ `ProjectsData map(...)` กับคลาส `ProjectsData` ออก
- รันใหม่ด้วย `--data-classes --companions` แล้ว `git diff --stat` เหลือแค่ `schema.dart` (+4 −1) กับไฟล์ใหม่ `schema_v8.dart`

## สาเหตุ

helper ที่ commit อยู่ถูกสร้างด้วย `--data-classes --companions` แต่ `drift_schemas/README.md` เดิมเขียนแค่ "`drift_dev schema generate`" ค่าตั้งต้นของคำสั่งไม่สร้าง data class กับ companion จึงเขียนทุกไฟล์ใหม่เป็นแบบไม่มี

## วิธีแก้

```
dart run drift_dev schema generate --data-classes --companions drift_schemas/ test/core/database/generated_migrations/
```

เขียนคำสั่งเต็มไว้ใน `drift_schemas/README.md` แล้ว

## แนวทางที่ลองแล้วไม่ได้ผล

ไม่มี

## ไฟล์ที่เกี่ยวข้อง

- [drift_schemas/README.md](../../drift_schemas/README.md)
- `test/core/database/generated_migrations/`
- [app_database_migration_test.dart](../../test/core/database/app_database_migration_test.dart)

## การตรวจยืนยัน

หลัง regenerate ด้วยคำสั่งเต็ม `flutter test test/core/database/` ผ่านทั้ง 12 ตัว และ helper ของ v1–v7 ไม่มี diff
