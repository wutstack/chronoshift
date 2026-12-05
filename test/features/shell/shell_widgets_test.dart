import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/features/shell/widgets/add_chooser_sheet.dart';
import 'package:chronoshifts/features/shell/widgets/lens_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/widgets/text_width_test.dart' show NonlinearScaler;
import '../../helpers/app_fonts.dart';

const List<(String, TextScaler)> _scalers = [
  ('1.3 เท่า', TextScaler.linear(1.3)),
  ('แบบ Android 14', NonlinearScaler()),
  ('2 เท่า', TextScaler.linear(2)),
];

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  required TextScaler scaler,
  double width = 320,
  bool dark = false,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = Size(width, 900);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: dark ? buildDarkTheme() : buildLightTheme(),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: scaler),
          child: Scaffold(
            body: Align(alignment: Alignment.bottomCenter, child: child),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

int _lines(WidgetTester tester, Finder finder, String text) => tester
    .renderObject<RenderParagraph>(finder)
    .getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: text.length),
    )
    .map((box) => box.top.round())
    .toSet()
    .length;

void main() {
  setUpAll(() async {
    // วัดการตัดคำต้องใช้ฟอนต์จริง
    await loadAppFonts();
  });

  group('แถบล่าง', () {
    for (final (name, scaler) in _scalers) {
      testWidgets('จอ 320 ตัวอักษร$name ชื่อทุกช่องอยู่บรรทัดเดียว', (
        tester,
      ) async {
        await _pump(
          tester,
          LensNavBar(
            lenses: Lens.values,
            current: Lens.today,
            onSelect: (_) {},
            onAdd: () {},
          ),
          scaler: scaler,
        );

        expect(tester.takeException(), isNull);
        for (final lens in Lens.values) {
          final label = find.descendant(
            of: find.byType(LensNavBar),
            matching: find.text(lens.label),
          );
          expect(_lines(tester, label, lens.label), 1, reason: lens.name);
          expect(
            tester.renderObject<RenderParagraph>(label).didExceedMaxLines,
            isFalse,
            reason: lens.name,
          );
        }
      });
    }

    for (final dark in [false, true]) {
      testWidgets('ธีม${dark ? 'มืด' : 'สว่าง'} ปุ่ม + มุม 24 พื้นทึบ', (
        tester,
      ) async {
        await _pump(
          tester,
          LensNavBar(
            lenses: Lens.values,
            current: Lens.time,
            onSelect: (_) {},
            onAdd: () {},
          ),
          scaler: TextScaler.noScaling,
          width: 390,
          dark: dark,
        );
        final t = Theme.of(
          tester.element(find.byType(LensNavBar)),
        ).extension<AppTokens>()!;
        final fab = tester.widget<Container>(
          find
              .ancestor(
                of: find.byIcon(Icons.add_rounded),
                matching: find.byType(Container),
              )
              .first,
        );
        final decoration = fab.decoration! as BoxDecoration;

        expect(decoration.color, t.solid);
        expect(decoration.borderRadius, BorderRadius.circular(radiusFab));
        expect(
          tester.widget<Icon>(find.byIcon(Icons.add_rounded)).color,
          t.solidFg,
        );
      });
    }
  });

  group('ตัวเลือกของปุ่ม +', () {
    for (final (name, scaler) in _scalers.take(2)) {
      testWidgets('จอ 320 ตัวอักษร$name ชื่อและคำอธิบายอยู่บรรทัดเดียว', (
        tester,
      ) async {
        await _pump(
          tester,
          const AddChooserSheet(choices: AddChoice.values),
          scaler: scaler,
        );

        expect(tester.takeException(), isNull);
        for (final choice in AddChoice.values) {
          for (final text in [choice.title, choice.description]) {
            expect(_lines(tester, find.text(text), text), 1, reason: text);
          }
        }
      });
    }
  });
}
