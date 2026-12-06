import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/service_icon.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/service_icon_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// เปิดตัวเลือกใน sheet จริง แล้วเก็บผลที่ปิดกลับมา
Future<List<ServiceIconChoice?>> _open(
  WidgetTester tester, {
  String name = 'Netflix',
  SubCategory category = SubCategory.entertain,
  String? selected,
  Size size = const Size(390, 2400),
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  final results = <ServiceIconChoice?>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: buildDarkTheme(),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async => results.add(
              await showServiceIconPicker(
                context,
                name: name,
                category: category,
                selected: selected,
              ),
            ),
            child: const Text('เปิด'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('เปิด'));
  await tester.pumpAndSettle();
  return results;
}

/// ตัวเลือกที่ screen reader เห็นว่าเลือกอยู่
List<String> _selectedOptions(WidgetTester tester) => [
  for (final name in [
    ServiceIconPicker.letterLabel,
    for (final icon in serviceIconCatalog) icon.name,
  ])
    if (find.bySemanticsLabel(name).evaluate().isNotEmpty &&
        isSemantics(
          isSelected: true,
        ).matches(tester.getSemantics(find.bySemanticsLabel(name)), {}))
      name,
];

void main() {
  testWidgets('ตัวอักษรอยู่บนสุด แล้วกลุ่มห้ากลุ่มตามลำดับในภาพ', (
    tester,
  ) async {
    await _open(tester);

    final titles = [
      'ไม่มีในรายการ',
      for (final group in ServiceIconGroup.values) group.label,
    ];
    final tops = [
      for (final title in titles) tester.getTopLeft(find.text(title)).dy,
    ];
    expect(tops, orderedEquals([...tops]..sort()));
    expect(
      tester.getTopLeft(find.text(ServiceIconPicker.letterText)).dy,
      lessThan(tester.getTopLeft(find.text('ดูหนัง / ซีรีส์')).dy),
    );
    for (final icon in serviceIconCatalog) {
      expect(find.text(icon.name), findsOneWidget, reason: icon.key);
    }
  });

  testWidgets('หัวกลุ่มเป็น heading', (tester) async {
    final semantics = tester.ensureSemantics();
    await _open(tester);

    for (final title in [
      'ไม่มีในรายการ',
      for (final group in ServiceIconGroup.values) group.label,
    ]) {
      expect(
        tester.getSemantics(find.text(title)),
        isSemantics(isHeader: true, label: title),
      );
    }
    semantics.dispose();
  });

  testWidgets('ตัวที่เลือกอยู่มีวง เครื่องหมายถูก และปุ่มบอกชื่อ', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _open(tester, selected: 'netflix');

    expect(_selectedOptions(tester), ['Netflix']);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(find.text('ใช้ไอคอน Netflix'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('ยังไม่มีไอคอน ตัวอักษรถูกเลือกอยู่และปุ่มเป็น "ใช้ตัวอักษร"', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _open(tester);

    expect(_selectedOptions(tester), [ServiceIconPicker.letterLabel]);
    expect(find.text('ใช้ตัวอักษร'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('key ที่แอปไม่รู้จักแสดงเป็นตัวอักษร จึงนับว่าเลือกตัวอักษร', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _open(tester, selected: 'from_newer_app');

    expect(_selectedOptions(tester), [ServiceIconPicker.letterLabel]);
    semantics.dispose();
  });

  testWidgets('แตะตัวอื่นแล้วปุ่มเปลี่ยนตาม ยืนยันแล้วได้ key นั้น', (
    tester,
  ) async {
    final results = await _open(tester, selected: 'netflix');

    await tester.tap(find.text('Spotify'));
    await tester.pump();
    expect(find.text('ใช้ไอคอน Spotify'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);

    await tester.tap(find.text('ใช้ไอคอน Spotify'));
    await tester.pumpAndSettle();

    expect(results, [(icon: 'spotify')]);
  });

  testWidgets('เลือกตัวอักษรแล้วยืนยัน ได้ไอคอนเป็น null', (tester) async {
    final results = await _open(tester, selected: 'netflix');

    await tester.tap(find.text(ServiceIconPicker.letterText));
    await tester.pump();
    await tester.tap(find.text('ใช้ตัวอักษร'));
    await tester.pumpAndSettle();

    expect(results, [(icon: null)]);
  });

  testWidgets('ตัวเลือกตัวอักษรวาดตัวแรกของชื่อที่กำลังพิมพ์', (tester) async {
    await _open(tester, name: 'ยิมใกล้บ้าน', category: SubCategory.fitness);

    expect(find.text('ยิ'), findsOneWidget);
  });

  testWidgets('ปิดโดยไม่ยืนยันได้ null ค่าเดิมไม่เปลี่ยน', (tester) async {
    final results = await _open(tester, selected: 'netflix');

    await tester.tap(find.text('Spotify'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('ปิด'));
    await tester.pumpAndSettle();

    expect(results, [null]);
  });

  group('ค้นหา', () {
    testWidgets('เหลือเฉพาะบริการที่ตรงและกลุ่มของมัน ตัวอักษรยังอยู่', (
      tester,
    ) async {
      await _open(tester);

      await tester.enterText(find.byType(TextField), 'spot');
      await tester.pump();

      expect(find.text('Spotify'), findsOneWidget);
      expect(find.text('Netflix'), findsNothing);
      expect(find.text('เพลง'), findsOneWidget);
      expect(find.text('ดูหนัง / ซีรีส์'), findsNothing);
      expect(find.text(ServiceIconPicker.letterText), findsOneWidget);
    });

    testWidgets('ใช้กติกาเดียวกับการจับคู่ชื่อ รวมชื่อไทย', (tester) async {
      await _open(tester);

      await tester.enterText(find.byType(TextField), 'เน็ตฟ');
      await tester.pump();

      expect(find.text('Netflix'), findsOneWidget);
      expect(find.text('Spotify'), findsNothing);
    });

    testWidgets('ตัวที่เลือกไว้ถูกกรองออกจากจอ ยังยืนยันได้ค่าเดิม', (
      tester,
    ) async {
      final results = await _open(tester, selected: 'netflix');

      await tester.enterText(find.byType(TextField), 'spot');
      await tester.pump();
      expect(find.text('ใช้ไอคอน Netflix'), findsOneWidget);
      await tester.tap(find.text('ใช้ไอคอน Netflix'));
      await tester.pumpAndSettle();

      expect(results, [(icon: 'netflix')]);
    });

    testWidgets('ไม่เจอบอกว่าไม่พบและให้ใช้ตัวอักษร', (tester) async {
      final semantics = tester.ensureSemantics();
      await _open(tester);

      await tester.enterText(find.byType(TextField), 'ยิมใกล้บ้าน');
      await tester.pump();

      final message = find.text(
        'ไม่พบบริการที่ตรงกับ “ยิมใกล้บ้าน” ใช้ตัวอักษรด้านบนแทนได้',
      );
      expect(message, findsOneWidget);
      expect(tester.getSemantics(message), isSemantics(isLiveRegion: true));
      for (final group in ServiceIconGroup.values) {
        expect(find.text(group.label), findsNothing);
      }
      semantics.dispose();
    });

    testWidgets('รายการสั้นลงแล้ว sheet ไม่หดตาม ไม่กระตุกระหว่างพิมพ์', (
      tester,
    ) async {
      await _open(tester, size: const Size(390, 844));
      final before = tester.getRect(find.byType(SheetShell));

      for (final query in ['i', 'icl', 'ไม่มีแน่นอน']) {
        await tester.enterText(find.byType(TextField), query);
        await tester.pump();
        expect(tester.getRect(find.byType(SheetShell)), before, reason: query);
      }
    });

    testWidgets('ปุ่มล้างคำค้นแล้วกลับมาครบ', (tester) async {
      await _open(tester);

      await tester.enterText(find.byType(TextField), 'spot');
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('ล้างคำค้น'));
      await tester.pump();

      for (final icon in serviceIconCatalog) {
        expect(find.text(icon.name), findsOneWidget, reason: icon.key);
      }
    });
  });

  group('จำนวนคอลัมน์', () {
    /// ทุกคำของชื่ออยู่บรรทัดเดียว ขึ้นบรรทัดใหม่ได้แค่ตรงช่องว่าง
    void expectWordsWhole(WidgetTester tester, String name) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(name));
      var at = 0;
      for (final word in name.split(RegExp(r'\s'))) {
        final lines = paragraph
            .getBoxesForSelection(
              TextSelection(baseOffset: at, extentOffset: at + word.length),
            )
            .map((box) => box.top.round())
            .toSet();
        expect(lines, hasLength(1), reason: '"$word" ใน "$name"');
        at += word.length + 1;
      }
    }

    for (final (width, scale) in [(390.0, 1.0), (320.0, 1.0), (320.0, 1.3)]) {
      testWidgets('กว้าง $width ตัวอักษร $scale ไม่หักคำกลางคำ', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _open(tester, size: Size(width, 3000));

        expect(tester.takeException(), isNull);
        for (final name in [
          ServiceIconPicker.letterText,
          for (final icon in serviceIconCatalog) icon.name,
        ]) {
          expectWordsWhole(tester, name);
        }
      });
    }

    testWidgets('ตัวที่เลือกเป็นตัวหนาแล้วคำยังไม่หัก', (tester) async {
      await _open(
        tester,
        selected: 'playstation_plus',
        size: const Size(320, 3000),
      );

      expectWordsWhole(tester, 'PlayStation Plus');
    });
  });
}
