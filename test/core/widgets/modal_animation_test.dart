import 'dart:async';

import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// กล่องยืนยันและแถบแจ้งผลขึ้นตาม `motionSheet` แบบเดียวกับ sheet และปิดได้
/// เมื่อลดการเคลื่อนไหว — ค่าตั้งต้นของ Material ไม่สนการตั้งค่านี้
void main() {
  /// ลดการเคลื่อนไหวที่ระดับเครื่องเหมือนบนโทรศัพท์ ไม่ใช่ MediaQuery ใต้
  /// MaterialApp — แถบแจ้งผลอ่านค่าจาก ScaffoldMessenger ที่อยู่เหนือนั้น
  Future<void> pumpHost(
    WidgetTester tester, {
    required void Function(BuildContext context) onTap,
    bool reduceMotion = false,
  }) {
    if (reduceMotion) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
    }
    return tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(),
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => onTap(context),
                child: const Text('เปิด'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void confirm(BuildContext context) => unawaited(
    confirmSheetDelete(
      context,
      title: 'ลบงานนี้?',
      message: 'ลบแล้วกู้คืนไม่ได้',
      confirmLabel: 'ลบ',
    ),
  );

  void message(BuildContext context) =>
      showAppMessage(ScaffoldMessenger.of(context), 'บันทึกแล้ว');

  // ไม่ใช้ hasRunningAnimations เพราะระลอกของปุ่มที่แตะยังวิ่งอยู่
  double dialogShown(WidgetTester tester) =>
      ModalRoute.of(tester.element(find.text('ลบงานนี้?')))!.animation!.value;

  double messageShown(WidgetTester tester) =>
      tester.widget<SnackBar>(find.byType(SnackBar)).animation!.value;

  group('กล่องยืนยัน', () {
    testWidgets('ขึ้นตาม motionSheet', (tester) async {
      await pumpHost(tester, onTap: confirm);

      await tester.tap(find.text('เปิด'));
      await tester.pump();
      await tester.pump(motionSheet * 0.5);
      expect(dialogShown(tester), inExclusiveRange(0, 1));

      await tester.pump(motionSheet * 0.5);
      expect(dialogShown(tester), 1);
    });

    testWidgets('ลดการเคลื่อนไหว ขึ้นเต็มทันที', (tester) async {
      await pumpHost(tester, onTap: confirm, reduceMotion: true);

      await tester.tap(find.text('เปิด'));
      await tester.pump();

      expect(dialogShown(tester), 1);
    });

    testWidgets('ปิดแอประหว่างกล่องกำลังขึ้น ไม่มีอะไรค้าง', (tester) async {
      await pumpHost(tester, onTap: confirm);

      await tester.tap(find.text('เปิด'));
      await tester.pump();
      await tester.pump(motionSheet * 0.4);

      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    });
  });

  group('แถบแจ้งผล', () {
    testWidgets('ลดการเคลื่อนไหว ขึ้นเต็มทันที', (tester) async {
      await pumpHost(tester, onTap: message, reduceMotion: true);

      await tester.tap(find.text('เปิด'));
      await tester.pump();

      expect(messageShown(tester), 1);
      // ปิดก่อนจบเทสต์ แถบนับเวลาอ่านด้วยตัวจับเวลาของตัวเอง
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('ปิดแอประหว่างแถบกำลังขึ้น ไม่มีอะไรค้าง', (tester) async {
      await pumpHost(tester, onTap: message);

      await tester.tap(find.text('เปิด'));
      await tester.pump();
      await tester.pump(motionSheet * 0.4);
      expect(messageShown(tester), inExclusiveRange(0, 1));

      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    });
  });
}
