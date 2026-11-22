import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/oiml.dart';
import '../widgets/kpi_card.dart';
import '../widgets/criterion_tile.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _qnController = TextEditingController(text: '500');
  final _measureController = TextEditingController();

  double _qn = 500;
  double? _tne;
  OimlStats? _stats;
  String? _parseError;

  @override
  void initState() {
    super.initState();
    _updateTne();
  }

  void _updateTne() {
    final qn = double.tryParse(_qnController.text.replaceAll(',', '.'));
    setState(() {
      _qn = qn ?? _qn;
      _tne = qn != null ? getTne(qn) : null;
      _stats = null;
    });
  }

  void _calculate() {
    if (_tne == null) return;
    final values = parseMeasurements(_measureController.text);
    setState(() {
      if (values == null || values.isEmpty) {
        _parseError = 'Format invalide. Utilisez des nombres séparés par virgule ou saut de ligne.';
        _stats = null;
      } else {
        _parseError = null;
        _stats = computeStats(values, _qn, _tne!);
      }
    });
  }

  String _fmt(double v, {int decimals = 3}) =>
      v.toStringAsFixed(v.abs() < 1000 ? decimals : 1);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            title: const Text('Contrôle OIML R†87'),
            backgroundColor: theme.colorScheme.surface,
            foregroundColor: theme.colorScheme.onSurface,
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _buildParametersCard(theme),
                const SizedBox(height: 16),
                _buildMeasurementsCard(theme),
                if (_stats != null) ...[
                  const SizedBox(height: 16),
                  _buildStatsCard(theme),
                  const SizedBox(height: 16),
                  _buildComplianceCard(theme),
                  const SizedBox(height: 16),
                  _buildHistogramCard(theme),
                  if (_stats!.nbT1 > 0) ...[
                    const SizedBox(height: 16),
                    _buildDefectivesCard(theme),
                  ],
                ],
                const SizedBox(height: 32),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildParametersCard(ThemeData theme) {
    return _Card(
      title: 'Paramètres',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _qnController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Quantité nominale Qn',
              suffixText: 'g',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => _updateTne(),
          ),
          const SizedBox(height: 12),
          if (_tne != null) ...[
            _InfoRow(
              icon: Icons.straighten,
              color: Colors.blue,
              text: 'EMT (TNE) = ${_fmt(_tne!)} g',
            ),
            const SizedBox(height: 6),
            _InfoRow(
              icon: Icons.warning_amber,
              color: Colors.orange,
              text: 'Seuil T1 = ${_fmt(_qn - _tne!)} g  (Qn − TNE)',
            ),
            const SizedBox(height: 6),
            _InfoRow(
              icon: Icons.dangerous,
              color: Colors.red,
              text: 'Seuil T2 = ${_fmt(_qn - 2 * _tne!)} g  (Qn − 2×TNE)',
            ),
          ] else
            const Text('Qn hors domaine OIML R 87 (5 g – 50 000 g)',
                style: TextStyle(color: Colors.red)),
          const SizedBox(height: 12),
          _OimlTable(),
        ],
      ),
    );
  }

  Widget _buildMeasurementsCard(ThemeData theme) {
    return _Card(
      title: 'Saisie des mesures',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _measureController,
            keyboardType: TextInputType.multiline,
            maxLines: 6,
            decoration: const InputDecoration(
              labelText: 'Mesures (g)',
              hintText: '498.5, 501.2, 499.8\n502.1, 497.3...',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          if (_parseError != null) ...[
            const SizedBox(height: 8),
            Text(_parseError!,
                style: const TextStyle(color: Colors.red, fontSize: 13)),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _tne != null ? _calculate : null,
              icon: const Icon(Icons.calculate),
              label: const Text('Calculer'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsCard(ThemeData theme) {
    final s = _stats!;
    final cpkStr = s.cpk.isInfinite ? '∞' : _fmt(s.cpk);
    return _Card(
      title: 'Résultats statistiques',
      child: GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        childAspectRatio: 2.6,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        children: [
          KpiCard(label: 'Nombre n', value: '${s.n}'),
          KpiCard(label: 'Moyenne x̄', value: _fmt(s.mean), unit: 'g'),
          KpiCard(label: 'Écart-type s', value: _fmt(s.std), unit: 'g'),
          KpiCard(
            label: 'Cpk',
            value: cpkStr,
            valueColor: s.cpk >= 1.33
                ? Colors.green.shade700
                : s.cpk >= 1.0
                    ? Colors.orange.shade700
                    : Colors.red.shade700,
          ),
          KpiCard(label: 'Minimum', value: _fmt(s.min), unit: 'g'),
          KpiCard(label: 'Maximum', value: _fmt(s.max), unit: 'g'),
          KpiCard(label: 'Médiane', value: _fmt(s.median), unit: 'g'),
          KpiCard(
              label: 'Étendue',
              value: _fmt(s.max - s.min),
              unit: 'g'),
        ],
      ),
    );
  }

  Widget _buildComplianceCard(ThemeData theme) {
    final s = _stats!;
    return _Card(
      title: 'Conformité OIML R 87',
      child: Column(
        children: [
          CriterionTile(
            title: 'Critère 1 — Moyenne',
            detail:
                'x̄ = ${_fmt(s.mean)} g  ${s.crit1Ok ? '≥' : '<'}  Qn = ${_fmt(_qn)} g',
            ok: s.crit1Ok,
          ),
          const SizedBox(height: 8),
          CriterionTile(
            title: 'Critère 2 — Défectueux (T1)',
            detail:
                '${s.nbT1} unité(s) < ${_fmt(s.t1)} g  →  ${s.pctT1.toStringAsFixed(1)} %  (≤ 2,0 % requis)',
            ok: s.crit2Ok,
          ),
          const SizedBox(height: 8),
          CriterionTile(
            title: 'Critère 3 — Doublement défectueux (T2)',
            detail:
                '${s.nbT2} unité(s) < ${_fmt(s.t2)} g  (0 toléré)',
            ok: s.crit3Ok,
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: (s.conformant ? Colors.green : Colors.red)
                  .withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: (s.conformant ? Colors.green : Colors.red)
                    .withOpacity(0.5),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  s.conformant
                      ? Icons.verified_outlined
                      : Icons.gpp_bad_outlined,
                  color: s.conformant
                      ? Colors.green.shade700
                      : Colors.red.shade700,
                  size: 24,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    s.conformant
                        ? 'LOT CONFORME — les 3 critères OIML R 87 sont satisfaits.'
                        : 'LOT NON CONFORME — au moins un critère n\'est pas satisfait.',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: s.conformant
                          ? Colors.green.shade800
                          : Colors.red.shade800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistogramCard(ThemeData theme) {
    final s = _stats!;
    final values = s.measurements;
    if (values.isEmpty) return const SizedBox();

    final minV = s.min;
    final maxV = s.max;
    final range = maxV - minV;
    final binCount = values.length <= 20 ? 5 : (values.length <= 50 ? 8 : 10);
    final binWidth = range == 0 ? 1.0 : range / binCount;

    final bins = List<int>.filled(binCount, 0);
    for (final v in values) {
      int idx = ((v - minV) / binWidth).floor();
      if (idx >= binCount) idx = binCount - 1;
      bins[idx]++;
    }

    final bars = List.generate(binCount, (i) {
      final x = minV + i * binWidth + binWidth / 2;
      final inDefT2 = x < s.t2;
      final inDefT1 = x < s.t1 && !inDefT2;
      return BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(
            toY: bins[i].toDouble(),
            color: inDefT2
                ? Colors.red.shade400
                : inDefT1
                    ? Colors.orange.shade400
                    : Colors.blue.shade400,
            width: 18,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ],
      );
    });

    return _Card(
      title: 'Distribution des mesures',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                barGroups: bars,
                borderData: FlBorderData(show: false),
                gridData: const FlGridData(show: true),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, _) {
                        final x = minV + v.toInt() * binWidth;
                        return Text(
                          _fmt(x, decimals: 1),
                          style: const TextStyle(fontSize: 9),
                        );
                      },
                      reservedSize: 22,
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (v, _) => Text(
                        v.toInt().toString(),
                        style: const TextStyle(fontSize: 10),
                      ),
                    ),
                  ),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            children: [
              _Legend(color: Colors.blue.shade400, label: 'Conforme'),
              _Legend(color: Colors.orange.shade400, label: 'Défectueux (T1)'),
              _Legend(color: Colors.red.shade400, label: 'Doublement déf. (T2)'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDefectivesCard(ThemeData theme) {
    final s = _stats!;
    final bad =
        s.measurements.asMap().entries.where((e) => e.value < s.t1).toList();
    return _Card(
      title: 'Unités hors tolérance T1',
      child: Column(
        children: [
          Table(
            columnWidths: const {
              0: IntrinsicColumnWidth(),
              1: FlexColumnWidth(),
              2: FlexColumnWidth(),
              3: IntrinsicColumnWidth(),
            },
            children: [
              TableRow(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                ),
                children: const [
                  _TH(text: 'N°'),
                  _TH(text: 'Masse (g)'),
                  _TH(text: 'Écart / Qn (g)'),
                  _TH(text: 'T2 dépassé'),
                ],
              ),
              for (final e in bad)
                TableRow(
                  children: [
                    _TD(text: '${e.key + 1}'),
                    _TD(text: _fmt(e.value)),
                    _TD(
                        text: _fmt(e.value - _qn),
                        color: Colors.red.shade700),
                    _TD(
                        text: e.value < s.t2 ? 'Oui ❌' : 'Non',
                        color: e.value < s.t2 ? Colors.red : null),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

class _Card extends StatelessWidget {
  final String title;
  final Widget child;

  const _Card({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              )),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;

  const _InfoRow({required this.icon, required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 16),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text,
              style: TextStyle(
                  fontSize: 13,
                  color: Theme.of(context).colorScheme.onSurface)),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;

  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
            width: 12,
            height: 12,
            decoration:
                BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 4),
        Text(label,
            style: const TextStyle(fontSize: 11)),
      ],
    );
  }
}

class _OimlTable extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ExpansionTile(
      title: const Text('Tableau OIML R 87 — EMT',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
      tilePadding: EdgeInsets.zero,
      children: [
        Table(
          columnWidths: const {
            0: FlexColumnWidth(2),
            1: FlexColumnWidth(1),
          },
          children: [
            TableRow(
              decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest),
              children: const [
                _TH(text: 'Qn (g)'),
                _TH(text: 'EMT'),
              ],
            ),
            for (final row in kOimlTable)
              TableRow(children: [
                _TD(
                    text:
                        '${row.qnMin.toStringAsFixed(0)} – ${row.qnMax.toStringAsFixed(0)}'),
                _TD(text: row.label),
              ]),
          ],
        ),
      ],
    );
  }
}

class _TH extends StatelessWidget {
  final String text;

  const _TH({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Text(text,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
    );
  }
}

class _TD extends StatelessWidget {
  final String text;
  final Color? color;

  const _TD({required this.text, this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      child: Text(text,
          style: TextStyle(fontSize: 12, color: color)),
    );
  }
}
