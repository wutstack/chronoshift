import 'package:chronoshifts/core/domain/day_time.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/app_time_picker.dart';
import 'package:chronoshifts/core/widgets/pill_chip.dart';
import 'package:chronoshifts/features/time/domain/conflict.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/presentation/widgets/schedule_bar.dart';
import 'package:flutter/material.dart';

/// เวลาเริ่ม–จบของนัดในวันเดียว
typedef TimeRange = ({Duration start, Duration end});

/// ความยาวนัดที่ใช้บ่อย กดแล้วตั้งเวลาจบจากเวลาเริ่ม
const eventLengthPresets = <(Duration, String)>[
  (Duration(minutes: 30), '30 นาที'),
  (Duration(hours: 1), '1 ชม.'),
  (Duration(minutes: 90), '1.5 ชม.'),
  (Duration(hours: 2), '2 ชม.'),
];

/// เปิดตัวเลือกเวลาของนัด คืน `null` เมื่อผู้ใช้ปิดโดยไม่เลือก
///
/// [kind] กับ [travelMinutes] ใช้คิดช่วงไม่ว่างของนัดนี้บนแถบตาราง
Future<TimeRange?> showEventTimeSheet(
  BuildContext context, {
  required TimeRange value,
  required TimeRangeField field,
  required EventKind kind,
  required int travelMinutes,
  required DayEvents day,
}) => showAppSheet<TimeRange>(
  context: context,
  builder: (_) => EventTimeSheet(
    value: value,
    field: field,
    kind: kind,
    travelMinutes: travelMinutes,
    day: day,
  ),
);

/// เนื้อของตัวเลือกเวลา แยกจาก [showEventTimeSheet] ให้เทสต์วางตรง ๆ ได้
class EventTimeSheet extends StatefulWidget {
  const EventTimeSheet({
    required this.value,
    required this.field,
    required this.kind,
    required this.travelMinutes,
    required this.day,
    super.key,
  });

  final TimeRange value;

  /// ช่องที่วงล้อตั้งตอนเปิด เช่น แตะช่องเวลาจบในฟอร์มมา
  final TimeRangeField field;
  final EventKind kind;
  final int travelMinutes;
  final DayEvents day;

  @override
  State<EventTimeSheet> createState() => _EventTimeSheetState();
}

class _EventTimeSheetState extends State<EventTimeSheet> {
  late Duration _start = widget.value.start;
  late Duration _end = widget.value.end;
  late TimeRangeField _field = widget.field;

  /// นาทีเดิมของนัดที่ไม่ลงทีละ 5 คงอยู่ในวงล้อจนกว่าจะปิดตัวเลือก
  late final List<int> _keep = [
    widget.value.start.inMinutes % Duration.minutesPerHour,
    widget.value.end.inMinutes % Duration.minutesPerHour,
  ];

  bool get _invalid => _end < _start;

  /// เลื่อนเวลาเริ่มแล้วคงความยาวเดิม ไม่ต้องตามไปแก้เวลาจบทุกครั้ง
  void _setStart(Duration value) {
    final length = _end - _start;
    setState(() {
      _start = value;
      if (!length.isNegative) _end = endWithinDay(value, length);
    });
  }

  @override
  Widget build(BuildContext context) {
    final busy = busySpan(
      start: _start,
      end: _end,
      kind: widget.kind,
      travelMinutes: widget.travelMinutes,
    );
    final range = '${formatDayTime(_start)}–${formatDayTime(_end)}';

    return SheetShell(
      title: 'เวลาของนัด',
      accent: timeAccent,
      closable: true,
      bottomBar: SheetSaveBar(
        label: _invalid ? 'ใช้เวลานี้' : 'ใช้ $range',
        accent: timeAccent,
        onSave: _invalid
            ? null
            : () => Navigator.of(
                context,
              ).pop<TimeRange>((start: _start, end: _end)),
      ),
      children: [
        TimeRangeTiles(
          start: _start,
          end: _end,
          accent: timeAccent,
          active: _field,
          note: _invalid ? null : formatDayLength(_end - _start),
          onTap: (field) => setState(() => _field = field),
        ),
        const SizedBox(height: 12),
        TimeWheel(
          // คนละช่องคนละวงล้อ สลับช่องแล้ววงล้อเริ่มที่ค่าของช่องนั้น
          key: ValueKey(_field),
          value: _field == TimeRangeField.start ? _start : _end,
          keepMinutes: _keep,
          accent: timeAccent,
          onChanged: _field == TimeRangeField.start
              ? _setStart
              : (value) => setState(() => _end = value),
        ),
        const SizedBox(height: 8),
        if (_invalid) const SheetError('เวลาจบต้องไม่มาก่อนเวลาเริ่ม'),
        const SizedBox(height: 12),
        SheetField(
          label: 'ระยะเวลา',
          child: Wrap(
            spacing: 8,
            children: [
              for (final (length, label) in eventLengthPresets)
                PillChip(
                  label: label,
                  semanticsLabel: 'ระยะเวลา $label',
                  selected: _end - _start == length,
                  // ข้ามเที่ยงคืนไม่ได้ นัดข้ามคืนคือสองนัด
                  enabled: fitsInDay(_start, length),
                  accent: timeAccent,
                  onTap: () => setState(() => _end = _start + length),
                ),
            ],
          ),
        ),
        DaySchedule(day: widget.day, busy: busy, start: _start, end: _end),
      ],
    );
  }
}

/// ตารางของวันใต้วงล้อ: นัดอื่น (รวมเวลาเดินทาง) นัดที่กำลังเลือก
/// และข้อความเมื่อชน
class DaySchedule extends StatelessWidget {
  const DaySchedule({
    required this.day,
    required this.busy,
    required this.start,
    required this.end,
    super.key,
  });

  final DayEvents day;

  /// ช่วงไม่ว่างของนัดที่กำลังเลือก
  final BusySpan busy;
  final Duration start;
  final Duration end;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final date = day.date;
    final conflict = day.conflictWith(busy);
    final travel =
        conflict != null &&
        overlapIncludesTravel(
          start: start,
          end: end,
          busy: busy,
          other: conflict,
        );
    final others = [
      for (final event in day.others)
        if (dateOnly(event.date) == dateOnly(date)) event,
    ];

    return SheetField(
      label: 'ตาราง${thaiWeekday(date)} ${thaiDayOfYear(date, today: today())}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScheduleBar(
            window: scheduleWindow([
              busy,
              for (final event in others) event.busy,
            ], atLeast: scheduleMinimum),
            others: [
              for (final event in others)
                (
                  busy: event.busy,
                  start: event.start,
                  color: day.colorOf(event),
                  label: null,
                ),
            ],
            current: (busy: busy, start: start, color: timeAccent, label: null),
          ),
          if (conflict != null) ...[
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: t.statusOverdueFg,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'ชนกับ “${conflict.title}” '
                      '${overlapMinutes(busy, conflict.busy)} นาที'
                      '${travel ? ' รวมเวลาเดินทาง' : ''}',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelLarge!.copyWith(
                        color: t.statusOverdueFg,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
