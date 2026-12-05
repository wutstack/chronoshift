import 'dart:async';

import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/settings/presentation/cubit/sub_visibility_cubit.dart';
import 'package:chronoshifts/features/shell/widgets/add_chooser_sheet.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_sheet_launcher.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_sheet_launcher.dart';
import 'package:chronoshifts/features/time/presentation/widgets/event_sheet_launcher.dart';
import 'package:chronoshifts/features/today/presentation/cubit/today_cubit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// ปุ่ม + มีปุ่มเดียวบน shell แต่สร้างของคนละอย่างตาม Lens ที่เปิดอยู่
///
/// Space / Time / Sub เปิดฟอร์มของตัวเองทันที Today ไม่มีข้อมูลของตัวเอง
/// จึงถามก่อนว่าจะเพิ่มอะไร
///
/// [onChooserOpen] ได้ `true` ตอนตัวเลือกของ Today เปิด และ `false` ตอนมันปิด
/// (ก่อนฟอร์มที่เลือกจะเปิด) ปุ่ม + ใช้หมุนเป็น ×
void openAddSheet(
  BuildContext context,
  Lens lens, {
  ValueChanged<bool>? onChooserOpen,
}) {
  switch (lens) {
    case Lens.today:
      unawaited(_addFromToday(context, onChooserOpen));
    case Lens.space:
      unawaited(openTaskSheet(context));
    case Lens.time:
      unawaited(openEventSheet(context));
    case Lens.sub:
      unawaited(openSubscriptionSheet(context));
  }
}

/// งานกับนัดที่เพิ่มจาก Today ตั้งเป็นวันนี้ ของที่เพิ่งเพิ่มจะได้โผล่ในหน้านี้
/// ทันที — ไม่ใช้วันที่ที่ Time เปิดค้างไว้ ซึ่งอาจเป็นวันอื่น
Future<void> _addFromToday(
  BuildContext context,
  ValueChanged<bool>? onChooserOpen,
) async {
  onChooserOpen?.call(true);
  final choice = await showAddChooser(
    context,
    includeSubscription: !context.read<SubVisibilityCubit>().state,
  );
  onChooserOpen?.call(false);
  if (choice == null || !context.mounted) return;

  // อ่านหลังเลือกแล้ว ตัวเลือกอาจเปิดค้างข้ามเที่ยงคืน
  final today = dateOnly(context.read<TodayCubit>().state.now);
  switch (choice) {
    case AddChoice.task:
      await openTaskSheet(context, defaultDate: today);
    case AddChoice.event:
      await openEventSheet(context, defaultDate: today);
    case AddChoice.subscription:
      await openSubscriptionSheet(context);
  }
}
