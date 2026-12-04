import 'dart:async';

import 'package:chronoshifts/core/lens.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/space/presentation/widgets/task_sheet_launcher.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/subscription_sheet_launcher.dart';
import 'package:chronoshifts/features/time/presentation/widgets/event_sheet_launcher.dart';
import 'package:chronoshifts/features/today/presentation/cubit/today_cubit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// ปุ่ม + มีปุ่มเดียวบน shell แต่สร้างของคนละอย่างตาม Lens ที่เปิดอยู่
///
/// ที่นี่คือจุดต่อของสามฟอร์ม แต่ละ ticket มาเสียบสาขาของตัวเอง:
/// งาน (ticket 04) · นัดหมาย (ticket 08) · บริการ (ticket 10)
/// Today สร้างงานของวันนี้ไปก่อน ตัวเลือกหลายชนิดมาใน today-tickets/03
void openAddSheet(BuildContext context, Lens lens) {
  switch (lens) {
    case Lens.today:
      final today = dateOnly(context.read<TodayCubit>().state.now);
      unawaited(openTaskSheet(context, defaultDate: today));
    case Lens.space:
      unawaited(openTaskSheet(context));
    case Lens.time:
      unawaited(openEventSheet(context));
    case Lens.sub:
      unawaited(openSubscriptionSheet(context));
  }
}
