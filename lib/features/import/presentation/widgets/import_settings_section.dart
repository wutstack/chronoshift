import 'dart:async';

import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/settings_row.dart';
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
            SettingsRow(
              icon: Icons.file_download_outlined,
              label: importing ? 'กำลังนำเข้าข้อมูล…' : 'นำเข้าข้อมูล',
              semanticLabel: 'นำเข้าข้อมูล',
              // WORD JOINER กันคำหักกลางคำตอนตัวอักษรใหญ่
              subtitle:
                  'รวมข้อมูลจากไฟล์ JSON '
                  'เข้า\u2060กับข้อมูลของตัว\u2060ตนที่ใช้อยู่',
              busy: importing,
              onTap: importing
                  ? null
                  : () {
                      hapticSelect(context);
                      final cubit = context.read<ImportCubit>();
                      unawaited(
                        runAndReportOutsideSheet(
                          context,
                          () async => (await cubit.import()).message,
                        ),
                      );
                    },
            ),
            if (state.message != null) ...[
              const SizedBox(height: 4),
              SheetStatusMessage(
                state.message!,
                isError: state.status == ImportStatus.failure,
              ),
              const SizedBox(height: 8),
            ],
          ],
        );
      },
    );
  }
}
