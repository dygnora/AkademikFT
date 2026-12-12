import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../../../domain/fuzzy/fuzzy_models.dart';
import '../../../models/respondent_analysis_candidate.dart';
import '../../../shared/widgets/status_badge.dart';

/// Dedicated technical audit page presenting the full Fuzzy Tsukamoto calculation
/// in 7 clearly separated sections for academic evaluation and research transparency.
class TsukamotoAuditScreen extends StatelessWidget {
  const TsukamotoAuditScreen({
    super.key,
    required this.candidate,
    required this.result,
  });

  final RespondentAnalysisCandidate candidate;
  final TsukamotoResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = result.activeRules;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Audit Perhitungan Tsukamoto'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // 1. Data Input
              _AuditSectionCard(
                stepNumber: '1',
                title: 'Data Input',
                subtitle:
                    'Nilai numerik tervalidasi untuk ${candidate.fullName} (NIM ${candidate.nim}) • Versi model ${result.configVersion}',
                child: Column(
                  children: [
                    _KeyValRow(
                      label: 'IPK (domain 0.00–4.00)',
                      value: AppFormatters.formatGpa(result.input.gpa),
                    ),
                    _KeyValRow(
                      label:
                          'Kehadiran (domain 0–100%, ${candidate.completedSemesters}/4 semester)',
                      value: AppFormatters.formatAttendance(
                        result.input.attendance,
                      ),
                    ),
                    _KeyValRow(
                      label: 'Academic Self-Efficacy (domain 1.00–4.00)',
                      value: AppFormatters.formatSelfEfficacy(
                        result.input.selfEfficacy,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 2. Fuzzifikasi
              _AuditSectionCard(
                stepNumber: '2',
                title: 'Fuzzifikasi',
                subtitle:
                    'Mengonversi nilai input crisp ke dalam himpunan fuzzy (Rendah, Sedang, Tinggi) menggunakan fungsi keanggotaan linear bahu kiri, segitiga, dan bahu kanan.',
                child: Text(
                  'Setiap variabel dipetakan pada rentang derajat keanggotaan μ ∈ [0, 1]. '
                  'Nilai yang berada pada area persimpangan (overlap 10%) dapat memiliki nilai keanggotaan pada dua himpunan sekaligus.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // 3. Nilai Keanggotaan
              _AuditSectionCard(
                stepNumber: '3',
                title: 'Nilai Keanggotaan (μ)',
                subtitle:
                    'Derajat keanggotaan masing-masing variabel terhadap ketiga himpunan fuzzy.',
                child: Column(
                  children: [
                    _MembershipBlock(
                      title: 'IPK (${AppFormatters.formatGpa(result.input.gpa)})',
                      membership: result.gpaMembership,
                    ),
                    const Divider(height: 20),
                    _MembershipBlock(
                      title:
                          'Kehadiran (${AppFormatters.formatAttendance(result.input.attendance)})',
                      membership: result.attendanceMembership,
                    ),
                    const Divider(height: 20),
                    _MembershipBlock(
                      title:
                          'Self-Efficacy (${AppFormatters.formatSelfEfficacy(result.input.selfEfficacy)})',
                      membership: result.selfEfficacyMembership,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 4. Evaluasi Aturan
              _AuditSectionCard(
                stepNumber: '4',
                title:
                    'Evaluasi Aturan (${active.length} Aktif dari ${result.ruleEvaluations.length} Aturan)',
                subtitle:
                    'Hanya aturan dengan semua antiseden bernilai μ > 0 yang aktif memengaruhi hasil akhir.',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ...active.map(
                      (r) => Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: theme.colorScheme.primary
                                .withValues(alpha: 0.20),
                          ),
                        ),
                        child: Text(
                          'Aturan #${r.rule.ruleNumber}: ${r.rule.expression}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: Text(
                        'Lihat Seluruh ${result.ruleEvaluations.length} Aturan',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      children: result.ruleEvaluations
                          .map(
                            (r) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width: 32,
                                    child: Text(
                                      '#${r.rule.ruleNumber}',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      r.rule.expression,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    r.isActive
                                        ? 'α=${r.alphaPredicate.toStringAsFixed(2)}'
                                        : 'α=0',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontWeight: r.isActive
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                      color: r.isActive
                                          ? theme.colorScheme.primary
                                          : theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 5. Alpha-Predikat dan Nilai z_i
              _AuditSectionCard(
                stepNumber: '5',
                title: 'Alpha-Predikat (αᵢ) & Nilai Crisp (zᵢ)',
                subtitle:
                    'Operator AND menggunakan fungsi min(μ₁, μ₂, μ₃), lalu αᵢ diinversikan pada konsekuen monoton (Rendah: 0–50, Tinggi: 50–100).',
                child: Column(
                  children: active
                      .map(
                        (r) => Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Aturan #${r.rule.ruleNumber} (${r.rule.consequent.label})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'αᵢ = min(${AppFormatters.formatMembership(r.gpaDegree)}, '
                                '${AppFormatters.formatMembership(r.attendanceDegree)}, '
                                '${AppFormatters.formatMembership(r.selfEfficacyDegree)}) '
                                '= ${AppFormatters.formatMembership(r.alphaPredicate)}',
                                style: theme.textTheme.bodySmall,
                              ),
                              Text(
                                'zᵢ = ${AppFormatters.formatScore(r.crispZ)}  •  '
                                'αᵢ × zᵢ = ${r.weightedContribution.toStringAsFixed(4)}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 12),

              // 6. Defuzzifikasi
              _AuditSectionCard(
                stepNumber: '6',
                title: 'Defuzzifikasi (Rata-Rata Terbobot)',
                subtitle:
                    'Menghitung rata-rata terbobot Z* = ∑(αᵢ × zᵢ) ÷ ∑αᵢ dari seluruh aturan aktif.',
                child: _DefuzzificationSteps(result: result),
              ),
              const SizedBox(height: 12),

              // 7. Hasil Akhir
              _AuditSectionCard(
                stepNumber: '7',
                title: 'Hasil Akhir',
                subtitle:
                    'Skor prioritas akhir Z* dipetakan ke kategori berdasarkan ambang batas pada konfigurasi aktif.',
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Z* = ${AppFormatters.formatScore(result.finalScore)} / 100',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                    if (result.priorityCategory != null)
                      StatusBadge(
                        label: 'Prioritas ${result.priorityCategory!.label}',
                        color: switch (result.priorityCategory!) {
                          PriorityCategory.high => const Color(0xFFDC2626),
                          PriorityCategory.medium => const Color(0xFFD97706),
                          PriorityCategory.low => const Color(0xFF15803D),
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _AuditSectionCard extends StatelessWidget {
  const _AuditSectionCard({
    required this.stepNumber,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String stepNumber;
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 13,
                  backgroundColor: theme.colorScheme.primary,
                  child: Text(
                    stepNumber,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const Divider(height: 20),
            child,
          ],
        ),
      ),
    );
  }
}

class _MembershipBlock extends StatelessWidget {
  const _MembershipBlock({
    required this.title,
    required this.membership,
  });

  final String title;
  final VariableMembership membership;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: _DegreeBox(label: 'Rendah', value: membership.low),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _DegreeBox(label: 'Sedang', value: membership.medium),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _DegreeBox(label: 'Tinggi', value: membership.high),
            ),
          ],
        ),
      ],
    );
  }
}

class _DegreeBox extends StatelessWidget {
  const _DegreeBox({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = value > 0;
    final pct = (value * 100).round();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        color: active
            ? theme.colorScheme.primary.withValues(alpha: 0.10)
            : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: active
              ? theme.colorScheme.primary.withValues(alpha: 0.30)
              : Colors.transparent,
        ),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(
            '$pct%',
            style: TextStyle(
              fontSize: 14,
              fontWeight: active ? FontWeight.w800 : FontWeight.w500,
              color: active
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(
            'μ = ${AppFormatters.formatMembership(value)}',
            style: TextStyle(
              fontSize: 10,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _DefuzzificationSteps extends StatelessWidget {
  const _DefuzzificationSteps({required this.result});

  final TsukamotoResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = result.activeRules;
    final weightedExpr = active
        .map(
          (r) =>
              '(${r.alphaPredicate.toStringAsFixed(2)} × ${r.crispZ.toStringAsFixed(2)})',
        )
        .join(' + ');
    final alphaExpr = active
        .map((r) => r.alphaPredicate.toStringAsFixed(2))
        .join(' + ');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Langkah A — Total Skor Terbobot ∑(αᵢ × zᵢ)',
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$weightedExpr = ${result.sumAlphaZ.toStringAsFixed(4)}',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          Text(
            'Langkah B — Total Bobot Aturan ∑αᵢ',
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$alphaExpr = ${result.sumAlpha.toStringAsFixed(4)}',
            style: theme.textTheme.bodySmall,
          ),
          const Divider(height: 18),
          Text(
            'Langkah C — Pembagian Akhir Z* = ∑(αᵢ × zᵢ) ÷ ∑αᵢ',
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${result.sumAlphaZ.toStringAsFixed(4)} ÷ '
            '${result.sumAlpha.toStringAsFixed(4)} = '
            '${AppFormatters.formatScore(result.finalScore)}',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _KeyValRow extends StatelessWidget {
  const _KeyValRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
