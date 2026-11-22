import 'dart:math';

class OimlRow {
  final double qnMin;
  final double qnMax;
  final double? tnePct;
  final double? tneG;
  final String label;

  const OimlRow({
    required this.qnMin,
    required this.qnMax,
    this.tnePct,
    this.tneG,
    required this.label,
  });
}

const List<OimlRow> kOimlTable = [
  OimlRow(qnMin: 5,     qnMax: 50,    tnePct: 9.0,  tneG: null,  label: '9 % de Qn'),
  OimlRow(qnMin: 50,    qnMax: 100,   tnePct: null, tneG: 4.5,   label: '4,5 g'),
  OimlRow(qnMin: 100,   qnMax: 200,   tnePct: 4.5,  tneG: null,  label: '4,5 % de Qn'),
  OimlRow(qnMin: 200,   qnMax: 300,   tnePct: null, tneG: 9.0,   label: '9 g'),
  OimlRow(qnMin: 300,   qnMax: 500,   tnePct: 3.0,  tneG: null,  label: '3 % de Qn'),
  OimlRow(qnMin: 500,   qnMax: 1000,  tnePct: null, tneG: 15.0,  label: '15 g'),
  OimlRow(qnMin: 1000,  qnMax: 10000, tnePct: 1.5,  tneG: null,  label: '1,5 % de Qn'),
  OimlRow(qnMin: 10000, qnMax: 15000, tnePct: null, tneG: 150.0, label: '150 g'),
  OimlRow(qnMin: 15000, qnMax: 50000, tnePct: 1.0,  tneG: null,  label: '1 % de Qn'),
];

double? getTne(double qn) {
  for (final row in kOimlTable) {
    if (qn >= row.qnMin && qn <= row.qnMax) {
      if (row.tneG != null) return row.tneG;
      return double.parse((row.tnePct! / 100.0 * qn).toStringAsFixed(4));
    }
  }
  return null;
}

class OimlStats {
  final int n;
  final double mean;
  final double std;
  final double min;
  final double max;
  final double median;
  final double t1;
  final double t2;
  final int nbT1;
  final double pctT1;
  final int nbT2;
  final bool crit1Ok;
  final bool crit2Ok;
  final bool crit3Ok;
  final bool conformant;
  final double cpk;
  final List<double> measurements;

  const OimlStats({
    required this.n,
    required this.mean,
    required this.std,
    required this.min,
    required this.max,
    required this.median,
    required this.t1,
    required this.t2,
    required this.nbT1,
    required this.pctT1,
    required this.nbT2,
    required this.crit1Ok,
    required this.crit2Ok,
    required this.crit3Ok,
    required this.conformant,
    required this.cpk,
    required this.measurements,
  });
}

OimlStats computeStats(List<double> values, double qn, double tne) {
  final n = values.length;
  final sorted = List<double>.from(values)..sort();

  final mean = values.reduce((a, b) => a + b) / n;

  double std = 0;
  if (n > 1) {
    final sumSq = values.fold<double>(0, (s, v) => s + pow(v - mean, 2));
    std = sqrt(sumSq / (n - 1));
  }

  final min = sorted.first;
  final max = sorted.last;
  final median = n % 2 == 0
      ? (sorted[n ~/ 2 - 1] + sorted[n ~/ 2]) / 2
      : sorted[n ~/ 2].toDouble();

  final t1 = qn - tne;
  final t2 = qn - 2 * tne;

  final defT1 = values.where((v) => v < t1).length;
  final defT2 = values.where((v) => v < t2).length;
  final pctT1 = defT1 / n * 100;

  final crit1 = mean >= qn;
  final crit2 = pctT1 <= 2.0;
  final crit3 = defT2 == 0;

  final cpk = std > 0 ? (mean - t1) / (3 * std) : double.infinity;

  return OimlStats(
    n: n,
    mean: mean,
    std: std,
    min: min,
    max: max,
    median: median,
    t1: t1,
    t2: t2,
    nbT1: defT1,
    pctT1: pctT1,
    nbT2: defT2,
    crit1Ok: crit1,
    crit2Ok: crit2,
    crit3Ok: crit3,
    conformant: crit1 && crit2 && crit3,
    cpk: cpk,
    measurements: values,
  );
}

List<double>? parseMeasurements(String text) {
  final parts = text
      .trim()
      .split(RegExp(r'[,;\s\n]+'))
      .where((s) => s.isNotEmpty)
      .toList();
  try {
    return parts
        .map((s) => double.parse(s.replaceAll(',', '.')))
        .toList();
  } catch (_) {
    return null;
  }
}
