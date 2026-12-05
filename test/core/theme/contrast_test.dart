import 'package:chronoshifts/core/domain/date_status.dart';
import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// เกณฑ์ AA: ตัวอักษรปกติ 4.5:1 ตัวใหญ่และไอคอนที่สื่อความหมาย 3:1
///
/// แต่ละคู่คือคู่ที่แอปวางจริง ไม่ใช่ทุกคู่ที่เป็นไปได้ ค่ามาจาก contrast scan
/// ที่อ่านพิกเซลของจอที่วาดแล้ว สถานะ disabled ไม่อยู่ในเกณฑ์นี้
void main() {
  final themes = {'สว่าง': buildLightTheme(), 'มืด': buildDarkTheme()};
  for (final MapEntry(key: name, value: theme) in themes.entries) {
    final t = theme.extension<AppTokens>()!;
    final surfaces = {
      'surface': t.surface,
      'bg': t.bg,
      'inset': t.inset,
      'sunk': t.sunk,
    };

    Color over(Color tint, Color base) => Color.alphaBlend(tint, base);

    void expectText(Color fg, Color bg, String why) => expect(
      contrastRatio(fg, bg),
      greaterThanOrEqualTo(minTextContrast),
      reason: '$name: $why',
    );

    group('ธีม$name', () {
      test('ข้อความรองอ่านออกบนทุกพื้นที่มันวางจริง', () {
        surfaces.forEach((key, value) => expectText(t.ink2, value, key));
        for (final lens in Lens.values) {
          expectText(
            t.ink2,
            over(t.surfaceOf(lens.accent), t.surface),
            'พื้นอ่อนของ ${lens.name}',
          );
        }
        expectText(t.ink2, over(t.statusOverdueBg, t.surface), 'กล่องนัดชน');
      });

      test('ป้ายแถบล่างอ่านออกทั้งตอนเลือกและไม่เลือก', () {
        expectText(t.ink2, t.surface, 'ไม่ได้เลือก');
        for (final lens in Lens.values) {
          expectText(
            t.inkOf(lens.accent),
            over(t.surfaceOf(lens.accent), t.surface),
            'เลือก ${lens.name}',
          );
        }
      });

      test('ป้ายแถบล่างอ่านออกบนพื้นโปร่งเหนือเนื้อหาทุกสี', () {
        // เนื้อหาที่เลื่อนผ่านใต้แถบเป็นสีอะไรก็ได้ ตรวจที่สุดขั้วทั้งสองข้าง
        for (final content in [Colors.black, Colors.white]) {
          expectText(
            t.ink2,
            over(t.glass, content),
            'ไม่ได้เลือก บนเนื้อหา $content',
          );
        }
      });

      test('ตัวอักษรบนการ์ดนัดถัดไปผ่านทั้งแผ่น', () {
        // ชิปเวลาและแถบออกเดินทางวาง heroSunk ทับพื้นทึบอีกชั้น
        for (final base in [t.heroFill, over(t.heroSunk, t.heroFill)]) {
          for (final fg in [t.heroInk, t.heroInk2]) {
            expectText(over(fg, base), base, 'ตัวอักษรบน $base');
          }
        }
        expectText(t.heroButtonInk, t.heroInk, 'ปุ่มเข้าประชุมบนการ์ด');
        expectText(t.inkOnAccent, t.statusOverdueFill, 'ป้ายนัดชนบนการ์ด');
      });

      test('ตัวอักษรเกือบดำอ่านออกบนพื้นทึบสีสดทุกสี', () {
        for (final color in [
          for (final lens in Lens.values) lens.accent,
          ...projectColors,
          ...subCategories,
        ]) {
          expectText(t.inkOnAccent, color.hex, 'พื้นทึบ ${color.id}');
        }
        expectText(t.inkOnAccent, t.statusOverdueFill, 'พื้นทึบนัดชน');
      });

      test('สีของ Lens เป็นตัวอักษรบนพื้นของธีมได้', () {
        for (final lens in Lens.values) {
          // ธีมมืดใช้เฉดสว่าง (สีสดเองหรือ light) ธีมสว่างใช้ deep
          final ink = t.dark ? lens.accent.light : lens.accent.deep;
          surfaces.forEach(
            (key, value) => expectText(ink, value, '${lens.name} บน $key'),
          );
        }
      });

      test('ขอบของตัวควบคุมเห็นบนทุกพื้นที่วางจริง', () {
        for (final MapEntry(:key, :value) in surfaces.entries) {
          expect(
            contrastRatio(t.controlBorder, value),
            greaterThanOrEqualTo(3),
            reason: '$name: ขอบตัวควบคุมบน $key',
          );
        }
      });

      test('ชิปสถานะอ่านออกทุกสถานะ', () {
        for (final status in DateStatus.values) {
          final colors = t.statusChipColors(status);
          for (final base in [t.surface, t.inset]) {
            expectText(
              colors.foreground,
              over(colors.background, base),
              status.name,
            );
          }
        }
      });

      test('ข้อความเตือนอ่านออกบนพื้นที่มันวางจริง', () {
        surfaces.forEach(
          (key, value) => expectText(t.statusOverdueFg, value, key),
        );
        expectText(
          t.statusOverdueFg,
          over(t.surfaceOf(spaceAccent), t.surface),
          'ข้อความเชื่อมข้อมูลไม่สำเร็จในกล่องเขียว',
        );
        expect(theme.colorScheme.error, t.statusOverdueFg);
        expectText(t.inkOnAccent, t.statusOverdueFill, 'ปุ่มลบ');
      });

      test('ตัวอักษรสีของ Lens และหมวดหมู่อ่านออกบนพื้นอ่อนของตัวเอง', () {
        for (final color in [...projectColors, ...subCategories, inboxColor]) {
          for (final base in surfaces.values) {
            expectText(
              t.inkOf(color),
              over(t.surfaceOf(color), base),
              color.id,
            );
          }
        }
      });

      test('ตัวอักษรบนพื้นทึบอ่านออก', () {
        for (final color in [...projectColors, ...subCategories]) {
          expectText(t.inkOnFill(color.hex), color.hex, 'แถบงาน ${color.id}');
        }
        expectText(t.inkOnAccent, timeAccent.hex, 'ปุ่มเข้าประชุม');
        expectText(
          theme.colorScheme.onPrimary,
          theme.colorScheme.primary,
          'วันที่เลือกในปฏิทิน',
        );
      });

      test('ช่องติ๊กและเครื่องหมายเสร็จเห็นชัดทุกสีโปรเจกต์', () {
        for (final color in [...projectColors, inboxColor]) {
          for (final base in surfaces.values) {
            expect(
              contrastRatio(t.inkOf(color), base),
              greaterThanOrEqualTo(3),
              reason: '$name: ขอบช่องติ๊ก ${color.id}',
            );
          }
          expect(
            contrastRatio(t.inkOnFill(color.hex), color.hex),
            greaterThanOrEqualTo(3),
            reason: '$name: เครื่องหมายถูก ${color.id}',
          );
        }
      });

      test('ไอคอนจางยังเห็นบนพื้นที่แถวปุ่มใช้', () {
        for (final base in surfaces.values) {
          expect(contrastRatio(t.ink3, base), greaterThanOrEqualTo(3));
        }
      });
    });
  }
}
