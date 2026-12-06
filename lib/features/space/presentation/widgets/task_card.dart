import 'dart:async';

import 'package:chronoshifts/core/domain/date_status.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/date_status_chip.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:flutter/material.dart';

/// งานหนึ่งแถวในการ์ดโปรเจกต์ของ Space
///
/// ไม่มีกรอบของตัวเอง กรอบเป็นของ `TaskGroupCard` รายการยาว ๆ จะได้ไม่เต็มไป
/// ด้วยเส้นขอบกับเงาซ้อนกัน ช่วงวันที่อยู่ใต้ชื่อ ชิปสถานะอยู่ขวา ถ้าชิปทำให้
/// ชื่องานเหลือแคบเกินไปชิปลงไปต่อท้ายวันที่ ชื่อภาษาไทยจะได้ไม่หักกลางคำ
///
/// มุมมองวันนี้ของ Time ใช้แถวเดียวกันโดยไม่มีช่องติ๊ก ([onToggleDone] เป็น
/// `null`) และใช้ป้ายของวันที่เปิดดู ([chip]) แทนชิปสถานะ
class TaskCard extends StatelessWidget {
  const TaskCard({
    required this.task,
    required this.onTap,
    required this.onToggleDone,
    required this.today,
    this.accent = spaceAccent,
    this.chip,
    super.key,
  });

  final Task task;
  final VoidCallback onTap;

  /// `null` = ไม่มีช่องติ๊ก
  final VoidCallback? onToggleDone;

  /// ป้ายท้ายแถวแทนชิปสถานะของช่วงวันที่ `null` = ใช้ชิปสถานะ
  final StatusChip? chip;

  /// "วันนี้" ที่หน้าจออ่านมาให้ — การ์ดห้ามอ่านนาฬิกาเอง ไม่งั้นการ์ดแต่ละใบ
  /// จะคิดคนละเวลาตอนแอปถูกเปิดค้างคร่อมเที่ยงคืน
  final DateTime today;

  /// สีของโปรเจกต์ที่งานสังกัด ใช้กับช่องติ๊ก
  final PaletteColor accent;

  /// ชื่องานต้องเหลือกว้างอย่างน้อยเท่านี้ (ขยายตามตัวอักษร) ชิปถึงวางข้างได้
  static const _minTitleWidth = 120.0;
  static const _chipGap = 10.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final detail = task.detail.trim();
    final range = thaiRange(task.startDate, task.endDate);
    final hasNote = task.note.trim().isNotEmpty;
    // งานที่เสร็จแล้วไม่มีชิป งานที่ปิดไปแล้วแต่เลยกำหนดยังโชว์ชิปแดงอยู่
    // จะทำให้ผู้ใช้กวาดตาแล้วเห็นของค้างที่ไม่มีอยู่จริง
    final status = task.done
        ? null
        : dateStatus(task.startDate, task.endDate, today: today);
    final custom = chip;
    final Widget? badge =
        custom ?? (status == null ? null : DateStatusChip(status: status));

    Widget info({required bool chipBelow}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          task.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: text.bodyLarge!.copyWith(
            fontWeight: FontWeight.w600,
            color: task.done ? t.ink2 : null,
            decoration: task.done ? TextDecoration.lineThrough : null,
          ),
        ),
        if (detail.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              detail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodySmall!.copyWith(color: t.ink2),
            ),
          ),
        if (range != null || hasNote || (chipBelow && badge != null))
          Padding(
            padding: const EdgeInsets.only(top: 3),
            // แต่ละส่วนขึ้นบรรทัดใหม่ทั้งก้อน ช่วงวันที่ไม่หักกลางคำ
            child: Wrap(
              spacing: 10,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (range != null)
                  Text(range, style: text.bodySmall!.copyWith(color: t.ink3)),
                if (hasNote) _NoteBadge(color: t.ink2),
                if (chipBelow && badge != null) badge,
              ],
            ),
          ),
      ],
    );

    final toggle = onToggleDone;
    final content = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (toggle != null)
          Padding(
            padding: const EdgeInsets.only(left: 6),
            child: TaskDoneBox(
              done: task.done,
              accent: accent,
              onToggle: toggle,
            ),
          ),
        Expanded(
          child: Padding(
            // บนสุด 13 ให้บรรทัดแรกอยู่แนวเดียวกับกลางช่องติ๊ก
            padding: EdgeInsets.fromLTRB(toggle == null ? 16 : 2, 13, 16, 12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (badge == null) return info(chipBelow: false);
                final badgeWidth =
                    custom?.widthIn(context) ??
                    DateStatusChip.widthOf(context, status!);
                final room = constraints.maxWidth - badgeWidth - _chipGap;
                if (room < scaledLength(context, _minTitleWidth)) {
                  return info(chipBelow: true);
                }
                return Row(
                  children: [
                    Expanded(child: info(chipBelow: false)),
                    const SizedBox(width: _chipGap),
                    badge,
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );

    return Semantics(
      // แถวเป็นโหนดของตัวเอง ถ้าไม่ใช่ แถวแรกที่ไม่ชนกับโหนดอื่นจะรวมเข้ากับ
      // โหนดของการ์ดทั้งใบที่ ListView สร้างให้ TalkBack จะไฮไลต์ทั้งการ์ดเป็น
      // งานนั้น และอ่านงานก่อนหัวการ์ด
      container: true,
      button: true,
      child: InkWell(
        onTap: onTap,
        highlightColor: t.inset,
        // งานที่เสร็จแล้วบอกด้วยสีรองและขีดฆ่า
        // ถ้าหรี่ทั้งแถว contrast จะตกเกณฑ์ ทั้งที่ยังต้องอ่านออกและกดแก้ได้
        child: content,
      ),
    );
  }
}

/// ช่องติ๊กว่าเสร็จ — กดแล้วสั่นเบา ๆ และบอกสถานะให้ screen reader
///
/// Today ใช้ตัวเดียวกันนี้ ติ๊กงานจากหน้าไหนก็ต้องหน้าตาและเสียงเหมือนกัน
/// ติ๊กแล้วช่องเด้งเป็นสีเต็มตาม [motionTick] ลดการเคลื่อนไหวแล้วเปลี่ยนทันที
class TaskDoneBox extends StatefulWidget {
  const TaskDoneBox({
    required this.done,
    required this.accent,
    required this.onToggle,
    this.taskTitle,
    super.key,
  });

  final bool done;
  final PaletteColor accent;
  final VoidCallback onToggle;

  /// ชื่องานที่ screen reader อ่านคู่กับสถานะ
  ///
  /// ใน Space แถวของงานอยู่ใต้หัวกลุ่มเสมอ ไล่ฟังตามลำดับก็รู้ว่าเป็นช่องของ
  /// งานไหน แต่ Today ผสมงานจากทุกโปรเจกต์ไว้ในรายการเดียว ช่องติ๊กจึงต้อง
  /// บอกชื่องานเอง
  final String? taskTitle;

  @override
  State<TaskDoneBox> createState() => _TaskDoneBoxState();
}

class _TaskDoneBoxState extends State<TaskDoneBox>
    with SingleTickerProviderStateMixin {
  /// เด้งตอนเพิ่งติ๊ก — หยุดอยู่ที่ปลาย (ขนาดปกติ) จนกว่าจะติ๊กครั้งถัดไป
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: motionTick,
    value: 1,
  );

  /// เล็กลงแล้วพองเกินแล้วกลับขนาดปกติ ตามจังหวะ `pop` ในดีไซน์
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0.6, end: 1.2), weight: 60),
    TweenSequenceItem(tween: Tween(begin: 1.2, end: 1), weight: 40),
  ]).animate(_pop);

  @override
  void didUpdateWidget(TaskDoneBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.done || !widget.done) return;
    final duration = context.motion(motionTick);
    if (duration == Duration.zero) return;
    _pop.duration = duration;
    unawaited(_pop.forward(from: 0));
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  void _tap() {
    if (widget.done) {
      hapticSelect(context);
    } else {
      hapticTick(context);
    }
    widget.onToggle();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final done = widget.done;
    final accent = widget.accent;
    final duration = context.motion(motionTick);

    return Semantics(
      checked: done,
      label: [
        ?widget.taskTitle,
        if (done) 'เสร็จแล้ว' else 'ยังไม่เสร็จ',
      ].join(' '),
      child: GestureDetector(
        onTap: _tap,
        child: MinTapTarget(
          child: ScaleTransition(
            scale: _scale,
            child: AnimatedContainer(
              duration: duration,
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: done ? accent.hex : t.surface,
                borderRadius: BorderRadius.circular(radiusCheckbox),
                // สีหลักบางสีต่ำกว่า 3:1 บนพื้นการ์ด ขอบช่องติ๊กต้องเห็นว่า
                // กดได้
                border: done
                    ? null
                    : Border.all(color: t.inkOf(accent), width: 2),
              ),
              child: AnimatedScale(
                scale: done ? 1 : 0,
                duration: duration,
                curve: curveTick,
                child: Icon(
                  Icons.check_rounded,
                  size: 18,
                  color: t.inkOnFill(accent.hex),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// ป้ายบอกว่างานใบนี้มีหมายเหตุ โดยไม่ต้องกางข้อความออกมาทั้งก้อน
class _NoteBadge extends StatelessWidget {
  const _NoteBadge({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.sticky_note_2_outlined, size: 13, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            'หมายเหตุ',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.labelSmall!.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
