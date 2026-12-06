import 'dart:async';

import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:chronoshifts/features/reminders/application/reminder_scheduler.dart';
import 'package:chronoshifts/features/reminders/presentation/reminder_tap_cubit.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/sub_visibility_cubit.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/theme_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/project_filter_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/projects_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/tasks_cubit.dart';
import 'package:chronoshifts/features/sub/presentation/cubit/subscriptions_cubit.dart';
import 'package:chronoshifts/features/sync/application/auto_sync_coordinator.dart';
import 'package:chronoshifts/features/sync/presentation/sync_cubit.dart';
import 'package:chronoshifts/features/time/presentation/cubit/calendar_cubit.dart';
import 'package:chronoshifts/features/time/presentation/cubit/day_cubit.dart';
import 'package:chronoshifts/features/time/presentation/cubit/time_view_cubit.dart';
import 'package:chronoshifts/features/today/presentation/cubit/today_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

class ChronoShiftApp extends StatefulWidget {
  const ChronoShiftApp({super.key});

  @override
  State<ChronoShiftApp> createState() => _ChronoShiftAppState();
}

class _ChronoShiftAppState extends State<ChronoShiftApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  Future<void> _refreshSessionAndSync() async {
    await getIt<AuthCubit>().refreshSession();
    if (!mounted) return;
    if (getIt.isRegistered<AutoSyncCoordinator>()) {
      getIt<AutoSyncCoordinator>().onResume();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        getIt.isRegistered<ReminderScheduler>()) {
      // เวลาผ่านไประหว่างที่แอปอยู่เบื้องหลัง การเตือนที่เลยไปแล้วต้องหลุด
      // ออกจากคิว และถ้าข้ามวันต้องเลื่อนช่วงวันที่จัดคิว
      getIt<ReminderScheduler>().onResume();
    }
    if (state == AppLifecycleState.resumed && getIt.isRegistered<AuthCubit>()) {
      // Retry session verification opportunistically when connectivity may have
      // returned. AuthCubit keeps the current local User active on transient
      // failures, so this never gates or interrupts local usage.
      unawaited(_refreshSessionAndSync());
    }
  }

  @override
  Widget build(BuildContext context) {
    // วางไว้เหนือ router เพราะทั้งหัวจอของ shell และหน้าใน Lens
    // ต้องอ่าน cubit ตัวเดียวกัน
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: getIt<AuthCubit>()),
        BlocProvider.value(value: getIt<SyncCubit>()),
        BlocProvider.value(value: getIt<ThemeCubit>()),
        BlocProvider.value(value: getIt<SubVisibilityCubit>()),
        BlocProvider.value(value: getIt<ProjectsCubit>()..start()),
        BlocProvider.value(value: getIt<TasksCubit>()..start()),
        BlocProvider.value(value: getIt<DayCubit>()..start()),
        BlocProvider.value(value: getIt<CalendarCubit>()),
        BlocProvider.value(value: getIt<SubscriptionsCubit>()..start()),
        BlocProvider.value(value: getIt<ProjectFilterCubit>()),
        BlocProvider.value(value: getIt<TimeViewCubit>()),
        BlocProvider.value(value: getIt<TodayCubit>()..start()),
        BlocProvider.value(value: getIt<ReminderTapCubit>()),
      ],
      child: _Router(),
    );
  }
}

class _Router extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'ChronoShift',
      debugShowCheckedModeBanner: false,
      routerConfig: getIt<GoRouter>(),
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      themeMode: context.watch<ThemeCubit>().state.themeMode,
      themeAnimationStyle: themeAnimation(context),
      builder: motionAwareInk,
      locale: const Locale('th'),
      supportedLocales: const [Locale('th')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
