import 'package:chronoshifts/features/sub/domain/billing_countdown.dart';
import 'package:flutter_test/flutter_test.dart';

final _today = DateTime(2026, 9, 12);

void main() {
  group('daysUntilNextBilling', () {
    test('เลยกำหนดมาแล้วได้ค่าติดลบ', () {
      expect(
        daysUntilNextBilling(DateTime(2026, 9, 9), today: _today),
        -3,
      );
    });

    test('วันตัดเงินตรงกับวันนี้ได้ศูนย์', () {
      expect(daysUntilNextBilling(_today, today: _today), 0);
    });

    test('เทียบเฉพาะระดับวันไม่ขึ้นกับเวลา', () {
      expect(
        daysUntilNextBilling(
          DateTime(2026, 9, 13, 23),
          today: DateTime(2026, 9, 12, 8),
        ),
        1,
      );
    });
  });

  group('billingCountdownLabel', () {
    test('ติดลบเป็นเลยกำหนด', () {
      expect(billingCountdownLabel(-1), 'เลยกำหนด');
      expect(billingCountdownLabel(-10), 'เลยกำหนด');
    });

    test('ศูนย์เป็นวันนี้', () {
      expect(billingCountdownLabel(0), 'วันนี้');
    });

    test('หนึ่งเป็นพรุ่งนี้', () {
      expect(billingCountdownLabel(1), 'พรุ่งนี้');
    });

    test('มากกว่าหนึ่งเป็นอีก N วัน', () {
      expect(billingCountdownLabel(5), 'อีก 5 วัน');
      expect(billingCountdownLabel(6), 'อีก 6 วัน');
    });
  });

  group('billingReminderLevelOf', () {
    test('ติดลบและศูนย์เป็นระดับวิกฤต', () {
      expect(billingReminderLevelOf(-1), BillingReminderLevel.critical);
      expect(billingReminderLevelOf(0), BillingReminderLevel.critical);
      expect(billingReminderLevelOf(1), BillingReminderLevel.critical);
    });

    test('สองถึงห้าวันเป็นระดับเตือน', () {
      expect(billingReminderLevelOf(2), BillingReminderLevel.warning);
      expect(billingReminderLevelOf(5), BillingReminderLevel.warning);
    });

    test('หกวันขึ้นไปเป็นระดับปกติ', () {
      expect(billingReminderLevelOf(6), BillingReminderLevel.normal);
      expect(billingReminderLevelOf(30), BillingReminderLevel.normal);
    });
  });
}
