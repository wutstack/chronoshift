import 'package:chronoshifts/app.dart';
import 'package:chronoshifts/core/database/app_database.dart';
import 'package:chronoshifts/core/di/injection.dart';
import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/features/splash/presentation/pages/splash_page.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/subscription_summary.dart';
import 'package:chronoshifts/features/sub/presentation/cubit/subscriptions_cubit.dart';
import 'package:chronoshifts/features/sub/presentation/pages/sub_page.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_summary_card.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/app_widget_fixture.dart';

Future<void> _pumpCard(
  WidgetTester tester, {
  required SubscriptionSummary summary,
  required DateTime today,
  ThemeData? theme,
}) => tester.pumpWidget(
  MaterialApp(
    theme: theme ?? buildLightTheme(),
    home: Scaffold(
      body: SubscriptionSummaryCard(summary: summary, today: today),
    ),
  ),
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('th');
    // การจัดกล่องวัดความกว้างของคำ ฟอนต์ทดสอบกว้างกว่าจริงมาก
    await loadAppFonts();
  });

  group('SubscriptionSummaryCard', () {
    const fullSummary = SubscriptionSummary(
      chargedThisMonth: 578,
      chargedItemCount: 2,
      averageDaily: 10,
      averageMonthly: 1578,
      averageYearly: 4188,
      yearlyTotal: 26774,
    );

    appTestWidgets('ยอดจริงตัวใหญ่ จำนวนรายการ และกล่องตัวเลขระยะยาว', (
      tester,
    ) async {
      await _pumpCard(
        tester,
        summary: fullSummary,
        today: DateTime(2026, 9, 12),
      );

      expect(find.text('ตัดเงินจริงในเดือนกันยายน'), findsOneWidget);
      expect(find.text('฿578'), findsOneWidget);
      expect(find.text('2 รายการเดือนนี้'), findsOneWidget);
      // คำบนกล่องสั้นลงได้ตามดีไซน์
      for (final (label, value, unit) in const [
        ('รายวันรวม', '฿10', '/วัน'),
        ('รายเดือนรวม', '฿1,578', '/เดือน'),
        ('รายปีรวม', '฿4,188', '/ปี'),
        ('รายจ่ายต่อปี', '฿26,774', '/ปี'),
      ]) {
        final box = find
            .ancestor(of: find.text(label), matching: find.byType(Column))
            .first;
        expect(
          find.descendant(of: box, matching: find.text(value)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: box, matching: find.text(unit)),
          findsOneWidget,
        );
      }
      // บรรทัด "ตัดเงินถัดไป" เดี่ยวเอาออก รายการด้านล่างบอกครบแล้ว
      expect(find.textContaining('ตัดเงินถัดไป'), findsNothing);
      expect(find.byIcon(Icons.schedule_outlined), findsNothing);
    });

    appTestWidgets('screen reader อ่านคำเต็มเดิมของแต่ละกล่อง', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpCard(
        tester,
        summary: fullSummary,
        today: DateTime(2026, 9, 12),
      );

      expect(
        find.bySemanticsLabel(
          'ตัดเงินจริงในเดือนกันยายน ฿578 2 รายการเดือนนี้',
        ),
        findsOneWidget,
      );
      for (final label in const [
        'เฉลี่ยต่อวัน (รายวัน) ฿10/วัน',
        'เฉลี่ยต่อเดือน (รายเดือน) ฿1,578/เดือน',
        'เฉลี่ยต่อปี (รายปี) ฿4,188/ปี',
        'รายจ่ายต่อปี ฿26,774/ปี',
      ]) {
        expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
      }
      semantics.dispose();
    });

    appTestWidgets('สี่กล่องเป็นสองแถว เรียงรอบสั้นไปยาวแล้วปิดท้ายยอดรวม', (
      tester,
    ) async {
      await _pumpCard(
        tester,
        summary: fullSummary,
        today: DateTime(2026, 9, 12),
      );

      Offset at(String label) => tester.getTopLeft(find.text(label));
      expect(at('รายวันรวม').dy, at('รายเดือนรวม').dy);
      expect(at('รายวันรวม').dx, lessThan(at('รายเดือนรวม').dx));
      expect(at('รายปีรวม').dy, greaterThan(at('รายวันรวม').dy));
      expect(at('รายปีรวม').dy, at('รายจ่ายต่อปี').dy);
      expect(at('รายปีรวม').dx, at('รายวันรวม').dx);
    });

    appTestWidgets('สามกล่องพอวางแถวเดียวที่จอกว้าง', (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(390, 800);
      addTearDown(tester.view.reset);
      const summary = SubscriptionSummary(
        chargedThisMonth: 923,
        chargedItemCount: 4,
        averageDaily: 0,
        averageMonthly: 923,
        averageYearly: 1500,
        yearlyTotal: 12576,
      );

      await _pumpCard(tester, summary: summary, today: DateTime(2026, 12, 4));

      final tops = {
        for (final label in const ['รายเดือนรวม', 'รายปีรวม', 'รายจ่ายต่อปี'])
          tester.getTopLeft(find.text(label)).dy,
      };
      expect(tops, hasLength(1));
    });

    appTestWidgets('รอบบิลที่ยอดเป็นศูนย์ไม่ขึ้น แต่รายจ่ายต่อปียังขึ้นศูนย์', (
      tester,
    ) async {
      // บริการฟรีที่บันทึกไว้เฉย ๆ: ทุกยอดเป็นศูนย์
      const summary = SubscriptionSummary(
        chargedThisMonth: 0,
        chargedItemCount: 0,
        averageDaily: 0,
        averageMonthly: 0,
        averageYearly: 0,
        yearlyTotal: 0,
      );

      await _pumpCard(tester, summary: summary, today: DateTime(2026, 9, 12));

      expect(find.text('฿0'), findsNWidgets(2), reason: 'ยอดเดือนนี้และต่อปี');
      expect(find.text('0 รายการเดือนนี้'), findsOneWidget);
      expect(find.text('รายวันรวม'), findsNothing);
      expect(find.text('รายเดือนรวม'), findsNothing);
      expect(find.text('รายปีรวม'), findsNothing);
      expect(find.text('รายจ่ายต่อปี'), findsOneWidget);
    });

    appTestWidgets('มีแต่รายเดือน ขึ้นแค่กล่องรายเดือนกับรายจ่ายต่อปี', (
      tester,
    ) async {
      const summary = SubscriptionSummary(
        chargedThisMonth: 100,
        chargedItemCount: 1,
        averageDaily: 0,
        averageMonthly: 100,
        averageYearly: 0,
        yearlyTotal: 1200,
      );

      await _pumpCard(tester, summary: summary, today: DateTime(2026, 9, 12));

      expect(find.text('รายวันรวม'), findsNothing);
      expect(find.text('รายเดือนรวม'), findsOneWidget);
      expect(find.text('รายปีรวม'), findsNothing);
      expect(find.text('฿1,200'), findsOneWidget);
    });

    for (final (name, theme) in [
      ('สว่าง', buildLightTheme()),
      ('มืด', buildDarkTheme()),
    ]) {
      appTestWidgets('ธีม$name: พื้นทึบสี Sub ตัวอักษรเกือบดำ กล่องเกือบดำ', (
        tester,
      ) async {
        final t = theme.extension<AppTokens>()!;
        const summary = SubscriptionSummary(
          chargedThisMonth: 100,
          chargedItemCount: 1,
          averageDaily: 0,
          averageMonthly: 100,
          averageYearly: 0,
          yearlyTotal: 1200,
        );

        await _pumpCard(
          tester,
          summary: summary,
          today: DateTime(2026, 9, 12),
          theme: theme,
        );

        final cards = tester
            .widgetList<Container>(find.byType(Container))
            .map((c) => c.decoration)
            .whereType<BoxDecoration>()
            .where((d) => d.color == subAccent.hex);
        expect(cards, hasLength(1));
        expect(cards.single.borderRadius, BorderRadius.circular(radiusTile));
        final amount = tester.widget<Text>(find.text('฿100').first);
        expect(amount.style?.color, t.inkOnAccent);
        expect(amount.style?.fontSize, 52);

        final box = tester.widget<Container>(
          find
              .ancestor(
                of: find.text('รายเดือนรวม'),
                matching: find.byType(Container),
              )
              .first,
        );
        expect((box.decoration! as BoxDecoration).color, t.inkBox);
        expect(
          tester.widget<Text>(find.text('รายเดือนรวม')).style?.color,
          t.inkBoxInk2,
        );
      });
    }
  });

  group('Sub flow summary', () {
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

    appTestWidgets(
      'เพิ่ม active subscription แล้วมี summary card เหนือรายการ',
      (
        tester,
      ) async {
        await pumpToSub(tester);

        await tester.tap(find.bySemanticsLabel('เพิ่ม${Lens.sub.label}'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'บริการใช้งาน');
        await tester.pump();
        await tester.tap(find.text('บันทึก'));
        await tester.pumpAndSettle();

        expect(find.byType(SubscriptionSummaryCard), findsOneWidget);
        // ไม่ได้ใส่ราคา กล่องรายเดือนจึงไม่ขึ้น เหลือรายจ่ายต่อปีที่ขึ้นเสมอ
        expect(find.text('รายเดือนรวม'), findsNothing);
        expect(find.text('รายจ่ายต่อปี'), findsOneWidget);
      },
    );

    appTestWidgets('มีแต่บริการยกเลิกแล้ว summary card ต้องไม่แสดง', (
      tester,
    ) async {
      await pumpToSub(tester);

      await tester.tap(find.bySemanticsLabel('เพิ่ม${Lens.sub.label}'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'บริการยกเลิก');
      await tester.pump();
      await tester.ensureVisible(find.text('ยกเลิกแล้ว'));
      await tester.tap(find.text('ยกเลิกแล้ว'));
      await tester.pump();
      await tester.ensureVisible(find.text('บันทึก'));
      await tester.tap(find.text('บันทึก'));
      await tester.pumpAndSettle();

      expect(find.byType(SubscriptionSummaryCard), findsNothing);
      expect(find.text('บริการยกเลิก'), findsOneWidget);
    });

    appTestWidgets('กลับมา foreground ข้ามเดือนแล้ว summary ใช้วันนี้ใหม่', (
      tester,
    ) async {
      var now = DateTime(2026, 9, 30);
      final cubit = getIt<SubscriptionsCubit>();
      await cubit.create(
        name: 'รายวัน',
        category: SubCategory.other,
        billingCycle: BillingCycle.daily,
        price: 10,
        nextBillingDate: DateTime(2026, 9),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildLightTheme(),
          locale: const Locale('th'),
          home: Scaffold(
            body: BlocProvider.value(
              value: cubit..start(),
              child: SubPage(todayProvider: () => now),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ตัดเงินจริงในเดือนกันยายน'), findsOneWidget);
      // ต่ออัตโนมัติ: นับทุกวันของ ก.ย. ตั้งแต่วันเริ่ม รวมวันที่ผ่านไปแล้ว
      expect(
        find.descendant(
          of: find.byType(SubscriptionSummaryCard),
          matching: find.text('฿300'),
        ),
        findsOneWidget,
      );

      now = DateTime(2026, 10);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.text('ตัดเงินจริงในเดือนกันยายน'), findsNothing);
      expect(find.text('ตัดเงินจริงในเดือนตุลาคม'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SubscriptionSummaryCard),
          matching: find.text('฿310'),
        ),
        findsOneWidget,
      );
    });
  });
}
