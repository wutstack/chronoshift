import 'dart:math' as math;

import 'package:chronoshifts/core/domain/day_time.dart';
import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/utils/thai_money_format.dart';
import 'package:chronoshifts/core/widgets/lens_entrance.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:chronoshifts/features/today/domain/today_digest.dart';
import 'package:chronoshifts/features/today/presentation/widgets/today_watermark.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// กล่องตัวเลขใต้หัวข้อของ Today — งานวันนี้ นัดหมาย และใกล้ตัดเงิน
///
/// ตัวเลขทุกตัวมาจาก [TodayDigest] แตะกล่องแล้วไปที่เดียวกับหัวหมวดของมัน
/// แต่ละกล่องอ่านออกเสียงเป็นประโยคเดียว ไม่ใช่ตัวเลขลอย ๆ ตามด้วยป้าย
/// ตัวเลขนับขึ้นทุกครั้งที่เข้า Today (`CountUpText`)
///
/// กล่องไม่ปล่อยที่ว่าง (เจ้าของงานเลือกแบบ B 2026-12-06): กล่องงานบอกชื่องาน
/// แรก ๆ เท่าที่พอ เมื่อซ่อน Sub กล่องนัดสูงเท่ากล่องงานจึงบอกเวลากับชื่อนัด
/// ที่ยังไม่จบด้วย ทุกกล่องมีลูกศรมุมขวาบนบอกว่าแตะได้ และไอคอนของ Lens
/// ([TodayWatermark]) ขนาดเดียวกันมุมขวาล่างเป็นพื้นหลัง ซ่อน Sub แล้วกล่อง
/// สูงตามเนื้อ ไม่บังคับสูงสองแถว (เจ้าของงานขอหลังเห็นบนเครื่อง 2026-12-06)
/// แถบเวลาของวันที่เคยอยู่ในกล่องนัดเอาออกแล้ว ไม่มีเวลากำกับจึงอ่าน
/// ไม่รู้เรื่อง
///
/// สองคอลัมน์เมื่อตัวเลขและป้ายของทุกกล่องพออยู่บรรทัดเดียวในครึ่งความกว้าง
/// ไม่พอให้เรียงเป็นคอลัมน์เดียว เพราะคำไทยในช่องแคบจะหักกลางคำ
class TodayBento extends StatelessWidget {
  const TodayBento({
    required this.digest,
    required this.showCharges,
    required this.onOpenTasks,
    required this.onOpenEvents,
    required this.onOpenCharges,
    super.key,
  });

  final TodayDigest digest;

  /// ซ่อน Sub แล้วไม่มีกล่องใกล้ตัดเงิน
  final bool showCharges;

  final VoidCallback onOpenTasks;
  final VoidCallback onOpenEvents;
  final VoidCallback onOpenCharges;

  static const _gap = 10.0;

  /// กล่องงานวันนี้สูงสองแถว ตามดีไซน์
  static const _tallTileHeight = 210.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final next = digest.nextEvent;
    final overdue = digest.overdueTaskCount;
    final taskTotal = digest.tasks.total;
    final eventTotal = digest.events.length;
    final nextLabel = next == null
        ? null
        : next.ongoing
        ? 'กำลังเกิดขึ้น'
        : formatDayTime(next.item.event.start);

    final tasks = _TileSpec(
      fill: spaceAccent.hex,
      ink: t.inkOnAccent,
      label: 'งานวันนี้',
      value: '$taskTotal',
      big: true,
      glyph: Icons.check_rounded,
      watermark: Lens.space.icon,
      badge: overdue > 0 ? 'เลยกำหนด $overdue' : null,
      peek: [
        for (final row in digest.tasks.items)
          _PeekTask(title: row.task.title, ink: t.inkOnAccent),
      ],
      semantics:
          'งานวันนี้ $taskTotal งาน'
          '${overdue > 0 ? ' เลยกำหนด $overdue งาน' : ''}',
      onTap: onOpenTasks,
    );
    final events = _TileSpec(
      fill: t.raised,
      ink: t.ink,
      valueInk: t.inkOf(timeAccent),
      secondaryInk: t.ink2,
      shadow: t.shadowCard,
      label: 'นัดหมาย',
      value: '$eventTotal',
      watermark: Lens.time.icon,
      // ซ่อน Sub แล้วกล่องนัดสูงเท่ากล่องงาน ใช้หน้าตาเดียวกัน (ไอคอนบนซ้าย
      // รายการนัดตรงกลาง ตัวเลขใหญ่ล่างซ้าย) สองกล่องสมมาตร ไม่เหลือที่ว่าง
      // (เจ้าของงานติว่ากล่องนัดยังว่างกลางกล่อง 2026-12-06)
      big: !showCharges,
      glyph: Lens.time.icon,
      glyphInk: timeAccent.hex,
      inlineNote: true,
      // กล่องใหญ่บอกนัดที่ยังไม่จบเป็นรายการอยู่แล้ว ไม่มีบรรทัดป้ายใต้ชื่อ
      // ตัวเลขจึงอยู่แนวเดียวกับตัวเลขของกล่องงานข้าง ๆ
      note: showCharges
          ? switch (next) {
              null => 'ไม่มีนัดเหลือ',
              _ when next.ongoing => 'กำลังเกิดขึ้น',
              _ => 'ถัดไป $nextLabel',
            }
          : null,
      peek: [
        for (final item in digest.upcomingEvents)
          _PeekEvent(
            time: formatDayTime(item.event.start),
            title: item.event.title,
          ),
        if (digest.upcomingEvents.isEmpty) const _PeekNote('ไม่มีนัดเหลือ'),
      ],
      semantics:
          'นัดหมาย $eventTotal นัด '
          '${switch (next) {
            null => 'ไม่มีนัดเหลือวันนี้',
            _ when next.ongoing => 'มีนัดกำลังเกิดขึ้น',
            _ => 'นัดถัดไป $nextLabel',
          }}',
      onTap: onOpenEvents,
    );
    final amount = digest.upcomingChargeTotal;
    final charges = _TileSpec(
      fill: subAccent.hex,
      ink: t.inkOnAccent,
      label: 'ใกล้ตัดเงิน',
      value: formatBaht(amount),
      watermark: Lens.sub.icon,
      note:
          '${digest.upcomingChargeCount} บริการ · '
          '$upcomingChargeWindowDays วัน',
      semantics:
          'ใกล้ตัดเงิน ${formatBaht(amount)} '
          'ใน $upcomingChargeWindowDays วันข้างหน้า '
          'จาก ${digest.upcomingChargeCount} บริการ',
      onTap: onOpenCharges,
    );
    final specs = [tasks, events, if (showCharges) charges];

    return LayoutBuilder(
      builder: (context, constraints) {
        final half = (constraints.maxWidth - _gap) / 2;
        final roomy = specs.every((spec) => spec.widthNeeded(context) <= half);

        if (!roomy) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, spec) in specs.indexed) ...[
                if (index > 0) const SizedBox(height: _gap),
                _Tile(spec: spec, sized: false, showPeek: true),
              ],
            ],
          );
        }

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ConstrainedBox(
                  // สูงสองแถวเมื่อข้างขวาซ้อนสองกล่อง ซ่อน Sub แล้วสองกล่อง
                  // เรียงข้างกัน สูงตามเนื้อ ไม่เหลือที่ว่าง
                  constraints: BoxConstraints(
                    minHeight: showCharges ? _tallTileHeight : 0,
                  ),
                  child: _Tile(spec: tasks, sized: true, showPeek: true),
                ),
              ),
              const SizedBox(width: _gap),
              Expanded(
                child: showCharges
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // ครึ่งความสูง ไม่พอวางรายการนัด
                          Expanded(
                            child: _Tile(
                              spec: events,
                              sized: true,
                              showPeek: false,
                            ),
                          ),
                          const SizedBox(height: _gap),
                          Expanded(
                            child: _Tile(
                              spec: charges,
                              sized: true,
                              showPeek: false,
                            ),
                          ),
                        ],
                      )
                    : _Tile(spec: events, sized: true, showPeek: true),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// ตัวเลขเด่นไม่ขยายเกินนี้ — ใหญ่อยู่แล้ว ขยายต่อจะไม่พอวางในกล่อง
const _numberMaxTextScale = 1.3;

/// ระยะขอบในกล่อง
const _tilePadding = 16.0;

/// ระยะขอบซ้ายขวาของป้ายเลยกำหนดในกล่องงานวันนี้
const _badgePadding = 10.0;

/// ระยะระหว่างตัวเลขกับป้ายที่อยู่บรรทัดเดียวกัน
const _inlineGap = 6.0;

/// แถวรายการในกล่องเมื่อกล่องสูงตามเนื้อ (เรียงคอลัมน์เดียว)
const _peekRowsWhenStacked = 3;


/// ทุกอย่างที่กล่องหนึ่งต้องวาด
class _TileSpec {
  const _TileSpec({
    required this.fill,
    required this.ink,
    required this.label,
    required this.value,
    required this.semantics,
    required this.onTap,
    this.valueInk,
    this.secondaryInk,
    this.shadow = const [],
    this.note,
    this.inlineNote = false,
    this.badge,
    this.big = false,
    this.peek = const [],
    this.watermark,
    this.glyph,
    this.glyphInk,
  });

  final Color fill;
  final Color ink;

  /// สีของตัวเลข ไม่ส่ง = [ink]
  final Color? valueInk;

  /// สีของป้ายและข้อความรอง ไม่ส่ง = [ink]
  final Color? secondaryInk;
  final List<BoxShadow> shadow;
  final String label;

  /// ตัวเลขจริง — นับขึ้นจากศูนย์ตอนเข้า Today
  final String value;
  final String? note;

  /// [note] อยู่บรรทัดเดียวกับตัวเลข เว้นที่ด้านล่างให้รายการนัด
  final bool inlineNote;

  /// ป้ายพื้นเกือบดำใต้ป้ายชื่อ เช่น "เลยกำหนด 2"
  final String? badge;

  /// กล่องสูงสองแถว: ไอคอนด้านบน ตัวเลขใหญ่ที่สุด
  final bool big;

  /// แถวบรรทัดเดียวที่วางเท่าที่พอในที่ว่างของกล่อง
  final List<Widget> peek;

  /// ไอคอนพื้นหลังจาง ๆ มุมขวาล่าง
  final IconData? watermark;

  /// ไอคอนในสี่เหลี่ยมพื้นเกือบดำมุมบนซ้ายของกล่องใหญ่ ([big])
  final IconData? glyph;

  /// สีของ [glyph] ไม่ส่ง = สีพื้นของกล่อง
  final Color? glyphInk;
  final String semantics;
  final VoidCallback onTap;

  TextStyle valueStyle(TextTheme text) => big
      ? text.displayLarge!
      : text.displaySmall!.copyWith(fontWeight: FontWeight.w800);

  TextStyle labelStyle(TextTheme text) =>
      big ? text.bodyLarge! : text.labelMedium!;

  TextStyle noteStyle(TextTheme text) => text.bodySmall!;

  TextStyle badgeStyle(TextTheme text) => text.labelMedium!;

  /// ความกว้างที่ทุกบรรทัดในกล่องอยู่บรรทัดเดียวได้ — ชื่อในรายการตัดด้วย
  /// "…" ได้ จึงไม่นับ
  double widthNeeded(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final number = singleLineWidth(
      context,
      value,
      valueStyle(text),
      maxScaleFactor: _numberMaxTextScale,
    );
    final noteWidth = switch (note) {
      final note? => singleLineWidth(context, note, noteStyle(text)),
      null => 0.0,
    };
    final widths = [
      if (inlineNote) number + _inlineGap + noteWidth else number,
      if (!inlineNote) noteWidth,
      // กล่องเล็กวางลูกศรไว้ท้ายแถวเดียวกับป้ายชื่อ
      singleLineWidth(context, label, labelStyle(text)) +
          (big ? 0 : _OpenMark.size + 8),
      if (badge case final badge?)
        singleLineWidth(context, badge, badgeStyle(text)) + _badgePadding * 2,
    ];
    return widths.reduce(math.max) + _tilePadding * 2;
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.spec,
    required this.sized,
    required this.showPeek,
  });

  final _TileSpec spec;

  /// ความสูงของกล่องถูกกำหนดจากข้างนอก (เรียงสองคอลัมน์) — ที่เหลือหลังวาง
  /// ตัวเลขแล้วเป็นของรายการ ไม่งั้นกล่องสูงตามเนื้อและรายการมีแค่
  /// [_peekRowsWhenStacked] แถว
  final bool sized;
  final bool showPeek;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final shape = BorderRadius.circular(radiusTile);
    final secondary = spec.secondaryInk ?? spec.ink;
    final peek = showPeek ? spec.peek : const <Widget>[];
    final peekStyle = _peekStyle(text);

    final number = MediaQuery.withClampedTextScaling(
      maxScaleFactor: _numberMaxTextScale,
      child: CountUpText(
        spec.value,
        maxLines: 1,
        style: spec.valueStyle(text).copyWith(color: spec.valueInk ?? spec.ink),
      ),
    );
    final label = Text(
      spec.label,
      style: spec
          .labelStyle(text)
          .copyWith(color: spec.big ? spec.ink : secondary),
    );
    final note = switch (spec.note) {
      final note? => CountUpText(
        note,
        style: spec.noteStyle(text).copyWith(color: secondary),
      ),
      null => null,
    };

    /// ชื่องานในที่ว่างของกล่องงานวันนี้ — กล่องที่สูงตายตัววางเท่าที่พอ
    /// ไม่ดันกล่องให้สูงขึ้น
    List<Widget> list({required double gapBefore}) {
      if (peek.isEmpty) return [if (sized) const Spacer()];
      if (sized) {
        return [
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: gapBefore, bottom: 8),
              child: _PeekList(rows: peek, style: peekStyle),
            ),
          ),
        ];
      }
      return [
        SizedBox(height: gapBefore),
        for (final (index, row) in peek.take(_peekRowsWhenStacked).indexed)
          Padding(
            padding: EdgeInsets.only(top: index == 0 ? 0 : _PeekList.gap),
            child: row,
          ),
        const SizedBox(height: 12),
      ];
    }

    final Widget content;
    if (spec.big) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _TileIcon(
                icon: spec.glyph ?? Icons.check_rounded,
                color: spec.glyphInk ?? spec.fill,
                box: spec.ink,
              ),
              const Spacer(),
              _OpenMark(ink: spec.ink),
            ],
          ),
          ...list(gapBefore: 12),
          if (peek.isEmpty && !sized) const SizedBox(height: 12),
          number,
          label,
          ?note,
          if (spec.badge case final badge?) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: _badgePadding,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: spec.ink,
                borderRadius: BorderRadius.circular(radiusChip),
              ),
              child: Text(
                badge,
                style: spec
                    .badgeStyle(text)
                    .copyWith(color: context.tokens.overdueOnInk),
              ),
            ),
          ],
        ],
      );
    } else {
      final header = Row(
        children: [
          Expanded(child: label),
          const SizedBox(width: 8),
          _OpenMark(ink: spec.ink),
        ],
      );
      // ชิดบนเสมอ ลูกศรอยู่มุมขวาบนตำแหน่งเดียวกันทุกกล่อง ไอคอนพื้นหลัง
      // มุมขวาล่างจึงไม่ทับลูกศร (ถ้าจัดกลาง ลูกศรของกล่องที่เนื้อน้อยเลื่อนลง)
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header,
          if (spec.inlineNote)
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                number,
                const SizedBox(width: _inlineGap),
                if (note != null) Flexible(child: note),
              ],
            )
          else ...[
            number,
            ?note,
          ],
          // รายการนัดเฉพาะกล่องที่สูงพอ (ซ่อน Sub หรือเรียงคอลัมน์เดียว)
          if (peek.isNotEmpty)
            if (sized)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: _PeekList(rows: peek, style: peekStyle),
                ),
              )
            else
              for (final (index, row) in peek
                  .take(_peekRowsWhenStacked)
                  .indexed)
                Padding(
                  padding: EdgeInsets.only(top: index == 0 ? 8 : _PeekList.gap),
                  child: row,
                ),
        ],
      );
    }

    return Semantics(
      container: true,
      button: true,
      label: spec.semantics,
      // excludeSemantics ตัด action แตะของ InkWell ออกไปด้วย ต้องใส่คืนที่นี่
      onTap: spec.onTap,
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: shape,
            boxShadow: spec.shadow,
          ),
          child: Material(
            color: spec.fill,
            borderRadius: shape,
            // ไอคอนพื้นหลังล้นมุมแล้วถูกตัดตามขอบมนของกล่อง
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              borderRadius: shape,
              onTap: () {
                hapticSelect(context);
                spec.onTap();
              },
              child: Stack(
                // เนื้อได้ขนาดเดิมเหมือนไม่มีชั้นพื้นหลัง
                fit: StackFit.passthrough,
                children: [
                  if (spec.watermark case final icon?)
                    TodayWatermark.corner(icon: icon, ink: spec.ink),
                  Padding(
                    padding: const EdgeInsets.all(_tilePadding),
                    child: content,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

TextStyle _peekStyle(TextTheme text) => text.bodySmall!;

/// ไอคอนในสี่เหลี่ยมพื้นเกือบดำ มุมบนซ้ายของกล่องใหญ่
class _TileIcon extends StatelessWidget {
  const _TileIcon({required this.icon, required this.color, required this.box});

  final IconData icon;
  final Color color;
  final Color box;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: box,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, size: 22, color: color),
    );
  }
}

/// ลูกศรมุมขวาบนของกล่อง บอกว่าแตะแล้วพาไปที่อื่น
class _OpenMark extends StatelessWidget {
  const _OpenMark({required this.ink});

  final Color ink;

  static const size = 24.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: ink.withValues(alpha: 0.08),
      ),
      child: Icon(Icons.arrow_outward_rounded, size: 14, color: ink),
    );
  }
}

/// แถวบรรทัดเดียวเท่าที่พอในความสูงที่ได้ ไม่ตัดแถวครึ่ง ๆ
///
/// ตอน `IntrinsicHeight` ของ bento ถามความสูง บอกแค่แถวเดียว กล่องจะได้สูง
/// ตามตัวเลขและป้ายบวกหนึ่งแถว ไม่ใช่ตามรายการทั้งหมด แถวแรกจึงขึ้นเสมอแม้
/// มีป้ายเลยกำหนดกินที่ (เจอบน AVD ที่กล่องว่างเหนือตัวเลข) แถวที่เหลือขึ้น
/// เท่าที่ที่ว่างพอ
class _PeekList extends StatelessWidget {
  const _PeekList({required this.rows, required this.style});

  final List<Widget> rows;

  /// ตัวอักษรของแถว ใช้วัดความสูงต่อแถว
  final TextStyle style;

  static const gap = 6.0;

  @override
  Widget build(BuildContext context) {
    final row = math.max(singleLineHeight(context, style), _PeekTask.box + 2);
    return _IntrinsicHeightOf(
      height: rows.isEmpty ? 0 : row,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final fits = ((constraints.maxHeight + gap) / (row + gap)).floor();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, child) in rows.take(fits).indexed)
                Padding(
                  padding: EdgeInsets.only(top: index == 0 ? 0 : gap),
                  child: SizedBox(height: row, child: child),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// บอกความสูง [height] ตอนถูกถาม แทนความสูงจริงของลูก
class _IntrinsicHeightOf extends SingleChildRenderObjectWidget {
  const _IntrinsicHeightOf({required this.height, required super.child});

  final double height;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderIntrinsicHeightOf(height);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderIntrinsicHeightOf renderObject,
  ) => renderObject.height = height;
}

class _RenderIntrinsicHeightOf extends RenderProxyBox {
  _RenderIntrinsicHeightOf(this._height);

  double _height;
  double get height => _height;
  set height(double value) {
    if (value == _height) return;
    _height = value;
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicHeight(double width) => _height;

  @override
  double computeMaxIntrinsicHeight(double width) => _height;

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(Size(constraints.maxWidth, _height));
}

/// งานหนึ่งแถวในกล่องงานวันนี้: ช่องสี่เหลี่ยมกับชื่องาน
class _PeekTask extends StatelessWidget {
  const _PeekTask({required this.title, required this.ink});

  final String title;
  final Color ink;

  static const box = 12.0;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: box,
          height: box,
          decoration: BoxDecoration(
            border: Border.all(color: ink, width: 1.5),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: _peekStyle(Theme.of(context).textTheme).copyWith(color: ink),
          ),
        ),
      ],
    );
  }
}

/// ข้อความแทนรายการเมื่อไม่มีอะไรให้บอก เช่น "ไม่มีนัดเหลือ"
class _PeekNote extends StatelessWidget {
  const _PeekNote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      style: _peekStyle(
        Theme.of(context).textTheme,
      ).copyWith(color: context.tokens.ink2),
    );
  }
}

/// นัดหนึ่งแถวในกล่องนัดหมาย: เวลาเริ่มกับชื่อนัด
class _PeekEvent extends StatelessWidget {
  const _PeekEvent({required this.time, required this.title});

  final String time;
  final String title;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = _peekStyle(Theme.of(context).textTheme);

    return Row(
      children: [
        Text(
          time,
          style: style.copyWith(
            color: t.inkOf(timeAccent),
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: style.copyWith(color: t.ink),
          ),
        ),
      ],
    );
  }
}
