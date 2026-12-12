import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/fuzzy/fuzzy_models.dart';
import '../../../models/respondent_analysis_candidate.dart';
import '../../../repositories/academic_data_repository.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../auth/screens/login_screen.dart';
import '../../tsukamoto_detail/screens/tsukamoto_detail_screen.dart';

/// Default landing portal for students to check their own mentoring priority
/// status using their exact NIM without exposing other students' data.
class StudentLookupScreen extends ConsumerStatefulWidget {
  const StudentLookupScreen({super.key});

  @override
  ConsumerState<StudentLookupScreen> createState() =>
      _StudentLookupScreenState();
}

class _StudentLookupScreenState extends ConsumerState<StudentLookupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nimController = TextEditingController();

  bool _isSearching = false;
  bool _hasSearched = false;
  String? _errorMessage;
  RespondentAnalysisCandidate? _candidate;

  @override
  void dispose() {
    _nimController.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() {
      _isSearching = true;
      _errorMessage = null;
    });

    try {
      final result = await ref
          .read(academicDataRepositoryProvider)
          .fetchCandidateByNim(_nimController.text);
      if (!mounted) return;
      setState(() {
        _isSearching = false;
        _hasSearched = true;
        _candidate = result;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSearching = false;
        _hasSearched = true;
        _candidate = null;
        _errorMessage =
            'Tidak dapat memeriksa data saat ini. Pastikan koneksi internet stabil dan layanan backend aktif.';
      });
    }
  }

  void _openStaffLogin() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isWideBar = MediaQuery.sizeOf(context).width >= 480;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.25),
                ),
              ),
              child: const Icon(
                Icons.school_rounded,
                size: 20,
                color: AppTheme.amberHighlight,
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  RichText(
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    text: const TextSpan(
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
                        color: Colors.white,
                      ),
                      children: [
                        TextSpan(text: 'Akademik'),
                        TextSpan(
                          text: 'FT',
                          style: TextStyle(color: AppTheme.amberHighlight),
                        ),
                      ],
                    ),
                  ),
                  const Text(
                    'Pendampingan Akademik',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: isDark ? 'Mode Terang (Day)' : 'Mode Gelap (Night)',
            onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
          ),
          if (isWideBar)
            TextButton.icon(
              onPressed: _openStaffLogin,
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              icon: const Icon(Icons.admin_panel_settings_outlined, size: 18),
              label: const Text('PA / Admin'),
            )
          else
            IconButton(
              tooltip: 'Masuk Dosen PA / Admin',
              onPressed: _openStaffLogin,
              icon: const Icon(Icons.admin_panel_settings_outlined),
            ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Cek Status Pendampingan Akademik',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Sistem pendukung keputusan untuk memantau kesiapan akademik '
                  'dan prioritas bimbingan berdasarkan IPK, kehadiran, dan keyakinan diri.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 18),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _nimController,
                            textInputAction: TextInputAction.search,
                            onFieldSubmitted: (_) => _search(),
                            decoration: InputDecoration(
                              labelText: 'Nomor Induk Mahasiswa (NIM)',
                              hintText: 'Masukkan NIM Anda secara lengkap',
                              prefixIcon: const Icon(Icons.badge_outlined),
                              suffixIcon: _nimController.text.isNotEmpty
                                  ? IconButton(
                                      onPressed: () {
                                        _nimController.clear();
                                        setState(() {
                                          _hasSearched = false;
                                          _candidate = null;
                                          _errorMessage = null;
                                        });
                                      },
                                      icon: const Icon(Icons.clear),
                                    )
                                  : null,
                            ),
                            onChanged: (_) => setState(() {}),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'NIM wajib diisi';
                              }
                              if (value.trim().length < 4) {
                                return 'Masukkan NIM yang valid (minimal 4 karakter)';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            onPressed: _isSearching ? null : _search,
                            icon: _isSearching
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.search),
                            label: Text(
                              _isSearching
                                  ? 'Memeriksa Data...'
                                  : 'Cek Status Saya',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                if (_errorMessage != null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.error_outline,
                            color: theme.colorScheme.error,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: TextStyle(color: theme.colorScheme.error),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (_hasSearched && _candidate == null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Icon(
                            Icons.person_off_outlined,
                            size: 40,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'NIM tidak ditemukan',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Pastikan NIM yang dimasukkan sudah tepat dan terdaftar di sistem.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (_candidate != null)
                  _StudentResultCard(candidate: _candidate!),
                const SizedBox(height: 18),
                Center(
                  child: TextButton.icon(
                    onPressed: _openStaffLogin,
                    icon: const Icon(Icons.login, size: 18),
                    label: const Text(
                      'Masuk sebagai Dosen PA / Admin',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StudentResultCard extends StatelessWidget {
  const _StudentResultCard({required this.candidate});

  final RespondentAnalysisCandidate candidate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = candidate.tsukamotoResult;
    final score = result?.finalScore;
    final category = result?.priorityCategory;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (!candidate.isEligibleForTsukamoto)
                  const StatusBadge(
                    label: 'Data Belum Lengkap',
                    color: AppTheme.secondaryColor,
                    icon: Icons.warning_amber_rounded,
                  )
                else if (score != null && category != null)
                  StatusBadge(
                    label:
                        'Prioritas ${category.label} (${AppFormatters.formatScore(score)})',
                    color: _categoryColor(category),
                    icon: Icons.insights_rounded,
                  ),
              ],
            ),
            const Divider(height: 22),
            Row(
              children: [
                Expanded(
                  child: _LookupMetricBox(
                    label: 'IPK',
                    value: AppFormatters.formatGpa(candidate.gpa),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _LookupMetricBox(
                    label: 'Kehadiran',
                    value: AppFormatters.formatAttendance(
                      candidate.attendanceAverage,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _LookupMetricBox(
                    label: 'Efikasi Diri',
                    value: AppFormatters.formatSelfEfficacy(
                      candidate.selfEfficacyScore,
                    ),
                  ),
                ),
              ],
            ),
            if (!candidate.isEligibleForTsukamoto) ...[
              const SizedBox(height: 10),
              Text(
                'Status kelengkapan:\n• ${candidate.eligibilityIssues.join('\n• ')}',
                style: TextStyle(
                  fontSize: 12.5,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => TsukamotoDetailScreen(
                        candidate: candidate,
                        showSaveHistoryButton: false,
                        isPublicStudentView: true,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.visibility_outlined),
                label: const Text('Lihat Ringkasan & Saran'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _categoryColor(PriorityCategory category) {
    return switch (category) {
      PriorityCategory.high => const Color(0xFFDC2626),
      PriorityCategory.medium => const Color(0xFFD97706),
      PriorityCategory.low => const Color(0xFF15803D),
    };
  }
}

class _LookupMetricBox extends StatelessWidget {
  const _LookupMetricBox({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
