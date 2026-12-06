import 'dart:async';

import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _sheet = Key('sheet');
const _screen = Size(400, 800);
const _sheetHeight = 300.0;

/// ขอบบนของ sheet ตอนขึ้นมาเต็มแล้ว
const double _settledTop = 800 - _sheetHeight;

void main() {
  Future<void> pump(WidgetTester tester, {bool reduceMotion = false}) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = _screen;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: reduceMotion),
          child: child!,
        ),
        home: const Scaffold(body: SizedBox.expand()),
      ),
    );
  }

  /// เปิด sheet สูง [_sheetHeight] จากในหน้า แบบที่ launcher ของฟอร์มเรียก
  ///
  /// ไม่เปิดผ่านปุ่ม Material ระลอกน้ำของปุ่มเป็นการเคลื่อนไหวอีกชุดที่ไม่ได้
  /// ขึ้นกับ sheet
  void open(WidgetTester tester) => unawaited(
    showAppSheet<void>(
      context: tester.element(find.byType(Scaffold)),
      builder: (_) => const SizedBox(
        key: _sheet,
        height: _sheetHeight,
        width: double.infinity,
      ),
    ),
  );

  Animation<double> slide(WidgetTester tester) =>
      ModalRoute.of(tester.element(find.byKey(_sheet)))!.animation!;

  double top(WidgetTester tester) => tester.getRect(find.byKey(_sheet)).top;

  testWidgets('sheet เลื่อนขึ้นจากขอบล่างตาม motionSheet', (tester) async {
    await pump(tester);

    open(tester);
    await tester.pump();
    expect(top(tester), _screen.height);

    await tester.pump(motionSheet * 0.4);
    expect(slide(tester).value, inExclusiveRange(0, 1));
    expect(top(tester), inExclusiveRange(_settledTop, _screen.height));

    await tester.pumpAndSettle();
    expect(top(tester), _settledTop);
  });

  testWidgets('ลดการเคลื่อนไหว sheet ขึ้นเต็มในเฟรมเดียว', (tester) async {
    await pump(tester, reduceMotion: true);

    open(tester);
    await tester.pump();

    expect(slide(tester).value, 1);
    expect(top(tester), _settledTop);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets(
    'ปิดแอประหว่าง sheet กำลังเลื่อนขึ้น ไม่มี ticker หรือ error ค้าง',
    (tester) async {
      await pump(tester);
      open(tester);
      await tester.pump();
      await tester.pump(motionSheet * 0.4);
      expect(slide(tester).value, inExclusiveRange(0, 1));

      await tester.pumpWidget(const SizedBox.shrink());

      expect(tester.takeException(), isNull);
      expect(tester.hasRunningAnimations, isFalse);
    },
  );
}
