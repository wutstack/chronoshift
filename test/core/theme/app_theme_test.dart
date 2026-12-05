import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ตัวอักษร', () {
    for (final (name, theme) in [
      ('สว่าง', buildLightTheme()),
      ('มืด', buildDarkTheme()),
    ]) {
      test('ธีม$name: หัวข้อและตัวเลขใช้ Prompt ส่วนเนื้อหาใช้ Anuphan', () {
        final text = theme.textTheme;
        for (final style in [
          text.displayLarge,
          text.displayMedium,
          text.displaySmall,
          text.headlineLarge,
          text.headlineMedium,
          text.headlineSmall,
          text.titleLarge,
        ]) {
          expect(style?.fontFamily, displayFontFamily);
        }
        for (final style in [
          text.titleMedium,
          text.bodyLarge,
          text.bodyMedium,
          text.bodySmall,
          text.labelLarge,
          text.labelMedium,
          text.labelSmall,
        ]) {
          expect(style?.fontFamily, 'Anuphan');
        }
      });

      test('ธีม$name: น้ำหนักของ Prompt มีไฟล์รองรับ (600–800)', () {
        final text = theme.textTheme;
        for (final style in [
          text.displayLarge,
          text.displayMedium,
          text.displaySmall,
          text.headlineLarge,
          text.headlineMedium,
          text.headlineSmall,
          text.titleLarge,
        ]) {
          expect(
            style!.fontWeight!.value,
            inInclusiveRange(600, 800),
            reason: 'pubspec.yaml bundle เฉพาะ Prompt 600/700/800',
          );
        }
      });
    }
  });

  group('การเคลื่อนไหว', () {
    Future<Duration> motionUnder(
      WidgetTester tester, {
      required bool disableAnimations,
    }) async {
      late Duration result;
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(disableAnimations: disableAnimations),
          child: Builder(
            builder: (context) {
              result = context.motion(motionNav);
              return const SizedBox();
            },
          ),
        ),
      );
      return result;
    }

    testWidgets('ปกติได้ระยะเต็ม', (tester) async {
      expect(await motionUnder(tester, disableAnimations: false), motionNav);
    });

    testWidgets('ลดการเคลื่อนไหวแล้วเป็นศูนย์', (tester) async {
      expect(
        await motionUnder(tester, disableAnimations: true),
        Duration.zero,
      );
    });
  });
}
