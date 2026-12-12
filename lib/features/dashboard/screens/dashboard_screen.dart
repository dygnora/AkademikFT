import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/fuzzy/fuzzy_models.dart';
import '../../../models/respondent_analysis_candidate.dart';
import '../../../repositories/academic_data_repository.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/priority_distribution_bar.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../tsukamoto_detail/screens/tsukamoto_detail_screen.dart';

enum _CandidateFilter {
  all('Semua'),
  highPriority('Prioritas Tinggi'),
  mediumPriority('Prioritas Sedang'),
  lowPriority('Prioritas Rendah'),
  eligible('Siap Hitung'),
  incomplete('Data Belum Lengkap');

  const _CandidateFilter(this.label);
  final String label;
}

/// Primary Academic Advisor (PA) monitoring view inside MainShellScreen.
class DashboardView extends ConsumerStatefulWidget {
  const DashboardView({super.key});

  @override
  ConsumerState<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends ConsumerState<DashboardView> {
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
    ref.invalidate(candidatesProvider);
    try {
      await ref.read(candidatesProvider.future);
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
    final candidatesAsync = ref.watch(candidatesProvider);
    final theme = Theme.of(context);

    return RefreshIndicator(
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
                    c.tsukamotoResult?.priorityCategory == PriorityCategory.low,
              )
              .length;

          return LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 760;
              final horizontalPadding = isWide
                  ? ((constraints.maxWidth - 1040)
                          .clamp(32.0, double.infinity)) /
                      2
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
                          _PrioritySummaryGrid(
                            total: candidates.length,
                            highCount: highCount,
                            mediumCount: mediumCount,
                            lowCount: lowCount,
                            incompleteCount: incompleteCount,
                            isWide: isWide,
                          ),
                          if (eligibleCount > 0) ...[
                            const SizedBox(height: 10),
                            PriorityDistributionBar(
                              highCount: highCount,
                              mediumCount: mediumCount,
                              lowCount: lowCount,
                            ),
                          ],
                          const SizedBox(height: 16),
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              Text(
                                'Daftar Mahasiswa (${filtered.length})',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Urutan: Prioritas Tertinggi',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _searchController,
                            onChanged: (v) =>
                                setState(() => _searchQuery = v.trim()),
                            decoration: InputDecoration(
                              hintText: 'Cari nama atau NIM mahasiswa...',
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
                          title: 'Tidak ada mahasiswa yang cocok',
                          subtitle:
                              'Ubah kata kunci pencarian atau filter prioritas.',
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

class _PrioritySummaryGrid extends StatelessWidget {
  const _PrioritySummaryGrid({
    required this.total,
    required this.highCount,
    required this.mediumCount,
    required this.lowCount,
    required this.incompleteCount,
    required this.isWide,
  });

  final int total;
  final int highCount;
  final int mediumCount;
  final int lowCount;
  final int incompleteCount;
  final bool isWide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tiles = [
      _StatTile(
        label: 'Total Dimonitor',
        value: '$total',
        icon: Icons.groups_outlined,
        color: theme.colorScheme.primary,
      ),
      _StatTile(
        label: 'Prioritas Tinggi',
        value: '$highCount',
        icon: Icons.priority_high_rounded,
        color: const Color(0xFFDC2626),
      ),
      _StatTile(
        label: 'Prioritas Sedang',
        value: '$mediumCount',
        icon: Icons.trending_flat_rounded,
        color: const Color(0xFFD97706),
      ),
      _StatTile(
        label: 'Prioritas Rendah',
        value: '$lowCount',
        icon: Icons.check_circle_outline_rounded,
        color: const Color(0xFF15803D),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isWide)
          Row(
            children: [
              for (var i = 0; i < tiles.length; i++) ...[
                Expanded(child: tiles[i]),
                if (i < tiles.length - 1) const SizedBox(width: 10),
              ],
            ],
          )
        else
          Column(
            children: [
              Row(
                children: [
                  Expanded(child: tiles[0]),
                  const SizedBox(width: 8),
                  Expanded(child: tiles[1]),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: tiles[2]),
                  const SizedBox(width: 8),
                  Expanded(child: tiles[3]),
                ],
              ),
            ],
          ),
        if (incompleteCount > 0) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.info_outline,
                size: 15,
                color: AppTheme.secondaryColor,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '$incompleteCount mahasiswa belum dapat dihitung karena data belum lengkap.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: color),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
                      label: 'Tidak Dapat Dihitung',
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 11,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
