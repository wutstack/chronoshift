import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/segment_toggle.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _labels = ['ไทม์ไลน์', 'วันนี้', 'นัดหมาย', 'ปฏิทิน'];

void main() {
  /// ตัวสลับที่ช่องที่เลือกมาจาก [selected] แบบเดียวกับ Time ที่อ่านจาก cubit
  /// แตะช่องไหนก็เลือกช่องนั้น
  Future<ValueNotifier<String>> pump(
    WidgetTester tester, {
    double width = 800,
    double scale = 1,
    bool reduceMotion = false,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = Size(width, 640);
    addTearDown(tester.view.reset);
    final selected = ValueNotifier(_labels.first);
    addTearDown(selected.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(scale),
            disableAnimations: reduceMotion,
          ),
          child: child!,
        ),
        home: Scaffold(
          body: ValueListenableBuilder(
            valueListenable: selected,
            builder: (context, value, _) => SegmentToggle<String>(
              values: _labels,
              selected: value,
              labelOf: (label) => label,
              accent: timeAccent,
              onTap: (label) => selected.value = label,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return selected;
  }

  /// ก้อนสีของช่องที่เลือก ตามที่วาดจริงบนจอ
  Rect indicator(WidgetTester tester) => tester.getRect(
    find.descendant(
      of: find.byType(AnimatedPositioned),
      matching: find.byType(DecoratedBox),
    ),
  );

  /// ที่ที่ก้อนสีต้องไปจบเมื่อเลือก [label]
  Rect settledOn(WidgetTester tester, String label) =>
      tester.getRect(find.bySemanticsLabel(label)).deflate(SegmentToggle.inset);

  ScrollController scroll(WidgetTester tester) => tester
      .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
      .controller!;

  group('ก้อนสีเลื่อนไปช่องใหม่', () {
    testWidgets('แตะช่องอื่นแล้วก้อนสีค่อย ๆ เลื่อนตาม motionNav', (
      tester,
    ) async {
      await pump(tester);
      final from = indicator(tester);

      await tester.tap(find.text('นัดหมาย'));
      await tester.pump();
      expect(indicator(tester), from, reason: 'เฟรมแรกยังไม่ขยับ');

      await tester.pump(motionNav * 0.4);
      expect(indicator(tester).left, greaterThan(from.left));
      expect(indicator(tester), isNot(settledOn(tester, 'นัดหมาย')));

      await tester.pumpAndSettle();
      expect(indicator(tester), settledOn(tester, 'นัดหมาย'));
    });

    testWidgets(
      'ลดการเคลื่อนไหว แตะช่องอื่นแล้วก้อนสีอยู่ที่ช่องใหม่ในเฟรมเดียว',
      (tester) async {
        await pump(tester, reduceMotion: true);

        await tester.tap(find.text('นัดหมาย'));
        await tester.pump();

        expect(indicator(tester), settledOn(tester, 'นัดหมาย'));
        expect(tester.hasRunningAnimations, isFalse);
      },
    );

    testWidgets('ปิดหน้ากลางการเลื่อนก้อนสี ไม่มี ticker หรือ error ค้าง', (
      tester,
    ) async {
      await pump(tester);
      final from = indicator(tester);
      await tester.tap(find.text('นัดหมาย'));
      await tester.pump();
      await tester.pump(motionNav * 0.4);
      expect(indicator(tester).left, greaterThan(from.left));

      await tester.pumpWidget(const SizedBox.shrink());

      expect(tester.takeException(), isNull);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('แถบเลื่อนตามช่องที่เลือกบนจอแคบ', () {
    // 320 × 1.3 ชื่อรวมกันเกินแถว แถบเข้าโหมดเลื่อน (ดู day_view_test)
    Future<ValueNotifier<String>> pumpNarrow(
      WidgetTester tester, {
      bool reduceMotion = false,
    }) async {
      final selected = await pump(
        tester,
        width: 320,
        scale: 1.3,
        reduceMotion: reduceMotion,
      );
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(scroll(tester).offset, 0);
      return selected;
    }

    /// เฟรมที่วาดช่องใหม่สั่งเลื่อนหลังวาดเสร็จ การเลื่อนเริ่มนับเวลาที่เฟรม
    /// ถัดไป
    Future<void> startReveal(WidgetTester tester) async {
      await tester.pump();
      await tester.pump();
    }

    testWidgets('เลือกช่องที่อยู่นอกจอแล้วแถบค่อย ๆ เลื่อนมาให้เห็น', (
      tester,
    ) async {
      final selected = await pumpNarrow(tester);

      selected.value = 'ปฏิทิน';
      await startReveal(tester);
      await tester.pump(motionNav * 0.4);
      final midway = scroll(tester).offset;

      await tester.pumpAndSettle();
      expect(midway, inExclusiveRange(0, scroll(tester).offset));
    });

    testWidgets(
      'ลดการเคลื่อนไหว เลือกช่องที่อยู่นอกจอแล้วแถบกระโดดไปในเฟรมเดียว',
      (tester) async {
        final selected = await pumpNarrow(tester, reduceMotion: true);

        selected.value = 'ปฏิทิน';
        await tester.pump();

        final jumped = scroll(tester).offset;
        expect(jumped, greaterThan(0));
        expect(tester.hasRunningAnimations, isFalse);
        final bar = tester.getRect(find.byType(SegmentToggle<String>));
        final cell = tester.getRect(find.bySemanticsLabel('ปฏิทิน'));
        expect(cell.left, greaterThanOrEqualTo(bar.left));
        expect(cell.right, lessThanOrEqualTo(bar.right));
        expect(indicator(tester), settledOn(tester, 'ปฏิทิน'));

        await tester.pumpAndSettle();
        expect(scroll(tester).offset, jumped, reason: 'ไม่มีการเลื่อนต่อ');
      },
    );

    testWidgets('ปิดหน้ากลางการเลื่อนแถบ ไม่มี ticker หรือ error ค้าง', (
      tester,
    ) async {
      final selected = await pumpNarrow(tester);
      selected.value = 'ปฏิทิน';
      await startReveal(tester);
      await tester.pump(motionNav * 0.4);
      expect(scroll(tester).offset, greaterThan(0));

      await tester.pumpWidget(const SizedBox.shrink());

      expect(tester.takeException(), isNull);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });
}
