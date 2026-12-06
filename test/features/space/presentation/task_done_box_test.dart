import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// ช่องติ๊กที่สลับสถานะเองเมื่อถูกแตะ เหมือนหน้าที่ได้รายการใหม่จาก stream
class _Host extends StatefulWidget {
  const _Host();

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  var _done = false;

  @override
  Widget build(BuildContext context) => TaskDoneBox(
    done: _done,
    accent: projectColors.first,
    taskTitle: 'ส่งแบบร่าง',
    onToggle: () => setState(() => _done = !_done),
  );
}

void main() {
  late List<String> haptics;

  setUp(() {
    haptics = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            haptics.add(call.arguments as String);
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
  });

  Future<void> pump(WidgetTester tester, {bool reduceMotion = false}) =>
      tester.pumpWidget(
        MaterialApp(
          theme: buildLightTheme(),
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduceMotion),
            child: const Scaffold(body: Center(child: _Host())),
          ),
        ),
      );

  // ตัวนอกสุดคือการเด้งของทั้งช่อง ตัวในคือ AnimatedScale ของเครื่องหมายถูก
  double scale(WidgetTester tester) => tester
      .widget<ScaleTransition>(
        find
            .descendant(
              of: find.byType(TaskDoneBox),
              matching: find.byType(ScaleTransition),
            )
            .first,
      )
      .scale
      .value;

  testWidgets('ช่องติ๊กเป็นสี่เหลี่ยมมุมมนตาม token', (tester) async {
    await pump(tester);

    final box = tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byType(TaskDoneBox),
        matching: find.byType(AnimatedContainer),
      ),
    );
    final decoration = box.decoration! as BoxDecoration;
    expect(decoration.shape, BoxShape.rectangle);
    expect(decoration.borderRadius, BorderRadius.circular(radiusCheckbox));
  });

  testWidgets('ติ๊กแล้วช่องเด้ง และสั่นแบบ lightImpact', (tester) async {
    await pump(tester);
    expect(scale(tester), 1);

    await tester.tap(find.byType(TaskDoneBox));
    await tester.pump();
    await tester.pump(motionTick * 0.3);
    expect(scale(tester), isNot(1));
    expect(haptics, ['HapticFeedbackType.lightImpact']);

    await tester.pumpAndSettle();
    expect(scale(tester), 1);

    // ยกเลิกติ๊กไม่เด้ง สั่นแบบเลือกปกติ
    await tester.tap(find.byType(TaskDoneBox));
    await tester.pump();
    expect(scale(tester), 1);
    expect(haptics.last, 'HapticFeedbackType.selectionClick');
  });

  testWidgets('ลดการเคลื่อนไหว ไม่เด้งและไม่สั่น', (tester) async {
    await pump(tester, reduceMotion: true);

    await tester.tap(find.byType(TaskDoneBox));
    await tester.pump();

    expect(scale(tester), 1);
    expect(haptics, isEmpty);
    // ช่องเป็นสีเต็มและเครื่องหมายถูกขึ้นเต็มขนาดตั้งแต่เฟรมนี้
    expect(tester.hasRunningAnimations, isFalse);
    final check = tester.widget<ScaleTransition>(
      find
          .ancestor(
            of: find.byIcon(Icons.check_rounded),
            matching: find.byType(ScaleTransition),
          )
          .first,
    );
    expect(check.scale.value, 1);
  });

  testWidgets('ปิดหน้าระหว่างช่องกำลังเด้ง ไม่มีอะไรค้าง', (tester) async {
    await pump(tester);

    await tester.tap(find.byType(TaskDoneBox));
    await tester.pump();
    await tester.pump(motionTick * 0.4);
    expect(tester.hasRunningAnimations, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });
}
