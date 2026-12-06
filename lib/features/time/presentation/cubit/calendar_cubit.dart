import 'dart:async';

import 'package:chronoshifts/core/domain/calendar_month.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/domain/usecases/event_usecases.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// เดือนที่ปฏิทินของ Time เปิดอยู่ และนัดทั้งเดือนนั้น
class CalendarState {
  const CalendarState({required this.month, this.events});

  /// วันที่ 1 ของเดือนที่เปิดอยู่
  final DateTime month;

  /// นัดทั้งเดือน `null` = ยังไม่ได้ข้อมูลของเดือนนี้มา ต่างจาก `[]` ที่หมายถึง
  /// เดือนว่าง
  final List<Event>? events;

  /// มีนัดของ [date] ครบแล้วไหม — วันในเดือนที่เปิดอยู่และข้อมูลมาแล้ว
  bool covers(DateTime date) =>
      events != null && date.year == month.year && date.month == month.month;
}

/// ถือเดือนที่ปฏิทินเปิดอยู่ และฟังนัดของทั้งเดือนนั้นในสตรีมเดียว
///
/// อยู่ระดับ shell แบบ `DayCubit` ไม่ใช่ของมุมมองปฏิทิน เพราะ drift ตั้ง
/// `Timer` ไว้ปิด query ตอนผู้ฟังคนสุดท้ายเลิกฟัง ถ้า cubit ตายพร้อมมุมมอง
/// เทสต์ที่จบตอนปฏิทินเปิดอยู่จะเหลือ Timer ค้าง
/// (docs/troubleshooting/timer-pending-after-widget-tree-disposed.md)
///
/// ไม่ฟังอะไรจนกว่าจะเปิดปฏิทินครั้งแรก ([show]) หลังจากนั้นฟังเดือนล่าสุดค้าง
/// ไว้ ซึ่งเป็น query ในเครื่องหนึ่งตัว
class CalendarCubit extends Cubit<CalendarState> {
  CalendarCubit({required this.watchEventsBetween, DateTime? initialMonth})
    : super(CalendarState(month: _monthOf(initialMonth ?? DateTime.now())));

  final WatchEventsBetween watchEventsBetween;

  StreamSubscription<List<Event>>? _subscription;
  int _listenGeneration = 0;

  /// เปิดเดือนของ [date] — เดือนเดิมที่ฟังอยู่แล้วไม่ทำอะไร
  void show(DateTime date) {
    final month = _monthOf(date);
    if (month == state.month && _subscription != null) return;
    emit(CalendarState(month: month));
    _listen(month);
  }

  /// เลื่อนไป [months] เดือน บวก = ถัดไป ลบ = ก่อนหน้า
  void shift(int months) => show(addMonths(state.month, months));

  void _listen(DateTime month) {
    final generation = ++_listenGeneration;
    final previous = _subscription;

    // สลับทันทีโดยไม่รอการยกเลิกสตรีมเดิม ค่าที่มาช้าจากเดือนเดิมถูกทิ้งด้วย
    // generation guard แบบเดียวกับ DayCubit
    _subscription =
        watchEventsBetween(
          month,
          DateTime(month.year, month.month + 1, 0),
        ).listen((events) {
          if (!isClosed && generation == _listenGeneration) {
            emit(CalendarState(month: month, events: events));
          }
        });
    unawaited(previous?.cancel());
  }

  static DateTime _monthOf(DateTime date) => DateTime(date.year, date.month);

  @override
  Future<void> close() async {
    ++_listenGeneration;
    await _subscription?.cancel();
    _subscription = null;
    return super.close();
  }
}
