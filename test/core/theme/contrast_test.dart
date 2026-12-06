import 'package:chronoshifts/core/domain/date_status.dart';
import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/features/sub/domain/service_icon.dart';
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
        for (final fg in [t.heroInk, t.heroInk2]) {
          expectText(over(fg, t.heroFill), t.heroFill, 'ตัวอักษรบนพื้นสี Time');
        }
        expectText(t.heroButtonInk, t.heroInk, 'ป้าย "ถัดไป" บนการ์ด');
        expectText(t.inkOnAccent, t.statusOverdueFill, 'ป้ายนัดชนบนการ์ด');
        // แถบออกเดินทาง / เข้าประชุมท้ายการ์ด
        expectText(t.heroStripInk, t.heroStrip, 'แถบล่างของการ์ด');
        expectText(t.heroStripInk2, t.heroStrip, 'ข้อความรองบนแถบล่าง');
        expect(
          contrastRatio(t.heroInk, t.heroFill),
          greaterThanOrEqualTo(3),
          reason: '$name: ไอคอนบนสี่เหลี่ยมสี Time ในแถบล่าง',
        );
      });

      test('กล่องตัวเลขของ Today อ่านออก', () {
        // กล่องงานวันนี้และใกล้ตัดเงินเป็นพื้นทึบสีสด ตรวจในเทสต์ตัวอักษร
        // เกือบดำแล้ว ที่เหลือคือป้ายเลยกำหนดพื้นเกือบดำ และกล่องนัดหมาย
        expectText(t.overdueOnInk, t.inkOnAccent, 'ป้ายเลยกำหนดในกล่องงาน');
        expectText(t.ink2, t.raised, 'ป้ายและข้อความรองในกล่องนัดหมาย');
        expectText(t.inkOf(timeAccent), t.raised, 'ตัวเลขในกล่องนัดหมาย');
        for (final lens in Lens.values) {
          expect(
            contrastRatio(lens.accent.hex, t.inkOnAccent),
            greaterThanOrEqualTo(3),
            reason: '$name: ไอคอนสี ${lens.name} บนสี่เหลี่ยมเกือบดำ',
          );
        }
      });

      test('ป้ายบริบท ปุ่มตั้งค่า และหัวหมวดของ Today อ่านออก', () {
        expectText(t.ink, t.raised, 'ข้อความในป้ายบริบท');
        for (final lens in Lens.values) {
          // ป้ายนับของหัวหมวดและป้าย "N งาน" / "M นัด" ในหัวข้อ
          expectText(t.inkOnAccent, lens.accent.hex, 'ป้ายนับ ${lens.name}');
          // ปุ่ม "ดูทั้งหมด" บนพื้นของหน้า
          expectText(t.inkOf(lens.accent), t.bg, 'ดูทั้งหมด ${lens.name}');
        }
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

      test('การ์ดโปรเจกต์ของ Space อ่านออกทั้งแถวงานและแถบเสร็จแล้ว', () {
        // วันที่ใต้ชื่องานเป็นข้อความ ไม่ใช่ไอคอน ต้องได้ 4.5:1
        for (final base in [t.surface, t.cardBand]) {
          expectText(t.ink3, base, 'วันที่ใต้ชื่องาน');
          expectText(t.ink2, base, 'ชื่องานที่เสร็จ แถบเสร็จแล้ว จำนวนงาน');
          expectText(t.ink, base, 'ชื่องาน');
        }
        expectText(t.inkOnAccent, spaceAccent.hex, 'ชิปกรองที่เลือก');
        expectText(t.inkOnAccent2, spaceAccent.hex, 'คำบรรยายในการ์ดสรุป');
        expectText(t.ink, t.bg, 'ชิปกรองที่ไม่ได้เลือก');
        expect(
          contrastRatio(t.inkOnAccent, spaceAccent.hex),
          greaterThanOrEqualTo(3),
          reason: '$name: เครื่องหมายถูกบนแถบเสร็จแล้ว',
        );
      });

      test('สี่เหลี่ยมสีโปรเจกต์เห็นบนการ์ดทุกสี', () {
        for (final color in projectColors) {
          final border = t.swatchBorderOf(color);
          expect(
            contrastRatio(border ?? color.hex, t.surface),
            greaterThanOrEqualTo(3),
            reason: '$name: สี่เหลี่ยมสี ${color.id}',
          );
        }
      });

      test('ไอคอนจางยังเห็นบนพื้นที่แถวปุ่มใช้', () {
        for (final base in surfaces.values) {
          expect(contrastRatio(t.ink3, base), greaterThanOrEqualTo(3));
        }
      });

      void expectMark(Color fg, Color bg, String why) => expect(
        contrastRatio(fg, bg),
        greaterThanOrEqualTo(3),
        reason: '$name: $why',
      );

      // ticket 04: โครงฟอร์มร่วม ตัวเลือกวันที่ และฟอร์มงาน/โปรเจกต์
      test('หัวฟอร์ม ปุ่มปิด ป้ายเหนือช่อง และปุ่มหลักอ่านออก', () {
        expectText(t.ink, t.surface, 'หัวข้อฟอร์ม');
        expectText(t.ink2, t.surface, 'ป้ายเหนือช่องและไม่บังคับ');
        expectText(t.ink, t.sunk, 'ปุ่มปิดวงกลม');
        for (final lens in Lens.values) {
          final accent = lens.accent;
          expectMark(t.inkOnAccent, accent.hex, 'ไอคอนชนิด ${lens.name}');
          expectText(t.inkOnAccent, accent.hex, 'ปุ่มหลัก ${lens.name}');
        }
      });

      test('ขอบช่องที่โฟกัสเห็นบนพื้นช่องและพื้น sheet', () {
        for (final lens in Lens.values) {
          final stroke = t.accentInk(lens.accent);
          expectMark(stroke, t.inset, 'ขอบโฟกัส ${lens.name} บนช่อง');
          expectMark(stroke, t.surface, 'ขอบโฟกัส ${lens.name} บน sheet');
          // ป้ายของช่องวันที่ที่กำลังตั้งในตัวเลือก
          expectText(stroke, t.inset, 'ชื่อช่องที่กำลังตั้ง ${lens.name}');
        }
      });

      test('ปุ่มลัดและชิปโปรเจกต์อ่านออกทั้งตอนเลือกและไม่เลือก', () {
        expectText(t.ink, t.sunk, 'ปุ่มลัดที่ไม่ได้เลือก');
        expectText(t.ink, t.surface, 'ชิปโปรเจกต์ที่ไม่ได้เลือก');
        expectText(t.ink2, t.surface, 'ชิป + โปรเจกต์ใหม่');
        expectMark(t.controlBorder, t.surface, 'เส้นประของชิปโปรเจกต์ใหม่');
        for (final lens in [Lens.space, Lens.time, Lens.sub]) {
          expectText(t.inkOnAccent, lens.accent.hex, 'เลือกแล้ว ${lens.name}');
        }
        for (final color in projectColors) {
          final border = t.swatchBorderOf(color);
          expectMark(border ?? color.hex, t.surface, 'จุดสีบนชิป ${color.id}');
        }
      });

      test('ช่องวันเริ่ม/วันจบและจำนวนวันอ่านออก', () {
        expectText(t.ink, t.inset, 'วันที่ในช่อง');
        expectText(t.ink2, t.inset, 'ชื่อช่องและยังไม่กำหนดวันที่');
        expectText(t.ink2, t.surface, 'ช่องว่างเส้นประ');
        expectMark(t.controlBorder, t.surface, 'เส้นประของช่องว่าง');
        expectText(t.ink2, t.sunk, 'จำนวนวัน');
        expectMark(t.ink3, t.inset, 'ปุ่มล้างช่อง');
      });

      test('วันในปฏิทินอ่านออกทุกสถานะ', () {
        expectText(t.ink3, t.surface, 'หัวคอลัมน์ จ–อา');
        expectText(t.ink, t.surface, 'เลขวัน');
        expectText(t.ink, t.sunk, 'ลูกศรเปลี่ยนเดือน');
        for (final lens in [Lens.space, Lens.time, Lens.sub]) {
          final accent = lens.accent;
          final band = over(t.rangeBandOf(accent), t.surface);
          expectText(t.ink, band, 'วันในแถบช่วง ${lens.name}');
          expectText(t.inkOnAccent, accent.hex, 'วันที่เลือก ${lens.name}');
          // จุดบอกวันนี้ต้องเห็นทั้งบนพื้นปกติ บนแถบช่วง และในวงที่เลือก
          expectMark(t.accentInk(todayAccent), band, 'วันนี้ในแถบ');
          expectMark(t.inkOnAccent, accent.hex, 'วันนี้ในวงที่เลือก');
        }
        expectMark(t.accentInk(todayAccent), t.surface, 'จุดบอกวันนี้');
      });

      test('วงสีสำเร็จรูป วงที่เลือก และแผงกำหนดเองเห็นชัด', () {
        expectText(t.ink2, t.surface, 'ชื่อสีใต้วง');
        expectText(t.ink, t.surface, 'ชื่อสีที่เลือก');
        expectMark(t.ink, t.surface, 'วงล้อมสีที่เลือก');
        for (final color in projectColors) {
          expectMark(
            t.swatchBorderOf(color) ?? color.hex,
            t.surface,
            'วงสี ${color.id}',
          );
          expectMark(t.inkOnFill(color.hex), color.hex, 'ถูกบนวง ${color.id}');
        }
        expectText(t.ink2, t.inset, 'ชื่อแถบในแผงกำหนดเอง');
        expectText(t.ink2, t.bg, 'ระดับความเข้มที่ไม่ได้เลือก');
        expectMark(t.controlBorder, t.inset, 'ขอบตัวเลือกความเข้ม');
        expectText(t.solidFg, t.solid, 'ระดับความเข้มที่เลือก');
      });

      // ticket 05: ฟอร์มนัด ตัวเลือกเวลา และคำเตือนนัดชน
      test('ช่องเวลา วงล้อ และปุ่มความยาวอ่านออก', () {
        final time = t.accentInk(timeAccent);
        expectText(t.ink, t.inset, 'เวลาในช่อง');
        expectText(t.ink2, t.inset, 'ชื่อช่องเวลา');
        expectText(time, t.inset, 'ชื่อช่องที่วงล้อกำลังตั้ง');
        expectText(t.statusOverdueFg, t.inset, 'ชื่อช่องเวลาตอนชน');
        expectMark(t.statusOverdueFg, t.surface, 'ขอบช่องเวลาตอนชน');
        expectText(t.ink2, t.sunk, 'ความยาวคั่นกลางช่องเวลา');
        expectMark(t.ink3, t.surface, 'ลูกศรคั่นกลางช่องเวลา');
        expectText(t.ink, t.sunk, 'ค่าที่เลือกบนแถบกลางวงล้อ');
        expectMark(time, t.bg, 'ขอบแถบกลางวงล้อ');
        expectText(time, t.bg, 'ทวิภาคระหว่างวงล้อ');
        expectText(t.ink2, t.bg, 'ค่าข้างเคียงในวงล้อ');
        expectText(t.ink3, t.bg, 'ค่าที่ห่างออกไปในวงล้อ');
        expectText(t.ink, t.sunk, 'ปุ่มความยาวที่ไม่ได้เลือก');
        expectText(t.inkOnAccent, timeAccent.hex, 'ปุ่มความยาวที่เลือก');
      });

      test('แถบตารางของวันและกล่องเตือนนัดชนอ่านออก', () {
        expectText(t.ink2, t.bg, 'ป้ายชั่วโมงใต้แถบในตัวเลือก');
        expectText(t.ink2, t.statusOverdueBg, 'ป้ายชั่วโมงในกล่องเตือน');
        expectText(t.statusOverdueFg, t.surface, 'ข้อความชนในตัวเลือก');
        expectText(t.statusOverdueFg, t.statusOverdueBg, 'หัวกล่องเตือน');
        expectText(t.ink, t.statusOverdueBg, 'รายละเอียดกล่องเตือน');
        expectMark(t.inkOnAccent, t.statusOverdueFill, 'ไอคอนเตือน');
        expectMark(t.statusOverdueFg, t.bg, 'ขอบช่วงที่ทับบนราง');
        expectMark(
          t.statusOverdueFg,
          t.statusOverdueBg,
          'ขอบช่วงที่ทับในกล่อง',
        );
        for (final color in [...projectColors, inboxColor, timeAccent]) {
          expectText(
            t.inkOnFill(color.hex),
            color.hex,
            'ป้ายในบล็อกนัด ${color.id}',
          );
          final edge = t.swatchBorderOf(color) ?? color.hex;
          expectMark(edge, t.bg, 'บล็อกนัดบนราง ${color.id}');
          expectMark(
            edge,
            t.statusOverdueBg,
            'บล็อกนัดในกล่องเตือน ${color.id}',
          );
        }
      });

      test('ประเภทนัด เวลาเดินทาง และแถบปุ่มตอนชนอ่านออก', () {
        expectText(t.inkOnAccent, timeAccent.hex, 'ประเภทที่เลือก');
        expectText(t.ink2, t.inset, 'ประเภทที่ไม่ได้เลือก');
        expectText(
          t.accentInk(timeAccent),
          t.surface,
          'เวลาที่ต้องออกเดินทาง',
        );
        expectText(t.ink, t.sunk, 'ปุ่มปรับเวลา');
        expectText(t.inkOnAccent, t.statusOverdueFill, 'ปุ่มบันทึกซ้อน');
      });

      // ticket 06: ตัวสลับมุมมอง หัวข้อวัน แถบสัปดาห์ แถบเตือน และตาราง
      test('ตัวสลับมุมมอง หัวข้อวัน และแถบสัปดาห์อ่านออก', () {
        expectText(t.inkOnAccent, timeAccent.hex, 'ช่องที่เลือก');
        expectText(t.ink2, t.raised, 'ช่องที่ไม่ได้เลือกของตัวสลับ');
        expectText(t.ink2, t.bg, 'เดือนและปีข้างหัวข้อ');
        expectText(t.inkOnAccent, todayAccent.hex, 'ปุ่มกลับมาวันนี้');
        expectText(t.ink, t.surface, 'เลขวันที่ไม่ได้เลือก');
        expectText(t.ink2, t.surface, 'ชื่อวันย่อที่ไม่ได้เลือก');
        expectMark(t.accentInk(todayAccent), t.surface, 'จุดบอกวันนี้');
        expectMark(t.inkOnAccent, timeAccent.hex, 'จุดวันนี้บนช่องที่เลือก');
        expectText(t.conflictBadgeInk, t.conflictBadgeFill, 'ป้าย "!"');
        expectMark(t.conflictBadgeFill, t.bg, 'ป้าย "!" บนพื้นหลัง');
      });

      test('แถบเตือนนัดชนและหัวหมวดนัดหมายอ่านออก', () {
        expectText(t.statusOverdueFg, t.statusOverdueBg, 'หัวแถบเตือน');
        expectText(t.ink, t.statusOverdueBg, 'รายละเอียดแถบเตือน');
        expectMark(t.conflictBadgeInk, t.conflictBadgeFill, 'ไอคอนเตือน');
        expectMark(t.statusOverdueFg, t.bg, 'ขอบแถบเตือน');
        expectText(t.inkOnAccent, timeAccent.hex, 'ป้ายนับนัด');
      });

      test('ตารางรายชั่วโมง บล็อกนัด และ Travel block อ่านออก', () {
        expectText(t.ink3, t.bg, 'ป้ายชั่วโมง');
        expectMark(t.accentInk(todayAccent), t.bg, 'เส้นตอนนี้');
        expectText(t.inkOnAccent, todayAccent.hex, 'ป้ายเวลาตอนนี้');
        expectText(t.overdueOnInk, t.inkOnAccent, 'ป้ายชนกับบนบล็อก');
        expectText(t.heroStripInk, t.inkOnAccent, 'ปุ่มเข้าประชุมบนบล็อก');
        for (final color in [
          ...projectColors,
          inboxColor,
          // สีที่ผู้ใช้กำหนดเอง ทุกเฉดทุก 30° ทั้งอ่อนสุด กลาง และเข้มสุด
          for (var hue = 0.0; hue < 360; hue += 30)
            for (final tone in [0.0, 0.5, 1.0])
              customPaletteColor(
                'custom-$hue-$tone',
                customColorFrom(hue: hue, tone: tone),
              ),
        ]) {
          final fill = color.hex;
          expectText(t.inkOnFill(fill), fill, 'ข้อความในบล็อก ${color.id}');
          expectMark(
            t.fillEdgeOf(color) ?? fill,
            t.bg,
            'ขอบบล็อกบนพื้นหลัง ${color.id}',
          );
          // Travel block วางลายบนพื้นการ์ด
          final ink = t.inkOf(color);
          expectText(ink, t.surface, 'Travel block ช่องพื้น ${color.id}');
          expectText(
            ink,
            over(t.surfaceOf(color), t.surface),
            'Travel block ช่องลาย ${color.id}',
          );
          expectMark(ink, t.bg, 'เส้นประของ Travel block ${color.id}');
        }
      });

      // ticket 07: ไทม์ไลน์
      test('ไทม์ไลน์: หัวตาราง คอลัมน์ชื่อ และคำอธิบายอ่านออก', () {
        for (final ground in t.timelineGrounds) {
          expectText(t.ink2, ground, 'ชื่อวันบนหัวตาราง');
          expectText(t.ink, ground, 'เลขวันและชื่อเดือน');
        }
        expectText(
          t.timelineTodayInk,
          over(t.timelineTodayFill, t.timelineDay),
          'ชื่อวันของวันนี้',
        );
        expectText(t.inkOnAccent, todayAccent.hex, 'เลขวันนี้ในวงกลม');
        expectText(t.ink, t.timelineDay, 'ชื่อโปรเจกต์และชื่องาน');
        expectText(t.ink2, t.timelineDay, 'กล่องเข้า');
        expectText(t.ink3, t.timelineDay, 'งานที่เสร็จ และหัวคอลัมน์ชื่อ');
        expectText(t.ink2, t.bg, 'คำอธิบายสัญลักษณ์');
        expectText(t.inkOnAccent, todayAccent.hex, 'ปุ่มไปวันนี้');
        expectText(t.overdueOnInk, t.inkOnAccent, 'ป้ายเลยกำหนด');
        // เสาร์–อาทิตย์ "เข้มกว่า" ทั้งสองธีม
        expect(
          t.timelineWeekend.computeLuminance(),
          lessThan(t.timelineDay.computeLuminance()),
          reason: name,
        );
        for (final ground in t.timelineGrounds) {
          expectMark(t.timelineTodayInk, ground, 'เส้นวันนี้');
        }
      });

      test('ปฏิทิน: เลขวัน เครื่องหมาย วงวันนี้ และป้าย "!" เห็นชัด', () {
        expectText(t.ink3, t.surface, 'หัวคอลัมน์และวันนอกเดือน');
        expectText(t.ink, t.surface, 'เลขวัน');
        expectText(t.inkOnAccent, timeAccent.hex, 'เลขวันที่เลือก');
        expectMark(t.ink, t.raised, 'ลูกศรเปลี่ยนเดือน');
        expectMark(t.accentInk(todayAccent), t.surface, 'วงวันนี้');
        for (final accent in [spaceAccent, timeAccent, subAccent]) {
          expectMark(
            t.accentInk(accent),
            t.surface,
            'เครื่องหมาย ${accent.id}',
          );
          expectMark(t.accentInk(accent), t.bg, 'คำอธิบาย ${accent.id}');
        }
        expectMark(t.inkOnAccent, timeAccent.hex, 'เครื่องหมายบนช่องที่เลือก');
        // ป้ายมีขอบสีพื้นตาราง ขอบของป้ายจึงติดกับ surface เสมอ ถึงจะวางทับ
        // ช่องที่เลือกซึ่งเป็นสี Time
        expectMark(t.conflictBadgeFill, t.surface, 'ป้าย "!" บนตาราง');
        expectText(t.ink2, t.bg, 'คำอธิบายสัญลักษณ์');
      });

      test('ปฏิทิน: รายการของวันที่เลือกอ่านออก', () {
        expectText(t.ink2, t.surface, 'บรรทัดรองและข้อความว่าง');
        expectText(t.statusOverdueFg, t.surface, 'ชนกับ …');
        for (final color in [...projectColors, inboxColor]) {
          expectMark(t.inkOf(color), t.surface, 'แถบนัด ${color.id}');
          expectMark(
            t.inkOf(color),
            over(t.surfaceOf(color), t.surface),
            'ธงของงาน ${color.id}',
          );
        }
        for (final color in subCategories) {
          expectText(t.inkOnFill(color.hex), color.hex, 'ตัวอักษรบริการ');
        }
      });

      test('ไทม์ไลน์: แถบ เส้นประ และชิปทุกสีเห็นชัดบนพื้นของราง', () {
        for (final color in [
          ...projectColors,
          inboxColor,
          for (var hue = 0.0; hue < 360; hue += 30)
            for (final tone in [0.0, 0.5, 1.0])
              customPaletteColor(
                'custom-$hue-$tone',
                customColorFrom(hue: hue, tone: tone),
              ),
        ]) {
          final band = t.timelineBandEdgeOf(color);
          final done = t.timelineDoneEdgeOf(color);
          for (final ground in t.timelineGrounds) {
            expectMark(
              t.timelineBarEdgeOf(color) ?? color.hex,
              ground,
              'แถบงาน ${color.id}',
            );
            expectMark(
              over(band, ground),
              ground,
              'ขอบแถบโปรเจกต์ ${color.id}',
            );
            expectMark(
              over(done, ground),
              ground,
              'เส้นประงานเสร็จ ${color.id}',
            );
          }
          expectText(
            t.timelineChipInkOf(color),
            t.sunk,
            'ชิปวันที่ ${color.id}',
          );
        }
      });
      // ticket 09: หน้า Sub
      test('การ์ดสรุปของ Sub: ตัวอักษรบนพื้นสี Sub และกล่องเกือบดำ', () {
        expectText(t.inkOnAccent, subAccent.hex, 'ยอดเดือนนี้และคำบรรยาย');
        expectText(t.inkBoxInk, t.inkBox, 'ตัวเลขในกล่อง');
        expectText(t.inkBoxInk2, t.inkBox, 'คำและหน่วยในกล่อง');
      });

      test('หัววันและจุดบนเส้นเวลาของตัดเงินถัดไป', () {
        // หัววันอยู่บนพื้นของหน้า
        for (final (ink, why) in [
          (t.statusOverdueFg, 'เลยกำหนด'),
          (t.accentInk(subAccent), 'วันนี้'),
          (t.ink, 'พรุ่งนี้และอีก N วัน'),
          (t.ink2, 'วันที่ไกลออกไป'),
        ]) {
          expectText(ink, t.bg, 'หัววัน $why');
        }
        for (final (dot, why) in [
          (t.statusOverdueFg, 'เลยกำหนด'),
          (t.accentInk(subAccent), 'วันนี้'),
          (t.ink, 'พรุ่งนี้และอีก N วัน'),
          (t.controlBorder, 'วันที่ไกลออกไป'),
        ]) {
          expectMark(dot, t.bg, 'จุด $why');
        }
        expectMark(t.accentInk(subAccent), t.surface, 'ขอบการ์ดวันนี้');
        expectMark(t.accentInk(subAccent), t.bg, 'ขอบการ์ดวันนี้บนพื้นหน้า');
      });

      test('หัวหมวดและการ์ดที่ยกเลิกแล้วของ Sub', () {
        expectText(t.inkOnAccent, subAccent.hex, 'ป้ายนับตัดเงินถัดไป');
        expectText(t.ink2, t.sunk, 'ป้ายนับยกเลิกแล้ว');
        expectText(t.ink2, t.bg, 'หัวหมวดและชื่อบริการที่ยกเลิก');
        // การ์ดเส้นประไม่มีพื้น วางบนพื้นของหน้าตรง ๆ
        expectText(t.ink3, t.bg, 'บรรทัดย่อยและราคาที่ขีดฆ่า');
        expectText(t.ink2, t.sunk, 'ตัวอักษรบนไอคอนของบริการที่ยกเลิก');
        for (final color in subCategories) {
          expectText(
            t.inkOnFill(color.hex),
            color.hex,
            'ตัวอักษรบนไอคอนหมวด ${color.id}',
          );
        }
      });

      // ticket 11: ไอคอนบริการ ตัวเลือกไอคอน และฟอร์ม Subscription
      test('ตัวอักษรของไอคอนบริการบนสีแบรนด์ทุกบริการทุกขนาด', () {
        for (final icon in serviceIconCatalog) {
          final fill = Color(icon.brandColor);
          final letter = Color(icon.letterColor);
          expect(
            contrastRatio(
              t.brandLetterInk(fill: fill, letter: letter, largeText: true),
              fill,
            ),
            greaterThanOrEqualTo(minLargeTextContrast),
            reason: '$name: ไอคอนใหญ่ ${icon.key}',
          );
          expectText(
            t.brandLetterInk(fill: fill, letter: letter, largeText: false),
            fill,
            'ไอคอนเล็ก ${icon.key}',
          );
        }
      });

      test('ตัวเลือกไอคอน: วงและเครื่องหมายถูกของตัวที่เลือก', () {
        final ring = t.accentInk(subAccent);
        expectMark(ring, t.surface, 'วงของตัวที่เลือก');
        expectMark(t.inkOnFill(ring), ring, 'เครื่องหมายถูก');
        expectText(t.ink, t.surface, 'ชื่อของตัวที่เลือก');
        expectText(t.ink2, t.surface, 'ชื่อและหัวกลุ่ม');
      });

      test('ฟอร์ม Subscription: ไอคอน ราคา รอบบิล และบรรทัดใส่ให้เอง', () {
        expectMark(t.solid, t.surface, 'ป้ายดินสอบนไอคอน');
        expectMark(t.solidFg, t.solid, 'ดินสอบนป้าย');
        expectText(t.accentInk(subAccent), t.inset, '฿ หน้าราคา');
        expectText(t.ink, t.inset, 'ราคา');
        expectText(t.inkOnAccent, subAccent.hex, 'รอบบิลและสถานะที่เลือก');
        expectText(t.ink2, t.inset, 'รอบบิลและสถานะที่ไม่ได้เลือก');
        expectMark(t.accentInk(subAccent), t.surface, 'เครื่องหมายใส่ให้เอง');
        expectText(t.ink2, t.surface, 'บรรทัดใส่ให้เอง');
        for (final color in subCategories) {
          expectText(t.inkOnFill(color.hex), color.hex, 'ชิป ${color.id}');
        }
        expectText(t.ink, t.surface, 'ชิปที่ไม่ได้เลือก');
      });

      // notification ticket 03: หน้าตั้งค่าเต็มจอ
      test('หน้าตั้งค่า: การ์ดบัญชี แถวซิงก์ ธีม และออกจากระบบอ่านออก', () {
        expectText(t.ink2, t.bg, 'หัวหมวด');
        expectMark(t.ink, t.raised, 'ปุ่มกลับ');
        expectText(
          t.inkOnAccent,
          spaceAccent.hex,
          'ตัวอักษรแรกของบัญชี ปุ่มซิงก์ และปุ่มเข้าสู่ระบบ',
        );
        expectMark(t.ink2, t.sunk, 'ไอคอนของ Guest');
        expectText(t.ink, t.inset, 'ซิงก์ล่าสุด');
        expectText(t.ink2, t.inset, 'วันที่ซิงก์');
        expectMark(t.accentInk(spaceAccent), t.sunk, 'ไอคอนซิงก์');
        expectText(t.statusOverdueFg, t.inset, 'ซิงก์ไม่สำเร็จ');
        expectMark(t.ink, t.sunk, 'ไอคอนหน้าแถว');
        expectText(t.ink2, t.inset, 'ธีมที่ไม่ได้เลือก');
        expectText(t.inkOnAccent, spaceAccent.hex, 'ธีมที่เลือก');
        // ช่องที่เลือกต้องเห็นเป็นช่อง ธีมสว่างพื้นเขียวมะนาวจางบนการ์ดขาว
        expectMark(
          t.swatchBorderOf(spaceAccent) ?? spaceAccent.hex,
          t.surface,
          'ขอบธีมที่เลือก',
        );
        expectText(t.statusOverdueFg, t.statusOverdueBg, 'ปุ่มออกจากระบบ');
        expectText(t.ink2, t.surface, 'เวอร์ชันแอป');
      });
    });
  }
}
