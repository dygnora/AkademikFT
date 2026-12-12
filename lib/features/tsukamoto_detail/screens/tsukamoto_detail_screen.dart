import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/fuzzy/fuzzy_models.dart';
import '../../../domain/guidance/mentoring_guidance_helper.dart';
import '../../../models/analysis_history_record.dart';
import '../../../models/respondent_analysis_candidate.dart';
import '../../../repositories/analysis_history_repository.dart';
import '../../../shared/widgets/indicator_metric_card.dart';
import '../../../shared/widgets/status_badge.dart';
import 'tsukamoto_audit_screen.dart';

/// User-facing Student Detail screen focused on mentoring priority,
/// academic indicators, factual interpretation, and PA follow-up guidance.
class TsukamotoDetailScreen extends ConsumerWidget {
  const TsukamotoDetailScreen({
    super.key,
    required this.candidate,
    this.showSaveHistoryButton = true,
    this.isPublicStudentView = false,
  });

  final RespondentAnalysisCandidate candidate;
  final bool showSaveHistoryButton;
  final bool isPublicStudentView;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = candidate.tsukamotoResult;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Pendampingan Mahasiswa'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _StudentIdentityCard(candidate: candidate),
              const SizedBox(height: 12),
              if (!candidate.isEligibleForTsukamoto)
                _IneligibleCard(issues: candidate.eligibilityIssues)
              else if (result == null ||
                  result.status == TsukamotoStatus.noActiveRules ||
                  result.finalScore == null)
                _NoActiveRuleCard(configVersion: result?.configVersion ?? '-')
              else ...[
                _PriorityResultCard(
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
                _AcademicIndicatorsCard(
                  candidate: candidate,
                  result: result,
                  showDimensions: !isPublicStudentView,
                ),
                const SizedBox(height: 12),
                _InterpretationAndGuidanceCard(
                  guidance: MentoringGuidanceHelper.build(
                    result,
                    dimensionScores: isPublicStudentView
                        ? const {}
                        : candidate.dimensionScores,
                  ),
                  isPublicStudentView: isPublicStudentView,
                ),
                if (!isPublicStudentView) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => TsukamotoAuditScreen(
                            candidate: candidate,
                            result: result,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.calculate_outlined),
                    label: const Text('Audit Perhitungan Fuzzy Tsukamoto'),
                  ),
                ],
              ],
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudentIdentityCard extends StatelessWidget {
  const _StudentIdentityCard({required this.candidate});

  final RespondentAnalysisCandidate candidate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.12),
              child: Text(
                candidate.fullName.isNotEmpty
                    ? candidate.fullName[0].toUpperCase()
                    : '?',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(width: 14),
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
                  const SizedBox(height: 4),
                  Text(
                    'NIM ${candidate.nim} • Angkatan ${candidate.cohortYear}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${candidate.studyProgramName} — ${candidate.concentrationName} (${candidate.classType.dbValue})',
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

class _PriorityResultCard extends StatelessWidget {
  const _PriorityResultCard({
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

    final (color, title, icon) = switch (category) {
      PriorityCategory.high => (
          const Color(0xFFDC2626),
          'Prioritas Tinggi',
          Icons.priority_high_rounded,
        ),
      PriorityCategory.medium => (
          const Color(0xFFD97706),
          'Prioritas Sedang',
          Icons.trending_flat_rounded,
        ),
      PriorityCategory.low || null => (
          const Color(0xFF15803D),
          'Prioritas Rendah',
          Icons.check_circle_outline_rounded,
        ),
    };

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
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hasil Prioritas Pendampingan',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        title,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      AppFormatters.formatScore(score),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                    Text(
                      'dari 100',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: (score / 100).clamp(0.0, 1.0),
                minHeight: 10,
                backgroundColor: theme.colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.6),
                color: color,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Indikator pendukung keputusan untuk pertimbangan Dosen PA.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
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
}

class _AcademicIndicatorsCard extends StatelessWidget {
  const _AcademicIndicatorsCard({
    required this.candidate,
    required this.result,
    required this.showDimensions,
  });

  final RespondentAnalysisCandidate candidate;
  final TsukamotoResult result;
  final bool showDimensions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (gpaLabel, gpaColor) = _levelBadge(result.gpaMembership);
    final (attLabel, attColor) = _levelBadge(result.attendanceMembership);
    final (effLabel, effColor) = _levelBadge(result.selfEfficacyMembership);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Indikator Akademik Utama',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),
            IndicatorMetricCard(
              icon: Icons.school_outlined,
              title: 'IPK',
              valueText: AppFormatters.formatGpa(candidate.gpa),
              contextText: 'Skala 0.00 – 4.00 • Sumber: Asesmen Terkunci',
              progress: result.input.gpa / 4.0,
              statusLabel: gpaLabel,
              statusColor: gpaColor,
            ),
            const Divider(height: 22),
            IndicatorMetricCard(
              icon: Icons.event_available_outlined,
              title: 'Kehadiran',
              valueText: AppFormatters.formatAttendance(
                candidate.attendanceAverage,
              ),
              contextText:
                  'Rata-rata ${candidate.completedSemesters}/4 semester lengkap (0–100%)',
              progress: result.input.attendance / 100.0,
              statusLabel: attLabel,
              statusColor: attColor,
            ),
            const Divider(height: 22),
            IndicatorMetricCard(
              icon: Icons.psychology_outlined,
              title: 'Academic Self-Efficacy',
              valueText: AppFormatters.formatSelfEfficacy(
                candidate.selfEfficacyScore,
              ),
              contextText:
                  'Skala 1.00 – 4.00 (${candidate.answeredQuestionsCount}/${candidate.totalActiveQuestionsCount} butir terjawab)',
              progress: (result.input.selfEfficacy - 1.0) / 3.0,
              statusLabel: effLabel,
              statusColor: effColor,
            ),
            if (showDimensions && candidate.dimensionScores.isNotEmpty) ...[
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

class _InterpretationAndGuidanceCard extends StatelessWidget {
  const _InterpretationAndGuidanceCard({
    required this.guidance,
    required this.isPublicStudentView,
  });

  final MentoringGuidance guidance;
  final bool isPublicStudentView;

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
              'Interpretasi Hasil',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                StatusBadge(
                  label: guidance.subBandLabel,
                  color: theme.colorScheme.primary,
                ),
                if (!isPublicStudentView)
                  StatusBadge(
                    label: guidance.urgencyFrame,
                    color: theme.colorScheme.secondary,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              guidance.interpretation,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 10),
            ...guidance.contributingFactors.map(
              (f) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.circle,
                      size: 6,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        f,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 24),
            Text(
              isPublicStudentView
                  ? 'Saran Langkah Berikutnya'
                  : 'Rekomendasi Tindak Lanjut (Bahan Pertimbangan PA)',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            ...guidance.followUpSuggestions.map(
              (s) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lightbulb_outline,
                      size: 16,
                      color: theme.colorScheme.secondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(s, style: theme.textTheme.bodySmall),
                    ),
                  ],
                ),
              ),
            ),
            if (!isPublicStudentView &&
                guidance.literatureBasis.isNotEmpty) ...[
              const SizedBox(height: 4),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(
                  'Dasar Rujukan Akademik',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.primary,
                  ),
                ),
                children: guidance.literatureBasis
                    .map(
                      (ref) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          '• $ref',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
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
              label: 'Data Belum Lengkap — Belum Dapat Dihitung',
              color: AppTheme.secondaryColor,
              icon: Icons.block_outlined,
            ),
            const SizedBox(height: 12),
            Text(
              'Perhitungan prioritas tidak dapat dijalankan karena persyaratan data berikut belum terpenuhi:',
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
