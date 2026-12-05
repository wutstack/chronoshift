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
/// คืนโปรเจกต์ที่เพิ่งสร้าง หรือ `null` เมื่อแก้ไข ลบ หรือปิดไป
Future<Project?> openProjectSheet(BuildContext context, {Project? project}) =>
    showProjectSheet(
      context,
      projects: context.read<ProjectsCubit>(),
      filter: context.read<ProjectFilterCubit>(),
      project: project,
    );

/// เหมือน [openProjectSheet] แต่รับ cubit มาเอง ใช้จากใน sheet อื่นที่อยู่บน
/// Navigator ราก ซึ่งมองไม่เห็น provider ของหน้า เช่น ชิป "+ โปรเจกต์ใหม่"
/// ในฟอร์มงาน
Future<Project?> showProjectSheet(
  BuildContext context, {
  required ProjectsCubit projects,
  required ProjectFilterCubit filter,
  Project? project,
}) async {
  final draft = await showAppSheet<ProjectDraft>(
    context: context,
    builder: (sheetContext) => ProjectFormSheet(
      project: project,
      onSave: (draft) => Navigator.of(sheetContext).pop(draft),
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
  if (draft == null) return null;

  if (project == null) {
    return projects.create(
      name: draft.name,
      color: draft.color,
      startDate: draft.startDate,
      endDate: draft.endDate,
    );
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
  return null;
}
