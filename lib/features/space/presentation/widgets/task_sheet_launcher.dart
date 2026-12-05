import 'dart:async';

import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/presentation/cubit/project_filter_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/projects_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/tasks_cubit.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_sheet_launcher.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_form_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// เปิดฟอร์มงาน แล้วต่อผลลัพธ์เข้ากับ cubit
Future<void> openTaskSheet(
  BuildContext context, {
  Task? task,
  DateTime? defaultDate,
}) {
  final tasks = context.read<TasksCubit>();
  final projectsCubit = context.read<ProjectsCubit>();
  final filter = context.read<ProjectFilterCubit>();
  final projects = projectsCubit.projectsOrEmpty;
  final filterId = filter.state;

  void save(TaskDraft draft) {
    if (task == null) {
      unawaited(
        tasks.create(
          title: draft.title,
          projectId: draft.projectId,
          startDate: draft.startDate,
          endDate: draft.endDate,
          detail: draft.detail,
          note: draft.note,
        ),
      );
      return;
    }

    unawaited(
      tasks.update(
        task.copyWith(
          title: draft.title,
          projectId: draft.projectId,
          startDate: draft.startDate,
          endDate: draft.endDate,
          detail: draft.detail,
          note: draft.note,
        ),
      ),
    );
  }

  return showAppSheet<void>(
    context: context,
    // sheet อยู่บน Navigator ราก มองไม่เห็น provider ของหน้า ต้องส่ง cubit เอง
    // รายการโปรเจกต์ตามฐานข้อมูลระหว่างเปิดอยู่ โปรเจกต์ที่สร้างจากชิป
    // "+ โปรเจกต์ใหม่" หรือที่ซิงก์เข้ามาจะขึ้นเป็นชิปทันที
    builder: (sheetContext) => BlocBuilder<ProjectsCubit, ProjectsState>(
      bloc: projectsCubit,
      builder: (_, _) => TaskFormSheet(
        projects: projectsCubit.projectsOrEmpty,
        task: task,
        // งานใหม่เกิดในโปรเจกต์ที่ผู้ใช้กรองอยู่
        // ไม่ใช่ตกกล่องเข้าให้ต้องย้ายเอง
        // ตัวกรองอาจเป็นกล่องเข้าหรือโปรเจกต์ที่ไม่มีแล้ว ถ้าส่งต่อตรง ๆ
        // repository จะปฏิเสธตอนบันทึกใน unawaited() แล้วงานหายเงียบ ๆ
        defaultProjectId: projects.any((p) => p.id == filterId)
            ? filterId
            : null,
        defaultDate: defaultDate,
        onSave: (draft) {
          Navigator.of(sheetContext).pop();
          save(draft);
        },
        onCancel: () => Navigator.of(sheetContext).pop(),
        onDelete: task == null
            ? null
            : () {
                Navigator.of(sheetContext).pop();
                unawaited(tasks.delete(task.id));
              },
        onCreateProject: () => showProjectSheet(
          sheetContext,
          projects: projectsCubit,
          filter: filter,
        ),
      ),
    ),
  );
}
