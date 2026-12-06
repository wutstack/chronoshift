import 'package:chronoshifts/app.dart';
import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/ownership/active_owner.dart';
import 'package:chronoshifts/features/space/domain/repositories/project_repository.dart';
import 'package:chronoshifts/features/space/domain/repositories/task_repository.dart';
import 'package:chronoshifts/features/space/presentation/cubit/project_filter_cubit.dart';
import 'package:chronoshifts/features/splash/presentation/pages/splash_page.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/repositories/subscription_repository.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/domain/repositories/event_repository.dart';
import 'package:chronoshifts/features/time/presentation/cubit/day_cubit.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/app_widget_fixture.dart';

final _day = DateTime(2026, 9, 23);

Future<String> _seedOwner(String label, String? userId) async {
  getIt<ActiveOwner>().setUserId(userId);
  final project = await getIt<ProjectRepository>().create(
    name: '$label PROJECT',
    color: 'green',
  );
  await getIt<TaskRepository>().create(
    title: '$label TASK',
    projectId: project.id,
  );
  await getIt<EventRepository>().create(
    title: '$label EVENT',
    date: _day,
    start: const Duration(hours: 9),
    end: const Duration(hours: 10),
    kind: EventKind.online,
    projectId: project.id,
  );
  await getIt<SubscriptionRepository>().create(
    name: '$label SUB',
    category: SubCategory.other,
    billingCycle: BillingCycle.monthly,
    price: 99,
    nextBillingDate: _day,
  );
  return project.id;
}

Future<void> _pumpApp(WidgetTester tester) async {
  await tester.pumpWidget(const ChronoShiftApp());
  await tester.pump(SplashPage.total + const Duration(milliseconds: 100));
  await tester.pumpAndSettle();
  await tapLens(tester, Lens.space);
}

Future<void> _switchOwner(
  WidgetTester tester,
  String? userId,
) async {
  getIt<ActiveOwner>().setUserId(userId);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('th');
  });

  setUp(() async {
    await getIt.reset();
    configureDependencies(database: AppDatabase(NativeDatabase.memory()));
  });

  appTestWidgets(
    'Space shows the new owner dataset even when the previous User left '
    'a project filter selected',
    (tester) async {
      await _seedOwner('GUEST', null);
      final aProjectId = await _seedOwner('USER A', 'user-a');
      await _seedOwner('USER B', 'user-b');

      getIt<ActiveOwner>().setUserId('user-a');
      getIt<ProjectFilterCubit>().select(aProjectId);
      await _pumpApp(tester);

      expect(find.text('USER A TASK'), findsOneWidget);
      expect(find.text('GUEST TASK'), findsNothing);
      expect(find.text('USER B TASK'), findsNothing);

      await _switchOwner(tester, null);
      expect(find.text('GUEST TASK'), findsOneWidget);
      expect(find.text('USER A TASK'), findsNothing);
      expect(find.text('USER B TASK'), findsNothing);

      await _switchOwner(tester, 'user-b');
      expect(find.text('USER B TASK'), findsOneWidget);
      expect(find.text('USER A TASK'), findsNothing);
      expect(find.text('GUEST TASK'), findsNothing);

      await _switchOwner(tester, null);
      expect(find.text('GUEST TASK'), findsOneWidget);

      await _switchOwner(tester, 'user-a');
      expect(find.text('USER A TASK'), findsOneWidget);
      expect(find.text('USER B TASK'), findsNothing);
      expect(find.text('GUEST TASK'), findsNothing);
    },
  );

  appTestWidgets('Time never renders events from another active owner', (
    tester,
  ) async {
    await _seedOwner('GUEST', null);
    await _seedOwner('USER A', 'user-a');
    await _seedOwner('USER B', 'user-b');

    getIt<ActiveOwner>().setUserId('user-a');
    await _pumpApp(tester);

    // เข้า Time จากแถบล่างเปิดวันนี้เสมอ เลือกวันของนัดหลังเข้ามาแล้ว
    await tester.tap(find.text(Lens.time.label));
    await tester.pumpAndSettle();
    getIt<DayCubit>().selectDate(_day);
    await tester.pumpAndSettle();

    expect(find.text('USER A EVENT'), findsOneWidget);
    expect(find.text('GUEST EVENT'), findsNothing);
    expect(find.text('USER B EVENT'), findsNothing);

    await _switchOwner(tester, null);
    expect(find.text('GUEST EVENT'), findsOneWidget);
    expect(find.text('USER A EVENT'), findsNothing);

    await _switchOwner(tester, 'user-b');
    expect(find.text('USER B EVENT'), findsOneWidget);
    expect(find.text('USER A EVENT'), findsNothing);
    expect(find.text('GUEST EVENT'), findsNothing);
  });

  appTestWidgets('Sub never renders subscriptions from another active owner', (
    tester,
  ) async {
    await _seedOwner('GUEST', null);
    await _seedOwner('USER A', 'user-a');
    await _seedOwner('USER B', 'user-b');

    getIt<ActiveOwner>().setUserId('user-a');
    await _pumpApp(tester);

    await tester.tap(find.text(Lens.sub.label));
    await tester.pumpAndSettle();

    expect(find.text('USER A SUB'), findsWidgets);
    expect(find.text('GUEST SUB'), findsNothing);
    expect(find.text('USER B SUB'), findsNothing);

    await _switchOwner(tester, null);
    expect(find.text('GUEST SUB'), findsWidgets);
    expect(find.text('USER A SUB'), findsNothing);

    await _switchOwner(tester, 'user-b');
    expect(find.text('USER B SUB'), findsWidgets);
    expect(find.text('USER A SUB'), findsNothing);
    expect(find.text('GUEST SUB'), findsNothing);
  });
}
