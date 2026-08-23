import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

class ChronoShiftApp extends StatelessWidget {
  const ChronoShiftApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'ChronoShift',
      debugShowCheckedModeBanner: false,
      routerConfig: getIt<GoRouter>(),
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      // ค่าตั้งต้นคือตามระบบ — ticket 13 จะให้ผู้ใช้เลือกเองแล้วจำค่าไว้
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
