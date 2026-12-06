import 'dart:math' as math;

import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_tokens.dart';
import 'package:chronoshifts/core/utils/haptics.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:chronoshifts/features/sub/domain/entities/subscription.dart';
import 'package:chronoshifts/features/sub/domain/service_icon.dart';
import 'package:chronoshifts/features/sub/presentation/widgets/service_icon_tile.dart';
import 'package:flutter/material.dart';

/// ผลของตัวเลือกไอคอน `icon` เป็น `null` เมื่อเลือกตัวอักษร
typedef ServiceIconChoice = ({String? icon});

/// เปิดตัวเลือกไอคอนบริการ คืน `null` เมื่อปิดโดยไม่ยืนยัน
///
/// [name] กับ [category] ใช้วาดตัวเลือก "ตัวอักษร" ให้เหมือนที่จะได้จริง
Future<ServiceIconChoice?> showServiceIconPicker(
  BuildContext context, {
  required String name,
  required SubCategory category,
  required String? selected,
}) => showAppSheet<ServiceIconChoice>(
  context: context,
  builder: (_) =>
      ServiceIconPicker(name: name, category: category, selected: selected),
);

/// ตัวเลือกไอคอนบริการ (artboard "เลือกไอคอนบริการ"): ช่องค้นหา ตัวเลือก
/// "ตัวอักษร (ค่าเริ่มต้น)" ด้านบน แล้วบริการใน catalog ตามกลุ่ม
class ServiceIconPicker extends StatefulWidget {
  const ServiceIconPicker({
    required this.name,
    required this.category,
    required this.selected,
    super.key,
  });

  final String name;
  final SubCategory category;

  /// key ที่เลือกอยู่ตอนเปิด key ที่แอปไม่รู้จักแสดงเป็นตัวอักษร จึงนับเป็น
  /// ตัวอักษร
  final String? selected;

  /// ชื่อของตัวเลือกตัวอักษร
  static const letterLabel = 'ตัวอักษร (ค่าเริ่มต้น)';

  /// คำใต้ตัวเลือกตัวอักษร ขึ้นบรรทัดใหม่ก่อนวงเล็บเอง ไม่งั้นคำไทยถูกตัด
  /// ตามพจนานุกรมเป็น "(ค่า" กับ "เริ่มต้น)" เมื่อช่องแคบ
  static const letterText = 'ตัวอักษร\n(ค่าเริ่มต้น)';

  @override
  State<ServiceIconPicker> createState() => _ServiceIconPickerState();
}

class _ServiceIconPickerState extends State<ServiceIconPicker> {
  late String? _selected = serviceIconOf(widget.selected)?.key;
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _select(String? key) => setState(() => _selected = key);

  String get _confirmLabel {
    final service = serviceIconOf(_selected);
    return service == null ? 'ใช้ตัวอักษร' : 'ใช้ไอคอน ${service.name}';
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = Theme.of(context).textTheme;
    final results = searchServiceIcons(_query.text);
    final query = _query.text.trim();

    return Theme(
      data: sheetFieldTheme(context, accent: subAccent),
      child: SheetShell(
        title: 'เลือกไอคอน',
        accent: subAccent,
        closable: true,
        fill: true,
        bottomBar: SheetSaveBar(
          label: _confirmLabel,
          accent: subAccent,
          onSave: () =>
              Navigator.of(context).pop<ServiceIconChoice>((icon: _selected)),
        ),
        children: [
          TextField(
            controller: _query,
            style: text.bodyMedium,
            textInputAction: TextInputAction.search,
            autocorrect: false,
            onTapOutside: dismissKeyboardOnTapOutside,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'ค้นหาบริการ เช่น Netflix',
              prefixIcon: ExcludeSemantics(
                child: Icon(Icons.search_rounded, color: t.ink2),
              ),
              suffixIcon: _query.text.isEmpty
                  ? null
                  : SheetClearButton(
                      label: 'ล้างคำค้น',
                      onTap: () => setState(_query.clear),
                    ),
            ),
          ),
          const SizedBox(height: 18),
          _IconGrid(
            builder: (columns) => [
              _Group(
                title: 'ไม่มีในรายการ',
                columns: columns,
                options: [
                  _Option(
                    label: ServiceIconPicker.letterLabel,
                    text: ServiceIconPicker.letterText,
                    selected: _selected == null,
                    onTap: () => _select(null),
                    tile: ServiceIconTile(
                      name: widget.name,
                      category: widget.category,
                      icon: null,
                      size: ServiceIconTile.option,
                    ),
                  ),
                ],
              ),
              for (final group in ServiceIconGroup.values)
                if (results.where((icon) => icon.group == group).toList()
                    case final icons when icons.isNotEmpty)
                  _Group(
                    title: group.label,
                    columns: columns,
                    options: [
                      for (final icon in icons)
                        _Option(
                          label: icon.name,
                          selected: _selected == icon.key,
                          onTap: () => _select(icon.key),
                          tile: ServiceIconTile(
                            name: icon.name,
                            category: icon.category,
                            icon: icon.key,
                            size: ServiceIconTile.option,
                          ),
                        ),
                    ],
                  ),
              if (results.isEmpty)
                Semantics(
                  liveRegion: true,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      'ไม่พบบริการที่ตรงกับ “$query” '
                      'ใช้ตัวอักษรด้านบนแทนได้',
                      style: text.bodyMedium!.copyWith(color: t.ink2),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// วัดว่าตารางวางได้กี่คอลัมน์ แล้วให้ทุกกลุ่มใช้จำนวนเดียวกัน
///
/// ชื่อบริการขึ้นบรรทัดใหม่ได้ตรงช่องว่างเท่านั้น คำยาวอย่าง "PlayStation" หรือ
/// "(ค่าเริ่มต้น)" ที่กว้างกว่าช่องจะถูกหักกลางคำ จึงลดคอลัมน์จนคำที่กว้าง
/// ที่สุดพอ ตามภาพ 4 คอลัมน์
class _IconGrid extends StatelessWidget {
  const _IconGrid({required this.builder});

  static final _space = RegExp(r'\s');

  final List<Widget> Function(int columns) builder;

  static const maxColumns = 4;

  @override
  Widget build(BuildContext context) {
    // วัดแบบตัวหนาของตัวที่เลือก ไม่งั้นแตะเลือกแล้วคำกว้างขึ้นจนหัก
    final style = _Option.labelStyle(
      context,
    ).copyWith(fontWeight: FontWeight.w700);
    final widest = [
      for (final name in [
        ServiceIconPicker.letterText,
        for (final icon in serviceIconCatalog) icon.name,
      ])
        for (final word in name.split(_space))
          singleLineWidth(context, word, style),
    ].reduce(math.max);
    final cell = math.max(_Option.tileExtent, widest);

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns =
            ((constraints.maxWidth + _Group.gap) / (cell + _Group.gap))
                .floor()
                .clamp(1, maxColumns);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: builder(columns),
        );
      },
    );
  }
}

/// กลุ่มของตัวเลือกพร้อมหัวกลุ่ม
class _Group extends StatelessWidget {
  const _Group({
    required this.title,
    required this.columns,
    required this.options,
  });

  final String title;
  final int columns;
  final List<_Option> options;

  static const gap = 8.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final rows = [
      for (var i = 0; i < options.length; i += columns)
        options.sublist(i, math.min(i + columns, options.length)),
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Semantics(
            header: true,
            headingLevel: 3,
            child: Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.labelLarge!.copyWith(color: t.ink2),
            ),
          ),
          for (final row in rows)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: gap,
              children: [
                for (var i = 0; i < columns; i++)
                  Expanded(
                    child: i < row.length ? row[i] : const SizedBox.shrink(),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// ตัวเลือกหนึ่งช่อง: ไอคอน ชื่อใต้ไอคอน ตัวที่เลือกมีวงและเครื่องหมายถูก
class _Option extends StatelessWidget {
  const _Option({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.tile,
    this.text,
  });

  /// ชื่อที่ screen reader อ่าน
  final String label;

  /// คำใต้ไอคอน `null` = [label]
  final String? text;
  final bool selected;
  final VoidCallback onTap;
  final ServiceIconTile tile;

  /// ช่องว่างระหว่างไอคอนกับวงของตัวที่เลือก และความหนาของวง
  static const _ringGap = 3.0;
  static const _ringWidth = 2.0;

  /// ไอคอนรวมวง — กันที่ไว้เสมอ ตารางจะได้ไม่ขยับตอนเปลี่ยนตัวที่เลือก
  static const double tileExtent =
      ServiceIconTile.option + (_ringGap + _ringWidth) * 2;

  static TextStyle labelStyle(BuildContext context) =>
      Theme.of(context).textTheme.bodySmall!;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final ring = t.accentInk(subAccent);
    final radius = ServiceIconTile.radiusOf(ServiceIconTile.option);

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          hapticSelect(context);
          onTap();
        },
        child: ExcludeSemantics(
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    padding: const EdgeInsets.all(_ringGap),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: selected ? ring : Colors.transparent,
                        width: _ringWidth,
                      ),
                      borderRadius: BorderRadius.circular(
                        radius + _ringGap + _ringWidth,
                      ),
                    ),
                    child: tile,
                  ),
                  if (selected)
                    Positioned(
                      top: -2,
                      right: -2,
                      child: _CheckBadge(fill: ring),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                text ?? label,
                textAlign: TextAlign.center,
                style: labelStyle(context).copyWith(
                  color: selected ? t.ink : t.ink2,
                  fontWeight: selected ? FontWeight.w700 : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// เครื่องหมายถูกมุมขวาบนของตัวที่เลือก ไม่บอกด้วยวงสีอย่างเดียว
class _CheckBadge extends StatelessWidget {
  const _CheckBadge({required this.fill});

  final Color fill;

  static const _size = 24.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Container(
      width: _size,
      height: _size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fill,
        border: Border.all(color: t.surface, width: 3),
      ),
      child: Icon(Icons.check_rounded, size: 13, color: t.inkOnFill(fill)),
    );
  }
}
