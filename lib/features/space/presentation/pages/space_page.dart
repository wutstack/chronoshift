import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/widgets/empty_state.dart';
import 'package:flutter/material.dart';

/// Lens Space — งานจัดกลุ่มตามโปรเจกต์ (ticket 03/04 จะใส่ของจริง)
class SpacePage extends StatelessWidget {
  const SpacePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmptyState(
      icon: Icons.inbox_outlined,
      title: 'ยังไม่มีงาน',
      message: 'แตะปุ่ม + ด้านล่างเพื่อเพิ่มงานแรกของคุณ',
      accent: spaceAccent,
    );
  }
}
