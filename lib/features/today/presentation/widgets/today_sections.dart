import 'dart:async';

import 'package:chronoshifts/core/domain/day_time.dart';
import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/utils/thai_money_format.dart';
import 'package:chronoshifts/core/widgets/collapsing_row.dart';
import 'package:chronoshifts/core/widgets/dashed_border.dart';
import 'package:chronoshifts/core/widgets/lens_entrance.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/project_dot.dart' show paletteColorOf;
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/presentation/cubit/tasks_cubit.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_card.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_sheet_launcher.dart';
import 'package:chronoshifts/features/sub/domain/subscription_summary.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/billing_countdown_chip.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/service_icon_tile.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_sheet_launcher.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/presentation/event_kind_style.dart';
import 'package:chronoshifts/features/time/presentation/widgets/event_sheet_launcher.dart';
import 'package:chronoshifts/features/time/presentation/widgets/join_meeting.dart';
import 'package:chronoshifts/features/today/domain/today_digest.dart';
import 'package:chronoshifts/features/today/presentation/widgets/today_watermark.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// สีและชื่อของโปรเจกต์ที่งานหรือนัดสังกัด
///
/// ไม่มีโปรเจกต์ หรือโปรเจกต์ถูกลบไปแล้วจากอีกเครื่อง แสดงเป็นกล่องเข้า
/// กติกาเดียวกับ Space
({PaletteColor color, String name}) projectLook(
  List<Project> projects,
  String? projectId,
) {
  for (final project in projects) {
    if (project.id == projectId) {
      return (color: paletteColorOf(project.color), name: project.name);
    }
  }
  return (color: inboxColor, name: inboxColor.name);
}

/// ระยะห่างระหว่างการ์ดในหมวดเดียวกัน
const _rowGap = 10.0;

/// ตัวเลขเด่นไม่ขยายเกินนี้ — ใหญ่อยู่แล้ว ขยายต่อจะไม่พอวางบนการ์ด
const _displayMaxTextScale = 1.3;

/// การ์ดของนัดถัดไป — สิ่งที่ต้องรู้ก่อนออกจากบ้าน
///
/// พื้นทึบสี Time ทุกสีบนการ์ดมาจาก token `hero*` ของธีม ซึ่ง `contrast_test`
/// ตรวจว่าผ่าน 4.5:1 แถบด้านล่างบอกเวลาออกเดินทาง (ออนไซต์) หรือเป็นปุ่ม
/// เข้าประชุม (ออนไลน์ที่มีลิงก์)
class NextEventCard extends StatelessWidget {
  const NextEventCard({required this.next, required this.projects, super.key});

  final TodayNextEvent next;
  final List<Project> projects;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final item = next.item;
    final event = item.event;
    final project = projectLook(projects, event.projectId);
    final leaveAt = item.leaveAt;
    final meetingUri = event.meetingUri;
    final shape = BorderRadius.circular(radiusTile);

    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: shape, boxShadow: t.shadowCard),
      child: Material(
        color: t.heroFill,
        borderRadius: shape,
        child: Semantics(
          button: true,
          child: InkWell(
            borderRadius: shape,
            onTap: () => unawaited(openEventSheet(context, event: event)),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _Chip(
                        label: next.ongoing ? 'กำลังเกิดขึ้น' : 'ถัดไป',
                        background: t.heroInk,
                        foreground: t.heroButtonInk,
                      ),
                      const Spacer(),
                      Icon(event.kind.icon, size: 16, color: t.heroInk),
                      const SizedBox(width: 5),
                      Text(
                        event.kind.label,
                        style: text.labelMedium!.copyWith(color: t.heroInk),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // ไอคอนชนิดของนัด (กล้อง = ออนไลน์) จาง ๆ ทั้งตัว ชิดขวา
                  // แนวเดียวกับป้ายชนิดนัดและเวลาจบ กลางก้อนข้อความนี้
                  // ไม่ล้นขอบ ไม่ทับแถบความคืบหน้า และไม่บีบข้อความ
                  // กว้างเต็มการ์ด ไม่งั้นไอคอนไปชิดขวาของข้อความแทนของการ์ด
                  SizedBox(
                    width: double.infinity,
                    child: Stack(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            MediaQuery.withClampedTextScaling(
                              maxScaleFactor: _displayMaxTextScale,
                              child: CountUpText(
                                next.ongoing
                                    ? 'ถึง ${formatDayTime(event.end)}'
                                    : 'อีก ${formatDayLength(next.startsIn)}',
                                style: text.displaySmall!.copyWith(
                                  color: t.heroInk,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              event.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: text.titleMedium!.copyWith(
                                color: t.heroInk,
                              ),
                            ),
                            const SizedBox(height: 2),
                            // เวลาเริ่มและจบอยู่ใต้แถบความคืบหน้า
                            // บรรทัดนี้เหลือโปรเจกต์
                            Text(
                              project.name,
                              style: text.bodyMedium!.copyWith(
                                color: t.heroInk2,
                              ),
                            ),
                          ],
                        ),
                        Positioned(
                          top: 0,
                          bottom: 0,
                          right: 0,
                          child: Center(
                            child: TodayWatermark(
                              icon: event.kind.icon,
                              ink: t.heroInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _EventProgress(next: next),
                  if (item.conflictWith case final other?) ...[
                    const SizedBox(height: 10),
                    // สีเตือนของธีมอ่านไม่ออกบนพื้นสี Time ใช้พื้นทึบแทน
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: t.statusOverdueFill,
                        borderRadius: BorderRadius.circular(
                          radiusStatusChip,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
                        child: _ConflictLine(
                          title: other.title,
                          color: t.inkOnAccent,
                        ),
                      ),
                    ),
                  ],
                  if (leaveAt != null) ...[
                    const SizedBox(height: 14),
                    _HeroStrip(
                      icon: Icons.schedule_rounded,
                      // สองบรรทัดแยกกัน แต่ละบรรทัดได้ความกว้างเต็มแถบ
                      // ไม่หัก "เวลาเดิน/ทาง" กลางคำ (docs/troubleshooting/
                      // thai-text-squeezed-beside-controls.md)
                      title: 'ออกเดินทาง ${formatDayTime(leaveAt)}',
                      subtitle: 'เวลาเดินทาง ${event.travelMinutes} นาที',
                    ),
                  ],
                  if (meetingUri != null) ...[
                    const SizedBox(height: 14),
                    _HeroStrip(
                      icon: Icons.videocam_rounded,
                      title: 'เข้าประชุม',
                      onTap: () =>
                          unawaited(joinMeeting(context, meetingUri)),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// แถบความคืบหน้าของนัดถัดไป: เวลาที่ผ่านไปตั้งแต่เริ่มถึงจบ พร้อมเวลาเริ่ม
/// เวลาจบ และเวลาที่เหลือ นัดที่ยังไม่เริ่มเป็นแถบว่างบอกความยาวของนัด
///
/// แถบเติมพร้อมตัวเลขที่นับขึ้นตอนเข้า Today
class _EventProgress extends StatelessWidget {
  const _EventProgress({required this.next});

  final TodayNextEvent next;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final event = next.item.event;
    final start = formatDayTime(event.start);
    final end = formatDayTime(event.end);
    final middle = next.ongoing
        ? 'เหลือ ${formatDayLength(next.remaining)}'
        : 'ยาว ${formatDayLength(next.length)}';
    final count = LensEntrance.countOf(context) ?? kAlwaysCompleteAnimation;
    final edge = text.labelSmall!.copyWith(color: t.heroInk2);

    return Semantics(
      label: '$start ถึง $end $middle',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: _ProgressPainter.knob,
              child: CustomPaint(
                painter: _ProgressPainter(
                  fraction: next.elapsed,
                  progress: count,
                  rail: t.heroInk.withValues(alpha: 0.2),
                  fill: t.heroInk,
                  ring: t.heroFill,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(start, style: edge),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    middle,
                    textAlign: TextAlign.center,
                    style: text.labelMedium!.copyWith(color: t.heroInk),
                  ),
                ),
                const SizedBox(width: 8),
                Text(end, style: edge),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressPainter extends CustomPainter {
  _ProgressPainter({
    required this.fraction,
    required this.progress,
    required this.rail,
    required this.fill,
    required this.ring,
  }) : super(repaint: progress);

  /// ส่วนของนัดที่ผ่านไปแล้ว 0–1
  final double fraction;

  /// 0 → 1 ตอนเข้า Today แถบเติมจากซ้ายไปถึง [fraction]
  final Animation<double> progress;
  final Color rail;
  final Color fill;
  final Color ring;

  static const _bar = 8.0;

  /// เส้นผ่านศูนย์กลางของปุ่มที่ปลายแถบ — ความสูงของทั้งชิ้น
  static const knob = 16.0;

  @override
  void paint(Canvas canvas, Size size) {
    final top = (size.height - _bar) / 2;
    const radius = Radius.circular(_bar / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, top, size.width, _bar),
        radius,
      ),
      Paint()..color = rail,
    );
    // ปุ่มอยู่ในแถบทั้งดวงเสมอ แม้ที่ 0% และ 100%
    final x = knob / 2 + (size.width - knob) * fraction * progress.value;
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(0, top, x, _bar), radius),
        Paint()..color = fill,
      )
      // ขอบสีพื้นการ์ดแยกปุ่มออกจากแถบที่เติมแล้ว
      ..drawCircle(Offset(x, size.height / 2), knob / 2, Paint()..color = ring)
      ..drawCircle(
        Offset(x, size.height / 2),
        knob / 2 - 3,
        Paint()..color = fill,
      );
  }

  @override
  bool shouldRepaint(_ProgressPainter oldDelegate) =>
      oldDelegate.fraction != fraction ||
      oldDelegate.progress != progress ||
      oldDelegate.rail != rail ||
      oldDelegate.fill != fill ||
      oldDelegate.ring != ring;
}

/// แถบพื้นเกือบดำท้ายการ์ดนัดถัดไป — บอกเวลาออกเดินทาง หรือเป็นปุ่ม
/// เข้าประชุมเมื่อมี [onTap]
class _HeroStrip extends StatelessWidget {
  const _HeroStrip({
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;

    final strip = Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
      decoration: BoxDecoration(
        color: t.heroStrip,
        borderRadius: BorderRadius.circular(radiusInput),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: t.heroFill,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: t.heroInk),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: text.bodyLarge!.copyWith(color: t.heroStripInk),
                ),
                if (subtitle case final subtitle?)
                  Text(
                    subtitle,
                    style: text.bodySmall!.copyWith(color: t.heroStripInk2),
                  ),
              ],
            ),
          ),
          if (onTap != null)
            Icon(Icons.chevron_right_rounded, color: t.heroStripInk),
        ],
      ),
    );

    final tap = onTap;
    if (tap == null) return strip;
    return Semantics(
      button: true,
      label: title,
      child: GestureDetector(
        // แตะปุ่มนี้ต้องไม่เปิดฟอร์มแก้ไขของการ์ดข้างหลังไปด้วย
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        child: ExcludeSemantics(child: strip),
      ),
    );
  }
}

/// หัวหมวด: ชื่อหมวดเป็นหัวข้อพร้อมป้ายนับสีของ Lens ต้นทาง และทางไปที่นั่น
class TodaySectionHeader extends StatelessWidget {
  const TodaySectionHeader({
    required this.title,
    required this.count,
    required this.lens,
    required this.onOpen,
    super.key,
  });

  final String title;
  final int count;
  final Lens lens;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final ink = t.inkOf(lens.accent);

    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 26, 0, 0),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              // Android ประกาศ heading จาก headingLevel เท่านั้น
              // (docs/troubleshooting/talkback-heading-not-announced.md)
              container: true,
              header: true,
              headingLevel: 2,
              label: '$title $count รายการ',
              child: ExcludeSemantics(
                child: Row(
                  children: [
                    Flexible(child: Text(title, style: text.headlineSmall)),
                    const SizedBox(width: 8),
                    Container(
                      constraints: const BoxConstraints(
                        minWidth: 26,
                        minHeight: 26,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: lens.accent.hex,
                        borderRadius: BorderRadius.circular(radiusChip),
                      ),
                      child: CountUpText(
                        '$count',
                        textAlign: TextAlign.center,
                        style: text.labelLarge!.copyWith(color: t.inkOnAccent),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Semantics(
            // ไม่มี container ป้ายและ action แตะจะไปรวมกับแถวหัวหมวดทั้งแถว
            // TalkBack จะไฮไลต์ทั้งแถว และแตะกลางกรอบนั้นแล้วไม่โดนปุ่ม
            container: true,
            button: true,
            label: 'เปิด ${lens.label}',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                hapticSelect(context);
                onOpen();
              },
              child: MinTapTarget(
                child: ExcludeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // ไม่ใช้ชื่อ Lens ซ้ำกับแถบล่าง ชื่อหมวดบอกอยู่แล้ว
                        // ว่าไปที่ไหน ส่วน screen reader ได้ยิน "เปิด …"
                        // (today-tickets/02 ไม่ใช่ "ดูใน Space" ตามภาพ)
                        Text(
                          'ดูทั้งหมด',
                          style: text.labelLarge!.copyWith(
                            color: ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, size: 18, color: ink),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// งานวันนี้ หนึ่งการ์ดต่อหนึ่งงาน
///
/// งานที่ติ๊กจากหน้านี้ไม่หายวับ: ช่องติ๊กเด้งเป็นติ๊กแล้ว ค้างให้เห็น
/// [motionCollapseHold] แล้วการ์ดยุบลง [motionCollapse] ที่ตำแหน่งเดิม ส่วนงาน
/// ที่ออกจากรายการด้วยเหตุอื่น เช่น ถูกเลื่อนวันจาก Lens อื่น หายทันที
/// ผู้ใช้ที่ตั้งลดการเคลื่อนไหวเห็นงานที่ติ๊กหายทันทีเช่นกัน
///
/// เมื่อหน้า Today ส่ง [celebration] มา (ติ๊กงานสุดท้ายของวัน) สติกเกอร์ขึ้นแทน
/// ข้อความว่าง งานสุดท้ายไม่ค้างรอ แต่ยุบจางลงใต้สติกเกอร์ทันที
class TodayTaskList extends StatefulWidget {
  const TodayTaskList({
    required this.tasks,
    required this.projects,
    required this.onMore,
    this.onTicked,
    this.celebration,
    super.key,
  });

  final TodayList<TodayTask> tasks;
  final List<Project> projects;
  final VoidCallback onMore;

  /// ผู้ใช้ติ๊กงาน id นี้จากหน้านี้ — หน้า Today ใช้ตัดสินว่างานหมดเพราะการติ๊ก
  final ValueChanged<String>? onTicked;

  /// สติกเกอร์ฉลอง วางแทนรายการเมื่อรายการว่าง `null` = ไม่ได้ฉลอง
  final Widget? celebration;

  @override
  State<TodayTaskList> createState() => _TodayTaskListState();
}

class _TodayTaskListState extends State<TodayTaskList>
    with TickerProviderStateMixin {
  /// งานที่ผู้ใช้เพิ่งติ๊กจากหน้านี้ และยังรอให้หลุดจากรายการ
  final _ticked = <String>{};

  /// งานที่ติ๊กแล้วหลุดจากรายการแล้ว กำลังค้างหรือยุบอยู่ที่ตำแหน่งเดิม
  final _leaving = <String, LeavingRow<TodayTask>>{};

  @override
  void didUpdateWidget(TodayTaskList oldWidget) {
    super.didUpdateWidget(oldWidget);
    final present = {for (final row in widget.tasks.items) row.task.id};

    // กลับมาอยู่ในรายการ เช่น ยกเลิกติ๊กจาก Space ระหว่างกำลังยุบ
    for (final id in _leaving.keys.where(present.contains).toList()) {
      _leaving.remove(id)!.dispose();
    }

    // ลดการเคลื่อนไหว: ไม่มีแถวค้าง หายทันทีแบบเดียวกับ Duration.zero
    // (docs/troubleshooting/animated-switcher-zero-duration-overlap.md)
    final collapse = context.motion(motionCollapse);
    // งานสุดท้ายของวันไม่ค้าง สติกเกอร์ที่เด้งขึ้นแทนคือสิ่งที่บอกว่าติ๊กแล้ว
    // ถ้าค้างต่อ แถวจะซ้อนอยู่ใต้สติกเกอร์ทั้งแถว
    final hold = widget.celebration != null
        ? Duration.zero
        : context.motion(motionCollapseHold);
    for (final (index, row) in oldWidget.tasks.items.indexed) {
      final id = row.task.id;
      if (present.contains(id) || !_ticked.remove(id)) continue;
      if (collapse == Duration.zero) continue;
      final leaving = _leaving[id] = LeavingRow(
        item: row,
        index: index,
        vsync: this,
        hold: hold,
        collapse: collapse,
      );
      unawaited(leaving.controller.forward().whenComplete(() => _finish(id)));
    }
  }

  void _finish(String id) {
    if (!mounted) return;
    final leaving = _leaving[id];
    if (leaving == null) return;
    setState(() => _leaving.remove(id));
    leaving.dispose();
  }

  @override
  void dispose() {
    for (final leaving in _leaving.values) {
      leaving.dispose();
    }
    super.dispose();
  }

  void _tick(TodayTask row) {
    _ticked.add(row.task.id);
    widget.onTicked?.call(row.task.id);
    unawaited(context.read<TasksCubit>().toggleDone(row.task));
  }

  Widget _row(TodayTask row, {LeavingRow<TodayTask>? leaving}) {
    return CollapsingRow(
      key: ValueKey(row.task.id),
      sizeFactor: leaving?.sizeFactor ?? CollapsingRow.shown,
      interactive: leaving == null,
      child: Padding(
        padding: const EdgeInsets.only(top: _rowGap),
        child: _TaskRow(
          row: row,
          done: leaving != null,
          project: projectLook(widget.projects, row.task.projectId),
          onToggle: () => _tick(row),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tasks = widget.tasks;
    final celebration = tasks.isEmpty ? widget.celebration : null;
    if (tasks.isEmpty && _leaving.isEmpty && celebration == null) {
      return const _EmptyLine(text: 'วันนี้ไม่มีงานค้าง');
    }

    final rows = [for (final row in tasks.items) _row(row)];
    final leaving = _leaving.values.toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    for (final item in leaving) {
      rows.insert(
        item.index.clamp(0, rows.length),
        _row(item.item, leaving: item),
      );
    }

    // ห่อด้วย Stack เสมอ ไม่ใช่เฉพาะตอนฉลอง รายการจะได้เป็น element เดิมตอน
    // สติกเกอร์ขึ้น ช่องติ๊กของงานสุดท้ายจึงยังเด้งเป็นติ๊กแล้วได้ ไม่ตัดขอบ
    // เพราะเงาการ์ดในธีมสว่างอยู่นอกกรอบ
    // (docs/troubleshooting/card-shadow-clipped-by-size-transition.md)
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...rows,
            if (tasks.more > 0)
              _MoreLine(count: tasks.more, onTap: widget.onMore),
          ],
        ),
        ?celebration,
      ],
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.row,
    required this.done,
    required this.project,
    required this.onToggle,
  });

  final TodayTask row;
  final bool done;
  final ({PaletteColor color, String name}) project;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final task = row.task;
    final colors = switch (row.status) {
      TodayTaskStatus.overdue => (bg: t.statusOverdueBg, fg: t.statusOverdueFg),
      TodayTaskStatus.due => (bg: t.statusActiveBg, fg: t.statusActiveFg),
      TodayTaskStatus.inProgress => (bg: t.statusNoneBg, fg: t.statusNoneFg),
    };

    return _RowCard(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => unawaited(openTaskSheet(context, task: task)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 16, 6),
            child: Row(
              children: [
                TaskDoneBox(
                  done: done,
                  accent: project.color,
                  taskTitle: task.title,
                  onToggle: onToggle,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyLarge!.copyWith(
                            fontWeight: FontWeight.w600,
                            color: done ? t.ink2 : null,
                            decoration: done
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            _Chip(
                              label: project.name,
                              background: t.surfaceOf(project.color),
                              foreground: t.inkOf(project.color),
                            ),
                            _Chip(
                              label: row.label,
                              background: colors.bg,
                              foreground: colors.fg,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// นัดทั้งหมดของวันนี้ เรียงตามเวลา หนึ่งการ์ดต่อหนึ่งนัด
class TodayEventList extends StatelessWidget {
  const TodayEventList({
    required this.events,
    required this.next,
    required this.projects,
    super.key,
  });

  final List<TodayEvent> events;
  final TodayNextEvent? next;
  final List<Project> projects;

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return const _EmptyLine(text: 'ไม่มีนัดหมายวันนี้');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in events)
          Padding(
            key: ValueKey(item.event.id),
            padding: const EdgeInsets.only(top: _rowGap),
            child: _EventRow(
              item: item,
              isNext: next?.item.event.id == item.event.id,
              project: projectLook(projects, item.event.projectId),
            ),
          ),
      ],
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({
    required this.item,
    required this.isNext,
    required this.project,
  });

  final TodayEvent item;
  final bool isNext;
  final ({PaletteColor color, String name}) project;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final event = item.event;
    final leaveAt = item.leaveAt;
    final metaStyle = text.labelSmall!.copyWith(color: t.ink2);
    final timeStyle = text.headlineSmall!.copyWith(
      color: item.past ? t.ink2 : t.ink,
    );

    final start = Text(formatDayTime(event.start), style: timeStyle);
    final finishStyle = text.labelMedium!.copyWith(color: t.ink2);
    final finish = Text(formatDayTime(event.end), style: finishStyle);
    final bar = Container(
      width: 4,
      decoration: BoxDecoration(
        color: item.past ? t.line : t.inkOf(project.color),
        borderRadius: BorderRadius.circular(radiusChip),
      ),
    );
    final details = [
      Text(
        event.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: text.bodyLarge!.copyWith(
          fontWeight: FontWeight.w600,
          color: item.past ? t.ink2 : null,
        ),
      ),
      const SizedBox(height: 4),
      // แยกเป็นชิ้นให้ขึ้นบรรทัดใหม่ทีละชิ้น จอแคบจะได้ไม่ตัดข้อความทิ้งหรือ
      // หักคำไทยกลางคำ
      Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ไอคอนไม่ได้แทนคำ ประเภทถูกอ่านจากข้อความข้างกัน
              Icon(event.kind.icon, size: 13, color: t.ink2),
              const SizedBox(width: 4),
              Text(event.kind.label, style: metaStyle),
            ],
          ),
          if (leaveAt != null)
            Text('ออก ${formatDayTime(leaveAt)}', style: metaStyle),
          Text(project.name, style: metaStyle),
          if (isNext || item.past)
            _Chip(
              label: isNext ? 'ถัดไป' : 'จบแล้ว',
              background: isNext ? t.statusActiveBg : t.statusNoneBg,
              foreground: isNext ? t.statusActiveFg : t.statusNoneFg,
            ),
        ],
      ),
      if (item.conflictWith case final other?) ...[
        const SizedBox(height: 6),
        _ConflictLine(title: other.title),
      ],
    ];

    return _RowCard(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => unawaited(openEventSheet(context, event: event)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // วัดจากข้อความจริง ตัวเลขเวลาจะได้ไม่หักลงบรรทัดใหม่
                final timeWidth = singleLineWidth(
                  context,
                  '00:00',
                  timeStyle,
                );
                // คอลัมน์เวลากินที่ของชื่อนัด จอแคบหรือตัวอักษรใหญ่ ชื่อจะ
                // เหลือไม่กี่ตัวต่อบรรทัดจนคำไทยหักกลางคำ จึงยกเวลาขึ้นไป
                // ไว้เหนือชื่อ
                final stacked =
                    constraints.maxWidth - timeWidth - _eventGaps <
                    scaledLength(context, _minEventTitleWidth);

                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!stacked) ...[
                        SizedBox(
                          width: timeWidth,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [start, finish],
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      bar,
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (stacked)
                              Wrap(
                                spacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  start,
                                  Text('–', style: finishStyle),
                                  finish,
                                ],
                              ),
                            ...details,
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// ระยะระหว่างคอลัมน์เวลา แถบสี และชื่อนัด
const double _eventGaps = 12 + 4 + 12;

/// ชื่อนัดแคบกว่านี้ (ที่ตัวอักษรปกติ) ให้ยกเวลาขึ้นไปไว้เหนือชื่อ
const _minEventTitleWidth = 180.0;

/// บริการที่ใกล้ตัดเงิน: การ์ดเล็กเลื่อนแนวนอน แล้วแถบยอดตัดเงินเดือนนี้
///
/// แถวการ์ดเลื่อนชิดขอบจอทั้งสองข้าง จึงเว้นระยะขอบ [inset] เอง
/// ส่วนแถบยอดเดือนนี้เว้นเท่ากับเนื้อส่วนอื่นของหน้า
class TodayChargeList extends StatelessWidget {
  const TodayChargeList({
    required this.charges,
    required this.chargedThisMonth,
    required this.onMore,
    required this.inset,
    super.key,
  });

  final TodayList<UpcomingSubscriptionCharge> charges;
  final double chargedThisMonth;
  final VoidCallback onMore;
  final double inset;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    // กว้างตามตัวอักษร ชื่อบริการกับราคาจะได้ไม่ถูกบีบเมื่อขยายตัวอักษร
    final cardWidth = scaledLength(context, 140);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          // แถวนี้กว้างเต็มจอ ไม่ตัดขอบ เงาการ์ดในธีมสว่างจะไม่ถูกตัด
          clipBehavior: Clip.none,
          padding: EdgeInsets.fromLTRB(inset, _rowGap, inset, 0),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, charge) in charges.items.indexed) ...[
                  if (index > 0) const SizedBox(width: _rowGap),
                  SizedBox(
                    key: ValueKey(charge.subscription.id),
                    width: cardWidth,
                    child: _ChargeCard(charge: charge),
                  ),
                ],
                if (charges.more > 0) ...[
                  const SizedBox(width: _rowGap),
                  SizedBox(
                    width: cardWidth,
                    child: _MoreCard(count: charges.more, onTap: onMore),
                  ),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(inset, _rowGap, inset, 0),
          child: Semantics(
            container: true,
            label: 'ยอดตัดเงินเดือนนี้ ${formatBaht(chargedThisMonth)}',
            child: ExcludeSemantics(
              child: DashedBorder(
                color: t.line,
                radius: radiusCard,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'ยอดตัดเงินเดือนนี้',
                          style: text.bodyMedium!.copyWith(color: t.ink2),
                        ),
                      ),
                      const SizedBox(width: 8),
                      CountUpText(
                        formatBaht(chargedThisMonth),
                        style: text.headlineSmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ChargeCard extends StatelessWidget {
  const _ChargeCard({required this.charge});

  final UpcomingSubscriptionCharge charge;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final subscription = charge.subscription;

    return _RowCard(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => unawaited(
            openSubscriptionSheet(context, subscription: subscription),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ServiceIconTile.of(subscription, size: ServiceIconTile.compact),
                const SizedBox(height: 10),
                Text(
                  subscription.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyLarge!.copyWith(fontWeight: FontWeight.w600),
                ),
                CountUpText(
                  formatBaht(subscription.price),
                  style: text.headlineSmall,
                ),
                const Spacer(),
                const SizedBox(height: 10),
                BillingCountdownChip(days: charge.days),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// การ์ดท้ายแถวเลื่อน บอกจำนวนบริการที่ไม่ได้แสดงและพาไป Sub
class _MoreCard extends StatelessWidget {
  const _MoreCard({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return _RowCard(
      color: t.raised,
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () {
            hapticSelect(context);
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'อีก $count รายการ',
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge!.copyWith(color: t.ink2),
                ),
                Icon(Icons.chevron_right_rounded, color: t.ink2),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// การ์ดหนึ่งใบของรายการใน Today — งานหนึ่งงาน นัดหนึ่งนัด หรือบริการหนึ่งตัว
class _RowCard extends StatelessWidget {
  const _RowCard({required this.child, this.color});

  final Widget child;

  /// ไม่ส่ง = พื้นการ์ดของธีม
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shape = BorderRadius.circular(radiusCard);

    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: shape, boxShadow: t.shadowCard),
      child: Material(
        color: color ?? t.surface,
        borderRadius: shape,
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(radiusStatusChip),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall!.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// บอกด้วยไอคอนและข้อความว่าชนกับนัดไหน ไม่ใช่สื่อด้วยสีอย่างเดียว
class _ConflictLine extends StatelessWidget {
  const _ConflictLine({required this.title, this.color});

  final String title;

  /// ไม่ส่ง = สีเตือนของธีม ใช้กับพื้นการ์ดปกติ
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ink = color ?? context.tokens.statusOverdueFg;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(Icons.warning_amber_rounded, size: 15, color: ink),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            'ชนกับ “$title”',
            style: Theme.of(
              context,
            ).textTheme.labelMedium!.copyWith(color: ink),
          ),
        ),
      ],
    );
  }
}

class _EmptyLine extends StatelessWidget {
  const _EmptyLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: _rowGap),
      child: _RowCard(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Text(
            text,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium!.copyWith(color: context.tokens.ink2),
          ),
        ),
      ),
    );
  }
}

class _MoreLine extends StatelessWidget {
  const _MoreLine({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Padding(
      padding: const EdgeInsets.only(top: _rowGap),
      child: _RowCard(
        color: t.raised,
        child: Semantics(
          button: true,
          child: InkWell(
            onTap: () {
              hapticSelect(context);
              onTap();
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'อีก $count รายการ',
                        style: Theme.of(
                          context,
                        ).textTheme.labelLarge!.copyWith(color: t.ink2),
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, size: 18, color: t.ink2),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
