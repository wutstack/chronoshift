import 'dart:async';

import 'package:chronoshifts/core/domain/day_time.dart';
import 'package:chronoshifts/core/domain/name_rules.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/utils/thai_date_format.dart';
import 'package:chronoshifts/core/widgets/app_date_field.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/app_time_picker.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/pill_chip.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_picker.dart';
import 'package:chronoshifts/features/time/domain/conflict.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/presentation/event_kind_style.dart';
import 'package:chronoshifts/features/time/presentation/widgets/event_time_sheet.dart';
import 'package:chronoshifts/features/time/presentation/widgets/schedule_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// ค่าที่ฟอร์มส่งกลับตอนกดบันทึก
typedef EventDraft = ({
  String title,
  String? projectId,
  DateTime date,
  Duration start,
  Duration end,
  EventKind kind,
  String meetingLink,
  int travelMinutes,
});

/// เวลาตั้งต้นของนัดใหม่ ตามต้นแบบ
const _defaultStart = Duration(hours: 9);
const _defaultEnd = Duration(hours: 10);

/// ฟอร์มสร้าง/แก้ไขนัดหมาย
///
/// ไม่รู้จัก cubit หรือฐานข้อมูล เหมือนฟอร์มงานและฟอร์มโปรเจกต์ นัดของวันที่
/// เลือกมาทาง [watchDay] ฟอร์มจึงเตือนนัดชนได้ทันทีที่วัน เวลา หรือเวลา
/// เดินทางทำให้ชน ไม่ต้องรอกดบันทึก
class EventFormSheet extends StatefulWidget {
  const EventFormSheet({
    required this.projects,
    required this.defaultDate,
    required this.watchDay,
    required this.onSave,
    this.event,
    this.onDelete,
    this.onCancel,
    super.key,
  });

  final List<Project> projects;

  /// วันที่ที่มุมมองวันเปิดอยู่ ใช้เป็นค่าตั้งต้นของนัดใหม่
  final DateTime defaultDate;

  /// `null` = สร้างใหม่
  final Event? event;

  /// นัดทั้งหมดของวันหนึ่ง ปล่อยค่าใหม่ทุกครั้งที่ข้อมูลของวันนั้นเปลี่ยน
  final Stream<List<Event>> Function(DateTime date) watchDay;

  /// เรียกเมื่อกด "บันทึก" หรือ "บันทึกซ้อน" — คำเตือนนัดชนไม่บล็อก
  final ValueChanged<EventDraft> onSave;

  /// เรียกหลังผู้ใช้ยืนยันแล้วเท่านั้น
  final VoidCallback? onDelete;

  /// ปุ่มปิดบนหัวฟอร์ม `null` = ปิดด้วย Navigator
  final VoidCallback? onCancel;

  @override
  State<EventFormSheet> createState() => _EventFormSheetState();
}

class _EventFormSheetState extends State<EventFormSheet> {
  late final TextEditingController _title = TextEditingController(
    text: widget.event?.title ?? '',
  );
  late final TextEditingController _link = TextEditingController(
    text: widget.event?.meetingLink ?? '',
  );

  // นัดใหม่ตั้งต้นเป็นโปรเจกต์ใบแรก ไม่ใช่กล่องเข้า เพราะนัดหมายเกิดจากงานที่
  // ทำอยู่แทบทุกครั้ง — เลือกกล่องเข้าเองได้ และถ้ายังไม่มีโปรเจกต์เลยก็ยัง
  // บันทึกได้ (ค่าเป็น null)
  late String? _projectId = _isEditing
      ? widget.event!.projectId
      : widget.projects.firstOrNull?.id;
  late DateTime _date = widget.event?.date ?? widget.defaultDate;
  late Duration _start = widget.event?.start ?? _defaultStart;
  late Duration _end = widget.event?.end ?? _defaultEnd;
  late EventKind _kind = widget.event?.kind ?? EventKind.online;
  late final TextEditingController _travel = TextEditingController(
    text: '${widget.event?.travelMinutes ?? defaultTravelMinutes}',
  );
  final _titleFocus = FocusNode();

  /// ฟอร์มที่เพิ่งเปิดยังไม่ควรแดง รอให้ผู้ใช้แตะต้องช่องชื่อหรือกดบันทึกก่อน
  bool _titleTouched = false;
  bool _submitAttempted = false;

  /// ส่งค่าออกไปแล้ว — กดรัว ๆ ระหว่าง sheet กำลังปิดต้องไม่ได้นัดสองใบ
  bool _submitted = false;

  StreamSubscription<List<Event>>? _subscription;

  /// นัดของวัน [_eventsDate] ล่าสุดที่ได้มา `null` = ยังไม่ได้ข้อมูลเลย
  List<Event>? _dayEvents;
  DateTime? _eventsDate;

  bool get _isEditing => widget.event != null;

  /// ช่องเวลาเดินทางกรอกได้แค่ตัวเลข แต่ยังลบจนว่างได้ระหว่างพิมพ์
  int get _travelMinutes => int.tryParse(_travel.text) ?? 0;

  NameError? get _titleRule =>
      validateName(_title.text, maxLength: eventTitleMaxLength);

  String? get _titleError => switch (_titleRule) {
    NameError.tooLong => 'ชื่อนัดหมายยาวเกิน $eventTitleMaxLength ตัวอักษร',
    NameError.empty when _titleTouched || _submitAttempted =>
      'ใส่ชื่อนัดหมายก่อนบันทึก',
    _ => null,
  };

  bool get _canSave => _titleRule == null;

  /// พิมพ์แล้วแต่เปิดเป็นลิงก์ไม่ได้ บันทึกได้ (อาจเป็นชื่อห้องประชุม)
  /// แต่ต้องบอกว่าจะไม่มีปุ่มเข้าประชุม ไม่งั้นผู้ใช้จะมาพบตอนถึงเวลานัด
  bool get _linkUnusable =>
      _link.text.trim().isNotEmpty && parseMeetingLink(_link.text) == null;

  /// ได้นัดของวันที่เลือกอยู่มาแล้ว ระหว่างรอวันใหม่ยังตอบเรื่องนัดชนไม่ได้
  bool get _known => _eventsDate == dateOnly(_date);

  DayEvents get _day => DayEvents(
    date: _date,
    others: [
      for (final event in _dayEvents ?? const <Event>[])
        if (event.id != widget.event?.id) event,
    ],
    projects: widget.projects,
  );

  BusySpan get _busy => busySpan(
    start: _start,
    end: _end,
    kind: _kind,
    travelMinutes: _travelMinutes,
  );

  @override
  void initState() {
    super.initState();
    _watch(_date);
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    _title.dispose();
    _link.dispose();
    _travel.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  void _watch(DateTime date) {
    final day = dateOnly(date);
    unawaited(_subscription?.cancel());
    _subscription = widget.watchDay(day).listen((events) {
      if (!mounted) return;
      setState(() {
        _dayEvents = events;
        _eventsDate = day;
      });
    });
  }

  void _setDate(DateTime value) {
    setState(() => _date = value);
    if (dateOnly(value) != _eventsDate) _watch(value);
  }

  Future<void> _pickTime(TimeRangeField field) async {
    final picked = await showEventTimeSheet(
      context,
      value: (start: _start, end: _end),
      field: field,
      kind: _kind,
      travelMinutes: _travelMinutes,
      day: _day,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _start = picked.start;
      _end = picked.end;
    });
  }

  /// แตะบันทึกตอนยังบันทึกไม่ได้ — บอกว่าขาดอะไรแล้วพาไปช่องนั้น
  void _revealErrors() {
    setState(() => _submitAttempted = true);
    if (_titleRule != null) _titleFocus.requestFocus();
  }

  void _clearTitle() {
    setState(() {
      _title.clear();
      _titleTouched = true;
    });
    _titleFocus.requestFocus();
  }

  Future<void> _confirmDelete() async {
    final confirmed = await confirmSheetDelete(
      context,
      title: 'ลบนัดหมายนี้?',
      message: 'นัดหมายนี้จะหายไปจากตาราง',
      confirmLabel: 'ลบนัดหมาย',
    );
    if (confirmed && mounted) widget.onDelete?.call();
  }

  void _submit() {
    if (_submitted) return;
    _submitted = true;
    widget.onSave((
      title: _title.text.trim(),
      projectId: _projectId,
      date: _date,
      start: _start,
      end: _end,
      kind: _kind,
      // เก็บลิงก์ไว้เสมอถึงจะเลือกออนไซต์อยู่ — `Event.meetingUri` กรองด้วย
      // `kind` ให้แล้ว ปุ่ม "เข้าประชุม" จึงไม่โผล่บนนัดออนไซต์อยู่ดี ส่วนการ
      // ล้างทิ้งตรงนี้จะลบลิงก์ของผู้ใช้ถาวรแค่เพราะเขาสลับประเภทดูเล่น
      meetingLink: _link.text.trim(),
      travelMinutes: _travelMinutes,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final busy = _busy;
    final day = _day;
    final conflict = _known ? day.conflictWith(busy) : null;
    final onDelete = widget.onDelete == null
        ? null
        : () => unawaited(_confirmDelete());

    return Theme(
      data: sheetFieldTheme(context, accent: timeAccent),
      child: SheetShell(
        title: _isEditing ? 'แก้ไขนัดหมาย' : 'นัดหมายใหม่',
        accent: timeAccent,
        icon: Icons.event_rounded,
        closable: true,
        onClose: widget.onCancel,
        bottomBar: conflict == null
            ? SheetSaveBar(
                label: _isEditing ? 'บันทึกการแก้ไข' : 'บันทึก',
                accent: timeAccent,
                onSave: _canSave ? _submit : null,
                onDisabledTap: _revealErrors,
                onDelete: onDelete,
              )
            : _ConflictBar(
                onAdjust: () => unawaited(_pickTime(TimeRangeField.start)),
                onSaveAnyway: _canSave ? _submit : null,
                onDisabledTap: _revealErrors,
                onDelete: onDelete,
              ),
        children: [
          SheetField(
            label: 'ชื่อนัดหมาย',
            child: SheetNameField(
              controller: _title,
              focusNode: _titleFocus,
              autofocus: !_isEditing,
              hintText: 'เช่น พบลูกค้า',
              maxLength: eventTitleMaxLength,
              errorText: _titleError,
              clearLabel: 'ล้างชื่อนัดหมาย',
              onChanged: (_) => setState(() => _titleTouched = true),
              onClear: _clearTitle,
            ),
          ),
          // ยังไม่มีโปรเจกต์ให้เลือกก็ไม่ต้องขึ้นหัวข้อว่าง ๆ ให้ผู้ใช้งง
          if (widget.projects.isNotEmpty)
            SheetField(
              label: 'โปรเจกต์',
              // มีกล่องเข้าให้เลือกเหมือนงาน ต่างจากต้นแบบ — นัดส่วนตัวอย่าง
              // ไปหาหมอไม่ได้อยู่ในโปรเจกต์ไหน (เจ้าของงานขอ 2026-12-05)
              child: ProjectPicker(
                projects: widget.projects,
                selectedId: _projectId,
                accent: timeAccent,
                onSelect: (id) => setState(() => _projectId = id),
              ),
            ),
          SheetField(
            label: 'วันที่',
            child: AppDateField(
              value: _date,
              pickerTitle: 'วันที่ของนัด',
              accent: timeAccent,
              // นัดที่ไม่มีวันที่ไม่มีความหมาย ต่างจากงานที่ยังไม่มีกำหนดได้
              onChanged: (value) => _setDate(value!),
            ),
          ),
          SheetField(
            label: 'เวลา',
            hint: 'ระยะเวลา ${formatDayLength(_end - _start)}',
            child: TimeRangeTiles(
              start: _start,
              end: _end,
              accent: timeAccent,
              warn: conflict == null ? null : TimeRangeField.start,
              onTap: (field) => unawaited(_pickTime(field)),
            ),
          ),
          _ConflictWarning(
            conflict: conflict,
            known: _known,
            busy: busy,
            start: _start,
            end: _end,
            day: day,
          ),
          SheetField(
            label: 'ประเภท',
            child: _KindSwitch(
              value: _kind,
              onChanged: (kind) => setState(() => _kind = kind),
            ),
          ),
          if (_kind == EventKind.online)
            SheetField(
              label: 'ลิงก์ประชุม',
              hint: 'ไม่บังคับ',
              child: TextField(
                controller: _link,
                style: Theme.of(context).textTheme.bodyMedium,
                keyboardType: TextInputType.url,
                autocorrect: false,
                enableSuggestions: false,
                onTapOutside: dismissKeyboardOnTapOutside,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'https://…',
                  helperText: _linkUnusable
                      ? 'ลิงก์นี้เปิดไม่ได้ จะไม่มีปุ่มเข้าประชุม'
                      : null,
                  helperMaxLines: 2,
                  suffixIcon: _link.text.isEmpty
                      ? null
                      : SheetClearButton(
                          label: 'ล้างลิงก์ประชุม',
                          onTap: () => setState(_link.clear),
                        ),
                ),
              ),
            )
          else
            _TravelField(
              controller: _travel,
              minutes: _travelMinutes,
              leaveAt: busy.from,
              onChanged: () => setState(() {}),
              onPreset: (minutes) => setState(() => _travel.text = '$minutes'),
            ),
        ],
      ),
    );
  }
}

/// ประเภทของนัด ออนไลน์ / ออนไซต์ เป็นปุ่มคู่ในรางเดียว
class _KindSwitch extends StatelessWidget {
  const _KindSwitch({required this.value, required this.onChanged});

  final EventKind value;
  final ValueChanged<EventKind> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: t.inset,
        borderRadius: BorderRadius.circular(radiusInput),
      ),
      child: Row(
        children: [
          for (final kind in EventKind.values)
            Expanded(
              child: _KindOption(
                kind: kind,
                selected: value == kind,
                onTap: () => onChanged(kind),
              ),
            ),
        ],
      ),
    );
  }
}

class _KindOption extends StatelessWidget {
  const _KindOption({
    required this.kind,
    required this.selected,
    required this.onTap,
  });

  final EventKind kind;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final foreground = selected ? t.inkOnAccent : t.ink2;

    return Semantics(
      button: true,
      selected: selected,
      label: kind.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          hapticSelect(context);
          onTap();
        },
        child: ExcludeSemantics(
          child: MinTapTarget(
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: BoxDecoration(
                color: selected ? timeAccent.hex : null,
                borderRadius: BorderRadius.circular(radiusInput - 4),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(kind.icon, size: 18, color: foreground),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      kind.label,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.fade,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyLarge!.copyWith(color: foreground),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// ล็อกเวลาเดินทางของนัดออนไซต์ ปุ่มค่าที่ใช้บ่อยหรือกรอกเอง
/// พร้อมบอกเวลาที่ต้องออกเดินทาง
class _TravelField extends StatelessWidget {
  const _TravelField({
    required this.controller,
    required this.minutes,
    required this.leaveAt,
    required this.onChanged,
    required this.onPreset,
  });

  final TextEditingController controller;
  final int minutes;
  final Duration leaveAt;
  final VoidCallback onChanged;
  final ValueChanged<int> onPreset;

  static const _presets = [0, 15, 30, 45, 60];

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;

    return SheetField(
      label: 'ล็อกเวลาเดินทาง',
      hint: 'นาทีก่อนนัด',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            children: [
              for (final preset in _presets)
                PillChip(
                  label: preset == 0 ? 'ไม่เผื่อ' : '$preset',
                  semanticsLabel: preset == 0
                      ? 'ไม่เผื่อเวลาเดินทาง'
                      : 'เวลาเดินทาง $preset นาที',
                  selected: minutes == preset,
                  accent: timeAccent,
                  onTap: () => onPreset(preset),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              SizedBox(
                width: 84,
                child: TextField(
                  controller: controller,
                  onChanged: (_) => onChanged(),
                  style: text.bodyMedium,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  onTapOutside: dismissKeyboardOnTapOutside,
                  // กันค่าติดลบตั้งแต่แป้นพิมพ์ ชั้น domain ก็กันซ้ำอีกชั้น
                  // เพราะกติกาข้อมูลห้ามอยู่แค่ใน widget
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  // สามหลัก = ถึง 16 ชั่วโมง เกินกว่าการเดินทางในวันเดียว
                  // จะเป็นไปได้ และกันไม่ให้เลขยาว ๆ ดันช่องจนแถวแตก
                  maxLength: 3,
                  decoration: const InputDecoration(
                    counterText: '',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'นาที',
                  style: text.bodyMedium!.copyWith(color: t.ink2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Semantics(
            liveRegion: true,
            child: Row(
              children: [
                Icon(Icons.schedule_rounded, size: 15, color: t.ink2),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    minutes == 0
                        ? 'ไม่เผื่อเวลาเดินทาง'
                        : 'ต้องออกเดินทาง ${formatDayTime(leaveAt)}',
                    style: text.labelLarge!.copyWith(
                      color: t.accentInk(timeAccent),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// กล่องเตือนนัดชนในฟอร์ม: ชื่อนัดที่ชน เวลา นาทีที่ทับ และแถบเวลาเล็ก ๆ
///
/// สั่นครั้งเดียวตอนที่เพิ่งเปลี่ยนจากไม่ชนเป็นชน ฟอร์มที่เปิดมาก็ชนอยู่แล้ว
/// (แก้นัดที่บันทึกซ้อนไว้) ไม่สั่น และไม่สั่นซ้ำทุกครั้งที่ฟอร์มวาดใหม่
class _ConflictWarning extends StatefulWidget {
  const _ConflictWarning({
    required this.conflict,
    required this.known,
    required this.busy,
    required this.start,
    required this.end,
    required this.day,
  });

  final Event? conflict;

  /// `false` = ยังไม่ได้นัดของวันที่เลือก ยังไม่รู้ว่าชนไหม
  final bool known;
  final BusySpan busy;
  final Duration start;
  final Duration end;
  final DayEvents day;

  @override
  State<_ConflictWarning> createState() => _ConflictWarningState();
}

class _ConflictWarningState extends State<_ConflictWarning>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shake;

  /// `null` = ยังไม่รู้ ค่าแรกที่รู้ไม่นับเป็นการเปลี่ยน
  bool? _wasConflicting;

  static final _offsets = TweenSequence<double>([
    for (final (from, to) in const [
      (0.0, -9.0),
      (-9.0, 8.0),
      (8.0, -5.0),
      (-5.0, 4.0),
      (4.0, 0.0),
    ])
      TweenSequenceItem(
        tween: Tween(
          begin: from,
          end: to,
        ).chain(CurveTween(curve: curveShake)),
        weight: 1,
      ),
  ]);

  @override
  void initState() {
    super.initState();
    _shake = AnimationController(vsync: this, duration: motionShake);
    if (widget.known) _wasConflicting = widget.conflict != null;
  }

  @override
  void didUpdateWidget(_ConflictWarning oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.known) return;
    final conflicting = widget.conflict != null;
    if (_wasConflicting == false && conflicting) {
      hapticWarn(context);
      if (context.motion(motionShake) != Duration.zero) {
        unawaited(_shake.forward(from: 0));
      }
    }
    _wasConflicting = conflicting;
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  String _travelNote(Event other) =>
      overlapIncludesTravel(
        start: widget.start,
        end: widget.end,
        busy: widget.busy,
        other: other,
      )
      ? ' รวมเวลาเดินทาง'
      : '';

  @override
  Widget build(BuildContext context) {
    final other = widget.conflict;
    if (other == null) return const SizedBox.shrink();

    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final busy = widget.busy;
    final time = '${formatDayTime(other.start)}–${formatDayTime(other.end)}';

    return AnimatedBuilder(
      animation: _shake,
      builder: (context, child) => Transform.translate(
        offset: Offset(_offsets.evaluate(_shake), 0),
        child: child,
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Semantics(
          container: true,
          liveRegion: true,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: t.statusOverdueBg,
              border: Border.all(color: t.statusOverdueFill, width: 1.5),
              borderRadius: BorderRadius.circular(radiusButton),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ExcludeSemantics(
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: t.statusOverdueFill,
                          borderRadius: BorderRadius.circular(radiusCheckbox),
                        ),
                        child: Icon(
                          Icons.warning_amber_rounded,
                          size: 18,
                          color: t.inkOnAccent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'เวลานี้ทับกับนัดเดิม',
                            style: text.bodyLarge!.copyWith(
                              color: t.statusOverdueFg,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'ชนกับ “${other.title}” $time '
                            'ทับกัน ${overlapMinutes(busy, other.busy)} นาที'
                            '${_travelNote(other)}',
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ScheduleBar(
                  window: scheduleWindow([busy, other.busy]),
                  filled: false,
                  others: [
                    (
                      busy: other.busy,
                      start: other.start,
                      color: widget.day.colorOf(other),
                      label: 'นัดเดิม',
                    ),
                  ],
                  current: (
                    busy: busy,
                    start: widget.start,
                    color: timeAccent,
                    label: 'นัดนี้',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// แถบล่างระหว่างที่ชน: "ปรับเวลา" เปิดตัวเลือกเวลา "บันทึกซ้อน" บันทึกทันที
///
/// แทนกล่องยืนยันที่เด้งตอนกดบันทึกของ ticket v1/09 คำเตือนยังไม่บล็อก
/// เพราะบางทีนัดที่ทับกันบนกระดาษก็ไปได้จริง (ประชุมออนไลน์ระหว่างเดินทาง)
class _ConflictBar extends StatelessWidget {
  const _ConflictBar({
    required this.onAdjust,
    required this.onSaveAnyway,
    required this.onDisabledTap,
    this.onDelete,
  });

  final VoidCallback onAdjust;

  /// `null` = ยังบันทึกไม่ได้ (เช่น ชื่อยังว่าง)
  final VoidCallback? onSaveAnyway;
  final VoidCallback onDisabledTap;
  final VoidCallback? onDelete;

  static const _gap = 10.0;
  static const _deleteWidth = 54.0;

  static const _adjustLabel = 'ปรับเวลา';
  static const _saveLabel = 'บันทึกซ้อน';

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final enabled = onSaveAnyway != null;
    final delete = onDelete;

    final adjust = _BarButton(
      label: _adjustLabel,
      fill: t.sunk,
      ink: t.ink,
      onTap: onAdjust,
    );
    final save = _BarButton(
      label: _saveLabel,
      fill: enabled ? t.statusOverdueFill : t.sunk,
      ink: enabled ? t.inkOnAccent : t.ink3,
      enabled: enabled,
      onTap: onSaveAnyway ?? onDisabledTap,
    );
    final deleteButton = delete == null
        ? null
        : SheetDeleteButton(onTap: delete);

    return sheetBarTextScale(
      child: Padding(
        padding: EdgeInsets.fromLTRB(18, 8, 18, sheetBarBottomInset(context)),
        child: LayoutBuilder(
          builder: (context, constraints) {
            double needed(String label) => _BarButton.widthOf(context, label);
            final adjustWidth = needed(_adjustLabel);
            final saveWidth = needed(_saveLabel);
            final deleteSpace = delete == null ? 0 : _deleteWidth + _gap;

            // วางแถวเดียวเมื่อคำบนปุ่มพอ ไม่งั้นปุ่มบันทึกซ้อนลงแถวล่างเต็ม
            // ความกว้าง ไม่ย่อคำจนอ่านยาก
            if (deleteSpace + adjustWidth + _gap + saveWidth <=
                constraints.maxWidth) {
              return Row(
                children: [
                  if (deleteButton != null) ...[
                    deleteButton,
                    const SizedBox(width: _gap),
                  ],
                  Expanded(flex: adjustWidth.round(), child: adjust),
                  const SizedBox(width: _gap),
                  // ปุ่มหลักกว้างกว่าตามดีไซน์ (1 : 1.3)
                  Expanded(flex: (saveWidth * 1.3).round(), child: save),
                ],
              );
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    if (deleteButton != null) ...[
                      deleteButton,
                      const SizedBox(width: _gap),
                    ],
                    Expanded(child: adjust),
                  ],
                ),
                const SizedBox(height: 8),
                save,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.label,
    required this.fill,
    required this.ink,
    required this.onTap,
    this.enabled = true,
  });

  final String label;
  final Color fill;
  final Color ink;
  final VoidCallback onTap;
  final bool enabled;

  static const _padding = 8.0;

  static TextStyle _style(BuildContext context) =>
      Theme.of(context).textTheme.titleSmall!;

  /// ความกว้างที่ปุ่มต้องใช้ให้คำอยู่บรรทัดเดียวโดยไม่ถูกย่อ
  static double widthOf(BuildContext context, String label) =>
      singleLineWidth(context, label, _style(context)) + _padding * 2 + 8;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: ExcludeSemantics(
          child: Container(
            constraints: const BoxConstraints(minHeight: primaryButtonHeight),
            padding: const EdgeInsets.symmetric(
              horizontal: _padding,
              vertical: 15,
            ),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(radiusButton),
            ),
            // ถ้าขึ้นบรรทัดใหม่ แถบจะสูงจนฟอร์มล้นตอนคีย์บอร์ดเปิด
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, style: _style(context).copyWith(color: ink)),
            ),
          ),
        ),
      ),
    );
  }
}
