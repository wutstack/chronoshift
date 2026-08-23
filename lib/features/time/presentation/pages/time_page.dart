import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/widgets/empty_state.dart';
import 'package:flutter/material.dart';

/// Lens Time — ไทม์ไลน์ (ticket 07) และมุมมองรายวัน (ticket 08)
class TimePage extends StatelessWidget {
  const TimePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmptyState(
      icon: Icons.calendar_today_outlined,
      title: 'ยังไม่มีอะไรในตาราง',
      message: 'เพิ่มงานที่มีวันที่ หรือนัดหมาย แล้วมาดูที่นี่',
      accent: timeAccent,
    );
  }
}
