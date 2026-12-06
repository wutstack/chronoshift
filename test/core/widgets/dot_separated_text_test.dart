import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/widgets/dot_separated_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<String> render(WidgetTester tester, double width) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(),
        home: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: const DotSeparatedText([
              'คลาวด์/จัดเก็บ',
              'รายเดือน',
              'ต่ออัตโนมัติ',
            ], style: TextStyle(fontFamily: 'Anuphan', fontSize: 12)),
          ),
        ),
      ),
    );
    return tester.widget<Text>(find.byType(Text)).data!;
  }

  testWidgets('พอบรรทัดเดียวคั่นด้วย " · " บรรทัดเดียว', (tester) async {
    expect(
      await render(tester, 400),
      'คลาวด์/จัดเก็บ · รายเดือน · ต่ออัตโนมัติ',
    );
  });

  testWidgets('ไม่พอขึ้นบรรทัดใหม่ตรงตัวคั่น ไม่หักกลางคำ', (tester) async {
    final text = await render(tester, 140);

    expect(text, 'คลาวด์/จัดเก็บ · รายเดือน ·\nต่ออัตโนมัติ');
  });

  testWidgets('แคบมากเหลือก้อนละบรรทัด', (tester) async {
    final text = await render(tester, 60);

    expect(text, 'คลาวด์/จัดเก็บ ·\nรายเดือน ·\nต่ออัตโนมัติ');
  });
}
