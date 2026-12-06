import 'dart:async';

import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/features/export/domain/export_file_saver.dart';
import 'package:chronoshifts/features/export/domain/repositories/export_repository.dart';
import 'package:chronoshifts/features/export/presentation/cubit/export_cubit.dart';
import 'package:chronoshifts/features/export/presentation/widgets/export_settings_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeExportRepository implements ExportRepository {
  int calls = 0;
  Exception? error;
  String json = '{"format":"chronoshifts-export"}';

  @override
  Future<String> exportJson() async {
    calls++;
    if (error != null) throw error!;
    return json;
  }
}

class _GatedExportRepository implements ExportRepository {
  _GatedExportRepository(this._gate);

  final Completer<String> _gate;

  @override
  Future<String> exportJson() => _gate.future;
}

class _FakeExportFileSaver implements ExportFileSaver {
  int calls = 0;
  Exception? error;
  ExportSaveResult result = ExportSaveResult.saved;
  String? fileName;
  String? contents;

  @override
  Future<ExportSaveResult> saveJson({
    required String fileName,
    required String contents,
  }) async {
    calls++;
    this.fileName = fileName;
    this.contents = contents;
    if (error != null) throw error!;
    return result;
  }
}

Widget _host(ExportCubit cubit, {double textScale = 1}) => MaterialApp(
  theme: buildLightTheme(),
  home: MediaQuery(
    data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
    child: Scaffold(
      body: BlocProvider.value(
        value: cubit,
        child: const ExportSettingsSection(),
      ),
    ),
  ),
);

void main() {
  late _FakeExportRepository repository;
  late _FakeExportFileSaver saver;
  late ExportCubit cubit;

  setUp(() {
    repository = _FakeExportRepository();
    saver = _FakeExportFileSaver();
    cubit = ExportCubit(repository, saver);
  });

  tearDown(() => cubit.close());

  testWidgets('successful export saves JSON and announces completion', (
    tester,
  ) async {
    await tester.pumpWidget(_host(cubit));

    await tester.tap(find.bySemanticsLabel('ส่งออกข้อมูล'));
    await tester.pump();
    await tester.pump();

    expect(repository.calls, 1);
    expect(saver.calls, 1);
    expect(saver.fileName, 'chronoshifts-export.json');
    expect(saver.contents, repository.json);
    expect(find.text('ส่งออกข้อมูลแล้ว'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.liveRegion == true &&
            widget.child is Text &&
            (widget.child! as Text).data == 'ส่งออกข้อมูลแล้ว',
      ),
      findsOneWidget,
    );
  });

  testWidgets('cancelling save chooser leaves Settings unchanged', (
    tester,
  ) async {
    saver.result = ExportSaveResult.cancelled;
    await tester.pumpWidget(_host(cubit));

    await tester.tap(find.bySemanticsLabel('ส่งออกข้อมูล'));
    await tester.pump();
    await tester.pump();

    expect(repository.calls, 1);
    expect(saver.calls, 1);
    expect(find.text('ส่งออกข้อมูลแล้ว'), findsNothing);
    expect(find.textContaining('ส่งออกข้อมูลไม่สำเร็จ'), findsNothing);
    expect(find.bySemanticsLabel('ส่งออกข้อมูล'), findsOneWidget);
  });

  testWidgets('save failure is clear and export remains retryable', (
    tester,
  ) async {
    saver.error = Exception('disk full');
    await tester.pumpWidget(_host(cubit));

    await tester.tap(find.bySemanticsLabel('ส่งออกข้อมูล'));
    await tester.pump();
    await tester.pump();

    expect(find.text('ส่งออกข้อมูลไม่สำเร็จ กรุณาลองใหม่'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.liveRegion == true &&
            widget.child is Text &&
            (widget.child! as Text).data ==
                'ส่งออกข้อมูลไม่สำเร็จ กรุณาลองใหม่',
      ),
      findsOneWidget,
    );

    saver.error = null;
    await tester.tap(find.bySemanticsLabel('ส่งออกข้อมูล'));
    await tester.pump();
    await tester.pump();

    expect(saver.calls, 2);
    expect(find.text('ส่งออกข้อมูลแล้ว'), findsOneWidget);
  });

  testWidgets('export control fits a mobile viewport with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(372, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_host(cubit, textScale: 2));
    await tester.pump();

    expect(tester.takeException(), isNull);
    final control = find.bySemanticsLabel('ส่งออกข้อมูล');
    expect(control, findsOneWidget);
    final size = tester.getSize(control);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
  });

  test('ปิดแผงตั้งค่าระหว่างส่งออก ไม่โยน error ใส่แอป', () async {
    final gate = Completer<String>();
    final closing = ExportCubit(_GatedExportRepository(gate), saver);

    final running = closing.export();
    await closing.close();
    gate.complete('{}');

    await expectLater(running, completes);
    expect(saver.calls, 1, reason: 'ไฟล์ยังต้องถูกบันทึกจนจบ');
  });

  test('ปิดแผงตั้งค่าแล้วส่งออกล้มเหลว ก็ไม่โยน error ใส่แอป', () async {
    final gate = Completer<String>();
    final closing = ExportCubit(_GatedExportRepository(gate), saver);

    final running = closing.export();
    await closing.close();
    gate.completeError(Exception('เขียนไฟล์ไม่ได้'));

    await expectLater(running, completes);
  });

  group('ปิดหน้าตั้งค่าก่อนงานจบ ผลยังต้องถึงผู้ใช้', () {
    Future<void> runAndClose(
      WidgetTester tester,
      Completer<String> gate,
    ) async {
      final repo = _GatedExportRepository(gate);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildLightTheme(),
          home: Scaffold(
            body: Builder(
              // หน้าตั้งค่าเป็นหน้าเต็ม cubit เกิดและตายกับหน้านั้น
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BlocProvider(
                      create: (_) => ExportCubit(repo, saver),
                      child: Scaffold(
                        body: Builder(
                          builder: (page) => Column(
                            children: [
                              TextButton(
                                onPressed: () => Navigator.of(page).pop(),
                                child: const Text('กลับ'),
                              ),
                              const ExportSettingsSection(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                child: const Text('เปิด'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('เปิด'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('ส่งออกข้อมูล'));
      await tester.pump();
      await tester.tap(find.text('กลับ'));
      await tester.pumpAndSettle();
    }

    testWidgets('สำเร็จ', (tester) async {
      final gate = Completer<String>();
      await runAndClose(tester, gate);
      expect(find.byType(ExportSettingsSection), findsNothing);

      gate.complete('{}');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('ส่งออกข้อมูลแล้ว'), findsOneWidget);
    });

    testWidgets('ล้มเหลว', (tester) async {
      final gate = Completer<String>();
      await runAndClose(tester, gate);

      gate.completeError(Exception('เขียนไฟล์ไม่ได้'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('ส่งออกข้อมูลไม่สำเร็จ กรุณาลองใหม่'), findsOneWidget);
    });

    testWidgets('แผงยังเปิดอยู่ ผลขึ้นในแถว ไม่ซ้ำเป็นแถบลอย', (tester) async {
      await tester.pumpWidget(_host(cubit));
      await tester.tap(find.bySemanticsLabel('ส่งออกข้อมูล'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('ส่งออกข้อมูลแล้ว'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });
  });
}
