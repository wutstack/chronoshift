/// ข้อมูลของ User หนึ่งคนบนเครื่องนี้ ใช้ตอนลบบัญชี
// ignore: one_member_abstracts
abstract interface class LocalAccountDataRepository {
  /// ลบทุกแถวของ [userId] บนเครื่อง รวมแถวที่ลบแบบ soft delete ไว้แล้ว
  /// และ sync cursor ของเขา ใน transaction เดียว
  ///
  /// ข้อมูลของ Guest และ User อื่นต้องไม่ถูกแตะ
  Future<void> deleteAllOf(String userId);
}
