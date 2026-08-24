import 'dart:async';

import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/features/space/presentation/cubit/projects_cubit.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/presentation/cubit/day_cubit.dart';
import 'package:chronoshifts/features/time/presentation/widgets/event_form_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// เปิดฟอร์มนัดหมาย แล้วต่อผลลัพธ์เข้ากับ cubit
Future<void> openEventSheet(BuildContext context, {Event? event}) {
  final day = context.read<DayCubit>();
  final projects = context.read<ProjectsCubit>().projectsOrEmpty;

  void save(EventDraft draft) {
    if (event == null) {
      unawaited(
        day.create(
          title: draft.title,
          date: draft.date,
          start: draft.start,
          end: draft.end,
          kind: draft.kind,
          projectId: draft.projectId,
          meetingLink: draft.meetingLink,
        ),
      );
      return;
    }

    unawaited(
      day.update(
        event.copyWith(
          title: draft.title,
          date: draft.date,
          start: draft.start,
          end: draft.end,
          kind: draft.kind,
          projectId: draft.projectId,
          meetingLink: draft.meetingLink,
        ),
      ),
    );
  }

  return showAppSheet<void>(
    context: context,
    builder: (sheetContext) => EventFormSheet(
      projects: projects,
      event: event,
      // นัดใหม่เกิดในวันที่ผู้ใช้เปิดดูอยู่ ไม่ใช่วันนี้เสมอ
      defaultDate: day.state.date,
      onSave: (draft) {
        Navigator.of(sheetContext).pop();
        save(draft);
      },
      onDelete: event == null
          ? null
          : () {
              Navigator.of(sheetContext).pop();
              unawaited(day.delete(event.id));
            },
    ),
  );
}
