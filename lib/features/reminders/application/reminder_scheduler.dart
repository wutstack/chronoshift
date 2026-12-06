import 'dart:async';
import 'dart:developer' as developer;

import 'package:chronoshifts/core/notifications/notification_gateway.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/reminders/domain/event_reminder.dart';
import 'package:chronoshifts/features/reminders/domain/reminder.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/domain/usecases/event_usecases.dart';

/// สร้างตัวจับเวลา — ฉีดเข้ามาได้เพื่อให้เทสต์เลื่อนเวลาเองได้โดยไม่ใช้
/// `testWidgets` (ดู `docs/troubleshooting/flutter-widget-test-teardown-hang.md`)
typedef TimerFactory = Timer Function(Duration duration, void Function() run);

/// ทำให้คิวแจ้งเตือนในเครื่องตรงกับข้อมูลเสมอ (ADR-0010)
///
/// ฟังนัดของเจ้าของข้อมูลที่ใช้อยู่ในช่วงวันนี้ถึง [reminderWindow] ข้างหน้า
/// ทุกครั้งที่นัดเปลี่ยน (รวมที่มากับ sync และตอนสลับ Guest/User ซึ่ง
/// repository เปลี่ยน query ให้เองผ่าน `ActiveOwner.bind`) คำนวณการเตือน
/// ใหม่ทั้งชุดแล้วแทนคิวเดิม การเปลี่ยนที่มาติดกันภายใน [debounce] รวบเป็น
/// ครั้งเดียว
///
/// เลื่อนช่วงวันเมื่อข้ามเที่ยงคืนและเมื่อแอปกลับมาหน้าจอแล้วพบว่าข้ามวันไป
/// แล้ว ([onResume]) อ่านนาฬิกาที่ฉีดเข้ามาทุกครั้ง ไม่ cache วันนี้ไว้
class ReminderScheduler {
  ReminderScheduler(
    this._watchEventsBetween,
    this._gateway, {
    DateTime Function()? clock,
    TimerFactory? createTimer,
    this.debounce = const Duration(milliseconds: 300),
  }) : _clock = clock ?? DateTime.now,
       _createTimer = createTimer ?? Timer.new;

  final WatchEventsBetween _watchEventsBetween;
  final NotificationGateway _gateway;
  final DateTime Function() _clock;
  final TimerFactory _createTimer;
  final Duration debounce;

  StreamSubscription<List<Event>>? _subscription;
  Timer? _debounceTimer;
  Timer? _midnightTimer;
  List<Event>? _events;
  DateTime? _windowStart;
  bool _started = false;
  bool _closed = false;
  bool _running = false;
  bool _queued = false;

  /// เริ่มฟังข้อมูล เรียกครั้งเดียวตอนเปิดแอป เรียกซ้ำได้
  void start() {
    if (_started || _closed) return;
    _started = true;
    _listen();
  }

  /// แอปกลับมาหน้าจอ — เวลาผ่านไปแล้ว การเตือนที่เลยเวลาต้องหลุดออก และถ้า
  /// ข้ามวันไประหว่างนั้นต้องเลื่อนช่วงวัน
  void onResume() {
    if (!_started || _closed) return;
    if (dateOnly(_clock()) != _windowStart) {
      _listen();
    } else {
      _request();
    }
  }

  void _listen() {
    final today = dateOnly(_clock());
    _windowStart = today;
    _events = null;
    unawaited(_subscription?.cancel());
    // นัดที่เตือนวันสุดท้ายของช่วงอาจเป็นนัดเช้ามืดของวันถัดไป
    final last = DateTime(
      today.year,
      today.month,
      today.day + reminderWindow.inDays + 1,
    );
    _subscription = _watchEventsBetween(today, last).listen((events) {
      _events = events;
      _request();
    });
    _armMidnight(today);
  }

  void _armMidnight(DateTime today) {
    _midnightTimer?.cancel();
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    _midnightTimer = _createTimer(tomorrow.difference(_clock()), _listen);
  }

  void _request() {
    if (_events == null || _closed) return;
    _debounceTimer?.cancel();
    _debounceTimer = _createTimer(debounce, () => unawaited(_apply()));
  }

  Future<void> _apply() async {
    _debounceTimer = null;
    final events = _events;
    if (events == null || _closed) return;
    if (_running) {
      _queued = true;
      return;
    }
    _running = true;
    try {
      final reminders = upcomingReminders(events: events, now: _clock());
      await _gateway.replaceAll([for (final r in reminders) _toScheduled(r)]);
    } on Object catch (error) {
      developer.log(
        'จัดคิวแจ้งเตือนไม่สำเร็จ',
        name: 'reminders',
        error: error,
      );
    } finally {
      _running = false;
      if (_queued && !_closed) {
        _queued = false;
        unawaited(_apply());
      }
    }
  }

  Future<void> close() async {
    _closed = true;
    _debounceTimer?.cancel();
    _midnightTimer?.cancel();
    await _subscription?.cancel();
  }
}

ScheduledNotification _toScheduled(Reminder reminder) => ScheduledNotification(
  id: reminder.id,
  at: reminder.fireAt,
  title: reminder.title,
  body: reminder.body,
  channel: switch (reminder.kind) {
    ReminderKind.event => NotificationChannelKind.events,
  },
  payload: reminder.target.encode(),
);
