import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/fuzzy/fuzzy_models.dart';
import '../../../models/respondent_analysis_candidate.dart';
import '../../../repositories/academic_data_repository.dart';
import '../../../repositories/analysis_history_repository.dart';
import '../../../services/auth_service.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../history/screens/history_screen.dart';
import '../../tsukamoto_config/screens/tsukamoto_config_screen.dart';
import '../../tsukamoto_detail/screens/tsukamoto_detail_screen.dart';

enum _CandidateFilter {
  all('Semua'),
  eligible('Siap Dihitung'),
  incomplete('Belum Lengkap'),
  highPriority('Prioritas Tinggi'),
  mediumPriority('Prioritas Sedang'),
  lowPriority('Prioritas Rendah');

  const _CandidateFilter(this.label);
  final String label;
}

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  _CandidateFilter _filter = _CandidateFilter.all;
  String? _selectedProdi;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    ref.invalidate(currentProfileProvider);
    ref.invalidate(candidatesProvider);
    try {
      await ref.read(candidatesProvider.future);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Data responden diperbarui.'),
            duration: Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat ulang: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(currentProfileProvider);
    final candidatesAsync = ref.watch(candidatesProvider);
    final history = ref.watch(analysisHistoryProvider);
    final isWideBar = MediaQuery.sizeOf(context).width >= 600;
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;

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
                Icons.analytics_rounded,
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
                    'SPK • Fuzzy Tsukamoto',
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
          if (isWideBar) ...[
            IconButton(
              tooltip: 'Parameter & 27 Aturan Tsukamoto',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const TsukamotoConfigScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.tune_rounded),
            ),
            IconButton(
              tooltip: 'Riwayat Analisis (${history.length})',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const HistoryScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.history_rounded),
            ),
            IconButton(
              tooltip: isDark ? 'Mode Terang (Day)' : 'Mode Gelap (Night)',
              onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
              icon: Icon(
                isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              ),
            ),
            IconButton(
              tooltip: 'Muat ulang',
              onPressed: _refreshAll,
              icon: const Icon(Icons.refresh),
            ),
            IconButton(
              tooltip: 'Keluar',
              onPressed: () => ref.read(authServiceProvider).signOut(),
              icon: const Icon(Icons.logout),
            ),
          ] else ...[
            IconButton(
              tooltip: isDark ? 'Mode Terang (Day)' : 'Mode Gelap (Night)',
              onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
              icon: Icon(
                isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Menu',
              onSelected: (value) {
                switch (value) {
                  case 'config':
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const TsukamotoConfigScreen(),
                      ),
                    );
                  case 'history':
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const HistoryScreen(),
                      ),
                    );
                  case 'refresh':
                    _refreshAll();
                  case 'logout':
                    ref.read(authServiceProvider).signOut();
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'config',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.tune_rounded),
                    title: Text('Parameter & 27 Aturan'),
                  ),
                ),
                PopupMenuItem(
                  value: 'history',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.history_rounded),
                    title: Text('Riwayat Analisis (${history.length})'),
                  ),
                ),
                const PopupMenuItem(
                  value: 'refresh',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.refresh),
                    title: Text('Muat Ulang Data'),
                  ),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: 'logout',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.logout),
                    title: Text('Keluar'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshAll,
        child: candidatesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => ListView(
            padding: const EdgeInsets.all(24),
            children: [
              EmptyStateView(
                icon: Icons.cloud_off_outlined,
                title: 'Gagal memuat data dari Supabase',
                subtitle: '$err',
              ),
            ],
          ),
          data: (candidates) {
            final prodiOptions = candidates
                .map((c) => c.studyProgramName)
                .toSet()
                .toList()
              ..sort();

            final filtered = _applyFilters(candidates);
            final eligibleCount =
                candidates.where((c) => c.isEligibleForTsukamoto).length;
            final incompleteCount = candidates.length - eligibleCount;
            final highCount = candidates
                .where(
                  (c) =>
                      c.tsukamotoResult?.priorityCategory ==
                      PriorityCategory.high,
                )
                .length;
            final mediumCount = candidates
                .where(
                  (c) =>
                      c.tsukamotoResult?.priorityCategory ==
                      PriorityCategory.medium,
                )
                .length;
            final lowCount = candidates
                .where(
                  (c) =>
                      c.tsukamotoResult?.priorityCategory ==
                      PriorityCategory.low,
                )
                .length;

            return LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 760;
                final horizontalPadding = isWide
                    ? ((constraints.maxWidth - 1040).clamp(32.0, double.infinity)) / 2
                    : 16.0;

                return CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        16,
                        horizontalPadding,
                        12,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            profileAsync.maybeWhen(
                              data: (profile) => profile == null
                                  ? const SizedBox.shrink()
                                  : Padding(
                                      padding: const EdgeInsets.only(bottom: 12),
                                      child: Text(
                                        'Masuk sebagai ${profile.fullName} (${profile.role.dbValue})',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ),
                              orElse: () => const SizedBox.shrink(),
                            ),
                            _SummaryRow(
                              total: candidates.length,
                              eligible: eligibleCount,
                              incomplete: incompleteCount,
                              savedCount: history.length,
                            ),
                            if (eligibleCount > 0) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  StatusBadge(
                                    label: 'Prioritas Tinggi: $highCount',
                                    color: const Color(0xFFDC2626),
                                    icon: Icons.priority_high_rounded,
                                  ),
                                  StatusBadge(
                                    label: 'Prioritas Sedang: $mediumCount',
                                    color: const Color(0xFFD97706),
                                    icon: Icons.remove_circle_outline,
                                  ),
                                  StatusBadge(
                                    label: 'Prioritas Rendah: $lowCount',
                                    color: const Color(0xFF15803D),
                                    icon: Icons.check_circle_outline,
                                  ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 14),
                            TextField(
                              controller: _searchController,
                              onChanged: (v) =>
                                  setState(() => _searchQuery = v.trim()),
                              decoration: InputDecoration(
                                hintText:
                                    'Cari nama, NIM, atau kode responden...',
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: _searchQuery.isNotEmpty
                                    ? IconButton(
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() => _searchQuery = '');
                                        },
                                        icon: const Icon(Icons.clear),
                                      )
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 10),
                            if (prodiOptions.length > 1) ...[
                              DropdownButtonFormField<String?>(
                                initialValue: _selectedProdi,
                                decoration: const InputDecoration(
                                  labelText: 'Filter Program Studi',
                                  isDense: true,
                                ),
                                items: [
                                  const DropdownMenuItem<String?>(
                                    value: null,
                                    child: Text('Semua Program Studi'),
                                  ),
                                  ...prodiOptions.map(
                                    (p) => DropdownMenuItem<String?>(
                                      value: p,
                                      child: Text(p),
                                    ),
                                  ),
                                ],
                                onChanged: (val) =>
                                    setState(() => _selectedProdi = val),
                              ),
                              const SizedBox(height: 10),
                            ],
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: _CandidateFilter.values.map((f) {
                                  final selected = _filter == f;
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: FilterChip(
                                      label: Text(f.label),
                                      selected: selected,
                                      onSelected: (_) =>
                                          setState(() => _filter = f),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (filtered.isEmpty)
                      SliverPadding(
                        padding: EdgeInsets.symmetric(
                          horizontal: horizontalPadding,
                        ),
                        sliver: const SliverToBoxAdapter(
                          child: EmptyStateView(
                            icon: Icons.person_search_outlined,
                            title: 'Tidak ada responden yang cocok',
                            subtitle:
                                'Ubah kata kunci pencarian atau filter status kelengkapan data.',
                          ),
                        ),
                      )
                    else if (isWide)
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          0,
                          horizontalPadding,
                          20,
                        ),
                        sliver: SliverList.builder(
                          itemCount: (filtered.length / 2).ceil(),
                          itemBuilder: (context, rowIndex) {
                            final leftIndex = rowIndex * 2;
                            final rightIndex = leftIndex + 1;
                            final left = filtered[leftIndex];
                            final right = rightIndex < filtered.length
                                ? filtered[rightIndex]
                                : null;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: _CandidateCard(
                                      candidate: left,
                                      onTap: () => _openDetail(left),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: right != null
                                        ? _CandidateCard(
                                            candidate: right,
                                            onTap: () => _openDetail(right),
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      )
                    else
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          0,
                          horizontalPadding,
                          20,
                        ),
                        sliver: SliverList.builder(
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final c = filtered[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _CandidateCard(
                                candidate: c,
                                onTap: () => _openDetail(c),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  void _openDetail(RespondentAnalysisCandidate candidate) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TsukamotoDetailScreen(candidate: candidate),
      ),
    );
  }

  List<RespondentAnalysisCandidate> _applyFilters(
    List<RespondentAnalysisCandidate> source,
  ) {
    final list = source.where((c) {
      if (_selectedProdi != null && c.studyProgramName != _selectedProdi) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchName = c.fullName.toLowerCase().contains(q);
        final matchNim = c.nim.toLowerCase().contains(q);
        final matchCode = c.respondentCode.toLowerCase().contains(q);
        if (!matchName && !matchNim && !matchCode) return false;
      }
      return switch (_filter) {
        _CandidateFilter.all => true,
        _CandidateFilter.eligible => c.isEligibleForTsukamoto,
        _CandidateFilter.incomplete => !c.isEligibleForTsukamoto,
        _CandidateFilter.highPriority =>
          c.tsukamotoResult?.priorityCategory == PriorityCategory.high,
        _CandidateFilter.mediumPriority =>
          c.tsukamotoResult?.priorityCategory == PriorityCategory.medium,
        _CandidateFilter.lowPriority =>
          c.tsukamotoResult?.priorityCategory == PriorityCategory.low,
      };
    }).toList();

    // Sort highest priority score first so Dosen PA sees urgent students at the top.
    list.sort((a, b) {
      final scoreA = a.tsukamotoResult?.finalScore;
      final scoreB = b.tsukamotoResult?.finalScore;
      if (scoreA != null && scoreB != null) {
        final cmp = scoreB.compareTo(scoreA);
        if (cmp != 0) return cmp;
      } else if (scoreA != null) {
        return -1;
      } else if (scoreB != null) {
        return 1;
      }
      return a.fullName.compareTo(b.fullName);
    });

    return list;
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.total,
    required this.eligible,
    required this.incomplete,
    required this.savedCount,
  });

  final int total;
  final int eligible;
  final int incomplete;
  final int savedCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: _StatTile(
            label: 'Total',
            value: '$total',
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _StatTile(
            label: 'Siap Hitung',
            value: '$eligible',
            color: const Color(0xFF15803D),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _StatTile(
            label: 'Belum Lengkap',
            value: '$incomplete',
            color: AppTheme.secondaryColor,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _StatTile(
            label: 'Riwayat',
            value: '$savedCount',
            color: const Color(0xFF0284C7),
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _CandidateCard extends StatelessWidget {
  const _CandidateCard({
    required this.candidate,
    required this.onTap,
  });

  final RespondentAnalysisCandidate candidate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = candidate.tsukamotoResult;
    final score = result?.finalScore;
    final category = result?.priorityCategory;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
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
                          '${candidate.nim} • ${candidate.studyProgramName} (${candidate.cohortYear})',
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
                          '${category.label} (${AppFormatters.formatScore(score)})',
                      color: _categoryColor(category),
                      icon: Icons.insights_rounded,
                    )
                  else
                    const StatusBadge(
                      label: 'Tidak Ada Aturan Aktif',
                      color: Colors.grey,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _MetricChip(
                      label: 'IPK',
                      value: AppFormatters.formatGpa(candidate.gpa),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MetricChip(
                      label: 'Kehadiran',
                      value: AppFormatters.formatAttendance(
                        candidate.attendanceAverage,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MetricChip(
                      label: 'Efikasi Diri',
                      value: AppFormatters.formatSelfEfficacy(
                        candidate.selfEfficacyScore,
                      ),
                    ),
                  ),
                ],
              ),
              if (!candidate.isEligibleForTsukamoto) ...[
                const SizedBox(height: 8),
                Text(
                  candidate.eligibilityIssues.first,
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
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

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(10),
      ),
      child: RichText(
        text: TextSpan(
          style: theme.textTheme.bodySmall,
          children: [
            TextSpan(
              text: '$label: ',
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
            TextSpan(
              text: value,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
