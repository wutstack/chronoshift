import 'dart:async';
import 'dart:io';

import 'package:chronoshifts/app.dart';
import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/sub_visibility_cubit.dart';
import 'package:chronoshifts/features/shell/widgets/lens_nav_bar.dart';
import 'package:chronoshifts/features/space/domain/repositories/project_repository.dart';
import 'package:chronoshifts/features/space/domain/repositories/task_repository.dart';
import 'package:chronoshifts/features/space/domain/usecases/task_usecases.dart';
import 'package:chronoshifts/features/space/presentation/cubit/project_filter_cubit.dart';
import 'package:chronoshifts/features/space/presentation/pages/space_page.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_card.dart';
import 'package:chronoshifts/features/splash/presentation/pages/splash_page.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/repositories/subscription_repository.dart';
import 'package:chronoshifts/features/sub/domain/usecases/subscription_usecases.dart';
import 'package:chronoshifts/features/sub/presentation/pages/sub_page.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/domain/repositories/event_repository.dart';
import 'package:chronoshifts/features/time/domain/usecases/event_usecases.dart';
import 'package:chronoshifts/features/time/presentation/cubit/day_cubit.dart';
import 'package:chronoshifts/features/time/presentation/cubit/time_view_cubit.dart';
import 'package:chronoshifts/features/time/presentation/pages/time_page.dart';
import 'package:chronoshifts/features/today/presentation/cubit/today_cubit.dart';
import 'package:chronoshifts/features/today/presentation/pages/today_page.dart';
import 'package:chronoshifts/features/today/presentation/widgets/today_sections.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/app_widget_fixture.dart';

/// วันที่จริงของเครื่อง แต่ตรึงเวลาไว้ที่ 08:12 — มุมมองวันของ Time
/// ใช้วันที่จริง ข้อมูลที่สร้างจึงต้องอยู่วันเดียวกัน
late DateTime _today;
DateTime get _now => _today.add(const Duration(hours: 8, minutes: 12));

DateTime _day(int offset) =>
    DateTime(_today.year, _today.month, _today.day + offset);

Duration _hm(int hour, [int minute = 0]) =>
    Duration(hours: hour, minutes: minute);

Finder _nav(String label) =>
    find.descendant(of: find.byType(LensNavBar), matching: find.text(label));

Finder _seeAll(String section) => find.descendant(
  of: find.byWidgetPredicate(
    (w) => w is TodaySectionHeader && w.title == section,
  ),
  matching: find.text('ดูทั้งหมด'),
);

/// จอสูงพอให้ ListView วาดทุกหมวด แถวที่อยู่นอกจอจะยังไม่ถูกสร้าง
void _tallView(WidgetTester tester, {double width = 400, double scale = 1}) {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = Size(width, 2400);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// ค่าตั้งซ่อน Sub ถูกบันทึกลงที่เก็บของเครื่องหลัง emit — รอมันในโซนเวลา
/// ปลอมของ widget test แล้วค้าง จึงไม่รอ สถานะเปลี่ยนแล้วตั้งแต่ emit
void _hideSub() =>
    unawaited(getIt<SubVisibilityCubit>().setHidden(hidden: true));

/// ใช้ TodayCubit ที่นาฬิกาตรึงไว้ แทนตัวที่อ่านนาฬิกาจริง
Future<void> _pinTodayClock() async {
  await getIt.unregister<TodayCubit>();
  getIt.registerLazySingleton<TodayCubit>(
    () => TodayCubit(
      watchTasks: getIt<WatchTasks>(),
      watchEventsByDate: getIt<WatchEventsByDate>(),
      watchSubscriptions: getIt<WatchSubscriptions>(),
      clock: () => _now,
    ),
    dispose: (cubit) => cubit.close(),
  );
}

Future<void> _pumpApp(WidgetTester tester) async {
  await tester.pumpWidget(const ChronoShiftApp());
  await tester.pump(SplashPage.total + const Duration(milliseconds: 100));
  await tester.pumpAndSettle();
}

Future<void> _seedDay() async {
  final project = await getIt<ProjectRepository>().create(
    name: 'ChronoShift',
    color: 'green',
  );
  final tasks = getIt<TaskRepository>();
  await tasks.create(
    title: 'ส่งแบบร่าง',
    projectId: project.id,
    endDate: _day(-2),
  );
  await tasks.create(title: 'เตรียมสไลด์', endDate: _day(0));
  await tasks.create(
    title: 'อ่านเอกสาร',
    startDate: _day(-1),
    endDate: _day(6),
  );
  await tasks.create(title: 'อนาคต', startDate: _day(3), endDate: _day(5));

  final events = getIt<EventRepository>();
  await events.create(
    title: 'พบลูกค้า',
    date: _day(0),
    start: _hm(10, 30),
    end: _hm(12),
    kind: EventKind.onsite,
    projectId: project.id,
    travelMinutes: 45,
  );
  await events.create(
    title: 'สรุปสปรินต์',
    date: _day(0),
    start: _hm(14),
    end: _hm(15),
    kind: EventKind.online,
    meetingLink: 'meet.google.com/abc-defg-hij',
  );

  final subscriptions = getIt<SubscriptionRepository>();
  await subscriptions.create(
    name: 'Netflix',
    category: SubCategory.entertain,
    billingCycle: BillingCycle.monthly,
    price: 419,
    nextBillingDate: _day(0),
  );
  await subscriptions.create(
    name: 'ไกลออกไป',
    category: SubCategory.cloud,
    billingCycle: BillingCycle.monthly,
    price: 35,
    nextBillingDate: _day(20),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('th');
    // เช็กการตัดคำต้องใช้ฟอนต์จริง ฟอนต์ตั้งต้นของเทสต์กว้างหนึ่ง em ทุกตัว
    final bytes = File('assets/fonts/Anuphan.ttf').readAsBytesSync();
    await (FontLoader(
      'Anuphan',
    )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  });

  setUp(() async {
    await getIt.reset();
    configureDependencies(database: AppDatabase(NativeDatabase.memory()));
    _today = today();
    await _pinTodayClock();
  });

  group('เปิดแอป', () {
    appTestWidgets('splash พาเข้า Today และหัวจอเป็นวันที่ของวันนี้', (
      tester,
    ) async {
      await _pumpApp(tester);

      expect(find.byType(TodayPage), findsOneWidget);
      expect(find.text(thaiFullDate(_now)), findsOneWidget);
      expect(find.text('${thaiWeekday(_now)} · อรุณสวัสดิ์'), findsOneWidget);
      for (final lens in Lens.values) {
        expect(_nav(lens.label), findsOneWidget, reason: lens.name);
      }
    });

    appTestWidgets('ยังไม่มีอะไรเลย ขึ้นหน้าว่างที่เพิ่มงานของวันนี้ได้', (
      tester,
    ) async {
      await _pumpApp(tester);

      expect(find.text('วันนี้ยังว่าง'), findsOneWidget);
      await tester.tap(find.text('เพิ่มงานวันนี้'));
      await tester.pumpAndSettle();

      expect(find.text('งานใหม่'), findsOneWidget);
      expect(find.text(thaiFullDate(_today)), findsWidgets);
    });

    appTestWidgets('กลับมาจากเบื้องหลังข้ามวัน หัวจอเปลี่ยนเป็นวันใหม่ทันที', (
      tester,
    ) async {
      await _pumpApp(tester);
      final yesterday = _now;

      _today = _day(1);
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.paused)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.text(thaiFullDate(_now)), findsOneWidget);
      expect(find.text(thaiFullDate(yesterday)), findsNothing);
    });

    appTestWidgets('ปุ่ม + บน Today เปิดฟอร์มงาน', (tester) async {
      await _pumpApp(tester);

      await tester.tap(
        find.descendant(
          of: find.byType(LensNavBar),
          matching: find.byIcon(Icons.add_rounded),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('งานใหม่'), findsOneWidget);
    });
  });

  group('มีของในวันนี้', () {
    appTestWidgets('แสดงงาน นัด และบริการของวันนี้ครบ', (tester) async {
      _tallView(tester);
      await _seedDay();
      await _pumpApp(tester);

      // งาน: เลยกำหนดก่อน แล้วครบกำหนด แล้วช่วงทำงาน งานอนาคตไม่ขึ้น
      expect(find.text('เลยกำหนด 2 วัน'), findsOneWidget);
      expect(find.text('ครบกำหนด'), findsOneWidget);
      expect(find.text('ช่วงทำงาน'), findsOneWidget);
      expect(find.text('อนาคต'), findsNothing);
      final order = [
        'ส่งแบบร่าง',
        'เตรียมสไลด์',
        'อ่านเอกสาร',
      ].map((t) => tester.getTopLeft(find.text(t)).dy).toList();
      expect(order, orderedEquals([...order]..sort()));

      // นัดถัดไปพร้อมเวลาออกเดินทาง
      expect(find.text('ถัดไป · อีก 2 ชม. 18 นาที'), findsOneWidget);
      expect(find.text('ออกเดินทาง 09:45'), findsOneWidget);
      expect(find.text('เวลาเดินทาง 45 นาที'), findsOneWidget);
      expect(find.text('สรุปสปรินต์'), findsOneWidget);

      // บริการ: เฉพาะที่ตัดภายใน 7 วัน พร้อมยอดเดือนนี้
      expect(find.text('Netflix'), findsOneWidget);
      expect(find.text('ไกลออกไป'), findsNothing);
    });

    appTestWidgets('ติ๊กงานเสร็จจาก Today แล้วงานหายไป', (tester) async {
      _tallView(tester);
      await _seedDay();
      await _pumpApp(tester);

      await tester.tap(
        find.descendant(
          of: find.ancestor(
            of: find.text('เตรียมสไลด์'),
            matching: find.byType(InkWell),
          ),
          matching: find.byType(TaskDoneBox),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();

      expect(find.text('เตรียมสไลด์'), findsNothing);
      expect(find.text('ส่งแบบร่าง'), findsOneWidget);
    });

    appTestWidgets('แตะงานและนัดแล้วเปิดฟอร์มแก้ไขของมัน', (tester) async {
      _tallView(tester);
      await _seedDay();
      await _pumpApp(tester);

      await tester.tap(find.text('ส่งแบบร่าง'));
      await tester.pumpAndSettle();
      expect(find.text('แก้ไขงาน'), findsOneWidget);
      Navigator.of(tester.element(find.text('แก้ไขงาน'))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text('สรุปสปรินต์'));
      await tester.pumpAndSettle();
      expect(find.text('แก้ไขนัดหมาย'), findsOneWidget);
    });

    appTestWidgets('ดูทั้งหมดของงานพา Space แบบไม่กรอง', (tester) async {
      _tallView(tester);
      await _seedDay();
      getIt<ProjectFilterCubit>().select('ค้างจากที่อื่น');
      await _pumpApp(tester);

      await tester.tap(_seeAll('งานวันนี้'));
      await tester.pumpAndSettle();

      expect(find.byType(SpacePage), findsOneWidget);
      expect(getIt<ProjectFilterCubit>().state, isNull);
    });

    appTestWidgets('ดูทั้งหมดของนัดพา Time มุมมองนัดหมายของวันนี้', (
      tester,
    ) async {
      _tallView(tester);
      await _seedDay();
      getIt<TimeViewCubit>().select(TimeView.gantt);
      getIt<DayCubit>().selectDate(_day(5));
      await _pumpApp(tester);

      await tester.tap(_seeAll('นัดหมาย'));
      await tester.pumpAndSettle();

      expect(find.byType(TimePage), findsOneWidget);
      expect(getIt<TimeViewCubit>().state, TimeView.agenda);
      expect(getIt<DayCubit>().state.date, _today);
    });

    appTestWidgets('ดูทั้งหมดของบริการพา Sub', (tester) async {
      _tallView(tester);
      await _seedDay();
      await _pumpApp(tester);

      await tester.tap(_seeAll('ใกล้ตัดเงิน'));
      await tester.pumpAndSettle();

      expect(find.byType(SubPage), findsOneWidget);
    });

    appTestWidgets('งานเกินห้าแถว บอกจำนวนที่เหลือและพาไป Space', (
      tester,
    ) async {
      _tallView(tester);
      final tasks = getIt<TaskRepository>();
      for (var i = 1; i <= 7; i++) {
        await tasks.create(title: 'ค้าง $i', endDate: _day(-i));
      }
      await _pumpApp(tester);

      expect(find.text('อีก 2 รายการ'), findsOneWidget);
      await tester.tap(find.text('อีก 2 รายการ'));
      await tester.pumpAndSettle();

      expect(find.byType(SpacePage), findsOneWidget);
    });

    appTestWidgets('ไม่มีนัดเหลือวันนี้ ไม่มีการ์ดนัดถัดไป', (tester) async {
      _tallView(tester);
      await getIt<EventRepository>().create(
        title: 'เมื่อเช้ามืด',
        date: _day(0),
        start: _hm(6),
        end: _hm(7),
        kind: EventKind.online,
      );
      await _pumpApp(tester);

      expect(find.text('เมื่อเช้ามืด'), findsOneWidget);
      expect(find.text('จบแล้ว'), findsOneWidget);
      expect(find.textContaining('ถัดไป ·'), findsNothing);
      expect(find.text('วันนี้ไม่มีงานค้าง'), findsOneWidget);
    });
  });

  group('นัดที่กำลังเกิดขึ้นและบริการ', () {
    appTestWidgets('นัดออนไลน์ที่กำลังประชุม มีปุ่มเข้าประชุมและบอกว่าชน', (
      tester,
    ) async {
      _tallView(tester);
      final events = getIt<EventRepository>();
      await events.create(
        title: 'ประชุมเช้า',
        date: _day(0),
        start: _hm(8),
        end: _hm(9),
        kind: EventKind.online,
        meetingLink: 'meet.google.com/abc-defg-hij',
      );
      await events.create(
        title: 'โทรหาลูกค้า',
        date: _day(0),
        start: _hm(8, 30),
        end: _hm(9, 30),
        kind: EventKind.online,
      );
      await _pumpApp(tester);

      final card = find.byType(NextEventCard);
      expect(
        find.descendant(
          of: card,
          matching: find.text('กำลังเกิดขึ้น · ถึง 09:00'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('เข้าประชุม')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('ชนกับ "โทรหาลูกค้า"')),
        findsOneWidget,
      );

      await tester.tap(
        find.descendant(of: card, matching: find.text('ประชุมเช้า')),
      );
      await tester.pumpAndSettle();
      expect(find.text('แก้ไขนัดหมาย'), findsOneWidget);
    });

    appTestWidgets('แตะบริการแล้วเปิดฟอร์มแก้ไข', (tester) async {
      _tallView(tester);
      await _seedDay();
      await _pumpApp(tester);

      await tester.tap(find.text('Netflix'));
      await tester.pumpAndSettle();

      expect(find.text('แก้ไข Subscription'), findsOneWidget);
    });

    appTestWidgets('บริการเกินห้าแถว บอกจำนวนที่เหลือและพาไป Sub', (
      tester,
    ) async {
      _tallView(tester);
      final subscriptions = getIt<SubscriptionRepository>();
      for (var i = 0; i < 7; i++) {
        await subscriptions.create(
          name: 'บริการ $i',
          category: SubCategory.other,
          billingCycle: BillingCycle.monthly,
          price: 10,
          nextBillingDate: _day(i),
        );
      }
      await _pumpApp(tester);

      await tester.tap(find.text('อีก 2 รายการ'));
      await tester.pumpAndSettle();

      expect(find.byType(SubPage), findsOneWidget);
    });
  });

  group('ซ่อน Sub', () {
    appTestWidgets('ไม่มีอะไรเกี่ยวกับบริการ และแถบล่างเหลือสามช่อง', (
      tester,
    ) async {
      _tallView(tester);
      await _seedDay();
      _hideSub();
      await _pumpApp(tester);

      expect(find.text('ใกล้ตัดเงิน'), findsNothing);
      expect(find.text('Netflix'), findsNothing);
      expect(find.text('ยอดตัดเงินเดือนนี้'), findsNothing);
      expect(_nav(Lens.sub.label), findsNothing);
      expect(_nav(Lens.today.label), findsOneWidget);
    });

    appTestWidgets('อยู่ที่ Sub แล้วซ่อน กลับมา Today', (tester) async {
      await _pumpApp(tester);
      await tester.tap(_nav(Lens.sub.label));
      await tester.pumpAndSettle();
      expect(find.byType(SubPage), findsOneWidget);

      _hideSub();
      await tester.pumpAndSettle();

      expect(find.byType(TodayPage), findsOneWidget);
    });
  });

  group('การเข้าถึง', () {
    appTestWidgets('หัวหมวดเป็น heading และตัวเลขสรุปอ่านเป็นประโยค', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      _tallView(tester);
      await _seedDay();
      await _pumpApp(tester);

      for (final label in ['งานวันนี้ 3 รายการ', 'นัดหมาย 2 รายการ']) {
        final data = tester
            .getSemantics(find.bySemanticsLabel(label))
            .getSemanticsData();
        expect(data.headingLevel, greaterThan(0), reason: label);
      }
      expect(
        find.bySemanticsLabel('งานวันนี้ 3 งาน เลยกำหนด 1 งาน'),
        findsOneWidget,
      );

      // ช่องติ๊กใน Today บอกชื่องานด้วย เพราะรายการผสมงานจากทุกโปรเจกต์
      expect(
        tester.getSemantics(find.bySemanticsLabel('ส่งแบบร่าง ยังไม่เสร็จ')),
        isSemantics(hasCheckedState: true, isChecked: false),
      );

      // ปุ่ม "ดูทั้งหมด" เป็นโหนดของตัวเอง กรอบไม่กินทั้งแถวหัวหมวด
      for (final lens in ['Space', 'Time', 'Sub']) {
        final node = tester.getSemantics(find.bySemanticsLabel('เปิด $lens'));
        expect(node.rect.width, lessThan(200), reason: lens);
        expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      }
      expect(
        find.bySemanticsLabel('นัดหมาย 2 นัด นัดถัดไป 10:30'),
        findsOneWidget,
      );
      handle.dispose();
    });

    for (final (width, scale) in [(320.0, 1.3), (360.0, 1.0)]) {
      appTestWidgets('จอ $width ตัวอักษร $scale เท่า ไม่ล้นและไม่ถูกตัด', (
        tester,
      ) async {
        _tallView(tester, width: width, scale: scale);
        await _seedDay();
        await _pumpApp(tester);

        expect(tester.takeException(), isNull);
        final cut = tester.allRenderObjects
            .whereType<RenderParagraph>()
            .where((p) => p.didExceedMaxLines)
            .map((p) => p.text.toPlainText())
            .toSet();
        expect(cut, isEmpty);

        // แต่ละก้อนต้องอยู่บรรทัดเดียว ไม่หักคำไทยกลางคำ
        int lines(String text) => tester
            .renderObject<RenderParagraph>(find.text(text))
            .getBoxesForSelection(
              TextSelection(baseOffset: 0, extentOffset: text.length),
            )
            .map((box) => box.top.round())
            .toSet()
            .length;
        for (final piece in ['ออกเดินทาง 09:45', 'เวลาเดินทาง 45 นาที']) {
          expect(lines(piece), 1, reason: piece);
        }
        expect(tester.element(find.byType(TodayPage)).tokens, isA<AppTokens>());
      });
    }
  });
}
