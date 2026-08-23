import 'package:chronoshifts/core/domain/date_status.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/app_strings.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:flutter/material.dart';

/// ชิปช่วงวันที่ที่ใช้ร่วมกันทุกส่วนของแอป
class DateStatusChip extends StatelessWidget {
  const DateStatusChip({
    required this.start,
    required this.end,
    required this.today,
    super.key,
  });

  final DateTime? start;
  final DateTime? end;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final status = dateStatus(start, end, today: today);
    final range = thaiRange(start, end);
    final statusLabel = AppStrings.dateStatus(status);
    final text = range ?? statusLabel;
    final semanticLabel = range == null ? statusLabel : '$range $statusLabel';
    final t = context.tokens;
    final colors = t.statusChipColors(status);

    return Semantics(
      container: true,
      label: semanticLabel,
      child: Container(
        padding: t.statusChipPadding,
        decoration: BoxDecoration(
          color: colors.background,
          borderRadius: BorderRadius.circular(t.statusChipRadius),
        ),
        child: ExcludeSemantics(
          child: Text(
            text,
            style: Theme.of(context).textTheme.labelSmall!.copyWith(
              color: colors.foreground,
            ),
          ),
        ),
      ),
    );
  }
}
