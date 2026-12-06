import 'dart:async';

import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/features/space/presentation/cubit/projects_cubit.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/presentation/cubit/day_cubit.dart';
import 'package:chronoshifts/features/time/presentation/cubit/time_view_cubit.dart';
import 'package:chronoshifts/features/time/presentation/widgets/event_form_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// เปิดฟอร์มนัดหมาย แล้วต่อผลลัพธ์เข้ากับ cubit
///
/// [defaultDate] คือวันของนัดใหม่ ไม่ส่ง = วันที่มุมมองวันของ Time เปิดอยู่
Future<void> openEventSheet(
  BuildContext context, {
  Event? event,
  DateTime? defaultDate,
}) {
  final day = context.read<DayCubit>();
  final timeView = context.read<TimeViewCubit>();
  final projects = context.read<ProjectsCubit>().projectsOrEmpty;

  Future<void> save(EventDraft draft) async {
    if (event == null) {
      await day.create(
        title: draft.title,
        date: draft.date,
        start: draft.start,
        end: draft.end,
        kind: draft.kind,
        projectId: draft.projectId,
        meetingLink: draft.meetingLink,
        travelMinutes: draft.travelMinutes,
      );
    } else {
      await day.update(
        event.copyWith(
          title: draft.title,
          date: draft.date,
          start: draft.start,
          end: draft.end,
          kind: draft.kind,
          projectId: draft.projectId,
          meetingLink: draft.meetingLink,
          travelMinutes: draft.travelMinutes,
        ),
      );
    }

    // Event แสดงในมุมมองนัดหมายรายวันและปฏิทิน ไม่ใช่ Gantt/งานรายวัน และ
    // ผู้ใช้เปลี่ยนวันที่ในฟอร์มได้ หลัง persist สำเร็จจึงพาไปยังวันของ Event
    // เพื่อให้สิ่งที่เพิ่งบันทึกปรากฏทันที แทนที่จะดูเหมือนข้อมูลหาย
    // เพราะอยู่คนละ view. ปฏิทินเห็นนัดอยู่แล้วจึงไม่ต้องสลับ
    day.selectDate(draft.date);
    if (timeView.state != TimeView.calendar) timeView.select(TimeView.agenda);
  }

  return showAppSheet<void>(
    context: context,
    builder: (sheetContext) => EventFormSheet(
      projects: projects,
      event: event,
      // จาก Time นัดใหม่เกิดในวันที่ผู้ใช้เปิดดูอยู่ ไม่ใช่วันนี้เสมอ
      defaultDate: defaultDate ?? day.state.date,
      // ฟอร์มฟังนัดของวันในฟอร์มเอง ไม่ใช่วันที่มุมมองวันเปิดอยู่ — ผู้ใช้
      // เปลี่ยนวันในฟอร์มได้ ถ้าเทียบกับวันที่เปิดค้างไว้จะตรวจชนผิดวัน
      watchDay: day.watchDay,
      onSave: (draft) {
        Navigator.of(sheetContext).pop();
        unawaited(save(draft));
      },
      onCancel: () => Navigator.of(sheetContext).pop(),
      onDelete: event == null
          ? null
          : () {
              Navigator.of(sheetContext).pop();
              unawaited(day.delete(event.id));
            },
    ),
  );
}
