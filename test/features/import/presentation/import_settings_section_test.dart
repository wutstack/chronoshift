import 'dart:async';

import 'package:chronoshifts/core/theme/app_theme.dart';
import 'package:chronoshifts/features/import/domain/import_file_picker.dart';
import 'package:chronoshifts/features/import/domain/repositories/import_repository.dart';
import 'package:chronoshifts/features/import/presentation/cubit/import_cubit.dart';
import 'package:chronoshifts/features/import/presentation/widgets/import_settings_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeImportRepository implements ImportRepository {
  int calls = 0;
  Exception? error;
  ImportResult result = const ImportResult(added: 2, updated: 3, skipped: 4);

  @override
  Future<ImportResult> importJson(String json) async {
    calls++;
    if (error != null) throw error!;
    return result;
  }
}

class _GatedImportFilePicker implements ImportFilePicker {
  _GatedImportFilePicker(this._gate);

  final Completer<String?> _gate;

  @override
  Future<String?> pickJson() => _gate.future;
}

class _FakeImportFilePicker implements ImportFilePicker {
  int calls = 0;
  Exception? error;
  String? contents = '{"format":"chronoshifts-export"}';

  @override
  Future<String?> pickJson() async {
    calls++;
    if (error != null) throw error!;
    return contents;
  }
}

Widget _host(ImportCubit cubit, {double textScale = 1}) => MaterialApp(
  theme: buildLightTheme(),
  home: MediaQuery(
    data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
    child: Scaffold(
      body: BlocProvider.value(
        value: cubit,
        child: const ImportSettingsSection(),
      ),
    ),
  ),
);

void main() {
  late _FakeImportRepository repository;
  late _FakeImportFilePicker picker;
  late ImportCubit cubit;

  setUp(() {
    repository = _FakeImportRepository();
    picker = _FakeImportFilePicker();
    cubit = ImportCubit(repository, picker);
  });

  tearDown(() => cubit.close());

  testWidgets('successful import announces added updated and skipped counts', (
    tester,
  ) async {
    await tester.pumpWidget(_host(cubit));

    await tester.tap(find.bySemanticsLabel('นำเข้าข้อมูล'));
    await tester.pump();
    await tester.pump();

    expect(picker.calls, 1);
    expect(repository.calls, 1);
    expect(
      find.text('นำเข้าข้อมูลแล้ว: เพิ่ม 2 · แก้ไข 3 · ข้าม 4'),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.liveRegion == true &&
            widget.child is Text &&
            (widget.child! as Text).data ==
                'นำเข้าข้อมูลแล้ว: เพิ่ม 2 · แก้ไข 3 · ข้าม 4',
      ),
      findsOneWidget,
    );
  });

  testWidgets('cancelling file chooser leaves Settings unchanged', (
    tester,
  ) async {
    picker.contents = null;
    await tester.pumpWidget(_host(cubit));

    await tester.tap(find.bySemanticsLabel('นำเข้าข้อมูล'));
    await tester.pump();
    await tester.pump();

    expect(picker.calls, 1);
    expect(repository.calls, 0);
    expect(find.textContaining('นำเข้าข้อมูลแล้ว'), findsNothing);
    expect(find.textContaining('นำเข้าข้อมูลไม่สำเร็จ'), findsNothing);
    expect(find.bySemanticsLabel('นำเข้าข้อมูล'), findsOneWidget);
  });

  testWidgets('cancelling after success preserves the previous result', (
    tester,
  ) async {
    await tester.pumpWidget(_host(cubit));

    await tester.tap(find.bySemanticsLabel('นำเข้าข้อมูล'));
    await tester.pump();
    await tester.pump();
    expect(
      find.text('นำเข้าข้อมูลแล้ว: เพิ่ม 2 · แก้ไข 3 · ข้าม 4'),
      findsOneWidget,
    );

    picker.contents = null;
    await tester.tap(find.bySemanticsLabel('นำเข้าข้อมูล'));
    await tester.pump();
    await tester.pump();

    expect(picker.calls, 2);
    expect(repository.calls, 1);
    expect(
      find.text('นำเข้าข้อมูลแล้ว: เพิ่ม 2 · แก้ไข 3 · ข้าม 4'),
      findsOneWidget,
    );
  });

  testWidgets('invalid import is clear and remains retryable', (tester) async {
    repository.error = const FormatException('bad file');
    await tester.pumpWidget(_host(cubit));

    await tester.tap(find.bySemanticsLabel('นำเข้าข้อมูล'));
    await tester.pump();
    await tester.pump();

    expect(
      find.text('นำเข้าข้อมูลไม่สำเร็จ ไฟล์ไม่ถูกต้องหรือไม่รองรับ'),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.liveRegion == true &&
            widget.child is Text &&
            (widget.child! as Text).data ==
                'นำเข้าข้อมูลไม่สำเร็จ ไฟล์ไม่ถูกต้องหรือไม่รองรับ',
      ),
      findsOneWidget,
    );

    repository.error = null;
    await tester.tap(find.bySemanticsLabel('นำเข้าข้อมูล'));
    await tester.pump();
    await tester.pump();

    expect(repository.calls, 2);
    expect(find.textContaining('นำเข้าข้อมูลแล้ว'), findsOneWidget);
  });

  testWidgets('import control fits a mobile viewport with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(372, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_host(cubit, textScale: 2));
    await tester.pump();

    expect(tester.takeException(), isNull);
    final control = find.bySemanticsLabel('นำเข้าข้อมูล');
    expect(control, findsOneWidget);
    final size = tester.getSize(control);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
  });

  test('ปิดแผงตั้งค่าระหว่างนำเข้า ไม่โยน error ใส่แอป', () async {
    final gate = Completer<String?>();
    final closing = ImportCubit(repository, _GatedImportFilePicker(gate));

    final running = closing.import();
    await closing.close();
    gate.complete('{}');

    await expectLater(running, completes);
  });

  test('ปิดแผงตั้งค่าแล้วนำเข้าล้มเหลว ก็ไม่โยน error ใส่แอป', () async {
    final gate = Completer<String?>();
    final closing = ImportCubit(repository, _GatedImportFilePicker(gate));

    final running = closing.import();
    await closing.close();
    gate.completeError(Exception('อ่านไฟล์ไม่ได้'));

    await expectLater(running, completes);
  });

  group('ปิดหน้าตั้งค่าก่อนงานจบ ผลยังต้องถึงผู้ใช้', () {
    Future<void> runAndClose(
      WidgetTester tester,
      Completer<String?> gate,
    ) async {
      final picker = _GatedImportFilePicker(gate);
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
                      create: (_) => ImportCubit(repository, picker),
                      child: Scaffold(
                        body: Builder(
                          builder: (page) => Column(
                            children: [
                              TextButton(
                                onPressed: () => Navigator.of(page).pop(),
                                child: const Text('กลับ'),
                              ),
                              const ImportSettingsSection(),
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
      await tester.tap(find.bySemanticsLabel('นำเข้าข้อมูล'));
      await tester.pump();
      await tester.tap(find.text('กลับ'));
      await tester.pumpAndSettle();
    }

    testWidgets('ล้มเหลว', (tester) async {
      final gate = Completer<String?>();
      await runAndClose(tester, gate);

      gate.completeError(Exception('อ่านไฟล์ไม่ได้'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.text('นำเข้าข้อมูลไม่สำเร็จ ไฟล์ไม่ถูกต้องหรือไม่รองรับ'),
        findsOneWidget,
      );
    });

    testWidgets('สำเร็จ', (tester) async {
      final gate = Completer<String?>();
      await runAndClose(tester, gate);
      expect(find.byType(ImportSettingsSection), findsNothing);

      gate.complete('{}');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining('นำเข้าข้อมูลแล้ว'), findsOneWidget);
    });

    testWidgets('ยกเลิกการเลือกไฟล์ ไม่มีอะไรให้แจ้ง', (tester) async {
      final gate = Completer<String?>();
      await runAndClose(tester, gate);

      gate.complete(null);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(SnackBar), findsNothing);
    });
  });
}
