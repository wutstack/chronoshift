import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/settings_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  ThemeData? theme,
  double textScale = 1,
}) => tester.pumpWidget(
  MaterialApp(
    theme: theme ?? buildLightTheme(),
    builder: (context, app) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: app!,
    ),
    home: Scaffold(body: child),
  ),
);

void main() {
  group('SettingsRow', () {
    testWidgets('แถวที่แตะได้มีลูกศร และแตะแล้วเรียก onTap', (tester) async {
      var tapped = 0;
      await _pump(
        tester,
        SettingsRow(
          icon: Icons.ios_share_rounded,
          label: 'ส่งออกข้อมูล',
          onTap: () => tapped++,
        ),
      );

      expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('ส่งออกข้อมูล'));
      await tester.pump();

      expect(tapped, 1);
    });

    testWidgets('ระหว่างทำงานมีวงหมุน แตะไม่ได้ และอ่านชื่อเดิม', (
      tester,
    ) async {
      await _pump(
        tester,
        const SettingsRow(
          icon: Icons.ios_share_rounded,
          label: 'กำลังส่งออกข้อมูล…',
          semanticLabel: 'ส่งออกข้อมูล',
          busy: true,
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);

      expect(find.bySemanticsLabel('ส่งออกข้อมูล'), findsOneWidget);
      expect(tester.widget<InkWell>(find.byType(InkWell)).onTap, isNull);
    });

    testWidgets('แถวเฉย ๆ ไม่มีลูกศร และสวิตช์ท้ายแถวยังกดได้เอง', (
      tester,
    ) async {
      var value = false;
      await _pump(
        tester,
        StatefulBuilder(
          builder: (context, setState) => SettingsRow(
            icon: Icons.subscriptions_outlined,
            label: 'ซ่อนแท็บ',
            trailing: Switch(
              value: value,
              onChanged: (next) => setState(() => value = next),
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);

      await tester.tap(find.byType(Switch));
      await tester.pump();

      expect(value, isTrue);
    });

    group('แถวสวิตช์', () {
      Widget toggleRow(ValueNotifier<bool> value) => ValueListenableBuilder(
        valueListenable: value,
        builder: (context, on, _) => SettingsRow.toggle(
          icon: Icons.subscriptions_outlined,
          label: 'ซ่อนแท็บ Subscription',
          subtitle: 'ซ่อนปุ่ม Sub ในแถบล่าง',
          value: on,
          onChanged: (next) => value.value = next,
        ),
      );

      testWidgets('แตะที่ชื่อแถวก็สลับ ไม่ต้องเล็งที่สวิตช์', (tester) async {
        final value = ValueNotifier(false);
        addTearDown(value.dispose);
        await _pump(tester, toggleRow(value));

        await tester.tap(find.text('ซ่อนแท็บ Subscription'));
        await tester.pump();
        expect(value.value, isTrue);

        await tester.tap(find.text('ซ่อนปุ่ม Sub ในแถบล่าง'));
        await tester.pump();
        expect(value.value, isFalse);
      });

      testWidgets('แตะที่ตัวสวิตช์สลับครั้งเดียว ไม่ซ้อนกับการแตะแถว', (
        tester,
      ) async {
        final value = ValueNotifier(false);
        addTearDown(value.dispose);
        await _pump(tester, toggleRow(value));

        await tester.tap(find.byType(Switch));
        await tester.pump();

        expect(value.value, isTrue);
        expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
      });

      testWidgets('screen reader ได้ยินเป็นสวิตช์ตัวเดียวที่มีชื่อและสถานะ', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        final value = ValueNotifier(false);
        addTearDown(value.dispose);
        await _pump(tester, toggleRow(value));

        final row = find.bySemanticsLabel(RegExp('ซ่อนแท็บ Subscription'));
        expect(row, findsOneWidget);
        expect(
          tester.getSemantics(row),
          isSemantics(
            hasToggledState: true,
            isToggled: false,
            hasTapAction: true,
          ),
        );

        // สั่งแตะจาก screen reader แล้วสลับครั้งเดียว
        tester.binding.renderViews.first.owner!.semanticsOwner!.performAction(
          tester.getSemantics(row).id,
          SemanticsAction.tap,
        );
        await tester.pump();
        expect(value.value, isTrue);
        expect(
          tester.getSemantics(row),
          isSemantics(hasToggledState: true, isToggled: true),
        );
        handle.dispose();
      });
    });

    for (final (name, theme) in [
      ('สว่าง', buildLightTheme()),
      ('มืด', buildDarkTheme()),
    ]) {
      testWidgets('แถวอันตรายธีม$name ไอคอนไม่กลืนกับพื้น', (tester) async {
        // errorContainer ไม่ได้ตั้งในธีม จึงตกเป็นสีเดียวกับ error เคยทำให้
        // ไอคอนออกจากระบบเป็นสีแดงบนสีแดงจนมองไม่เห็น
        await _pump(
          tester,
          SettingsRow(
            icon: Icons.logout_rounded,
            label: 'ออกจากระบบ',
            danger: true,
            onTap: () {},
          ),
          theme: theme,
        );

        final icon = tester.widget<Icon>(find.byIcon(Icons.logout_rounded));
        final tile = tester.widget<Container>(
          find
              .ancestor(
                of: find.byIcon(Icons.logout_rounded),
                matching: find.byType(Container),
              )
              .first,
        );

        expect((tile.decoration! as BoxDecoration).color, isNot(icon.color));
      });
    }

    testWidgets('กว้าง 320 ตัวอักษร 1.3 เท่า ข้อความยาวไม่ล้น', (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);

      await _pump(
        tester,
        SettingsRow(
          icon: Icons.file_download_outlined,
          label: 'ชื่อแถวที่ยาวมาก' * 4,
          subtitle: 'คำอธิบายที่ยาวมาก' * 6,
          onTap: () {},
        ),
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
    });
  });

  group('SheetStatusMessage', () {
    testWidgets('ข้อผิดพลาดมีไอคอนเตือน ไม่สื่อด้วยสีอย่างเดียว', (
      tester,
    ) async {
      await _pump(
        tester,
        const SheetStatusMessage('ส่งออกไม่สำเร็จ', isError: true),
      );

      expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
      expect(find.byIcon(Icons.info_outline_rounded), findsNothing);
    });

    testWidgets('ข้อความทั่วไปใช้ไอคอนข้อมูล', (tester) async {
      await _pump(tester, const SheetStatusMessage('ส่งออกแล้ว'));

      expect(find.byIcon(Icons.info_outline_rounded), findsOneWidget);
      expect(find.text('ส่งออกแล้ว'), findsOneWidget);
    });
  });

  group('SheetCloseBar', () {
    testWidgets('เป้าแตะอย่างน้อย 48 และกดแล้วปิด sheet', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildLightTheme(),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showAppSheet<void>(
                  context: context,
                  builder: (_) => const SheetCloseBar(label: 'เสร็จสิ้น'),
                ),
                child: const Text('เปิด'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('เปิด'));
      await tester.pumpAndSettle();

      expect(
        tester.getSize(find.byType(OutlinedButton)).height,
        greaterThanOrEqualTo(48),
      );

      await tester.tap(find.text('เสร็จสิ้น'));
      await tester.pumpAndSettle();

      expect(find.text('เสร็จสิ้น'), findsNothing);
    });
  });

  group('ธีมของกล่องยืนยัน', () {
    testWidgets('ชื่อกล่องใช้ขนาดจากธีมของแอป', (tester) async {
      final theme = buildLightTheme();
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const AlertDialog(title: Text('ลบงานนี้?')),
        ),
      );

      final style = DefaultTextStyle.of(
        tester.element(find.text('ลบงานนี้?')),
      ).style;
      expect(style.fontSize, theme.textTheme.titleMedium!.fontSize);
    });
  });
}
