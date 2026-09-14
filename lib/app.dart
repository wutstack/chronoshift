import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/sub_visibility_cubit.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/theme_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/project_filter_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/projects_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/tasks_cubit.dart';
import 'package:chronoshifts/features/sub/presentation/cubit/subscriptions_cubit.dart';
import 'package:chronoshifts/features/time/presentation/cubit/day_cubit.dart';
import 'package:chronoshifts/features/time/presentation/cubit/time_view_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

class ChronoShiftApp extends StatelessWidget {
  const ChronoShiftApp({super.key});

  @override
  Widget build(BuildContext context) {
    // วางไว้เหนือ router เพราะทั้งหัวจอของ shell และหน้าใน Lens
    // ต้องอ่าน cubit ตัวเดียวกัน
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: getIt<AuthCubit>()),
        BlocProvider.value(value: getIt<ThemeCubit>()),
        BlocProvider.value(value: getIt<SubVisibilityCubit>()),
        BlocProvider.value(value: getIt<ProjectsCubit>()..start()),
        BlocProvider.value(value: getIt<TasksCubit>()..start()),
        BlocProvider.value(value: getIt<DayCubit>()..start()),
        BlocProvider.value(value: getIt<SubscriptionsCubit>()..start()),
        BlocProvider.value(value: getIt<ProjectFilterCubit>()),
        BlocProvider.value(value: getIt<TimeViewCubit>()),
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
