import 'dart:async';

import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/time/domain/conflict.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/domain/usecases/event_usecases.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'day_cubit.freezed.dart';

@freezed
abstract class DayState with _$DayState {
  const factory DayState({
    /// วันที่ที่มุมมองวันเปิดอยู่ — คนละเรื่องกับ "วันนี้"
    required DateTime date,

    /// `null` = ยังไม่ได้ข้อมูลของวันนี้มา ต่างจาก `[]` ที่หมายถึงวันนั้นว่าง
    /// ถ้าไม่แยกกัน จอจะขึ้น "ไม่มีนัดหมายในวันนี้" แวบหนึ่งก่อนนัดจะโผล่มา
    List<Event>? events,
  }) = _DayState;
}

/// ถือวันที่ที่มุมมองวันเปิดอยู่ และนัดของวันนั้น
///
/// วันที่เริ่มต้นอ่านจากนาฬิกาตอนสร้าง cubit ไม่ใช่ตัวแปรระดับโมดูล แต่ก็ยัง
/// ค้างข้ามคืนได้ถ้าแอปเปิดทิ้งไว้ ซึ่งจงใจ: หน้าจอจะขึ้นวันที่จริงของวันนั้น
/// พร้อมปุ่ม "กลับมาวันนี้" ให้กด ไม่ใช่แอบเลื่อนวันใต้มือผู้ใช้
class DayCubit extends Cubit<DayState> {
  DayCubit({
    required this.watchEventsByDate,
    required this.createEvent,
    required this.updateEvent,
    required this.deleteEvent,
    required this.findEventConflict,
    DateTime? initialDate,
  }) : super(DayState(date: dateOnly(initialDate ?? DateTime.now())));

  final WatchEventsByDate watchEventsByDate;
  final CreateEvent createEvent;
  final UpdateEvent updateEvent;
  final DeleteEvent deleteEvent;
  final FindEventConflict findEventConflict;

  StreamSubscription<List<Event>>? _subscription;
  int _listenGeneration = 0;

  /// เรียกได้ซ้ำ — จุดเรียกเดียวคือ `app.dart` แต่ถ้าวันหนึ่งมีสองที่ ต้องไม่
  /// กลายเป็นสองสตรีมที่ต่างคน emit ทับกัน
  void start() {
    if (_subscription != null) return;
    _listen(state.date);
  }

  /// เปลี่ยนวันที่ที่เปิดอยู่ — เลิกฟังวันเดิมแล้วไปฟังวันใหม่
  void selectDate(DateTime date) {
    final day = dateOnly(date);
    if (day == state.date) return;
    emit(DayState(date: day));
    _listen(day);
  }

  /// เลื่อนไปวันก่อนหน้า/ถัดไป
  ///
  /// บวกวันด้วย [DateTime.new] ไม่ใช่ `add(Duration(days: 1))` เพราะแบบหลังบวก
  /// เป็นชั่วโมงจริง วันที่ข้ามช่วงเปลี่ยนเวลาออมแสงจะได้ 23:00 ของวันเดิม
  void shiftDate(int days) => selectDate(
    DateTime(state.date.year, state.date.month, state.date.day + days),
  );

  void _listen(DateTime date) {
    final generation = ++_listenGeneration;
    final previous = _subscription;

    // ไม่ให้การเปิดวันใหม่รอ Future จากการยกเลิก stream วันเก่า เพราะ query
    // stream บางชนิดอาจทำ cleanup แบบ async. Generation guard ด้านล่างทำให้
    // ค่าที่มาช้าจาก stream เก่าถูกทิ้งอยู่แล้ว จึงสลับวันได้ทันทีโดยปลอดภัย.
    _subscription = watchEventsByDate(date).listen(
      (events) {
        if (!isClosed && generation == _listenGeneration) {
          emit(state.copyWith(events: events));
        }
      },
    );
    unawaited(previous?.cancel());
  }

  Future<void> create({
    required String title,
    required DateTime date,
    required Duration start,
    required Duration end,
    required EventKind kind,
    String? projectId,
    String meetingLink = '',
    int travelMinutes = defaultTravelMinutes,
  }) => createEvent(
    title: title,
    date: date,
    start: start,
    end: end,
    kind: kind,
    projectId: projectId,
    meetingLink: meetingLink,
    travelMinutes: travelMinutes,
  );

  /// ถามว่านัดที่กำลังจะบันทึกชนกับนัดไหนไหม โดยยังไม่บันทึกอะไรทั้งนั้น
  ///
  /// คำเตือนเป็นแบบไม่บล็อก: ฟอร์มเอาคำตอบนี้ไปถามผู้ใช้ว่าจะบันทึกซ้อนไหม
  /// แล้วค่อยเรียก [create] หรือ [update] ตามปกติ cubit จึงไม่ต้องถือสถานะ
  /// "รอยืนยัน" ไว้เอง — กล่องยืนยันเป็นเรื่องของจอที่เปิดค้างอยู่
  ///
  /// [excludeId] คือนัดที่กำลังแก้อยู่ ต้องไม่นับว่าชนกับตัวเอง
  Future<Event?> conflictFor({
    required DateTime date,
    required BusySpan busy,
    String? excludeId,
  }) => findEventConflict(date: date, busy: busy, excludeId: excludeId);

  Future<void> update(Event event) => updateEvent(event);

  Future<void> delete(String id) => deleteEvent(id);

  @override
  Future<void> close() async {
    ++_listenGeneration;
    await _subscription?.cancel();
    _subscription = null;
    return super.close();
  }
}
