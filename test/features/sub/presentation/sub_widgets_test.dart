import 'package:chronoshifts/app.dart';
import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/splash/presentation/pages/splash_page.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_card.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_form_sheet.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/app_widget_fixture.dart';

final _utc = DateTime.utc(2026, 8, 23);

/// "วันนี้" ที่ตรึงไว้ให้เทสต์การ์ด — ไม่อ่านนาฬิกาจริง เทสต์จะได้ไม่เปลี่ยนผล
/// ตามวันที่รัน
final _fixedToday = DateTime(2026, 8, 24);

Subscription _subscription({
  String id = 's1',
  String name = 'สตรีมมิ่งหนัง',
  SubCategory category = SubCategory.entertain,
  BillingCycle billingCycle = BillingCycle.monthly,
  double price = 419,
  DateTime? nextBillingDate,
}) => Subscription(
  id: id,
  name: name,
  category: category,
  billingCycle: billingCycle,
  price: price,
  nextBillingDate: nextBillingDate ?? DateTime(2026, 9),
  createdAt: _utc,
  updatedAt: _utc,
);

Future<void> pumpInApp(WidgetTester tester, Widget child) {
  return tester.pumpWidget(
    MaterialApp(
      theme: buildLightTheme(),
      locale: const Locale('th'),
      // ต้องมีชุดเดียวกับใน app.dart ไม่งั้น picker ของ Material จะขึ้นปุ่ม
      // ภาษาอังกฤษ ซึ่งไม่ใช่สิ่งที่ผู้ใช้เห็นจริง
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('th')],
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('th');
  });

  group('SubscriptionFormSheet', () {
    appTestWidgets('ชื่อยังว่าง กดบันทึกไม่ได้', (tester) async {
      var saved = 0;
      await pumpInApp(
        tester,
        SubscriptionFormSheet(onSave: (_) => saved++),
      );

      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(saved, 0);
    });

    appTestWidgets('พิมพ์ชื่อแล้วบันทึกได้ และค่าตั้งต้นครบตามต้นแบบ', (
      tester,
    ) async {
      SubscriptionDraft? draft;
      await pumpInApp(
        tester,
        SubscriptionFormSheet(onSave: (value) => draft = value),
      );

      await tester.enterText(find.byType(TextField).first, '  สตรีมมิ่งหนัง  ');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(draft?.name, 'สตรีมมิ่งหนัง');
      expect(draft?.category, SubCategory.entertain);
      expect(draft?.billingCycle, BillingCycle.monthly);
      expect(draft?.price, 0);
      final t = today();
      expect(draft?.nextBillingDate, DateTime(t.year, t.month, t.day + 30));
      expect(draft?.payment, '');
      expect(draft?.account, '');
      expect(draft?.autoRenew, isTrue);
      expect(draft?.note, '');
      expect(draft?.status, SubscriptionStatus.active);
    });

    appTestWidgets('เลือกหมวดหมู่อื่นแล้วค่าที่บันทึกเปลี่ยนตาม', (
      tester,
    ) async {
      SubscriptionDraft? draft;
      await pumpInApp(
        tester,
        SubscriptionFormSheet(onSave: (value) => draft = value),
      );

      await tester.enterText(find.byType(TextField).first, 'ฟังเพลง');
      await tester.pump();
      await tester.tap(find.text('เพลง'));
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(draft?.category, SubCategory.music);
    });

    appTestWidgets('เลือกรอบบิลอื่นแล้วค่าที่บันทึกเปลี่ยนตาม', (tester) async {
      SubscriptionDraft? draft;
      await pumpInApp(
        tester,
        SubscriptionFormSheet(onSave: (value) => draft = value),
      );

      await tester.enterText(find.byType(TextField).first, 'ที่จอดรถ');
      await tester.pump();
      await tester.ensureVisible(find.text('รายวัน'));
      await tester.tap(find.text('รายวัน'));
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(draft?.billingCycle, BillingCycle.daily);
    });

    appTestWidgets('พิมพ์ราคาแล้วค่าที่บันทึกเปลี่ยนตาม', (tester) async {
      SubscriptionDraft? draft;
      await pumpInApp(
        tester,
        SubscriptionFormSheet(onSave: (value) => draft = value),
      );

      await tester.enterText(find.byType(TextField).first, 'สตรีมมิ่งหนัง');
      await tester.enterText(find.byType(TextField).at(1), '250');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(draft?.price, 250);
    });

    appTestWidgets('ราคาติดลบพิมพ์ไม่ได้ แป้นรับแต่ตัวเลข', (tester) async {
      SubscriptionDraft? draft;
      await pumpInApp(
        tester,
        SubscriptionFormSheet(onSave: (value) => draft = value),
      );

      await tester.enterText(find.byType(TextField).first, 'สตรีมมิ่งหนัง');
      await tester.enterText(find.byType(TextField).at(1), '-15');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      // เครื่องหมายลบถูกกรองทิ้ง เหลือแต่ 15 — ชั้น domain กันซ้ำอีกชั้น
      expect(draft?.price, 15);
    });

    appTestWidgets('เปลี่ยนวันตัดเงินรอบถัดไปได้', (tester) async {
      SubscriptionDraft? draft;
      await pumpInApp(
        tester,
        SubscriptionFormSheet(onSave: (value) => draft = value),
      );
      await tester.enterText(find.byType(TextField).first, 'สตรีมมิ่งหนัง');
      await tester.pump();

      final t = today();
      final initial = DateTime(t.year, t.month, t.day + 30);
      final dateField = find.bySemanticsLabel(
        'เลือกวันที่ ปัจจุบันคือ ${thaiFullDate(initial)}',
      );
      await tester.ensureVisible(dateField);
      await tester.tap(dateField);
      await tester.pumpAndSettle();
      await tester.tap(find.text('1').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('ตกลง'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('บันทึก'));
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(draft?.nextBillingDate.day, 1);
    });

    appTestWidgets('สลับต่ออายุอัตโนมัติได้', (tester) async {
      SubscriptionDraft? draft;
      await pumpInApp(
        tester,
        SubscriptionFormSheet(onSave: (value) => draft = value),
      );

      await tester.enterText(find.byType(TextField).first, 'สตรีมมิ่งหนัง');
      await tester.pump();
      await tester.ensureVisible(find.byType(Switch));
      await tester.tap(find.byType(Switch));
      await tester.pump();
      await tester.ensureVisible(find.text('บันทึก'));
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(draft?.autoRenew, isFalse);
    });

    appTestWidgets('เปลี่ยนสถานะเป็นยกเลิกแล้วได้', (tester) async {
      SubscriptionDraft? draft;
      await pumpInApp(
        tester,
        SubscriptionFormSheet(onSave: (value) => draft = value),
      );

      await tester.enterText(find.byType(TextField).first, 'สตรีมมิ่งหนัง');
      await tester.pump();
      await tester.ensureVisible(find.text('ยกเลิกแล้ว'));
      await tester.tap(find.text('ยกเลิกแล้ว'));
      await tester.pump();
      await tester.ensureVisible(find.text('บันทึก'));
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(draft?.status, SubscriptionStatus.cancelled);
    });

    appTestWidgets('ไม่มีตัวเลือกสกุลเงินในฟอร์ม — v1 เก็บบาทอย่างเดียว', (
      tester,
    ) async {
      await pumpInApp(tester, SubscriptionFormSheet(onSave: (_) {}));

      expect(find.text('฿ บาท'), findsNothing);
      expect(find.byType(DropdownButton<String>), findsNothing);
    });

    appTestWidgets('ตอนแก้ไขมีปุ่มลบ ตอนสร้างใหม่ไม่มี', (tester) async {
      await pumpInApp(
        tester,
        SubscriptionFormSheet(
          subscription: _subscription(),
          onSave: (_) {},
        ),
      );
      expect(find.text('บันทึกการแก้ไข'), findsOneWidget);
      expect(find.bySemanticsLabel('ลบ'), findsNothing);

      await pumpInApp(
        tester,
        SubscriptionFormSheet(
          subscription: _subscription(),
          onSave: (_) {},
          onDelete: () {},
        ),
      );
      expect(find.bySemanticsLabel('ลบ'), findsOneWidget);
    });

    appTestWidgets(
      'แก้ไข: เติมค่าเดิมของบริการ ไม่ใช่ค่าตั้งต้นของบริการใหม่',
      (
        tester,
      ) async {
        await pumpInApp(
          tester,
          SubscriptionFormSheet(
            subscription: _subscription(
              name: 'ยิม Fitness',
              category: SubCategory.fitness,
              billingCycle: BillingCycle.yearly,
              price: 7900,
              nextBillingDate: DateTime(2026, 12, 25),
            ),
            onSave: (_) {},
          ),
        );

        expect(find.text('แก้ไข Subscription'), findsOneWidget);
        expect(find.text('ยิม Fitness'), findsOneWidget);
        expect(find.text('7900'), findsOneWidget);
        expect(find.text('25 ธ.ค. 2569'), findsOneWidget);
      },
    );
  });

  group('SubscriptionCard', () {
    appTestWidgets('แสดงตัวย่อชื่อ ชื่อ หมวดหมู่ · รอบบิล และราคาต่อรอบ', (
      tester,
    ) async {
      await pumpInApp(
        tester,
        SubscriptionCard(
          subscription: _subscription(),
          onTap: () {},
          onToggleAutoRenew: () {},
          today: _fixedToday,
        ),
      );

      expect(find.text('ส'), findsOneWidget, reason: 'ตัวย่อจากชื่อบริการ');
      expect(find.text('สตรีมมิ่งหนัง'), findsOneWidget);
      expect(find.text('บันเทิง · รายเดือน'), findsOneWidget);
      expect(find.text('฿419'), findsOneWidget);
      expect(find.text('/เดือน'), findsOneWidget);
    });

    appTestWidgets('แตะการ์ดแล้วเรียก onTap', (tester) async {
      var tapped = 0;
      await pumpInApp(
        tester,
        SubscriptionCard(
          subscription: _subscription(),
          onTap: () => tapped++,
          onToggleAutoRenew: () {},
          today: _fixedToday,
        ),
      );

      await tester.tap(find.text('สตรีมมิ่งหนัง'));

      expect(tapped, 1);
    });

    appTestWidgets('รายเดือน/รายปีแสดงวันตัดเงินคู่กับชิปนับวัน', (
      tester,
    ) async {
      await pumpInApp(
        tester,
        SubscriptionCard(
          subscription: _subscription(
            nextBillingDate: _fixedToday.add(const Duration(days: 3)),
          ),
          onTap: () {},
          onToggleAutoRenew: () {},
          today: _fixedToday,
        ),
      );

      final billingDay = thaiDay(_fixedToday.add(const Duration(days: 3)));
      expect(find.text(billingDay), findsOneWidget);
      expect(find.text('อีก 3 วัน'), findsOneWidget);
      expect(find.text('ตัดทุกวัน'), findsNothing);
    });

    appTestWidgets('บริการรายวันแสดง "ตัดทุกวัน" กับยอดประมาณต่อเดือน', (
      tester,
    ) async {
      await pumpInApp(
        tester,
        SubscriptionCard(
          subscription: _subscription(
            billingCycle: BillingCycle.daily,
            price: 40,
          ),
          onTap: () {},
          onToggleAutoRenew: () {},
          today: _fixedToday,
        ),
      );

      expect(find.text('ตัดทุกวัน'), findsOneWidget);
      expect(find.text('~฿1,200/เดือน'), findsOneWidget);
      expect(find.byType(BillingCountdownChip), findsNothing);
    });

    Color chipColorOf(WidgetTester tester) => tester
        .widget<Text>(
          find.descendant(
            of: find.byType(BillingCountdownChip),
            matching: find.byType(Text),
          ),
        )
        .style!
        .color!;

    appTestWidgets('ชิปนับวัน: เลยกำหนด/วันนี้/พรุ่งนี้เป็นสีวิกฤต (≤1 วัน)', (
      tester,
    ) async {
      final tokens = buildLightTheme().extension<AppTokens>()!;

      for (final offset in [-3, 0, 1]) {
        await pumpInApp(
          tester,
          SubscriptionCard(
            subscription: _subscription(
              nextBillingDate: _fixedToday.add(Duration(days: offset)),
            ),
            onTap: () {},
            onToggleAutoRenew: () {},
            today: _fixedToday,
          ),
        );

        expect(chipColorOf(tester), tokens.statusOverdueFg);
      }
    });

    appTestWidgets('ชิปนับวัน: 2–5 วันเป็นสีเตือน', (tester) async {
      final tokens = buildLightTheme().extension<AppTokens>()!;

      for (final offset in [2, 5]) {
        await pumpInApp(
          tester,
          SubscriptionCard(
            subscription: _subscription(
              nextBillingDate: _fixedToday.add(Duration(days: offset)),
            ),
            onTap: () {},
            onToggleAutoRenew: () {},
            today: _fixedToday,
          ),
        );

        expect(chipColorOf(tester), tokens.statusFutureFg);
      }
    });

    appTestWidgets('ชิปนับวัน: 6 วันขึ้นไปเป็นสีกลาง', (tester) async {
      final tokens = buildLightTheme().extension<AppTokens>()!;

      await pumpInApp(
        tester,
        SubscriptionCard(
          subscription: _subscription(
            nextBillingDate: _fixedToday.add(const Duration(days: 6)),
          ),
          onTap: () {},
          onToggleAutoRenew: () {},
          today: _fixedToday,
        ),
      );

      final color = chipColorOf(tester);
      expect(color, isNot(tokens.statusOverdueFg));
      expect(color, isNot(tokens.statusFutureFg));
      expect(color, tokens.ink2);
    });

    appTestWidgets(
      'แตะปุ่มสลับต่ออายุแล้วเรียก onToggleAutoRenew ไม่เปิดฟอร์ม',
      (
        tester,
      ) async {
        var toggled = 0;
        var opened = 0;
        await pumpInApp(
          tester,
          SubscriptionCard(
            subscription: _subscription(),
            onTap: () => opened++,
            onToggleAutoRenew: () => toggled++,
            today: _fixedToday,
          ),
        );

        expect(find.text('ต่ออัตโนมัติ'), findsOneWidget);

        await tester.tap(find.text('ต่ออัตโนมัติ'));

        expect(toggled, 1);
        expect(opened, 0, reason: 'ปุ่มสลับต้องกินคลิกไว้เอง');
      },
    );

    appTestWidgets('ปิดต่ออายุแล้วป้ายเปลี่ยนเป็นปิดต่ออายุ', (tester) async {
      await pumpInApp(
        tester,
        SubscriptionCard(
          subscription: _subscription().copyWith(autoRenew: false),
          onTap: () {},
          onToggleAutoRenew: () {},
          today: _fixedToday,
        ),
      );

      expect(find.text('ปิดต่ออายุ'), findsOneWidget);
      expect(find.text('ต่ออัตโนมัติ'), findsNothing);
    });

    appTestWidgets(
      'ยกเลิกแล้วขึ้นป้ายและหรี่การ์ด แต่ปุ่มสลับต่ออายุยังกดได้',
      (
        tester,
      ) async {
        var toggled = 0;
        await pumpInApp(
          tester,
          SubscriptionCard(
            subscription: _subscription().copyWith(
              status: SubscriptionStatus.cancelled,
            ),
            onTap: () {},
            onToggleAutoRenew: () => toggled++,
            today: _fixedToday,
          ),
        );

        expect(find.text('ยกเลิกแล้ว'), findsOneWidget);
        expect(find.byType(BillingCountdownChip), findsNothing);

        final opacity = tester.widget<Opacity>(find.byType(Opacity));
        expect(opacity.opacity, 0.66);

        await tester.tap(find.text('ต่ออัตโนมัติ'));
        expect(toggled, 1);
      },
    );
  });

  group('โฟลว์จริงทั้งเส้น', () {
    setUp(() async {
      await getIt.reset();
      configureDependencies(database: AppDatabase(NativeDatabase.memory()));
    });

    Future<void> pumpToSub(WidgetTester tester) async {
      await tester.pumpWidget(const ChronoShiftApp());
      await tester.pump(SplashPage.total + const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Lens.sub.label));
      await tester.pumpAndSettle();
    }

    appTestWidgets('ยังไม่มีบริการเลย ขึ้น empty state', (tester) async {
      await pumpToSub(tester);

      expect(find.text('ยังไม่มี Subscription'), findsOneWidget);
    });

    appTestWidgets('เพิ่มบริการจากปุ่ม + แล้วโผล่เป็นการ์ดทันที', (
      tester,
    ) async {
      await pumpToSub(tester);

      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'สตรีมมิ่งหนัง');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pumpAndSettle();

      expect(find.text('ยังไม่มี Subscription'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(SubscriptionCard),
          matching: find.text('สตรีมมิ่งหนัง'),
        ),
        findsOneWidget,
      );
      expect(find.text('บันเทิง · รายเดือน'), findsOneWidget);
    });

    appTestWidgets('แตะการ์ดแล้วแก้ชื่อ รายการเปลี่ยนตามทันที', (tester) async {
      await pumpToSub(tester);
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'ชื่อเก่า');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(SubscriptionCard),
          matching: find.text('ชื่อเก่า'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'ชื่อใหม่');
      await tester.pump();
      await tester.tap(find.text('บันทึกการแก้ไข'));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(SubscriptionCard),
          matching: find.text('ชื่อใหม่'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(SubscriptionCard),
          matching: find.text('ชื่อเก่า'),
        ),
        findsNothing,
      );
    });

    appTestWidgets('แตะการ์ดแล้วลบ กลับไป empty state', (tester) async {
      await pumpToSub(tester);
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'ลบฉัน');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(SubscriptionCard),
          matching: find.text('ลบฉัน'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('ลบ'));
      await tester.pumpAndSettle();

      expect(find.text('ยังไม่มี Subscription'), findsOneWidget);
    });

    appTestWidgets('แยกเป็นสองกลุ่มพร้อมตัวนับ กลุ่มยกเลิกแล้วหรี่และมีป้าย', (
      tester,
    ) async {
      await pumpToSub(tester);

      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'ใช้งานอยู่');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'เลิกใช้แล้ว');
      await tester.pump();
      await tester.ensureVisible(find.text('ยกเลิกแล้ว'));
      await tester.tap(find.text('ยกเลิกแล้ว'));
      await tester.pump();
      await tester.ensureVisible(find.text('บันทึก'));
      await tester.tap(find.text('บันทึก'));
      await tester.pumpAndSettle();

      expect(find.text('กำลังใช้งาน'), findsOneWidget);
      // หัวข้อกลุ่ม + ป้ายบนการ์ดที่ถูกยกเลิก ใช้ข้อความเดียวกันตาม glossary
      expect(find.text('ยกเลิกแล้ว'), findsNWidgets(2));

      final activeHeaderRow = find
          .ancestor(of: find.text('กำลังใช้งาน'), matching: find.byType(Row))
          .first;
      expect(
        find.descendant(of: activeHeaderRow, matching: find.text('1')),
        findsOneWidget,
        reason: 'ตัวนับจำนวนของกลุ่มกำลังใช้งาน',
      );

      final cancelledCard = tester.widget<Opacity>(find.byType(Opacity));
      expect(cancelledCard.opacity, 0.66);
    });

    appTestWidgets('กดปุ่มสลับต่ออายุจากการ์ดได้เลยโดยไม่ต้องเปิดฟอร์ม', (
      tester,
    ) async {
      await pumpToSub(tester);
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'สตรีมมิ่งหนัง');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pumpAndSettle();

      expect(find.text('ต่ออัตโนมัติ'), findsOneWidget);

      await tester.tap(find.text('ต่ออัตโนมัติ'));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();

      expect(find.text('ปิดต่ออายุ'), findsOneWidget);
      expect(
        find.byType(TextField),
        findsNothing,
        reason: 'ต้องไม่เผลอเปิดฟอร์มขึ้นมา',
      );
    });
  });
}
