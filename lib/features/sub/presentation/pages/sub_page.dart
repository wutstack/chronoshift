import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/widgets/empty_state.dart';
import 'package:flutter/material.dart';

/// Lens Sub — บริการที่สมัครไว้ (ticket 10/11/12 จะใส่ของจริง)
class SubPage extends StatelessWidget {
  const SubPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmptyState(
      icon: Icons.credit_card_outlined,
      title: 'ยังไม่มี Subscription',
      message: 'แตะปุ่ม + ด้านล่างเพื่อเพิ่มบริการที่คุณสมัครไว้',
      accent: subAccent,
    );
  }
}
