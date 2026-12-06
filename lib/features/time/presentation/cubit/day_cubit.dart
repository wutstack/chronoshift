import 'dart:async';

import 'package:chronoshifts/core/domain/calendar_month.dart';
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

    /// นัดทั้งสัปดาห์ (จันทร์–อาทิตย์) ที่มี [date] อยู่ เรียงตามวันแล้วเวลา
    ///
    /// `null` = ยังไม่ได้ข้อมูลของสัปดาห์นี้มา ต่างจาก `[]` ที่หมายถึงสัปดาห์
    /// ว่าง ถ้าไม่แยกกัน จอจะขึ้น "ไม่มีนัดหมาย" แวบหนึ่งก่อนนัดจะโผล่มา
    List<Event>? weekEvents,
  }) = _DayState;

  const DayState._();

  /// นัดของ [date] — `null` เมื่อยังไม่ได้ข้อมูลของสัปดาห์
  List<Event>? get events {
    final week = weekEvents;
    if (week == null) return null;
    return [
      for (final event in week)
        if (dateOnly(event.date) == date) event,
    ];
  }
}

/// ถือวันที่ที่มุมมองวันเปิดอยู่ และนัดของสัปดาห์นั้น
///
/// ฟังทั้งสัปดาห์ในสตรีมเดียว แถบสัปดาห์จะรู้ว่าวันไหนมีนัดชน และแตะวันอื่น
/// ในสัปดาห์เดียวกันแล้วนัดขึ้นทันที ไม่ต้องรอ query ใหม่
///
/// วันที่เริ่มต้นอ่านจากนาฬิกาตอนสร้าง cubit ไม่ใช่ตัวแปรระดับโมดูล เมื่อข้าม
/// วัน shell เรียก [followToday] ถ้าที่เปิดอยู่คือวันนี้ก็เลื่อนตามวันใหม่ แต่
/// ถ้าผู้ใช้เลือกวันอื่นไว้เองจะค้างไว้ที่วันนั้นพร้อมปุ่ม "กลับมาวันนี้" ไม่
/// แอบเลื่อนวันที่ผู้ใช้เลือกใต้มือ (v1-dod-android-smoke.md ข้อสังเกต 3)
class DayCubit extends Cubit<DayState> {
  DayCubit({
    required this.watchEventsBetween,
    required this.createEvent,
    required this.updateEvent,
    required this.deleteEvent,
    DateTime? initialDate,
  }) : super(DayState(date: dateOnly(initialDate ?? DateTime.now()))) {
    _today = state.date;
  }

  final WatchEventsBetween watchEventsBetween;
  final CreateEvent createEvent;
  final UpdateEvent updateEvent;
  final DeleteEvent deleteEvent;

  StreamSubscription<List<Event>>? _subscription;
  int _listenGeneration = 0;

  /// วันนี้ครั้งล่าสุดที่ cubit รู้ — ใช้ตัดสินว่าวันที่ที่เปิดอยู่คือวันนี้
  /// หรือวันที่ผู้ใช้เลือกเอง ไม่ใช่ที่ cache ไว้ให้ที่อื่นอ่าน
  late DateTime _today;

  /// เรียกได้ซ้ำ — จุดเรียกเดียวคือ `app.dart` แต่ถ้าวันหนึ่งมีสองที่ ต้องไม่
  /// กลายเป็นสองสตรีมที่ต่างคน emit ทับกัน
  void start() {
    if (_subscription != null) return;
    _listen(state.date);
  }

  /// เปลี่ยนวันที่ที่เปิดอยู่
  ///
  /// วันในสัปดาห์เดียวกันใช้นัดที่ได้มาแล้ว ข้ามสัปดาห์ถึงเลิกฟังสัปดาห์เดิม
  /// แล้วไปฟังสัปดาห์ใหม่
  void selectDate(DateTime date) {
    final day = dateOnly(date);
    if (day == state.date) return;
    if (_subscription != null && sameWeek(day, state.date)) {
      emit(state.copyWith(date: day));
      return;
    }
    emit(DayState(date: day));
    _listen(day);
  }

  /// บอกว่าวันนี้คือ [today] แล้ว — shell เรียกเมื่อนาฬิกาข้ามวัน
  ///
  /// ถ้าวันที่ที่เปิดอยู่คือวันนี้ก่อนหน้า (ผู้ใช้ไม่ได้เลือกวันอื่นไว้) เลื่อน
  /// ไปวันใหม่ ถ้าเลือกวันอื่นไว้ก็อยู่ที่วันนั้นต่อ
  void followToday(DateTime today) {
    final day = dateOnly(today);
    final showingToday = state.date == _today;
    _today = day;
    if (showingToday) selectDate(day);
  }

  /// นัดของวัน [date] สำหรับฟอร์มนัด ซึ่งเปลี่ยนวันในฟอร์มเองได้
  ///
  /// ฟังผ่าน query ของทั้งสัปดาห์ชุดเดียวกับที่ cubit ใช้ แล้วกรองเหลือวันนั้น
  /// drift ใช้ query ที่เหมือนกันร่วมกัน ฟอร์มที่เปิดวันในสัปดาห์ที่มุมมองวัน
  /// เปิดอยู่จึงไม่เปิด query ใหม่ และปิดฟอร์มแล้วไม่ต้องปิด query
  Stream<List<Event>> watchDay(DateTime date) {
    final day = dateOnly(date);
    final week = weekOf(day);
    return watchEventsBetween(week.first, week.last).map(
      (events) => [
        for (final event in events)
          if (dateOnly(event.date) == day) event,
      ],
    );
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
    final week = weekOf(date);

    // ไม่ให้การเปิดสัปดาห์ใหม่รอ Future จากการยกเลิก stream เก่า เพราะ query
    // stream บางชนิดอาจทำ cleanup แบบ async. Generation guard ด้านล่างทำให้
    // ค่าที่มาช้าจาก stream เก่าถูกทิ้งอยู่แล้ว จึงสลับได้ทันทีโดยปลอดภัย.
    _subscription = watchEventsBetween(week.first, week.last).listen(
      (events) {
        if (!isClosed && generation == _listenGeneration) {
          emit(state.copyWith(weekEvents: events));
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
