import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/app_date_field.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/segment_toggle.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/domain/repositories/task_repository.dart';
import 'package:chronoshifts/features/space/presentation/cubit/project_filter_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/projects_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/tasks_cubit.dart';
import 'package:chronoshifts/features/space/presentation/pages/space_page.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_card.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_form_sheet.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_card.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_form_sheet.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/presentation/cubit/time_view_cubit.dart';
import 'package:chronoshifts/features/time/presentation/widgets/day_view.dart';
import 'package:chronoshifts/features/time/presentation/widgets/time_view_toggle.dart';
import 'package:chronoshifts/features/time/presentation/widgets/week_strip.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'helpers/app_widget_fixture.dart';

final _today = DateTime(2026, 8, 24);
final _utc = DateTime.utc(2026, 8, 23);

Project _project(String id, String name) => Project(
  id: id,
  name: name,
  color: 'purple',
  createdAt: _utc,
  updatedAt: _utc,
);

Task _task() => Task(
  id: 't1',
  title: 'ออกแบบหน้าแรกสำหรับแคมเปญเปิดตัวผลิตภัณฑ์ใหม่',
  done: false,
  detail: 'ตรวจเนื้อหา รูปภาพ และปุ่มเรียกให้ทำงานครบก่อนส่งให้ทีม',
  note: 'รอไฟล์จากทีมการตลาด',
  startDate: _today,
  endDate: _today,
  createdAt: _utc,
  updatedAt: _utc,
);

Subscription _subscription() => Subscription(
  id: 's1',
  name: 'บริการสตรีมมิ่งสำหรับครอบครัวแบบรายเดือน',
  category: SubCategory.entertain,
  billingCycle: BillingCycle.monthly,
  price: 419,
  nextBillingDate: _today.add(const Duration(days: 3)),
  createdAt: _utc,
  updatedAt: _utc,
);

Event _event() => Event(
  id: 'e1',
  title: 'ประชุมวางแผนงานไตรมาสกับทีมออกแบบและทีมการตลาด',
  date: _today,
  start: const Duration(hours: 9, minutes: 30),
  end: const Duration(hours: 10, minutes: 30),
  kind: EventKind.online,
  meetingLink: 'https://meet.example.com/quarter',
  createdAt: _utc,
  updatedAt: _utc,
);

Future<void> _pumpScaled(
  WidgetTester tester,
  Widget child, {
  required double scale,
  bool disableAnimations = false,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: buildLightTheme(),
      locale: const Locale('th'),
      home: MediaQuery(
        data: MediaQueryData(
          textScaler: TextScaler.linear(scale),
          disableAnimations: disableAnimations,
        ),
        child: Scaffold(body: child),
      ),
    ),
  );
}

void _expectAtLeast48(WidgetTester tester, Finder finder) {
  final size = tester.getSize(finder);
  expect(size.width, greaterThanOrEqualTo(48));
  expect(size.height, greaterThanOrEqualTo(48));
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('th');
  });

  setUp(() async {
    await getIt.reset();
    configureDependencies(database: AppDatabase(NativeDatabase.memory()));
  });

  group('text scaling', () {
    appTestWidgets('Space ไม่ overflow ที่ 1.3 และ 2.0', (tester) async {
      final repository = getIt<TaskRepository>();
      await repository.create(
        title: _task().title,
        startDate: _today,
        endDate: _today,
        detail: _task().detail,
        note: _task().note,
      );
      final projects = getIt<ProjectsCubit>()..start();
      final tasks = getIt<TasksCubit>()..start();
      final filter = getIt<ProjectFilterCubit>();

      for (final scale in [1.3, 2.0]) {
        await _pumpScaled(
          tester,
          MultiBlocProvider(
            providers: [
              BlocProvider.value(value: projects),
              BlocProvider.value(value: tasks),
              BlocProvider.value(value: filter),
            ],
            child: SpacePage(todayProvider: () => _today),
          ),
          scale: scale,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'text scale $scale');
        expect(find.text(_task().title), findsOneWidget);
      }
    });

    appTestWidgets('มุมมองวันไม่ overflow ที่ 1.3 และ 2.0', (tester) async {
      for (final scale in [1.3, 2.0]) {
        await _pumpScaled(
          tester,
          DayView(
            projects: const [],
            tasks: [_task()],
            events: [_event()],
            date: _today,
            now: _today,
            onShiftDate: (_) {},
            onSelectDate: (_) {},
            onOpenTask: (_) {},
            onOpenEvent: (_) {},
            onJoinMeeting: (_) {},
          ),
          scale: scale,
        );
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'text scale $scale');
        expect(find.text(_event().title), findsOneWidget);
      }
    });

    appTestWidgets('Sub card ไม่ overflow ที่ 1.3 และ 2.0', (tester) async {
      for (final scale in [1.3, 2.0]) {
        await _pumpScaled(
          tester,
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SubscriptionCard(
                subscription: _subscription(),
                today: _today,
                onTap: () {},
                onToggleAutoRenew: () {},
              ),
            ],
          ),
          scale: scale,
        );
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'text scale $scale');
        expect(find.text(_subscription().name), findsOneWidget);
      }
    });
  });

  group('touch target และ semantics', () {
    appTestWidgets('MinTapTarget shrink-wrap child แต่ยังคงเป้าแตะ 48px', (
      tester,
    ) async {
      const firstKey = Key('first-target');
      const secondKey = Key('second-target');
      await _pumpScaled(
        tester,
        const SizedBox(
          width: 320,
          child: Wrap(
            spacing: 8,
            children: [
              MinTapTarget(
                key: firstKey,
                child: SizedBox(width: 72, height: 32),
              ),
              MinTapTarget(
                key: secondKey,
                child: SizedBox(width: 88, height: 32),
              ),
            ],
          ),
        ),
        scale: 1,
      );

      final first = find.byKey(firstKey);
      final second = find.byKey(secondKey);
      _expectAtLeast48(tester, first);
      _expectAtLeast48(tester, second);
      expect(tester.getSize(first).width, lessThan(320));
      expect(tester.getTopLeft(first).dy, tester.getTopLeft(second).dy);
    });

    appTestWidgets('AppDateField สูงเท่ากันก่อนและหลังมีวันที่', (
      tester,
    ) async {
      const emptyKey = Key('empty-date-field');
      const selectedKey = Key('selected-date-field');

      await _pumpScaled(
        tester,
        Row(
          children: [
            Expanded(
              child: AppDateField(
                key: emptyKey,
                value: null,
                clearable: true,
                onChanged: (_) {},
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppDateField(
                key: selectedKey,
                value: _today,
                clearable: true,
                onChanged: (_) {},
              ),
            ),
          ],
        ),
        scale: 1,
      );

      final emptySize = tester.getSize(find.byKey(emptyKey));
      final selectedSize = tester.getSize(find.byKey(selectedKey));
      expect(emptySize.height, selectedSize.height);
      expect(emptySize.height, greaterThanOrEqualTo(48));
      _expectAtLeast48(tester, find.bySemanticsLabel('ล้างวันที่'));
    });

    appTestWidgets('AppDateField สองช่องบนจอ 360 เหลือที่พอแสดงปี พ.ศ.', (
      tester,
    ) async {
      await _pumpScaled(
        tester,
        Align(
          alignment: Alignment.topLeft,
          // ความกว้างจริงของช่องในฟอร์ม: (360 - 18*2 - 12) / 2
          child: SizedBox(
            width: 156,
            child: AppDateField(
              value: _today,
              clearable: true,
              onChanged: (_) {},
            ),
          ),
        ),
        scale: 1,
      );

      expect(
        tester.getSize(find.text(thaiFullDate(_today))).width,
        greaterThanOrEqualTo(90),
      );
    });

    appTestWidgets('TaskFormSheet เรียง project chip หลายตัวต่อแถวบนมือถือ', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(372, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildLightTheme(),
          locale: const Locale('th'),
          home: Scaffold(
            body: TaskFormSheet(
              projects: [
                _project('p1', 'LINE OA'),
                _project('p2', 'LABEL2'),
                _project('p3', 'ASSET-RFID'),
              ],
              onSave: (_) {},
            ),
          ),
        ),
      );
      await tester.pump();

      // ฟอนต์ทดสอบกว้างกว่าฟอนต์จริงมาก ชิปกล่องเข้าอาจได้แถวของตัวเอง
      // แต่ชิปโปรเจกต์ต้องยังเรียงต่อกันในแถวเดียว ไม่ใช่แถวละตัว
      final lineOa = tester.getCenter(find.text('LINE OA'));
      final label2 = tester.getCenter(find.text('LABEL2'));
      expect(lineOa.dy, label2.dy);
      expect(lineOa.dx, lessThan(label2.dx));
    });

    appTestWidgets(
      'SubscriptionFormSheet เรียง category chip หลายตัวต่อแถวบนมือถือ',
      (tester) async {
        tester.view.physicalSize = const Size(372, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: buildLightTheme(),
            locale: const Locale('th'),
            home: Scaffold(
              body: SubscriptionFormSheet(onSave: (_) {}),
            ),
          ),
        );
        await tester.pump();

        final entertain = tester.getCenter(
          find.text(SubCategory.entertain.label),
        );
        final music = tester.getCenter(find.text(SubCategory.music.label));
        expect(entertain.dy, music.dy);
      },
    );
    appTestWidgets('TimeViewToggle กดพื้นที่ว่างของแต่ละ segment ได้', (
      tester,
    ) async {
      TimeView? selected;
      await _pumpScaled(
        tester,
        SizedBox(
          width: 360,
          child: TimeViewToggle(
            current: TimeView.agenda,
            onSelect: (view) => selected = view,
          ),
        ),
        scale: 1,
      );

      // ฟอนต์ของเทสต์กว้างกว่าฟอนต์จริง แถบอาจเลื่อนอยู่ ใช้ส่วนที่อยู่ในจอ
      final segment = tester
          .getRect(find.bySemanticsLabel('ไทม์ไลน์'))
          .intersect(tester.getRect(find.byType(SegmentToggle<TimeView>)));

      // แตะบริเวณว่างซ้ายสุดของ segment แรก ไม่ใช่บนข้อความ
      expect(segment.height, greaterThanOrEqualTo(48));
      await tester.tapAt(Offset(segment.left + 4, segment.center.dy));
      await tester.pump();

      expect(selected, TimeView.gantt);
    });

    appTestWidgets('checkbox งานมีเป้าแตะอย่างน้อย 48px', (tester) async {
      await _pumpScaled(
        tester,
        TaskCard(
          task: _task(),
          today: _today,
          onTap: () {},
          onToggleDone: () {},
        ),
        scale: 1,
      );

      _expectAtLeast48(tester, find.bySemanticsLabel('ยังไม่เสร็จ'));
    });

    appTestWidgets('MinTapTarget รับแตะได้เต็มพื้นที่ ไม่ใช่แค่บนตัววาด', (
      tester,
    ) async {
      var tapped = 0;
      const key = Key('target');
      await _pumpScaled(
        tester,
        Align(
          alignment: Alignment.topLeft,
          child: GestureDetector(
            onTap: () => tapped++,
            child: const MinTapTarget(
              key: key,
              child: SizedBox(width: 10, height: 10),
            ),
          ),
        ),
        scale: 1,
      );

      await tester.tapAt(
        tester.getTopLeft(find.byKey(key)) + const Offset(2, 2),
      );

      expect(tapped, 1);
    });

    appTestWidgets('แตะพลาดข้างช่องติ๊กนิดเดียว ต้องติ๊ก ไม่ใช่เปิดฟอร์ม', (
      tester,
    ) async {
      var toggled = 0;
      var opened = 0;
      await _pumpScaled(
        tester,
        TaskCard(
          task: _task(),
          today: _today,
          onTap: () => opened++,
          onToggleDone: () => toggled++,
        ),
        scale: 1,
      );

      // ตัววาดกว้าง 23px อยู่กลางเป้าแตะ 48px มุมนี้จึงอยู่นอกตัววาด
      final box = tester.getTopLeft(find.bySemanticsLabel('ยังไม่เสร็จ'));
      await tester.tapAt(box + const Offset(4, 4));

      expect(toggled, 1);
      expect(opened, 0);
    });

    appTestWidgets('การ์ดงานมีหมายเหตุ ไม่ overflow บนจอ 320 ที่ตัวอักษร 1.3', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await _pumpScaled(
        tester,
        ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TaskCard(
              task: _task().copyWith(
                startDate: DateTime(2026, 8, 24),
                endDate: DateTime(2026, 9, 30),
              ),
              today: _today,
              onTap: () {},
              onToggleDone: () {},
            ),
          ],
        ),
        scale: 1.3,
      );

      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.text(_task().title)).width,
        greaterThan(50),
        reason: 'ชื่องานต้องเหลือที่พออ่านได้ ไม่ถูกบีบเป็นแนวตั้ง',
      );
    });

    appTestWidgets('ช่องวันสูง 48px กว้างเต็มหนึ่งในเจ็ด และเข้าประชุม 48px', (
      tester,
    ) async {
      await _pumpScaled(
        tester,
        DayView(
          projects: const [],
          tasks: const [],
          events: [_event()],
          date: _today,
          now: _today,
          onShiftDate: (_) {},
          onSelectDate: (_) {},
          onOpenTask: (_) {},
          onOpenEvent: (_) {},
          onJoinMeeting: (_) {},
        ),
        scale: 1,
      );

      // เจ็ดช่องบนจอ 360 กว้างช่องละ 48 ไม่ได้ ช่องว่างระหว่างช่องจึงเป็น
      // เป้าแตะของช่องข้าง ๆ แต่ละช่องได้เต็มหนึ่งในเจ็ดของแถบ
      final strip = tester.getSize(find.byType(WeekStrip)).width;
      final cell = tester.getSize(
        find.descendant(
          of: find.byType(WeekStrip),
          matching: find.bySemanticsLabel(RegExp('^วัน')),
        ).first,
      );
      expect(cell.height, greaterThanOrEqualTo(48));
      expect(cell.width, closeTo((strip + 6) / 7, 0.01));
      _expectAtLeast48(tester, find.bySemanticsLabel('เข้าประชุม'));
    });

    appTestWidgets('ปุ่มกลับมาวันนี้มี semantics เดียวและเป้าแตะ 48px', (
      tester,
    ) async {
      await _pumpScaled(
        tester,
        DayView(
          projects: const [],
          tasks: const [],
          events: const [],
          date: _today.add(const Duration(days: 1)),
          now: _today,
          onShiftDate: (_) {},
          onSelectDate: (_) {},
          onOpenTask: (_) {},
          onOpenEvent: (_) {},
          onJoinMeeting: (_) {},
        ),
        scale: 1,
      );

      final backToToday = find.bySemanticsLabel('กลับมาวันนี้');
      expect(backToToday, findsOneWidget);
      _expectAtLeast48(tester, backToToday);
    });

    appTestWidgets('ปุ่มต่ออายุมีเป้าแตะ 48px และชิปนับวันบอกระดับเตือน', (
      tester,
    ) async {
      await _pumpScaled(
        tester,
        SubscriptionCard(
          subscription: _subscription(),
          today: _today,
          onTap: () {},
          onToggleAutoRenew: () {},
        ),
        scale: 1,
      );

      _expectAtLeast48(tester, find.bySemanticsLabel('ต่ออัตโนมัติ'));
      expect(
        find.bySemanticsLabel('ใกล้ถึงกำหนด อีก 3 วัน'),
        findsOneWidget,
      );
    });
  });

  group('reduced motion', () {
    appTestWidgets(
      'checkbox และ time toggle ปิด animation เมื่อผู้ใช้ลดการเคลื่อนไหว',
      (
        tester,
      ) async {
        await _pumpScaled(
          tester,
          Column(
            children: [
              TaskCard(
                task: _task(),
                today: _today,
                onTap: () {},
                onToggleDone: () {},
              ),
              TimeViewToggle(current: TimeView.gantt, onSelect: (_) {}),
            ],
          ),
          scale: 1,
          disableAnimations: true,
        );

        for (final animated in tester.widgetList<AnimatedContainer>(
          find.byType(AnimatedContainer),
        )) {
          expect(animated.duration, Duration.zero);
        }
        expect(
          tester
              .widget<AnimatedPositioned>(find.byType(AnimatedPositioned))
              .duration,
          Duration.zero,
        );
      },
    );
  });
}
