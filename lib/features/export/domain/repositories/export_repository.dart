// Export stays behind a repository seam so Drift is exercised independently.
// ignore: one_member_abstracts
abstract interface class ExportRepository {
  Future<String> exportJson();
}

const exportFormat = 'chronoshifts-export';

/// รุ่นของไฟล์ที่ export เขียน
///
/// 1 = ก่อนมี Service icon · 2 = subscriptions มี `icon` (key หรือ `null`)
/// · 3 = events มี `reminder_minutes` กับ `alarm` และ subscriptions มี
/// `reminder_days` กับ `last_billed_date` (ทุกแถวมีช่อง รวม `null`)
/// import รับทุกรุ่นใน [importableExportVersions] ไฟล์ที่ผู้ใช้ export เก็บไว้
/// ก่อนอัปเดตแอปจึงยังนำเข้าได้
const exportVersion = 3;

const Set<int> importableExportVersions = {1, 2, exportVersion};
