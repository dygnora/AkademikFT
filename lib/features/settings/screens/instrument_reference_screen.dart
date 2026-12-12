import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../repositories/academic_data_repository.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/status_badge.dart';

/// Read-only reference screen showing the active Self-Efficacy instrument,
/// Likert options, and active questions grouped by dimension from Supabase.
class InstrumentReferenceScreen extends ConsumerWidget {
  const InstrumentReferenceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final refAsync = ref.watch(activeInstrumentReferenceProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Referensi Pertanyaan Self-Efficacy'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => ref.invalidate(activeInstrumentReferenceProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: refAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => EmptyStateView(
          icon: Icons.cloud_off_outlined,
          title: 'Gagal memuat instrumen',
          subtitle: '$err',
        ),
        data: (data) {
          if (data == null) {
            return const EmptyStateView(
              icon: Icons.quiz_outlined,
              title: 'Instrumen belum tersedia',
              subtitle:
                  'Belum ada instrumen kuesioner yang terdaftar pada database Supabase.',
            );
          }

          // Group questions by dimension preserving order.
          final grouped = <String, List<InstrumentQuestionRef>>{};
          for (final q in data.questions) {
            final key = (q.dimension != null && q.dimension!.isNotEmpty)
                ? q.dimension!
                : 'Pertanyaan Umum';
            grouped.putIfAbsent(key, () => []).add(q);
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 840),
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(activeInstrumentReferenceProvider);
                  await ref.read(activeInstrumentReferenceProvider.future);
                },
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                StatusBadge(
                                  label: 'Versi ${data.version}',
                                  color: theme.colorScheme.primary,
                                ),
                                StatusBadge(
                                  label:
                                      'Skala ${data.scaleType} 1–${data.scaleCount}',
                                  color: AppTheme.secondaryColor,
                                ),
                                StatusBadge(
                                  label: '${data.questions.length} Butir Aktif',
                                  color: const Color(0xFF15803D),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              data.name,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (data.referenceTitle != null &&
                                data.referenceTitle!.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                data.referenceTitle!,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                            if (data.referenceDoi != null &&
                                data.referenceDoi!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                'DOI: ${data.referenceDoi!}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (data.options.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Skala Pilihan Jawaban',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: data.options
                                    .map(
                                      (opt) => Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: theme.colorScheme
                                              .surfaceContainerHighest
                                              .withValues(alpha: 0.45),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          '${opt.scoreValue.toStringAsFixed(0)} = ${opt.label}',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    ...grouped.entries.map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.key,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                                const Divider(height: 18),
                                ...entry.value.map(
                                  (q) => Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        SizedBox(
                                          width: 52,
                                          child: Text(
                                            q.code,
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          child: Text(
                                            q.text,
                                            style: theme.textTheme.bodySmall,
                                          ),
                                        ),
                                        if (q.isReverseScored) ...[
                                          const SizedBox(width: 6),
                                          const StatusBadge(
                                            label: 'Reverse',
                                            color: AppTheme.secondaryColor,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
