import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/project_dot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  final light = buildLightTheme().extension<AppTokens>()!;
  final dark = buildDarkTheme().extension<AppTokens>()!;

  /// สีตัวอักษรอ่านออกบนพื้นอ่อนของตัวเองทั้งสองธีม ตาม WCAG AA
  void expectReadable(PaletteColor color, String name) {
    for (final t in [light, dark]) {
      final background = Color.alphaBlend(t.surfaceOf(color), t.surface);
      expect(
        _contrast(t.inkOf(color), background),
        greaterThanOrEqualTo(4.5),
        reason: '$name ธีม${t.dark ? 'มืด' : 'สว่าง'}',
      );
    }
  }

  test('สีสำเร็จรูปทุกสี ตัวอักษรอ่านออกบนพื้นอ่อนทั้งสองธีม', () {
    for (final color in projectColors) {
      expectReadable(color, color.name);
    }
  });

  test('สีที่เลือกเองทุกเฉดและความเข้ม ตัวอักษรอ่านออกทั้งสองธีม', () {
    for (var hue = 0.0; hue <= 360; hue += 15) {
      for (final tone in [0.0, 0.25, 0.5, 0.75, 1.0]) {
        final color = customColorFrom(hue: hue, tone: tone);
        expectReadable(
          customPaletteColor(colorToHex(color), color),
          'hue=$hue tone=$tone',
        );
      }
    }
  });

  test('สีเก่านอกช่วงของแถบ เช่น ดำหรือขาว ตัวอักษรก็ยังอ่านออก', () {
    for (final hex in ['#000000', '#FFFFFF', '#111111', '#FFFF00']) {
      expectReadable(paletteColorOf(hex), hex);
    }
  });

  test('สีจากแถบเห็นชัดบนการ์ดทั้งสองธีม ไม่กลืนเป็นขาวหรือดำ', () {
    for (var hue = 0.0; hue <= 360; hue += 15) {
      for (final tone in [0.0, 1.0]) {
        final color = customColorFrom(hue: hue, tone: tone);
        final lightness = HSLColor.fromColor(color).lightness;
        expect(lightness, inInclusiveRange(0.3, 0.75));
      }
    }
  });

  test('แปลงไปกลับระหว่างแถบกับสีได้ค่าเดิม', () {
    for (var hue = 0.0; hue < 360; hue += 30) {
      for (final tone in [0.0, 0.5, 1.0]) {
        final sliders = customSlidersOf(customColorFrom(hue: hue, tone: tone));
        expect(sliders.hue, closeTo(hue, 1.5));
        expect(sliders.tone, closeTo(tone, 0.02));
      }
    }
  });

  test('สีนอกช่วงได้ตำแหน่งแถบที่ใกล้ที่สุด ไม่ทะลุราง', () {
    expect(customSlidersOf(const Color(0xFF000000)).tone, 1);
    expect(customSlidersOf(const Color(0xFFFFFFFF)).tone, 0);
  });

  test('รูปแบบที่เก็บเป็น #RRGGBB ตัวพิมพ์ใหญ่ เติมศูนย์นำหน้า', () {
    expect(colorToHex(const Color(0xFF7B61E0)), '#7B61E0');
    expect(colorToHex(const Color(0xFF00000A)), '#00000A');
  });

  test('แยกสีที่เลือกเองออกจาก id ของจานสีและค่าที่เสีย', () {
    expect(isCustomColor('#7B61E0'), isTrue);
    expect(isCustomColor('#7b61e0'), isTrue);
    expect(isCustomColor('purple'), isFalse);
    expect(isCustomColor('#ZZZZZZ'), isFalse);
    expect(isCustomColor('#-12345'), isFalse);
    expect(isCustomColor('#12345'), isFalse);
  });

  test('ค่าที่อ่านไม่ออกตกเป็นสีกล่องเข้า', () {
    expect(paletteColorOf('#ZZZZZZ'), inboxColor);
    expect(paletteColorOf('#-12345'), inboxColor);
    expect(paletteColorOf('ไม่มีสีนี้'), inboxColor);
    expect(paletteColorOf(null), inboxColor);
  });

  test('ทุกช่วงของเฉดสีมีชื่อภาษาไทยให้ screen reader', () {
    expect(hueName(0), 'แดง');
    expect(hueName(150), 'เขียว');
    expect(hueName(220), 'น้ำเงิน');
    expect(hueName(270), 'ม่วง');
    expect(hueName(360), 'แดง');
  });
}
