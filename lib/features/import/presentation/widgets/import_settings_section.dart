import 'dart:async';

import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/features/import/presentation/cubit/import_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ImportSettingsSection extends StatelessWidget {
  const ImportSettingsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ImportCubit, ImportState>(
      builder: (context, state) {
        final importing = state.status == ImportStatus.importing;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ImportAction(
              importing: importing,
              onTap: importing
                  ? null
                  : () {
                      hapticSelect(context);
                      unawaited(context.read<ImportCubit>().import());
                    },
            ),
            if (state.message != null) ...[
              const SizedBox(height: 4),
              Semantics(
                liveRegion: true,
                child: Text(
                  state.message!,
                  style: Theme.of(context).textTheme.labelSmall!.copyWith(
                    color: state.status == ImportStatus.failure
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

class _ImportAction extends StatelessWidget {
  const _ImportAction({
    required this.importing,
    required this.onTap,
  });

  final bool importing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: 'นำเข้าข้อมูล',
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
                    Icons.file_download_outlined,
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
                        importing ? 'กำลังนำเข้าข้อมูล…' : 'นำเข้าข้อมูล',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      Text(
                        'รวมข้อมูลจากไฟล์ JSON เข้ากับข้อมูลของตัวตนที่ใช้อยู่',
                        style: Theme.of(
                          context,
                        ).textTheme.labelSmall!.copyWith(color: t.ink2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (importing)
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
