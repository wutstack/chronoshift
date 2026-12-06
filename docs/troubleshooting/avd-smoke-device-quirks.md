# ข้อจำกัดของ AVD ตอนทำ Android smoke

วันที่ตรวจ: 2026-12-05 · เพิ่มข้อ 4 2026-12-06 · สถานะ: ยืนยันอาการ + วิธีเลี่ยง ตรวจบน AVD `Pixel_10_Pro` (Android 16, Google Play image) ระหว่างจำลอง DoD ของ v1

## อาการ

1. `adb reboot` แล้ว emulator ปิดไปเลย ไม่บูตกลับมา `adb devices` ว่าง และ `adb wait-for-device` รอไม่จบ
2. `adb install -r` ของ APK debug แบบ x64 (79MB) ล้มด้วย `INSTALL_FAILED_INSUFFICIENT_STORAGE: Failed to override installation location` ทั้งที่ `/data` เหลือ 448MB ส่วน APK release (24.4MB) ติดตั้งได้
3. หลังเปิด emulator ใหม่แบบ cold boot นาฬิกากลับเป็นเวลาจริงของเครื่อง host แม้ตั้ง `auto_time 0` และ `cmd alarm set-time` ไว้ก่อนปิด
4. (2026-12-06, pop-bento ticket 12) `flutter run --profile` ขณะที่ในเครื่องลง APK release แบบ `--split-per-abi` ไว้ ได้ `INSTALL_FAILED_VERSION_DOWNGRADE: Update version code 1 is older than current 4001` แล้ว flutter **ถอนแอปเดิมทิ้งเองและลงใหม่** ข้อมูลทั้งหมดในแอป (Guest ของ smoke รอบก่อน ๆ) หายโดยไม่ถาม

## สาเหตุ

- ข้อ 1–3 ยืนยันจากผลข้างบน
- ข้อ 4 ยืนยันแล้ว: APK แยกตาม ABI ได้ version code แบบ `1000 × ABI + build number` (x86_64 = 4001) ส่วน `flutter run` ไม่แยก ABI จึงเป็น 1 นับเป็นการลดรุ่น และเมื่อ `adb install` ล้มด้วยเหตุนี้ `flutter run` เลือกถอนแอปแล้วลงใหม่ ซึ่งลบข้อมูลของแอปไปด้วย
- ข้อสันนิษฐาน (ยังไม่ได้ไล่): ข้อ 2 เพราะ Android กันพื้นที่ขั้นต่ำของ `/data` ไว้ระหว่างติดตั้ง APK ใหญ่ ส่วนข้อ 1 ยังไม่รู้ว่าเป็นที่ image นี้หรือที่การตั้งค่าของ AVD

## วิธีเลี่ยง

- **ต้องปิดเปิดเครื่อง:** บอกเจ้าของงานก่อน แล้วเปิดกลับด้วย `"$LOCALAPPDATA/Android/Sdk/emulator/emulator.exe" -avd Pixel_10_Pro -no-snapshot-load` (cold boot) รอ `getprop sys.boot_completed` เป็น `1`
  ถ้า agent เปิด emulator เป็นงานเบื้องหลังของ session ตัวเอง emulator จะถูกปิดตามเมื่องานนั้นหมดเวลาหรือ session จบ ให้เปิดแบบแยกออกจาก session เช่น `Start-Process` ของ PowerShell หรือให้เจ้าของงานเปิดจาก Android Studio
- **ต้องการเห็นคำเตือน overflow หรือเปิดฐานข้อมูลด้วย `run-as`:** build debug ลงไม่ได้ ตรวจด้วย build release แทน: overflow ดูจากภาพหน้าจอ ข้อมูลเทียบจาก `uiautomator dump` ก่อนกับหลัง (ดูวิธีใน `docs/done-tickets/tickets/v1-dod-android-smoke.md`) อย่าลบแอปอื่นในเครื่องเพื่อหาที่
- **หลัง cold boot:** ตั้ง `cmd alarm set-time` ใหม่ก่อนเปิดแอป ถ้าการทดสอบผูกกับเวลา
- **ต้องการ `flutter run --profile` หรือ build ที่ไม่ได้แยก ABI บนเครื่องที่มีข้อมูลทดสอบ:** ส่งออกข้อมูลจากตั้งค่าก่อน (หรือบอกเจ้าของงานว่าข้อมูลจะหาย) เพราะจะถูกถอนแอป ถ้าต้องการแค่วัดเฟรม ใช้ APK release ที่ลงอยู่แล้วกับภาพหน้าจอ/`screenrecord` แทน หรือ build profile ด้วย `--split-per-abi` (version code 4001 เท่ากัน ลงทับได้)

## แนวทางที่ลองแล้วไม่ได้ผล

- `pm trim-caches 2G` ก่อนติดตั้ง APK debug — พื้นที่ไม่เพิ่ม ยังติดตั้งไม่ได้

## ไฟล์ที่เกี่ยวข้อง

- [v1-dod-android-smoke.md](../done-tickets/tickets/v1-dod-android-smoke.md)
- [ขับ TalkBack ผ่าน adb](driving-talkback-over-adb.md)

## การตรวจยืนยัน

```bash
adb devices -l
adb -s emulator-5554 shell "df -h /data | tail -1; getprop sys.boot_completed; date"
```

รอบ 2026-12-05: หลัง cold boot `sys.boot_completed=1` ภายในราว 25 วินาที `date` เป็นเวลาจริง ข้อมูลในแอปครบ
