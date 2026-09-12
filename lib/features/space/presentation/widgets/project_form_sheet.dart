import 'package:chronoshifts/core/domain/date_range.dart';
import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/widgets/app_date_field.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/min_tap_target.dart';
import 'package:chronoshifts/core/widgets/project_dot.dart';
import 'package:chronoshifts/features/space/domain/entities/project.dart';
import 'package:flutter/material.dart';

/// ค่าที่ฟอร์มส่งกลับตอนกดบันทึก
typedef ProjectDraft = ({
  String name,
  String color,
  DateTime? startDate,
  DateTime? endDate,
});

/// ฟอร์มสร้าง/แก้ไขโปรเจกต์
///
/// ตัวฟอร์มไม่รู้จัก cubit หรือฐานข้อมูล รับค่าเข้า ส่งค่าออกทาง callback
/// ทำให้เทสต์ได้โดยไม่ต้องตั้ง provider
class ProjectFormSheet extends StatefulWidget {
  const ProjectFormSheet({
    required this.onSave,
    this.project,
    this.onDelete,
    super.key,
  });

  /// `null` = สร้างใหม่
  final Project? project;
  final ValueChanged<ProjectDraft> onSave;
  final VoidCallback? onDelete;

  @override
  State<ProjectFormSheet> createState() => _ProjectFormSheetState();
}

class _ProjectFormSheetState extends State<ProjectFormSheet> {
  late final TextEditingController _name = TextEditingController(
    text: widget.project?.name ?? '',
  );
  late final TextEditingController _hex = TextEditingController(
    text: _isCustom(widget.project?.color) ? widget.project!.color : '',
  );

  late String _color = widget.project?.color ?? projectColors.first.id;
  late DateTime? _start = widget.project?.startDate;
  late DateTime? _end = widget.project?.endDate;
  late bool _customOpen = _isCustom(widget.project?.color);

  static bool _isCustom(String? color) =>
      color != null && color.startsWith('#');

  bool get _isEditing => widget.project != null;

  DateRangeError? get _rangeError => validateDateRange(_start, _end);

  bool get _canSave => _name.text.trim().isNotEmpty && _rangeError == null;

  @override
  void dispose() {
    _name.dispose();
    _hex.dispose();
    super.dispose();
  }

  void _submit() {
    widget.onSave((
      name: _name.text.trim(),
      color: _color,
      startDate: _start,
      endDate: _end,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return SheetShell(
      title: _isEditing ? 'แก้ไขโปรเจกต์' : 'โปรเจกต์ใหม่',
      accent: spaceAccent,
      bottomBar: SheetSaveBar(
        label: _isEditing ? 'บันทึกการแก้ไข' : 'บันทึก',
        onSave: _canSave ? _submit : null,
        onDelete: widget.onDelete,
      ),
      children: [
        SheetField(
          label: 'ชื่อโปรเจกต์',
          child: TextField(
            controller: _name,
            autofocus: !_isEditing,
            onChanged: (_) => setState(() {}),
            // ตรงกับ withLength(max: 120) ของคอลัมน์ name — ถ้าไม่กันตรงนี้
            // drift จะโยนตอน insert ใน unawaited() แล้วโปรเจกต์หายเงียบ ๆ
            maxLength: 120,
            decoration: const InputDecoration(
              hintText: 'เช่น รีแบรนด์เว็บไซต์',
              counterText: '',
            ),
          ),
        ),
        SheetField(
          label: 'สี',
          child: _ColorPicker(
            selected: _color,
            customOpen: _customOpen,
            hexController: _hex,
            onSelect: (id) => setState(() {
              _color = id;
              _customOpen = false;
            }),
            onOpenCustom: () => setState(() => _customOpen = true),
            onHexChanged: (value) => setState(() {
              if (_isCustom(value) && value.length == 7) _color = value;
            }),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SheetField(
                label: 'วันเริ่ม',
                child: AppDateField(
                  value: _start,
                  clearable: true,
                  onChanged: (value) => setState(() => _start = value),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SheetField(
                label: 'วันจบ',
                child: AppDateField(
                  value: _end,
                  clearable: true,
                  onChanged: (value) => setState(() => _end = value),
                ),
              ),
            ),
          ],
        ),
        if (_rangeError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'วันจบต้องไม่มาก่อนวันเริ่ม',
              style: Theme.of(context).textTheme.labelSmall!.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ),
      ],
    );
  }
}

class _ColorPicker extends StatelessWidget {
  const _ColorPicker({
    required this.selected,
    required this.customOpen,
    required this.hexController,
    required this.onSelect,
    required this.onOpenCustom,
    required this.onHexChanged,
  });

  final String selected;
  final bool customOpen;
  final TextEditingController hexController;
  final ValueChanged<String> onSelect;
  final VoidCallback onOpenCustom;
  final ValueChanged<String> onHexChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final isCustom = selected.startsWith('#');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final color in projectColors)
              _Swatch(
                color: color.hex,
                label: color.name,
                selected: selected == color.id,
                onTap: () => onSelect(color.id),
              ),
            _Swatch(
              color: isCustom ? paletteColorOf(selected).hex : t.ink3,
              label: 'กำหนดเอง',
              selected: isCustom,
              icon: isCustom ? null : Icons.add_rounded,
              onTap: onOpenCustom,
            ),
          ],
        ),
        if (customOpen)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: TextField(
              controller: hexController,
              onChanged: onHexChanged,
              maxLength: 7,
              decoration: const InputDecoration(
                hintText: '#7B61E0',
                counterText: '',
                helperText: 'ใส่รหัสสีแบบ #RRGGBB',
              ),
            ),
          ),
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.color,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final Color color;
  final String label;
  final bool selected;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: MinTapTarget(
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              border: selected ? Border.all(color: t.surface, width: 3) : null,
              boxShadow: selected
                  ? [BoxShadow(color: color, spreadRadius: 2)]
                  : null,
            ),
            child: icon == null ? null : Icon(icon, size: 16, color: t.surface),
          ),
        ),
      ),
    );
  }
}
