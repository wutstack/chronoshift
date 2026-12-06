import 'package:chronoshifts/features/time/domain/conflict.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';

/// ช่วงที่ตารางรายชั่วโมงของมุมมองนัดหมายวาดเป็นอย่างน้อย
///
/// วันที่นัดเช้ากว่าหรือดึกกว่านี้ ตารางขยายถึงชั่วโมงของนัดนั้น
/// (`docs/done-tickets/pop-bento-tickets/spec.md` หัวข้อ Time)
const BusySpan hourGridMinimum = (
  from: Duration(hours: 8),
  to: Duration(hours: 18),
);

/// นัดหนึ่งนัดบนตารางรายชั่วโมง
///
/// `drawn` คือช่วงที่วาดจริง `column` เริ่มที่ศูนย์ และ `columns` คือจำนวน
/// คอลัมน์ของกลุ่มนัดที่ทับกันบนจอ นัดที่ไม่ทับใครได้เต็มความกว้าง (หนึ่ง
/// คอลัมน์)
typedef GridPlacement = ({
  Event event,
  BusySpan drawn,
  int column,
  int columns,
});

/// ช่วงที่นัดกินพื้นที่บนตาราง: ตั้งแต่ออกเดินทาง (ช่วงไม่ว่าง) ถึงเวลาจบ
/// แต่บล็อกของนัดสูงอย่างน้อย [minBlock] นัดสั้น ๆ จึงกินที่ยาวกว่าเวลาจริง
///
/// ต้องจัดคอลัมน์จากช่วงนี้ ไม่ใช่จากเวลานัด ไม่งั้นนัด 10 นาทีที่ถูกยืดให้
/// อ่านออกจะวาดทับนัดถัดไปที่ไม่ได้ชนกันจริง
BusySpan drawnSpan(Event event, {required Duration minBlock}) {
  final busy = event.busy;
  final stretched = event.start + minBlock;
  return (from: busy.from, to: busy.to > stretched ? busy.to : stretched);
}

/// ช่วงเวลาที่ตารางต้องวาด: อย่างน้อย [hourGridMinimum] และครอบทุกนัดที่วาด
/// เต็มชั่วโมง ไม่เลยขอบของวัน
BusySpan hourGridWindow(List<Event> events, {required Duration minBlock}) =>
    scheduleWindow([
      for (final event in events) drawnSpan(event, minBlock: minBlock),
    ], atLeast: hourGridMinimum);

/// จัดนัดลงคอลัมน์ นัดที่ช่วงที่วาดทับกันวางคู่กัน
///
/// เรียงตามเวลาที่เริ่มวาด แล้ววางในคอลัมน์ซ้ายสุดที่ว่างแล้ว (ช่วง half-open
/// นัดที่ต่อกันพอดีจึงอยู่คอลัมน์เดียวกัน) นัดที่ทับกันเป็นทอด ๆ นับเป็นกลุ่ม
/// เดียว ทุกใบในกลุ่มกว้างเท่ากัน ผลคืนตามเวลาเริ่มของนัด ซึ่งเป็นลำดับที่
/// screen reader อ่าน
List<GridPlacement> placeOnGrid(
  List<Event> events, {
  required Duration minBlock,
}) {
  final items =
      [
        for (final (index, event) in events.indexed)
          (
            index: index,
            event: event,
            drawn: drawnSpan(event, minBlock: minBlock),
          ),
      ]..sort((a, b) {
        final from = a.drawn.from.compareTo(b.drawn.from);
        if (from != 0) return from;
        // ยาวกว่าอยู่ซ้าย ตาจะไล่ตามคอลัมน์ได้ง่ายกว่า
        final to = b.drawn.to.compareTo(a.drawn.to);
        return to != 0 ? to : a.index.compareTo(b.index);
      });

  final placed = <({int index, GridPlacement placement})>[];
  var cluster = <({int index, Event event, BusySpan drawn, int column})>[];
  var columnEnds = <Duration>[];
  Duration? clusterEnd;

  void close() {
    for (final item in cluster) {
      placed.add((
        index: item.index,
        placement: (
          event: item.event,
          drawn: item.drawn,
          column: item.column,
          columns: columnEnds.length,
        ),
      ));
    }
    cluster = [];
    columnEnds = [];
    clusterEnd = null;
  }

  for (final item in items) {
    final end = clusterEnd;
    if (end != null && item.drawn.from >= end) close();

    var column = columnEnds.indexWhere((end) => end <= item.drawn.from);
    if (column == -1) {
      column = columnEnds.length;
      columnEnds.add(item.drawn.to);
    } else {
      columnEnds[column] = item.drawn.to;
    }
    cluster.add((
      index: item.index,
      event: item.event,
      drawn: item.drawn,
      column: column,
    ));
    final current = clusterEnd;
    clusterEnd = current == null || item.drawn.to > current
        ? item.drawn.to
        : current;
  }
  close();

  placed.sort((a, b) {
    final start = a.placement.event.start.compareTo(b.placement.event.start);
    return start != 0 ? start : a.index.compareTo(b.index);
  });
  return [for (final item in placed) item.placement];
}
