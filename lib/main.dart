import 'dart:async';

import 'package:chronoshifts/app.dart';
import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/notifications/notification_gateway.dart';
import 'package:chronoshifts/features/auth/data/auth_config.dart';
import 'package:chronoshifts/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:chronoshifts/features/reminders/application/notification_permission_prompt.dart';
import 'package:chronoshifts/features/reminders/application/reminder_scheduler.dart';
import 'package:chronoshifts/features/reminders/presentation/reminder_tap_cubit.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/sub_visibility_cubit.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/theme_cubit.dart';
import 'package:chronoshifts/features/sync/application/auto_sync_coordinator.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ChronoShift ใช้ immersive full-screen บนมือถือ: ซ่อน status/navigation bar
  // เพื่อให้ UI ใช้พื้นที่จอทั้งหมด ระบบจะแสดงชั่วคราวได้เมื่อผู้ใช้
  // swipe จากขอบจอ แล้วซ่อนกลับอัตโนมัติตามพฤติกรรมของ immersiveSticky.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  // ชื่อเดือนและชื่อวันภาษาไทยของ intl ต้องโหลดก่อน ไม่งั้น DateFormat ที่ใช้
  // locale th จะโยน error ตอนฟอร์แมตครั้งแรก
  await initializeDateFormatting('th');

  if (AuthConfig.isSupabaseConfigured) {
    await Supabase.initialize(
      url: AuthConfig.supabaseUrl,
      publishableKey: AuthConfig.supabaseKey,
    );
  }

  configureDependencies();
  // Restore Supabase's cached session before data repositories begin watching.
  // This selects the right local owner without adding a startup login gate.
  await getIt<AuthCubit>().initialize();
  getIt<AutoSyncCoordinator>().start(syncCurrentSession: false);
  await Future.wait([
    getIt<ThemeCubit>().load(),
    getIt<SubVisibilityCubit>().load(),
  ]);

  // ก่อน runApp เพื่อให้แจ้งเตือนที่ผู้ใช้แตะจนแอปเปิดขึ้นมารออยู่ใน
  // ReminderTapCubit ตั้งแต่ shell สร้างเสร็จ เจ้าของข้อมูลถูกเลือกแล้วด้านบน
  // คิวแรกจึงเป็นนัดของตัวตนที่ถูกต้อง
  final notifications = getIt<NotificationGateway>();
  await notifications.initialize();
  await getIt<ReminderTapCubit>().attach(notifications);
  getIt<ReminderScheduler>().start();

  runApp(const ChronoShiftApp());
  unawaited(getIt<AuthCubit>().refreshSession());
  unawaited(askNotificationPermissionOnce(notifications));
}
