import 'dart:async';

import 'package:chronoshifts/app.dart';
import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/sub_visibility_cubit.dart';
import 'package:chronoshifts/features/shell/widgets/add_chooser_sheet.dart';
import 'package:chronoshifts/features/shell/widgets/lens_nav_bar.dart';
import 'package:chronoshifts/features/space/domain/repositories/project_repository.dart';
import 'package:chronoshifts/features/space/domain/repositories/task_repository.dart';
import 'package:chronoshifts/features/space/domain/usecases/task_usecases.dart';
import 'package:chronoshifts/features/space/presentation/cubit/project_filter_cubit.dart';
import 'package:chronoshifts/features/space/presentation/pages/space_page.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_card.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_form_sheet.dart';
import 'package:chronoshifts/features/splash/presentation/pages/splash_page.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/repositories/subscription_repository.dart';
import 'package:chronoshifts/features/sub/domain/usecases/subscription_usecases.dart';
import 'package:chronoshifts/features/sub/presentation/pages/sub_page.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/service_icon_tile.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_form_sheet.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/domain/repositories/event_repository.dart';
import 'package:chronoshifts/features/time/domain/usecases/event_usecases.dart';
import 'package:chronoshifts/features/time/presentation/cubit/day_cubit.dart';
import 'package:chronoshifts/features/time/presentation/cubit/time_view_cubit.dart';
import 'package:chronoshifts/features/time/presentation/pages/time_page.dart';
import 'package:chronoshifts/features/time/presentation/widgets/event_form_sheet.dart';
import 'package:chronoshifts/features/today/presentation/cubit/today_cubit.dart';
import 'package:chronoshifts/features/today/presentation/pages/today_page.dart';
import 'package:chronoshifts/features/today/presentation/widgets/today_bento.dart';
import 'package:chronoshifts/features/today/presentation/widgets/today_celebration.dart';
import 'package:chronoshifts/features/today/presentation/widgets/today_sections.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/app_fonts.dart';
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

final Finder _addButton = find.descendant(
  of: find.byType(LensNavBar),
  matching: find.byIcon(Icons.add_rounded),
);

Finder _choice(String text) => find.descendant(
  of: find.byType(AddChooserSheet),
  matching: find.text(text),
);

Future<void> _openChooser(WidgetTester tester) async {
  await tester.tap(_addButton);
  await tester.pumpAndSettle();
  expect(find.byType(AddChooserSheet), findsOneWidget);
}

/// บันทึกฟอร์มแล้วรอให้ Drift เขียนจริงในโซนปกติ ไม่ใช่โซนเวลาปลอมของเทสต์
Future<void> _tapSave(WidgetTester tester) async {
  await tester.tap(find.text('บันทึก'));
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pumpAndSettle();
}

/// แถวงานใน Today ที่มีชื่อ [title]
Finder _taskRow(String title) => find
    .ancestor(
      // ชื่องานขึ้นในกล่องงานวันนี้ด้วย หาเฉพาะในหมวดงาน
      of: find.descendant(
        of: find.byType(TodayTaskList),
        matching: find.text(title),
      ),
      matching: find.byType(InkWell),
    )
    .first;

/// ข้อความ [text] ในหมวดงานวันนี้ — ชื่องานแรกขึ้นในกล่องงานวันนี้ด้วย
Finder _inTasks(String text) => find.descendant(
  of: find.byType(TodayTaskList),
  matching: find.text(text),
);

/// ช่องติ๊กของงาน [title] ใน Today
Finder _doneBox(String title) =>
    find.descendant(of: _taskRow(title), matching: find.byType(TaskDoneBox));

/// ให้การติ๊กถูกเขียนลง Drift และสตรีมส่งรายการใหม่ แล้ววาดหนึ่งเฟรม
/// ไม่ settle เพราะต้องการเห็นจังหวะระหว่างแอนิเมชัน
Future<void> _writeTick(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pump();
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pump();
}

/// จำนวนบรรทัดที่ [text] ใน [finder] ถูกวาดจริง
int _lines(WidgetTester tester, Finder finder, String text) => tester
    .renderObject<RenderParagraph>(finder)
    .getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: text.length),
    )
    .map((box) => box.top.round())
    .toSet()
    .length;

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
    icon: 'netflix',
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
    await loadAppFonts();
  });

  setUp(() async {
    // ไม่ตั้งไว้ การบันทึกค่าซ่อน Sub วิ่งไปหา platform channel จริง แล้ว
    // MissingPluginException โผล่หลังเทสต์จบหรือไม่ขึ้นกับจังหวะเวลา
    SharedPreferences.setMockInitialValues({});
    await getIt.reset();
    configureDependencies(database: AppDatabase(NativeDatabase.memory()));
    _today = today();
    await _pinTodayClock();
  });

  group('เปิดแอป', () {
    appTestWidgets('splash พาเข้า Today ป้ายบนหัวจอเป็นวันที่ของวันนี้', (
      tester,
    ) async {
      await _pumpApp(tester);

      expect(find.byType(TodayPage), findsOneWidget);
      // วันที่ พ.ศ. อยู่ในป้ายบริบท หัวข้อใหญ่เป็นคำทักทาย
      expect(find.text(thaiWeekday(_now)), findsOneWidget);
      expect(find.text(thaiFullDate(_now)), findsOneWidget);
      expect(find.text('อรุณสวัสดิ์'), findsOneWidget);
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
  });

  group('มุมมองวันของ Time ข้ามวัน', () {
    void resumeFromBackground(WidgetTester tester) => tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.paused)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);

    Future<void> openTimeAgenda(WidgetTester tester) async {
      getIt<TimeViewCubit>().select(TimeView.agenda);
      await tapLens(tester, Lens.time);
      expect(find.byType(TimePage), findsOneWidget);
    }

    appTestWidgets('เปิดวันนี้ค้างไว้ข้ามเที่ยงคืน เลื่อนเป็นวันใหม่เอง', (
      tester,
    ) async {
      await _pumpApp(tester);
      await openTimeAgenda(tester);
      final yesterday = _today;
      expect(getIt<DayCubit>().state.date, yesterday);

      // นาฬิกาของ Today เดินทุกต้นนาทีแม้หน้าที่เห็นอยู่เป็น Time
      _today = _day(1);
      await tester.pump(const Duration(minutes: 1));
      await tester.pump();

      expect(getIt<DayCubit>().state.date, _today);
      expect(find.byType(TimePage), findsOneWidget);
    });

    appTestWidgets('กลับมาจากเบื้องหลังข้ามวัน เลื่อนเป็นวันใหม่', (
      tester,
    ) async {
      await _pumpApp(tester);
      await openTimeAgenda(tester);

      _today = _day(2);
      resumeFromBackground(tester);
      // การกลับมาจากเบื้องหลังสั่งรีเฟรช session ด้วย ต้องรอให้จบ
      await tester.pumpAndSettle();

      expect(getIt<DayCubit>().state.date, _today);
    });

    appTestWidgets('ผู้ใช้เลือกวันอื่นไว้เอง ข้ามวันแล้วยังอยู่วันนั้น', (
      tester,
    ) async {
      await _pumpApp(tester);
      await openTimeAgenda(tester);
      final picked = _day(5);
      getIt<DayCubit>().selectDate(picked);
      await tester.pump();

      _today = _day(1);
      resumeFromBackground(tester);
      // การกลับมาจากเบื้องหลังสั่งรีเฟรช session ด้วย ต้องรอให้จบ
      await tester.pumpAndSettle();

      expect(getIt<DayCubit>().state.date, picked);
    });
  });

  group('ปุ่ม + บน Today', () {
    appTestWidgets('เปิดตัวเลือกงาน นัดหมาย บริการ และยกเลิกได้', (
      tester,
    ) async {
      await _pumpApp(tester);
      await _openChooser(tester);

      for (final title in ['งาน', 'นัดหมาย', 'บริการ']) {
        expect(_choice(title), findsOneWidget, reason: title);
      }
      expect(find.byType(TaskFormSheet), findsNothing);

      await tester.tap(find.text('ยกเลิก'));
      await tester.pumpAndSettle();

      expect(find.byType(AddChooserSheet), findsNothing);
      expect(find.byType(TaskFormSheet), findsNothing);
      expect(find.byType(TodayPage), findsOneWidget);
    });

    appTestWidgets('เลือกงาน ได้ฟอร์มที่วันเป็นวันนี้ บันทึกแล้วขึ้นใน Today', (
      tester,
    ) async {
      _tallView(tester);
      await _pumpApp(tester);
      await _openChooser(tester);
      await tester.tap(_choice('งาน'));
      await tester.pumpAndSettle();

      final form = find.byType(TaskFormSheet);
      expect(find.byType(AddChooserSheet), findsNothing);
      expect(form, findsOneWidget);
      expect(find.text('งานใหม่'), findsOneWidget);
      // วันเริ่มและวันจบ
      expect(
        find.descendant(
          of: form,
          matching: find.text(thaiWeekdayDate(_today, today: _today)),
        ),
        findsNWidgets(2),
      );

      await tester.enterText(
        find.descendant(of: form, matching: find.byType(TextField)).first,
        'ซื้อของเข้าบ้าน',
      );
      await tester.pump();
      await _tapSave(tester);

      expect(find.byType(TodayPage), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(TodayTaskList),
          matching: find.text('ซื้อของเข้าบ้าน'),
        ),
        findsOneWidget,
      );
      expect(find.text('วันนี้ยังว่าง'), findsNothing);
    });

    appTestWidgets('เลือกนัดหมาย วันเป็นวันนี้แม้ Time เปิดค้างวันอื่น', (
      tester,
    ) async {
      _tallView(tester);
      getIt<DayCubit>().selectDate(_day(5));
      await _pumpApp(tester);
      await _openChooser(tester);
      await tester.tap(_choice('นัดหมาย'));
      await tester.pumpAndSettle();

      final form = find.byType(EventFormSheet);
      expect(form, findsOneWidget);
      expect(find.text('นัดหมายใหม่'), findsOneWidget);
      expect(
        find.descendant(of: form, matching: find.text(thaiFullDate(_today))),
        findsOneWidget,
      );
      expect(
        find.descendant(of: form, matching: find.text(thaiFullDate(_day(5)))),
        findsNothing,
      );

      await tester.enterText(
        find.descendant(of: form, matching: find.byType(TextField)).first,
        'นัดจากหน้าแรก',
      );
      await tester.pump();
      await _tapSave(tester);

      expect(find.byType(TodayPage), findsOneWidget);
      expect(find.text('นัดจากหน้าแรก'), findsWidgets);
    });

    appTestWidgets('เลือกบริการ ได้ฟอร์มบริการใหม่', (tester) async {
      await _pumpApp(tester);
      await _openChooser(tester);
      await tester.tap(_choice('บริการ'));
      await tester.pumpAndSettle();

      expect(find.byType(AddChooserSheet), findsNothing);
      expect(find.byType(SubscriptionFormSheet), findsOneWidget);
      expect(find.text('Subscription ใหม่'), findsOneWidget);
    });

    appTestWidgets('ซ่อน Sub แล้วไม่มีตัวเลือกบริการ', (tester) async {
      _hideSub();
      await _pumpApp(tester);
      await _openChooser(tester);

      expect(_choice('งาน'), findsOneWidget);
      expect(_choice('นัดหมาย'), findsOneWidget);
      expect(_choice('บริการ'), findsNothing);
    });

    for (final (lens, form) in [
      (Lens.space, TaskFormSheet),
      (Lens.time, EventFormSheet),
      (Lens.sub, SubscriptionFormSheet),
    ]) {
      appTestWidgets('บน ${lens.label} ปุ่ม + เปิดฟอร์มทันที', (tester) async {
        await _pumpApp(tester);
        await tapLens(tester, lens);

        await tester.tap(_addButton);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(AddChooserSheet), findsNothing);
        expect(find.byType(form), findsOneWidget);
      });
    }

    appTestWidgets('screen reader ได้ยินว่าเพิ่ม เปิดตัวเลือก และชื่อชนิด', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pumpApp(tester);

      expect(
        tester.getSemantics(_addButton),
        isSemantics(
          label: 'เพิ่ม',
          hint: 'เปิดตัวเลือก',
          isButton: true,
          hasTapAction: true,
        ),
      );

      await _openChooser(tester);
      for (final choice in AddChoice.values) {
        expect(
          tester.getSemantics(find.bySemanticsLabel(choice.title)),
          isSemantics(
            hint: choice.description,
            isButton: true,
            hasTapAction: true,
          ),
          reason: choice.title,
        );
      }
      handle.dispose();
    });

    for (final (width, scale) in [(320.0, 1.3), (360.0, 1.0)]) {
      appTestWidgets(
        'จอ $width ตัวอักษร $scale เท่า ตัวเลือกไม่ล้น ปุ่มยกเลิกพ้นแถบท่าทาง',
        (tester) async {
          tester.view
            ..devicePixelRatio = 1
            ..physicalSize = Size(width, 640)
            ..systemGestureInsets = const FakeViewPadding(bottom: 32);
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await _pumpApp(tester);
          await _openChooser(tester);

          expect(tester.takeException(), isNull);
          // คำอธิบายบรรทัดเดียว ไม่หักคำไทยกลางคำ
          for (final choice in AddChoice.values) {
            for (final text in [choice.title, choice.description]) {
              expect(_lines(tester, _choice(text), text), 1, reason: text);
            }
          }
          final cancel = tester.getRect(
            find.widgetWithText(OutlinedButton, 'ยกเลิก'),
          );
          expect(cancel.bottom, lessThanOrEqualTo(640 - 32));
        },
      );
    }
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
      ].map((t) => tester.getTopLeft(_inTasks(t)).dy).toList();
      expect(order, orderedEquals([...order]..sort()));

      // นัดถัดไปพร้อมเวลาออกเดินทาง
      final card = find.byType(NextEventCard);
      expect(
        find.descendant(of: card, matching: find.text('ถัดไป')),
        findsOneWidget,
      );
      expect(find.text('อีก 2 ชม. 18 นาที'), findsOneWidget);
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
            of: _inTasks('เตรียมสไลด์'),
            matching: find.byType(InkWell),
          ),
          matching: find.byType(TaskDoneBox),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();

      expect(_inTasks('เตรียมสไลด์'), findsNothing);
      expect(_inTasks('ส่งแบบร่าง'), findsOneWidget);
    });

    appTestWidgets('งานที่ติ๊กเห็นเครื่องหมายถูกก่อน แล้วยุบหายไป', (
      tester,
    ) async {
      _tallView(tester);
      await _seedDay();
      await _pumpApp(tester);

      await tester.tap(_doneBox('เตรียมสไลด์'));
      await _writeTick(tester);

      // ฐานข้อมูลบันทึกแล้วและ Today ได้รายการใหม่ แต่แถวยังค้างอยู่ระหว่างยุบ
      expect(
        find.descendant(
          of: find.byWidgetPredicate(
            (w) => w is TodaySectionHeader && w.title == 'งานวันนี้',
          ),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
      expect(_inTasks('เตรียมสไลด์'), findsOneWidget);
      expect(tester.widget<TaskDoneBox>(_doneBox('เตรียมสไลด์')).done, isTrue);
      final slot = find
          .ancestor(
            of: _inTasks('เตรียมสไลด์'),
            // กรอบที่ยุบของแถว — ตัวใกล้สุด การ์ดเองตัดขอบด้วยมุมมน
            matching: find.byType(ClipRect),
          )
          .first;
      final rowHeight = tester.getSize(slot).height;

      // ค้างเต็มแถวให้เห็นเครื่องหมายถูกก่อน แล้วค่อยยุบ
      await tester.pump(motionCollapseHold * 0.9);
      expect(tester.getSize(slot).height, rowHeight);
      await tester.pump(motionCollapseHold * 0.1 + motionCollapse * 0.5);
      expect(tester.getSize(slot).height, lessThan(rowHeight));

      await tester.pumpAndSettle();
      expect(_inTasks('เตรียมสไลด์'), findsNothing);
      expect(_inTasks('ส่งแบบร่าง'), findsOneWidget);
      expect(_inTasks('อ่านเอกสาร'), findsOneWidget);
    });

    appTestWidgets('ลดการเคลื่อนไหว งานที่ติ๊กหายทันที', (tester) async {
      _tallView(tester);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await _seedDay();
      await _pumpApp(tester);

      await tester.tap(_doneBox('เตรียมสไลด์'));
      await _writeTick(tester);

      expect(_inTasks('เตรียมสไลด์'), findsNothing);
      expect(_inTasks('ส่งแบบร่าง'), findsOneWidget);
    });

    appTestWidgets('งานที่หลุดจากรายการเพราะแก้จากที่อื่น หายทันทีไม่ยุบ', (
      tester,
    ) async {
      _tallView(tester);
      await _seedDay();
      await _pumpApp(tester);

      final tasks = getIt<TaskRepository>();
      final task = (await tester.runAsync(
        () => tasks.watchAll().first,
      ))!.firstWhere((t) => t.title == 'เตรียมสไลด์');
      await tester.runAsync(
        () => tasks.update(task.copyWith(startDate: _day(3), endDate: _day(4))),
      );
      await _writeTick(tester);

      expect(_inTasks('เตรียมสไลด์'), findsNothing);
    });

    appTestWidgets('แตะงานและนัดแล้วเปิดฟอร์มแก้ไขของมัน', (tester) async {
      _tallView(tester);
      await _seedDay();
      await _pumpApp(tester);

      await tester.tap(_inTasks('ส่งแบบร่าง'));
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
      expect(find.byType(NextEventCard), findsNothing);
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
        find.descendant(of: card, matching: find.text('กำลังเกิดขึ้น')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('ถึง 09:00')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('เข้าประชุม')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('ชนกับ “โทรหาลูกค้า”')),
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

      // การ์ดท้ายแถวที่เลื่อนแนวนอน อยู่นอกจอจนกว่าจะเลื่อนไปหา
      await tester.ensureVisible(find.text('อีก 2 รายการ'));
      await tester.pumpAndSettle();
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
  group('Pop Bento', () {
    /// ข้อความ [text] ในกล่องตัวเลข
    Finder inBento(String text) => find.descendant(
      of: find.byType(TodayBento),
      matching: find.text(text),
    );

    void reduceMotion(WidgetTester tester) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
    }

    /// เปิดแอปจนกล่องตัวเลขขึ้นเฟรมแรก — ยังไม่ settle ตัวเลขยังนับอยู่
    Future<void> pumpUntilBento(WidgetTester tester) async {
      await tester.pumpWidget(const ChronoShiftApp());
      await tester.pump(SplashPage.total + const Duration(milliseconds: 100));
      for (var i = 0; i < 60; i++) {
        if (find.byType(TodayBento).evaluate().isNotEmpty) return;
        await tester.pump(const Duration(milliseconds: 16));
      }
      fail('กล่องตัวเลขไม่ขึ้น');
    }

    appTestWidgets('หัวข้อบอกจำนวนงานและนัดของวันนี้เป็นป้าย', (tester) async {
      _tallView(tester);
      await _seedDay();
      await _pumpApp(tester);

      expect(find.text('วันนี้มี'), findsOneWidget);
      expect(find.text('3 งาน'), findsOneWidget);
      expect(find.text('2 นัด'), findsOneWidget);
    });

    appTestWidgets('แตะกล่องงานวันนี้ ไป Space แบบไม่กรอง', (tester) async {
      _tallView(tester);
      await _seedDay();
      getIt<ProjectFilterCubit>().select('ค้างจากที่อื่น');
      await _pumpApp(tester);

      await tester.tap(inBento('งานวันนี้'));
      await tester.pumpAndSettle();

      expect(find.byType(SpacePage), findsOneWidget);
      expect(getIt<ProjectFilterCubit>().state, isNull);
    });

    appTestWidgets('แตะกล่องนัดหมาย ไป Time มุมมองนัดหมายของวันนี้', (
      tester,
    ) async {
      _tallView(tester);
      await _seedDay();
      getIt<TimeViewCubit>().select(TimeView.gantt);
      getIt<DayCubit>().selectDate(_day(5));
      await _pumpApp(tester);

      await tester.tap(inBento('นัดหมาย'));
      await tester.pumpAndSettle();

      expect(find.byType(TimePage), findsOneWidget);
      expect(getIt<TimeViewCubit>().state, TimeView.agenda);
      expect(getIt<DayCubit>().state.date, _today);
    });

    appTestWidgets('แตะ Time บนแถบล่าง เปิดนัดหมายของวันนี้ทุกครั้ง', (
      tester,
    ) async {
      _tallView(tester);
      await _seedDay();
      getIt<TimeViewCubit>().select(TimeView.gantt);
      getIt<DayCubit>().selectDate(_day(5));
      await _pumpApp(tester);

      for (var round = 0; round < 2; round++) {
        await tapLens(tester, Lens.time);
        expect(find.byType(TimePage), findsOneWidget);
        expect(getIt<TimeViewCubit>().state, TimeView.agenda);
        expect(getIt<DayCubit>().state.date, _today, reason: 'รอบ $round');

        // ดูวันอื่นในมุมมองอื่นแล้วออกไป กลับมาต้องเป็นวันนี้อีก
        getIt<DayCubit>().selectDate(_day(5));
        getIt<TimeViewCubit>().select(TimeView.gantt);
        await tester.pump();
        await tapLens(tester, Lens.space);
      }
    });

    appTestWidgets('เข้า Space และ Sub ทุกครั้ง ตัวเลขนับขึ้นจากศูนย์', (
      tester,
    ) async {
      _tallView(tester);
      await _seedDay();
      await _pumpApp(tester);

      for (var round = 0; round < 2; round++) {
        await tester.tap(_nav(Lens.space.label));
        await tester.pump();
        // ป้ายบริบทบนหัวจอนับขึ้นพร้อมเนื้อ
        expect(find.text('ค้าง 0 งาน ·'), findsOneWidget, reason: 'รอบ $round');
        await tester.pumpAndSettle();
        expect(find.text('ค้าง 0 งาน ·'), findsNothing);

        await tester.tap(_nav(Lens.sub.label));
        await tester.pump();
        expect(find.text('0 รายการ'), findsOneWidget);
        await tester.pumpAndSettle();
        expect(find.text('0 รายการ'), findsNothing);
      }
    });

    appTestWidgets('แตะกล่องใกล้ตัดเงิน ไป Sub', (tester) async {
      _tallView(tester);
      await _seedDay();
      await _pumpApp(tester);

      await tester.tap(inBento('ใกล้ตัดเงิน'));
      await tester.pumpAndSettle();

      expect(find.byType(SubPage), findsOneWidget);
    });

    appTestWidgets('ตัวเลขนับขึ้นทุกครั้งที่เข้า Today', (tester) async {
      _tallView(tester);
      await _seedDay();
      await pumpUntilBento(tester);

      // เฟรมแรกของกล่องเริ่มที่ศูนย์ (งาน 3 และนัด 2)
      expect(inBento('0'), findsNWidgets(2));
      // easeOutCubic ที่ 10% ของเวลา ได้ราว 27% ของค่า
      await tester.pump(motionCount * 0.1);
      expect(inBento('1'), findsWidgets);
      await tester.pumpAndSettle();
      expect(inBento('0'), findsNothing);
      expect(inBento('3'), findsOneWidget);

      // สลับ Lens ไปกลับ นับใหม่ทุกครั้ง (เจ้าของงานขอ 2026-12-06)
      for (var round = 0; round < 2; round++) {
        await tapLens(tester, Lens.space);
        await tester.tap(_nav(Lens.today.label));
        await tester.pump();
        expect(inBento('0'), findsNWidgets(2), reason: 'รอบ ${round + 1}');
        await tester.pumpAndSettle();
        expect(inBento('3'), findsOneWidget);
      }

      // ข้อมูลเปลี่ยนแล้วหน้าวาดใหม่ ตัวเลขเปลี่ยนเป็นค่าใหม่ทันที ไม่นับใหม่
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => getIt<TaskRepository>().create(
          title: 'งานด่วน',
          endDate: _day(0),
        ),
      );
      await _writeTick(tester);
      expect(inBento('4'), findsOneWidget);
    });

    appTestWidgets('ลดการเคลื่อนไหว ตัวเลขขึ้นค่าจริงทันที', (tester) async {
      _tallView(tester);
      reduceMotion(tester);
      await _seedDay();
      await pumpUntilBento(tester);

      expect(inBento('3'), findsOneWidget);
      expect(inBento('2'), findsOneWidget);
    });

    appTestWidgets('ปิดแอประหว่างตัวเลขกำลังนับ ไม่มีตัวจับเวลาค้าง', (
      tester,
    ) async {
      _tallView(tester);
      await _seedDay();
      await pumpUntilBento(tester);

      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    });

    appTestWidgets('ปิดแอประหว่างงานที่ติ๊กกำลังค้าง ไม่มีตัวจับเวลาค้าง', (
      tester,
    ) async {
      _tallView(tester);
      await _seedDay();
      await _pumpApp(tester);

      await tester.tap(_doneBox('เตรียมสไลด์'));
      await _writeTick(tester);
      await tester.pump(motionCollapseHold * 0.5);

      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    });

    appTestWidgets('แถวงานมีป้ายโปรเจกต์และป้ายสถานะ', (tester) async {
      _tallView(tester);
      await _seedDay();
      await _pumpApp(tester);

      expect(
        find.descendant(
          of: _taskRow('ส่งแบบร่าง'),
          matching: find.text('ChronoShift'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _taskRow('เตรียมสไลด์'),
          matching: find.text('กล่องเข้า'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _taskRow('ส่งแบบร่าง'),
          matching: find.text('เลยกำหนด 2 วัน'),
        ),
        findsOneWidget,
      );
    });

    appTestWidgets('นัดที่ชนกันบอกทั้งสองแถวพร้อมไอคอน', (tester) async {
      _tallView(tester);
      final events = getIt<EventRepository>();
      for (final (title, start, end) in [
        ('สแตนด์อัพ', _hm(10), _hm(11)),
        ('รีวิวงาน', _hm(10, 30), _hm(11, 30)),
      ]) {
        await events.create(
          title: title,
          date: _day(0),
          start: start,
          end: end,
          kind: EventKind.online,
        );
      }
      await _pumpApp(tester);

      final list = find.byType(TodayEventList);
      for (final text in ['ชนกับ “รีวิวงาน”', 'ชนกับ “สแตนด์อัพ”']) {
        expect(
          find.descendant(of: list, matching: find.text(text)),
          findsOneWidget,
          reason: text,
        );
      }
      expect(
        find.descendant(
          of: list,
          matching: find.byIcon(Icons.warning_amber_rounded),
        ),
        findsNWidgets(2),
      );
    });

    appTestWidgets('ใกล้ตัดเงินเป็นแถวเลื่อนแนวนอน พร้อมยอดเดือนนี้', (
      tester,
    ) async {
      _tallView(tester);
      await _seedDay();
      await _pumpApp(tester);

      expect(
        find.ancestor(
          of: find.text('Netflix'),
          matching: find.byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.right,
          ),
        ),
        findsOneWidget,
      );
      expect(find.text('ยอดตัดเงินเดือนนี้'), findsOneWidget);
    });

    appTestWidgets('การ์ดเล็กใช้ไอคอนบริการ ไม่มีไอคอนเป็นตัวอักษรแรก', (
      tester,
    ) async {
      _tallView(tester);
      await _seedDay();
      await getIt<SubscriptionRepository>().create(
        name: 'ยิมใกล้บ้าน',
        category: SubCategory.fitness,
        billingCycle: BillingCycle.monthly,
        price: 990,
        nextBillingDate: _day(2),
      );
      await _pumpApp(tester);

      ServiceIconTile tileOf(String name) => tester.widget(
        find.descendant(
          of: find.ancestor(
            of: find.text(name),
            matching: find.byType(InkWell),
          ),
          matching: find.byType(ServiceIconTile),
        ),
      );
      expect(tileOf('Netflix').icon, 'netflix');
      expect(tileOf('Netflix').size, ServiceIconTile.compact);
      expect(tileOf('ยิมใกล้บ้าน').icon, isNull);
      expect(find.text('ยิ'), findsOneWidget);
    });

    appTestWidgets('ป้ายบริบทของ Space และ Sub บอกจำนวนจริง', (tester) async {
      final handle = tester.ensureSemantics();
      _tallView(tester);
      await _seedDay();
      await _pumpApp(tester);

      expect(
        find.bySemanticsLabel('${thaiWeekday(_now)} ${thaiFullDate(_now)}'),
        findsOneWidget,
      );

      // สี่งาน (รวมงานอนาคต) ติ๊กเสร็จไปหนึ่ง เหลือค้างสาม ในโปรเจกต์เดียว
      await tester.tap(_doneBox('เตรียมสไลด์'));
      await _writeTick(tester);
      await tester.pumpAndSettle();
      await tapLens(tester, Lens.space);
      expect(find.text('ค้าง 3 งาน ·'), findsOneWidget);
      expect(find.text('1 โปรเจกต์'), findsOneWidget);
      expect(find.bySemanticsLabel('ค้าง 3 งาน 1 โปรเจกต์'), findsOneWidget);

      await tapLens(tester, Lens.sub);
      expect(find.text('2 รายการ'), findsOneWidget);
      handle.dispose();
    });

    group('ปุ่ม + และตัวเลือก', () {
      AnimatedRotation fab(WidgetTester tester) => tester.widget(
        find.descendant(
          of: find.byType(LensNavBar),
          matching: find.byType(AnimatedRotation),
        ),
      );

      double rise(WidgetTester tester, String title) => tester
          .widget<FadeTransition>(
            find
                .ancestor(
                  of: _choice(title),
                  matching: find.byType(FadeTransition),
                )
                .first,
          )
          .opacity
          .value;

      appTestWidgets('ปุ่ม + หมุนเป็น × ระหว่างตัวเลือกเปิด', (tester) async {
        await _pumpApp(tester);
        expect(fab(tester).turns, 0);
        expect(fab(tester).duration, motionFab);

        await _openChooser(tester);
        expect(fab(tester).turns, 0.125);

        await tester.tap(find.text('ยกเลิก'));
        await tester.pumpAndSettle();
        expect(fab(tester).turns, 0);
      });

      appTestWidgets('ตัวเลือกเป็นปุ่มพื้นสีของชนิด ไล่ขึ้นทีละปุ่ม', (
        tester,
      ) async {
        await _pumpApp(tester);
        await tester.tap(_addButton);
        await tester.pump();
        await tester.pump(motionStagger * 1.5);

        // ปุ่มแรกเริ่มขึ้นแล้ว ปุ่มสุดท้ายยังรอคิว
        expect(rise(tester, 'งาน'), greaterThan(0));
        expect(rise(tester, 'บริการ'), 0);

        await tester.pumpAndSettle();
        for (final choice in AddChoice.values) {
          expect(rise(tester, choice.title), 1, reason: choice.title);
          final fill = tester
              .widget<Material>(
                find.ancestor(
                  of: _choice(choice.title),
                  matching: find.byType(Material),
                ).first,
              )
              .color;
          expect(fill, choice.lens.accent.hex, reason: choice.title);
        }
      });

      appTestWidgets('ลดการเคลื่อนไหว ตัวเลือกขึ้นครบทันที ปุ่มหมุนทันที', (
        tester,
      ) async {
        reduceMotion(tester);
        await _pumpApp(tester);
        await tester.tap(_addButton);
        await tester.pump();

        expect(fab(tester).duration, Duration.zero);
        for (final choice in AddChoice.values) {
          expect(rise(tester, choice.title), 1, reason: choice.title);
        }
      });

      appTestWidgets('ปิดแอปตอนตัวเลือกกำลังไล่ขึ้น ไม่มีตัวจับเวลาค้าง', (
        tester,
      ) async {
        await _pumpApp(tester);
        await tester.tap(_addButton);
        await tester.pump();
        await tester.pump(motionStagger);

        await tester.pumpWidget(const SizedBox.shrink());
        expect(tester.takeException(), isNull);
      });
    });

    group('เปลี่ยน Lens', () {
      double fade(WidgetTester tester) => tester
          .widget<FadeTransition>(
            find.ancestor(
              of: find.byIcon(Icons.tune_rounded),
              matching: find.byType(FadeTransition),
            ).first,
          )
          .opacity
          .value;

      appTestWidgets('จอใหม่จางเข้า', (tester) async {
        await _pumpApp(tester);
        expect(fade(tester), 1);

        await tester.tap(_nav(Lens.space.label));
        await tester.pump();
        await tester.pump(motionPage * 0.4);
        expect(fade(tester), inExclusiveRange(0, 1));

        await tester.pumpAndSettle();
        expect(fade(tester), 1);
      });

      appTestWidgets('ลดการเคลื่อนไหว จอใหม่ขึ้นทันที', (tester) async {
        reduceMotion(tester);
        await _pumpApp(tester);

        await tester.tap(_nav(Lens.space.label));
        await tester.pump();
        expect(fade(tester), 1);
      });

      appTestWidgets('ปิดแอประหว่างเปลี่ยน Lens ไม่มีตัวจับเวลาค้าง', (
        tester,
      ) async {
        await _pumpApp(tester);
        await tester.tap(_nav(Lens.space.label));
        await tester.pump();
        await tester.pump(motionPage * 0.3);

        await tester.pumpWidget(const SizedBox.shrink());
        expect(tester.takeException(), isNull);
      });
    });
  });

  group('เคลียร์งานวันนี้ครบ', () {
    final sticker = find.text('เคลียร์งานวันนี้');

    Finder header(String title) => find.byWidgetPredicate(
      (w) => w is TodaySectionHeader && w.title == title,
    );
    final confetti = find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is ConfettiPainter,
    );

    void reduceMotion(WidgetTester tester) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
    }

    /// งานวันนี้หนึ่งงาน และ (ถ้า [withEvent]) นัดหนึ่งนัดให้หน้าไม่ว่าง
    Future<void> seedLastTask({bool withEvent = true}) async {
      await getIt<TaskRepository>().create(
        title: 'เตรียมสไลด์',
        endDate: _day(0),
      );
      if (!withEvent) return;
      await getIt<EventRepository>().create(
        title: 'สรุปสปรินต์',
        date: _day(0),
        start: _hm(14),
        end: _hm(15),
        kind: EventKind.online,
      );
    }

    Semantics announcer(WidgetTester tester) => tester.widget<Semantics>(
      find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == TodayCelebration.label,
      ),
    );

    appTestWidgets('ติ๊กงานสุดท้ายของวัน มีพลุและสติกเกอร์ในที่ของหมวดงาน', (
      tester,
    ) async {
      _tallView(tester);
      await seedLastTask();
      await _pumpApp(tester);
      Finder slot() => find
          .ancestor(
            of: _inTasks('เตรียมสไลด์'),
            matching: find.byType(ClipRect),
          )
          .first;
      final rowHeight = tester.getSize(slot()).height;

      await tester.tap(_doneBox('เตรียมสไลด์'));
      await _writeTick(tester);
      await tester.pump(motionCelebrate * 0.3);

      // งานสุดท้ายไม่ค้างให้เห็นเครื่องหมายถูกแบบงานอื่น เริ่มยุบทันที
      expect(tester.getSize(slot()).height, lessThan(rowHeight));
      // พลุ 24 ชิ้นกำลังพุ่ง สติกเกอร์อยู่ใต้หัวหมวดงาน เหนือหมวดนัดหมาย
      expect(confetti, paintsExactlyCountTimes(#drawRRect, 24));
      expect(sticker, findsOneWidget);
      expect(find.text('ไปพักได้เลย'), findsOneWidget);
      final y = tester.getCenter(sticker).dy;
      expect(y, greaterThan(tester.getCenter(header('งานวันนี้')).dy));
      expect(y, lessThan(tester.getCenter(header('นัดหมาย')).dy));
      // งานสุดท้ายไม่ค้างรอ ยุบจางอยู่ใต้สติกเกอร์ และกดไม่ได้แล้ว
      expect(tester.widget<TaskDoneBox>(_doneBox('เตรียมสไลด์')).done, isTrue);

      await tester.pumpAndSettle();
      expect(_inTasks('เตรียมสไลด์'), findsNothing);
      expect(find.text('วันนี้ไม่มีงานค้าง'), findsNothing);
      // พลุจบแล้วไม่วาดอะไร สติกเกอร์ค้างอยู่ที่ขนาดจริง
      expect(confetti, paintsNothing);
      expect(sticker, findsOneWidget);
    });

    appTestWidgets('งานสุดท้ายหายเพราะเลื่อนวันจากที่อื่น ไม่ฉลอง', (
      tester,
    ) async {
      _tallView(tester);
      await seedLastTask();
      await _pumpApp(tester);

      final tasks = getIt<TaskRepository>();
      final all = await tester.runAsync(() => tasks.watchAll().first);
      final task = all!.single;
      await tester.runAsync(
        () => tasks.update(task.copyWith(startDate: _day(3), endDate: _day(4))),
      );
      await _writeTick(tester);
      await tester.pumpAndSettle();

      expect(sticker, findsNothing);
      expect(find.text('วันนี้ไม่มีงานค้าง'), findsOneWidget);
    });

    appTestWidgets('ยังเหลืองาน ไม่ฉลอง', (tester) async {
      _tallView(tester);
      await _seedDay();
      await _pumpApp(tester);

      await tester.tap(_doneBox('เตรียมสไลด์'));
      await _writeTick(tester);
      await tester.pumpAndSettle();

      expect(sticker, findsNothing);
      expect(_inTasks('ส่งแบบร่าง'), findsOneWidget);
    });

    appTestWidgets('ลดการเคลื่อนไหว ไม่มีพลุ สติกเกอร์ขึ้นทันที', (
      tester,
    ) async {
      _tallView(tester);
      reduceMotion(tester);
      await seedLastTask();
      await _pumpApp(tester);

      await tester.tap(_doneBox('เตรียมสไลด์'));
      await _writeTick(tester);

      expect(_inTasks('เตรียมสไลด์'), findsNothing);
      expect(confetti, paintsNothing);
      final pop = tester.widget<Opacity>(
        find.ancestor(of: sticker, matching: find.byType(Opacity)).first,
      );
      expect(pop.opacity, 1);
      expect(tester.hasRunningAnimations, isFalse);
    });

    appTestWidgets('ประกาศให้ screen reader ฟังครั้งเดียว', (tester) async {
      _tallView(tester);
      await seedLastTask();
      await _pumpApp(tester);

      await tester.tap(_doneBox('เตรียมสไลด์'));
      await _writeTick(tester);
      expect(announcer(tester).properties.liveRegion, isTrue);

      // หน้าถูกวาดใหม่ด้วยเหตุอื่น สติกเกอร์ยังอยู่แต่ไม่ประกาศซ้ำ
      _hideSub();
      await tester.pumpAndSettle();
      expect(sticker, findsOneWidget);
      expect(announcer(tester).properties.liveRegion, isFalse);
    });

    appTestWidgets('ออกจากหน้าแล้วกลับมา เป็นข้อความว่างเดิม ไม่ฉลองซ้ำ', (
      tester,
    ) async {
      _tallView(tester);
      await seedLastTask();
      await _pumpApp(tester);

      await tester.tap(_doneBox('เตรียมสไลด์'));
      await _writeTick(tester);
      await tester.pumpAndSettle();
      expect(sticker, findsOneWidget);

      await tapLens(tester, Lens.space);
      await tapLens(tester, Lens.today);
      await tester.pumpAndSettle();

      expect(sticker, findsNothing);
      expect(confetti, findsNothing);
      expect(find.text('วันนี้ไม่มีงานค้าง'), findsOneWidget);
    });

    appTestWidgets('วันนี้ว่างทั้งหน้าหลังติ๊ก ยังฉลองในที่ของหมวดงาน', (
      tester,
    ) async {
      _tallView(tester);
      await seedLastTask(withEvent: false);
      await _pumpApp(tester);

      await tester.tap(_doneBox('เตรียมสไลด์'));
      await _writeTick(tester);
      await tester.pumpAndSettle();
      expect(sticker, findsOneWidget);
      expect(find.byType(TodayTaskList), findsOneWidget);

      // ออกแล้วกลับมา เป็นหน้าว่างของวันนี้ตามปกติ
      await tapLens(tester, Lens.space);
      await tapLens(tester, Lens.today);
      await tester.pumpAndSettle();
      expect(sticker, findsNothing);
      expect(find.text('เพิ่มงานวันนี้'), findsOneWidget);
    });

    appTestWidgets('มีงานวันนี้เข้ามาใหม่ระหว่างฉลอง สติกเกอร์หลีกให้รายการ', (
      tester,
    ) async {
      _tallView(tester);
      await seedLastTask();
      await _pumpApp(tester);

      await tester.tap(_doneBox('เตรียมสไลด์'));
      await _writeTick(tester);
      await tester.pumpAndSettle();
      expect(sticker, findsOneWidget);

      final tasks = getIt<TaskRepository>();
      final added = await tester.runAsync(
        () => tasks.create(title: 'ส่งอีเมล', endDate: _day(0)),
      );
      await _writeTick(tester);
      await tester.pumpAndSettle();

      expect(sticker, findsNothing);
      expect(
        find.descendant(
          of: find.byType(TodayTaskList),
          matching: find.text('ส่งอีเมล'),
        ),
        findsOneWidget,
      );

      // การฉลองจบไปแล้ว งานใหม่หายด้วยเหตุอื่นก็ไม่เอาสติกเกอร์กลับมา
      await tester.runAsync(() => tasks.delete(added!.id));
      await _writeTick(tester);
      await tester.pumpAndSettle();
      expect(sticker, findsNothing);
      expect(find.text('วันนี้ไม่มีงานค้าง'), findsOneWidget);
    });

    appTestWidgets('ปิดแอประหว่างพลุ ไม่มีตัวจับเวลาค้าง', (tester) async {
      _tallView(tester);
      await seedLastTask();
      await _pumpApp(tester);

      await tester.tap(_doneBox('เตรียมสไลด์'));
      await _writeTick(tester);
      await tester.pump(motionCelebrate * 0.4);

      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    });

    for (final (name, width, scale) in [
      ('จอ 320 ตัวอักษร 1.3 เท่า', 320.0, 1.3),
      ('จอ 360 ตัวอักษรปกติ', 360.0, 1.0),
    ]) {
      appTestWidgets('$name สติกเกอร์ไม่ล้นและไม่หักกลางคำ', (tester) async {
        _tallView(tester, width: width, scale: scale);
        reduceMotion(tester);
        await seedLastTask();
        await _pumpApp(tester);

        await tester.tap(_doneBox('เตรียมสไลด์'));
        await _writeTick(tester);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        // หัวสติกเกอร์ขึ้นบรรทัดใหม่ได้เฉพาะที่รอยต่อของสองชิ้น
        expect(_lines(tester, sticker, 'เคลียร์งานวันนี้'), 1);
        expect(_lines(tester, find.text('ครบแล้ว!'), 'ครบแล้ว!'), 1);
        expect(_lines(tester, find.text('ไปพักได้เลย'), 'ไปพักได้เลย'), 1);
      });
    }
  });
}
