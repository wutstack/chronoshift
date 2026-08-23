import 'package:chronoshifts/core/router/app_router.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

final GetIt getIt = GetIt.instance;

/// ลงทะเบียนของที่ทั้งแอปใช้ร่วมกัน เรียกจาก `main()` ก่อน `runApp`
///
/// อายุของแต่ละอย่าง:
/// - data source / repository / use case → `registerLazySingleton`
/// - bloc ของแต่ละหน้า → `registerFactory` (เกิดใหม่ทุกครั้งที่เข้าหน้านั้น)
/// - cubit ระดับ shell ที่ต้องอยู่ข้าม Lens (ธีม, ตัวกรองโปรเจกต์ของ Space)
///   → `registerLazySingleton` เพราะ Time ต้องสั่งให้ Space กรองโปรเจกต์ได้
///   ตอนผู้ใช้แตะชื่อโปรเจกต์บนไทม์ไลน์ ถ้าเป็น factory จะคนละตัวกัน
void configureDependencies() {
  getIt.registerLazySingleton<GoRouter>(createAppRouter);
}
