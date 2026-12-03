import 'dart:async';

import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/presentation/cubit/project_filter_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/projects_cubit.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_form_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// เปิดฟอร์มโปรเจกต์ แล้วต่อผลลัพธ์เข้ากับ cubit
///
/// แยกจากตัวฟอร์มเพื่อให้ฟอร์มยังเทสต์ได้โดยไม่ต้องมี cubit
Future<void> openProjectSheet(BuildContext context, {Project? project}) {
  final projects = context.read<ProjectsCubit>();
  final filter = context.read<ProjectFilterCubit>();

  void save(ProjectDraft draft) {
    if (project == null) {
      unawaited(
        projects.create(
          name: draft.name,
          color: draft.color,
          startDate: draft.startDate,
          endDate: draft.endDate,
        ),
      );
      return;
    }

    unawaited(
      projects.update(
        project.copyWith(
          name: draft.name,
          color: draft.color,
          startDate: draft.startDate,
          endDate: draft.endDate,
        ),
      ),
    );
  }

  return showAppSheet<void>(
    context: context,
    builder: (sheetContext) => ProjectFormSheet(
      project: project,
      onSave: (draft) {
        Navigator.of(sheetContext).pop();
        save(draft);
      },
      onCancel: () => Navigator.of(sheetContext).pop(),
      onDelete: project == null
          ? null
          : () {
              Navigator.of(sheetContext).pop();
              // เคลียร์ตัวกรองก่อน ไม่งั้นจอจะว่างเพราะกรองโปรเจกต์ที่ลบไปแล้ว
              filter.clearIfSelected(project.id);
              unawaited(projects.delete(project.id));
            },
    ),
  );
}
