import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:chronoshifts/features/time/presentation/cubit/time_view_cubit.dart';
import 'package:flutter/material.dart';

/// ตัวสลับ "ไทม์ไลน์ / วันนี้ / นัดหมาย" ใต้หัวข้อของ Lens Time
class TimeViewToggle extends StatelessWidget {
  const TimeViewToggle({
    required this.current,
    required this.onSelect,
    super.key,
  });

  final TimeView current;
  final ValueChanged<TimeView> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final index = TimeView.values.indexOf(current);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 2, 16, 14),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: t.sunk,
        borderRadius: BorderRadius.circular(14),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final segmentWidth = constraints.maxWidth / TimeView.values.length;
          // จอแคบหรือตัวอักษรใหญ่ ไอคอนจะเบียดชื่อมุมมองจนถูกตัด ชื่อสำคัญกว่า
          final showIcons =
              segmentWidth >= scaledLength(context, 84);

          return Stack(
            children: [
              AnimatedPositioned(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 360),
                curve: Curves.easeOutBack,
                left: segmentWidth * index,
                top: 0,
                bottom: 0,
                width: segmentWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: t.surface,
                    borderRadius: BorderRadius.circular(11),
                    boxShadow: t.shadowCard,
                  ),
                ),
              ),
              Row(
                children: [
                  for (final view in TimeView.values)
                    Expanded(
                      child: _Segment(
                        view: view,
                        selected: view == current,
                        showIcon: showIcons,
                        onTap: () {
                          // "วันนี้" เป็นทั้งมุมมองและทางลัดกลับมาวันปัจจุบัน
                          // จึงต้องกดซ้ำได้แม้กำลังอยู่มุมมองนี้ ส่วนมุมมองอื่น
                          // ไม่ต้อง emit ซ้ำเมื่อแตะตัวที่เลือกอยู่แล้ว
                          if (view == current && view != TimeView.today) return;
                          hapticSelect(context);
                          onSelect(view);
                        },
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.view,
    required this.selected,
    required this.showIcon,
    required this.onTap,
  });

  final TimeView view;
  final bool selected;
  final bool showIcon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: MinTapTarget(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (showIcon) ...[
                  Icon(
                    view == TimeView.gantt
                        ? Icons.view_timeline_outlined
                        : view == TimeView.today
                        ? Icons.today_outlined
                        : Icons.event_note_outlined,
                    size: 16,
                    color: selected ? t.inkOf(timeAccent) : t.ink2,
                  ),
                  const SizedBox(width: 7),
                ],
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      view.label,
                      style: Theme.of(context).textTheme.labelLarge!.copyWith(
                        color: selected ? t.inkOf(timeAccent) : t.ink2,
                      ),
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
