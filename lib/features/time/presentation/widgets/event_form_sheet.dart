import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/app_date_field.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/app_time_field.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:chronoshifts/features/space/presentation/widgets/project_picker.dart';
import 'package:chronoshifts/features/time/domain/entities/event.dart';
import 'package:chronoshifts/features/time/presentation/event_kind_style.dart';
import 'package:flutter/material.dart';

/// ค่าที่ฟอร์มส่งกลับตอนกดบันทึก
typedef EventDraft = ({
  String title,
  String? projectId,
  DateTime date,
  Duration start,
  Duration end,
  EventKind kind,
  String meetingLink,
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

  bool get _isEditing => widget.event != null;

  bool get _timeInvalid => _end < _start;

  bool get _canSave => _title.text.trim().isNotEmpty && !_timeInvalid;

  @override
  void dispose() {
    _title.dispose();
    _link.dispose();
    super.dispose();
  }

  void _submit() {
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
    ));
  }

  @override
  Widget build(BuildContext context) {
    return SheetShell(
      title: _isEditing ? 'แก้ไขนัดหมาย' : 'นัดหมายใหม่',
      accent: timeAccent,
      bottomBar: SheetSaveBar(
        label: _isEditing ? 'บันทึกการแก้ไข' : 'บันทึก',
        onSave: _canSave ? _submit : null,
        onDelete: widget.onDelete,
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
          ),
      ],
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
    );
  }
}
