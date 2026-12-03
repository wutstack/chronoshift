import 'dart:async';

import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/settings_row.dart';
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
            SettingsRow(
              icon: Icons.ios_share_rounded,
              label: exporting ? 'กำลังส่งออกข้อมูล…' : 'ส่งออกข้อมูล',
              semanticLabel: 'ส่งออกข้อมูล',
              // WORD JOINER กันคำว่าตัวตนหักกลางคำตอนตัวอักษรใหญ่
              subtitle: 'บันทึกข้อมูลของตัว\u2060ตนที่ใช้อยู่เป็นไฟล์ JSON',
              busy: exporting,
              onTap: exporting
                  ? null
                  : () {
                      hapticSelect(context);
                      final cubit = context.read<ExportCubit>();
                      unawaited(
                        runAndReportOutsideSheet(
                          context,
                          () async => (await cubit.export()).message,
                        ),
                      );
                    },
            ),
            if (state.message != null) ...[
              const SizedBox(height: 4),
              SheetStatusMessage(
                state.message!,
                isError: state.status == ExportStatus.failure,
              ),
              const SizedBox(height: 8),
            ],
          ],
        );
      },
    );
  }
}
