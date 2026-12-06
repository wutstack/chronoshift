import 'dart:async';

import 'package:chronoshifts/app.dart';
import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/utils/thai_money_format.dart';
import 'package:chronoshifts/core/widgets/app_date_field.dart';
import 'package:chronoshifts/core/widgets/app_date_picker.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/app_time_picker.dart';
import 'package:chronoshifts/core/widgets/segment_toggle.dart';
import 'package:chronoshifts/core/widgets/settings_row.dart';
import 'package:chronoshifts/features/settings/domain/theme_preference.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/theme_cubit.dart';
import 'package:chronoshifts/features/shell/widgets/lens_nav_bar.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/domain/task_grouping.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_form_sheet.dart';
import 'package:chronoshifts/features/space/presentation/widgets/space_overview_card.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_form_sheet.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_group_card.dart';
import 'package:chronoshifts/features/splash/presentation/pages/splash_page.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/repositories/subscription_repository.dart';
import 'package:chronoshifts/features/sub/domain/service_icon.dart';
import 'package:chronoshifts/features/sub/domain/subscription_summary.dart';
import 'package:chronoshifts/features/sub/domain/usecases/subscription_usecases.dart';
import 'package:chronoshifts/features/sub/presentation/cubit/subscriptions_cubit.dart';
import 'package:chronoshifts/features/sub/presentation/pages/sub_page.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/service_icon_picker.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_card.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_form_sheet.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_summary_card.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/presentation/cubit/time_view_cubit.dart';
import 'package:chronoshifts/features/time/presentation/widgets/calendar_view.dart';
import 'package:chronoshifts/features/time/presentation/widgets/day_view.dart';
import 'package:chronoshifts/features/time/presentation/widgets/event_form_sheet.dart';
import 'package:chronoshifts/features/time/presentation/widgets/event_time_sheet.dart';
import 'package:chronoshifts/features/time/presentation/widgets/gantt_view.dart';
import 'package:chronoshifts/features/time/presentation/widgets/schedule_bar.dart';
import 'package:chronoshifts/features/time/presentation/widgets/week_strip.dart';
import 'package:chronoshifts/features/today/domain/today_digest.dart';
import 'package:chronoshifts/features/today/presentation/cubit/today_cubit.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/widgets/text_width_test.dart' show NonlinearScaler;
import 'helpers/app_fonts.dart';
import 'helpers/app_widget_fixture.dart';
import 'helpers/date_picker_helpers.dart';

final _utc = DateTime.utc(2026);
final _day = DateTime(2026, 11, 7);

void _setView(
  WidgetTester tester, {
  required double width,
  required double height,
  double scale = 1,
  double bottomInset = 0,
  double gestureInset = 0,
  double keyboard = 0,
}) {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = Size(width, height)
    ..padding = FakeViewPadding(bottom: bottomInset)
    ..viewPadding = FakeViewPadding(bottom: bottomInset)
    ..systemGestureInsets = FakeViewPadding(bottom: gestureInset)
    ..viewInsets = FakeViewPadding(bottom: keyboard);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Widget _app(Widget home, {ThemeData? theme}) => MaterialApp(
  theme: theme ?? buildLightTheme(),
  locale: const Locale('th'),
  supportedLocales: const [Locale('th')],
  localizationsDelegates: const [
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: Scaffold(body: home),
);

/// เปิด [builder] ใน bottom sheet จริง
/// sheet ที่ฝังในหน้าเฉย ๆ ไม่เจอ inset แบบเดียวกับตอนใช้งาน
Future<void> _pumpInSheet(WidgetTester tester, WidgetBuilder builder) async {
  await tester.pumpWidget(
    _app(
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showAppSheet<void>(
            context: context,
            builder: builder,
          ),
          child: const Text('เปิด'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('เปิด'));
  await _settle(tester);
}

/// เฟรมแรกหลังเปิดแค่เริ่มอนิเมชัน เฟรมถัดไปถึงจะอยู่ที่ตำแหน่งสุดท้าย
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Set<String> _truncated(WidgetTester tester) => tester.allRenderObjects
    .whereType<RenderParagraph>()
    .where((paragraph) => paragraph.didExceedMaxLines)
    .map((paragraph) => paragraph.text.toPlainText())
    .toSet();

/// ทำตัวเป็น screen reader: สั่งแตะผ่าน semantics ไม่ใช่ผ่านนิ้ว
void _activate(WidgetTester tester, Finder finder) {
  final node = tester.getSemantics(finder);
  expect(
    node.getSemanticsData().hasAction(SemanticsAction.tap),
    isTrue,
    reason: 'ปุ่มต้องมี action แตะให้ screen reader สั่งได้',
  );
  tester.binding.renderViews.first.owner!.semanticsOwner!.performAction(
    node.id,
    SemanticsAction.tap,
  );
}

double _contrast(Color a, Color b) {
  final x = a.computeLuminance();
  final y = b.computeLuminance();
  return (x > y ? x + 0.05 : y + 0.05) / (x > y ? y + 0.05 : x + 0.05);
}

Task _task({DateTime? start, DateTime? end}) => Task(
  id: 't1',
  title: 'งานทดสอบ',
  done: false,
  startDate: start,
  endDate: end,
  createdAt: _utc,
  updatedAt: _utc,
);

Subscription _sub({
  String name = 'บริการ',
  double price = 100,
  BillingCycle cycle = BillingCycle.monthly,
  SubscriptionStatus status = SubscriptionStatus.active,
}) => Subscription(
  id: 's1',
  name: name,
  category: SubCategory.cloud,
  billingCycle: cycle,
  price: price,
  nextBillingDate: _day.add(const Duration(days: 4)),
  status: status,
  createdAt: _utc,
  updatedAt: _utc,
);

Event _event(String title, {String id = 'e1'}) => Event(
  id: id,
  title: title,
  date: _day,
  start: const Duration(hours: 9),
  end: const Duration(hours: 10),
  kind: EventKind.online,
  createdAt: _utc,
  updatedAt: _utc,
);

/// นัดอีกใบในวันเดียวกัน เวลาเดียวกับ [_event] จึงชนกัน
Event _other(String title) => _event(title, id: 'e2');

/// นัดของวันสำหรับฟอร์มนัด
Stream<List<Event>> Function(DateTime) _dayOf(List<Event> events) =>
    (_) => Stream.value(events);

class _FixedSubscriptions implements SubscriptionRepository {
  _FixedSubscriptions(this.items);

  final List<Subscription> items;

  @override
  Stream<List<Subscription>> watchAll() => Stream.value(items);

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('th');
    // ฟอนต์ตั้งต้นของเทสต์กว้างหนึ่ง em ทุกตัว
    // เช็กเรื่องความกว้างต้องใช้ฟอนต์จริง
    await loadAppFonts();
  });

  group('ธีม', () {
    test('ข้อความใน dialog ใช้ฟอนต์ของแอปทั้งสองธีม', () {
      for (final theme in [buildLightTheme(), buildDarkTheme()]) {
        expect(theme.dialogTheme.titleTextStyle?.fontFamily, 'Anuphan');
        expect(theme.dialogTheme.contentTextStyle?.fontFamily, 'Anuphan');
      }
    });

    test('ข้อความเตือนสีแดงอ่านออกบนพื้นธีมมืด', () {
      final t = buildDarkTheme().extension<AppTokens>()!;
      expect(
        _contrast(t.statusOverdueFg, t.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(_contrast(t.statusOverdueFg, t.inset), greaterThanOrEqualTo(4.5));
      expect(
        _contrast(
          t.statusOverdueFg,
          Color.alphaBlend(t.statusOverdueBg, t.surface),
        ),
        greaterThanOrEqualTo(4.5),
      );
      expect(buildDarkTheme().colorScheme.error, t.statusOverdueFg);
    });

    test('ปุ่มหลักอ่านออกทั้งสองธีม', () {
      for (final theme in [buildLightTheme(), buildDarkTheme()]) {
        final style = theme.filledButtonTheme.style!;
        expect(
          _contrast(
            style.foregroundColor!.resolve({})!,
            style.backgroundColor!.resolve({})!,
          ),
          greaterThanOrEqualTo(4.5),
        );
      }
    });
  });

  group('แถบปุ่มล่างของ sheet', () {
    Rect saveRect(WidgetTester tester) => tester.getRect(
      find
          .ancestor(of: find.text('บันทึก'), matching: find.byType(Container))
          .first,
    );

    testWidgets('ปุ่มบันทึกอยู่พ้นขอบล่างของระบบ', (tester) async {
      _setView(tester, width: 390, height: 844, bottomInset: 34);
      await tester.pumpWidget(
        _app(
          Align(
            alignment: Alignment.bottomCenter,
            child: SheetSaveBar(label: 'บันทึก', onSave: () {}),
          ),
        ),
      );

      expect(saveRect(tester).bottom, lessThanOrEqualTo(844 - 34));
    });

    testWidgets('ปุ่มบันทึกอยู่พ้นแถบท่าทางของระบบ', (tester) async {
      _setView(tester, width: 390, height: 844, gestureInset: 32);
      await tester.pumpWidget(
        _app(
          Align(
            alignment: Alignment.bottomCenter,
            child: SheetSaveBar(label: 'บันทึก', onSave: () {}),
          ),
        ),
      );

      expect(saveRect(tester).bottom, lessThanOrEqualTo(844 - 32));
    });

    testWidgets('ปุ่มปิดอยู่พ้นขอบล่างของระบบ', (tester) async {
      _setView(tester, width: 390, height: 844, bottomInset: 34);
      await tester.pumpWidget(
        _app(
          const Align(
            alignment: Alignment.bottomCenter,
            child: SheetCloseBar(label: 'เสร็จสิ้น'),
          ),
        ),
      );

      expect(
        tester.getRect(find.byType(OutlinedButton)).bottom,
        lessThanOrEqualTo(844 - 34),
      );
    });

    testWidgets('ปุ่มตอนนัดชนอยู่พ้นขอบล่างของระบบ', (tester) async {
      _setView(tester, width: 390, height: 844, bottomInset: 34);
      await _pumpInSheet(
        tester,
        (_) => EventFormSheet(
          projects: const [],
          defaultDate: _day,
          watchDay: _dayOf([_other('ประชุม')]),
          onSave: (_) {},
        ),
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await _settle(tester);

      expect(
        tester
            .getRect(
              find
                  .ancestor(
                    of: find.text('บันทึกซ้อน'),
                    matching: find.byType(Container),
                  )
                  .first,
            )
            .bottom,
        lessThanOrEqualTo(844 - 34),
      );
    });

    testWidgets('จอเตี้ยตอนคีย์บอร์ดเปิด ยังเห็นช่องที่กำลังพิมพ์', (
      tester,
    ) async {
      _setView(tester, width: 780, height: 360, keyboard: 170);
      await _pumpInSheet(
        tester,
        (_) => TaskFormSheet(projects: const [], onSave: (_) {}),
      );

      expect(tester.takeException(), isNull);
      final field = tester.getRect(find.byType(TextField).first);
      final save = tester.getRect(
        find
            .ancestor(of: find.text('บันทึก'), matching: find.byType(Container))
            .first,
      );
      expect(field.top, greaterThanOrEqualTo(0));
      expect(
        field.bottom,
        lessThanOrEqualTo(save.top),
        reason: 'ช่องชื่อต้องไม่ถูกแถบปุ่มบังจนมองไม่เห็นว่าพิมพ์อะไร',
      );
    });

    testWidgets('ตัวอักษร 200% ปุ่มบันทึกการแก้ไขยังอ่านออก', (tester) async {
      _setView(tester, width: 320, height: 640, scale: 2);
      await tester.pumpWidget(
        _app(
          Align(
            alignment: Alignment.bottomCenter,
            child: SheetSaveBar(
              label: 'บันทึกการแก้ไข',
              onSave: () {},
              onCancel: () {},
              onDelete: () {},
            ),
          ),
        ),
      );

      final label = tester.renderObject<RenderParagraph>(
        find.text('บันทึกการแก้ไข'),
      );
      final shrink =
          (label.localToGlobal(Offset(label.size.width, 0)).dx -
              label.localToGlobal(Offset.zero).dx) /
          label.size.width;
      final fontSize = label.textScaler.scale(label.text.style!.fontSize!);
      expect(fontSize * shrink, greaterThanOrEqualTo(12));
    });
  });

  group('screen reader สั่งปุ่มได้จริง', () {
    testWidgets('แถวตั้งค่า', (tester) async {
      var tapped = 0;
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _app(
          SettingsRow(
            icon: Icons.ios_share_rounded,
            label: 'ส่งออกข้อมูล',
            onTap: () => tapped++,
          ),
        ),
      );

      _activate(tester, find.bySemanticsLabel('ส่งออกข้อมูล'));
      expect(tapped, 1);
      handle.dispose();
    });

    testWidgets('ปุ่มเลือกวันที่บนหัววัน', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _app(
          DayView(
            projects: const [],
            tasks: const [],
            events: const [],
            date: _day,
            now: _day,
            onShiftDate: (_) {},
            onSelectDate: (_) {},
            onOpenTask: (_) {},
            onOpenEvent: (_) {},
            onJoinMeeting: (_) {},
          ),
        ),
      );

      _activate(tester, find.bySemanticsLabel(RegExp('เปิดปฏิทิน')));
      await _settle(tester);
      expect(find.byType(AppDatePickerSheet), findsOneWidget);
      handle.dispose();
    });

    testWidgets('ช่องเวลา ปุ่มความยาว และปุ่มยืนยันของตัวเลือกเวลา', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final saved = <EventDraft>[];
      await tester.pumpWidget(
        _app(
          EventFormSheet(
            projects: const [],
            defaultDate: _day,
            event: _event('ประชุม'),
            watchDay: _dayOf(const []),
            onSave: saved.add,
          ),
        ),
      );

      _activate(tester, find.bySemanticsLabel('เวลาเริ่ม 09:00'));
      await _settle(tester);
      _activate(tester, find.bySemanticsLabel('ระยะเวลา 30 นาที'));
      await tester.pump();
      _activate(tester, find.bySemanticsLabel('ใช้ 09:00–09:30'));
      await _settle(tester);
      await tester.tap(find.text('บันทึกการแก้ไข'));
      await tester.pump();
      expect(saved.single.end, const Duration(hours: 9, minutes: 30));
      handle.dispose();
    });

    testWidgets('ชื่องานบนไทม์ไลน์', (tester) async {
      final handle = tester.ensureSemantics();
      final opened = <Task>[];
      await tester.pumpWidget(
        _app(
          GanttView(
            projects: const [],
            tasks: [_task(start: _day, end: _day)],
            today: _day,
            onOpenProject: (_) {},
            onOpenTask: opened.add,
          ),
        ),
      );

      _activate(tester, find.bySemanticsLabel(RegExp('ดูงาน')));
      expect(opened, hasLength(1));
      handle.dispose();
    });

    testWidgets('สวิตช์ในแถวตั้งค่าอ่านชื่อของมันด้วย', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _app(
          SettingsRow.toggle(
            icon: Icons.subscriptions_outlined,
            label: 'ซ่อนแท็บ Subscription',
            subtitle: 'ซ่อนปุ่ม Sub ในแถบล่าง',
            value: false,
            onChanged: (_) {},
          ),
        ),
      );

      // แตะได้จากโหนดเดียวกับชื่อแถว แปลว่าสวิตช์ถูกอ่านรวมกับชื่อแล้ว
      final data = tester
          .getSemantics(find.bySemanticsLabel(RegExp('ซ่อนแท็บ Subscription')))
          .getSemanticsData();
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      handle.dispose();
    });

    testWidgets('สวิตช์ต่ออายุอ่านชื่อของมันด้วย', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_app(SubscriptionFormSheet(onSave: (_) {})));
      await tester.ensureVisible(find.byType(Switch));
      await tester.pump();

      final data = tester
          .getSemantics(find.bySemanticsLabel(RegExp('ต่ออายุอัตโนมัติ')))
          .getSemanticsData();
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      handle.dispose();
    });
  });

  group('ข้อความไม่ถูกตัดบนจอแคบหรือตัวอักษรใหญ่', () {
    testWidgets('ฟอร์มงาน: วันที่ครบทั้งปี พ.ศ. ที่ 320 × 130%', (
      tester,
    ) async {
      _setView(tester, width: 320, height: 900, scale: 1.3);
      await tester.pumpWidget(
        _app(
          TaskFormSheet(
            projects: const [],
            task: _task(start: _day, end: _day),
            onSave: (_) {},
          ),
        ),
      );

      expect(_truncated(tester), isNot(contains(thaiFullDate(_day))));
    });

    testWidgets('ฟอร์มโปรเจกต์: วันที่ครบทั้งปี พ.ศ. ที่ 360 × 160%', (
      tester,
    ) async {
      _setView(tester, width: 360, height: 1200, scale: 1.6);
      await tester.pumpWidget(
        _app(
          ProjectFormSheet(
            project: Project(
              id: 'p',
              name: 'โปรเจกต์',
              color: 'purple',
              startDate: _day,
              endDate: _day,
              createdAt: _utc,
              updatedAt: _utc,
            ),
            onSave: (_) {},
          ),
        ),
      );

      expect(_truncated(tester), isNot(contains(thaiFullDate(_day))));
    });

    testWidgets('ที่ 360 × 100% ช่องวันที่ยังวางคู่กันเหมือนเดิม', (
      tester,
    ) async {
      _setView(tester, width: 360, height: 900);
      await tester.pumpWidget(
        _app(
          TaskFormSheet(
            projects: const [],
            task: _task(start: _day, end: _day),
            onSave: (_) {},
          ),
        ),
      );

      final start = find.bySemanticsLabel(RegExp('^วันเริ่ม '));
      final end = find.bySemanticsLabel(RegExp('^วันจบ '));
      expect(tester.getTopLeft(start).dy, tester.getTopLeft(end).dy);
      expect(find.text('7 พ.ย.'), findsNothing);
      expect(
        find.text(thaiWeekdayDate(_day, today: today())),
        findsNWidgets(2),
      );
    });

    testWidgets('ป้ายยาวข้างชื่อช่องไม่บีบชื่อช่อง และไม่ล้น', (tester) async {
      _setView(tester, width: 320, height: 640, scale: 2);
      await tester.pumpWidget(
        _app(
          const SingleChildScrollView(
            child: SheetField(
              label: 'ราคา (บาท)',
              hint: 'เฉลี่ย ฿10,288,065,751,029/เดือน',
              child: SizedBox(height: 40),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.text('ราคา (บาท)')).width, greaterThan(100));
    });

    testWidgets('การ์ดสรุป: ยอดยาวไม่บีบป้าย', (tester) async {
      _setView(tester, width: 320, height: 800, scale: 1.3);
      await tester.pumpWidget(
        _app(
          SubscriptionSummaryCard(
            today: _day,
            summary: buildSubscriptionSummary(
              [
                _sub(
                  price: 123456789012345,
                  cycle: BillingCycle.yearly,
                ),
              ],
              today: _day,
            )!,
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.text('รายปีรวม')).width, greaterThan(50));
    });

    testWidgets('การ์ดบริการที่ยกเลิกแล้วไม่ล้นที่ 320 × 200%', (tester) async {
      _setView(tester, width: 320, height: 640, scale: 2);
      await tester.pumpWidget(
        _app(
          SingleChildScrollView(
            child: SubscriptionCard(
              subscription: _sub(status: SubscriptionStatus.cancelled),
              onTap: () {},
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('การ์ดบริการ: ราคาหลายหลักไม่ล้นและไม่บีบชื่อจนอ่านไม่ออก', (
      tester,
    ) async {
      _setView(tester, width: 320, height: 640, scale: 1.3);
      await tester.pumpWidget(
        _app(
          SingleChildScrollView(
            child: SubscriptionCard(
              subscription: _sub(name: 'ราคาหลายหลัก', price: 123456789012345),
              onTap: () {},
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(_truncated(tester), isNot(contains('ราคาหลายหลัก')));
    });

    testWidgets('การ์ดภาพรวม: ป้ายสถานะเรียงแนวเดียวกันเมื่อตัวอักษรใหญ่', (
      tester,
    ) async {
      _setView(tester, width: 320, height: 800, scale: 1.3);
      await tester.pumpWidget(
        _app(
          SpaceOverviewCard(
            today: _day,
            summary: summarizeTasks([
              _task(start: _day, end: _day),
            ], today: _day),
          ),
        ),
      );

      double cardHeight(String label) => tester
          .getSize(
            find
                .ancestor(
                  of: find.text(label),
                  matching: find.byType(Container),
                )
                .first,
          )
          .height;
      expect(cardHeight('กำลังทำ'), cardHeight('เลยกำหนด'));
      expect(cardHeight('อนาคต'), cardHeight('เลยกำหนด'));
      expect(
        tester.getTopLeft(find.text('อนาคต')).dy,
        tester.getTopLeft(find.text('กำลังทำ')).dy,
      );
    });

    testWidgets('ไทม์ไลน์: แถบวันเดียวไม่วาดวันที่ที่ถูกตัดกลางตัวอักษร', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          GanttView(
            projects: const [],
            tasks: [_task(start: _day, end: _day)],
            today: _day,
            onOpenProject: (_) {},
            onOpenTask: (_) {},
          ),
        ),
      );

      expect(find.text(thaiRange(_day, _day)!), findsNothing);
    });

    testWidgets('ปุ่มยืนยันลบไม่หักกลางคำที่ 320 × 200%', (tester) async {
      _setView(tester, width: 320, height: 640, scale: 2);
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => confirmSheetDelete(
                context,
                title: 'ลบ Subscription นี้?',
                message: 'บริการนี้จะหายไปจากรายการและยอดสรุป',
                confirmLabel: 'ลบ Subscription',
              ),
              child: const Text('เปิด'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('เปิด'));
      await _settle(tester);

      expect(
        tester
            .getSize(
              find.ancestor(
                of: find.text('ลบ Subscription'),
                matching: find.byType(FilledButton),
              ),
            )
            .height,
        lessThanOrEqualTo(56),
      );
    });

    testWidgets('คำเตือนนัดชนยาวสุดไม่ล้นตอนคีย์บอร์ดเปิด', (tester) async {
      _setView(tester, width: 320, height: 640, scale: 2, keyboard: 260);
      await _pumpInSheet(
        tester,
        (_) => EventFormSheet(
          projects: const [],
          defaultDate: _day,
          event: _event('ชื่อนัดยาวมาก' * 8),
          watchDay: _dayOf([_other('ชื่อนัดที่ชนยาวมาก' * 8)]),
          onSave: (_) {},
          onDelete: () {},
        ),
      );
      await _settle(tester);

      expect(find.text('บันทึกซ้อน'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('ตัวเลือกวันที่ของแอป ตัวอักษร 200%', () {
    testWidgets('ตารางวันจำกัดตัวอักษรที่ 130% เลขวันสองหลักไม่ล้นวง', (
      tester,
    ) async {
      _setView(tester, width: 320, height: 640, scale: 2);
      await tester.pumpWidget(
        _app(AppDateField(value: _day, onChanged: (_) {})),
      );
      await tester.tap(find.byType(AppDateField));
      await _settle(tester);

      expect(
        MediaQuery.textScalerOf(tester.element(pickerDay('10'))).scale(10),
        lessThanOrEqualTo(13),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('ตัวเลือกเวลาของแอป', () {
    testWidgets('ตัวอักษร 200% วงล้อจำกัดที่ 130% ไม่ล้น', (tester) async {
      _setView(tester, width: 320, height: 640, scale: 2);
      await _pumpInSheet(
        tester,
        (_) => EventFormSheet(
          projects: const [],
          defaultDate: _day,
          event: _event('ประชุม'),
          watchDay: _dayOf([_other('ชื่อนัดที่ชนยาวมาก' * 8)]),
          onSave: (_) {},
        ),
      );
      await tester.tap(find.bySemanticsLabel('เวลาเริ่ม 09:00'));
      await _settle(tester);

      expect(find.byType(TimeWheel), findsOneWidget);
      expect(
        MediaQuery.textScalerOf(tester.element(find.text('09').last)).scale(10),
        lessThanOrEqualTo(13),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('จอเตี้ยแนวนอน วงล้อและปุ่มยืนยันอยู่ในจอ', (tester) async {
      _setView(tester, width: 780, height: 360);
      await _pumpInSheet(
        tester,
        (_) => EventFormSheet(
          projects: const [],
          defaultDate: _day,
          event: _event('ประชุม'),
          watchDay: _dayOf(const []),
          onSave: (_) {},
        ),
      );
      await tester.ensureVisible(find.bySemanticsLabel('เวลาเริ่ม 09:00'));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('เวลาเริ่ม 09:00'));
      await _settle(tester);

      expect(tester.takeException(), isNull);
      final confirm = tester.getRect(find.text('ใช้ 09:00–10:00'));
      expect(confirm.top, greaterThanOrEqualTo(0));
      expect(confirm.bottom, lessThanOrEqualTo(360));
    });
  });

  group('ธีมของช่องกรอกในฟอร์ม', () {
    testWidgets('เคอร์เซอร์และหยดเลือกข้อความใช้สีของฟอร์ม', (tester) async {
      late ThemeData theme;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) {
              theme = sheetFieldTheme(context, accent: subAccent);
              return const SizedBox();
            },
          ),
        ),
      );

      // ธีมสว่าง ชมพูสดจางเกินบนพื้นช่อง ใช้เฉดเข้มของสีเดียวกัน
      expect(theme.textSelectionTheme.selectionHandleColor, subAccent.deep);
      expect(theme.textSelectionTheme.cursorColor, subAccent.deep);
    });
  });

  group('กรอบของแอป', () {
    setUp(() async {
      await getIt.reset();
      configureDependencies(database: AppDatabase(NativeDatabase.memory()));
    });

    /// เปิดแอปแล้วไป Space — หัวจอของ Space มีของให้บีบมากที่สุด
    Future<void> pumpShell(WidgetTester tester) async {
      await tester.pumpWidget(const ChronoShiftApp());
      await tester.pump(SplashPage.total + const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 500));
      await tapLens(tester, Lens.space);
    }

    Future<void> go(WidgetTester tester, Lens lens) async {
      await tester.tap(
        find.descendant(
          of: find.byType(LensNavBar),
          matching: find.text(lens.label),
        ),
      );
      await _settle(tester);
    }

    for (final (width, scale) in [(320.0, 1.3), (320.0, 2.0), (360.0, 1.6)]) {
      appTestWidgets('ชื่อหน้าและแถบล่างครบทุก Lens ที่ $width × $scale', (
        tester,
      ) async {
        _setView(tester, width: width, height: 640, scale: scale);
        await pumpShell(tester);

        for (final lens in Lens.values) {
          await go(tester, lens);
          final cut = _truncated(tester);
          expect(cut, isNot(contains(lens.title)), reason: lens.name);
          expect(cut, isNot(contains('นัดหมาย')), reason: lens.name);
          for (final label in Lens.values) {
            expect(cut, isNot(contains(label.label)), reason: label.name);
          }
        }
      });
    }

    for (final preference in [ThemePreference.light, ThemePreference.dark]) {
      for (final (width, height) in [
        (320.0, 640.0),
        (360.0, 780.0),
        (640.0, 360.0),
      ]) {
        appTestWidgets(
          'ป้ายบริบทไม่หักกลางก้อน $width×$height ธีม ${preference.name}',
          (tester) async {
            _setView(tester, width: width, height: height, scale: 2);
            await pumpShell(tester);
            unawaited(getIt<ThemeCubit>().setPreference(preference));
            await _settle(tester);

            int lines(String text) => tester
                .renderObject<RenderParagraph>(find.text(text))
                .getBoxesForSelection(
                  TextSelection(baseOffset: 0, extentOffset: text.length),
                )
                .map((box) => box.top.round())
                .toSet()
                .length;

            await go(tester, Lens.today);
            final now = getIt<TodayCubit>().state.now;
            expect(lines(thaiWeekday(now)), 1);
            expect(lines(thaiFullDate(now)), 1);
            expect(lines(todayGreeting(now)), 1);
            await go(tester, Lens.space);
            expect(lines('ค้าง 0 งาน ·'), 1);
            expect(lines('0 โปรเจกต์'), 1);
            await go(tester, Lens.time);
            for (final view in TimeView.values) {
              getIt<TimeViewCubit>().select(view);
              await _settle(tester);
              expect(lines(view.subtitle), 1, reason: view.name);
            }
            await go(tester, Lens.sub);
            expect(lines('0 รายการ'), 1);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    appTestWidgets('ป้ายบริบทอยู่บรรทัดบน หัวข้อใหญ่อยู่บรรทัดถัดไป', (
      tester,
    ) async {
      _setView(tester, width: 360, height: 780);
      await pumpShell(tester);

      final pill = tester.getRect(find.text('0 โปรเจกต์'));
      final title = tester.getRect(find.text(Lens.space.title));
      expect(title.top, greaterThan(pill.bottom));
      // ชิดระยะขอบซ้ายของหัวจอ
      expect(title.left, 16);
      expect(
        tester.widget<Text>(find.text(Lens.space.title)).style?.fontSize,
        Theme.of(
          tester.element(find.text(Lens.space.title)),
        ).textTheme.headlineLarge!.fontSize,
      );
    });

    appTestWidgets('หัวจอไม่มีป้าย Lens และปุ่มตั้งค่าอยู่ขวาสุดทุก Lens', (
      tester,
    ) async {
      _setView(tester, width: 390, height: 844);
      await pumpShell(tester);

      for (final lens in Lens.values) {
        await go(tester, lens);
        // ชื่อ Lens เหลือที่แถบล่างที่เดียว
        expect(find.text(lens.label), findsOneWidget, reason: lens.name);
        // อยู่ในช่องเป้าแตะ 48px สุดท้ายก่อนระยะขอบขวา 16
        final settings = tester.getCenter(
          find.byIcon(Icons.tune_rounded),
        );
        expect(settings.dx, greaterThan(390 - 16 - 48), reason: lens.name);
      }
    });

    appTestWidgets('แถบล่างเบลอเนื้อหาที่เลื่อนผ่านข้างใต้', (tester) async {
      _setView(tester, width: 390, height: 844);
      await pumpShell(tester);

      expect(
        find.descendant(
          of: find.byType(LensNavBar),
          matching: find.byType(BackdropFilter),
        ),
        findsOneWidget,
      );
    });

    appTestWidgets('ที่ 360 × 100% ปุ่มโปรเจกต์ยังมีคำกำกับ', (tester) async {
      _setView(tester, width: 360, height: 780);
      await pumpShell(tester);

      expect(find.text('โปรเจกต์'), findsOneWidget);
    });

    appTestWidgets('จอแคบเหลือไอคอน แต่ screen reader ยังรู้ว่าเป็นปุ่มอะไร', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      _setView(tester, width: 320, height: 640, scale: 1.3);
      await pumpShell(tester);

      final header = find.byIcon(Icons.add_rounded).first;
      final data = tester.getSemantics(header).getSemanticsData();
      expect(data.label, contains('เพิ่มโปรเจกต์'));
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      handle.dispose();
    });

    appTestWidgets('หัวจอไม่หายไปจาก screen reader', (tester) async {
      final handle = tester.ensureSemantics();
      _setView(tester, width: 360, height: 780);
      await pumpShell(tester);

      expect(find.bySemanticsLabel(Lens.space.title), findsOneWidget);
      _activate(tester, find.bySemanticsLabel('ตั้งค่า'));
      await _settle(tester);
      expect(find.text('เวอร์ชันแอป'), findsOneWidget);
      handle.dispose();
    });

    appTestWidgets('ป้ายแถบล่างที่ไม่ได้เลือกใช้สีที่อ่านออก', (tester) async {
      _setView(tester, width: 360, height: 780);
      await pumpShell(tester);

      final idle = tester.widget<Text>(
        find.descendant(
          of: find.byType(LensNavBar),
          matching: find.text(Lens.time.label),
        ),
      );
      final t = Theme.of(
        tester.element(find.byType(LensNavBar)),
      ).extension<AppTokens>()!;
      expect(idle.style?.color, t.ink2);
    });

    for (final (width, scale) in [(320.0, 1.3), (360.0, 1.6), (320.0, 2.0)]) {
      appTestWidgets('ตัวเลือกธีมอ่านครบที่ $width × $scale', (tester) async {
        _setView(tester, width: width, height: 900, scale: scale);
        await pumpShell(tester);
        await tester.tap(find.byIcon(Icons.tune_rounded));
        await _settle(tester);

        expect(find.text('ตามระบบ'), findsOneWidget);
        final cut = _truncated(tester);
        expect(cut, isNot(contains('ตามระบบ')));
        expect(cut, isNot(contains('สว่าง')));
        expect(cut, isNot(contains('มืด')));
      });
    }
  });

  group('ปฏิทิน 320px ตัวอักษร 130%', () {
    final title = find.text('พฤศจิกายน 2569');

    Future<void> openCalendar(
      WidgetTester tester,
      double width, {
      ValueChanged<DateTime?>? onChanged,
    }) async {
      _setView(tester, width: width, height: 640, scale: 1.3);
      await tester.pumpWidget(
        _app(
          AppDateField(
            value: DateTime(2026, 11, 3),
            onChanged: onChanged ?? (_) {},
          ),
        ),
      );
      await tester.tap(find.byType(AppDateField));
      await _settle(tester);
    }

    testWidgets('ชื่อเดือนยาวสุดไม่ถูกตัด และไม่ทับปุ่มเปลี่ยนเดือน', (
      tester,
    ) async {
      await openCalendar(tester, 320);
      expect(title, findsOneWidget);
      expect(_truncated(tester), isNot(contains('พฤศจิกายน 2569')));
      expect(
        tester.getRect(title).right,
        lessThanOrEqualTo(
          tester.getRect(find.bySemanticsLabel('เดือนก่อนหน้า')).left,
        ),
      );
    });

    testWidgets('ย่อเท่าที่จำเป็น ยังใหญ่กว่าขนาดปกติ', (tester) async {
      await openCalendar(tester, 320);
      final label = tester.renderObject<RenderParagraph>(title);
      final shrink = tester.getRect(title).width / tester.getSize(title).width;
      final rendered = label.textScaler.scale(label.text.style!.fontSize!);
      expect(shrink * rendered, greaterThan(label.text.style!.fontSize!));
    });

    testWidgets('จอกว้างพอไม่ย่อเลย', (tester) async {
      await openCalendar(tester, 412);
      expect(
        tester.getRect(title).width,
        closeTo(tester.getSize(title).width, 0.01),
      );
    });

    testWidgets('ข้ามปีด้วยปุ่มเปลี่ยนเดือน แล้วเลือกวันของปีใหม่ได้', (
      tester,
    ) async {
      final picked = <DateTime?>[];
      await openCalendar(tester, 320, onChanged: picked.add);

      for (var i = 0; i < 2; i++) {
        await tester.tap(find.bySemanticsLabel('เดือนถัดไป'));
        await _settle(tester);
      }
      expect(find.text('มกราคม 2570'), findsOneWidget);
      expect(_truncated(tester), isNot(contains('มกราคม 2570')));

      await pickDayAndConfirm(tester, '15');
      expect(picked.single, DateTime(2027, 1, 15));
    });
  });

  group('แผงตั้งค่าตัวอักษร 200%', () {
    bool onOneLine(WidgetTester tester, String full, String word) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(full));
      final at = full.indexOf(word);
      final boxes = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: at, extentOffset: at + word.length),
      );
      return boxes.map((box) => box.top).toSet().length == 1;
    }

    for (final width in [320.0, 360.0]) {
      testWidgets('Subscription ไม่หักกลางคำที่ $width', (tester) async {
        _setView(tester, width: width, height: 640, scale: 2);
        await tester.pumpWidget(
          _app(
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: SettingsRow.toggle(
                icon: Icons.subscriptions_outlined,
                label: 'ซ่อนแท็บ Subscription',
                value: false,
                onChanged: (_) {},
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(
          onOneLine(tester, 'ซ่อนแท็บ Subscription', 'Subscription'),
          isTrue,
        );
      });
    }

    testWidgets('ที่ 360 × 100% แถวสวิตช์ยังมีไอคอน', (tester) async {
      _setView(tester, width: 360, height: 640);
      await tester.pumpWidget(
        _app(
          SettingsRow.toggle(
            icon: Icons.subscriptions_outlined,
            label: 'ซ่อนแท็บ',
            value: false,
            onChanged: (_) {},
          ),
        ),
      );

      expect(find.byIcon(Icons.subscriptions_outlined), findsOneWidget);
    });

    testWidgets('คำไทยที่ผูกไว้ไม่หักกลางคำ', (tester) async {
      _setView(tester, width: 320, height: 640, scale: 2);
      const subtitle = 'บันทึกข้อมูลของตัว\u2060ตนที่ใช้อยู่เป็นไฟล์ JSON';
      await tester.pumpWidget(
        _app(
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 18),
            child: SettingsRow(
              icon: Icons.ios_share_rounded,
              label: 'ส่งออกข้อมูล',
              subtitle: subtitle,
            ),
          ),
        ),
      );

      expect(onOneLine(tester, subtitle, 'ตัว\u2060ตน'), isTrue);
    });
  });

  group('ปฏิทินบนจอเตี้ย 320×480', () {
    final selected = DateTime(2026, 11, 3);

    Finder circleOf(String day) => find
        .ancestor(
          of: pickerDay(day),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Container &&
                widget.decoration is BoxDecoration &&
                (widget.decoration! as BoxDecoration).shape == BoxShape.circle,
          ),
        )
        .first;

    Finder cellOf(String day) => find
        .ancestor(of: pickerDay(day), matching: find.byType(GestureDetector))
        .first;

    Future<void> open(
      WidgetTester tester, {
      required double scale,
      required ThemeData theme,
      ValueChanged<DateTime?>? onChanged,
    }) async {
      _setView(tester, width: 320, height: 480, scale: scale);
      await tester.pumpWidget(
        _app(
          AppDateField(value: selected, onChanged: onChanged ?? (_) {}),
          theme: theme,
        ),
      );
      await tester.tap(find.byType(AppDateField));
      await _settle(tester);
    }

    for (final (name, theme) in [
      ('สว่าง', buildLightTheme()),
      ('มืด', buildDarkTheme()),
    ]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('วงวันที่เลือกไม่บีบตัวเลข ธีม$name ตัวอักษร $scale', (
          tester,
        ) async {
          await open(tester, scale: scale, theme: theme);

          // แถวไม่หดตามความสูงจอ ถ้าถูกบีบแบบ Material จะเหลือราว 28
          final cell = tester.getRect(cellOf('3'));
          expect(cell.height, greaterThanOrEqualTo(44));

          final circle = tester.getRect(circleOf('3'));
          final digit = tester.renderObject<RenderParagraph>(pickerDay('3'));
          final fontSize = digit.textScaler.scale(digit.text.style!.fontSize!);
          expect(fontSize, lessThanOrEqualTo(circle.shortestSide * 0.7));
          expect(circle.contains(tester.getCenter(pickerDay('3'))), isTrue);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('เลื่อนลงกดเลือกวันท้ายเดือนและยืนยันได้', (tester) async {
      final picked = <DateTime?>[];
      await open(
        tester,
        scale: 2,
        theme: buildLightTheme(),
        onChanged: picked.add,
      );

      await pickDayAndConfirm(tester, '30');

      expect(picked.single, DateTime(2026, 11, 30));
    });

    testWidgets('เปลี่ยนเดือนบนจอเตี้ยได้ ไม่ล้น', (tester) async {
      await open(tester, scale: 2, theme: buildDarkTheme());

      await tester.tap(find.bySemanticsLabel('เดือนถัดไป'));
      await _settle(tester);

      expect(find.text('ธันวาคม 2569'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('คีย์บอร์ดเปิดค้างจากฟอร์ม ตัวเลือกไม่ล้นและยังยืนยันได้', (
      tester,
    ) async {
      final picked = <DateTime?>[];
      await open(
        tester,
        scale: 2,
        theme: buildLightTheme(),
        onChanged: picked.add,
      );

      tester.view.viewInsets = const FakeViewPadding(bottom: 220);
      await _settle(tester);
      expect(tester.takeException(), isNull);
      expect(tester.getRect(pickerConfirm).bottom, lessThan(480 - 220));

      await tester.tap(pickerConfirm);
      await _settle(tester);
      expect(picked.single, selected);
    });

    testWidgets('จอสูงพอไม่มีการเลื่อนเพิ่ม แตะนอกกล่องยังปิดได้', (
      tester,
    ) async {
      _setView(tester, width: 360, height: 780);
      await tester.pumpWidget(
        _app(AppDateField(value: selected, onChanged: (_) {})),
      );
      await tester.tap(find.byType(AppDateField));
      await _settle(tester);

      final scrollable = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(AppDatePickerSheet),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(scrollable.position.maxScrollExtent, 0);

      await tester.tapAt(const Offset(4, 4));
      await _settle(tester);
      expect(find.byType(AppDatePickerSheet), findsNothing);
    });

    testWidgets('หมุนจอไม่ทำวันที่เลือกไว้หาย', (tester) async {
      final picked = <DateTime?>[];
      await open(
        tester,
        scale: 1,
        theme: buildLightTheme(),
        onChanged: picked.add,
      );
      await tester.tap(pickerDay('10'));
      await _settle(tester);

      tester.view.physicalSize = const Size(780, 360);
      await _settle(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(pickerConfirm);
      await _settle(tester);

      expect(picked.single, DateTime(2026, 11, 10));
    });
  });

  group('ข้อความไทยบนจอแคบ ตัวอักษร 200%', () {
    int lineCount(WidgetTester tester, String text) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
      return paragraph
          .getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: text.length),
          )
          .map((box) => box.top.round())
          .toSet()
          .length;
    }

    bool staysWhole(WidgetTester tester, String full, String word) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(full));
      final at = full.indexOf(word);
      return paragraph
              .getBoxesForSelection(
                TextSelection(baseOffset: at, extentOffset: at + word.length),
              )
              .map((box) => box.top.round())
              .toSet()
              .length ==
          1;
    }

    for (final width in [320.0, 360.0]) {
      testWidgets('ปุ่มรอบบิลและสถานะไม่หักคำ กว้าง $width', (tester) async {
        _setView(tester, width: width, height: 2000, scale: 2);
        await tester.pumpWidget(_app(SubscriptionFormSheet(onSave: (_) {})));

        expect(tester.takeException(), isNull);
        for (final label in ['รายวัน', 'รายเดือน', 'รายปี']) {
          expect(lineCount(tester, label), 1, reason: label);
        }
        expect(lineCount(tester, 'กำลังใช้งาน'), 1);
        expect(lineCount(tester, 'ยกเลิกแล้ว'), 1);
      });

      testWidgets('การ์ดบริการ ชื่อและหมวดหมู่ไม่หักคำ กว้าง $width', (
        tester,
      ) async {
        _setView(tester, width: width, height: 1000, scale: 2);
        const name = 'นิตยสารเก่า';
        await tester.pumpWidget(
          _app(
            SingleChildScrollView(
              child: SubscriptionCard(
                subscription: _sub(
                  name: name,
                  price: 12991,
                  cycle: BillingCycle.yearly,
                ),
                onTap: () {},
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(lineCount(tester, name), 1);
        final meta = tester
            .widget<Text>(find.textContaining('คลาวด์/จัดเก็บ'))
            .data!;
        expect(staysWhole(tester, meta, 'คลาวด์'), isTrue);
        expect(staysWhole(tester, meta, 'รายปี'), isTrue);
      });

      for (final scale in [1.3, 1.5, 2.0]) {
        testWidgets('รอบบิลไม่ถูกแยกคำ กว้าง $width ตัวอักษร $scale', (
          tester,
        ) async {
          _setView(tester, width: width, height: 1000, scale: scale);
          await tester.pumpWidget(
            _app(
              SingleChildScrollView(
                child: SubscriptionCard(
                  subscription: _sub(),
                  onTap: () {},
                ),
              ),
            ),
          );

          final meta = tester
              .widget<Text>(find.textContaining('คลาวด์/จัดเก็บ'))
              .data!;
          expect(staysWhole(tester, meta, 'รายเดือน'), isTrue);
          expect(tester.takeException(), isNull);
        });
      }

      testWidgets('ป้ายยอดเฉลี่ยอยู่บรรทัดเดียว กว้าง $width', (tester) async {
        _setView(tester, width: width, height: 1000, scale: 2);
        await tester.pumpWidget(
          _app(
            SingleChildScrollView(
              // ขอบเท่าหน้า Sub ที่กว้างเต็มจอจะไม่เห็นป้ายขึ้นสองบรรทัด
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SubscriptionSummaryCard(
                // ครบทุกรอบบิล ทุกแถวจึงขึ้น
                summary: buildSubscriptionSummary([
                  for (final cycle in BillingCycle.values) _sub(cycle: cycle),
                ], today: _day)!,
                today: _day,
              ),
            ),
          ),
        );

        for (final label in const [
          'รายวันรวม',
          'รายเดือนรวม',
          'รายปีรวม',
          'รายจ่ายต่อปี',
        ]) {
          expect(lineCount(tester, label), 1, reason: label);
        }
        expect(tester.takeException(), isNull);
      });

      testWidgets('กล่องว่างไม่บีบข้อความด้วยปุ่ม กว้าง $width', (
        tester,
      ) async {
        _setView(tester, width: width, height: 1000, scale: 2);
        await tester.pumpWidget(
          _app(
            DayView(
              projects: const [],
              tasks: const [],
              events: const [],
              date: _day,
              now: _day,
              section: DayViewSection.events,
              onShiftDate: (_) {},
              onSelectDate: (_) {},
              onOpenTask: (_) {},
              onOpenEvent: (_) {},
              onJoinMeeting: (_) {},
              onAddEvent: () {},
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(staysWhole(tester, 'ไม่มีนัดหมายในวันนี้', 'นัดหมาย'), isTrue);
      });

      testWidgets('Travel block ไม่หักคำ ตัดท้ายแทน กว้าง $width', (
        tester,
      ) async {
        _setView(tester, width: width, height: 1400, scale: 2);
        await tester.pumpWidget(
          _app(
            DayView(
              projects: const [],
              tasks: const [],
              events: [
                _event('พบลูกค้า').copyWith(
                  kind: EventKind.onsite,
                  travelMinutes: 45,
                ),
              ],
              date: _day,
              now: _day,
              section: DayViewSection.events,
              onShiftDate: (_) {},
              onSelectDate: (_) {},
              onOpenTask: (_) {},
              onOpenEvent: (_) {},
              onJoinMeeting: (_) {},
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        // บล็อกสูงตามเวลา ไม่ขยายตามตัวอักษร ข้อความจึงอยู่บรรทัดเดียวเสมอ
        // ไม่พอก็ตัดด้วย ellipsis ไม่หักคำไทยลงบรรทัดใหม่
        expect(lineCount(tester, 'ออกเดินทาง 08:15'), 1);
        final leave = tester.widget<Text>(find.text('ออกเดินทาง 08:15'));
        expect(leave.maxLines, 1);
        expect(leave.overflow, TextOverflow.ellipsis);
      });

      testWidgets('กลุ่มว่างไม่บีบคำว่าโปรเจกต์ กว้าง $width', (tester) async {
        _setView(tester, width: width, height: 1000, scale: 2);
        await tester.pumpWidget(
          _app(
            TaskGroupCard(
              group: (
                project: Project(
                  id: 'p',
                  name: 'โปรเจกต์ว่าง',
                  color: 'purple',
                  createdAt: _utc,
                  updatedAt: _utc,
                ),
                tasks: const <Task>[],
              ),
              today: _day,
              doneExpanded: false,
              onToggleDoneSection: () {},
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(
          staysWhole(tester, 'ยังไม่มีงานในโปรเจกต์นี้', 'โปรเจกต์'),
          isTrue,
        );
      });

      testWidgets('ตัวเลขไม่แยกบรรทัด กว้าง $width', (tester) async {
        _setView(tester, width: width, height: 1000, scale: 2);
        final summary = buildSubscriptionSummary([
          _sub(price: 123456789012345, cycle: BillingCycle.yearly),
        ], today: _day)!;
        await tester.pumpWidget(
          _app(
            SingleChildScrollView(
              child: Column(
                children: [
                  SpaceOverviewCard(
                    today: _day,
                    summary: summarizeTasks([
                      _task(start: _day, end: _day).copyWith(done: true),
                    ], today: _day),
                  ),
                  SubscriptionSummaryCard(today: _day, summary: summary),
                ],
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(lineCount(tester, '100%'), 1);
        // ยอดเดือนนี้กับกล่องรายปีเป็นเลขเดียวกัน ตรวจทุกที่ที่ขึ้น
        final amount = formatBaht(summary.chargedThisMonth);
        for (final element in find.text(amount).evaluate()) {
          final paragraph = element.renderObject! as RenderParagraph;
          final lines = paragraph
              .getBoxesForSelection(
                TextSelection(baseOffset: 0, extentOffset: amount.length),
              )
              .map((box) => box.top.round())
              .toSet();
          expect(lines, hasLength(1));
        }
      });
    }

    testWidgets('หัวข้อกลุ่มยกเลิกแล้วไม่หักคำ', (tester) async {
      _setView(tester, width: 320, height: 640, scale: 2);
      final repository = _FixedSubscriptions([
        _sub(status: SubscriptionStatus.cancelled),
      ]);
      await tester.pumpWidget(
        _app(
          BlocProvider(
            create: (_) => SubscriptionsCubit(
              watchSubscriptions: WatchSubscriptions(repository),
              createSubscription: CreateSubscription(repository),
              updateSubscription: UpdateSubscription(repository),
              deleteSubscription: DeleteSubscription(repository),
            )..start(),
            child: const SubPage(),
          ),
        ),
      );
      await tester.pump();

      const heading = 'ยกเลิกแล้ว';
      final paragraph = tester.renderObject<RenderParagraph>(
        find.text(heading).first,
      );
      final lines = paragraph
          .getBoxesForSelection(
            const TextSelection(baseOffset: 0, extentOffset: heading.length),
          )
          .map((box) => box.top.round())
          .toSet();
      expect(lines, hasLength(1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('จอกว้างตัวอักษรปกติ ปุ่มยังวางแถวเดียว', (tester) async {
      _setView(tester, width: 360, height: 2000);
      await tester.pumpWidget(_app(SubscriptionFormSheet(onSave: (_) {})));

      expect(
        tester.getTopLeft(find.text('รายวัน')).dy,
        tester.getTopLeft(find.text('รายปี')).dy,
      );
    });
  });

  group('การ์ดโปรเจกต์ของ Space ด้วยฟอนต์จริง', () {
    int lineCount(WidgetTester tester, String text) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
      return paragraph
          .getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: text.length),
          )
          .map((box) => box.top.round())
          .toSet()
          .length;
    }

    bool staysWhole(WidgetTester tester, String full, String word) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(full));
      final at = full.indexOf(word);
      return paragraph
              .getBoxesForSelection(
                TextSelection(baseOffset: at, extentOffset: at + word.length),
              )
              .map((box) => box.top.round())
              .toSet()
              .length ==
          1;
    }

    Task task(
      String id,
      String title, {
      DateTime? start,
      DateTime? end,
      bool done = false,
      String note = '',
      String? projectId = 'p',
    }) => Task(
      id: id,
      title: title,
      done: done,
      projectId: projectId,
      note: note,
      startDate: start,
      endDate: end,
      createdAt: _utc,
      updatedAt: _utc,
    );

    final project = Project(
      id: 'p',
      name: 'ChronoShift',
      color: 'green',
      startDate: DateTime(2026, 11, 3),
      endDate: DateTime(2026, 12, 30),
      createdAt: _utc,
      updatedAt: _utc,
    );
    final tasks = [
      task(
        't1',
        'ส่งแบบร่างให้ลูกค้า',
        start: DateTime(2026, 10, 28),
        end: DateTime(2026, 11, 2),
      ),
      task(
        't2',
        'ออกแบบหน้า Onboarding',
        start: DateTime(2026, 11, 3),
        end: DateTime(2026, 11, 8),
        note: 'รอไฟล์',
      ),
      task('t3', 'รวบรวมตัวเลขยอดขาย'),
      task('t4', 'จ่ายค่าไฟ', done: true),
      task('t5', 'ตอบอีเมลลูกค้า', done: true),
    ];
    final inbox = [
      task(
        'i1',
        'ซื้อของขวัญวันเกิดแม่',
        end: DateTime(2026, 11, 20),
        projectId: null,
      ),
      for (var i = 0; i < 4; i++)
        task('i${i + 2}', 'งานเสร็จ $i', done: true, projectId: null),
    ];

    for (final (themeName, theme) in [
      ('สว่าง', buildLightTheme()),
      ('มืด', buildDarkTheme()),
    ]) {
      for (final width in [320.0, 360.0]) {
        for (final (scaleName, scaler) in [
          ('1.0', TextScaler.noScaling),
          ('1.3', const TextScaler.linear(1.3)),
          ('แบบ Android 14', const NonlinearScaler()),
        ]) {
          testWidgets(
            'ธีม$themeName $width × $scaleName ไม่ล้นและไม่หักคำ',
            (tester) async {
              _setView(tester, width: width, height: 1400);
              await tester.pumpWidget(
                _app(
                  Builder(
                    builder: (context) => MediaQuery(
                      data: MediaQuery.of(
                        context,
                      ).copyWith(textScaler: scaler),
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          TaskGroupCard(
                            group: (project: null, tasks: inbox),
                            today: _day,
                            doneExpanded: false,
                            onToggleDoneSection: () {},
                            onToggleCollapsed: () {},
                          ),
                          TaskGroupCard(
                            group: (project: project, tasks: tasks),
                            today: _day,
                            doneExpanded: true,
                            onToggleDoneSection: () {},
                            onToggleCollapsed: () {},
                          ),
                        ],
                      ),
                    ),
                  ),
                  theme: theme,
                ),
              );

              expect(tester.takeException(), isNull);
              // ไม่พอบรรทัดเดียวขึ้นบรรทัดใหม่ทั้งก้อน ไม่ใช่ "กล่อง/เข้า"
              for (final piece in [
                'เสร็จแล้ว 2 งาน',
                'ใน ChronoShift',
                'เสร็จแล้ว 4 งาน',
                'ในกล่องเข้า',
              ]) {
                expect(lineCount(tester, piece), 1, reason: piece);
              }
              expect(
                staysWhole(tester, 'ส่งแบบร่างให้ลูกค้า', 'ลูกค้า'),
                isTrue,
              );
              const chips = ['เลยกำหนด', 'กำลังทำ', 'ไม่มีวันที่', 'อนาคต'];
              for (final chip in chips) {
                expect(lineCount(tester, chip), 1, reason: chip);
              }
              final range = thaiRange(project.startDate, project.endDate)!;
              expect(lineCount(tester, range), 1);
              expect(lineCount(tester, '3 งาน'), 1);
              expect(lineCount(tester, 'ChronoShift'), 1);
            },
          );
        }
      }
    }
  });

  group('ฟอร์มงาน โปรเจกต์ และตัวเลือกวันที่ด้วยฟอนต์จริง', () {
    final now = today();
    final start = DateTime(2026, 11, 30);
    final end = DateTime(2026, 12, 6);
    final projects = [
      Project(
        id: 'p1',
        name: 'ChronoShift',
        color: 'green',
        createdAt: _utc,
        updatedAt: _utc,
      ),
      Project(
        id: 'p2',
        name: 'เว็บไซต์บริษัท',
        color: '#5CC8FF',
        startDate: start,
        endDate: end,
        createdAt: _utc,
        updatedAt: _utc,
      ),
    ];

    /// อยู่บรรทัดเดียวเต็มคำ ไม่ถูกตัด ไม่หักลงบรรทัดใหม่
    bool fitsOneLine(WidgetTester tester, Finder finder) {
      final paragraph = tester.renderObject<RenderParagraph>(finder);
      final length = paragraph.text.toPlainText().length;
      final lines = paragraph
          .getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: length),
          )
          .map((box) => box.top.round())
          .toSet();
      return lines.length == 1 &&
          !paragraph.didExceedMaxLines &&
          paragraph.getMaxIntrinsicWidth(double.infinity) <=
              paragraph.size.width + 0.5;
    }

    /// วันที่บนช่องวันเริ่ม/วันจบ ช่องแคบตัดชื่อวันออกได้
    Finder tileDate(DateTime date) => find.byWidgetPredicate(
      (widget) =>
          widget is Text &&
          (widget.data == thaiWeekdayDate(date, today: now) ||
              widget.data == thaiDayOfYear(date, today: now)),
    );

    /// อัตราที่ `FittedBox` ย่อข้อความ 1 = ไม่ย่อ
    double shrinkOf(WidgetTester tester, Finder finder) =>
        tester.getRect(finder).width / tester.getSize(finder).width;

    Future<void> pump(
      WidgetTester tester,
      Widget child, {
      required double width,
      required TextScaler scaler,
      required ThemeData theme,
    }) async {
      _setView(tester, width: width, height: 1600);
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: scaler),
              child: child,
            ),
          ),
          theme: theme,
        ),
      );
      await tester.pump();
    }

    for (final (width, scaler, besides) in [
      (390.0, TextScaler.noScaling, true),
      (320.0, const TextScaler.linear(1.3), false),
    ]) {
      testWidgets('ปุ่มของตัวเลือกวางคู่เมื่อพอ ซ้อนเมื่อไม่พอ $width', (
        tester,
      ) async {
        await pump(
          tester,
          AppDatePickerSheet(
            mode: AppDatePickerMode.range,
            start: DateTime(2026, 12, 3),
            end: DateTime(2026, 12, 8),
            clearable: true,
            today: DateTime(2026, 12, 4),
          ),
          width: width,
          scaler: scaler,
          theme: buildDarkTheme(),
        );

        final clear = tester.getRect(find.text('ยังไม่กำหนดวันที่').last);
        final confirm = tester.getRect(find.text('ใช้ 3–8 ธ.ค.'));
        if (besides) {
          expect(clear.center.dy, closeTo(confirm.center.dy, 1));
          expect(clear.right, lessThan(confirm.left));
        } else {
          expect(confirm.top, greaterThan(clear.bottom));
        }
        expect(shrinkOf(tester, find.text('ใช้ 3–8 ธ.ค.')), 1);
        expect(shrinkOf(tester, find.text('ยังไม่กำหนดวันที่').last), 1);
      });
    }

    for (final width in [320.0, 360.0, 390.0]) {
      for (final (scaleName, scaler) in [
        ('100%', TextScaler.noScaling),
        ('130%', const TextScaler.linear(1.3)),
        ('แบบ Android 14', const NonlinearScaler()),
      ]) {
        testWidgets(
          'ปุ่มยืนยันที่มีปี พ.ศ. ไม่ถูกย่อ ไม่สลับที่ $width $scaleName',
          (tester) async {
            /// เปิดตัวเลือกช่วงวันที่ แล้วคืนว่าสองปุ่มวางคู่กันไหม
            /// [mayShrink] = คำยาวเกินปุ่มเต็มแถว ยอมให้ `FittedBox` ย่อได้
            Future<bool> besides(
              DateTime start,
              DateTime end,
              String label, {
              bool mayShrink = false,
            }) async {
              await pump(
                tester,
                AppDatePickerSheet(
                  key: ValueKey(label),
                  mode: AppDatePickerMode.range,
                  start: start,
                  end: end,
                  clearable: true,
                  today: DateTime(2026, 12, 4),
                ),
                width: width,
                scaler: scaler,
                theme: buildDarkTheme(),
              );
              expect(tester.takeException(), isNull);
              if (!mayShrink) {
                expect(shrinkOf(tester, find.text(label)), 1, reason: label);
              }
              final clear = find.text('ยังไม่กำหนดวันที่').last;
              expect(shrinkOf(tester, clear), 1);
              final clearRect = tester.getRect(clear);
              final confirmRect = tester.getRect(find.text(label));
              expect(clearRect.overlaps(confirmRect), isFalse);
              return (clearRect.center.dy - confirmRect.center.dy).abs() < 1;
            }

            final short = await besides(
              DateTime(2027, 1, 3),
              DateTime(2027, 1, 8),
              'ใช้ 3–8 ม.ค. 2570',
            );
            final long = await besides(
              DateTime(2027, 11, 30),
              DateTime(2027, 12, 31),
              'ใช้ 30 พ.ย. – 31 ธ.ค. 2570',
            );
            expect(
              long,
              short,
              reason:
                  'เลือกวันในปีเดียวกันแล้วปุ่มต้องไม่สลับระหว่างวางคู่กับซ้อน',
            );
            await besides(
              DateTime(2026, 12, 28),
              DateTime(2027, 1, 3),
              'ใช้ 28 ธ.ค. – 3 ม.ค. 2570',
            );
            // ช่วงที่เริ่มปีหน้าแล้วจบปีถัดไป มีปีสองฝั่ง ยาวเกินปุ่มเต็มแถวที่
            // 320/360 × 130% จึงย่อลง เกิดยาก ยอมให้ย่อแต่ต้องไม่ล้นไม่ทับ
            await besides(
              DateTime(2027, 12, 28),
              DateTime(2028, 1, 3),
              'ใช้ 28 ธ.ค. 2570 – 3 ม.ค. 2571',
              mayShrink: true,
            );
          },
        );
      }
    }

    // smoke ของ ticket 05 เห็นเวลาในช่องหักเป็น "09:0" / "0" ที่ 320 × 1.3
    // เพราะตอนวัดไม่ได้นับขอบหนา 2 ของช่องที่กำลังตั้ง ตัวอักษรขยายของเครื่อง
    // จริงต่างจากเทสต์นิดหน่อย จุดที่หักจึงเลื่อนไป ตรวจทุกความกว้างแทน
    for (final (scaleName, scaler) in [
      ('100%', TextScaler.noScaling),
      ('130%', const TextScaler.linear(1.3)),
    ]) {
      testWidgets('ช่องเวลาวางคู่เมื่อพอจริง ทุกความกว้าง $scaleName', (
        tester,
      ) async {
        for (var width = 220.0; width <= 340; width += 2) {
          await pump(
            tester,
            Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: TimeRangeTiles(
                  start: const Duration(hours: 9),
                  end: const Duration(hours: 10),
                  accent: timeAccent,
                  active: TimeRangeField.start,
                  note: '1 ชม.',
                  onTap: (_) {},
                ),
              ),
            ),
            width: 400,
            scaler: scaler,
            theme: buildDarkTheme(),
          );
          for (final text in ['09:00', '10:00']) {
            expect(
              fitsOneLine(tester, find.text(text)),
              isTrue,
              reason: '$text ที่กว้าง $width',
            );
          }
        }
      });
    }

    for (final width in [320.0, 360.0]) {
      for (final (scaleName, scaler) in [
        ('100%', TextScaler.noScaling),
        ('130%', const TextScaler.linear(1.3)),
        ('แบบ Android 14', const NonlinearScaler()),
      ]) {
        for (final (themeName, theme) in [
          ('สว่าง', buildLightTheme()),
          ('มืด', buildDarkTheme()),
        ]) {
          final variant = '$width $scaleName ธีม$themeName';

          testWidgets('ฟอร์มงาน $variant', (tester) async {
            await pump(
              tester,
              TaskFormSheet(
                projects: projects,
                task: Task(
                  id: 't',
                  title: 'ออกแบบหน้าแรก',
                  done: false,
                  projectId: 'p2',
                  startDate: start,
                  endDate: end,
                  createdAt: _utc,
                  updatedAt: _utc,
                ),
                onSave: (_) {},
                onDelete: () {},
                onCreateProject: () async => null,
              ),
              width: width,
              scaler: scaler,
              theme: theme,
            );

            expect(tester.takeException(), isNull);
            for (final text in [
              'แก้ไขงาน',
              'วันนี้',
              'พรุ่งนี้',
              'สุดสัปดาห์นี้',
              'สัปดาห์หน้า',
              'ยังไม่กำหนดวันที่',
              'โปรเจกต์ใหม่',
              'กล่องเข้า',
              'เว็บไซต์บริษัท',
            ]) {
              expect(
                fitsOneLine(tester, find.text(text)),
                isTrue,
                reason: text,
              );
            }
            for (final date in [start, end]) {
              expect(fitsOneLine(tester, tileDate(date)), isTrue);
            }
            expect(shrinkOf(tester, find.text('บันทึกการแก้ไข')), 1);
            // ตัวอักษรปกติช่องวันเริ่ม/วันจบต้องยังวางคู่กันได้ทั้ง 320 และ 360
            // ถ้าไม่พอคั่นจำนวนวันกลาง จำนวนวันย้ายไปต่อท้ายชื่อช่องวันจบ
            if (scaler == TextScaler.noScaling) {
              final start = find.bySemanticsLabel(RegExp('^วันเริ่ม '));
              final end = find.bySemanticsLabel(RegExp('^วันจบ'));
              expect(tester.getTopLeft(start).dy, tester.getTopLeft(end).dy);
            }
            expect(find.textContaining('7 วัน'), findsOneWidget);
          });

          testWidgets('ฟอร์มโปรเจกต์ สีกำหนดเอง $variant', (tester) async {
            await pump(
              tester,
              ProjectFormSheet(
                project: projects.last,
                onSave: (_) {},
                onDelete: () {},
              ),
              width: width,
              scaler: scaler,
              theme: theme,
            );

            expect(tester.takeException(), isNull);
            expect(find.byType(Slider), findsOneWidget);
            for (final text in [
              'แก้ไขโปรเจกต์',
              'ตัวอย่างใน Space',
              for (final color in projectColors) color.name,
              'กำหนดเอง',
              'เฉดสี',
              'ความเข้ม',
              'อ่อน',
              'กลาง',
              'เข้ม',
            ]) {
              expect(
                fitsOneLine(tester, find.text(text)),
                isTrue,
                reason: text,
              );
            }
            expect(fitsOneLine(tester, tileDate(start)), isTrue);
            // ชื่อสีไม่ล้นออกนอกช่องของตัวเอง
            final swatch = tester.getRect(find.bySemanticsLabel('เขียวมรกต'));
            final name = tester.getRect(find.text('เขียวมรกต'));
            expect(name.left, greaterThanOrEqualTo(swatch.left - 0.5));
            expect(name.right, lessThanOrEqualTo(swatch.right + 0.5));
            expect(shrinkOf(tester, find.text('บันทึกการแก้ไข')), 1);
          });

          testWidgets('ฟอร์มนัดตอนชน $variant', (tester) async {
            final mine = Event(
              id: 'mine',
              title: 'พบลูกค้าที่สยามพารากอน',
              projectId: 'p2',
              date: DateTime(2026, 12, 4),
              start: const Duration(hours: 11, minutes: 30),
              end: const Duration(hours: 12, minutes: 30),
              kind: EventKind.onsite,
              createdAt: _utc,
              updatedAt: _utc,
            );
            final other = Event(
              id: 'other',
              title: 'กินข้าวกับทีม',
              projectId: 'p1',
              date: DateTime(2026, 12, 4),
              start: const Duration(hours: 10, minutes: 30),
              end: const Duration(hours: 12),
              kind: EventKind.online,
              createdAt: _utc,
              updatedAt: _utc,
            );
            await pump(
              tester,
              EventFormSheet(
                projects: projects,
                defaultDate: DateTime(2026, 12, 4),
                event: mine,
                watchDay: _dayOf([mine, other]),
                onSave: (_) {},
                onDelete: () {},
              ),
              width: width,
              scaler: scaler,
              theme: theme,
            );
            await tester.pump();

            expect(tester.takeException(), isNull);
            expect(find.text('เวลานี้ทับกับนัดเดิม'), findsOneWidget);
            for (final text in [
              'แก้ไขนัดหมาย',
              'เวลาเริ่ม',
              'เวลาจบ',
              '11:30',
              '12:30',
              'เวลานี้ทับกับนัดเดิม',
              'ออนไลน์',
              'ออนไซต์',
              'ล็อกเวลาเดินทาง',
              'ไม่เผื่อ',
              'ต้องออกเดินทาง 11:00',
            ]) {
              expect(
                fitsOneLine(tester, find.text(text)),
                isTrue,
                reason: text,
              );
            }
            for (final label in ['ปรับเวลา', 'บันทึกซ้อน']) {
              expect(
                shrinkOf(tester, find.text(label)),
                closeTo(1, 1e-9),
                reason: label,
              );
            }
            expect(_truncated(tester), isEmpty);
          });

          testWidgets('ตัวเลือกเวลาของนัด $variant', (tester) async {
            await pump(
              tester,
              EventTimeSheet(
                value: (
                  start: const Duration(hours: 11, minutes: 30),
                  end: const Duration(hours: 12, minutes: 30),
                ),
                field: TimeRangeField.start,
                kind: EventKind.onsite,
                travelMinutes: 30,
                day: DayEvents(
                  date: DateTime(2026, 12, 4),
                  projects: projects,
                  others: [
                    Event(
                      id: 'other',
                      title: 'กินข้าวกับทีม',
                      projectId: 'p1',
                      date: DateTime(2026, 12, 4),
                      start: const Duration(hours: 10, minutes: 30),
                      end: const Duration(hours: 12),
                      kind: EventKind.online,
                      createdAt: _utc,
                      updatedAt: _utc,
                    ),
                  ],
                ),
              ),
              width: width,
              scaler: scaler,
              theme: theme,
            );

            expect(tester.takeException(), isNull);
            final day = DateTime(2026, 12, 4);
            final heading =
                'ตาราง${thaiWeekday(day)} ${thaiDayOfYear(day, today: now)}';
            for (final text in [
              'เวลาของนัด',
              // เวลาในช่องต้องไม่หักเป็น "09:0" / "0" (smoke ของ ticket 05)
              '11:30',
              '12:30',
              'ระยะเวลา',
              for (final (_, label) in eventLengthPresets) label,
              heading,
            ]) {
              // "1 ชม." มีทั้งป้ายกลางช่องเวลาและปุ่มความยาว ตรวจทุกตัว
              for (final match in find.text(text).evaluate()) {
                expect(
                  fitsOneLine(tester, find.byWidget(match.widget)),
                  isTrue,
                  reason: text,
                );
              }
            }
            expect(
              find.text('ชนกับ “กินข้าวกับทีม” 60 นาที รวมเวลาเดินทาง'),
              findsOneWidget,
            );
            expect(
              shrinkOf(tester, find.text('ใช้ 11:30–12:30')),
              closeTo(1, 1e-9),
            );
            expect(_truncated(tester), isEmpty);
          });

          for (final mode in AppDatePickerMode.values) {
            testWidgets('ตัวเลือกวันที่ ${mode.name} $variant', (
              tester,
            ) async {
              await pump(
                tester,
                AppDatePickerSheet(
                  mode: mode,
                  start: start,
                  end: end,
                  clearable: mode == AppDatePickerMode.range,
                  title: 'วันที่ของงาน',
                  today: DateTime(2026, 12, 4),
                ),
                width: width,
                scaler: scaler,
                theme: theme,
              );

              expect(tester.takeException(), isNull);
              final range = mode == AppDatePickerMode.range;
              for (final text in [
                'วันที่ของงาน',
                'วันนี้',
                'พรุ่งนี้',
                if (range) ...[
                  'สุดสัปดาห์นี้',
                  'สัปดาห์หน้า',
                  'ยังไม่กำหนดวันที่',
                ],
              ]) {
                expect(
                  fitsOneLine(tester, find.text(text)),
                  isTrue,
                  reason: text,
                );
              }
              if (range) {
                for (final date in [start, end]) {
                  expect(fitsOneLine(tester, tileDate(date)), isTrue);
                }
              }
              final confirm = range ? 'ใช้ 30 พ.ย. – 6 ธ.ค.' : 'ใช้ 30 พ.ย.';
              expect(shrinkOf(tester, find.text(confirm)), 1, reason: confirm);
              expect(
                _truncated(tester),
                isNot(contains('พฤศจิกายน 2569')),
              );
              expect(
                tester.getRect(find.text('พฤศจิกายน 2569')).right,
                lessThanOrEqualTo(
                  tester.getRect(find.bySemanticsLabel('เดือนก่อนหน้า')).left,
                ),
              );
            });
          }
        }
      }
    }
  });

  group('ปฏิทินบนจอเตี้ย: การใช้งานรอบกล่อง', () {
    Future<void> open(
      WidgetTester tester, {
      ValueChanged<DateTime?>? onChanged,
    }) async {
      _setView(tester, width: 320, height: 480, scale: 2);
      await tester.pumpWidget(
        _app(
          AppDateField(
            value: DateTime(2026, 11, 3),
            onChanged: onChanged ?? (_) {},
          ),
        ),
      );
      await tester.tap(find.byType(AppDateField));
      await _settle(tester);
    }

    testWidgets('แตะนอกกล่องยังปิดปฏิทินได้', (tester) async {
      await open(tester);
      expect(find.byType(AppDatePickerSheet), findsOneWidget);

      // sheet สูงไม่เกิน 90% ของจอ เหนือมันเป็นฉากหลังที่แตะแล้วปิด
      await tester.tapAt(const Offset(4, 20));
      await _settle(tester);

      expect(find.byType(AppDatePickerSheet), findsNothing);
    });

    testWidgets('ปุ่มยืนยันอยู่ในจอเสมอ ไม่ต้องเลื่อนหา', (tester) async {
      final picked = <DateTime?>[];
      await open(tester, onChanged: picked.add);

      final confirm = tester.getRect(pickerConfirm);
      expect(confirm.top, greaterThanOrEqualTo(0));
      expect(confirm.bottom, lessThanOrEqualTo(480));

      await tester.tap(pickerConfirm);
      await _settle(tester);
      expect(picked.single, DateTime(2026, 11, 3));
    });

    testWidgets('แตะในกล่องที่ไม่ใช่ปุ่มไม่ปิดปฏิทิน', (tester) async {
      await open(tester);

      await tester.tap(find.text('พฤศจิกายน 2569'));
      await _settle(tester);

      expect(find.byType(AppDatePickerSheet), findsOneWidget);
    });

    testWidgets('เลื่อนตารางแล้วหัวกับปุ่มยืนยันอยู่กับที่', (tester) async {
      await open(tester);
      final title = tester.getRect(find.text('เลือกวันที่'));
      final confirm = tester.getRect(pickerConfirm);

      await tester.drag(find.text('พฤศจิกายน 2569'), const Offset(0, -300));
      await _settle(tester);

      expect(tester.getRect(find.text('เลือกวันที่')), title);
      expect(tester.getRect(pickerConfirm), confirm);
    });

    testWidgets('เลื่อนลงไปถึงแถวสุดท้ายได้ ไม่ถูกแถบปุ่มบัง', (tester) async {
      await open(tester);

      await tester.ensureVisible(pickerDay('30'));
      await _settle(tester);

      expect(
        tester.getRect(pickerDay('30')).bottom,
        lessThanOrEqualTo(tester.getRect(pickerConfirm).top),
      );
    });
  });

  group('Time ด้วยฟอนต์จริง (pop-bento ticket 06)', () {
    int lineCount(WidgetTester tester, String text) {
      final paragraph = tester.renderObject<RenderParagraph>(
        find.text(text).first,
      );
      return paragraph
          .getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: text.length),
          )
          .map((box) => box.top.round())
          .toSet()
          .length;
    }

    // วันพฤหัสบดีที่ 31 ธันวาคม ชื่อวันกับชื่อเดือนยาวที่สุดในปี
    final thursday = DateTime(2026, 12, 31);
    const longName = 'ประชุมวางแผนงานไตรมาสกับทีมออกแบบและการตลาด';
    final project = Project(
      id: 'p1',
      name: 'รีแบรนด์เว็บไซต์บริษัทและแอปพลิเคชัน',
      color: 'purple',
      createdAt: _utc,
      updatedAt: _utc,
    );
    Event event(
      String id,
      String title,
      Duration start,
      Duration end, {
      EventKind kind = EventKind.online,
      String link = '',
      String? projectId = 'p1',
    }) => Event(
      id: id,
      title: title,
      date: thursday,
      start: start,
      end: end,
      kind: kind,
      meetingLink: link,
      projectId: projectId,
      createdAt: _utc,
      updatedAt: _utc,
    );
    final events = [
      event('a', longName, const Duration(hours: 9), const Duration(hours: 12)),
      event(
        'b',
        'พบลูกค้าที่สยามพารากอน',
        const Duration(hours: 10),
        const Duration(hours: 11),
        kind: EventKind.onsite,
      ),
      event(
        'c',
        'คุยงานสั้น',
        const Duration(hours: 10, minutes: 30),
        const Duration(hours: 10, minutes: 45),
        link: 'https://meet.example.com/c',
      ),
      event(
        'd',
        'ประชุมสรุปสปรินต์',
        const Duration(hours: 14),
        const Duration(hours: 15),
        link: 'https://meet.example.com/d',
        projectId: null,
      ),
      event(
        'e',
        'โทรหาแม่',
        const Duration(hours: 16),
        const Duration(hours: 16, minutes: 10),
      ),
    ];

    Widget scaled(TextScaler scaler, Widget child) => Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: scaler),
        child: child,
      ),
    );

    DayView dayView(DayViewSection section) => DayView(
      projects: [project],
      tasks: [
        _task(start: DateTime(2026, 12, 28), end: thursday).copyWith(
          id: 't1',
          title: 'ส่งแบบร่างหน้าแรกให้ลูกค้าตรวจ',
          projectId: 'p1',
        ),
        _task(start: DateTime(2026, 12, 28), end: DateTime(2027, 1, 5))
            .copyWith(id: 't2', title: 'ซื้อของขวัญปีใหม่'),
      ],
      events: events,
      weekEvents: events,
      date: thursday,
      // ไม่ได้ดูวันนี้ ปุ่มกลับมาวันนี้ต้องหาที่ให้ด้วย
      now: DateTime(2026, 12, 29, 10),
      section: section,
      onShiftDate: (_) {},
      onSelectDate: (_) {},
      onOpenTask: (_) {},
      onOpenEvent: (_) {},
      onJoinMeeting: (_) {},
      onAddEvent: () {},
      onAddTask: () {},
    );

    for (final (themeName, theme) in [
      ('สว่าง', buildLightTheme()),
      ('มืด', buildDarkTheme()),
    ]) {
      for (final width in [320.0, 360.0]) {
        for (final (scaleName, scaler) in [
          ('1.0', TextScaler.noScaling),
          ('1.3', const TextScaler.linear(1.3)),
          ('แบบ Android 14', const NonlinearScaler()),
        ]) {
          testWidgets(
            'นัดหมาย ธีม$themeName $width × $scaleName ไม่ล้นและไม่หักคำ',
            (tester) async {
              _setView(tester, width: width, height: 2000);
              await tester.pumpWidget(
                _app(
                  scaled(scaler, dayView(DayViewSection.events)),
                  theme: theme,
                ),
              );
              await tester.pump();

              expect(tester.takeException(), isNull);
              for (final whole in [
                'พฤหัสบดี 31',
                'ธันวาคม 2569',
                'กลับมาวันนี้',
                'มีนัดชนกัน 3 คู่',
                'นัดหมาย',
              ]) {
                expect(lineCount(tester, whole), 1, reason: whole);
              }
              for (var day = 28; day <= 31; day++) {
                expect(lineCount(tester, '$day'), 1, reason: '$day');
              }
              expect(lineCount(tester, 'พฤ'), 1);
              // ป้าย "!" ไม่บังชื่อวันในช่องแคบ (เจอใน smoke ที่ 320 × 1.3)
              final mark = tester.getRect(find.byType(ConflictMark));
              final weekday = tester.getRect(
                find.descendant(
                  of: find.byType(WeekStrip),
                  matching: find.text('พฤ'),
                ),
              );
              // กล่องของข้อความสูงกว่าตัวอักษรจริง ยอมให้ชนมุมกล่องได้นิดเดียว
              expect(
                mark.bottom <= weekday.top + 2 ||
                    mark.left >= weekday.right - 4,
                isTrue,
                reason: '$mark ทับ $weekday',
              );
              final cut = _truncated(tester);
              for (final whole in [
                'พฤหัสบดี 31',
                'ธันวาคม 2569',
                'กลับมาวันนี้',
              ]) {
                expect(cut, isNot(contains(whole)), reason: whole);
              }
              // ทุกนัดที่ชนมีป้ายหรือไอคอนเตือน ไม่ใช่สีอย่างเดียว
              expect(
                find.byIcon(Icons.warning_amber_rounded),
                findsAtLeastNWidgets(3),
              );
              // ปุ่มเข้าประชุมยังอยู่ ถึงคอลัมน์จะแคบเหลือแค่ไอคอน
              expect(
                find.byIcon(Icons.videocam_rounded),
                findsAtLeastNWidgets(1),
              );
            },
          );

          testWidgets(
            'วันนี้ ธีม$themeName $width × $scaleName ไม่ล้นและไม่หักคำ',
            (tester) async {
              _setView(tester, width: width, height: 1400);
              await tester.pumpWidget(
                _app(
                  scaled(scaler, dayView(DayViewSection.tasks)),
                  theme: theme,
                ),
              );
              await tester.pump();

              expect(tester.takeException(), isNull);
              for (final whole in ['ครบกำหนด', 'ช่วงทำงาน', 'กล่องเข้า']) {
                expect(lineCount(tester, whole), 1, reason: whole);
              }
            },
          );

          testWidgets(
            'ตัวสลับสี่ช่อง ธีม$themeName $width × $scaleName '
            'ช่องที่เลือกอยู่ในจอ',
            (tester) async {
              _setView(tester, width: width, height: 400);
              const labels = ['ไทม์ไลน์', 'วันนี้', 'นัดหมาย', 'ปฏิทิน'];
              for (final selected in labels) {
                await tester.pumpWidget(
                  _app(
                    scaled(
                      scaler,
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: SegmentToggle<String>(
                          values: labels,
                          selected: selected,
                          labelOf: (label) => label,
                          accent: timeAccent,
                          onTap: (_) {},
                        ),
                      ),
                    ),
                    theme: theme,
                  ),
                );
                await tester.pumpAndSettle();

                expect(tester.takeException(), isNull, reason: selected);
                for (final label in labels) {
                  expect(lineCount(tester, label), 1, reason: label);
                }
                // ไม่เลื่อนก็ต้องเต็มแถว เลื่อนก็ต้องเต็มแถว
                expect(
                  tester.getSize(find.byType(SegmentToggle<String>)).width,
                  width - 32,
                );
                expect(_truncated(tester), isEmpty);
                final cell = tester.getRect(find.bySemanticsLabel(selected));
                expect(cell.left, greaterThanOrEqualTo(0), reason: selected);
                expect(cell.right, lessThanOrEqualTo(width), reason: selected);
              }
            },
          );
        }
      }
    }
  });
  group('ไทม์ไลน์ด้วยฟอนต์จริง (pop-bento ticket 07)', () {
    // วันพฤหัสบดีที่ 31 ธันวาคม ชิปวันที่ของปีหน้ามีปี พ.ศ. ยาวที่สุด
    final today = DateTime(2026, 12, 31);
    Project project(String id, String name, String color) => Project(
      id: id,
      name: name,
      color: color,
      startDate: DateTime(2026, 12, 20),
      endDate: DateTime(2027, 1, 20),
      createdAt: _utc,
      updatedAt: _utc,
    );
    Task task(
      String title,
      DateTime start,
      DateTime end, {
      String? projectId = 'p1',
      bool done = false,
    }) => Task(
      id: title,
      title: title,
      projectId: projectId,
      startDate: start,
      endDate: end,
      done: done,
      createdAt: _utc,
      updatedAt: _utc,
    );
    final projects = [
      project('p1', 'รีแบรนด์เว็บไซต์บริษัทและแอปพลิเคชัน', 'purple'),
      project('p2', 'Pitch Q1', 'pink'),
    ];
    final tasks = [
      task(
        'ส่งแบบร่างหน้าแรกให้ลูกค้าตรวจ',
        DateTime(2026, 12, 18),
        DateTime(2026, 12, 30),
      ),
      task('ต่อพาสปอร์ต', DateTime(2026, 12, 30), DateTime(2026, 12, 30)),
      task(
        'ออกแบบโลโก้',
        DateTime(2026, 12, 29),
        DateTime(2027, 1, 2),
        done: true,
      ),
      task(
        'สรุปงานไตรมาสที่แล้ว',
        DateTime(2026, 11, 2),
        DateTime(2026, 11, 28),
      ),
      task(
        'ทดสอบซิงก์ข้ามเครื่อง',
        DateTime(2027, 1, 25),
        DateTime(2027, 1, 28),
        projectId: 'p2',
      ),
      task(
        'จองตั๋วคอนเสิร์ต',
        DateTime(2027, 1, 12),
        DateTime(2027, 1, 12),
        projectId: null,
      ),
    ];

    /// ข้อความแสดงครบ: ไม่ถูกตัดด้วย ellipsis และกว้างพอสำหรับทั้งบรรทัด
    void expectWhole(WidgetTester tester, String text) {
      final paragraphs = tester.allRenderObjects
          .whereType<RenderParagraph>()
          .where((p) => p.text.toPlainText() == text)
          .toList();
      expect(paragraphs, isNotEmpty, reason: text);
      for (final paragraph in paragraphs) {
        expect(paragraph.didExceedMaxLines, isFalse, reason: text);
        expect(
          paragraph.size.width,
          greaterThanOrEqualTo(
            paragraph.getMaxIntrinsicWidth(double.infinity) - 0.5,
          ),
          reason: '$text ถูกตัด',
        );
      }
    }

    for (final (themeName, theme) in [
      ('สว่าง', buildLightTheme()),
      ('มืด', buildDarkTheme()),
    ]) {
      for (final width in [320.0, 360.0]) {
        for (final (scaleName, scaler) in [
          ('1.0', TextScaler.noScaling),
          ('1.3', const TextScaler.linear(1.3)),
          ('แบบ Android 14', const NonlinearScaler()),
        ]) {
          testWidgets(
            'ธีม$themeName $width × $scaleName ไม่ล้นและไม่ตัดคำ',
            (tester) async {
              _setView(tester, width: width, height: 900);
              await tester.pumpWidget(
                _app(
                  Builder(
                    builder: (context) => MediaQuery(
                      data: MediaQuery.of(
                        context,
                      ).copyWith(textScaler: scaler),
                      child: GanttView(
                        projects: projects,
                        tasks: tasks,
                        today: today,
                        onOpenProject: (_) {},
                        onOpenTask: (_) {},
                      ),
                    ),
                  ),
                  theme: theme,
                ),
              );
              await tester.pump();

              expect(tester.takeException(), isNull);
              for (final whole in [
                'ไทม์ไลน์',
                '2 โปรเจกต์ ·',
                '6 งานที่มีวันที่',
                'โปรเจกต์ / งาน',
                'ช่วงโปรเจกต์',
                'งาน',
                'เสร็จแล้ว',
                'วันนี้',
                // ชิปของงานก่อนช่วงที่เห็นและหลังช่วงที่เห็น
                '28 พ.ย.',
                '25 ม.ค. 2570',
                'เลยกำหนด',
                'พฤ.',
                'ม.ค.',
                '31',
              ]) {
                expectWhole(tester, whole);
              }
              // ช่องวันกว้าง 36 ทุกคำบนหัวตารางต้องพอในช่อง
              for (final label in ['พฤ.', 'อา.', 'ม.ค.', '31']) {
                final paragraph = tester.renderObject<RenderParagraph>(
                  find.text(label).first,
                );
                expect(
                  paragraph.getMaxIntrinsicWidth(double.infinity),
                  lessThanOrEqualTo(36),
                  reason: label,
                );
              }

              // เลื่อนจนวันนี้หลุดจอ ปุ่มไปวันนี้ขึ้นโดยไม่ทับหัวข้อ และตาราง
              // ไม่ขยับ เพราะปุ่มจองที่ไว้ตั้งแต่ตอนซ่อน (ที่ 320 × 1.3
              // คำบรรยายต้องตัดบรรทัดเผื่อปุ่ม)
              final grid = find
                  .descendant(
                    of: find.byType(GanttView),
                    matching: find.byType(Scrollable),
                  )
                  .at(1);
              final gridTop = tester.getTopLeft(grid).dy;
              tester
                  .widget<Scrollable>(
                    find
                        .descendant(
                          of: find.byType(GanttView),
                          matching: find.byType(Scrollable),
                        )
                        .at(2),
                  )
                  .controller!
                  .jumpTo(0);
              await tester.pump();
              expect(tester.takeException(), isNull);
              expectWhole(tester, 'ไปวันนี้');
              final button = tester.getRect(find.text('ไปวันนี้'));
              final title = tester.getRect(find.text('ไทม์ไลน์'));
              expect(button.overlaps(title), isFalse);
              expect(button.right, lessThanOrEqualTo(width));
              expect(tester.getTopLeft(grid).dy, gridTop);
            },
          );
        }
      }
    }
  });

  group('ปฏิทินของ Time ด้วยฟอนต์จริง (pop-bento ticket 08)', () {
    // วันพฤหัสบดีที่ 31 ธันวาคม ชื่อวันกับชื่อเดือนยาวที่สุดในปี และเป็นแถว
    // สุดท้ายที่ป้าย "!" ของสองช่องติดกันอยู่ข้างกัน
    final thursday = DateTime(2026, 12, 31);
    final wednesday = DateTime(2026, 12, 30);
    final project = Project(
      id: 'p1',
      name: 'รีแบรนด์เว็บไซต์บริษัทและแอปพลิเคชัน',
      color: 'purple',
      createdAt: _utc,
      updatedAt: _utc,
    );
    const longTitle = 'ประชุมวางแผนงานไตรมาสกับทีมออกแบบและการตลาด';
    Event event(String id, String title, DateTime date, int start, int end) =>
        Event(
          id: id,
          title: title,
          date: date,
          start: Duration(hours: start),
          end: Duration(hours: end),
          kind: EventKind.onsite,
          projectId: 'p1',
          createdAt: _utc,
          updatedAt: _utc,
        );
    final events = [
      event('a', longTitle, thursday, 9, 12),
      event('b', 'พบลูกค้าที่สยามพารากอน', thursday, 10, 11),
      event('c', 'คุยงานสั้น', thursday, 11, 13),
      event('d', 'ก', wednesday, 9, 10),
      event('e', 'ข', wednesday, 9, 10),
    ];
    final tasks = [
      _task(end: thursday).copyWith(
        title: 'ส่งแบบร่างหน้าแรกให้ลูกค้าตรวจ',
        projectId: 'p1',
      ),
    ];
    final subscriptions = [
      Subscription(
        id: 's1',
        name: 'Microsoft 365 Family สำหรับทั้งบ้าน',
        category: SubCategory.work,
        billingCycle: BillingCycle.yearly,
        price: 12345,
        nextBillingDate: DateTime(2025, 12, 31),
        createdAt: _utc,
        updatedAt: _utc,
      ),
    ];

    int lineCount(WidgetTester tester, Finder finder) => tester
        .renderObject<RenderParagraph>(finder)
        .getBoxesForSelection(
          TextSelection(
            baseOffset: 0,
            extentOffset: tester
                .renderObject<RenderParagraph>(finder)
                .text
                .toPlainText()
                .length,
          ),
        )
        .map((box) => box.top.round())
        .toSet()
        .length;

    Finder inCalendar(String text) => find.descendant(
      of: find.byType(CalendarView),
      matching: find.text(text),
    );

    for (final (themeName, theme) in [
      ('สว่าง', buildLightTheme()),
      ('มืด', buildDarkTheme()),
    ]) {
      for (final width in [320.0, 360.0]) {
        for (final (scaleName, scaler) in [
          ('1.0', TextScaler.noScaling),
          ('1.3', const TextScaler.linear(1.3)),
          ('แบบ Android 14', const NonlinearScaler()),
        ]) {
          testWidgets(
            'ธีม$themeName $width × $scaleName '
            'ไม่ล้น ไม่หักคำ ป้ายไม่บังเลขวัน',
            (tester) async {
              _setView(tester, width: width, height: 2200);
              await tester.pumpWidget(
                _app(
                  Builder(
                    builder: (context) => MediaQuery(
                      data: MediaQuery.of(
                        context,
                      ).copyWith(textScaler: scaler),
                      child: CalendarView(
                        month: DateTime(2026, 12),
                        monthEvents: events,
                        date: thursday,
                        dayEvents: events,
                        projects: [project],
                        tasks: tasks,
                        subscriptions: subscriptions,
                        showCharges: true,
                        now: DateTime(2026, 12, 31, 10),
                        onShiftMonth: (_) {},
                        onSelectDate: (_) {},
                        onOpenEvent: (_) {},
                        onOpenTask: (_) {},
                        onOpenSubscription: (_) {},
                      ),
                    ),
                  ),
                  theme: theme,
                ),
              );
              await tester.pump();

              expect(tester.takeException(), isNull);
              // ชื่อนัด/บริการที่ยาวเกินสองบรรทัดตัดด้วย … ได้ตามตั้งใจ
              // (แบบเดียวกับรายการของ Today) ที่เหลือต้องไม่ถูกตัด
              final cut = _truncated(tester);
              expect(
                cut.difference({
                  longTitle,
                  'Microsoft 365 Family สำหรับทั้งบ้าน',
                }),
                isEmpty,
              );
              for (final whole in [
                'พฤหัสบดี 31 ธ.ค. · วันนี้',
                'งานครบกำหนด',
                'นัดหมาย',
                'ตัดเงิน',
                'นัดชนกัน',
                'ตัดเงินวันนี้ · รายปี',
                formatBaht(12345),
                '09:00',
              ]) {
                expect(
                  lineCount(tester, inCalendar(whole).first),
                  1,
                  reason: whole,
                );
              }
              for (final day in ['30', '31']) {
                expect(
                  lineCount(tester, inCalendar(day).first),
                  1,
                  reason: day,
                );
              }

              // ป้าย "!" ยื่นออกมุมช่อง ไม่บังเลขวัน — กล่องของข้อความสูงกว่า
              // ตัวอักษรจริง ยอมให้ชนมุมกล่องได้นิดเดียว
              final marks = find.descendant(
                of: find.byType(CalendarView),
                matching: find.byType(ConflictMark),
              );
              // สองช่องในตาราง กับอีกหนึ่งในคำอธิบายสัญลักษณ์
              expect(marks, findsNWidgets(3));
              for (final (index, day) in [(0, '30'), (1, '31')]) {
                final mark = tester.getRect(marks.at(index));
                final number = tester.getRect(inCalendar(day).first);
                expect(
                  mark.bottom <= number.top + 2 ||
                      mark.left >= number.right - 4,
                  isTrue,
                  reason: '$mark ทับ $number',
                );
              }
            },
          );
        }
      }
    }
  });

  group('Sub ด้วยฟอนต์จริง (pop-bento ticket 09)', () {
    // พุธ 30 ธ.ค. หัววันข้ามปีมีปี พ.ศ. ("อีก 2 วัน · ศ. 1 ม.ค. 2570")
    // ซึ่งยาวที่สุดในชุดหัววัน
    final today = DateTime(2026, 12, 30);
    const longName = 'Microsoft 365 Family สำหรับทั้งบ้าน';
    Subscription service(
      String name,
      DateTime next, {
      SubCategory category = SubCategory.cloud,
      BillingCycle cycle = BillingCycle.monthly,
      bool autoRenew = true,
      double price = 12345,
      SubscriptionStatus status = SubscriptionStatus.active,
      String? icon,
    }) => Subscription(
      id: name,
      name: name,
      category: category,
      billingCycle: cycle,
      price: price,
      nextBillingDate: next,
      autoRenew: autoRenew,
      status: status,
      createdAt: _utc,
      updatedAt: _utc,
      icon: icon,
    );
    final services = [
      service(
        'หนังสือพิมพ์ออนไลน์',
        DateTime(2026, 12),
        category: SubCategory.learn,
        autoRenew: false,
      ),
      // ไอคอนบริการ (ticket 11) ปนกับตัวอักษรตัวแรก
      service(
        'Netflix',
        today,
        category: SubCategory.entertain,
        price: 419,
        icon: 'netflix',
      ),
      service('iCloud+', DateTime(2026, 12, 31), icon: 'icloud_plus'),
      service(longName, DateTime(2027), category: SubCategory.work),
      service(
        'Canva Pro',
        DateTime(2026, 3, 15),
        category: SubCategory.fitness,
        cycle: BillingCycle.yearly,
        price: 1234567,
      ),
      service(
        'ฟิตเนสรายวัน',
        DateTime(2026, 11),
        category: SubCategory.fitness,
        cycle: BillingCycle.daily,
        price: 40,
      ),
      service(
        'Disney+ Hotstar',
        DateTime(2026, 12, 20),
        category: SubCategory.entertain,
        status: SubscriptionStatus.cancelled,
        icon: 'disney_plus_hotstar',
      ),
    ];

    /// [word] อยู่บรรทัดเดียวในทุกข้อความที่มีมัน
    void expectWhole(WidgetTester tester, String word) {
      final finder = find.textContaining(word);
      expect(finder, findsWidgets, reason: word);
      for (final element in finder.evaluate()) {
        final paragraph = element.renderObject! as RenderParagraph;
        final text = paragraph.text.toPlainText();
        final at = text.indexOf(word);
        final lines = paragraph
            .getBoxesForSelection(
              TextSelection(baseOffset: at, extentOffset: at + word.length),
            )
            .map((box) => box.top.round())
            .toSet();
        expect(lines, hasLength(1), reason: '"$word" ใน "$text"');
      }
    }

    for (final (themeName, theme) in [
      ('สว่าง', buildLightTheme()),
      ('มืด', buildDarkTheme()),
    ]) {
      for (final width in [320.0, 360.0]) {
        for (final (scaleName, scaler) in [
          ('1.0', TextScaler.noScaling),
          ('1.3', const TextScaler.linear(1.3)),
          ('แบบ Android 14', const NonlinearScaler()),
        ]) {
          testWidgets('ธีม$themeName $width × $scaleName ไม่ล้น ไม่หักคำ', (
            tester,
          ) async {
            _setView(tester, width: width, height: 3000);
            final repository = _FixedSubscriptions(services);
            await tester.pumpWidget(
              _app(
                Builder(
                  builder: (context) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(textScaler: scaler),
                    child: BlocProvider(
                      create: (_) => SubscriptionsCubit(
                        watchSubscriptions: WatchSubscriptions(repository),
                        createSubscription: CreateSubscription(repository),
                        updateSubscription: UpdateSubscription(repository),
                        deleteSubscription: DeleteSubscription(repository),
                      )..start(),
                      child: SubPage(todayProvider: () => today),
                    ),
                  ),
                ),
                theme: theme,
              ),
            );
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);
            // ชื่อบริการที่ยาวเกินสองบรรทัดตัดด้วย … ได้ตามตั้งใจ
            expect(_truncated(tester).difference({longName}), isEmpty);
            for (final word in [
              // การ์ดสรุป
              'ตัดเงินจริง', 'ธันวาคม', formatBaht(14004),
              'รายวันรวม', 'รายเดือนรวม', 'รายปีรวม', 'รายจ่ายต่อปี',
              formatBaht(1234567), '/เดือน',
              // หัวหมวดและคำบรรยาย
              'ตัดเงินถัดไป', 'ยกเลิกแล้ว', 'ตัด⁠เงิน',
              // หัววัน
              'เลยกำหนด 29 วัน', 'วันนี้', 'พ. 30 ธ.ค.', 'พรุ่งนี้',
              'พฤ. 31 ธ.ค.', 'อีก 2 วัน', 'ศ. 1 ม.ค. 2570',
              '15 มี.ค. 2570',
              // บรรทัดย่อยของการ์ด
              'คลาวด์/จัดเก็บ', 'สุขภาพ/ฟิตเนส', 'รายเดือน', 'ต่ออัตโนมัติ',
              'ปิดต่ออายุ', formatBaht(12345),
            ]) {
              expectWhole(tester, word);
            }
          });
        }
      }
    }
  });

  group('ฟอร์ม Subscription และไอคอนด้วยฟอนต์จริง (ticket 11)', () {
    /// อยู่บรรทัดเดียวเต็มคำ ไม่ถูกตัด ไม่หักลงบรรทัดใหม่
    bool fitsOneLine(WidgetTester tester, Finder finder) {
      final paragraph = tester.renderObject<RenderParagraph>(finder);
      final length = paragraph.text.toPlainText().length;
      final lines = paragraph
          .getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: length),
          )
          .map((box) => box.top.round())
          .toSet();
      return lines.length == 1 &&
          !paragraph.didExceedMaxLines &&
          paragraph.getMaxIntrinsicWidth(double.infinity) <=
              paragraph.size.width + 0.5;
    }

    /// ทุกคำของ [text] อยู่บรรทัดเดียว ขึ้นบรรทัดใหม่ได้แค่ตรงช่องว่าง
    void expectWordsWhole(WidgetTester tester, String text) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
      var at = 0;
      for (final word in text.split(RegExp(r'\s'))) {
        final lines = paragraph
            .getBoxesForSelection(
              TextSelection(baseOffset: at, extentOffset: at + word.length),
            )
            .map((box) => box.top.round())
            .toSet();
        expect(lines, hasLength(1), reason: '"$word" ใน "$text"');
        at += word.length + 1;
      }
    }

    double shrinkOf(WidgetTester tester, Finder finder) =>
        tester.getRect(finder).width / tester.getSize(finder).width;

    final existing = Subscription(
      id: 's',
      name: 'Disney+ Hotstar',
      category: SubCategory.entertain,
      billingCycle: BillingCycle.yearly,
      price: 1234567.89,
      nextBillingDate: DateTime(2027, 1, 31),
      payment: 'บัตรเครดิต ••4242',
      account: 'someone.with.a.long.address@example.com',
      note: 'แชร์กับเพื่อน 4 คน',
      createdAt: _utc,
      updatedAt: _utc,
      icon: 'disney_plus_hotstar',
    );

    for (final width in [320.0, 360.0]) {
      for (final (scaleName, scaler) in [
        ('100%', TextScaler.noScaling),
        ('130%', const TextScaler.linear(1.3)),
        ('แบบ Android 14', const NonlinearScaler()),
      ]) {
        for (final (themeName, theme) in [
          ('สว่าง', buildLightTheme()),
          ('มืด', buildDarkTheme()),
        ]) {
          final variant = '$width $scaleName ธีม$themeName';

          Future<void> pump(WidgetTester tester, Widget child) async {
            _setView(tester, width: width, height: 3000);
            await tester.pumpWidget(
              _app(
                Builder(
                  builder: (context) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(textScaler: scaler),
                    child: child,
                  ),
                ),
                theme: theme,
              ),
            );
            await tester.pump();
          }

          testWidgets('ฟอร์มแก้ไข $variant', (tester) async {
            await pump(
              tester,
              SubscriptionFormSheet(
                subscription: existing,
                onSave: (_) {},
                onDelete: () {},
              ),
            );

            expect(tester.takeException(), isNull);
            // หัวข้อขึ้นบรรทัดใหม่ตรงช่องว่างได้ แต่ Subscription ต้องไม่หัก
            expectWordsWhole(tester, 'แก้ไข Subscription');
            for (final text in [
              'ชื่อบริการ',
              'ราคา (บาท)',
              'รายวัน',
              'รายเดือน',
              'รายปี',
              'ต่ออายุอัตโนมัติ',
              'กำลังใช้งาน',
              'ยกเลิกแล้ว',
              for (final category in SubCategory.values) category.label,
            ]) {
              expect(
                fitsOneLine(tester, find.text(text)),
                isTrue,
                reason: text,
              );
            }
            expect(shrinkOf(tester, find.text('บันทึกการแก้ไข')), 1);
            // ไอคอนใหญ่ข้างช่องชื่อ ช่องชื่อยังกว้างพอให้ชื่ออ่านได้
            expect(
              tester.getSize(find.byType(TextField).first).width,
              greaterThan(150),
            );
          });

          testWidgets('ฟอร์มใหม่ตอนแอปใส่ไอคอนให้ $variant', (tester) async {
            await pump(tester, SubscriptionFormSheet(onSave: (_) {}));
            await tester.enterText(
              find.byType(TextField).first,
              'PlayStation Plus',
            );
            await tester.pump();

            expect(tester.takeException(), isNull);
            // ข้อความไทยขึ้นบรรทัดใหม่ตรงรอยต่อคำได้ แต่คำต้องไม่ถูกหัก
            const note =
                'ชื่อตรงกับ PlayStation Plus แอปใส่ไอคอนและหมวดหมู่ให้เอง';
            for (final word in ['PlayStation', 'ไอคอน', 'หมวดหมู่']) {
              final paragraph = tester.renderObject<RenderParagraph>(
                find.text(note),
              );
              final at = note.indexOf(word);
              final lines = paragraph
                  .getBoxesForSelection(
                    TextSelection(
                      baseOffset: at,
                      extentOffset: at + word.length,
                    ),
                  )
                  .map((box) => box.top.round())
                  .toSet();
              expect(lines, hasLength(1), reason: word);
            }
            expectWordsWhole(tester, 'Subscription ใหม่');
          });

          testWidgets('ตัวเลือกไอคอน $variant', (tester) async {
            await pump(
              tester,
              const ServiceIconPicker(
                name: 'PlayStation Plus',
                category: SubCategory.entertain,
                selected: 'playstation_plus',
              ),
            );

            expect(tester.takeException(), isNull);
            for (final name in [
              ServiceIconPicker.letterText,
              for (final icon in serviceIconCatalog) icon.name,
            ]) {
              expectWordsWhole(tester, name);
            }
            for (final text in [
              'เลือกไอคอน',
              'ไม่มีในรายการ',
              for (final group in ServiceIconGroup.values) group.label,
            ]) {
              expect(
                fitsOneLine(tester, find.text(text)),
                isTrue,
                reason: text,
              );
            }
            expect(
              shrinkOf(tester, find.text('ใช้ไอคอน PlayStation Plus')),
              1,
            );
          });
        }
      }
    }

    testWidgets('ตัวเลือกไอคอนที่ 390 × 100% เรียงสี่คอลัมน์ตามภาพ', (
      tester,
    ) async {
      _setView(tester, width: 390, height: 3000);
      await tester.pumpWidget(
        _app(
          const ServiceIconPicker(
            name: 'Netflix',
            category: SubCategory.entertain,
            selected: 'netflix',
          ),
          theme: buildDarkTheme(),
        ),
      );
      await tester.pump();

      final tops = [
        for (final name in [
          'Netflix',
          'YouTube Premium',
          'Disney+ Hotstar',
          'Prime Video',
          'Max',
        ])
          tester.getTopLeft(find.text(name)).dy.round(),
      ];
      expect(tops.where((top) => top == tops.first), hasLength(4));
    });
  });
}
