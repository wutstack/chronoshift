import 'package:chronoshifts/core/domain/date_range.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/app_date_field.dart';
import 'package:chronoshifts/core/widgets/app_date_picker.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../helpers/date_picker_helpers.dart';

/// ศุกร์ 4 ธ.ค. 2569 ตรึงไว้ ผลของปุ่มลัดจะไม่เปลี่ยนตามวันที่รัน
final _today = DateTime(2026, 12, 4);

/// เปิดตัวเลือกด้วยปุ่มจริง คืนรายการผล (`null` = ปิดไปเฉย ๆ)
Future<List<DateRangeValue?>> _open(
  WidgetTester tester, {
  required AppDatePickerMode mode,
  DateTime? start,
  DateTime? end,
  DateRangeField field = DateRangeField.start,
  bool clearable = false,
  ThemeData? theme,
  bool reduceMotion = false,
}) async {
  tester.view
    ..physicalSize = const Size(390, 900)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final results = <DateRangeValue?>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? buildDarkTheme(),
      locale: const Locale('th'),
      builder: (context, app) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: app!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              results.add(
                await showAppSheet<DateRangeValue>(
                  context: context,
                  builder: (_) => AppDatePickerSheet(
                    mode: mode,
                    start: start,
                    end: end,
                    field: field,
                    clearable: clearable,
                    title: 'วันที่ของงาน',
                    today: _today,
                  ),
                ),
              );
            },
            child: const Text('เปิด'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('เปิด'));
  await tester.pumpAndSettle();
  return results;
}

SemanticsData _semantics(WidgetTester tester, Finder finder) =>
    tester.getSemantics(finder).getSemanticsData();

/// วันในปฏิทินที่ป้ายขึ้นต้นด้วย [label] ทั้งคำ ("ที่ 3" ไม่รวม "ที่ 31")
Finder _dayNode(String label) => find.bySemanticsLabel(
  RegExp(
    '^$label'
    r'(\s|$)',
  ),
);

Finder _tile(DateRangeField field) =>
    find.bySemanticsLabel(RegExp('^${dateFieldLabel(field)} '));

/// แถบโยงช่วงวันหลังเลขวัน นับจากกล่องที่ใช้สีแถบของธีม
Finder _bands(WidgetTester tester) {
  final band = buildDarkTheme().extension<AppTokens>()!.rangeBandOf(
    spaceAccent,
  );
  return find.byWidgetPredicate(
    (widget) =>
        widget is DecoratedBox &&
        widget.decoration is BoxDecoration &&
        (widget.decoration as BoxDecoration).color == band,
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('th');
  });

  group('โหมดวันเดียว', () {
    testWidgets('ปุ่มลัดมีแค่วันนี้กับพรุ่งนี้ ไม่มีปุ่มยังไม่กำหนดวันที่', (
      tester,
    ) async {
      await _open(
        tester,
        mode: AppDatePickerMode.single,
        start: DateTime(2026, 12, 10),
      );

      expect(find.text('วันนี้'), findsOneWidget);
      expect(find.text('พรุ่งนี้'), findsOneWidget);
      expect(find.text('สุดสัปดาห์นี้'), findsNothing);
      expect(find.text('สัปดาห์หน้า'), findsNothing);
      expect(find.text('ยังไม่กำหนดวันที่'), findsNothing);
      expect(_tile(DateRangeField.start), findsNothing);
      expect(find.text('ใช้ 10 ธ.ค.'), findsOneWidget);
    });

    testWidgets('แตะพรุ่งนี้แล้วยืนยัน ได้วันพรุ่งนี้', (tester) async {
      final results = await _open(
        tester,
        mode: AppDatePickerMode.single,
        start: DateTime(2026, 12, 10),
      );

      await tester.tap(find.text('พรุ่งนี้'));
      await tester.pumpAndSettle();
      expect(find.text('ใช้ 5 ธ.ค.'), findsOneWidget);
      expect(
        tester.getSemantics(_dayNode('วันเสาร์ที่ 5')),
        isSemantics(isSelected: true),
      );

      await tester.tap(pickerConfirm);
      await tester.pumpAndSettle();
      expect(results.single, (start: DateTime(2026, 12, 5), end: null));
    });

    testWidgets('แตะวันในปฏิทินแล้วยืนยัน', (tester) async {
      final results = await _open(
        tester,
        mode: AppDatePickerMode.single,
        start: DateTime(2026, 12, 10),
      );

      await pickDayAndConfirm(tester, '23');
      expect(results.single?.start, DateTime(2026, 12, 23));
    });

    testWidgets('วันที่ปีอื่น ปุ่มยืนยันมีปี พ.ศ. กลับปีนี้แล้วปีหายไป', (
      tester,
    ) async {
      await _open(
        tester,
        mode: AppDatePickerMode.single,
        start: DateTime(2027, 1, 4),
      );

      expect(find.text('ใช้ 4 ม.ค. 2570'), findsOneWidget);
      expect(find.bySemanticsLabel('ใช้ 4 ม.ค. 2570'), findsOneWidget);

      await tester.tap(find.text('วันนี้'));
      await tester.pumpAndSettle();
      expect(find.text('ใช้ 4 ธ.ค.'), findsOneWidget);
    });

    testWidgets('ปุ่มปิดคืน null ไม่เปลี่ยนค่า', (tester) async {
      final results = await _open(
        tester,
        mode: AppDatePickerMode.single,
        start: DateTime(2026, 12, 10),
      );

      await tester.tap(pickerDay('23'));
      await tester.tap(find.bySemanticsLabel('ปิด'));
      await tester.pumpAndSettle();

      expect(results, [null]);
    });

    testWidgets('ยังไม่เลือกวัน ปุ่มยืนยันกดไม่ได้', (tester) async {
      final results = await _open(tester, mode: AppDatePickerMode.single);

      final confirm = find.bySemanticsLabel('เลือกวันที่');
      expect(tester.getSemantics(confirm), isSemantics(isEnabled: false));
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(results, isEmpty);
      expect(find.byType(AppDatePickerSheet), findsOneWidget);
    });
  });

  group('ปฏิทิน', () {
    testWidgets(
      'เริ่มวันจันทร์ เปิดที่เดือนของวันที่เลือก และเปลี่ยนเดือนได้',
      (tester) async {
        await _open(
          tester,
          mode: AppDatePickerMode.single,
          start: DateTime(2026, 11, 3),
        );

        expect(find.text('พฤศจิกายน 2569'), findsOneWidget);
        final headers = ['จ', 'อ', 'พ', 'พฤ', 'ศ', 'ส', 'อา'];
        final xs = [
          for (final header in headers) tester.getCenter(find.text(header)).dx,
        ];
        for (var i = 1; i < xs.length; i++) {
          expect(xs[i], greaterThan(xs[i - 1]), reason: headers[i]);
        }
        // 1 พ.ย. 2569 เป็นวันอาทิตย์ อยู่คอลัมน์สุดท้าย
        expect(tester.getCenter(pickerDay('1')).dx, closeTo(xs.last, 1));

        await tester.tap(find.bySemanticsLabel('เดือนถัดไป'));
        await tester.pumpAndSettle();
        expect(find.text('ธันวาคม 2569'), findsOneWidget);
        await tester.tap(find.bySemanticsLabel('เดือนก่อนหน้า'));
        await tester.tap(find.bySemanticsLabel('เดือนก่อนหน้า'));
        await tester.pumpAndSettle();
        expect(find.text('ตุลาคม 2569'), findsOneWidget);
      },
    );

    testWidgets('จุดบอกวันนี้ และ semantics บอกวันที่เต็มกับคำว่าวันนี้', (
      tester,
    ) async {
      await _open(tester, mode: AppDatePickerMode.single);

      final today = _semantics(tester, _dayNode('วันศุกร์ที่ 4 ธันวาคม 2569'));
      expect(today.label, 'วันศุกร์ที่ 4 ธันวาคม 2569 วันนี้');
      expect(today.hasAction(SemanticsAction.tap), isTrue);
      expect(
        tester.getSemantics(_dayNode('วันศุกร์ที่ 4 ธันวาคม 2569')),
        isSemantics(isButton: true, isSelected: false),
      );

      final tokens = tester.element(pickerDay('4')).tokens;
      expect(
        find.descendant(
          of: find
              .ancestor(of: pickerDay('4'), matching: find.byType(Column))
              .first,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Container &&
                widget.decoration is BoxDecoration &&
                (widget.decoration! as BoxDecoration).color ==
                    tokens.accentInk(todayAccent),
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('ตารางวันเป็นรายการเท่าจำนวนวัน ไม่นับช่องว่าง', (
      tester,
    ) async {
      await _open(
        tester,
        mode: AppDatePickerMode.single,
        start: DateTime(2026, 12, 10),
      );

      // ธ.ค. 2569 เริ่มวันอังคาร มีช่องว่างข้างหน้าหนึ่งช่อง
      // TalkBack อ่านจำนวนรายการจาก scrollChildCount ของโหนดรายการ
      final counts = <int>[];
      void visit(SemanticsNode node) {
        final count = node.getSemanticsData().scrollChildCount;
        if (count != null) counts.add(count);
        node.visitChildren((child) {
          visit(child);
          return true;
        });
      }

      visit(
        tester
            .binding
            .renderViews
            .first
            .owner!
            .semanticsOwner!
            .rootSemanticsNode!,
      );
      expect(counts, contains(31));
      expect(counts, isNot(contains(35)));
      expect(
        tester.getSemantics(_dayNode('วันพฤหัสบดีที่ 10')).indexInParent,
        9,
      );
    });

    testWidgets('screen reader เปลี่ยนเดือนและเลือกวันได้', (tester) async {
      final handle = tester.ensureSemantics();
      final results = await _open(
        tester,
        mode: AppDatePickerMode.single,
        start: DateTime(2026, 11, 3),
      );

      final owner = tester.binding.renderViews.first.owner!.semanticsOwner!;
      void tapNode(Finder finder) => owner.performAction(
        tester.getSemantics(finder).id,
        SemanticsAction.tap,
      );

      expect(
        tester.getSemantics(find.text('พฤศจิกายน 2569')),
        isSemantics(isLiveRegion: true),
      );
      tapNode(find.bySemanticsLabel('เดือนถัดไป'));
      await tester.pumpAndSettle();
      tapNode(_dayNode('วันศุกร์ที่ 18 ธันวาคม 2569'));
      await tester.pumpAndSettle();
      tapNode(find.bySemanticsLabel('ใช้ 18 ธ.ค.'));
      await tester.pumpAndSettle();

      expect(results.single?.start, DateTime(2026, 12, 18));
      handle.dispose();
    });
  });

  group('โหมดช่วง', () {
    testWidgets('มีช่องวันเริ่ม/วันจบ จำนวนวัน และปุ่มยืนยันบอกช่วง', (
      tester,
    ) async {
      await _open(
        tester,
        mode: AppDatePickerMode.range,
        start: DateTime(2026, 12, 3),
        end: DateTime(2026, 12, 8),
        clearable: true,
      );

      expect(find.text('พฤ. 3 ธ.ค.'), findsOneWidget);
      expect(find.text('อ. 8 ธ.ค.'), findsOneWidget);
      // ป้ายคั่นกลาง หรือต่อท้ายชื่อช่องวันจบเมื่อที่ไม่พอ (ฟอนต์ทดสอบกว้าง)
      expect(find.textContaining('6 วัน'), findsOneWidget);
      expect(find.text('ใช้ 3–8 ธ.ค.'), findsOneWidget);
      for (final shortcut in [
        'วันนี้',
        'พรุ่งนี้',
        'สุดสัปดาห์นี้',
        'สัปดาห์หน้า',
      ]) {
        expect(find.text(shortcut), findsOneWidget);
      }

      final start = _semantics(tester, _tile(DateRangeField.start));
      expect(start.label, 'วันเริ่ม วันพฤหัสบดีที่ 3 ธันวาคม 2569');
      expect(
        tester.getSemantics(_tile(DateRangeField.start)),
        isSemantics(isSelected: true),
      );
      expect(
        tester.getSemantics(_tile(DateRangeField.end)),
        isSemantics(isSelected: false),
      );
      expect(
        tester.getSemantics(_dayNode('วันพฤหัสบดีที่ 3')).label,
        endsWith('วันเริ่ม'),
      );
      expect(
        _semantics(tester, _dayNode('วันอังคารที่ 8')).label,
        endsWith('วันจบ'),
      );
      expect(
        _semantics(tester, _dayNode('วันอาทิตย์ที่ 6')).label,
        endsWith('อยู่ในช่วงที่เลือก'),
      );
    });

    testWidgets('แถบช่วงวันต่อกันข้ามแถว ครอบทุกวันของช่วง', (tester) async {
      await _open(
        tester,
        mode: AppDatePickerMode.range,
        // 3 ธ.ค. (พฤ.) – 8 ธ.ค. (อ.) คร่อมแถวที่ขึ้นใหม่วันจันทร์ที่ 7
        start: DateTime(2026, 12, 3),
        end: DateTime(2026, 12, 8),
      );

      expect(_bands(tester), findsNWidgets(6));
      final sunday = tester.getRect(_bands(tester).at(3));
      final monday = tester.getRect(_bands(tester).at(4));
      expect(monday.top, greaterThan(sunday.top), reason: 'ขึ้นแถวใหม่');
      expect(
        tester.getRect(_bands(tester).first).left,
        closeTo(tester.getCenter(pickerDay('3')).dx, 1),
        reason: 'แถบเริ่มกลางวงวันเริ่ม',
      );
    });

    testWidgets(
      'แตะวันเริ่มแล้วไปตั้งวันจบต่อ วันก่อนวันเริ่มเลือกเป็นวันจบไม่ได้',
      (tester) async {
        final results = await _open(tester, mode: AppDatePickerMode.range);

        await tester.tap(pickerDay('10'));
        await tester.pumpAndSettle();
        expect(
          tester.getSemantics(_tile(DateRangeField.end)),
          isSemantics(isSelected: true),
        );
        expect(find.text('ใช้วันเริ่ม 10 ธ.ค.'), findsOneWidget);

        final before = _semantics(tester, _dayNode('วันอังคารที่ 8'));
        expect(
          tester.getSemantics(_dayNode('วันอังคารที่ 8')),
          isSemantics(isEnabled: false),
        );
        expect(before.label, endsWith('มาก่อนวันเริ่ม'));
        await tester.tap(pickerDay('8'));
        await tester.pumpAndSettle();
        expect(find.text('ใช้วันเริ่ม 10 ธ.ค.'), findsOneWidget);

        await tester.tap(pickerDay('15'));
        await tester.pumpAndSettle();
        expect(find.text('ใช้ 10–15 ธ.ค.'), findsOneWidget);

        await tester.tap(pickerConfirm);
        await tester.pumpAndSettle();
        expect(results.single, (
          start: DateTime(2026, 12, 10),
          end: DateTime(2026, 12, 15),
        ));
      },
    );

    testWidgets('แตะช่องวันจบเพื่อตั้งวันจบ แล้วกระโดดไปเดือนของวันจบ', (
      tester,
    ) async {
      await _open(
        tester,
        mode: AppDatePickerMode.range,
        start: DateTime(2026, 11, 20),
        end: DateTime(2027, 1, 5),
      );
      expect(find.text('พฤศจิกายน 2569'), findsOneWidget);

      await tester.tap(_tile(DateRangeField.end));
      await tester.pumpAndSettle();

      expect(find.text('มกราคม 2570'), findsOneWidget);
      expect(
        tester.getSemantics(_tile(DateRangeField.end)),
        isSemantics(isSelected: true),
      );
      // วันจบข้ามปีมีปี พ.ศ. กำกับ ทั้งในช่องและบนปุ่มยืนยัน
      expect(find.text('อ. 5 ม.ค. 2570'), findsOneWidget);
      expect(find.text('ใช้ 20 พ.ย. – 5 ม.ค. 2570'), findsOneWidget);
    });

    testWidgets('ช่วงในปีอื่น ปุ่มยืนยันมีปี พ.ศ. ทุกแบบ', (tester) async {
      await _open(
        tester,
        mode: AppDatePickerMode.range,
        start: DateTime(2027, 1, 3),
        end: DateTime(2027, 1, 8),
        clearable: true,
      );
      expect(find.text('ใช้ 3–8 ม.ค. 2570'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('ล้างวันเริ่ม'));
      await tester.pumpAndSettle();
      expect(find.text('ใช้วันจบ 8 ม.ค. 2570'), findsOneWidget);

      await tester.tap(pickerDay('20'));
      await tester.pumpAndSettle();
      expect(find.text('ใช้วันเริ่ม 20 ม.ค. 2570'), findsOneWidget);
    });

    testWidgets('เปิดจากช่องวันจบ ตั้งช่องวันจบตั้งแต่แรก', (tester) async {
      await _open(
        tester,
        mode: AppDatePickerMode.range,
        start: DateTime(2026, 12, 3),
        field: DateRangeField.end,
      );

      expect(
        tester.getSemantics(_tile(DateRangeField.end)),
        isSemantics(isSelected: true),
      );
      await tester.tap(pickerDay('9'));
      await tester.pumpAndSettle();
      expect(find.text('ใช้ 3–9 ธ.ค.'), findsOneWidget);
    });

    testWidgets('ตั้งวันเริ่มหลังวันจบ วันจบถูกล้างให้เลือกใหม่', (
      tester,
    ) async {
      await _open(
        tester,
        mode: AppDatePickerMode.range,
        start: DateTime(2026, 12, 3),
        end: DateTime(2026, 12, 8),
      );

      await tester.tap(pickerDay('20'));
      await tester.pumpAndSettle();

      expect(find.text('ใช้วันเริ่ม 20 ธ.ค.'), findsOneWidget);
      expect(
        tester.getSemantics(_tile(DateRangeField.end)).label,
        'วันจบ ยังไม่กำหนดวันที่',
      );
    });
    testWidgets('ล้างทีละช่องได้ และปุ่มยังไม่กำหนดวันที่คืนค่าว่าง', (
      tester,
    ) async {
      final results = await _open(
        tester,
        mode: AppDatePickerMode.range,
        start: DateTime(2026, 12, 3),
        end: DateTime(2026, 12, 8),
        clearable: true,
      );

      await tester.tap(find.bySemanticsLabel('ล้างวันเริ่ม'));
      await tester.pumpAndSettle();
      expect(find.text('ใช้วันจบ 8 ธ.ค.'), findsOneWidget);
      expect(find.bySemanticsLabel('ล้างวันเริ่ม'), findsNothing);
      expect(
        tester.getSemantics(_tile(DateRangeField.start)),
        isSemantics(isSelected: true),
        reason: 'ล้างช่องไหนก็ไปตั้งช่องนั้นต่อ',
      );

      await tester.tap(find.bySemanticsLabel('ล้างวันจบ'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('เลือกวันที่'), findsOneWidget);

      await tester.tap(find.text('ยังไม่กำหนดวันที่').last);
      await tester.pumpAndSettle();
      expect(results.single, (start: null, end: null));
    });

    testWidgets('ช่องที่ว่างไม่ได้ ไม่มีปุ่มล้างและปุ่มยังไม่กำหนดวันที่', (
      tester,
    ) async {
      await _open(
        tester,
        mode: AppDatePickerMode.range,
        start: DateTime(2026, 12, 3),
        end: DateTime(2026, 12, 8),
      );
      expect(find.bySemanticsLabel(RegExp('^ล้าง')), findsNothing);
      expect(find.text('ยังไม่กำหนดวันที่'), findsNothing);
    });
    testWidgets('ปุ่มลัดตั้งทั้งช่วงทันที และบอกช่วงให้ screen reader', (
      tester,
    ) async {
      final results = await _open(
        tester,
        mode: AppDatePickerMode.range,
        start: DateTime(2026, 11, 2),
        end: DateTime(2026, 11, 3),
      );
      expect(find.text('พฤศจิกายน 2569'), findsOneWidget);
      expect(
        _semantics(
          tester,
          find.bySemanticsLabel(RegExp('^สุดสัปดาห์นี้')),
        ).label,
        'สุดสัปดาห์นี้ 5–6 ธ.ค.',
      );
      await tester.tap(find.text('สัปดาห์หน้า'));
      await tester.pumpAndSettle();
      expect(find.text('ใช้ 7–13 ธ.ค.'), findsOneWidget);
      expect(
        find.text('ธันวาคม 2569'),
        findsOneWidget,
        reason: 'ไปเดือนของช่วง',
      );
      expect(
        _semantics(tester, find.bySemanticsLabel(RegExp('^สัปดาห์หน้า'))),
        isSemantics(isSelected: true),
      );

      await tester.tap(find.text('สุดสัปดาห์นี้'));
      await tester.pumpAndSettle();
      await tester.tap(pickerConfirm);
      await tester.pumpAndSettle();
      expect(results.single, (
        start: DateTime(2026, 12, 5),
        end: DateTime(2026, 12, 6),
      ));
    });
  });

  group('การเคลื่อนไหว', () {
    testWidgets('sheet เลื่อนขึ้นตาม motionSheet', (tester) async {
      await _open(tester, mode: AppDatePickerMode.single);

      final route = ModalRoute.of(
        tester.element(find.byType(AppDatePickerSheet)),
      )!;
      expect(route.transitionDuration, motionSheet);
    });

    testWidgets('ลดการเคลื่อนไหวแล้ว sheet ขึ้นทันทีในเฟรมเดียว', (
      tester,
    ) async {
      await _open(tester, mode: AppDatePickerMode.single, reduceMotion: true);
      final route = ModalRoute.of(
        tester.element(find.byType(AppDatePickerSheet)),
      )!;
      expect(route.transitionDuration, Duration.zero);

      await tester.tap(find.bySemanticsLabel('ปิด'));
      await tester.pump();
      await tester.pump();
      expect(find.byType(AppDatePickerSheet), findsNothing);
    });
  });

  group('ช่องวันที่ในฟอร์ม', () {
    Future<List<DateRangeValue>> pumpFields(
      WidgetTester tester, {
      DateTime? start,
      DateTime? end,
      bool shortcuts = true,
    }) async {
      final changes = <DateRangeValue>[];
      var value = (start: start, end: end);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildLightTheme(),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => AppDateRangeFields(
                start: value.start,
                end: value.end,
                pickerTitle: 'วันที่ของงาน',
                showShortcuts: shortcuts,
                onChanged: (next) {
                  changes.add(next);
                  setState(() => value = next);
                },
              ),
            ),
          ),
        ),
      );
      return changes;
    }

    testWidgets('ป้ายวันที่ ไม่บังคับ และช่องว่างบอกยังไม่กำหนดวันที่', (
      tester,
    ) async {
      await pumpFields(tester, shortcuts: false);

      expect(find.text('วันที่'), findsOneWidget);
      expect(find.text('ไม่บังคับ'), findsOneWidget);
      expect(find.text('ยังไม่กำหนดวันที่'), findsNWidgets(2));
      expect(find.text('สัปดาห์หน้า'), findsNothing);
    });

    testWidgets(
      'แตะช่องวันจบเปิดตัวเลือกที่ตั้งวันจบ เลือกแล้วส่งทั้งช่วงกลับ',
      (tester) async {
        final start = DateTime(2026, 12, 3);
        final changes = await pumpFields(tester, start: start, end: start);

        await tester.tap(_tile(DateRangeField.end));
        await tester.pumpAndSettle();
        expect(find.text('วันที่ของงาน'), findsOneWidget);
        expect(
          tester.getSemantics(
            find.descendant(
              of: find.byType(AppDatePickerSheet),
              matching: _tile(DateRangeField.end),
            ),
          ),
          isSemantics(isSelected: true),
        );

        await pickDayAndConfirm(tester, '9');
        expect(changes.single, (start: start, end: DateTime(2026, 12, 9)));
      },
    );

    testWidgets('ปุ่มล้างของช่องล้างข้างเดียว', (tester) async {
      final start = DateTime(2026, 12, 3);
      final end = DateTime(2026, 12, 8);
      final changes = await pumpFields(tester, start: start, end: end);

      await tester.tap(find.bySemanticsLabel('ล้างวันเริ่ม'));
      await tester.pump();

      expect(changes.single, (start: null, end: end));
      expect(tester.getSize(find.bySemanticsLabel('ล้างวันจบ')).width, 48);

      await tester.tap(find.bySemanticsLabel('ล้างวันจบ'));
      await tester.pump();
      expect(changes.last, (start: null, end: null));
    });

    testWidgets('ช่องวันเดียวที่ว่างได้ ล้างได้ และเลือกผ่านตัวเลือกได้', (
      tester,
    ) async {
      final changes = <DateTime?>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: buildLightTheme(),
          home: Scaffold(
            body: AppDateField(
              value: DateTime(2026, 12, 10),
              clearable: true,
              pickerTitle: 'วันตัดเงิน',
              onChanged: changes.add,
            ),
          ),
        ),
      );

      await tester.tap(find.bySemanticsLabel('ล้างวันที่'));
      await tester.pump();
      expect(changes, [null]);

      await tester.tap(find.bySemanticsLabel(RegExp('^เลือกวันที่ ปัจจุบัน')));
      await tester.pumpAndSettle();
      expect(find.text('วันตัดเงิน'), findsOneWidget);
      expect(find.text('ยังไม่กำหนดวันที่'), findsOneWidget);
      await tester.tap(find.text('ยังไม่กำหนดวันที่'));
      await tester.pumpAndSettle();
      expect(changes, [null, null]);
    });

    testWidgets('ปุ่มลัดตั้งช่วงในแตะเดียวโดยไม่เปิดปฏิทิน', (tester) async {
      final changes = await pumpFields(tester);

      await tester.tap(find.text('พรุ่งนี้'));
      await tester.pump();

      expect(find.byType(AppDatePickerSheet), findsNothing);
      final tomorrow = addDays(dateOnly(DateTime.now()), 1);
      expect(changes.single, (start: tomorrow, end: tomorrow));
      expect(
        tester.getSemantics(find.bySemanticsLabel(RegExp('^พรุ่งนี้'))),
        isSemantics(isSelected: true),
      );

      await tester.tap(find.text('ยังไม่กำหนดวันที่').first);
      await tester.pump();
      expect(changes.last, (start: null, end: null));
    });
  });

  test('ชื่อของปุ่มลัดและช่อง', () {
    expect(dateFieldLabel(DateRangeField.start), 'วันเริ่ม');
    expect(dateFieldLabel(DateRangeField.end), 'วันจบ');
  });
}

DateTime dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);
