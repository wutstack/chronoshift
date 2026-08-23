import 'dart:async';

import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/presentation/cubit/project_filter_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/projects_cubit.dart';
import 'package:chronoshifts/features/space/presentation/cubit/tasks_cubit.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_form_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// เปิดฟอร์มงาน แล้วต่อผลลัพธ์เข้ากับ cubit
Future<void> openTaskSheet(BuildContext context, {Task? task}) {
  final tasks = context.read<TasksCubit>();
  final projects = switch (context.read<ProjectsCubit>().state) {
    ProjectsLoaded(:final projects) => projects,
    ProjectsLoading() => const <Project>[],
  };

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
    builder: (sheetContext) => TaskFormSheet(
      projects: projects,
      task: task,
      // งานใหม่เกิดในโปรเจกต์ที่ผู้ใช้กรองอยู่ ไม่ใช่ตกกล่องเข้าให้ต้องย้ายเอง
      defaultProjectId: context.read<ProjectFilterCubit>().state,
      onSave: (draft) {
        Navigator.of(sheetContext).pop();
        save(draft);
      },
      onDelete: task == null
          ? null
          : () {
              Navigator.of(sheetContext).pop();
              unawaited(tasks.delete(task.id));
            },
    ),
  );
}
