import 'dart:async';

import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/features/export/presentation/cubit/export_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ExportSettingsSection extends StatelessWidget {
  const ExportSettingsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ExportCubit, ExportState>(
      builder: (context, state) {
        final exporting = state.status == ExportStatus.exporting;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ExportAction(
              exporting: exporting,
              onTap: exporting
                  ? null
                  : () {
                      hapticSelect(context);
                      unawaited(context.read<ExportCubit>().export());
                    },
            ),
            if (state.message != null) ...[
              const SizedBox(height: 4),
              Semantics(
                liveRegion: true,
                child: Text(
                  state.message!,
                  style: Theme.of(context).textTheme.labelSmall!.copyWith(
                    color: state.status == ExportStatus.failure
                        ? Theme.of(context).colorScheme.error
                        : context.tokens.ink2,
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
        );
      },
    );
  }
}

class _ExportAction extends StatelessWidget {
  const _ExportAction({
    required this.exporting,
    required this.onTap,
  });

  final bool exporting;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: 'ส่งออกข้อมูล',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: MinTapTarget(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 11),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: t.inset,
                    borderRadius: BorderRadius.circular(radiusInput),
                  ),
                  child: Icon(
                    Icons.ios_share_rounded,
                    size: 18,
                    color: t.ink2,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        exporting ? 'กำลังส่งออกข้อมูล…' : 'ส่งออกข้อมูล',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      Text(
                        'บันทึกข้อมูลของตัวตนที่ใช้อยู่เป็นไฟล์ JSON',
                        style: Theme.of(
                          context,
                        ).textTheme.labelSmall!.copyWith(color: t.ink2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (exporting)
                  const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
