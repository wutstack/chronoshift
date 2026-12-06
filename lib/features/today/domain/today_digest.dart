import 'package:chronoshifts/core/domain/date_status.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/domain/task_grouping.dart';
import 'package:chronoshifts/features/sub/domain/billing_countdown.dart';
import 'package:chronoshifts/features/sub/domain/billing_schedule.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/subscription_summary.dart';
import 'package:chronoshifts/features/time/domain/conflict.dart';
import 'package:chronoshifts/features/time/domain/day_agenda.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';

/// แถวสูงสุดของหมวดงานและหมวดบริการบน Today
///
/// หน้าแรกต้องเห็นครบทุกหมวดโดยไม่ต้องเลื่อนไกล ผู้ใช้ที่มีงานค้างสามสิบงาน
/// จะหาหมวดนัดหมายไม่เจอถ้าแสดงหมด ที่เหลือนับเป็น "อีก N รายการ" แทน
/// หมวดนัดหมายไม่ถูกจำกัด เพราะนัดในวันเดียวมีไม่มาก และขาดนัดไหนไปไม่ได้
const todayListLimit = 5;

/// หมวดใกล้ตัดเงินดูไปข้างหน้ากี่วัน นับวันนี้เป็นวันที่ 0
///
/// เจ็ดวัน ไม่ใช่เฉพาะวันนี้ เพราะวันตัดเงินตรงกับวันนี้มีไม่บ่อย
/// หมวดนี้จะว่างแทบทุกวัน (ADR-0008)
const upcomingChargeWindowDays = 7;

/// ทำไมงานนี้ถึงขึ้นใน Today
enum TodayTaskStatus { overdue, due, inProgress }

/// งานหนึ่งแถวใน Today — `overdueDays` มีค่าเฉพาะงานที่เลยกำหนด นอกนั้นเป็น 0
typedef TodayTask = ({Task task, TodayTaskStatus status, int overdueDays});

extension TodayTaskX on TodayTask {
  /// คำบนป้ายของงาน
  ///
  /// "ครบกำหนด" กับ "ช่วงทำงาน" ยืมจากมุมมองวันของ Time ให้เป็นคำเดียวกัน
  /// ทั้งแอป ไม่งั้นวันหนึ่งที่ใครแก้ฝั่งเดียว สองจอจะเรียกงานเดียวกันต่างกัน
  String get label => switch (status) {
    TodayTaskStatus.overdue => 'เลยกำหนด $overdueDays วัน',
    TodayTaskStatus.due => (task: task, due: true).label,
    TodayTaskStatus.inProgress => (task: task, due: false).label,
  };
}

/// นัดหนึ่งแถวใน Today
///
/// - `conflictWith` คือนัดที่ชนด้วย (`null` = ไม่ชน) ตามกติกาใน
///   `conflict.dart`
/// - `past` คือเวลาจบผ่านไปแล้ว ยังแสดงอยู่เพื่อให้เห็นภาพทั้งวัน แต่ไม่ใช่
///   นัดถัดไป
typedef TodayEvent = ({Event event, Event? conflictWith, bool past});

extension TodayEventX on TodayEvent {
  /// เวลาที่ต้องออกเดินทาง หรือ `null` ถ้าไม่ต้องเดินทาง
  ///
  /// ขอบซ้ายของช่วงไม่ว่าง ตัวเดียวกับแถบเวลาเดินทางในมุมมองวันของ Time
  /// และเงื่อนไขเดียวกัน คือเฉพาะนัดออนไซต์ที่มีเวลาเดินทาง อาจติดลบเมื่อ
  /// ต้องออกก่อนเที่ยงคืน ให้แสดงผ่าน `formatDayTime` ซึ่งวนค่าให้เอง
  Duration? get leaveAt =>
      event.kind == EventKind.onsite && event.travelMinutes > 0
      ? event.busy.from
      : null;
}

/// นัดถัดไปพร้อมระยะเวลาจนถึงเวลาเริ่ม
///
/// `startsIn` ติดลบหรือศูนย์เมื่อนัดเริ่มไปแล้วแต่ยังไม่จบ
typedef TodayNextEvent = ({TodayEvent item, Duration startsIn});

extension TodayNextEventX on TodayNextEvent {
  /// นัดนี้กำลังเกิดอยู่
  bool get ongoing => startsIn <= Duration.zero;

  /// ความยาวทั้งนัด
  Duration get length => item.event.end - item.event.start;

  /// ส่วนของนัดที่ผ่านไปแล้ว 0–1 นัดที่ยังไม่เริ่มเป็น 0
  double get elapsed {
    if (!ongoing || length <= Duration.zero) return 0;
    return (-startsIn.inSeconds / length.inSeconds).clamp(0.0, 1.0);
  }

  /// เวลาที่เหลือก่อนนัดจบ นัดที่ยังไม่เริ่มคือความยาวทั้งนัด
  Duration get remaining => ongoing ? length + startsIn : length;
}

/// รายการที่ถูกตัดไว้ที่ [todayListLimit] แถว พร้อมจำนวนทั้งหมดก่อนตัด
class TodayList<T> {
  TodayList(List<T> all)
    : items = List.unmodifiable(all.take(todayListLimit)),
      total = all.length;

  /// แถวที่แสดง
  final List<T> items;

  /// จำนวนทั้งหมดก่อนตัด
  final int total;

  /// จำนวนที่ไม่ได้แสดง ใช้กับแถว "อีก N รายการ"
  int get more => total - items.length;

  bool get isEmpty => total == 0;
}

/// ทุกอย่างที่ Today ต้องใช้วาดทั้งหน้า
class TodayDigest {
  const TodayDigest({
    required this.today,
    required this.greeting,
    required this.tasks,
    required this.overdueTaskCount,
    required this.events,
    required this.nextEvent,
    required this.charges,
    required this.upcomingChargeTotal,
    required this.upcomingChargeCount,
    required this.chargedThisMonth,
  });

  /// วันที่ของ Today (ตัดเวลาออกแล้ว)
  final DateTime today;

  /// คำทักทายตามช่วงเวลา
  final String greeting;

  /// งานที่ต้องสนใจวันนี้ เรียง เลยกำหนด → ครบกำหนด → ช่วงทำงาน
  final TodayList<TodayTask> tasks;

  /// จำนวนงานที่เลยกำหนดทั้งหมด รวมที่ถูกตัดออกจาก [tasks]
  final int overdueTaskCount;

  /// นัดทั้งหมดของวันนี้ เรียงตามเวลาเริ่ม ไม่ถูกจำกัดจำนวน
  final List<TodayEvent> events;

  /// นัดแรกที่ยังไม่จบ หรือ `null` ถ้าวันนี้ไม่มีนัดเหลือแล้ว
  final TodayNextEvent? nextEvent;

  /// บริการที่ตัดเงินภายใน [upcomingChargeWindowDays] วัน รวมที่เลยกำหนด
  final TodayList<UpcomingSubscriptionCharge> charges;

  /// เงินที่จะถูกตัดจริงภายในหน้าต่าง ไม่นับรายการที่เลยกำหนด
  final double upcomingChargeTotal;

  /// จำนวนบริการที่ทำให้เกิด [upcomingChargeTotal]
  final int upcomingChargeCount;

  /// ยอดตัดเงินเดือนนี้ ตัวเดียวกับการ์ดสรุปของ Sub
  final double chargedThisMonth;

  /// ไม่มีอะไรให้แสดงเลย ใช้ตัดสินใจแสดงหน้าว่างทั้งหน้า
  bool get isEmpty => tasks.isEmpty && events.isEmpty && charges.isEmpty;

  /// นัดที่ยังไม่จบ เรียงตามเวลาเริ่ม — นัดที่กำลังเกิดอยู่นับด้วย
  List<TodayEvent> get upcomingEvents => [
    for (final item in events)
      if (!item.past) item,
  ];
}

/// สร้างข้อมูลทั้งหน้าของ Today
///
/// รับ [now] เป็นพารามิเตอร์ ห้ามอ่านนาฬิกาเอง — วันนี้คือวันของ [now]
/// และนัดถัดไปเทียบกับเวลาของ [now] ระดับนาที
///
/// ส่งนัดมาทั้งหมดก็ได้ นัดของวันอื่นถูกกรองออกที่นี่ เมื่อซ่อน Sub
/// ให้ส่ง [subscriptions] เป็นรายการว่าง
TodayDigest buildTodayDigest({
  required List<Task> tasks,
  required List<Event> events,
  required List<Subscription> subscriptions,
  required DateTime now,
}) {
  final today = dateOnly(now);
  final taskRows = todayTasks(tasks, today: today);
  final eventRows = todayEvents(events, now: now);
  final chargeRows = upcomingCharges(subscriptions, today: today);
  final window = _chargesInWindow(subscriptions, today: today);

  return TodayDigest(
    today: today,
    greeting: todayGreeting(now),
    tasks: TodayList(taskRows),
    overdueTaskCount: taskRows
        .where((t) => t.status == TodayTaskStatus.overdue)
        .length,
    events: eventRows,
    nextEvent: nextEventOf(eventRows, now: now),
    charges: TodayList(chargeRows),
    upcomingChargeTotal: window.total,
    upcomingChargeCount: window.count,
    chargedThisMonth:
        buildSubscriptionSummary(
          subscriptions,
          today: today,
        )?.chargedThisMonth ??
        0,
  );
}

/// งานวันนี้หมดเพราะผู้ใช้ติ๊กจากหน้า Today — เงื่อนไขของการฉลอง
///
/// จริงเมื่อรายการเปลี่ยนจากมีอย่างน้อยหนึ่งงาน ([before]) เป็นว่าง ([after])
/// และงานที่หลุดออกไปในการเปลี่ยนครั้งนี้มีงานที่ผู้ใช้ติ๊กจากหน้านี้ ([ticked]
/// คือ id ของงานเหล่านั้น) งานที่หายด้วยเหตุอื่น เช่น เลื่อนวัน ลบ หรือติ๊กจาก
/// Lens อื่น ไม่นับ
bool clearedByTicking({
  required TodayList<TodayTask> before,
  required TodayList<TodayTask> after,
  required Set<String> ticked,
}) =>
    !before.isEmpty &&
    after.isEmpty &&
    before.items.any((row) => ticked.contains(row.task.id));

/// งานที่ต้องสนใจวันนี้
///
/// - งานที่ช่วงวันที่คร่อมวันนี้ ตามกติกาเดียวกับ `tasksOnDate`
/// - งานที่เลยกำหนด ซึ่งมุมมองวันของ Time ไม่แสดง แต่หน้าแรกต้องไม่ปล่อยให้
///   งานค้างหายไปจากสายตา
///
/// งานที่เสร็จแล้วและงานที่ไม่มีวันที่ไม่ขึ้น เรียงเลยกำหนด (เลยนานสุดก่อน)
/// → ครบกำหนดวันนี้ → ช่วงทำงาน ในกลุ่มเดียวกันใช้ลำดับของ `sortTasks`
List<TodayTask> todayTasks(List<Task> tasks, {required DateTime today}) {
  final day = dateOnly(today);
  final order = {
    for (final (index, task) in sortTasks(tasks).indexed) task.id: index,
  };

  final overdue =
      <TodayTask>[
        for (final task in tasks)
          if (!task.done &&
              dateStatus(task.startDate, task.endDate, today: day) ==
                  DateStatus.overdue)
            (
              task: task,
              status: TodayTaskStatus.overdue,
              overdueDays: day
                  .difference(dateOnly(task.endDate ?? task.startDate!))
                  .inDays,
            ),
      ]..sort((a, b) {
        final byDays = b.overdueDays.compareTo(a.overdueDays);
        return byDays != 0
            ? byDays
            : order[a.task.id]!.compareTo(order[b.task.id]!);
      });

  final onDate = tasksOnDate(tasks: tasks, date: day);

  return [
    ...overdue,
    for (final row in onDate)
      if (row.due)
        (task: row.task, status: TodayTaskStatus.due, overdueDays: 0),
    for (final row in onDate)
      if (!row.due)
        (task: row.task, status: TodayTaskStatus.inProgress, overdueDays: 0),
  ];
}

/// นัดของวันของ [now] เรียงตามเวลาเริ่ม พร้อมป้ายนัดชนและนัดที่จบไปแล้ว
List<TodayEvent> todayEvents(List<Event> events, {required DateTime now}) {
  final day = dateOnly(now);
  final clock = _timeOfDay(now);
  final ofDay = events.where((e) => dateOnly(e.date) == day).toList()
    ..sort((a, b) {
      final byStart = a.start.compareTo(b.start);
      if (byStart != 0) return byStart;
      final byEnd = a.end.compareTo(b.end);
      return byEnd != 0 ? byEnd : a.id.compareTo(b.id);
    });

  return [
    for (final row in withConflicts(ofDay))
      (
        event: row.event,
        conflictWith: row.conflictWith,
        // half-open เหมือนช่วงไม่ว่าง — นาทีที่นัดจบถือว่าจบแล้ว
        past: row.event.end <= clock,
      ),
  ];
}

/// นัดแรกที่ยังไม่จบ — นัดที่กำลังเกิดอยู่นับด้วย เพราะผู้ใช้อาจยังต้องกด
/// เข้าประชุม
TodayNextEvent? nextEventOf(List<TodayEvent> events, {required DateTime now}) {
  final clock = _timeOfDay(now);
  for (final item in events) {
    if (item.past) continue;
    return (item: item, startsIn: item.event.start - clock);
  }
  return null;
}

/// บริการที่ตัดเงินภายใน [upcomingChargeWindowDays] วัน รวมที่เลยกำหนดแล้ว
///
/// นับวันถึงรอบถัดไปตาม [nextBillingDateOf] จึงเลยกำหนดได้เฉพาะบริการที่ปิด
/// ต่ออายุ เฉพาะที่กำลังใช้งาน เรียงจากวันน้อยไปมาก ที่เลยกำหนด (ติดลบ)
/// จึงขึ้นก่อน
/// กติกาเดียวกับกลุ่ม "กำลังใช้งาน" ของ Sub
List<UpcomingSubscriptionCharge> upcomingCharges(
  List<Subscription> subscriptions, {
  required DateTime today,
}) {
  final rows =
      [
          for (final subscription in subscriptions)
            if (subscription.status == SubscriptionStatus.active)
              UpcomingSubscriptionCharge(
                subscription: subscription,
                days: daysUntilNextBilling(
                  nextBillingDateOf(subscription, today: today),
                  today: today,
                ),
              ),
        ].where((row) => row.days <= upcomingChargeWindowDays).toList()
        ..sort((a, b) {
          final byDays = a.days.compareTo(b.days);
          return byDays != 0
              ? byDays
              : a.subscription.name.compareTo(b.subscription.name);
        });
  return rows;
}

/// คำทักทายตามช่วงเวลาของ [now]
String todayGreeting(DateTime now) {
  if (now.hour < 12) return 'อรุณสวัสดิ์';
  if (now.hour < 18) return 'สวัสดีตอนบ่าย';
  return 'สวัสดีตอนเย็น';
}

/// เงินที่จะถูกตัดจริงตั้งแต่วันนี้ถึงวันสุดท้ายของหน้าต่าง
///
/// รายเดือนและรายปีตัดครั้งเดียวในหน้าต่าง รายวันตัดทุกวันตั้งแต่วันตัดเงิน
/// ถึงสิ้นหน้าต่าง แนวเดียวกับยอดเดือนนี้ของ Sub ใช้รอบถัดไปตาม
/// [nextBillingDateOf] บริการที่ต่ออัตโนมัติจึงไม่เลยกำหนด ส่วนที่ปิดต่ออายุ
/// และเลยกำหนดแล้วไม่นับ เพราะยังไม่รู้ว่าจะถูกตัดเมื่อไหร่ ผู้ใช้ต้องอัปเดต
/// รอบบิลก่อน
({double total, int count}) _chargesInWindow(
  List<Subscription> subscriptions, {
  required DateTime today,
}) {
  var total = 0.0;
  var count = 0;

  for (final subscription in subscriptions) {
    if (subscription.status != SubscriptionStatus.active) continue;
    final days = daysUntilNextBilling(
      nextBillingDateOf(subscription, today: today),
      today: today,
    );
    if (days < 0 || days > upcomingChargeWindowDays) continue;

    final times = subscription.billingCycle == BillingCycle.daily
        ? upcomingChargeWindowDays - days + 1
        : 1;
    final amount = subscription.price * times;
    if (amount <= 0) continue;
    total += amount;
    count++;
  }

  return (total: total, count: count);
}

/// เวลาในวันของ [now] ระดับนาที รูปเดียวกับ `Event.start` / `Event.end`
Duration _timeOfDay(DateTime now) =>
    Duration(hours: now.hour, minutes: now.minute);
