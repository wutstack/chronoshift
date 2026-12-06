import 'dart:async';

import 'package:chronoshifts/app.dart';
import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/notifications/notification_gateway.dart';
import 'package:chronoshifts/features/reminders/presentation/reminder_tap_cubit.dart';
import 'package:chronoshifts/features/splash/presentation/pages/splash_page.dart';
import 'package:chronoshifts/features/time/presentation/cubit/day_cubit.dart';
import 'package:chronoshifts/features/time/presentation/cubit/time_view_cubit.dart';
import 'package:chronoshifts/features/time/presentation/pages/time_page.dart';
import 'package:chronoshifts/features/today/presentation/pages/today_page.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/app_widget_fixture.dart';

class _TapGateway extends NoopNotificationGateway {
  _TapGateway({this.launch});

  final String? launch;
  final controller = StreamController<String>.broadcast();

  @override
  Future<String?> launchPayload() async => launch;

  @override
  Stream<String> get taps => controller.stream;

  @override
  Future<void> close() => controller.close();
}

Future<void> _pastSplash(WidgetTester tester) async {
  await tester.pump(SplashPage.total + const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('th');
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await getIt.reset();
  });

  appTestWidgets('แอปเปิดเพราะแตะแจ้งเตือนนัด พาไปนัดหมายของวันนั้น', (
    tester,
  ) async {
    final gateway = _TapGateway(launch: 'agenda:2026-12-10');
    configureDependencies(
      database: AppDatabase(NativeDatabase.memory()),
      notificationGateway: gateway,
    );
    await getIt<ReminderTapCubit>().attach(gateway);
    getIt<TimeViewCubit>().select(TimeView.gantt);

    await tester.pumpWidget(const ChronoShiftApp());
    await _pastSplash(tester);

    expect(find.byType(TimePage), findsOneWidget);
    expect(find.byType(TodayPage), findsNothing);
    expect(getIt<DayCubit>().state.date, DateTime(2026, 12, 10));
    expect(getIt<TimeViewCubit>().state, TimeView.agenda);
    expect(getIt<ReminderTapCubit>().state, isNull);
  });

  appTestWidgets('แตะแจ้งเตือนตอนแอปเปิดอยู่ พาไปนัดหมายของวันนั้น', (
    tester,
  ) async {
    final gateway = _TapGateway();
    configureDependencies(
      database: AppDatabase(NativeDatabase.memory()),
      notificationGateway: gateway,
    );
    await getIt<ReminderTapCubit>().attach(gateway);

    await tester.pumpWidget(const ChronoShiftApp());
    await _pastSplash(tester);
    expect(find.byType(TodayPage), findsOneWidget);

    gateway.controller.add('agenda:2026-12-24');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(TimePage), findsOneWidget);
    expect(find.byType(TodayPage), findsNothing);
    expect(getIt<DayCubit>().state.date, DateTime(2026, 12, 24));
    expect(getIt<TimeViewCubit>().state, TimeView.agenda);
  });

  appTestWidgets('แอปเปิดเองตามปกติยังเข้า Today', (tester) async {
    final gateway = _TapGateway();
    configureDependencies(
      database: AppDatabase(NativeDatabase.memory()),
      notificationGateway: gateway,
    );
    await getIt<ReminderTapCubit>().attach(gateway);

    await tester.pumpWidget(const ChronoShiftApp());
    await _pastSplash(tester);

    expect(find.byType(TodayPage), findsOneWidget);
    expect(find.byType(TimePage), findsNothing);
  });
}
