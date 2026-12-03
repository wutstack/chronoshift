import 'dart:async';

import 'package:chronoshifts/core/theme/app_palette.dart';
import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/core/widgets/app_sheet.dart';
import 'package:chronoshifts/features/export/domain/export_file_saver.dart';
import 'package:chronoshifts/features/export/domain/repositories/export_repository.dart';
import 'package:chronoshifts/features/export/presentation/cubit/export_cubit.dart';
import 'package:chronoshifts/features/export/presentation/widgets/export_settings_section.dart';
import 'package:chronoshifts/features/import/domain/import_file_picker.dart';
import 'package:chronoshifts/features/import/domain/repositories/import_repository.dart';
import 'package:chronoshifts/features/import/presentation/cubit/import_cubit.dart';
import 'package:chronoshifts/features/import/presentation/widgets/import_settings_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

const _exported = 'ส่งออกข้อมูลแล้ว';
const _exportFailed = 'ส่งออกข้อมูลไม่สำเร็จ กรุณาลองใหม่';
const _importFailed = 'นำเข้าข้อมูลไม่สำเร็จ ไฟล์ไม่ถูกต้องหรือไม่รองรับ';

class _ExportRepo implements ExportRepository {
  final gate = Completer<String>();

  @override
  Future<String> exportJson() => gate.future;
}

class _Saver implements ExportFileSaver {
  @override
  Future<ExportSaveResult> saveJson({
    required String fileName,
    required String contents,
  }) async => ExportSaveResult.saved;
}

class _ImportRepo implements ImportRepository {
  @override
  Future<ImportResult> importJson(String json) async =>
      const ImportResult(added: 1, updated: 0, skipped: 0);
}

class _Picker implements ImportFilePicker {
  final gate = Completer<String?>();

  @override
  Future<String?> pickJson() => gate.future;
}

/// แผงตั้งค่าจริงกับ cubit จริงบน repository ปลอม
///
/// เหมือนแอป: cubit เกิดและตายกับ sheet ทุกครั้งที่เปิด
class _App extends StatelessWidget {
  const _App({required this.exportRepo, required this.picker});

  final _ExportRepo exportRepo;
  final _Picker picker;

  void _openSettings(BuildContext context) => unawaited(
    showAppSheet<void>(
      context: context,
      builder: (sheetContext) => MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => ExportCubit(exportRepo, _Saver())),
          BlocProvider(create: (_) => ImportCubit(_ImportRepo(), picker)),
        ],
        child: SheetShell(
          title: 'ตั้งค่า',
          accent: spaceAccent,
          bottomBar: const SheetCloseBar(label: 'ปิดตั้งค่า'),
          children: [
            const ExportSettingsSection(),
            const ImportSettingsSection(),
            TextButton(
              onPressed: () => _openForm(sheetContext),
              child: const Text('เปิดทับจากตั้งค่า'),
            ),
          ],
        ),
      ),
    ),
  );

  void _openForm(BuildContext context) => unawaited(
    showAppSheet<void>(
      context: context,
      builder: (sheetContext) => SheetShell(
        title: 'ฟอร์มอื่น',
        accent: spaceAccent,
        bottomBar: const SheetCloseBar(label: 'ปิดฟอร์ม'),
        children: [
          TextButton(
            onPressed: () => unawaited(
              showDialog<void>(
                context: sheetContext,
                builder: (dialogContext) => AlertDialog(
                  content: const Text('กล่องยืนยัน'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      child: const Text('ปิดกล่อง'),
                    ),
                  ],
                ),
              ),
            ),
            child: const Text('เปิดกล่อง'),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: buildLightTheme(),
    home: Scaffold(
      body: Builder(
        builder: (context) => Column(
          children: [
            const SizedBox(height: 40),
            TextButton(
              onPressed: () => _openSettings(context),
              child: const Text('เปิดตั้งค่า'),
            ),
            TextButton(
              onPressed: () => _openForm(context),
              child: const Text('เปิดฟอร์ม'),
            ),
          ],
        ),
      ),
    ),
  );
}

void main() {
  late _ExportRepo exportRepo;
  late _Picker picker;

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await settle(tester);
  }

  // Completer ต้องเกิดในตัวเทสต์
  // ถ้าเกิดใน setUp มันอยู่นอกนาฬิกาปลอม แล้วจะไม่จบ
  Future<void> pumpApp(WidgetTester tester) {
    exportRepo = _ExportRepo();
    picker = _Picker();
    return tester.pumpWidget(_App(exportRepo: exportRepo, picker: picker));
  }

  Future<void> startExportAndCloseSettings(WidgetTester tester) async {
    await pumpApp(tester);
    await tapText(tester, 'เปิดตั้งค่า');
    await tester.tap(find.bySemanticsLabel('ส่งออกข้อมูล'));
    await tester.pump();
    await tapText(tester, 'ปิดตั้งค่า');
  }

  /// แถบอยู่จริงแต่มี route ทับ ผู้ใช้ยังไม่เห็น เวลาอ่านจึงต้องไม่เดิน
  bool isCovered(WidgetTester tester) =>
      ModalRoute.isCurrentOf(tester.element(find.byType(SnackBar))) == false;

  Future<void> reopenAndDismissLeavesNothing(WidgetTester tester) async {
    for (var i = 0; i < 2; i++) {
      await tapText(tester, 'เปิดฟอร์ม');
      await tapText(tester, 'ปิดฟอร์ม');
      expect(find.byType(SnackBar), findsNothing);
    }
  }

  /// เรียกทันทีหลังแถบเริ่มให้เห็น ([settle] นับไปแล้วราวครึ่งวินาที)
  /// ต้องอยู่จนเกือบครบเวลาอ่าน แล้วหายเอง และไม่กลับมาอีก
  Future<void> expectReadThenGone(WidgetTester tester, String message) async {
    await tester.pump(const Duration(milliseconds: 3500));
    expect(find.text(message), findsOneWidget, reason: 'ยังอ่านไม่ครบเวลา');
    await tester.pump(const Duration(milliseconds: 1500));
    await settle(tester);
    expect(find.text(message), findsNothing);
    await reopenAndDismissLeavesNothing(tester);
  }

  group('ผลจบตอนมี modal อื่นเปิดทับ', () {
    testWidgets('เวลาไม่เดินใต้ sheet ปิดแล้วอ่านได้ครบ ครั้งเดียว', (
      tester,
    ) async {
      await startExportAndCloseSettings(tester);
      await tapText(tester, 'เปิดฟอร์ม');

      exportRepo.gate.complete('{}');
      await settle(tester);
      expect(isCovered(tester), isTrue);

      // เปิดค้างนานกว่าเวลาอ่านหลายเท่า ผลต้องยังรออยู่
      await tester.pump(const Duration(seconds: 30));
      expect(find.text(_exported), findsOneWidget);

      await tapText(tester, 'ปิดฟอร์ม');
      expect(isCovered(tester), isFalse);
      expect(tester.takeException(), isNull);
      await expectReadThenGone(tester, _exported);
    });

    testWidgets('dialog ซ้อน sheet ต้องพ้นทั้งสองชั้นก่อนเริ่มนับ', (
      tester,
    ) async {
      await startExportAndCloseSettings(tester);
      await tapText(tester, 'เปิดฟอร์ม');
      await tapText(tester, 'เปิดกล่อง');

      exportRepo.gate.completeError(Exception('เขียนไฟล์ไม่ได้'));
      await settle(tester);
      await tester.pump(const Duration(seconds: 30));
      expect(isCovered(tester), isTrue);

      await tapText(tester, 'ปิดกล่อง');
      await tester.pump(const Duration(seconds: 30));
      expect(isCovered(tester), isTrue);

      await tapText(tester, 'ปิดฟอร์ม');
      expect(isCovered(tester), isFalse);
      await expectReadThenGone(tester, _exportFailed);
    });

    testWidgets('เปิดตั้งค่าใหม่ทับระหว่างรอ แผงใหม่ไม่รับผลของงานเก่า', (
      tester,
    ) async {
      await startExportAndCloseSettings(tester);
      await tapText(tester, 'เปิดตั้งค่า');

      exportRepo.gate.complete('{}');
      await settle(tester);
      expect(find.byType(SheetStatusMessage), findsNothing);
      expect(isCovered(tester), isTrue);

      await tapText(tester, 'ปิดตั้งค่า');
      await expectReadThenGone(tester, _exported);
    });

    testWidgets('ผลสองงานเข้าคิว แสดงทีละอัน แต่ละอันได้เวลาอ่านครบ', (
      tester,
    ) async {
      await pumpApp(tester);
      await tapText(tester, 'เปิดตั้งค่า');
      await tester.tap(find.bySemanticsLabel('ส่งออกข้อมูล'));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('นำเข้าข้อมูล'));
      await tester.pump();
      await tapText(tester, 'ปิดตั้งค่า');
      await tapText(tester, 'เปิดฟอร์ม');

      exportRepo.gate.complete('{}');
      picker.gate.completeError(Exception('อ่านไฟล์ไม่ได้'));
      await settle(tester);
      await tester.pump(const Duration(seconds: 30));
      expect(find.byType(SnackBar), findsOneWidget);

      // ลำดับขึ้นกับว่างานไหนจบก่อน สิ่งที่ต้องแน่คือทีละอันและครบทั้งสอง
      final shown = <String>{};
      void record() {
        expect(find.byType(SnackBar), findsOneWidget);
        for (final message in [_exported, _importFailed]) {
          if (find.text(message).evaluate().isNotEmpty) shown.add(message);
        }
      }

      await tapText(tester, 'ปิดฟอร์ม');
      record();
      expect(shown, hasLength(1));

      await tester.pump(const Duration(milliseconds: 3500));
      record();
      expect(shown, hasLength(1), reason: 'อันแรกยังอ่านไม่ครบเวลา');

      await tester.pump(const Duration(milliseconds: 1500));
      await settle(tester);
      record();
      expect(shown, {_exported, _importFailed});

      await tester.pump(const Duration(seconds: 6));
      await settle(tester);
      expect(find.byType(SnackBar), findsNothing);
      await reopenAndDismissLeavesNothing(tester);
    });

    testWidgets('ยกเลิกการเลือกไฟล์ ไม่มีอะไรรอแจ้ง', (tester) async {
      await pumpApp(tester);
      await tapText(tester, 'เปิดตั้งค่า');
      await tester.tap(find.bySemanticsLabel('นำเข้าข้อมูล'));
      await tester.pump();
      await tapText(tester, 'ปิดตั้งค่า');
      await tapText(tester, 'เปิดฟอร์ม');

      picker.gate.complete(null);
      await settle(tester);
      expect(find.byType(SnackBar), findsNothing);
      await tapText(tester, 'ปิดฟอร์ม');

      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('แถบกำลังแสดงอยู่แล้วถูกทับ', () {
    Future<void> showResultThenSeeFor2s(WidgetTester tester) async {
      await startExportAndCloseSettings(tester);
      exportRepo.gate.complete('{}');
      await settle(tester);
      await tester.pump(const Duration(milliseconds: 1500));
      expect(find.text(_exported), findsOneWidget);
    }

    testWidgets('modal เปิดทับ เวลาหยุด ปิดแล้วนับต่อจากเดิม', (tester) async {
      await showResultThenSeeFor2s(tester);

      await tapText(tester, 'เปิดฟอร์ม');
      expect(isCovered(tester), isTrue);
      await tester.pump(const Duration(seconds: 60));
      expect(find.text(_exported), findsOneWidget);

      await tapText(tester, 'ปิดฟอร์ม');
      await tester.pump(const Duration(milliseconds: 1500));
      expect(
        find.text(_exported),
        findsOneWidget,
        reason: 'เห็นมาแล้วแค่ 4 วินาที',
      );

      await tester.pump(const Duration(milliseconds: 1500));
      await settle(tester);
      expect(find.text(_exported), findsNothing);
      await reopenAndDismissLeavesNothing(tester);
    });

    testWidgets('เปิดทับซ้ำหลายรอบ ยังเป็นแถบเดิมแถบเดียว', (tester) async {
      await showResultThenSeeFor2s(tester);

      for (var i = 0; i < 3; i++) {
        await tapText(tester, 'เปิดฟอร์ม');
        await tester.pump(const Duration(seconds: 20));
        await tapText(tester, 'ปิดฟอร์ม');
        expect(find.byType(SnackBar), findsOneWidget);
      }

      // รวมที่เห็นจริง 2 + 0.5 × 3 แล้วอีกนิดก็ครบ
      await tester.pump(const Duration(seconds: 2));
      await settle(tester);
      expect(find.byType(SnackBar), findsNothing);
      await reopenAndDismissLeavesNothing(tester);
    });

    testWidgets('แอปถูกพับลง เวลาหยุด กลับมานับต่อ', (tester) async {
      await showResultThenSeeFor2s(tester);
      addTearDown(
        () => tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        ),
      );

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 60));
      expect(find.text(_exported), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      // ทีละเฟรม pump ยาวครั้งเดียวไม่ทันเห็นแถบเลื่อนออก ถ้าเวลาหมดระหว่างพับ
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect(find.text(_exported), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
      expect(find.text(_exported), findsNothing);
    });

    testWidgets('ปัดทิ้งเองได้ แล้วไม่กลับมาอีก', (tester) async {
      await showResultThenSeeFor2s(tester);

      // จุดกึ่งกลางของ SnackBar ตกอยู่ในระยะขอบล่าง ต้องลากที่ตัวข้อความ
      await tester.drag(find.text(_exported), const Offset(0, 300));
      await tester.pump(const Duration(milliseconds: 400));
      await settle(tester);
      expect(find.byType(SnackBar), findsNothing);

      await tester.pump(const Duration(seconds: 6));
      expect(tester.takeException(), isNull);
      await reopenAndDismissLeavesNothing(tester);
    });

    testWidgets('ทิ้งแอปตอนแถบถูกทับ ตัวนับหยุดและไม่โยน error', (
      tester,
    ) async {
      await showResultThenSeeFor2s(tester);
      await tapText(tester, 'เปิดฟอร์ม');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 10));

      expect(tester.takeException(), isNull);
    });
  });

  group('จังหวะเปิดปิดแผงตั้งค่าเอง', () {
    testWidgets('แผงยังเปิดอยู่ ผลอยู่ในแถว ปิดแล้วไม่มีแถบลอยตาม', (
      tester,
    ) async {
      await pumpApp(tester);
      await tapText(tester, 'เปิดตั้งค่า');
      await tester.tap(find.bySemanticsLabel('ส่งออกข้อมูล'));
      await tester.pump();

      exportRepo.gate.complete('{}');
      await settle(tester);
      expect(find.text(_exported), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);

      await tapText(tester, 'ปิดตั้งค่า');
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('แผงถูกเปิดทับตอนงานจบ ผลรออยู่ในแถวตอนกลับมา', (tester) async {
      await pumpApp(tester);
      await tapText(tester, 'เปิดตั้งค่า');
      await tester.tap(find.bySemanticsLabel('ส่งออกข้อมูล'));
      await tester.pump();
      await tapText(tester, 'เปิดทับจากตั้งค่า');

      exportRepo.gate.complete('{}');
      await settle(tester);
      expect(find.byType(SnackBar), findsNothing);

      await tapText(tester, 'ปิดฟอร์ม');
      expect(find.text(_exported), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);

      await tapText(tester, 'ปิดตั้งค่า');
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('งานจบระหว่างอนิเมชันปิดแผง ผลไม่หาย', (tester) async {
      await pumpApp(tester);
      await tapText(tester, 'เปิดตั้งค่า');
      await tester.tap(find.bySemanticsLabel('ส่งออกข้อมูล'));
      await tester.pump();

      await tester.tap(find.text('ปิดตั้งค่า'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(ExportSettingsSection), findsOneWidget);

      exportRepo.gate.complete('{}');
      await settle(tester);

      expect(find.byType(ExportSettingsSection), findsNothing);
      expect(find.widgetWithText(SnackBar, _exported), findsOneWidget);
    });

    testWidgets('ปิดแผงแล้วไม่มี modal ทับ แจ้งทันที', (tester) async {
      await startExportAndCloseSettings(tester);

      exportRepo.gate.complete('{}');
      await settle(tester);

      await expectReadThenGone(tester, _exported);
    });
  });

  group('แอปถูกทิ้งระหว่างรอ', () {
    testWidgets('งานจบหลังทิ้งแอป ไม่โยน error', (tester) async {
      await startExportAndCloseSettings(tester);
      await tester.pumpWidget(const SizedBox.shrink());

      exportRepo.gate.complete('{}');
      await settle(tester);

      expect(tester.takeException(), isNull);
    });

    testWidgets('ทิ้งแอปตอนผลรออยู่ใต้ modal ไม่โยน error', (tester) async {
      await startExportAndCloseSettings(tester);
      await tapText(tester, 'เปิดฟอร์ม');
      exportRepo.gate.complete('{}');
      await settle(tester);

      await tester.pumpWidget(const SizedBox.shrink());
      await settle(tester);

      expect(tester.takeException(), isNull);
    });
  });
}
