import 'package:chronoshifts/app.dart';
import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/dashed_border.dart';
import 'package:chronoshifts/features/shell/widgets/lens_nav_bar.dart';
import 'package:chronoshifts/features/splash/presentation/pages/splash_page.dart';
import 'package:chronoshifts/features/sub/domain/billing_schedule.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/repositories/subscription_repository.dart';
import 'package:chronoshifts/features/sub/domain/subscription_summary.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/service_icon_tile.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_card.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_form_sheet.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_summary_card.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/app_widget_fixture.dart';
import '../../../helpers/date_picker_helpers.dart';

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
  bool autoRenew = true,
}) => Subscription(
  id: id,
  name: name,
  category: category,
  billingCycle: billingCycle,
  price: price,
  nextBillingDate: nextBillingDate ?? DateTime(2026, 9),
  autoRenew: autoRenew,
  createdAt: _utc,
  updatedAt: _utc,
);

/// ปุ่ม + ของแถบล่าง จอว่างมีปุ่มเพิ่มอีกปุ่มที่ใช้ไอคอนเดียวกัน
Finder _addButton() => find.descendant(
  of: find.byType(LensNavBar),
  matching: find.byIcon(Icons.add_rounded),
);

/// ยอดสรุปที่ตัวเลขยาว สำหรับเทสต์จอแคบ
const _longSummary = SubscriptionSummary(
  chargedThisMonth: 1299900,
  chargedItemCount: 12,
  averageDaily: 12999,
  averageMonthly: 129990,
  averageYearly: 1299900,
  yearlyTotal: 7604415,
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
      // ต่างจากต้นแบบ: บริการใหม่ปิดต่ออายุไว้ก่อน (เจ้าของงานขอ 2026-12-05)
      expect(draft?.autoRenew, isFalse);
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
      await tester.ensureVisible(find.text('เพลง'));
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

    appTestWidgets('บริการใหม่ช่องราคาเริ่มว่าง ไม่ต้องลบ 0 ก่อนพิมพ์', (
      tester,
    ) async {
      await pumpInApp(tester, SubscriptionFormSheet(onSave: (_) {}));

      final field = tester.widget<TextField>(find.byType(TextField).at(1));
      expect(field.controller!.text, isEmpty);
    });

    appTestWidgets('พิมพ์ราคาทศนิยมได้ไม่เกินสองตำแหน่ง', (tester) async {
      SubscriptionDraft? draft;
      await pumpInApp(
        tester,
        SubscriptionFormSheet(onSave: (value) => draft = value),
      );
      await tester.enterText(find.byType(TextField).first, 'สตรีมมิ่ง');

      final price = find.byType(TextField).at(1);
      for (final (typed, kept) in const [
        ('49.99', '49.99'),
        ('12.', '12.'),
        ('1.2.3', '12.'),
        ('12.345', '12.'),
      ]) {
        await tester.enterText(price, typed);
        await tester.pump();
        expect(tester.widget<TextField>(price).controller!.text, kept);
      }

      await tester.enterText(price, '49.99');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(draft?.price, 49.99);
    });

    appTestWidgets('ราคาขึ้นลูกน้ำระหว่างพิมพ์ ค่าที่บันทึกไม่มีลูกน้ำ', (
      tester,
    ) async {
      SubscriptionDraft? draft;
      await pumpInApp(
        tester,
        SubscriptionFormSheet(onSave: (value) => draft = value),
      );
      await tester.enterText(find.byType(TextField).first, 'คลาวด์');

      final price = find.byType(TextField).at(1);
      String shown() => tester.widget<TextField>(price).controller!.text;
      for (final (typed, kept) in const [
        ('999', '999'),
        ('1000', '1,000'),
        ('999999', '999,999'),
        ('1234567.5', '1,234,567.5'),
        ('12345.', '12,345.'),
        ('-1500', '1,500'),
      ]) {
        await tester.enterText(price, typed);
        await tester.pump();
        expect(shown(), kept, reason: typed);
      }

      await tester.enterText(price, '1234567.89');
      await tester.pump();
      expect(shown(), '1,234,567.89');
      // ป้ายเฉลี่ยของรายปีอ่านตัวเลขเดียวกับที่บันทึก ไม่สะดุดลูกน้ำ
      await tester.ensureVisible(find.text('รายปี'));
      await tester.tap(find.text('รายปี'));
      await tester.pump();
      expect(find.text('เฉลี่ย ฿102,881/เดือน'), findsOneWidget);

      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(draft?.price, 1234567.89);
    });

    appTestWidgets('ลบลูกน้ำด้วยปุ่มลบ ตัวเลขหน้าลูกน้ำหายแทน', (tester) async {
      await pumpInApp(tester, SubscriptionFormSheet(onSave: (_) {}));

      final price = find.byType(TextField).at(1);
      await tester.enterText(price, '1234');
      await tester.pump();
      final field = tester.widget<TextField>(price);
      expect(field.controller!.text, '1,234');

      // จำลองปุ่มลบตอนเคอร์เซอร์อยู่หลังลูกน้ำ: ระบบส่งข้อความที่ลูกน้ำหายไป
      field.controller!.selection = const TextSelection.collapsed(offset: 2);
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '1234',
          selection: TextSelection.collapsed(offset: 1),
        ),
      );
      await tester.pump();

      expect(field.controller!.text, '234');
      expect(field.controller!.selection.baseOffset, 0);
    });

    appTestWidgets('พิมพ์ตัวเลขกลางราคา เคอร์เซอร์ยังอยู่หลังตัวที่พิมพ์', (
      tester,
    ) async {
      await pumpInApp(tester, SubscriptionFormSheet(onSave: (_) {}));

      final price = find.byType(TextField).at(1);
      await tester.enterText(price, '1234');
      await tester.pump();
      final controller = tester.widget<TextField>(price).controller!;

      // แทรก 9 หลังเลข 1 ตัวแรก: "1,234" → "19,234"
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '19,234',
          selection: TextSelection.collapsed(offset: 2),
        ),
      );
      await tester.pump();
      expect(controller.text, '19,234');
      expect(controller.selection.baseOffset, 2);

      // แทรก 5 ท้ายสุด ลูกน้ำขยับ เคอร์เซอร์ต้องตามไปท้ายสุดด้วย
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '19,2345',
          selection: TextSelection.collapsed(offset: 7),
        ),
      );
      await tester.pump();
      expect(controller.text, '192,345');
      expect(controller.selection.baseOffset, 7);
    });

    appTestWidgets('เปิดแก้ไขบริการราคาหลักพัน ขึ้นลูกน้ำและบันทึกค่าเดิม', (
      tester,
    ) async {
      SubscriptionDraft? draft;
      await pumpInApp(
        tester,
        SubscriptionFormSheet(
          subscription: _subscription(price: 3800),
          onSave: (value) => draft = value,
        ),
      );

      expect(find.text('3,800'), findsOneWidget);

      await tester.tap(find.text('บันทึกการแก้ไข'));
      await tester.pump();

      expect(draft?.price, 3800);
    });

    appTestWidgets('เปิดแก้ไขแล้วกดบันทึก ราคาทศนิยมต้องไม่ถูกปัดเงียบ ๆ', (
      tester,
    ) async {
      SubscriptionDraft? draft;
      await pumpInApp(
        tester,
        SubscriptionFormSheet(
          subscription: _subscription(price: 99.5),
          onSave: (value) => draft = value,
        ),
      );

      expect(find.text('99.5'), findsOneWidget);

      await tester.tap(find.text('บันทึกการแก้ไข'));
      await tester.pump();

      expect(draft?.price, 99.5);
    });

    appTestWidgets('ชื่อไทยนับตามที่ฐานข้อมูลนับ เกินแล้วบอกและบันทึกไม่ได้', (
      tester,
    ) async {
      var saved = 0;
      await pumpInApp(tester, SubscriptionFormSheet(onSave: (_) => saved++));

      await tester.enterText(find.byType(TextField).first, 'ที่' * 67);
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(find.text('ชื่อบริการยาวเกิน 200 ตัวอักษร'), findsOneWidget);
      expect(find.text('201/200'), findsOneWidget);
      expect(saved, 0);
    });

    appTestWidgets('แตะบันทึกตอนชื่อว่าง บอกว่าขาดอะไร', (tester) async {
      await pumpInApp(tester, SubscriptionFormSheet(onSave: (_) {}));
      expect(find.text('ใส่ชื่อบริการก่อนบันทึก'), findsNothing);

      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(find.text('ใส่ชื่อบริการก่อนบันทึก'), findsOneWidget);
    });

    appTestWidgets('ปุ่มล้างชื่อล้างข้อความและเตือนว่าต้องกรอก', (
      tester,
    ) async {
      await pumpInApp(
        tester,
        SubscriptionFormSheet(subscription: _subscription(), onSave: (_) {}),
      );

      await tester.tap(find.bySemanticsLabel('ล้างชื่อบริการ'));
      await tester.pump();

      expect(find.text('สตรีมมิ่งหนัง'), findsNothing);
      expect(find.text('ใส่ชื่อบริการก่อนบันทึก'), findsOneWidget);
    });

    appTestWidgets('ปุ่มปิดบนหัวเรียก onCancel และไม่บันทึก', (tester) async {
      var cancelled = 0;
      var saved = 0;
      await pumpInApp(
        tester,
        SubscriptionFormSheet(
          onSave: (_) => saved++,
          onCancel: () => cancelled++,
        ),
      );

      // โครงฟอร์มร่วม: ปุ่มปิดวงกลมแทนปุ่ม "ยกเลิก" ในแถบล่าง (ticket 04)
      expect(find.text('ยกเลิก'), findsNothing);
      await tester.tap(find.bySemanticsLabel('ปิด'));
      await tester.pump();

      expect(cancelled, 1);
      expect(saved, 0);
    });

    appTestWidgets('ลบต้องยืนยันก่อน กดยกเลิกแล้วบริการยังอยู่', (
      tester,
    ) async {
      var deleted = 0;
      await pumpInApp(
        tester,
        SubscriptionFormSheet(
          subscription: _subscription(),
          onSave: (_) {},
          onDelete: () => deleted++,
        ),
      );

      await tester.tap(find.bySemanticsLabel('ลบ'));
      await tester.pumpAndSettle();
      expect(deleted, 0, reason: 'ยังไม่ยืนยัน');

      await tester.tap(find.text('ยกเลิก'));
      await tester.pumpAndSettle();
      expect(deleted, 0);

      await tester.tap(find.bySemanticsLabel('ลบ'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ลบ Subscription'));
      await tester.pumpAndSettle();
      expect(deleted, 1);
    });

    appTestWidgets('รายปีและรายวันบอกยอดเฉลี่ยต่อเดือน รายเดือนไม่ต้องบอก', (
      tester,
    ) async {
      await pumpInApp(tester, SubscriptionFormSheet(onSave: (_) {}));
      await tester.enterText(find.byType(TextField).at(1), '1200');
      await tester.pump();
      expect(find.textContaining('เฉลี่ย'), findsNothing);

      await tester.ensureVisible(find.text('รายปี'));
      await tester.tap(find.text('รายปี'));
      await tester.pump();
      expect(find.text('เฉลี่ย ฿100/เดือน'), findsOneWidget);

      await tester.tap(find.text('รายวัน'));
      await tester.pump();
      expect(find.text('เฉลี่ย ฿36,000/เดือน'), findsOneWidget);
    });

    appTestWidgets('ช่องวันที่บอกจำนวนวันที่เหลือ รายวันเปลี่ยนเป็นวันเริ่ม', (
      tester,
    ) async {
      await pumpInApp(tester, SubscriptionFormSheet(onSave: (_) {}));
      expect(find.text('วันตัดเงินรอบถัดไป'), findsOneWidget);
      expect(find.text('อีก 30 วัน'), findsOneWidget);

      await tester.ensureVisible(find.text('รายวัน'));
      await tester.tap(find.text('รายวัน'));
      await tester.pump();

      expect(find.text('เริ่มตัดเงินตั้งแต่'), findsOneWidget);
      expect(find.text('วันตัดเงินรอบถัดไป'), findsNothing);
    });

    appTestWidgets('หมายเหตุใช้ช่องเดียวกับฟอร์มงาน ล้างได้และบันทึกตามจริง', (
      tester,
    ) async {
      SubscriptionDraft? draft;
      await pumpInApp(
        tester,
        SubscriptionFormSheet(onSave: (value) => draft = value),
      );
      await tester.enterText(find.byType(TextField).first, 'สตรีมมิ่ง');

      final note = find.ancestor(
        of: find.text('หมายเหตุ / การแชร์ค่าบริการ'),
        matching: find.byType(SheetLongTextField),
      );
      final field = find.descendant(
        of: note,
        matching: find.byType(TextField),
      );
      await tester.ensureVisible(field);
      await tester.enterText(field, 'แชร์กับเพื่อน');
      await tester.pump();
      await tester.ensureVisible(find.text('บันทึก'));
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(draft?.note, 'แชร์กับเพื่อน');
    });

    appTestWidgets('กว้าง 320 ตัวอักษร 1.3 เท่า ฟอร์มและการ์ดไม่ล้น', (
      tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);
      final longName = 'ชื่อบริการที่ยาวมาก' * 6;

      Widget scaled(Widget child) => MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 640),
          textScaler: TextScaler.linear(1.3),
        ),
        child: child,
      );

      await pumpInApp(
        tester,
        scaled(
          SubscriptionFormSheet(
            subscription: _subscription(name: longName),
            onSave: (_) {},
            onCancel: () {},
            onDelete: () {},
          ),
        ),
      );
      expect(tester.takeException(), isNull, reason: 'ฟอร์ม');

      for (final cycle in BillingCycle.values) {
        await pumpInApp(
          tester,
          scaled(
            SingleChildScrollView(
              child: Column(
                children: [
                  SubscriptionSummaryCard(
                    today: _fixedToday,
                    summary: _longSummary,
                  ),
                  SubscriptionCard(
                    subscription: _subscription(
                      name: longName,
                      billingCycle: cycle,
                      price: 129990,
                    ),
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull, reason: '$cycle');
      }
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
      await pickDayAndConfirm(tester, '1');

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
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
      await tester.tap(find.byType(Switch));
      await tester.pump();
      await tester.ensureVisible(find.text('บันทึก'));
      await tester.tap(find.text('บันทึก'));
      await tester.pump();

      expect(draft?.autoRenew, isTrue);
    });

    appTestWidgets('แตะที่ชื่อหรือคำอธิบายของแถวต่ออายุก็สลับได้', (
      tester,
    ) async {
      // ฟอร์มยาวกว่าจอทดสอบ 600 จุด ให้ทั้งฟอร์มอยู่ในจอ
      tester.view
        ..physicalSize = const Size(800, 2000)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final semantics = tester.ensureSemantics();
      await pumpInApp(tester, SubscriptionFormSheet(onSave: (_) {}));

      // การ์ดใน Sub ไม่มีปุ่มสลับแล้ว แถวนี้เป็นที่เดียวที่สลับได้
      await tester.tap(find.text('ต่ออายุอัตโนมัติ'));
      await tester.pump();
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);

      await tester.tap(find.text('จะถูกตัดเงินอัตโนมัติเมื่อครบรอบ'));
      await tester.pump();
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);

      // screen reader ยังได้โหนดเดียวที่มีชื่อและสถานะของสวิตช์
      expect(
        tester.getSemantics(find.byType(Switch)),
        isSemantics(
          label: 'ต่ออายุอัตโนมัติ\nจะไม่ต่อให้อัตโนมัติ',
          hasToggledState: true,
          isToggled: false,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });

    appTestWidgets('แก้บริการที่ต่ออายุอยู่ สวิตช์ยังเปิดตามที่บันทึกไว้', (
      tester,
    ) async {
      await pumpInApp(
        tester,
        SubscriptionFormSheet(subscription: _subscription(), onSave: (_) {}),
      );

      await tester.ensureVisible(find.byType(Switch));
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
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
        expect(find.text('7,900'), findsOneWidget);
        expect(find.text('25 ธ.ค. 2569'), findsOneWidget);
      },
    );
  });

  group('SubscriptionFormSheet: ไอคอนบริการ', () {
    /// ฟอร์มยาวกว่าจอทดสอบ 600 จุด ให้ทั้งฟอร์มอยู่ในจอ
    void tallView(WidgetTester tester) {
      tester.view
        ..physicalSize = const Size(800, 2400)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    Finder iconButton(String current) =>
        find.bySemanticsLabel('เปลี่ยนไอคอน ตอนนี้เป็น $current');

    Future<void> tapSave(WidgetTester tester, String label) async {
      await tester.tap(find.text(label));
      await tester.pump();
    }

    appTestWidgets('พิมพ์ชื่อที่รู้จัก แอปใส่ไอคอนและหมวดให้ พร้อมบอก', (
      tester,
    ) async {
      tallView(tester);
      final semantics = tester.ensureSemantics();
      SubscriptionDraft? draft;
      await pumpInApp(
        tester,
        SubscriptionFormSheet(onSave: (value) => draft = value),
      );
      expect(iconButton('ตัวอักษร'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'spotify');
      await tester.pump();

      expect(iconButton('Spotify'), findsOneWidget);
      const note = 'ชื่อตรงกับ Spotify แอปใส่ไอคอนและหมวดหมู่ให้เอง';
      expect(find.text(note), findsOneWidget);
      expect(
        tester.getSemantics(find.text(note)),
        isSemantics(isLiveRegion: true),
      );
      expect(
        tester.getSemantics(find.text('เพลง')),
        isSemantics(isSelected: true),
      );

      await tapSave(tester, 'บันทึก');
      expect(draft?.icon, 'spotify');
      expect(draft?.category, SubCategory.music);
      semantics.dispose();
    });

    appTestWidgets('ชื่อที่ไม่มีในรายการเป็นตัวอักษร ไม่มีบรรทัดบอก', (
      tester,
    ) async {
      tallView(tester);
      SubscriptionDraft? draft;
      await pumpInApp(
        tester,
        SubscriptionFormSheet(onSave: (value) => draft = value),
      );

      await tester.enterText(find.byType(TextField).first, 'ยิมใกล้บ้าน');
      await tester.pump();

      expect(find.textContaining('แอปใส่'), findsNothing);
      expect(find.text('ยิ'), findsOneWidget, reason: 'ตัวแรกของชื่อ');
      await tapSave(tester, 'บันทึก');
      expect(draft?.icon, isNull);
      expect(draft?.category, SubCategory.entertain);
    });

    appTestWidgets('พิมพ์ต่อจนไม่ตรง ไอคอนกับหมวดกลับเป็นค่าเดิม', (
      tester,
    ) async {
      tallView(tester);
      SubscriptionDraft? draft;
      await pumpInApp(
        tester,
        SubscriptionFormSheet(onSave: (value) => draft = value),
      );

      await tester.enterText(find.byType(TextField).first, 'iCloud+');
      await tester.pump();
      await tester.enterText(find.byType(TextField).first, 'iCloud+ ครอบครัว');
      await tester.pump();

      expect(find.textContaining('แอปใส่'), findsNothing);
      await tapSave(tester, 'บันทึก');
      expect(draft?.icon, isNull);
      expect(draft?.category, SubCategory.entertain);
    });

    appTestWidgets('เลือกหมวดเองแล้ว พิมพ์ชื่อที่รู้จักได้แค่ไอคอน', (
      tester,
    ) async {
      tallView(tester);
      SubscriptionDraft? draft;
      await pumpInApp(
        tester,
        SubscriptionFormSheet(onSave: (value) => draft = value),
      );

      await tester.tap(find.text('ทำงาน'));
      await tester.pump();
      await tester.enterText(find.byType(TextField).first, 'Netflix');
      await tester.pump();

      expect(
        find.text('ชื่อตรงกับ Netflix แอปใส่ไอคอนให้เอง'),
        findsOneWidget,
      );
      await tapSave(tester, 'บันทึก');
      expect(draft?.icon, 'netflix');
      expect(draft?.category, SubCategory.work);
    });

    appTestWidgets('เลือกไอคอนเองแล้วพิมพ์ชื่อต่อ ไอคอนไม่เปลี่ยน', (
      tester,
    ) async {
      tallView(tester);
      SubscriptionDraft? draft;
      await pumpInApp(
        tester,
        SubscriptionFormSheet(onSave: (value) => draft = value),
      );

      await tester.tap(iconButton('ตัวอักษร'));
      await tester.pumpAndSettle();
      expect(find.text('เลือกไอคอน'), findsOneWidget);
      await tester.tap(find.text('Max'));
      await tester.pump();
      await tester.tap(find.text('ใช้ไอคอน Max'));
      await tester.pumpAndSettle();
      expect(iconButton('Max'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'Spotify');
      await tester.pump();

      expect(iconButton('Max'), findsOneWidget, reason: 'ไม่ทับที่เลือกเอง');
      expect(
        find.text('ชื่อตรงกับ Spotify แอปใส่หมวดหมู่ให้เอง'),
        findsOneWidget,
      );
      await tapSave(tester, 'บันทึก');
      expect(draft?.icon, 'max');
      expect(draft?.category, SubCategory.music);
    });

    appTestWidgets('ตัวเลือกไอคอนวาดตัวอักษรจากชื่อที่กำลังพิมพ์', (
      tester,
    ) async {
      tallView(tester);
      await pumpInApp(tester, SubscriptionFormSheet(onSave: (_) {}));

      await tester.enterText(find.byType(TextField).first, 'ฟิตเนส');
      await tester.pump();
      await tester.tap(iconButton('ตัวอักษร'));
      await tester.pumpAndSettle();

      expect(find.text('ฟิ'), findsNWidgets(2), reason: 'ฟอร์มและตัวเลือก');
    });

    appTestWidgets('ปิดตัวเลือกโดยไม่ยืนยัน ไอคอนเดิมอยู่และยังใส่ให้ได้', (
      tester,
    ) async {
      tallView(tester);
      SubscriptionDraft? draft;
      await pumpInApp(
        tester,
        SubscriptionFormSheet(onSave: (value) => draft = value),
      );

      await tester.tap(iconButton('ตัวอักษร'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Max'));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('ปิด').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Netflix');
      await tester.pump();

      await tapSave(tester, 'บันทึก');
      expect(draft?.icon, 'netflix');
    });

    appTestWidgets('แก้บริการเดิมที่ไม่มีไอคอน ไม่ใส่ให้จนกว่าจะแก้ชื่อ', (
      tester,
    ) async {
      tallView(tester);
      final drafts = <SubscriptionDraft>[];
      final original = _subscription(
        name: 'Netflix',
        category: SubCategory.other,
      );
      await pumpInApp(
        tester,
        SubscriptionFormSheet(subscription: original, onSave: drafts.add),
      );

      expect(iconButton('ตัวอักษร'), findsOneWidget);
      expect(find.textContaining('แอปใส่'), findsNothing);
      await tapSave(tester, 'บันทึกการแก้ไข');
      expect(drafts.last.icon, isNull);

      await tester.enterText(find.byType(TextField).first, 'Netflix ');
      await tester.pump();

      expect(iconButton('Netflix'), findsOneWidget);
      expect(
        find.text('ชื่อตรงกับ Netflix แอปใส่ไอคอนให้เอง'),
        findsOneWidget,
        reason: 'หมวดที่บันทึกไว้เป็นของผู้ใช้',
      );
      await tapSave(tester, 'บันทึกการแก้ไข');
      expect(drafts.last.icon, 'netflix');
      expect(drafts.last.category, SubCategory.other);
    });

    appTestWidgets('แก้บริการที่มีไอคอน บันทึกแล้วไอคอนเดิมไม่หาย', (
      tester,
    ) async {
      tallView(tester);
      final drafts = <SubscriptionDraft>[];
      await pumpInApp(
        tester,
        SubscriptionFormSheet(
          subscription: _subscription(name: 'ดูหนัง').copyWith(icon: 'viu'),
          onSave: drafts.add,
        ),
      );

      expect(iconButton('Viu'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'Spotify');
      await tester.pump();
      await tapSave(tester, 'บันทึกการแก้ไข');

      expect(drafts.single.icon, 'viu');
    });

    appTestWidgets('key ที่ไม่รู้จักแสดงเป็นตัวอักษรและบันทึกค่าเดิม', (
      tester,
    ) async {
      tallView(tester);
      SubscriptionDraft? draft;
      await pumpInApp(
        tester,
        SubscriptionFormSheet(
          subscription: _subscription().copyWith(icon: 'from_newer_app'),
          onSave: (value) => draft = value,
        ),
      );

      expect(iconButton('ตัวอักษร'), findsOneWidget);
      await tapSave(tester, 'บันทึกการแก้ไข');
      expect(draft?.icon, 'from_newer_app');
    });

    appTestWidgets('หัวฟอร์มมีไอคอนของ Sub ราคามี ฿ นำหน้าตลอด', (
      tester,
    ) async {
      tallView(tester);
      await pumpInApp(tester, SubscriptionFormSheet(onSave: (_) {}));

      expect(
        find.descendant(
          of: find.byType(SheetShell),
          matching: find.byIcon(Icons.credit_card_rounded),
        ),
        findsWidgets,
      );
      expect(find.text('฿'), findsOneWidget, reason: 'ช่องว่างก็มี');
      final price = find.byType(TextField).at(1);
      expect(
        tester.getTopRight(find.text('฿')).dx,
        lessThanOrEqualTo(tester.getTopLeft(find.text('0')).dx),
      );
      await tester.enterText(price, '1500');
      await tester.pump();
      expect(find.text('฿'), findsOneWidget);
      expect(find.text('1,500'), findsOneWidget);
    });

    appTestWidgets('รอบบิลและสถานะบอก screen reader ว่าเลือกช่องไหน', (
      tester,
    ) async {
      tallView(tester);
      final semantics = tester.ensureSemantics();
      await pumpInApp(tester, SubscriptionFormSheet(onSave: (_) {}));

      for (final (label, selected) in [
        ('รายวัน', false),
        ('รายเดือน', true),
        ('รายปี', false),
        ('กำลังใช้งาน', true),
        ('ยกเลิกแล้ว', false),
      ]) {
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(isButton: true, isSelected: selected, hasTapAction: true),
          reason: label,
        );
      }
      semantics.dispose();
    });
  });

  group('SubscriptionFormSheet กับรอบที่เลยมาแล้ว', () {
    // ฟอร์มอ่านนาฬิกาจริง วันที่ในเทสต์จึงต้องนับจากวันนี้จริง
    late DateTime past;
    late DateTime rolled;

    setUp(() {
      final t = today();
      past = DateTime(t.year, t.month, t.day - 3);
      rolled = billingOnOrAfter(past, BillingCycle.monthly, t);
    });

    Finder dateField(DateTime value) =>
        find.bySemanticsLabel('เลือกวันที่ ปัจจุบันคือ ${thaiFullDate(value)}');

    Future<SubscriptionDraft?> openAndSave(
      WidgetTester tester,
      Subscription subscription, {
      bool toggleAutoRenew = false,
    }) async {
      SubscriptionDraft? draft;
      await pumpInApp(
        tester,
        SubscriptionFormSheet(
          subscription: subscription,
          onSave: (value) => draft = value,
        ),
      );
      if (toggleAutoRenew) {
        await tester.ensureVisible(find.byType(Switch));
        await tester.tap(find.byType(Switch));
        await tester.pump();
      }
      await tester.ensureVisible(find.text('บันทึกการแก้ไข'));
      await tester.tap(find.text('บันทึกการแก้ไข'));
      await tester.pump();
      return draft;
    }

    appTestWidgets('ต่ออัตโนมัติ ช่องวันที่ขึ้นรอบที่เลื่อนแล้ว', (
      tester,
    ) async {
      await pumpInApp(
        tester,
        SubscriptionFormSheet(
          subscription: _subscription(nextBillingDate: past),
          onSave: (_) {},
        ),
      );

      expect(dateField(rolled), findsOneWidget);
      expect(dateField(past), findsNothing);
      expect(find.text('เลยกำหนด'), findsNothing);
    });

    appTestWidgets('ไม่ได้แตะวันที่ บันทึกแล้ววันตั้งต้นเดิมไม่เปลี่ยน', (
      tester,
    ) async {
      final draft = await openAndSave(
        tester,
        _subscription(nextBillingDate: past),
      );

      expect(
        draft?.nextBillingDate,
        past,
        reason: 'เก็บวันที่บนจอทับ รอบที่ตรงกับวันที่ 29–31 จะเพี้ยนถาวร',
      );
    });

    appTestWidgets('ปิดต่ออายุแล้วบันทึก เก็บรอบที่เห็นบนจอ', (tester) async {
      final draft = await openAndSave(
        tester,
        _subscription(nextBillingDate: past),
        toggleAutoRenew: true,
      );

      expect(draft?.autoRenew, isFalse);
      expect(draft?.nextBillingDate, rolled);
    });

    appTestWidgets('ปิดต่ออายุอยู่แล้ว ช่องวันที่ยังเป็นวันที่บันทึกไว้', (
      tester,
    ) async {
      await pumpInApp(
        tester,
        SubscriptionFormSheet(
          subscription: _subscription(nextBillingDate: past, autoRenew: false),
          onSave: (_) {},
        ),
      );

      expect(dateField(past), findsOneWidget);
      expect(find.text('เลยกำหนด'), findsOneWidget);
    });

    appTestWidgets('รายวัน ช่องวันที่ยังเป็นวันเริ่มตัดเงินเดิม', (
      tester,
    ) async {
      await pumpInApp(
        tester,
        SubscriptionFormSheet(
          subscription: _subscription(
            billingCycle: BillingCycle.daily,
            nextBillingDate: past,
          ),
          onSave: (_) {},
        ),
      );

      expect(find.text('เริ่มตัดเงินตั้งแต่'), findsOneWidget);
      expect(dateField(past), findsOneWidget);
    });
  });

  group('SubscriptionCard', () {
    appTestWidgets('แสดงตัวย่อชื่อ ชื่อ หมวด · รอบบิล · ต่ออายุ และราคา', (
      tester,
    ) async {
      await pumpInApp(
        tester,
        SubscriptionCard(subscription: _subscription(), onTap: () {}),
      );

      expect(find.text('ส'), findsOneWidget, reason: 'ตัวย่อจากชื่อบริการ');
      expect(find.text('สตรีมมิ่งหนัง'), findsOneWidget);
      expect(find.text('บันเทิง · รายเดือน · ต่ออัตโนมัติ'), findsOneWidget);
      expect(find.text('฿419'), findsOneWidget);
      // รอบบิลอยู่ในบรรทัดย่อยแล้ว ราคาไม่มีหน่วยต่อท้ายตามดีไซน์
      expect(find.text('/เดือน'), findsNothing);
      // วันตัดเงินอยู่บนหัววันของหมวด ไม่ได้อยู่บนการ์ด
      expect(find.text(thaiDay(DateTime(2026, 9))), findsNothing);
    });

    appTestWidgets('ปิดต่ออายุ บรรทัดย่อยบอกว่าปิดต่ออายุ', (tester) async {
      await pumpInApp(
        tester,
        SubscriptionCard(
          subscription: _subscription(autoRenew: false),
          onTap: () {},
        ),
      );

      expect(find.text('บันเทิง · รายเดือน · ปิดต่ออายุ'), findsOneWidget);
    });

    appTestWidgets('ชื่อขึ้นต้นด้วยอีโมจิ ตัวย่อไม่แตกเป็นสี่เหลี่ยม', (
      tester,
    ) async {
      await pumpInApp(
        tester,
        SubscriptionCard(
          subscription: _subscription(name: '🎬 หนัง'),
          onTap: () {},
        ),
      );

      expect(find.text('🎬'), findsOneWidget);
    });

    appTestWidgets('ชื่อยาวแสดงได้สองบรรทัด เหมือนการ์ดงานใน Space', (
      tester,
    ) async {
      await pumpInApp(
        tester,
        SubscriptionCard(subscription: _subscription(), onTap: () {}),
      );

      expect(tester.widget<Text>(find.text('สตรีมมิ่งหนัง')).maxLines, 2);
    });

    appTestWidgets('แตะตรงไหนของการ์ดก็เรียก onTap', (tester) async {
      var tapped = 0;
      await pumpInApp(
        tester,
        SubscriptionCard(subscription: _subscription(), onTap: () => tapped++),
      );

      await tester.tap(find.text('สตรีมมิ่งหนัง'));
      await tester.tap(find.text('฿419'));

      expect(tapped, 2);
    });

    appTestWidgets(
      'ไม่มีปุ่มสลับต่ออายุบนการ์ด แตะคำว่าต่ออัตโนมัติแล้วเปิดฟอร์ม',
      (tester) async {
        var opened = 0;
        final semantics = tester.ensureSemantics();
        await pumpInApp(
          tester,
          SubscriptionCard(
            subscription: _subscription(),
            onTap: () => opened++,
          ),
        );

        await tester.tap(find.textContaining('ต่ออัตโนมัติ'));

        expect(opened, 1, reason: 'ปุ่มสลับย้ายไปอยู่ในฟอร์มแล้ว');
        expect(find.bySemanticsLabel('ต่ออัตโนมัติ'), findsNothing);
        semantics.dispose();
      },
    );

    appTestWidgets('screen reader ได้การ์ดเป็นปุ่มเดียวที่อ่านครบ', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpInApp(
        tester,
        SubscriptionCard(subscription: _subscription(), onTap: () {}),
      );

      final node = tester.getSemantics(find.text('สตรีมมิ่งหนัง'));
      expect(node.flagsCollection.isButton, isTrue);
      expect(node.label, contains('สตรีมมิ่งหนัง'));
      expect(node.label, contains('บันเทิง · รายเดือน · ต่ออัตโนมัติ'));
      expect(node.label, contains('฿419'));
      expect(node.label, isNot(startsWith('ส\n')), reason: 'ตัวย่อซ้ำกับชื่อ');
      expect(tester.getSemantics(find.text('฿419')), same(node));
      semantics.dispose();
    });

    appTestWidgets('กลุ่มวันนี้มีขอบสี Sub กลุ่มอื่นไม่มี', (tester) async {
      final tokens = buildLightTheme().extension<AppTokens>()!;
      BorderSide sideOf(WidgetTester tester) =>
          (tester
                      .widget<Material>(
                        find
                            .ancestor(
                              of: find.text('สตรีมมิ่งหนัง'),
                              matching: find.byType(Material),
                            )
                            .first,
                      )
                      .shape!
                  as RoundedRectangleBorder)
              .side;

      await pumpInApp(
        tester,
        SubscriptionCard(
          subscription: _subscription(),
          highlighted: true,
          onTap: () {},
        ),
      );
      expect(sideOf(tester).color, tokens.accentInk(subAccent));
      expect(sideOf(tester).width, 1.5);

      await pumpInApp(
        tester,
        SubscriptionCard(subscription: _subscription(), onTap: () {}),
      );
      expect(sideOf(tester), BorderSide.none);
    });

    appTestWidgets('ยกเลิกแล้วเป็นการ์ดเส้นประ ราคาขีดฆ่า ไม่บอกการต่ออายุ', (
      tester,
    ) async {
      var opened = 0;
      await pumpInApp(
        tester,
        SubscriptionCard(
          subscription: _subscription().copyWith(
            status: SubscriptionStatus.cancelled,
          ),
          onTap: () => opened++,
        ),
      );

      expect(find.byType(DashedBorder), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('฿419')).style!.decoration,
        TextDecoration.lineThrough,
      );
      expect(find.text('บันเทิง · รายเดือน'), findsOneWidget);
      expect(find.textContaining('ต่ออัตโนมัติ'), findsNothing);
      // บอกด้วยสีรอง เส้นประ และขีดฆ่าแทนการหรี่ทั้งใบ ไม่งั้น contrast ตก
      expect(find.byType(Opacity), findsNothing);

      await tester.tap(find.text('สตรีมมิ่งหนัง'));
      expect(opened, 1, reason: 'ยังเปิดแก้ไขได้');
    });

    appTestWidgets('การ์ดที่ใช้งานอยู่ไม่ใช่เส้นประ และราคาไม่ขีดฆ่า', (
      tester,
    ) async {
      await pumpInApp(
        tester,
        SubscriptionCard(subscription: _subscription(), onTap: () {}),
      );

      expect(find.byType(DashedBorder), findsNothing);
      expect(
        tester.widget<Text>(find.text('฿419')).style!.decoration,
        isNot(TextDecoration.lineThrough),
      );
    });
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

      await tester.tap(_addButton());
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
      // บริการใหม่ปิดต่ออายุไว้ก่อน (spec-v1 ข้อ 36)
      expect(find.text('บันเทิง · รายเดือน · ปิดต่ออายุ'), findsOneWidget);
    });

    appTestWidgets('พิมพ์ชื่อที่รู้จัก ไอคอนลงฐานข้อมูลและขึ้นบนการ์ด', (
      tester,
    ) async {
      await pumpToSub(tester);

      await tester.tap(_addButton());
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'เน็ตฟลิกซ์');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pumpAndSettle();

      // การ์ดอ่านจาก stream ของฐานข้อมูล ไม่ใช่จากฟอร์ม ไอคอนบนการ์ดจึงพิสูจน์
      // ว่าบันทึกลงไปจริง (อย่ารอ watchAll().first ในเทสต์ที่มี Drift ค้างได้
      // docs/troubleshooting/flutter-widget-test-teardown-hang.md)
      expect(find.text('บันเทิง · รายเดือน · ปิดต่ออายุ'), findsOneWidget);
      final tile = tester.widget<ServiceIconTile>(
        find.descendant(
          of: find.byType(SubscriptionCard),
          matching: find.byType(ServiceIconTile),
        ),
      );
      expect(tile.icon, 'netflix');
      expect(find.text('N'), findsOneWidget);
    });

    appTestWidgets('แตะการ์ดแล้วแก้ชื่อ รายการเปลี่ยนตามทันที', (tester) async {
      await pumpToSub(tester);
      await tester.tap(_addButton());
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
      await tester.tap(_addButton());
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
      await tester.tap(find.text('ลบ Subscription'));
      await tester.pumpAndSettle();

      expect(find.text('ยังไม่มี Subscription'), findsOneWidget);
    });

    appTestWidgets('จอว่างมีปุ่มเพิ่มบริการแรกที่เปิดฟอร์มได้จริง', (
      tester,
    ) async {
      await pumpToSub(tester);

      await tester.tap(find.text('เพิ่มบริการแรก'));
      await tester.pumpAndSettle();

      expect(find.text('Subscription ใหม่'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('ปิด'));
      await tester.pumpAndSettle();

      expect(find.text('Subscription ใหม่'), findsNothing);
      expect(find.text('ยังไม่มี Subscription'), findsOneWidget);
    });

    appTestWidgets('ซ่อนกลุ่มยกเลิกแล้วได้ และกดอีกทีแสดงกลับมา', (
      tester,
    ) async {
      await getIt<SubscriptionRepository>().create(
        name: 'เลิกใช้แล้ว',
        category: SubCategory.other,
        billingCycle: BillingCycle.monthly,
        price: 100,
        nextBillingDate: DateTime(2026, 9),
        payment: '',
        account: '',
        autoRenew: true,
        note: '',
        status: SubscriptionStatus.cancelled,
      );
      final semantics = tester.ensureSemantics();
      await pumpToSub(tester);
      expect(find.text('เลิกใช้แล้ว'), findsOneWidget);
      final header = find.bySemanticsLabel('ยกเลิกแล้ว 1 รายการ');
      expect(
        tester.getSemantics(header),
        isSemantics(isHeader: true, hasExpandedState: true, isExpanded: true),
      );

      await tester.tap(header);
      await tester.pumpAndSettle();
      expect(find.text('เลิกใช้แล้ว'), findsNothing);
      expect(
        tester.getSemantics(header),
        isSemantics(hasExpandedState: true, isExpanded: false),
      );

      await tester.tap(header);
      await tester.pumpAndSettle();
      expect(find.text('เลิกใช้แล้ว'), findsOneWidget);
      semantics.dispose();
    });

    appTestWidgets('แยกเป็นหมวดตัดเงินถัดไปกับยกเลิกแล้ว พร้อมป้ายนับ', (
      tester,
    ) async {
      await pumpToSub(tester);

      await tester.tap(_addButton());
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'ใช้งานอยู่');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pumpAndSettle();

      await tester.tap(_addButton());
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'เลิกใช้แล้ว');
      await tester.pump();
      await tester.ensureVisible(find.text('ยกเลิกแล้ว'));
      await tester.tap(find.text('ยกเลิกแล้ว'));
      await tester.pump();
      await tester.ensureVisible(find.text('บันทึก'));
      await tester.tap(find.text('บันทึก'));
      await tester.pumpAndSettle();

      expect(find.text('กำลังใช้งาน'), findsNothing, reason: 'หมวดเดิมถูกแทน');
      expect(find.text('ตัดเงินถัดไป'), findsOneWidget);
      // หัวหมวดเท่านั้น การ์ดที่ยกเลิกไม่มีป้ายซ้ำ เส้นประบอกแทน
      expect(find.text('ยกเลิกแล้ว'), findsOneWidget);

      for (final title in ['ตัดเงินถัดไป', 'ยกเลิกแล้ว']) {
        final row = find
            .ancestor(of: find.text(title), matching: find.byType(Row))
            .first;
        expect(
          find.descendant(of: row, matching: find.text('1')),
          findsOneWidget,
          reason: 'ป้ายนับของ $title',
        );
      }
      expect(
        tester.getTopLeft(find.text('ใช้งานอยู่')).dy,
        lessThan(tester.getTopLeft(find.text('ยกเลิกแล้ว')).dy),
      );

      expect(find.byType(Opacity), findsNothing);
    });

    appTestWidgets('สลับต่ออายุในฟอร์มแล้วบรรทัดย่อยบนการ์ดเปลี่ยนตาม', (
      tester,
    ) async {
      await pumpToSub(tester);
      await tester.tap(_addButton());
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'สตรีมมิ่งหนัง');
      await tester.pump();
      await tester.tap(find.text('บันทึก'));
      await tester.pumpAndSettle();

      // บริการใหม่ปิดต่ออายุไว้ก่อน (spec-v1 ข้อ 36)
      expect(find.textContaining('ปิดต่ออายุ'), findsOneWidget);

      // แตะคำว่าปิดต่ออายุบนการ์ดแล้วเปิดฟอร์ม ไม่ใช่สลับค่าเงียบ ๆ
      await tester.tap(find.textContaining('ปิดต่ออายุ'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsWidgets);
      // ฟอร์มใน sheet สร้างช่องล่าง ๆ ตอนเลื่อนไปถึง
      await tester.scrollUntilVisible(
        find.byType(Switch),
        200,
        scrollable: find
            .descendant(
              of: find.byType(SubscriptionFormSheet),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.byType(Switch));
      await tester.pump();
      await tester.tap(find.text('บันทึกการแก้ไข'));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();

      expect(find.textContaining('ต่ออัตโนมัติ'), findsOneWidget);
      expect(find.textContaining('ปิดต่ออายุ'), findsNothing);
    });
  });
}
