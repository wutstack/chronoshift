import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/router/app_router.dart';
import 'package:chronoshifts/features/settings/data/settings_repository_impl.dart';
import 'package:chronoshifts/features/settings/domain/repositories/settings_repository.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/sub_visibility_cubit.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/theme_cubit.dart';
import 'package:chronoshifts/features/space/data/repositories/project_repository_impl.dart';
import 'package:chronoshifts/features/space/data/repositories/task_repository_impl.dart';
import 'package:chronoshifts/features/space/domain/repositories/project_repository.dart';
import 'package:chronoshifts/features/space/domain/repositories/task_repository.dart';
import 'package:chronoshifts/features/space/domain/usecases/project_usecases.dart';
import 'package:chronoshifts/features/space/domain/usecases/task_usecases.dart';
import 'package:chronoshifts/features/space/presentation/cubit/project_filter_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/projects_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/tasks_cubit.dart';
import 'package:chronoshifts/features/sub/data/repositories/subscription_repository_impl.dart';
import 'package:chronoshifts/features/sub/domain/repositories/subscription_repository.dart';
import 'package:chronoshifts/features/sub/domain/usecases/subscription_usecases.dart';
import 'package:chronoshifts/features/sub/presentation/cubit/subscriptions_cubit.dart';
import 'package:chronoshifts/features/time/data/repositories/event_repository_impl.dart';
import 'package:chronoshifts/features/time/domain/repositories/event_repository.dart';
import 'package:chronoshifts/features/time/domain/usecases/event_usecases.dart';
import 'package:chronoshifts/features/time/presentation/cubit/day_cubit.dart';
import 'package:chronoshifts/features/time/presentation/cubit/time_view_cubit.dart';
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
///
/// [database] มีไว้ให้เทสต์ใส่ฐานข้อมูลในหน่วยความจำแทนไฟล์จริง
void configureDependencies({AppDatabase? database}) {
  getIt
    ..registerLazySingleton<GoRouter>(createAppRouter)
    ..registerLazySingleton<SettingsRepository>(
      SettingsRepositoryImpl.new,
    )
    ..registerLazySingleton<ThemeCubit>(
      () => ThemeCubit(getIt<SettingsRepository>()),
    )
    ..registerLazySingleton<SubVisibilityCubit>(
      () => SubVisibilityCubit(getIt<SettingsRepository>()),
    )
    ..registerLazySingleton<AppDatabase>(
      () => database ?? AppDatabase(),
      dispose: (db) => db.close(),
    )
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
    )
    // โปรเจกต์เป็นข้อมูลที่ทุก Lens ใช้ร่วมกัน (ไทม์ไลน์ใน ticket 07 ก็ต้องใช้)
    // จึงเป็น singleton ระดับ shell ไม่ใช่ factory ของหน้า Space
    ..registerLazySingleton<ProjectsCubit>(
      () => ProjectsCubit(
        watchProjects: getIt<WatchProjects>(),
        createProject: getIt<CreateProject>(),
        updateProject: getIt<UpdateProject>(),
        deleteProject: getIt<DeleteProject>(),
      ),
    )
    ..registerLazySingleton<TaskRepository>(
      () => TaskRepositoryImpl(getIt<AppDatabase>()),
    )
    ..registerLazySingleton<WatchTasks>(
      () => WatchTasks(getIt<TaskRepository>()),
    )
    ..registerLazySingleton<CreateTask>(
      () => CreateTask(getIt<TaskRepository>()),
    )
    ..registerLazySingleton<UpdateTask>(
      () => UpdateTask(getIt<TaskRepository>()),
    )
    ..registerLazySingleton<DeleteTask>(
      () => DeleteTask(getIt<TaskRepository>()),
    )
    ..registerLazySingleton<ToggleTaskDone>(
      () => ToggleTaskDone(getIt<TaskRepository>()),
    )
    ..registerLazySingleton<TasksCubit>(
      () => TasksCubit(
        watchTasks: getIt<WatchTasks>(),
        createTask: getIt<CreateTask>(),
        updateTask: getIt<UpdateTask>(),
        deleteTask: getIt<DeleteTask>(),
        toggleTaskDone: getIt<ToggleTaskDone>(),
      ),
    )
    ..registerLazySingleton<EventRepository>(
      () => EventRepositoryImpl(getIt<AppDatabase>()),
    )
    ..registerLazySingleton<WatchEventsByDate>(
      () => WatchEventsByDate(getIt<EventRepository>()),
    )
    ..registerLazySingleton<CreateEvent>(
      () => CreateEvent(getIt<EventRepository>()),
    )
    ..registerLazySingleton<UpdateEvent>(
      () => UpdateEvent(getIt<EventRepository>()),
    )
    ..registerLazySingleton<DeleteEvent>(
      () => DeleteEvent(getIt<EventRepository>()),
    )
    ..registerLazySingleton<FindEventConflict>(
      () => FindEventConflict(getIt<EventRepository>()),
    )
    // ระดับ shell ไม่ใช่ของหน้า Time เพราะปุ่ม + ที่เปิดฟอร์มนัดหมายอยู่บน
    // แถบล่างของ shell ซึ่งอยู่เหนือหน้าของ Lens — และฟอร์มต้องรู้ว่ามุมมองวัน
    // เปิดวันไหนค้างอยู่เพื่อใช้เป็นค่าตั้งต้น
    ..registerLazySingleton<DayCubit>(
      () => DayCubit(
        watchEventsByDate: getIt<WatchEventsByDate>(),
        createEvent: getIt<CreateEvent>(),
        updateEvent: getIt<UpdateEvent>(),
        deleteEvent: getIt<DeleteEvent>(),
        findEventConflict: getIt<FindEventConflict>(),
      ),
    )
    ..registerLazySingleton<ProjectFilterCubit>(ProjectFilterCubit.new)
    ..registerLazySingleton<TimeViewCubit>(TimeViewCubit.new)
    ..registerLazySingleton<SubscriptionRepository>(
      () => SubscriptionRepositoryImpl(getIt<AppDatabase>()),
    )
    ..registerLazySingleton<WatchSubscriptions>(
      () => WatchSubscriptions(getIt<SubscriptionRepository>()),
    )
    ..registerLazySingleton<CreateSubscription>(
      () => CreateSubscription(getIt<SubscriptionRepository>()),
    )
    ..registerLazySingleton<UpdateSubscription>(
      () => UpdateSubscription(getIt<SubscriptionRepository>()),
    )
    ..registerLazySingleton<DeleteSubscription>(
      () => DeleteSubscription(getIt<SubscriptionRepository>()),
    )
    ..registerLazySingleton<ToggleSubscriptionAutoRenew>(
      () => ToggleSubscriptionAutoRenew(getIt<SubscriptionRepository>()),
    )
    // ระดับ shell เหมือน ProjectsCubit/DayCubit เพราะปุ่ม + ที่เปิดฟอร์ม
    // บริการอยู่บนแถบล่างของ shell ไม่ใช่ในต้นไม้ของหน้า Sub เอง
    ..registerLazySingleton<SubscriptionsCubit>(
      () => SubscriptionsCubit(
        watchSubscriptions: getIt<WatchSubscriptions>(),
        createSubscription: getIt<CreateSubscription>(),
        updateSubscription: getIt<UpdateSubscription>(),
        deleteSubscription: getIt<DeleteSubscription>(),
        toggleSubscriptionAutoRenew: getIt<ToggleSubscriptionAutoRenew>(),
      ),
    );
}
