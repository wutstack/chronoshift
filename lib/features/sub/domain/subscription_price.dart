/// กติการาคาของ Subscription ใช้ร่วมกันทั้ง create และ update
library;

/// โยนเมื่อมีคนพยายามบันทึกราคาติดลบ
class InvalidPriceException implements Exception {
  const InvalidPriceException(this.price);

  final double price;

  @override
  String toString() => 'InvalidPriceException($price)';
}

/// ราคาต้องไม่ติดลบ (ศูนย์ได้ = บริการฟรีที่อยากบันทึกไว้เฉย ๆ)
///
/// `supabase/migrations/` ควรมี CHECK ข้อนี้เหมือนกติกาอื่น ๆ ถ้าปล่อยให้บันทึก
/// ค่าติดลบได้ตอนนี้ ยอดตัดเงินเดือนนี้ (ticket 12) จะคำนวณผิดเงียบ ๆ และ
/// ข้อมูลชุดนั้นจะ sync ขึ้น Supabase ไม่ได้ตอน phase 2
void assertValidPrice(double price) {
  if (price < 0) throw InvalidPriceException(price);
}
