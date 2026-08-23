# 10: Sub — บันทึกบริการที่สมัครไว้

**What to build:** ผู้ใช้สลับไป Lens Sub แล้วกดปุ่ม + เพื่อบันทึกบริการพร้อมชื่อ หมวดหมู่ รอบบิล (รายวัน/รายเดือน/รายปี) ราคา วันตัดเงินรอบถัดไป ช่องทางชำระเงิน บัญชีที่ผูกไว้ การต่ออายุอัตโนมัติ หมายเหตุ และสถานะ บริการโผล่เป็นการ์ดที่มีตัวย่อสีตามหมวดหมู่ ชื่อ หมวดหมู่/รอบบิล และราคา แตะการ์ดเพื่อแก้หรือลบ ปิดแอปเปิดใหม่ข้อมูลยังอยู่

**Blocked by:** 03

**Status:** ready-for-agent

- [ ] ตาราง subscriptions ใน drift ครบตามฟอร์มในดีไซน์ (name, category, billing_cycle รวมค่า daily, price, currency, next_billing_date, payment, account, auto_renew, note, status, created_at, updated_at)
- [ ] **v1 รองรับสกุลเงินเดียวคือ ฿**: คอลัมน์ currency ยังมีอยู่และเก็บค่า THB แต่ฟอร์มไม่มีตัวเลือกสกุลเงิน — ต้นแบบให้เลือกสามสกุลแล้วเอาไปบวกรวมกันในการ์ดสรุป ซึ่งเป็นการบวกเลขผิด ถ้าจะรองรับหลายสกุลจริงต้องแยกยอดรวมรายสกุล ค่อยทำใน phase 2
- [ ] domain + repository + use case: list / create / update / delete
- [ ] ฟอร์มใช้ widget ร่วมจาก ticket 03 และมีตัวเลือกหมวดหมู่เจ็ดหมวดกับรอบบิลสามแบบตามดีไซน์ ราคาต้องไม่ติดลบ
- [ ] การ์ดแถวบน: ตัวย่อชื่อในกรอบสีตามหมวดหมู่ + ชื่อ + "หมวดหมู่ · รอบบิล" + ราคาพร้อมหน่วยต่อรอบ
- [ ] empty state ของ Lens Sub เมื่อยังไม่มีบริการเลย
- [ ] เทสต์: use case, repository กับ drift in-memory, bloc, widget test ของฟอร์มและการ์ด

**ดีไซน์อ้างอิง:** `sub.jsx` → `SubView` และแถวบนของ `SubCard` · `sheet.jsx` → `AddSheet` (kind = sub) `CategoryPicker` `Segmented` · `data.jsx` → `SUB_CATEGORIES` `CYCLE` `catOf` `fmtMoney`

**เสร็จเมื่อ:** `flutter analyze` สะอาด · `flutter test` ผ่านทั้งหมด · coverage ยัง ≥ 80%
