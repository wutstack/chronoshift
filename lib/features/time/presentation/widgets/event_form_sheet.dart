import 'dart:async';

import 'package:chronoshifts/core/domain/day_time.dart';
import 'package:chronoshifts/core/domain/name_rules.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/app_date_field.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/app_time_field.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_picker.dart';
import 'package:chronoshifts/features/time/domain/conflict.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/presentation/event_kind_style.dart';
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
/// ไม่รู้จัก cubit หรือฐานข้อมูล เหมือนฟอร์มงานและฟอร์มโปรเจกต์
class EventFormSheet extends StatefulWidget {
  const EventFormSheet({
    required this.projects,
    required this.defaultDate,
    required this.findConflict,
    required this.onSave,
    this.event,
    this.onDelete,
    this.onCancel,
    super.key,
  });

  final List<Project> projects;

  /// วันที่ที่มุมมองวันเปิดค้างอยู่ ใช้เป็นค่าตั้งต้นของนัดใหม่
  final DateTime defaultDate;

  /// `null` = สร้างใหม่
  final Event? event;

  /// ถามว่านัดนี้ทับเวลาที่ไม่ว่างของนัดไหน คืน `null` ถ้าเวลาว่าง
  ///
  /// ฟอร์มถามเองก่อนกดบันทึก แทนที่จะให้ปุ่มบันทึกยิงไปเลยแล้วค่อยเด้งกลับมา
  /// เพราะกล่องยืนยันต้องโผล่ *ในฟอร์มที่เปิดค้างอยู่* ผู้ใช้กดยกเลิกแล้วต้อง
  /// กลับไปแก้เวลาต่อได้ทันที ไม่ใช่ฟอร์มปิดไปแล้วเปิดใหม่
  final Future<Event?> Function(EventDraft) findConflict;

  /// เรียกเมื่อยืนยันแล้วว่าจะบันทึกจริง (เวลาว่าง หรือผู้ใช้เลือกบันทึกซ้อน)
  final ValueChanged<EventDraft> onSave;

  /// เรียกหลังผู้ใช้ยืนยันแล้วเท่านั้น
  final VoidCallback? onDelete;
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

  /// นัดที่ชนกับนัดนี้ — มีค่าเมื่อไหร่ กล่องยืนยันจะขึ้นแทนปุ่มบันทึก
  Event? _conflictWith;

  /// กำลังรอผลตรวจนัดชนอยู่ ห้ามเริ่มรอบใหม่ซ้อน
  ///
  /// การตรวจต้องอ่านฐานข้อมูลก่อน ระหว่างนั้นปุ่มบันทึกยังกดได้ ถ้าผู้ใช้กด
  /// รัว ๆ สองครั้งจะได้นัดสองใบและ Navigator ถูก pop สองที (เด้งหลุดจากหน้า
  /// Time ไปด้วย) — ticket 08 ไม่เจอเพราะตอนนั้นบันทึกจบในเฟรมเดียว
  bool _checking = false;

  bool get _isEditing => widget.event != null;

  /// ช่องเวลาเดินทางกรอกได้แค่ตัวเลข แต่ยังลบจนว่างได้ระหว่างพิมพ์
  int get _travelMinutes => int.tryParse(_travel.text) ?? 0;

  bool get _timeInvalid => _end < _start;

  NameError? get _titleRule =>
      validateName(_title.text, maxLength: eventTitleMaxLength);

  String? get _titleError => switch (_titleRule) {
    NameError.tooLong => 'ชื่อนัดหมายยาวเกิน $eventTitleMaxLength ตัวอักษร',
    NameError.empty when _titleTouched || _submitAttempted =>
      'ใส่ชื่อนัดหมายก่อนบันทึก',
    _ => null,
  };

  bool get _canSave => _titleRule == null && !_timeInvalid;

  /// พิมพ์แล้วแต่เปิดเป็นลิงก์ไม่ได้ บันทึกได้ (อาจเป็นชื่อห้องประชุม)
  /// แต่ต้องบอกว่าจะไม่มีปุ่มเข้าประชุม ไม่งั้นผู้ใช้จะมาพบตอนถึงเวลานัด
  bool get _linkUnusable =>
      _link.text.trim().isNotEmpty && parseMeetingLink(_link.text) == null;

  @override
  void dispose() {
    _title.dispose();
    _link.dispose();
    _travel.dispose();
    _titleFocus.dispose();
    super.dispose();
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

  /// เลื่อนเวลาเริ่มแล้วคงระยะเวลาเดิม ไม่ต้องตามไปแก้เวลาจบทุกครั้ง
  void _setStart(Duration value) {
    final length = _end - _start;
    setState(() {
      _start = value;
      if (!length.isNegative) _end = endWithinDay(value, length);
    });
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

  EventDraft get _draft => (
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
  );

  /// กดบันทึกครั้งแรก — ถามเรื่องนัดชนก่อน
  Future<void> _submit() async {
    if (_checking) return;
    _checking = true;

    final draft = _draft;
    final conflict = await widget.findConflict(draft);
    if (!mounted) return;

    _checking = false;
    if (conflict == null) {
      widget.onSave(draft);
      return;
    }
    setState(() => _conflictWith = conflict);
  }

  /// ยืนยันแล้วว่าจะบันทึกทับ — คำเตือนนี้ไม่บล็อกการบันทึก
  ///
  /// แต่ไม่ข้ามกติกาของฟอร์ม ช่องกรอกยังแก้ได้ระหว่างที่กล่องนี้เปิดอยู่
  void _saveAnyway() {
    if (_canSave) {
      widget.onSave(_draft);
      return;
    }
    setState(() => _conflictWith = null);
    _revealErrors();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: sheetFieldTheme(context, accent: timeAccent),
      child: SheetShell(
        title: _isEditing ? 'แก้ไขนัดหมาย' : 'นัดหมายใหม่',
        accent: timeAccent,
        // กล่องยืนยันมาแทนที่แถบบันทึก ไม่ได้ต่อท้ายรายการที่เลื่อนได้
        // ไม่งั้นมันจะไปโผล่ใต้จอในฟอร์มที่ยาว ผู้ใช้กดบันทึกแล้วเหมือนไม่มี
        // อะไรเกิดขึ้น และไม่มีปุ่มบันทึกให้กดแข่งกับ "บันทึกซ้อน"
        bottomBar: _conflictWith == null
            ? SheetSaveBar(
                label: _isEditing ? 'บันทึกการแก้ไข' : 'บันทึก',
                onSave: _canSave ? () => unawaited(_submit()) : null,
                onDisabledTap: _revealErrors,
                onCancel: widget.onCancel,
                onDelete: widget.onDelete == null
                    ? null
                    : () => unawaited(_confirmDelete()),
              )
            : _ConflictConfirm(
                title: _conflictWith!.title,
                onCancel: () => setState(() => _conflictWith = null),
                onSaveAnyway: _saveAnyway,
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
              onChanged: (value) => setState(() => _date = value!),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SheetField(
                  label: 'เวลาเริ่ม',
                  child: AppTimeField(value: _start, onChanged: _setStart),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SheetField(
                  label: 'เวลาจบ',
                  child: AppTimeField(
                    value: _end,
                    onChanged: (value) => setState(() => _end = value),
                  ),
                ),
              ),
            ],
          ),
          if (_timeInvalid) const SheetError('เวลาจบต้องไม่มาก่อนเวลาเริ่ม'),
          SheetField(
            label: 'ระยะเวลา',
            hint: _timeInvalid ? null : formatDayLength(_end - _start),
            child: Wrap(
              spacing: 6,
              children: [
                for (final length in _durationPresets)
                  _QuickChip(
                    label: formatDayLength(length),
                    semanticLabel: 'ระยะเวลา ${formatDayLength(length)}',
                    selected: _end - _start == length,
                    onTap: () => setState(
                      () => _end = endWithinDay(_start, length),
                    ),
                  ),
              ],
            ),
          ),
          SheetField(
            label: 'ประเภท',
            child: Row(
              children: [
                for (final kind in EventKind.values) ...[
                  if (kind != EventKind.values.first) const SizedBox(width: 8),
                  Expanded(
                    child: _KindOption(
                      kind: kind,
                      selected: _kind == kind,
                      onTap: () => setState(() => _kind = kind),
                    ),
                  ),
                ],
              ],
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
              leaveAt: busySpan(
                start: _start,
                end: _end,
                kind: _kind,
                travelMinutes: _travelMinutes,
              ).from,
              onChanged: () => setState(() {}),
              onPreset: (minutes) => setState(() => _travel.text = '$minutes'),
            ),
        ],
      ),
    );
  }
}

/// ระยะเวลาที่นัดส่วนใหญ่ใช้ กดแล้วตั้งเวลาจบให้โดยไม่ต้องเปิดนาฬิกา
const _durationPresets = [
  Duration(minutes: 30),
  Duration(hours: 1),
  Duration(hours: 1, minutes: 30),
  Duration(hours: 2),
];

/// ปุ่มตั้งค่าด่วนของฟอร์มนัดหมาย
class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.label,
    required this.semanticLabel,
    required this.selected,
    required this.onTap,
  });

  final String label;

  /// ชื่อเต็มให้ screen reader เพราะ "30 นาที" มีทั้งระยะเวลาและเวลาเดินทาง
  final String semanticLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    void tap() {
      hapticSelect(context);
      onTap();
    }

    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      onTap: tap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        child: MinTapTarget(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: selected ? t.surfaceOf(timeAccent) : t.surface,
              border: Border.all(
                color: selected ? timeAccent.hex : t.controlBorder,
              ),
              borderRadius: BorderRadius.circular(radiusChip),
            ),
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelSmall!.copyWith(
                color: selected ? t.inkOf(timeAccent) : t.ink2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// ช่องล็อกเวลาเดินทางของนัดออนไซต์ พร้อมบอกเวลาที่ต้องออกจากที่เดิม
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
    final caption = text.bodySmall!.copyWith(color: t.ink2);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        decoration: BoxDecoration(
          color: t.inset,
          borderRadius: BorderRadius.circular(radiusInput),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.directions_walk_rounded, size: 16, color: t.ink2),
                const SizedBox(width: 8),
                Expanded(child: Text('ล็อกเวลาเดินทาง', style: caption)),
              ],
            ),
            Wrap(
              spacing: 6,
              children: [
                for (final preset in _presets)
                  _QuickChip(
                    label: preset == 0
                        ? 'ไม่เผื่อ'
                        : formatDayLength(Duration(minutes: preset)),
                    semanticLabel: preset == 0
                        ? 'ไม่เผื่อเวลาเดินทาง'
                        : 'เวลาเดินทาง '
                              '${formatDayLength(Duration(minutes: preset))}',
                    selected: minutes == preset,
                    onTap: () => onPreset(preset),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                SizedBox(
                  width: 72,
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
                    decoration: InputDecoration(
                      counterText: '',
                      isDense: true,
                      fillColor: t.surface,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 11,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text('นาทีก่อนนัด', style: caption)),
              ],
            ),
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(
                minutes == 0
                    ? 'ไม่เผื่อเวลาเดินทาง'
                    : 'ต้องออกเดินทาง ${formatDayTime(leaveAt)}',
                style: text.labelSmall!.copyWith(color: t.inkOf(timeAccent)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// กล่องถามว่าจะบันทึกทับนัดที่ชนกันไหม
///
/// คำเตือนไม่บล็อก — ผู้ใช้ยืนยันแล้วบันทึกซ้อนได้เสมอ เพราะบางทีนัดที่ทับกัน
/// บนกระดาษก็ไปได้จริง (ประชุมออนไลน์ระหว่างเดินทาง) แอปไม่ควรตัดสินแทน
class _ConflictConfirm extends StatelessWidget {
  const _ConflictConfirm({
    required this.title,
    required this.onCancel,
    required this.onSaveAnyway,
  });

  final String title;
  final VoidCallback onCancel;
  final VoidCallback onSaveAnyway;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;

    return sheetBarTextScale(
      child: Padding(
        // ระยะเดียวกับ SheetSaveBar ที่มันมาแทน
        // รวมทั้งเผื่อคีย์บอร์ดที่เปิดค้าง
        padding: EdgeInsets.fromLTRB(18, 8, 18, sheetBarBottomInset(context)),
        child: Container(
          padding: const EdgeInsets.fromLTRB(15, 13, 15, 13),
          decoration: BoxDecoration(
            color: t.statusOverdueBg,
            border: Border.all(color: t.statusOverdueBorder),
            borderRadius: BorderRadius.circular(radiusButton),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: t.statusOverdueFg,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    // แถบนี้ไม่เลื่อนตาม ชื่อยาวสุด 120 ตัวจะดันเนื้อฟอร์มจนหาย
                    child: Text(
                      'ชนกับ "$title"',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium!.copyWith(
                        color: t.statusOverdueFg,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                'เวลานี้ทับกับนัดเดิม ต้องการบันทึกซ้อนหรือไม่?',
                style: text.bodySmall!.copyWith(color: t.ink2, height: 1.5),
              ),
              const SizedBox(height: 11),
              Row(
                children: [
                  Expanded(
                    child: _ConfirmButton(
                      label: 'ยกเลิก',
                      onTap: onCancel,
                      background: t.surface,
                      foreground: t.statusOverdueFg,
                      border: t.statusOverdueBorder,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ConfirmButton(
                      label: 'บันทึกซ้อน',
                      onTap: onSaveAnyway,
                      background: t.statusOverdueFill,
                      foreground: t.inkOnAccent,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConfirmButton extends StatelessWidget {
  const _ConfirmButton({
    required this.label,
    required this.onTap,
    required this.background,
    required this.foreground,
    this.border,
  });

  final String label;
  final VoidCallback onTap;
  final Color background;
  final Color foreground;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: MinTapTarget(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: background,
              border: border == null ? null : Border.all(color: border!),
              borderRadius: BorderRadius.circular(radiusInput),
            ),
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodySmall!.copyWith(color: foreground),
            ),
          ),
        ),
      ),
    );
  }
}

/// ปุ่มเลือกประเภทของนัด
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
    final foreground = selected ? t.inkOf(timeAccent) : t.ink2;

    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: MinTapTarget(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(
              color: selected ? t.surfaceOf(timeAccent) : t.surface,
              border: Border.all(
                color: selected ? timeAccent.hex : t.controlBorder,
                width: 1.5,
              ),
              borderRadius: BorderRadius.circular(radiusInput),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(kind.icon, size: 15, color: foreground),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    kind.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium!.copyWith(color: foreground),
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
