import 'package:flutter/material.dart';

import '../../../domain/fuzzy/fuzzy_models.dart';
import '../../../domain/fuzzy/tsukamoto_config.dart';
import '../../../shared/widgets/simulation_banner.dart';
import '../../../shared/widgets/status_badge.dart';

/// Read-only audit view of all Fuzzy Tsukamoto membership functions,
/// monotonic consequents, category thresholds, and the 27 IF–THEN rules.
class TsukamotoConfigScreen extends StatelessWidget {
  const TsukamotoConfigScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cfg = TsukamotoConfig.simulationDraft;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Parameter & Aturan Tsukamoto'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (cfg.isSimulationMode) ...[
            SimulationBanner(configVersion: cfg.configVersion),
            const SizedBox(height: 12),
          ],
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Status Validasi Konfigurasi',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text('Versi: ${cfg.configVersion}'),
                  const SizedBox(height: 4),
                  Text(
                    cfg.validationNote,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          _VariableCard(sets: cfg.gpaSets),
          const SizedBox(height: 10),
          _VariableCard(sets: cfg.attendanceSets),
          const SizedBox(height: 10),
          _VariableCard(sets: cfg.selfEfficacySets),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Konsekuen Monoton & Batas Kategori (0–100)',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '• Prioritas Rendah: ${cfg.lowPriorityConsequent.describe()}',
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '• Prioritas Tinggi: ${cfg.highPriorityConsequent.describe()}',
                  ),
                  const Divider(height: 18),
                  if (cfg.outputThresholds != null) ...[
                    Text(
                      'Pemetaan Z* ke Kategori (Simulasi):',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '• Rendah: Z* ≤ ${cfg.outputThresholds!.lowMaxInclusive.toStringAsFixed(1)}\n'
                      '• Sedang: ${cfg.outputThresholds!.lowMaxInclusive.toStringAsFixed(1)} < Z* ≤ ${cfg.outputThresholds!.mediumMaxInclusive.toStringAsFixed(1)}\n'
                      '• Tinggi: Z* > ${cfg.outputThresholds!.mediumMaxInclusive.toStringAsFixed(1)}',
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Basis Aturan (${cfg.rules.length} Aturan IF–THEN)',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...cfg.rules.map(
                    (r) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 34,
                            child: Text(
                              '#${r.ruleNumber}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  r.expression,
                                  style: const TextStyle(fontSize: 13),
                                ),
                                if (r.rationale != null)
                                  Text(
                                    r.rationale!,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusBadge(
                            label: r.consequent == OutputConsequent.highPriority
                                ? 'Tinggi'
                                : 'Rendah',
                            color: r.consequent == OutputConsequent.highPriority
                                ? const Color(0xFFDC2626)
                                : const Color(0xFF15803D),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VariableCard extends StatelessWidget {
  const _VariableCard({required this.sets});

  final VariableFuzzySets sets;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${sets.variableName} (${sets.domainLabel})',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text('• Rendah: ${sets.low.describe()}'),
            const SizedBox(height: 4),
            Text('• Sedang: ${sets.medium.describe()}'),
            const SizedBox(height: 4),
            Text('• Tinggi: ${sets.high.describe()}'),
          ],
        ),
      ),
    );
  }
}
