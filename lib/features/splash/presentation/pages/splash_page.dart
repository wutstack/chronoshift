import 'dart:async';

import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// หน้าเปิดแอป: จุดเขียว/น้ำเงินเต้น แล้วพาเข้า Today เอง
///
/// เป็นหน้าจริงของ Flutter ไม่ใช่ native splash เพราะมันต้องเล่นอนิเมชัน
/// และต่อไปจะใช้ช่วงนี้ทำงานตอนเปิดแอป (เปิดฐานข้อมูล) ระหว่างที่ผู้ใช้ดูอยู่
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  /// เวลาที่เริ่มจางออก
  static const Duration fadeStart = splashFadeStart;

  /// เวลาที่พาไปหน้า Today — ตอนจางออกจบ
  static final Duration total = splashFadeStart + motionSplashFade;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: motionSplashPulse,
  );
  Timer? _fadeTimer;
  Timer? _leaveTimer;
  bool _leaving = false;
  bool _scheduled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_scheduled) return;
    _scheduled = true;

    // ผู้ใช้ที่ปิดอนิเมชันไม่ควรถูกบังคับให้รอดูมัน
    if (context.motion(motionSplashPulse) == Duration.zero) {
      _leaveTimer = Timer(Duration.zero, _leave);
      return;
    }

    unawaited(_pulse.repeat());
    _fadeTimer = Timer(SplashPage.fadeStart, () {
      if (mounted) setState(() => _leaving = true);
    });
    _leaveTimer = Timer(SplashPage.total, _leave);
  }

  void _leave() {
    if (!mounted) return;
    context.go(Lens.today.path);
  }

  @override
  void dispose() {
    _fadeTimer?.cancel();
    _leaveTimer?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: t.bg,
      body: AnimatedOpacity(
        opacity: _leaving ? 0 : 1,
        duration: motionSplashFade,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _PulsingDot(color: spaceAccent.hex, animation: _pulse),
                  const SizedBox(width: 16),
                  Text(
                    '/',
                    style: text.headlineMedium!.copyWith(
                      fontWeight: FontWeight.w300,
                      color: t.ink3,
                    ),
                  ),
                  const SizedBox(width: 16),
                  _PulsingDot(
                    color: timeAccent.hex,
                    animation: _pulse,
                    phase: 0.25,
                  ),
                ],
              ),
              const SizedBox(height: 26),
              Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(text: 'Chrono'),
                    TextSpan(
                      text: 'Shift',
                      style: TextStyle(color: t.inkOf(timeAccent)),
                    ),
                  ],
                ),
                style: text.headlineMedium,
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  'งานและเวลา ในมุมมองเดียว',
                  textAlign: TextAlign.center,
                  style: text.bodySmall!.copyWith(color: t.ink2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// จุดสีพร้อมวงกระเพื่อมรอบตัว
class _PulsingDot extends StatelessWidget {
  const _PulsingDot({
    required this.color,
    required this.animation,
    this.phase = 0,
  });

  final Color color;
  final Animation<double> animation;

  /// เลื่อนจังหวะให้จุดสองจุดไม่เต้นพร้อมกัน
  final double phase;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 34,
      height: 34,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, child) {
          final v = (animation.value + phase) % 1.0;
          return Stack(
            alignment: Alignment.center,
            // วงกระเพื่อมขยายเกินกรอบ 34px ถ้าปล่อยให้ Stack คลิปจะกลายเป็น
            // สี่เหลี่ยมค่อย ๆ โผล่แทนที่จะเป็นวงกลมกระจายออก
            clipBehavior: Clip.none,
            children: [
              Opacity(
                opacity: (1 - v) * 0.35,
                child: Transform.scale(
                  scale: 1 + v * 1.2,
                  child: child,
                ),
              ),
              child!,
            ],
          );
        },
        child: DecoratedBox(
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: const SizedBox(width: 34, height: 34),
        ),
      ),
    );
  }
}
