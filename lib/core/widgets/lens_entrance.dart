import 'dart:async';

import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/count_up.dart';
import 'package:chronoshifts/core/widgets/rise_in.dart';
import 'package:flutter/widgets.dart';

/// ชิ้นที่ไล่ขึ้นทีละชิ้นตอนเข้า Lens ชิ้นที่เกินนี้ขึ้นพร้อมชิ้นสุดท้าย
///
/// รวมแล้ว 500ms ตามกติกา "สั้นไม่เกินครึ่งวินาที" ของ artboard "Motion ·
/// กดเล่นได้" รายการยาวหรือเลื่อนลงไปไกลจะได้ไม่รอนาน
const entranceSlots = 5;

/// ทุกครั้งที่เข้า Lens เนื้อหาไล่ขึ้นจากบนลงล่าง ([EntranceItem]) และตัวเลข
/// นับขึ้นจากศูนย์ ([CountUpText]) แบบเดียวกันทั้งแอป
///
/// shell เก็บทุก Lens ไว้ใน `IndexedStack` และปิด ticker ของ Lens ที่ไม่ได้
/// เห็น การกลับมาที่ Lens จึงเห็นเป็น `TickerMode` กลับมาเปิด ส่วนที่ไม่ได้อยู่
/// ใน Lens ใด เช่น หัวจอของ shell ใช้ [replay] แทน
///
/// ลดการเคลื่อนไหวแล้วทุกอย่างอยู่ที่ค่าจริงทันที
class LensEntrance extends StatefulWidget {
  const LensEntrance({
    required this.child,
    this.ready = true,
    this.replay,
    super.key,
  });

  /// ข้อมูลพร้อมวาดแล้ว — เข้า Lens ก่อนอ่านฐานข้อมูลเสร็จ จะเล่นตอนข้อมูลมาถึง
  /// ไม่งั้นเล่นจบไปตอนจอยังว่าง
  final bool ready;

  /// ค่าที่เปลี่ยนแล้วเล่นใหม่ เช่น มุมมองย่อยของ Time
  final Object? replay;
  final Widget child;

  /// ความคืบหน้า 0 → 1 ของตัวเลขที่นับขึ้น (`motionCount`) หรือ `null`
  /// ถ้าไม่ได้อยู่ใต้ [LensEntrance]
  static Animation<double>? countOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_EntranceScope>()?.count;

  @override
  State<LensEntrance> createState() => _LensEntranceState();
}

class _LensEntranceState extends State<LensEntrance>
    with TickerProviderStateMixin {
  // สร้างใน initState ไม่ใช่ late ที่สร้างตอนใช้ครั้งแรก ไม่งั้นหน้าที่ไม่เคย
  // เล่นจะสร้าง ticker ตอน dispose
  // (docs/troubleshooting/late-animation-controller-created-in-dispose.md)
  late final AnimationController _rise;
  late final AnimationController _count;
  late final CurvedAnimation _countCurve;

  /// Lens นี้เห็นอยู่หรือไม่ — `null` ก่อนรู้ครั้งแรก
  bool? _shown;

  @override
  void initState() {
    super.initState();
    _rise = AnimationController(
      vsync: this,
      duration: staggerTotal(entranceSlots),
      value: 1,
    );
    _count = AnimationController(vsync: this, duration: motionCount, value: 1);
    _countCurve = CurvedAnimation(parent: _count, curve: curveCount);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shown = TickerMode.valuesOf(context).enabled;
    if (shown && _shown != true && widget.ready) _play();
    _shown = shown;
  }

  @override
  void didUpdateWidget(LensEntrance oldWidget) {
    super.didUpdateWidget(oldWidget);
    // เรียกก่อน build ของเฟรมเดียวกัน ชิ้นแรกจึงเริ่มจากจางเลย ไม่กะพริบ
    if (_shown != true || !widget.ready) return;
    if (!oldWidget.ready || oldWidget.replay != widget.replay) _play();
  }

  void _play() {
    if (context.motion(motionPage) == Duration.zero) {
      _rise.value = 1;
      _count.value = 1;
      return;
    }
    unawaited(_rise.forward(from: 0));
    unawaited(_count.forward(from: 0));
  }

  @override
  void dispose() {
    _countCurve.dispose();
    _count.dispose();
    _rise.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _EntranceScope(rise: _rise, count: _countCurve, child: widget.child);
  }
}

class _EntranceScope extends InheritedWidget {
  const _EntranceScope({
    required this.rise,
    required this.count,
    required super.child,
  });

  final Animation<double> rise;
  final Animation<double> count;

  @override
  bool updateShouldNotify(_EntranceScope oldWidget) =>
      rise != oldWidget.rise || count != oldWidget.count;
}

/// ชิ้นลำดับที่ [index] ของการไล่ขึ้นตอนเข้า Lens
///
/// ไม่ได้อยู่ใต้ [LensEntrance] ก็วาด [child] ตรง ๆ
class EntranceItem extends StatelessWidget {
  const EntranceItem({required this.index, required this.child, super.key});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_EntranceScope>();
    if (scope == null) return child;
    return RiseIn(
      progress: staggerSlot(scope.rise, index, slots: entranceSlots),
      child: child,
    );
  }
}

/// ข้อความที่ตัวเลขข้างในนับขึ้นจากศูนย์ทุกครั้งที่เข้า Lens (`countUpText`)
///
/// จองที่เท่าข้อความจริงไว้ตลอด ระหว่างนับของรอบข้างจึงไม่ขยับ screen reader
/// ได้ยินค่าจริงเสมอ ไม่ได้อยู่ใต้ [LensEntrance] ก็เป็น `Text` ธรรมดา
class CountUpText extends StatelessWidget {
  const CountUpText(
    this.text, {
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
    super.key,
  });

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;

  Widget _text(String value) => Text(
    value,
    style: style,
    textAlign: textAlign,
    maxLines: maxLines,
    overflow: overflow,
    softWrap: softWrap,
  );

  @override
  Widget build(BuildContext context) {
    final count = LensEntrance.countOf(context);
    if (count == null) return _text(text);
    return AnimatedBuilder(
      animation: count,
      builder: (context, _) {
        final shown = countUpText(text, count.value);
        if (shown == text) return _text(text);
        return Semantics(
          label: text,
          child: ExcludeSemantics(
            child: Stack(
              alignment: switch (textAlign) {
                TextAlign.center => Alignment.topCenter,
                TextAlign.right => Alignment.topRight,
                TextAlign.end => AlignmentDirectional.topEnd,
                _ => AlignmentDirectional.topStart,
              },
              children: [
                Opacity(opacity: 0, child: _text(text)),
                _text(shown),
              ],
            ),
          ),
        );
      },
    );
  }
}
