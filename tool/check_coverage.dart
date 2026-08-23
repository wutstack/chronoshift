// ตรวจว่า line coverage ของโค้ดที่เขียนเองถึงเกณฑ์หรือยัง
//
// รันได้ทั้งในเครื่องและใน CI ด้วยคำสั่งเดียวกัน:
//   flutter test --coverage
//   dart run tool/check_coverage.dart
//
// เขียนเป็น Dart แทนสคริปต์ shell หรือ action สำเร็จรูป เพราะต้องรันบน Windows
// ของคนทำงานกับบน Linux ของ CI ให้ได้ผลเหมือนกัน และไม่ต้องพึ่ง lcov ที่ไม่ได้
// ติดตั้งมากับ runner
import 'dart:io';

/// เกณฑ์ที่ต้องผ่าน
const defaultMinCoverage = 80.0;

/// ไฟล์ที่ไม่นับ เพราะไม่ได้เขียนเอง หรือทดสอบไม่ได้จริง
const excludedPathParts = [
  '.g.dart',
  '.freezed.dart',
  '.drift.dart',
  '/generated/',
  '/main.dart',
];

void main(List<String> args) {
  final minCoverage = _minCoverageFrom(args);
  final report = File('coverage/lcov.info');

  if (!report.existsSync()) {
    stderr.writeln(
      'ไม่พบ coverage/lcov.info — รัน flutter test --coverage ก่อน',
    );
    exit(1);
  }

  final missedByFile = <String, int>{};
  final totalByFile = <String, int>{};
  var current = '';
  var skipping = false;

  for (final line in report.readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      current = line.substring(3).replaceAll(r'\', '/');
      skipping =
          excludedPathParts.any(current.endsWith) ||
          excludedPathParts.any(current.contains);
    } else if (line.startsWith('DA:') && !skipping) {
      final parts = line.substring(3).split(',');
      final timesRun = int.tryParse(parts.last) ?? 0;
      totalByFile[current] = (totalByFile[current] ?? 0) + 1;
      if (timesRun == 0) {
        missedByFile[current] = (missedByFile[current] ?? 0) + 1;
      }
    }
  }

  final total = totalByFile.values.fold(0, (a, b) => a + b);
  if (total == 0) {
    stderr.writeln('ไม่มีบรรทัดให้วัดเลย — รายงาน coverage ผิดปกติ');
    exit(1);
  }

  final missed = missedByFile.values.fold(0, (a, b) => a + b);
  final percent = (total - missed) * 100 / total;

  if (missedByFile.isNotEmpty) {
    stdout.writeln('ไฟล์ที่ยังไม่ครอบคลุมทั้งหมด:');
    final worst = missedByFile.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    for (final entry in worst.take(10)) {
      final name = entry.key.replaceFirst(RegExp('^.*/lib/'), 'lib/');
      stdout.writeln('  ขาด ${entry.value} บรรทัด — $name');
    }
  }

  final rounded = percent.toStringAsFixed(1);
  if (percent + 0.05 < minCoverage) {
    stderr.writeln(
      'coverage $rounded% ต่ำกว่าเกณฑ์ $minCoverage% '
      '(ขาด $missed จาก $total บรรทัด)',
    );
    exit(1);
  }

  stdout.writeln(
    'coverage $rounded% ผ่านเกณฑ์ $minCoverage% '
    '($total บรรทัดที่นับ, ขาด $missed)',
  );
}

double _minCoverageFrom(List<String> args) {
  for (final arg in args) {
    if (arg.startsWith('--min=')) {
      final value = double.tryParse(arg.substring(6));
      if (value != null) return value;
    }
  }
  return defaultMinCoverage;
}
