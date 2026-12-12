import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/fuzzy/fuzzy_models.dart';
import '../../../models/analysis_history_record.dart';
import '../../../models/respondent_analysis_candidate.dart';
import '../../../repositories/analysis_history_repository.dart';
import '../../../shared/widgets/status_badge.dart';

class TsukamotoDetailScreen extends ConsumerWidget {
  const TsukamotoDetailScreen({
    super.key,
    required this.candidate,
    this.showSaveHistoryButton = true,
  });

  final RespondentAnalysisCandidate candidate;
  final bool showSaveHistoryButton;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = candidate.tsukamotoResult;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ringkasan Pendampingan'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _StudentHeaderCard(candidate: candidate),
              const SizedBox(height: 12),
              if (!candidate.isEligibleForTsukamoto)
                _IneligibleCard(issues: candidate.eligibilityIssues)
              else if (result == null ||
                  result.status == TsukamotoStatus.noActiveRules ||
                  result.finalScore == null)
                _NoActiveRuleCard(configVersion: result?.configVersion ?? '-')
              else ...[
                _PriorityHeroCard(
                  result: result,
                  onSaveHistory: showSaveHistoryButton
                      ? () async {
                          final record = AnalysisHistoryRecord(
                            id: '${candidate.respondentId}_${DateTime.now().millisecondsSinceEpoch}',
                            respondentId: candidate.respondentId,
                            respondentCode: candidate.respondentCode,
                            fullName: candidate.fullName,
                            nim: candidate.nim,
                            gpa: result.input.gpa,
                            attendance: result.input.attendance,
                            selfEfficacy: result.input.selfEfficacy,
                            dimensionScores: candidate.dimensionScores,
                            finalScore: result.finalScore!,
                            priorityCategory: result.priorityCategory,
                            configVersion: result.configVersion,
                            isSimulationMode: result.isSimulationMode,
                            analyzedAt: DateTime.now(),
                          );
                          await ref
                              .read(analysisHistoryProvider.notifier)
                              .saveRecord(record);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Hasil analisis disimpan ke riwayat lokal.',
                                ),
                              ),
                            );
                          }
                        }
                      : null,
                ),
                const SizedBox(height: 12),
                _IndicatorsSummaryCard(candidate: candidate, result: result),
                const SizedBox(height: 12),
                _TsukamotoAuditSection(result: result),
              ],
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudentHeaderCard extends StatelessWidget {
  const _StudentHeaderCard({required this.candidate});

  final RespondentAnalysisCandidate candidate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.12),
              child: Text(
                candidate.fullName.isNotEmpty
                    ? candidate.fullName[0].toUpperCase()
                    : '?',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    candidate.fullName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'NIM ${candidate.nim} • ${candidate.studyProgramName} (${candidate.cohortYear})',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    '${candidate.concentrationName} • Kelas ${candidate.classType.dbValue}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PriorityHeroCard extends StatelessWidget {
  const _PriorityHeroCard({
    required this.result,
    this.onSaveHistory,
  });

  final TsukamotoResult result;
  final VoidCallback? onSaveHistory;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final score = result.finalScore!;
    final category = result.priorityCategory;

    final (color, headline, advice, icon) = switch (category) {
      PriorityCategory.high => (
          const Color(0xFFDC2626),
          'Prioritas Tinggi',
          'Mahasiswa ini disarankan segera mendapat pendampingan atau konsultasi akademik.',
          Icons.priority_high_rounded,
        ),
      PriorityCategory.medium => (
          const Color(0xFFD97706),
          'Prioritas Sedang',
          'Disarankan pemantauan berkala dan diskusi ringan saat bimbingan PA.',
          Icons.trending_flat_rounded,
        ),
      PriorityCategory.low || null => (
          const Color(0xFF15803D),
          'Prioritas Rendah',
          'Kondisi akademik terpantau baik; pendampingan rutin standar sudah memadai.',
          Icons.check_circle_outline_rounded,
        ),
    };

    final reasonText = _buildHumanSummary(result);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 26),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        headline,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: color,
                        ),
                      ),
                      Text(
                        'Skor Prioritas: ${AppFormatters.formatScore(score)} dari 100',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: (score / 100).clamp(0.0, 1.0),
                minHeight: 10,
                backgroundColor:
                    theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
                color: color,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    advice,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    reasonText,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (onSaveHistory != null) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: onSaveHistory,
                  icon: const Icon(Icons.bookmark_add_outlined),
                  label: const Text('Simpan ke Riwayat Lokal'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _buildHumanSummary(TsukamotoResult r) {
    final gpaLabel = _dominantLabel(r.gpaMembership);
    final attLabel = _dominantLabel(r.attendanceMembership);
    final effLabel = _dominantLabel(r.selfEfficacyMembership);

    final lowFactors = <String>[];
    if (gpaLabel == 'Rendah') lowFactors.add('IPK');
    if (attLabel == 'Rendah') lowFactors.add('Kehadiran');
    if (effLabel == 'Rendah') lowFactors.add('Keyakinan Diri Akademik');

    if (lowFactors.isNotEmpty) {
      return 'Faktor utama yang perlu diperhatikan: ${lowFactors.join(', ')}. '
          '(IPK: $gpaLabel, Kehadiran: $attLabel, Keyakinan Diri: $effLabel).';
    }
    return 'Profil indikator saat ini: IPK $gpaLabel, Kehadiran $attLabel, '
        'dan Keyakinan Diri Akademik $effLabel.';
  }

  String _dominantLabel(VariableMembership m) {
    if (m.low >= m.medium && m.low >= m.high) return 'Rendah';
    if (m.medium >= m.low && m.medium >= m.high) return 'Sedang';
    return 'Tinggi';
  }
}

class _IndicatorsSummaryCard extends StatelessWidget {
  const _IndicatorsSummaryCard({
    required this.candidate,
    required this.result,
  });

  final RespondentAnalysisCandidate candidate;
  final TsukamotoResult result;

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
              'Kondisi 3 Indikator Akademik',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _IndicatorTile(
              icon: Icons.school_outlined,
              title: 'IPK',
              valueText: AppFormatters.formatGpa(candidate.gpa),
              scaleText: 'Skala 0.00 – 4.00',
              progress: (result.input.gpa / 4.0).clamp(0.0, 1.0),
              membership: result.gpaMembership,
            ),
            const Divider(height: 20),
            _IndicatorTile(
              icon: Icons.event_available_outlined,
              title: 'Kehadiran (${candidate.completedSemesters}/4 Sem)',
              valueText: AppFormatters.formatAttendance(
                candidate.attendanceAverage,
              ),
              scaleText: 'Rata-rata 4 semester',
              progress: (result.input.attendance / 100.0).clamp(0.0, 1.0),
              membership: result.attendanceMembership,
            ),
            const Divider(height: 20),
            _IndicatorTile(
              icon: Icons.psychology_outlined,
              title: 'Keyakinan Diri Akademik',
              valueText: AppFormatters.formatSelfEfficacy(
                candidate.selfEfficacyScore,
              ),
              scaleText: 'Skala 1.00 – 4.00',
              progress: ((result.input.selfEfficacy - 1.0) / 3.0).clamp(0.0, 1.0),
              membership: result.selfEfficacyMembership,
            ),
            if (candidate.dimensionScores.isNotEmpty) ...[
              const SizedBox(height: 8),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(
                  'Lihat Rincian 4 Dimensi Kuesioner',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.primary,
                  ),
                ),
                children: candidate.dimensionScores.entries
                    .map(
                      (e) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                e.key,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                            Text(
                              AppFormatters.formatSelfEfficacy(e.value),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _IndicatorTile extends StatelessWidget {
  const _IndicatorTile({
    required this.icon,
    required this.title,
    required this.valueText,
    required this.scaleText,
    required this.progress,
    required this.membership,
  });

  final IconData icon;
  final String title;
  final String valueText;
  final String scaleText;
  final double progress;
  final VariableMembership membership;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (levelLabel, levelColor) = _levelBadge(membership);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            StatusBadge(label: levelLabel, color: levelColor),
            const SizedBox(width: 8),
            Text(
              valueText,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor:
                theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
            color: levelColor,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          scaleText,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  (String, Color) _levelBadge(VariableMembership m) {
    if (m.low >= m.medium && m.low >= m.high) {
      return ('Rendah', const Color(0xFFDC2626));
    }
    if (m.medium >= m.low && m.medium >= m.high) {
      return ('Sedang', const Color(0xFFD97706));
    }
    return ('Tinggi', const Color(0xFF15803D));
  }
}

class _TsukamotoAuditSection extends StatelessWidget {
  const _TsukamotoAuditSection({required this.result});

  final TsukamotoResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: ExpansionTile(
        initiallyExpanded: false,
        title: Text(
          'Rincian Perhitungan Fuzzy Tsukamoto',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          'Buka untuk melihat nilai μ, ${result.activeRules.length} aturan aktif, dan rumus Z*',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          const Divider(),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '1. Fuzzifikasi (Kecocokan Kategori)',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Menunjukkan seberapa cocok nilai mahasiswa dengan tiap kategori (0%–100%). '
              'Nilai di area peralihan dapat masuk ke dua kategori sekaligus.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 10),
          _MembershipRow(
            title: 'IPK (${AppFormatters.formatGpa(result.input.gpa)})',
            mem: result.gpaMembership,
          ),
          const SizedBox(height: 8),
          _MembershipRow(
            title:
                'Kehadiran (${AppFormatters.formatAttendance(result.input.attendance)})',
            mem: result.attendanceMembership,
          ),
          const SizedBox(height: 8),
          _MembershipRow(
            title:
                'Self-Efficacy (${AppFormatters.formatSelfEfficacy(result.input.selfEfficacy)})',
            mem: result.selfEfficacyMembership,
          ),
          const Divider(height: 24),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '2. Inferensi (${result.activeRules.length} Aturan Aktif dari 27)',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Hanya kombinasi kategori yang nilainya > 0% yang mengaktifkan aturan. '
              'Bobot αᵢ diambil dari nilai terkecil, lalu menghasilkan skor aturan zᵢ.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 8),
          ...result.activeRules.map(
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
                    'Aturan #${r.rule.ruleNumber}: ${r.rule.expression}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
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
                    'αᵢ × zᵢ = ${AppFormatters.formatScore(r.weightedContribution)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 20),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '3. Defuzzifikasi (Skor Akhir Gabungan)',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Menggabungkan seluruh skor aturan zᵢ berdasarkan bobot αᵢ menjadi skor akhir 0–100.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 10),
          _DefuzzificationBreakdown(result: result),
        ],
      ),
    );
  }
}

class _DefuzzificationBreakdown extends StatelessWidget {
  const _DefuzzificationBreakdown({required this.result});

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
            'Langkah A — Total Skor Terbobot  ∑(αᵢ × zᵢ)',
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
            'Langkah B — Total Bobot Aturan  ∑αᵢ',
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
            'Langkah C — Hasil Akhir  Z* = ∑(αᵢ × zᵢ) ÷ ∑αᵢ',
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${result.sumAlphaZ.toStringAsFixed(4)} ÷ '
                  '${result.sumAlpha.toStringAsFixed(4)} = '
                  '${AppFormatters.formatScore(result.finalScore)}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.primary,
                  ),
                ),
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
        ],
      ),
    );
  }
}

class _IneligibleCard extends StatelessWidget {
  const _IneligibleCard({required this.issues});

  final List<String> issues;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const StatusBadge(
              label: 'Belum Dapat Dihitung',
              color: AppTheme.secondaryColor,
              icon: Icons.block_outlined,
            ),
            const SizedBox(height: 12),
            Text(
              'Data mahasiswa belum lengkap untuk dihitung prioritasnya:',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 10),
            ...issues.map(
              (issue) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 16,
                      color: AppTheme.secondaryColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(issue)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoActiveRuleCard extends StatelessWidget {
  const _NoActiveRuleCard({required this.configVersion});

  final String configVersion;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const StatusBadge(
              label: 'Inferensi Tidak Aktif (∑αᵢ = 0)',
              color: AppTheme.errorColor,
              icon: Icons.rule_folder_outlined,
            ),
            const SizedBox(height: 10),
            Text(
              'Tidak ada aturan yang terpicu pada konfigurasi $configVersion.',
            ),
          ],
        ),
      ),
    );
  }
}

class _MembershipRow extends StatelessWidget {
  const _MembershipRow({
    required this.title,
    required this.mem,
  });

  final String title;
  final VariableMembership mem;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: _DegreePill(label: 'Rendah', value: mem.low),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _DegreePill(label: 'Sedang', value: mem.medium),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _DegreePill(label: 'Tinggi', value: mem.high),
            ),
          ],
        ),
      ],
    );
  }
}

class _DegreePill extends StatelessWidget {
  const _DegreePill({required this.label, required this.value});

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
