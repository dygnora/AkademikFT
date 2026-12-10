import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/fuzzy/fuzzy_models.dart';
import '../../../models/analysis_history_record.dart';
import '../../../models/respondent_analysis_candidate.dart';
import '../../../repositories/analysis_history_repository.dart';
import '../../../shared/widgets/simulation_banner.dart';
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
    final theme = Theme.of(context);
    final result = candidate.tsukamotoResult;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Perhitungan Tsukamoto'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SimulationBanner(
            configVersion: result?.configVersion ?? 'v0.1-simulasi',
          ),
          const SizedBox(height: 12),
          _IdentityAndInputsCard(candidate: candidate),
          const SizedBox(height: 12),
          if (!candidate.isEligibleForTsukamoto)
            _IneligibleCard(issues: candidate.eligibilityIssues)
          else if (result == null ||
              result.status == TsukamotoStatus.noActiveRules ||
              result.finalScore == null)
            _NoActiveRuleCard(configVersion: result?.configVersion ?? '-')
          else ...[
            _FinalScoreCard(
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
            _FuzzificationCard(result: result),
            const SizedBox(height: 12),
            _InferenceCard(activeRules: result.activeRules),
            const SizedBox(height: 12),
            _DefuzzificationCard(result: result),
          ],
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                'Catatan Metodologis: AkademikFT adalah alat pendukung keputusan '
                'bagi petugas/dosen yang berwenang. Skor prioritas tidak dimaksudkan '
                'sebagai diagnosis psikologis atau pengganti pertimbangan akademik manusia.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IdentityAndInputsCard extends StatelessWidget {
  const _IdentityAndInputsCard({required this.candidate});

  final RespondentAnalysisCandidate candidate;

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
              candidate.fullName,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'NIM ${candidate.nim} • ${candidate.respondentCode}\n'
              '${candidate.studyProgramName} — ${candidate.concentrationName} '
              '(${candidate.classType.dbValue}, ${candidate.cohortYear})',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const Divider(height: 24),
            Text(
              'Ringkasan Variabel Input',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            _InfoRow(
              label: '1. IPK (0.00–4.00)',
              value: AppFormatters.formatGpa(candidate.gpa),
            ),
            _InfoRow(
              label: '   Status Asesmen',
              value: candidate.assessmentStatus?.dbValue ?? 'Belum Ada',
            ),
            _InfoRow(
              label: '2. Kehadiran (0–100%)',
              value: AppFormatters.formatAttendance(candidate.attendanceAverage),
            ),
            _InfoRow(
              label: '   Kelengkapan Semester',
              value:
                  '${candidate.completedSemesters}/4 semester (${candidate.attendanceCompletionStatus.label})',
            ),
            _InfoRow(
              label: '3. Academic Self-Efficacy (1.00–4.00)',
              value: AppFormatters.formatSelfEfficacy(
                candidate.selfEfficacyScore,
              ),
            ),
            _InfoRow(
              label: '   Butir Kuesioner Terjawab',
              value:
                  '${candidate.answeredQuestionsCount}/${candidate.totalActiveQuestionsCount} item',
            ),
            if (candidate.dimensionScores.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'Rincian Skor per Dimensi TIASS:',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              ...candidate.dimensionScores.entries.map(
                (e) => _InfoRow(
                  label: '• ${e.key}',
                  value: AppFormatters.formatSelfEfficacy(e.value),
                ),
              ),
            ],
          ],
        ),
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
              'Perhitungan Fuzzy Tsukamoto tidak dijalankan karena data input '
              'belum memenuhi syarat kelengkapan dan validitas:',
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
              'Tidak ada aturan yang terpicu (alpha-predikat > 0) pada konfigurasi '
              '$configVersion. Skor Z* tidak dapat dihitung karena pembagi ∑αᵢ bernilai 0.',
            ),
          ],
        ),
      ),
    );
  }
}

class _FinalScoreCard extends StatelessWidget {
  const _FinalScoreCard({
    required this.result,
    this.onSaveHistory,
  });

  final TsukamotoResult result;
  final VoidCallback? onSaveHistory;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final category = result.priorityCategory;
    final categoryColor = switch (category) {
      PriorityCategory.high => const Color(0xFFDC2626),
      PriorityCategory.medium => const Color(0xFFD97706),
      PriorityCategory.low => const Color(0xFF15803D),
      null => theme.colorScheme.primary,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Skor Prioritas Pendampingan (Z*)',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (category != null)
                  StatusBadge(
                    label: 'Prioritas ${category.label}',
                    color: categoryColor,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  AppFormatters.formatScore(result.finalScore),
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '/ 100',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            if (onSaveHistory != null) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: onSaveHistory,
                  icon: const Icon(Icons.bookmark_add_outlined),
                  label: const Text('Simpan Snapshot ke Riwayat Lokal'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FuzzificationCard extends StatelessWidget {
  const _FuzzificationCard({required this.result});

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
              'Tahap 1 — Fuzzifikasi (μ ∈ [0, 1])',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            _MembershipRow(
              title: 'IPK (${AppFormatters.formatGpa(result.input.gpa)})',
              mem: result.gpaMembership,
            ),
            const Divider(height: 18),
            _MembershipRow(
              title:
                  'Kehadiran (${AppFormatters.formatAttendance(result.input.attendance)})',
              mem: result.attendanceMembership,
            ),
            const Divider(height: 18),
            _MembershipRow(
              title:
                  'Self-Efficacy (${AppFormatters.formatSelfEfficacy(result.input.selfEfficacy)})',
              mem: result.selfEfficacyMembership,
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
        const SizedBox(height: 6),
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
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
            AppFormatters.formatMembership(value),
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: active ? FontWeight.bold : FontWeight.normal,
              color: active
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _InferenceCard extends StatelessWidget {
  const _InferenceCard({required this.activeRules});

  final List<RuleEvaluation> activeRules;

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
              'Tahap 2 — Inferensi (${activeRules.length} Aturan Aktif dari 27)',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            ...activeRules.map(
              (r) => Container(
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
          ],
        ),
      ),
    );
  }
}

class _DefuzzificationCard extends StatelessWidget {
  const _DefuzzificationCard({required this.result});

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
              'Tahap 3 — Defuzzifikasi (Rata-Rata Terbobot)',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            _InfoRow(
              label: '∑(αᵢ × zᵢ)',
              value: result.sumAlphaZ.toStringAsFixed(4),
            ),
            _InfoRow(
              label: '∑αᵢ',
              value: result.sumAlpha.toStringAsFixed(4),
            ),
            const Divider(height: 16),
            _InfoRow(
              label: 'Z* = ∑(αᵢ × zᵢ) / ∑αᵢ',
              value: AppFormatters.formatScore(result.finalScore),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
