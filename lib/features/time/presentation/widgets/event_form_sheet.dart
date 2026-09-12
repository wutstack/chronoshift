import 'dart:async';

import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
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
  final VoidCallback? onDelete;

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
  // ทำอยู่แทบทุกครั้ง — แต่ถ้ายังไม่มีโปรเจกต์เลยก็ยังบันทึกได้ (ค่าเป็น null)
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

  bool get _canSave => _title.text.trim().isNotEmpty && !_timeInvalid;

  @override
  void dispose() {
    _title.dispose();
    _link.dispose();
    _travel.dispose();
    super.dispose();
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
  void _saveAnyway() => widget.onSave(_draft);

  @override
  Widget build(BuildContext context) {
    return SheetShell(
      title: _isEditing ? 'แก้ไขนัดหมาย' : 'นัดหมายใหม่',
      accent: timeAccent,
      // กล่องยืนยันมาแทนที่แถบบันทึก ไม่ได้ต่อท้ายรายการที่เลื่อนได้ — ไม่งั้น
      // มันจะไปโผล่ใต้จอในฟอร์มที่ยาว ผู้ใช้กดบันทึกแล้วเหมือนไม่มีอะไรเกิดขึ้น
      // และยังได้ผลพลอยได้ว่าไม่มีปุ่มบันทึกให้กดแข่งกับ "บันทึกซ้อน"
      bottomBar: _conflictWith == null
          ? SheetSaveBar(
              label: _isEditing ? 'บันทึกการแก้ไข' : 'บันทึก',
              onSave: _canSave ? () => unawaited(_submit()) : null,
              onDelete: widget.onDelete,
            )
          : _ConflictConfirm(
              title: _conflictWith!.title,
              onCancel: () => setState(() => _conflictWith = null),
              onSaveAnyway: _saveAnyway,
            ),
      children: [
        SheetField(
          label: 'ชื่อนัดหมาย',
          child: TextField(
            controller: _title,
            autofocus: !_isEditing,
            onChanged: (_) => setState(() {}),
            // ตรงกับ withLength(max: 200) ของคอลัมน์ title
            maxLength: 200,
            decoration: const InputDecoration(
              hintText: 'เช่น พบลูกค้า',
              counterText: '',
            ),
          ),
        ),
        // ยังไม่มีโปรเจกต์ให้เลือกก็ไม่ต้องขึ้นหัวข้อว่าง ๆ ให้ผู้ใช้งง
        if (widget.projects.isNotEmpty)
          SheetField(
            label: 'โปรเจกต์',
            child: ProjectPicker(
              projects: widget.projects,
              selectedId: _projectId,
              // นัดหมายไม่มีกล่องเข้าให้เลือก ต่างจากงาน
              includeInbox: false,
              onSelect: (id) => setState(() => _projectId = id),
            ),
          ),
        SheetField(
          label: 'วันที่',
          child: AppDateField(
            value: _date,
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
                child: AppTimeField(
                  value: _start,
                  onChanged: (value) => setState(() => _start = value),
                ),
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
            child: TextField(
              controller: _link,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(hintText: 'https://…'),
            ),
          )
        else
          _TravelField(
            controller: _travel,
            onChanged: () => setState(() {}),
          ),
      ],
    );
  }
}

/// ช่องล็อกเวลาเดินทางของนัดออนไซต์
class _TravelField extends StatelessWidget {
  const _TravelField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
        decoration: BoxDecoration(
          color: t.inset,
          borderRadius: BorderRadius.circular(radiusInput),
        ),
        child: Row(
          children: [
            Icon(Icons.directions_walk_rounded, size: 16, color: t.ink2),
            const SizedBox(width: 8),
            Text(
              'ล็อกเวลาเดินทาง',
              style: text.bodySmall!.copyWith(color: t.ink2),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 56,
              child: TextField(
                controller: controller,
                onChanged: (_) => onChanged(),
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                // กันค่าติดลบตั้งแต่แป้นพิมพ์ ชั้น domain ก็กันซ้ำอีกชั้น
                // เพราะกติกาข้อมูลห้ามอยู่แค่ใน widget
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                // สามหลัก = ถึง 16 ชั่วโมง เกินกว่าการเดินทางไปนัดในวันเดียว
                // จะเป็นไปได้ และกันไม่ให้เลขยาว ๆ ดันช่องจนแถวแตก
                maxLength: 3,
                decoration: const InputDecoration(counterText: ''),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'นาทีก่อนนัด',
              style: text.bodySmall!.copyWith(color: t.ink2),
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

    return Padding(
      // ระยะเดียวกับ SheetSaveBar ที่มันมาแทน รวมทั้งเผื่อคีย์บอร์ดที่เปิดค้าง
      padding: EdgeInsets.fromLTRB(
        18,
        8,
        18,
        18 + MediaQuery.viewInsetsOf(context).bottom,
      ),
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
                  child: Text(
                    'ชนกับ "$title"',
                    style: text.bodyMedium!.copyWith(color: t.statusOverdueFg),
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
                    background: t.statusOverdueFg,
                    foreground: t.inkOnAccent,
                  ),
                ),
              ],
            ),
          ],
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
                Text(
                  kind.label,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium!.copyWith(color: foreground),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
