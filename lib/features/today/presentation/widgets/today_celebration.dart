import 'dart:math' as math;

import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

/// ช่วงที่สติกเกอร์เด้งบนเส้นเวลาของพลุ
final _stickerPop = Interval(
  celebrateStickerDelay.inMicroseconds / motionCelebrate.inMicroseconds,
  (celebrateStickerDelay + motionCelebrateSticker).inMicroseconds /
      motionCelebrate.inMicroseconds,
);

/// สติกเกอร์ตัวใหญ่ไม่ขยายเกินนี้ — เหมือนตัวเลขเด่นของ Today
const _maxTextScale = 1.3;

/// สติกเกอร์เอียงตอนเริ่มเด้ง และตอนนิ่งแล้ว (องศา ตาม artboard)
const _startTilt = -14.0;
const _restTilt = -4.0;

/// สติกเกอร์เริ่มเด้งจากขนาดนี้
const _startScale = 0.4;

/// สติกเกอร์ "เคลียร์งานวันนี้ครบแล้ว!" พร้อมพลุกระดาษ วางในที่ของหมวดงาน
/// วันนี้ (artboard "Motion · กดเล่นได้")
///
/// [burst] วิ่งจาก 0 ถึง 1 ใน [motionCelebrate] ตอนผู้ใช้ติ๊กงานสุดท้าย พลุพุ่ง
/// ออกจากกลางสติกเกอร์แล้วจาง สติกเกอร์เด้งตามหลังเล็กน้อยแล้วค้างอยู่
/// ลดการเคลื่อนไหวแล้ว [burst] อยู่ที่ 1 ตั้งแต่แรก: ไม่มีพลุ สติกเกอร์อยู่ที่
/// ขนาดจริงทันที
class TodayCelebration extends StatelessWidget {
  const TodayCelebration({
    required this.burst,
    required this.announce,
    super.key,
  });

  /// คำที่ screen reader อ่าน
  static const label = 'เคลียร์งานวันนี้ครบแล้ว ไปพักได้เลย';

  /// จำนวนชิ้นของพลุกระดาษ
  static const pieceCount = 24;

  final Animation<double> burst;

  /// ประกาศให้ screen reader ฟังทันทีที่ขึ้น (live region) — หน้า Today เปิด
  /// เฉพาะเฟรมแรกของการฉลอง สติกเกอร์ที่ถูกวาดใหม่ทีหลัง เช่น เลื่อนออกไปไกล
  /// แล้วกลับมา จะได้ไม่ประกาศซ้ำ
  final bool announce;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      liveRegion: announce,
      label: label,
      child: ExcludeSemantics(
        child: Padding(
          // ด้านบนเว้นเท่าระยะระหว่างแถวงาน 10 บวกที่ให้มุมของสติกเกอร์ที่เอียง
          padding: const EdgeInsets.only(top: 18, bottom: 8),
          child: Stack(
            alignment: Alignment.center,
            // พลุพุ่งออกนอกกรอบของสติกเกอร์
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: CustomPaint(painter: ConfettiPainter(burst)),
                  ),
                ),
              ),
              AnimatedBuilder(
                animation: burst,
                builder: (context, child) {
                  final pop = curveCelebrateSticker.transform(
                    _stickerPop.transform(burst.value),
                  );
                  final tilt = _startTilt + (_restTilt - _startTilt) * pop;
                  return Opacity(
                    opacity: pop.clamp(0.0, 1.0),
                    child: Transform.rotate(
                      angle: tilt * math.pi / 180,
                      child: Transform.scale(
                        scale: _startScale + (1 - _startScale) * pop,
                        child: child,
                      ),
                    ),
                  );
                },
                child: const _Sticker(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Sticker extends StatelessWidget {
  const _Sticker();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final title = text.headlineSmall!.copyWith(
      fontWeight: FontWeight.w800,
      color: t.inkOnAccent,
    );

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxTextScale,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: spaceAccent.hex,
          borderRadius: BorderRadius.circular(radiusButton),
          boxShadow: t.shadowCard,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // สองชิ้นต่อกัน จอแคบหรือตัวอักษรใหญ่จะขึ้นบรรทัดใหม่ที่รอยต่อนี้
              // ไม่หักกลางคำ (docs/troubleshooting/
              // thai-text-squeezed-beside-controls.md)
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  Text('เคลียร์งานวันนี้', style: title),
                  Text('ครบแล้ว!', style: title),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                'ไปพักได้เลย',
                textAlign: TextAlign.center,
                style: text.bodyMedium!.copyWith(
                  fontWeight: FontWeight.w600,
                  color: t.inkOnAccent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// พลุกระดาษ [TodayCelebration.pieceCount] ชิ้นที่พุ่งออกจากกลางกรอบ
///
/// ทิศ ระยะ ขนาด และการหมุนของแต่ละชิ้นตายตัวตามสูตรของ artboard ไม่สุ่ม
/// ภาพจึงเหมือนกันทุกครั้งและเทสต์ได้ วาดเฉพาะระหว่างที่ [burst] ยังไม่ถึง 1
class ConfettiPainter extends CustomPainter {
  ConfettiPainter(this.burst) : super(repaint: burst);

  final Animation<double> burst;

  static final _pieces = List<_Piece>.unmodifiable([
    for (var i = 0; i < TodayCelebration.pieceCount; i++) _Piece.at(i),
  ]);

  @override
  void paint(Canvas canvas, Size size) {
    final progress = burst.value;
    if (progress >= 1) return;
    final fly = curveCelebrate.transform(progress);
    final alpha = 1 - curveCelebrateFade.transform(progress);
    final center = size.center(Offset.zero);
    final paint = Paint();

    for (final piece in _pieces) {
      paint.color = piece.color.withValues(alpha: alpha);
      canvas
        ..save()
        ..translate(
          center.dx + piece.travel.dx * fly,
          center.dy + piece.travel.dy * fly,
        )
        ..rotate(piece.spin * fly)
        ..drawRRect(piece.shape, paint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(ConfettiPainter oldDelegate) =>
      oldDelegate.burst != burst;
}

/// ชิ้นกระดาษหนึ่งชิ้น: ระยะที่พุ่งจากจุดกลาง มุมที่หมุนจนจบ รูปร่าง และสี
class _Piece {
  const _Piece({
    required this.travel,
    required this.spin,
    required this.shape,
    required this.color,
  });

  /// ชิ้นลำดับที่ [i] — กระจายรอบวง ระยะไม่เท่ากัน พุ่งกว้างกว่าสูงและเยื้อง
  /// ขึ้นเล็กน้อย สลับเส้นยาวกับสี่เหลี่ยมจัตุรัส
  factory _Piece.at(int i) {
    final angle =
        i / TodayCelebration.pieceCount * 2 * math.pi + (i % 3) * 0.2;
    final distance = 70 + (i * 37) % 60;
    final size = i.isOdd ? const Size(8, 8) : const Size(12, 4);
    return _Piece(
      travel: Offset(
        math.cos(angle) * distance * 1.4,
        math.sin(angle) * distance * 0.8 - 14,
      ),
      spin: ((i * 47) % 360 + 180) * math.pi / 180,
      shape: RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset.zero,
          width: size.width,
          height: size.height,
        ),
        const Radius.circular(2),
      ),
      color: confettiColors[i % confettiColors.length],
    );
  }

  final Offset travel;
  final double spin;
  final RRect shape;
  final Color color;
}
