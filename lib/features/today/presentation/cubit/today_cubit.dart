import 'dart:async';

import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/features/space/domain/entities/task.dart';
import 'package:chronoshifts/features/space/domain/usecases/task_usecases.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/usecases/subscription_usecases.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/domain/usecases/event_usecases.dart';
import 'package:chronoshifts/features/today/domain/today_digest.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'today_cubit.freezed.dart';

@freezed
abstract class TodayState with _$TodayState {
  const factory TodayState({
    /// เวลาที่อ่านจากนาฬิกาครั้งล่าสุด — วันนี้คือวันของค่านี้
    required DateTime now,

    /// `null` = ยังไม่ได้ข้อมูลชุดนั้นมา ต่างจาก `[]` ที่หมายถึงว่างจริง
    /// ถ้าไม่แยกกัน Today จะขึ้นหน้าว่างแวบหนึ่งก่อนข้อมูลโผล่
    List<Task>? tasks,
    List<Event>? events,
    List<Subscription>? subscriptions,
  }) = _TodayState;
}

extension TodayStateX on TodayState {
  /// ข้อมูลทั้งหน้า หรือ `null` ถ้ายังโหลดไม่ครบ
  ///
  /// [hideSub] มาจากค่าตั้งซ่อน Sub — ซ่อนแล้ว Today ต้องไม่มีอะไรเกี่ยวกับ
  /// บริการเลย จึงส่งรายการว่างเข้าไปแทน (ADR-0008)
  TodayDigest? digest({required bool hideSub}) {
    final tasks = this.tasks;
    final events = this.events;
    final subscriptions = this.subscriptions;
    if (tasks == null || events == null || subscriptions == null) return null;

    return buildTodayDigest(
      tasks: tasks,
      events: events,
      subscriptions: hideSub ? const [] : subscriptions,
      now: now,
    );
  }
}

/// ถือข้อมูลของ Lens Today และเวลาปัจจุบัน
///
/// ต่างจาก `DayCubit` ที่ตั้งใจค้างวันที่ไว้ให้ผู้ใช้กด "กลับมาวันนี้" เอง
/// Today ต้องเป็นวันนี้เสมอ จึงอ่านนาฬิกาใหม่ทุกต้นนาที — นับเวลาถึงนัดถัดไป
/// ใหม่ และเมื่อข้ามเที่ยงคืนก็ย้ายไปฟังนัดของวันใหม่
///
/// `clock` ฉีดเข้ามาได้เพื่อเทสต์ ห้ามเรียก `DateTime.now()` ตรง ๆ ที่อื่นใน
/// cubit นี้
class TodayCubit extends Cubit<TodayState> {
  TodayCubit({
    required this.watchTasks,
    required this.watchEventsByDate,
    required this.watchSubscriptions,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(TodayState(now: (clock ?? DateTime.now)()));

  final WatchTasks watchTasks;
  final WatchEventsByDate watchEventsByDate;
  final WatchSubscriptions watchSubscriptions;
  final DateTime Function() _clock;

  StreamSubscription<List<Task>>? _tasks;
  StreamSubscription<List<Subscription>>? _subscriptions;
  StreamSubscription<List<Event>>? _events;
  int _eventsGeneration = 0;
  Timer? _tick;

  /// เรียกได้ซ้ำ — เหมือน `DayCubit.start`
  void start() {
    if (_tasks != null) return;
    _tasks = watchTasks().listen((tasks) {
      if (!isClosed) emit(state.copyWith(tasks: tasks));
    });
    _subscriptions = watchSubscriptions().listen((subscriptions) {
      if (!isClosed) emit(state.copyWith(subscriptions: subscriptions));
    });
    _listenEvents(dateOnly(state.now));
  }

  /// เริ่มอ่านนาฬิกาใหม่ทุกต้นนาที — หน้า Today เรียกตอนถูกสร้าง
  ///
  /// แยกจาก [start] เพราะตัวจับเวลาต้องตายพร้อมหน้าจอ ไม่ใช่พร้อม cubit
  /// ที่อยู่ระดับ shell ไม่งั้นตัวจับเวลาค้างหลังต้นไม้วิดเจ็ตถูกทิ้ง
  void startTicking() {
    if (_tick != null || isClosed) return;
    _scheduleTick();
  }

  /// หยุดตัวจับเวลา — หน้า Today เรียกตอนถูกทิ้ง
  void stopTicking() {
    _tick?.cancel();
    _tick = null;
  }

  /// อ่านนาฬิกาใหม่ — ตัวจับเวลาเรียกทุกต้นนาที และหน้าจอเรียกตอนแอปกลับมา
  /// จากเบื้องหลัง เพราะ Android อาจหยุดตัวจับเวลาไว้ระหว่างนั้น
  void refresh() {
    if (isClosed) return;
    final now = _clock();
    final newDay = dateOnly(now) != dateOnly(state.now);
    // วันใหม่ทิ้งนัดของเมื่อวานทันที ไม่ให้นัดเก่าค้างจนกว่าสตรีมใหม่จะมา
    emit(
      newDay
          ? state.copyWith(now: now, events: null)
          : state.copyWith(now: now),
    );
    if (newDay && _tasks != null) _listenEvents(dateOnly(now));
  }

  void _listenEvents(DateTime day) {
    final generation = ++_eventsGeneration;
    final previous = _events;
    // สลับวันทันทีพร้อม generation guard แบบเดียวกับ DayCubit ไม่รอให้สตรีม
    // ของวันเก่ายกเลิกเสร็จก่อน (docs/troubleshooting/
    // flutter-widget-test-teardown-hang.md)
    _events = watchEventsByDate(day).listen((events) {
      if (!isClosed && generation == _eventsGeneration) {
        emit(state.copyWith(events: events));
      }
    });
    unawaited(previous?.cancel());
  }

  /// ตั้งเวลาไว้ที่ต้นนาทีถัดไปของนาฬิกา ไม่ใช่ทุก 60 วินาทีนับจากตอนนี้
  /// นาฬิกาบนจอจะได้เปลี่ยนพร้อมนาฬิกาของเครื่อง
  void _scheduleTick() {
    final now = _clock();
    final next = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute + 1,
    );
    _tick = Timer(next.difference(now), () {
      refresh();
      if (!isClosed && _tick != null) _scheduleTick();
    });
  }

  @override
  Future<void> close() async {
    stopTicking();
    ++_eventsGeneration;
    await Future.wait([
      ?_tasks?.cancel(),
      ?_subscriptions?.cancel(),
      ?_events?.cancel(),
    ]);
    return super.close();
  }
}
