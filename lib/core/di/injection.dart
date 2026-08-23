import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/router/app_router.dart';
import 'package:chronoshifts/features/space/data/repositories/project_repository_impl.dart';
import 'package:chronoshifts/features/space/domain/repositories/project_repository.dart';
import 'package:chronoshifts/features/space/domain/usecases/project_usecases.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

final GetIt getIt = GetIt.instance;

/// ลงทะเบียนของที่ทั้งแอปใช้ร่วมกัน เรียกจาก `main()` ก่อน `runApp`
///
/// อายุของแต่ละอย่าง:
/// - ฐานข้อมูล / repository / use case → `registerLazySingleton`
/// - bloc ของแต่ละหน้า → `registerFactory` (เกิดใหม่ทุกครั้งที่เข้าหน้านั้น)
/// - cubit ระดับ shell ที่ต้องอยู่ข้าม Lens (ธีม, ตัวกรองโปรเจกต์ของ Space)
///   → `registerLazySingleton` เพราะ Time ต้องสั่งให้ Space กรองโปรเจกต์ได้
///   ตอนผู้ใช้แตะชื่อโปรเจกต์บนไทม์ไลน์ ถ้าเป็น factory จะคนละตัวกัน
void configureDependencies() {
  getIt
    ..registerLazySingleton<GoRouter>(createAppRouter)
    ..registerLazySingleton<AppDatabase>(AppDatabase.new)
    ..registerLazySingleton<ProjectRepository>(
      () => ProjectRepositoryImpl(getIt<AppDatabase>()),
    )
    ..registerLazySingleton<WatchProjects>(
      () => WatchProjects(getIt<ProjectRepository>()),
    )
    ..registerLazySingleton<CreateProject>(
      () => CreateProject(getIt<ProjectRepository>()),
    )
    ..registerLazySingleton<UpdateProject>(
      () => UpdateProject(getIt<ProjectRepository>()),
    )
    ..registerLazySingleton<DeleteProject>(
      () => DeleteProject(getIt<ProjectRepository>()),
    );
}
