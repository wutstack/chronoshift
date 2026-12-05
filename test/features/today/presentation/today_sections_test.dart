import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/today/domain/today_digest.dart';
import 'package:chronoshifts/features/today/presentation/widgets/today_sections.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../core/widgets/text_width_test.dart' show NonlinearScaler;
import '../../../helpers/app_fonts.dart';

final _stamp = DateTime.utc(2026, 12, 4);

void main() {
  setUpAll(() async {
    // วัดความกว้างต้องใช้ฟอนต์จริง ฟอนต์ตั้งต้นของเทสต์กว้างหนึ่ง em ทุกตัว
    await loadAppFonts();
  });

  testWidgets('ตัวอักษรขยายแบบ Android 14 เวลานัดยังอยู่บรรทัดเดียว', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(320, 800);
    addTearDown(tester.view.reset);

    final events = todayEvents([
      Event(
        id: 'e1',
        title: 'สแตนด์อัพทีม',
        date: DateTime(2026, 12, 4),
        start: const Duration(hours: 9),
        end: const Duration(hours: 9, minutes: 30),
        kind: EventKind.online,
        createdAt: _stamp,
        updatedAt: _stamp,
      ),
    ], now: DateTime(2026, 12, 4, 23));

    await tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(),
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const NonlinearScaler()),
            child: Scaffold(
              body: TodayEventList(
                events: events,
                next: null,
                projects: const [],
              ),
            ),
          ),
        ),
      ),
    );

    int lines(String text) => tester
        .renderObject<RenderParagraph>(find.text(text))
        .getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: text.length),
        )
        .map((box) => box.top.round())
        .toSet()
        .length;

    expect(lines('09:00'), 1);
    expect(lines('09:30'), 1);
  });

  group('แถวนัด', () {
    const title = 'ประชุมสรุปสปรินต์ประจำสัปดาห์';

    Future<void> pumpRow(
      WidgetTester tester, {
      required double width,
      required TextScaler scaler,
    }) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = Size(width, 800);
      addTearDown(tester.view.reset);
      final events = todayEvents([
        Event(
          id: 'e1',
          title: title,
          date: DateTime(2026, 12, 4),
          start: const Duration(hours: 14),
          end: const Duration(hours: 15),
          kind: EventKind.online,
          createdAt: _stamp,
          updatedAt: _stamp,
        ),
      ], now: DateTime(2026, 12, 4, 8));
      await tester.pumpWidget(
        MaterialApp(
          theme: buildDarkTheme(),
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: scaler),
              child: Scaffold(
                body: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TodayEventList(
                    events: events,
                    next: null,
                    projects: const [],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('จอกว้าง เวลาเป็นคอลัมน์ทางซ้ายของชื่อ', (tester) async {
      await pumpRow(tester, width: 400, scaler: TextScaler.noScaling);

      final time = tester.getRect(find.text('14:00'));
      final name = tester.getRect(find.text(title));
      expect(time.right, lessThan(name.left));
      expect(time.top, lessThanOrEqualTo(name.top));
    });

    testWidgets('จอ 320 ตัวอักษรใหญ่ ยกเวลาขึ้นเหนือชื่อให้ชื่อกว้างเต็ม', (
      tester,
    ) async {
      await pumpRow(tester, width: 320, scaler: const NonlinearScaler());

      expect(tester.takeException(), isNull);
      final time = tester.getRect(find.text('14:00'));
      final name = tester.getRect(find.text(title));
      expect(name.top, greaterThanOrEqualTo(time.bottom));
      expect(name.left, lessThanOrEqualTo(time.left));
    });
  });
}
