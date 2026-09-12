import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/features/time/presentation/cubit/time_view_cubit.dart';
import 'package:flutter/material.dart';

/// ตัวสลับ "ไทม์ไลน์ / วัน" ใต้หัวข้อของ Lens Time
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

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 2, 16, 14),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: t.sunk,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (final view in TimeView.values)
            Expanded(
              child: _Segment(
                view: view,
                selected: view == current,
                onTap: () {
                  if (view == current) return;
                  hapticSelect(context);
                  onSelect(view);
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.view,
    required this.selected,
    required this.onTap,
  });

  final TimeView view;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: MinTapTarget(
          child: AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              color: selected ? t.surface : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
              boxShadow: selected ? t.shadowCard : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  view == TimeView.gantt
                      ? Icons.view_timeline_outlined
                      : Icons.event_note_outlined,
                  size: 16,
                  color: selected ? t.inkOf(timeAccent) : t.ink2,
                ),
                const SizedBox(width: 7),
                Text(
                  view.label,
                  style: Theme.of(context).textTheme.labelLarge!.copyWith(
                    color: selected ? t.inkOf(timeAccent) : t.ink2,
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
