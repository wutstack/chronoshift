import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/notifications/local_notification_gateway.dart';
import 'package:chronoshifts/core/notifications/notification_gateway.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/core/router/app_router.dart';
import 'package:chronoshifts/features/auth/data/auth_config.dart';
import 'package:chronoshifts/features/auth/data/drift_guest_data_claim_repository.dart';
import 'package:chronoshifts/features/auth/data/drift_local_account_data_repository.dart';
import 'package:chronoshifts/features/auth/data/guest_claim_decision_store.dart';
import 'package:chronoshifts/features/auth/data/supabase_auth_repository.dart';
import 'package:chronoshifts/features/auth/domain/repositories/auth_repository.dart';
import 'package:chronoshifts/features/auth/domain/repositories/guest_claim_decision_store.dart';
import 'package:chronoshifts/features/auth/domain/repositories/guest_data_claim_repository.dart';
import 'package:chronoshifts/features/auth/domain/repositories/local_account_data_repository.dart';
import 'package:chronoshifts/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:chronoshifts/features/export/data/drift_export_repository.dart';
import 'package:chronoshifts/features/export/data/file_picker_export_file_saver.dart';
import 'package:chronoshifts/features/export/domain/export_file_saver.dart';
import 'package:chronoshifts/features/export/domain/repositories/export_repository.dart';
import 'package:chronoshifts/features/export/presentation/cubit/export_cubit.dart';
import 'package:chronoshifts/features/import/data/drift_import_repository.dart';
import 'package:chronoshifts/features/import/data/file_picker_import_file_picker.dart';
import 'package:chronoshifts/features/import/domain/import_file_picker.dart';
import 'package:chronoshifts/features/import/domain/repositories/import_repository.dart';
import 'package:chronoshifts/features/import/presentation/cubit/import_cubit.dart';
import 'package:chronoshifts/features/reminders/application/reminder_scheduler.dart';
import 'package:chronoshifts/features/reminders/presentation/reminder_tap_cubit.dart';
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
import 'package:chronoshifts/features/sync/application/auto_sync_coordinator.dart';
import 'package:chronoshifts/features/sync/data/project_sync_service.dart';
import 'package:chronoshifts/features/sync/data/supabase_sync_remote.dart';
import 'package:chronoshifts/features/sync/domain/sync_remote.dart';
import 'package:chronoshifts/features/sync/domain/sync_write_notifier.dart';
import 'package:chronoshifts/features/sync/presentation/sync_cubit.dart';
import 'package:chronoshifts/features/time/data/repositories/event_repository_impl.dart';
import 'package:chronoshifts/features/time/domain/repositories/event_repository.dart';
import 'package:chronoshifts/features/time/domain/usecases/event_usecases.dart';
import 'package:chronoshifts/features/time/presentation/cubit/calendar_cubit.dart';
import 'package:chronoshifts/features/time/presentation/cubit/day_cubit.dart';
import 'package:chronoshifts/features/time/presentation/cubit/time_view_cubit.dart';
import 'package:chronoshifts/features/today/presentation/cubit/today_cubit.dart';
import 'package:flutter/foundation.dart';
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
void configureDependencies({
  AppDatabase? database,
  AuthRepository? authRepository,
  SyncRemote? syncRemote,
  NotificationGateway? notificationGateway,
}) {
  getIt
    ..registerLazySingleton<GoRouter>(
      createAppRouter,
      dispose: (router) => router.dispose(),
    )
    ..registerLazySingleton<SettingsRepository>(
      SettingsRepositoryImpl.new,
    )
    ..registerLazySingleton<ThemeCubit>(
      () => ThemeCubit(getIt<SettingsRepository>()),
      dispose: (cubit) => cubit.close(),
    )
    ..registerLazySingleton<SubVisibilityCubit>(
      () => SubVisibilityCubit(getIt<SettingsRepository>()),
      dispose: (cubit) => cubit.close(),
    )
    ..registerLazySingleton<AppDatabase>(
      () => database ?? AppDatabase(),
      dispose: (db) => db.close(),
    )
    ..registerLazySingleton<ActiveOwner>(
      ActiveOwner.new,
      dispose: (owner) => owner.close(),
    )
    ..registerLazySingleton<ExportRepository>(
      () => DriftExportRepository(
        getIt<AppDatabase>(),
        getIt<ActiveOwner>(),
      ),
    )
    ..registerLazySingleton<ExportFileSaver>(
      FilePickerExportFileSaver.new,
    )
    ..registerFactory<ExportCubit>(
      () => ExportCubit(
        getIt<ExportRepository>(),
        getIt<ExportFileSaver>(),
      ),
    )
    ..registerLazySingleton<ImportRepository>(
      () => DriftImportRepository(
        getIt<AppDatabase>(),
        getIt<ActiveOwner>(),
        syncWrites: getIt<SyncWriteNotifier>(),
      ),
    )
    ..registerLazySingleton<ImportFilePicker>(
      FilePickerImportFilePicker.new,
    )
    ..registerFactory<ImportCubit>(
      () => ImportCubit(
        getIt<ImportRepository>(),
        getIt<ImportFilePicker>(),
      ),
    )
    ..registerLazySingleton<AuthRepository>(
      () =>
          authRepository ??
          (AuthConfig.isSupabaseConfigured
              ? SupabaseAuthRepository()
              : const GuestOnlyAuthRepository()),
    )
    ..registerLazySingleton<GuestDataClaimRepository>(
      () => DriftGuestDataClaimRepository(getIt<AppDatabase>()),
    )
    ..registerLazySingleton<GuestClaimDecisionStore>(
      SharedPreferencesGuestClaimDecisionStore.new,
    )
    ..registerLazySingleton<LocalAccountDataRepository>(
      () => DriftLocalAccountDataRepository(getIt<AppDatabase>()),
    )
    ..registerLazySingleton<AuthCubit>(
      () => AuthCubit(
        getIt<AuthRepository>(),
        getIt<ActiveOwner>(),
        getIt<GuestDataClaimRepository>(),
        getIt<GuestClaimDecisionStore>(),
        localAccountData: getIt<LocalAccountDataRepository>(),
        waitForSyncIdle: () => getIt<SyncCubit>().whenIdle(),
      ),
      dispose: (cubit) => cubit.close(),
    )
    ..registerLazySingleton<SyncRemote>(
      () =>
          syncRemote ??
          (AuthConfig.isSupabaseConfigured
              ? SupabaseSyncRemote()
              : const DisabledSyncRemote()),
    )
    ..registerLazySingleton<SyncWriteNotifier>(
      SyncWriteNotifier.new,
      dispose: (notifier) => notifier.close(),
    )
    ..registerLazySingleton<ProjectSyncService>(
      () => ProjectSyncService(
        getIt<AppDatabase>(),
        getIt<ActiveOwner>(),
        getIt<SyncRemote>(),
      ),
    )
    ..registerLazySingleton<SyncCubit>(
      () => SyncCubit(getIt<ProjectSyncService>()),
      dispose: (cubit) => cubit.close(),
    )
    ..registerLazySingleton<AutoSyncCoordinator>(
      () => AutoSyncCoordinator(
        getIt<AuthCubit>(),
        getIt<ActiveOwner>(),
        getIt<SyncCubit>(),
        getIt<SyncWriteNotifier>(),
      ),
      dispose: (coordinator) => coordinator.close(),
    )
    ..registerLazySingleton<ProjectRepository>(
      () => ProjectRepositoryImpl(
        getIt<AppDatabase>(),
        activeOwner: getIt<ActiveOwner>(),
        syncWrites: getIt<SyncWriteNotifier>(),
      ),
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
      dispose: (cubit) => cubit.close(),
    )
    ..registerLazySingleton<TaskRepository>(
      () => TaskRepositoryImpl(
        getIt<AppDatabase>(),
        activeOwner: getIt<ActiveOwner>(),
        syncWrites: getIt<SyncWriteNotifier>(),
      ),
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
      dispose: (cubit) => cubit.close(),
    )
    ..registerLazySingleton<EventRepository>(
      () => EventRepositoryImpl(
        getIt<AppDatabase>(),
        activeOwner: getIt<ActiveOwner>(),
        syncWrites: getIt<SyncWriteNotifier>(),
      ),
    )
    ..registerLazySingleton<WatchEventsByDate>(
      () => WatchEventsByDate(getIt<EventRepository>()),
    )
    ..registerLazySingleton<WatchEventsBetween>(
      () => WatchEventsBetween(getIt<EventRepository>()),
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
    // ระดับ shell ไม่ใช่ของหน้า Time เพราะปุ่ม + ที่เปิดฟอร์มนัดหมายอยู่บน
    // แถบล่างของ shell ซึ่งอยู่เหนือหน้าของ Lens — และฟอร์มต้องรู้ว่ามุมมองวัน
    // เปิดวันไหนค้างอยู่เพื่อใช้เป็นค่าตั้งต้น
    ..registerLazySingleton<DayCubit>(
      () => DayCubit(
        watchEventsBetween: getIt<WatchEventsBetween>(),
        createEvent: getIt<CreateEvent>(),
        updateEvent: getIt<UpdateEvent>(),
        deleteEvent: getIt<DeleteEvent>(),
      ),
      dispose: (cubit) => cubit.close(),
    )
    // ระดับ shell ด้วยเหตุผลเดียวกัน ดูคำอธิบายใน CalendarCubit
    ..registerLazySingleton<CalendarCubit>(
      () => CalendarCubit(watchEventsBetween: getIt<WatchEventsBetween>()),
      dispose: (cubit) => cubit.close(),
    )
    ..registerLazySingleton<ProjectFilterCubit>(
      ProjectFilterCubit.new,
      dispose: (cubit) => cubit.close(),
    )
    ..registerLazySingleton<TimeViewCubit>(
      TimeViewCubit.new,
      dispose: (cubit) => cubit.close(),
    )
    ..registerLazySingleton<SubscriptionRepository>(
      () => SubscriptionRepositoryImpl(
        getIt<AppDatabase>(),
        activeOwner: getIt<ActiveOwner>(),
        syncWrites: getIt<SyncWriteNotifier>(),
      ),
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
    // ระดับ shell เหมือน ProjectsCubit/DayCubit เพราะปุ่ม + ที่เปิดฟอร์ม
    // บริการอยู่บนแถบล่างของ shell ไม่ใช่ในต้นไม้ของหน้า Sub เอง
    ..registerLazySingleton<SubscriptionsCubit>(
      () => SubscriptionsCubit(
        watchSubscriptions: getIt<WatchSubscriptions>(),
        createSubscription: getIt<CreateSubscription>(),
        updateSubscription: getIt<UpdateSubscription>(),
        deleteSubscription: getIt<DeleteSubscription>(),
      ),
      dispose: (cubit) => cubit.close(),
    )
    // ระดับ shell เพราะหัวจอของ shell ต้องอ่านวันที่กับคำทักทายของ Today
    ..registerLazySingleton<TodayCubit>(
      () => TodayCubit(
        watchTasks: getIt<WatchTasks>(),
        watchEventsByDate: getIt<WatchEventsByDate>(),
        watchSubscriptions: getIt<WatchSubscriptions>(),
      ),
      dispose: (cubit) => cubit.close(),
    )
    // แจ้งเตือนทำงานเฉพาะ Android (ADR-0010) แพลตฟอร์มอื่นได้ตัวที่ไม่ทำอะไร
    // จึงยัง build และเปิดแอปได้ตามเดิม
    ..registerLazySingleton<NotificationGateway>(
      () =>
          notificationGateway ??
          (!kIsWeb && defaultTargetPlatform == TargetPlatform.android
              ? LocalNotificationGateway()
              : const NoopNotificationGateway()),
      dispose: (gateway) => gateway.close(),
    )
    ..registerLazySingleton<ReminderScheduler>(
      () => ReminderScheduler(
        getIt<WatchEventsBetween>(),
        getIt<NotificationGateway>(),
      ),
      dispose: (scheduler) => scheduler.close(),
    )
    ..registerLazySingleton<ReminderTapCubit>(
      ReminderTapCubit.new,
      dispose: (cubit) => cubit.close(),
    );

  // เทสต์ส่ง AppDatabase ที่สร้างไว้แล้วเข้ามา แต่ registration ด้านบนเป็น
  // lazy singleton ถ้าเทสต์นั้นไม่เคยอ่านฐานข้อมูล GetIt จะยังไม่ถือว่า
  // singleton ถูกสร้าง และ reset() จะไม่เรียก disposer ให้ instance ที่ถูก
  // สร้างไว้ก่อนเรียก configureDependencies(). Resolve หนึ่งครั้งเพื่อโอน
  // lifecycle ของ injected database ให้ GetIt ดูแลและปิดด้วย db.close().
  if (database != null) {
    getIt<AppDatabase>();
  }
}
