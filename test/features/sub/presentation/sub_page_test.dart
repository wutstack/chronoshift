import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/rise_in.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/presentation/cubit/subscriptions_cubit.dart';
import 'package:chronoshifts/features/sub/presentation/pages/sub_page.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_card.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_summary_card.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

class _MockSubscriptionsCubit extends MockCubit<SubscriptionsState>
    implements SubscriptionsCubit {}

/// ศุกร์ 4 ธ.ค. 2569 — วันเดียวกับ artboard "Sub"
final _today = DateTime(2026, 12, 4);
final _utc = DateTime.utc(2026);

Subscription _sub(
  String name,
  DateTime next, {
  SubCategory category = SubCategory.entertain,
  BillingCycle cycle = BillingCycle.monthly,
  bool autoRenew = true,
  SubscriptionStatus status = SubscriptionStatus.active,
}) => Subscription(
  id: name,
  name: name,
  category: category,
  billingCycle: cycle,
  price: 100,
  nextBillingDate: next,
  autoRenew: autoRenew,
  status: status,
  createdAt: _utc,
  updatedAt: _utc,
);

/// ชุดเดียวกับ Android smoke: วันเดียวกันหลายตัว รายปีข้ามปี ปิดต่ออายุที่
/// เลยกำหนด รายวัน และยกเลิกแล้ว
final List<Subscription> _services = [
  _sub('Netflix', DateTime(2026, 12, 4)),
  _sub(
    'ฟิตเนส',
    DateTime(2026, 10),
    category: SubCategory.fitness,
    cycle: BillingCycle.daily,
  ),
  _sub('YouTube', DateTime(2026, 12, 5)),
  _sub('Spotify', DateTime(2026, 12, 5), category: SubCategory.music),
  _sub('iCloud+', DateTime(2026, 12, 7), category: SubCategory.cloud),
  _sub('Notion', DateTime(2026, 11, 18), category: SubCategory.work),
  _sub(
    'Canva Pro',
    DateTime(2026, 3, 15),
    category: SubCategory.work,
    cycle: BillingCycle.yearly,
  ),
  _sub(
    'หนังสือพิมพ์',
    DateTime(2026, 12),
    category: SubCategory.learn,
    autoRenew: false,
  ),
  _sub('Disney+', DateTime(2026, 12, 20), status: SubscriptionStatus.cancelled),
];

/// หัววันตามลำดับบนจอ
const _headings = [
  'เลยกำหนด 3 วัน',
  'วันนี้ · ศ. 4 ธ.ค.',
  'พรุ่งนี้ · ส. 5 ธ.ค.',
  'อีก 3 วัน · จ. 7 ธ.ค.',
  '18 ธ.ค.',
  '15 มี.ค. 2570',
];

Future<_MockSubscriptionsCubit> _pumpPage(
  WidgetTester tester, {
  List<Subscription>? subscriptions,
  DateTime Function()? today,
  ThemeData? theme,
  bool reduceMotion = false,
  bool settle = true,
  Stream<SubscriptionsState>? later,
  ValueListenable<bool>? shown,
}) async {
  // จอสูงพอให้ทุกชิ้นถูกสร้าง ListView สร้างเฉพาะที่อยู่ในจอ
  tester.view
    ..physicalSize = const Size(800, 4000)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = _MockSubscriptionsCubit();
  whenListen(
    cubit,
    later ?? const Stream<SubscriptionsState>.empty(),
    initialState: later == null
        ? SubscriptionsState.loaded(subscriptions ?? _services)
        : const SubscriptionsState.loading(),
  );
  final page = SubPage(todayProvider: today ?? () => _today);

  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? buildLightTheme(),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: reduceMotion),
          child: Scaffold(
            body: BlocProvider<SubscriptionsCubit>.value(
              value: cubit,
              child: shown == null
                  ? page
                  : ValueListenableBuilder<bool>(
                      valueListenable: shown,
                      builder: (context, value, child) =>
                          TickerMode(enabled: value, child: child!),
                      child: page,
                    ),
            ),
          ),
        ),
      ),
    ),
  );
  if (settle) await tester.pumpAndSettle();
  return cubit;
}

/// ความทึบของแต่ละชิ้นที่ค่อย ๆ ขึ้น ตามลำดับบนจอ
List<double> _opacities(WidgetTester tester) => [
  for (final rise in tester.widgetList<RiseIn>(find.byType(RiseIn)))
    rise.progress.value,
];

void main() {
  setUpAll(() async {
    await initializeDateFormatting('th');
    registerFallbackValue(_services.first);
  });

  group('หมวดตัดเงินถัดไป', () {
    testWidgets('หัววันเรียงตามวันตัดเงิน คำตาม spec ทุกช่วง', (tester) async {
      await _pumpPage(tester);

      final tops = [
        for (final heading in _headings)
          tester.getTopLeft(find.text(heading)).dy,
      ];
      expect(tops, orderedEquals([...tops]..sort()));
      // ต่ออัตโนมัติที่เลยวันที่บันทึกไว้อยู่ที่รอบที่เลื่อนแล้ว
      expect(find.text('18 พ.ย.'), findsNothing);
    });

    testWidgets('บริการวันเดียวกันอยู่ใต้หัวเดียวกัน เรียงตามชื่อ', (
      tester,
    ) async {
      await _pumpPage(tester);

      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      expect(find.text('พรุ่งนี้ · ส. 5 ธ.ค.'), findsOneWidget);
      expect(top('Spotify'), greaterThan(top('พรุ่งนี้ · ส. 5 ธ.ค.')));
      expect(top('YouTube'), greaterThan(top('Spotify')));
      expect(top('YouTube'), lessThan(top('อีก 3 วัน · จ. 7 ธ.ค.')));
      // รายวันที่ต่ออัตโนมัติตัดทุกวัน อยู่ใต้วันนี้
      expect(top('ฟิตเนส'), greaterThan(top('วันนี้ · ศ. 4 ธ.ค.')));
      expect(top('ฟิตเนส'), lessThan(top('พรุ่งนี้ · ส. 5 ธ.ค.')));
    });

    testWidgets('ป้ายนับนับทุกบริการที่ใช้งาน คำบรรยาย และไม่มีหมวดเดิม', (
      tester,
    ) async {
      await _pumpPage(tester);

      final row = find
          .ancestor(of: find.text('ตัดเงินถัดไป'), matching: find.byType(Row))
          .first;
      expect(
        find.descendant(of: row, matching: find.text('8')),
        findsOneWidget,
      );
      expect(
        find.text('ทุกบริการที่ใช้งานอยู่ เรียงตามวันที่จะตัด⁠เงิน'),
        findsOneWidget,
      );
      expect(find.text('กำลังใช้งาน'), findsNothing);
      // การ์ดสรุปอยู่บนสุด และไม่มีบรรทัด "ตัดเงินถัดไป" เดี่ยวแล้ว
      expect(
        find.descendant(
          of: find.byType(SubscriptionSummaryCard),
          matching: find.textContaining('ตัดเงินถัดไป'),
        ),
        findsNothing,
      );
    });

    testWidgets('หัวหมวดเป็น heading ระดับ 2 หัววันระดับ 3 อ่านวันเต็ม', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pumpPage(tester);

      final section = tester.getSemantics(
        find.bySemanticsLabel('ตัดเงินถัดไป 8 รายการ'),
      );
      expect(section, isSemantics(isHeader: true));
      expect(section.getSemanticsData().headingLevel, 2);

      for (final label in const [
        'เลยกำหนด 3 วัน วันอังคารที่ 1 ธันวาคม 2569',
        'วันนี้ วันศุกร์ที่ 4 ธันวาคม 2569',
        'พรุ่งนี้ วันเสาร์ที่ 5 ธันวาคม 2569',
        'อีก 3 วัน วันจันทร์ที่ 7 ธันวาคม 2569',
        'วันศุกร์ที่ 18 ธันวาคม 2569',
        'วันจันทร์ที่ 15 มีนาคม 2570',
      ]) {
        final node = tester.getSemantics(find.bySemanticsLabel(label));
        expect(node, isSemantics(isHeader: true), reason: label);
        expect(node.getSemanticsData().headingLevel, 3, reason: label);
      }

      final cancelled = tester.getSemantics(
        find.bySemanticsLabel('ยกเลิกแล้ว 1 รายการ'),
      );
      expect(cancelled.getSemanticsData().headingLevel, 2);
      semantics.dispose();
    });

    testWidgets('คำบรรยายของหมวดมีกรอบของตัวเอง ไม่คลุมหัวหมวด', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pumpPage(tester);

      final subtitle = find.textContaining('ทุกบริการที่ใช้งานอยู่');
      final node = tester.getSemantics(subtitle);
      expect(node.label, startsWith('ทุกบริการที่ใช้งานอยู่'));
      expect(node.rect.height, lessThan(tester.getSize(subtitle).height + 1));
      semantics.dispose();
    });

    testWidgets('การ์ดใต้หัววันเป็นโหนดของตัวเอง ไม่รวมกับหัววัน', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pumpPage(tester);

      final card = tester.getSemantics(find.text('Notion'));
      expect(card.label, isNot(contains('18')));
      expect(card, isSemantics(isButton: true));
      semantics.dispose();
    });

    for (final (name, theme) in [
      ('สว่าง', buildLightTheme()),
      ('มืด', buildDarkTheme()),
    ]) {
      testWidgets('ธีม$name: วันนี้สี Sub เลยกำหนดสีนัดชน ไกลออกไปสีรอง', (
        tester,
      ) async {
        final t = theme.extension<AppTokens>()!;
        await _pumpPage(tester, theme: theme);

        Color inkOf(String heading) =>
            tester.widget<Text>(find.text(heading)).style!.color!;
        expect(inkOf('เลยกำหนด 3 วัน'), t.statusOverdueFg);
        expect(inkOf('วันนี้ · ศ. 4 ธ.ค.'), t.accentInk(subAccent));
        expect(inkOf('พรุ่งนี้ · ส. 5 ธ.ค.'), t.ink);
        expect(inkOf('อีก 3 วัน · จ. 7 ธ.ค.'), t.ink);
        expect(inkOf('18 ธ.ค.'), t.ink2);

        // จุดบนเส้นเวลา: สีเดียวกับคำบนหัว ส่วนไกลออกไปเป็นสีขอบตัวควบคุม
        final dots = [
          for (final box in tester.widgetList<Container>(
            find.byType(Container),
          ))
            if (box.decoration case BoxDecoration(
              shape: BoxShape.circle,
              :final color?,
            ))
              color,
        ];
        expect(dots, [
          t.statusOverdueFg,
          t.accentInk(subAccent),
          t.ink,
          t.ink,
          t.controlBorder,
          t.controlBorder,
        ]);

        // การ์ดของกลุ่มวันนี้เท่านั้นที่มีขอบสี Sub
        final highlighted = tester
            .widgetList<SubscriptionCard>(find.byType(SubscriptionCard))
            .where((card) => card.highlighted)
            .map((card) => card.subscription.name);
        expect(highlighted, unorderedEquals(['Netflix', 'ฟิตเนส']));
      });
    }

    testWidgets('มีแต่บริการที่ยกเลิก ไม่มีหมวดตัดเงินถัดไปและการ์ดสรุป', (
      tester,
    ) async {
      await _pumpPage(tester, subscriptions: [_services.last]);

      expect(find.text('ตัดเงินถัดไป'), findsNothing);
      expect(find.byType(SubscriptionSummaryCard), findsNothing);
      expect(find.text('ยกเลิกแล้ว'), findsOneWidget);
      expect(find.text('Disney+'), findsOneWidget);
    });

    testWidgets('แตะการ์ดแล้วเปิดฟอร์มแก้ไขของบริการนั้น', (tester) async {
      await _pumpPage(tester);

      await tester.tap(find.text('Spotify'));
      await tester.pumpAndSettle();

      expect(find.text('บันทึกการแก้ไข'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        'Spotify',
      );
    });

    testWidgets(
      'บันทึกจากฟอร์มแก้ไขส่งบริการก่อนแก้ไปด้วย ให้จำวันตัดเงินล่าสุดได้',
      (tester) async {
        final cubit = await _pumpPage(tester);
        when(
          () => cubit.update(any(), previous: any(named: 'previous')),
        ).thenAnswer((_) async {});
        final spotify = _services.singleWhere((s) => s.name == 'Spotify');

        await tester.tap(find.text('Spotify'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('ต่ออายุอัตโนมัติ'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('บันทึกการแก้ไข'));
        await tester.pumpAndSettle();

        final captured = verify(
          () => cubit.update(
            captureAny(),
            previous: captureAny(named: 'previous'),
          ),
        ).captured;
        final saved = captured[0] as Subscription;
        expect(saved.id, spotify.id);
        expect(saved.autoRenew, isFalse);
        expect(captured[1], spotify);
      },
    );

    testWidgets('แตะการ์ดที่ยกเลิกแล้วก็เปิดฟอร์มแก้ไขได้', (tester) async {
      await _pumpPage(tester);

      await tester.tap(find.text('Disney+'));
      await tester.pumpAndSettle();

      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        'Disney+',
      );
    });

    testWidgets('ข้ามเที่ยงคืนแล้วกลับมา หัววันคำนวณจากวันนี้ใหม่', (
      tester,
    ) async {
      var now = _today;
      await _pumpPage(tester, today: () => now);
      expect(find.text('วันนี้ · ศ. 4 ธ.ค.'), findsOneWidget);

      now = DateTime(2026, 12, 5);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.text('วันนี้ · ส. 5 ธ.ค.'), findsOneWidget);
      expect(find.text('เลยกำหนด 4 วัน'), findsOneWidget);
      // Netflix ต่ออัตโนมัติ รอบ 4 ธ.ค. ผ่านไปแล้ว เลื่อนไปเดือนหน้า
      expect(find.text('4 ม.ค. 2570'), findsOneWidget);
    });
  });

  group('รายการค่อย ๆ ขึ้น', () {
    testWidgets('เปิดหน้าแล้วไล่ขึ้นทีละชิ้นตาม motionPage', (tester) async {
      await _pumpPage(tester, settle: false);

      // เฟรมแรก: ทุกชิ้นยังจาง
      expect(_opacities(tester).every((value) => value < 1), isTrue);

      await tester.pump(motionPage ~/ 2);
      final mid = _opacities(tester);
      expect(mid.first, greaterThan(mid[3]), reason: 'ชิ้นแรกนำหน้า');

      await tester.pump(staggerTotal(SubPage.enterSlots));
      expect(_opacities(tester).every((value) => value == 1), isTrue);
    });

    test('ไล่ขึ้นทั้งหมดไม่เกินครึ่งวินาที', () {
      expect(
        staggerTotal(SubPage.enterSlots),
        lessThanOrEqualTo(const Duration(milliseconds: 500)),
      );
    });

    testWidgets('ลดการเคลื่อนไหวแล้วขึ้นครบตั้งแต่เฟรมแรก', (tester) async {
      await _pumpPage(tester, reduceMotion: true, settle: false);

      expect(_opacities(tester).every((value) => value == 1), isTrue);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('เปิดก่อนโหลดเสร็จ เล่นตอนรายการมาถึง', (tester) async {
      final states = StreamController<SubscriptionsState>();
      addTearDown(states.close);
      await _pumpPage(tester, later: states.stream, settle: false);
      await tester.pump(staggerTotal(SubPage.enterSlots) * 2);

      states.add(SubscriptionsState.loaded(_services));
      await tester.pump();
      await tester.pump();

      expect(find.text('Netflix'), findsOneWidget);
      expect(_opacities(tester).first, lessThan(1));
      await tester.pumpAndSettle();
      expect(_opacities(tester).every((value) => value == 1), isTrue);
    });

    testWidgets('กลับมาเปิด Sub อีกครั้งแล้วเล่นใหม่', (tester) async {
      final shown = ValueNotifier(true);
      addTearDown(shown.dispose);
      await _pumpPage(tester, shown: shown);
      expect(_opacities(tester).every((value) => value == 1), isTrue);

      shown.value = false;
      await tester.pump();
      shown.value = true;
      await tester.pump();

      expect(_opacities(tester).first, lessThan(1));
      await tester.pumpAndSettle();
      expect(_opacities(tester).every((value) => value == 1), isTrue);
    });

    testWidgets('ลดการเคลื่อนไหวแล้วกลับมาเปิดอีกครั้ง ไม่เล่น', (
      tester,
    ) async {
      final shown = ValueNotifier(true);
      addTearDown(shown.dispose);
      await _pumpPage(tester, shown: shown, reduceMotion: true);

      shown.value = false;
      await tester.pump();
      shown.value = true;
      await tester.pump();

      expect(_opacities(tester).every((value) => value == 1), isTrue);
    });

    testWidgets('ปิดหน้าระหว่างที่ยังขึ้นไม่เสร็จ ไม่มีอะไรค้าง', (
      tester,
    ) async {
      await _pumpPage(tester, settle: false);
      await tester.pump(motionStagger);

      await tester.pumpWidget(const SizedBox.shrink());

      expect(tester.takeException(), isNull);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('screen reader อ่านรายการได้ทันทีไม่ต้องรอให้จางเสร็จ', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pumpPage(tester, settle: false);

      expect(find.bySemanticsLabel('ตัดเงินถัดไป 8 รายการ'), findsOneWidget);
      await tester.pumpAndSettle();
      semantics.dispose();
    });
  });
  group('ลูกศรหมวดยกเลิกแล้ว', () {
    double turns(WidgetTester tester) => tester
        .widget<RotationTransition>(
          find.ancestor(
            of: find.byIcon(Icons.expand_more_rounded),
            matching: find.byType(RotationTransition),
          ),
        )
        .turns
        .value;

    testWidgets('ลดการเคลื่อนไหว ยุบแล้วลูกศรชี้ข้างทันที', (tester) async {
      await _pumpPage(tester, reduceMotion: true);
      expect(turns(tester), 0);

      await tester.tap(find.text('ยกเลิกแล้ว'));
      await tester.pump();

      expect(turns(tester), -0.25);
      expect(find.text('Disney+'), findsNothing);
    });

    testWidgets('ปิดหน้าระหว่างลูกศรหมุน ไม่มีอะไรค้าง', (tester) async {
      await _pumpPage(tester);

      await tester.tap(find.text('ยกเลิกแล้ว'));
      await tester.pump();
      await tester.pump(motionPage * 0.4);
      expect(turns(tester), inExclusiveRange(-0.25, 0));

      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    });
  });
}
