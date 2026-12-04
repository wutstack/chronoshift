import 'package:chronoshifts/core/widgets/text_width.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// รูปเดียวกับการขยายตัวอักษรของ Android 14 ขึ้นไป: ตัวเล็กขยายเต็มอัตรา
/// ตัวใหญ่ขยายแค่เล็กน้อย
class NonlinearScaler extends TextScaler {
  const NonlinearScaler();

  @override
  double scale(double fontSize) =>
      fontSize <= 20 ? fontSize * 1.3 : fontSize + 6;

  @override
  double get textScaleFactor => 1.3;
}

class _Probe extends StatelessWidget {
  const _Probe({required this.onBuild});

  final void Function(BuildContext) onBuild;

  @override
  Widget build(BuildContext context) {
    onBuild(context);
    return const SizedBox.shrink();
  }
}

void main() {
  test('ตัวอักษรขยายแบบเส้นตรง อัตราเท่ากับ textScaleFactor', () {
    expect(textScaleOf(const TextScaler.linear(1.3)), closeTo(1.3, 1e-9));
    expect(textScaleOf(TextScaler.noScaling), 1);
  });

  test('ตัวอักษรขยายแบบไม่เป็นเส้นตรง ใช้อัตราของข้อความขนาดเนื้อหา', () {
    const scaler = NonlinearScaler();

    // scale(390) อ่าน 390 เป็นขนาดตัวอักษร จึงขยายแค่ 6 — เกณฑ์ที่สร้างจากมัน
    // ไม่เคยถูกข้ามทั้งที่ข้อความบนจอขยาย 1.3 เท่า
    expect(scaler.scale(390), 396);
    expect(textScaleOf(scaler) * 390, closeTo(507, 1e-9));
  });

  testWidgets('scaledLength อ่านอัตราจาก MediaQuery ของจอ', (tester) async {
    late double linear;
    late double nonlinear;
    await tester.pumpWidget(
      Column(
        children: [
          MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: _Probe(onBuild: (c) => linear = scaledLength(c, 320)),
          ),
          MediaQuery(
            data: const MediaQueryData(textScaler: NonlinearScaler()),
            child: _Probe(onBuild: (c) => nonlinear = scaledLength(c, 320)),
          ),
        ],
      ),
    );

    // แบบเส้นตรงได้ค่าเท่ากับ scale() เดิม — จอที่เคยผ่านยังผ่านเหมือนเดิม
    expect(linear, closeTo(const TextScaler.linear(1.3).scale(320), 1e-9));
    expect(nonlinear, closeTo(416, 1e-9));
  });
}
