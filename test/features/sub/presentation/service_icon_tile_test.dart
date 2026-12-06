import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/service_icon.dart';
import 'package:chronoshifts/features/sub/presentation/sub_category_style.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/service_icon_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final _utc = DateTime.utc(2026, 12, 6);

Subscription _subscription({
  String name = 'สตรีมมิ่ง',
  SubCategory category = SubCategory.music,
  String? icon,
  SubscriptionStatus status = SubscriptionStatus.active,
}) => Subscription(
  id: 's1',
  name: name,
  category: category,
  billingCycle: BillingCycle.monthly,
  price: 100,
  nextBillingDate: DateTime(2026, 12, 20),
  createdAt: _utc,
  updatedAt: _utc,
  icon: icon,
  status: status,
);

Future<void> _pump(
  WidgetTester tester,
  Widget tile, {
  ThemeData? theme,
  TextScaler scaler = TextScaler.noScaling,
}) => tester.pumpWidget(
  MaterialApp(
    theme: theme ?? buildLightTheme(),
    // เปลี่ยนธีมระหว่างเทสต์แล้วให้มีผลทันที ไม่ไล่เฉดข้ามเฟรม
    themeAnimationDuration: Duration.zero,
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: scaler),
        child: Scaffold(body: Center(child: tile)),
      ),
    ),
  ),
);

BoxDecoration _box(WidgetTester tester) =>
    tester
            .widget<Container>(
              find
                  .descendant(
                    of: find.byType(ServiceIconTile),
                    matching: find.byType(Container),
                  )
                  .first,
            )
            .decoration!
        as BoxDecoration;

Color _letterColor(WidgetTester tester, String letter) =>
    tester.widget<Text>(find.text(letter)).style!.color!;

void main() {
  final light = buildLightTheme().extension<AppTokens>()!;
  final dark = buildDarkTheme().extension<AppTokens>()!;

  group('ServiceIconTile', () {
    testWidgets('key ที่รู้จัก: ตัวอักษรของบริการบนสีแบรนด์', (tester) async {
      await _pump(
        tester,
        ServiceIconTile.of(
          _subscription(name: 'หนัง', icon: 'netflix'),
          size: ServiceIconTile.card,
        ),
      );

      expect(find.text('N'), findsOneWidget);
      expect(find.text('ห'), findsNothing, reason: 'ไม่ใช้ตัวแรกของชื่อแล้ว');
      expect(_box(tester).color, const Color(0xFFE50914));
      expect(_letterColor(tester, 'N'), const Color(0xFFFFFFFF));
    });

    testWidgets('ไม่มีไอคอน: ตัวอักษรตัวแรกของชื่อบนสีทึบของหมวด', (
      tester,
    ) async {
      await _pump(
        tester,
        ServiceIconTile.of(
          _subscription(name: 'spotify family'),
          size: ServiceIconTile.card,
        ),
      );

      final fill = categoryColorOf(SubCategory.music).hex;
      expect(find.text('S'), findsOneWidget);
      expect(_box(tester).color, fill);
      expect(_letterColor(tester, 'S'), light.inkOnFill(fill));
    });

    testWidgets('key ที่แอปรุ่นนี้ไม่รู้จักแสดงเป็นตัวอักษรแบบไม่ล้ม', (
      tester,
    ) async {
      await _pump(
        tester,
        ServiceIconTile.of(
          _subscription(name: 'บริการใหม่', icon: 'from_newer_app'),
          size: ServiceIconTile.card,
        ),
      );

      expect(find.text('บ'), findsOneWidget);
      expect(_box(tester).color, categoryColorOf(SubCategory.music).hex);
    });

    testWidgets('ยกเลิกแล้วเป็นแบบหรี่ ทั้งไอคอนแบรนด์และตัวอักษร', (
      tester,
    ) async {
      for (final icon in ['netflix', null]) {
        await _pump(
          tester,
          ServiceIconTile.of(
            _subscription(
              name: 'Netflix',
              icon: icon,
              status: SubscriptionStatus.cancelled,
            ),
            size: ServiceIconTile.card,
          ),
        );

        expect(_box(tester).color, light.sunk, reason: '$icon');
        expect(_letterColor(tester, 'N'), light.ink2, reason: '$icon');
        expect(_box(tester).border, isNull, reason: 'แบบหรี่ไม่มีขอบ');
      }
    });

    testWidgets('ไอคอนเล็กใช้ตัวอักษรที่ผ่าน 4.5:1 ไอคอนใหญ่ใช้สีของ catalog', (
      tester,
    ) async {
      // ขาวบนแดงของ YouTube ได้ 4.0:1 ผ่านแค่เกณฑ์ตัวอักษรใหญ่
      const youtube = Color(0xFFFF0000);
      for (final (size, expected) in [
        (ServiceIconTile.small, light.inkOnFill(youtube)),
        (ServiceIconTile.card, const Color(0xFFFFFFFF)),
        (ServiceIconTile.large, const Color(0xFFFFFFFF)),
      ]) {
        await _pump(
          tester,
          ServiceIconTile(
            name: 'YouTube',
            category: SubCategory.entertain,
            icon: 'youtube_premium',
            size: size,
          ),
        );

        expect(_letterColor(tester, 'Y'), expected, reason: '$size');
      }
      expect(
        contrastRatio(light.inkOnFill(youtube), youtube),
        greaterThanOrEqualTo(minTextContrast),
      );
    });

    testWidgets('ตัวอักษรของไอคอนเล็กต่ำกว่าเกณฑ์ตัวอักษรใหญ่ ไอคอนอื่นถึง', (
      tester,
    ) async {
      double fontSize(double size) =>
          tester.widget<Text>(find.text('N')).style!.fontSize!;

      for (final size in [
        ServiceIconTile.compact,
        ServiceIconTile.card,
        ServiceIconTile.option,
        ServiceIconTile.large,
      ]) {
        await _pump(
          tester,
          ServiceIconTile(
            name: 'Netflix',
            category: SubCategory.entertain,
            icon: 'netflix',
            size: size,
          ),
        );
        expect(
          fontSize(size),
          greaterThanOrEqualTo(minLargeBoldTextSize),
          reason: '$size',
        );
      }
      await _pump(
        tester,
        const ServiceIconTile(
          name: 'Netflix',
          category: SubCategory.entertain,
          icon: 'netflix',
          size: ServiceIconTile.small,
        ),
      );
      expect(fontSize(ServiceIconTile.small), lessThan(minLargeBoldTextSize));
    });

    testWidgets('พื้นขาวของ Notion มีขอบบนการ์ดขาว ธีมมืดไม่ต้องมี', (
      tester,
    ) async {
      for (final (theme, tokens, edged) in [
        (buildLightTheme(), light, true),
        (buildDarkTheme(), dark, false),
      ]) {
        for (final key in ['notion', 'capcut_pro']) {
          await _pump(
            tester,
            ServiceIconTile(
              name: key,
              category: SubCategory.work,
              icon: key,
              size: ServiceIconTile.card,
            ),
            theme: theme,
          );

          final border = _box(tester).border as Border?;
          expect(border != null, edged, reason: '$key ${tokens.dark}');
          if (edged) expect(border!.top.color, tokens.line);
        }
      }
    });

    testWidgets('สีแบรนด์อื่นและสีหมวดไม่มีขอบ', (tester) async {
      for (final icon in serviceIconCatalog) {
        if (icon.key == 'notion' || icon.key == 'capcut_pro') continue;
        await _pump(
          tester,
          ServiceIconTile(
            name: icon.name,
            category: icon.category,
            icon: icon.key,
            size: ServiceIconTile.card,
          ),
        );
        expect(_box(tester).border, isNull, reason: icon.key);
      }
      for (final category in SubCategory.values) {
        await _pump(
          tester,
          ServiceIconTile(
            name: 'ก',
            category: category,
            icon: null,
            size: ServiceIconTile.card,
          ),
        );
        expect(_box(tester).border, isNull, reason: category.name);
      }
    });

    testWidgets('ไม่อยู่ใน semantics ชื่อบริการอยู่ข้าง ๆ แล้ว', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pump(
        tester,
        ServiceIconTile.of(
          _subscription(name: 'Netflix', icon: 'netflix'),
          size: ServiceIconTile.card,
        ),
      );

      expect(find.bySemanticsLabel('N'), findsNothing);
      semantics.dispose();
    });

    testWidgets('ชื่อยังว่างระหว่างพิมพ์ใช้ไอคอนของ Sub แทนตัวอักษร', (
      tester,
    ) async {
      for (final name in ['', '   ']) {
        await _pump(
          tester,
          ServiceIconTile(
            name: name,
            category: SubCategory.entertain,
            icon: null,
            size: ServiceIconTile.large,
          ),
        );

        expect(find.byIcon(Lens.sub.icon), findsOneWidget, reason: '"$name"');
        expect(find.byType(Text), findsNothing);
      }
    });

    testWidgets('ช่องว่างหน้าชื่อไม่ทำให้ตัวอักษรหาย', (tester) async {
      await _pump(
        tester,
        const ServiceIconTile(
          name: '  ยิม',
          category: SubCategory.fitness,
          icon: null,
          size: ServiceIconTile.card,
        ),
      );

      // ตัวแรกที่ตาเห็นของ "ยิม" คือ "ยิ" พยัญชนะกับสระบนเป็นตัวเดียวกัน
      expect(find.text('ยิ'), findsOneWidget);
    });

    testWidgets('ตัวอักษรขยายตามเครื่องแล้วกล่องยังเท่าเดิม ไม่ล้น', (
      tester,
    ) async {
      await _pump(
        tester,
        const ServiceIconTile(
          name: 'Netflix',
          category: SubCategory.entertain,
          icon: 'microsoft_365',
          size: ServiceIconTile.small,
        ),
        scaler: const TextScaler.linear(2),
      );

      expect(
        tester.getSize(find.byType(ServiceIconTile)),
        const Size.square(ServiceIconTile.small),
      );
      expect(tester.takeException(), isNull);
    });

    test('มุมโค้งตามขนาดในภาพ', () {
      expect(ServiceIconTile.radiusOf(28), closeTo(9, 0.1));
      expect(ServiceIconTile.radiusOf(44), closeTo(14, 0.1));
      expect(ServiceIconTile.radiusOf(64), closeTo(20.5, 0.1));
    });
  });

  group('serviceIconLabel', () {
    test('ชื่อบริการใน catalog หรือ "ตัวอักษร"', () {
      expect(serviceIconLabel('netflix'), 'Netflix');
      expect(serviceIconLabel(null), 'ตัวอักษร');
      expect(serviceIconLabel('from_newer_app'), 'ตัวอักษร');
    });
  });
}
