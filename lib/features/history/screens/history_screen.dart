import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/formatters.dart';
import '../../../domain/fuzzy/fuzzy_models.dart';
import '../../../repositories/analysis_history_repository.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/status_badge.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final records = ref.watch(analysisHistoryProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Analisis Lokal'),
        actions: [
          if (records.isNotEmpty)
            IconButton(
              tooltip: 'Hapus semua riwayat lokal',
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Hapus Riwayat Lokal?'),
                    content: const Text(
                      'Seluruh snapshot analisis yang tersimpan di perangkat ini akan dihapus.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        child: const Text('Batal'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        child: const Text('Hapus'),
                      ),
                    ],
                  ),
                );
                if (confirmed == true) {
                  await ref.read(analysisHistoryProvider.notifier).clearAll();
                }
              },
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: records.isEmpty
          ? const EmptyStateView(
              icon: Icons.history_toggle_off,
              title: 'Belum ada riwayat tersimpan',
              subtitle:
                  'Buka detail perhitungan responden yang siap hitung, lalu tekan '
                  '"Simpan Snapshot ke Riwayat Lokal".',
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 840),
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
              itemCount: records.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final r = records[index];
                final cat = r.priorityCategory;
                final color = switch (cat) {
                  PriorityCategory.high => const Color(0xFFDC2626),
                  PriorityCategory.medium => const Color(0xFFD97706),
                  PriorityCategory.low => const Color(0xFF15803D),
                  null => theme.colorScheme.primary,
                };
                return Card(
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
                                    r.fullName,
                                    style:
                                        theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    'NIM ${r.nim} • ${AppFormatters.formatDateTime(r.analyzedAt)}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            StatusBadge(
                              label: cat != null
                                  ? 'Z* ${AppFormatters.formatScore(r.finalScore)} • ${cat.label}'
                                  : 'Z* ${AppFormatters.formatScore(r.finalScore)}',
                              color: color,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'IPK: ${AppFormatters.formatGpa(r.gpa)}  •  '
                          'Kehadiran: ${AppFormatters.formatAttendance(r.attendance)}  •  '
                          'Self-Efficacy: ${AppFormatters.formatSelfEfficacy(r.selfEfficacy)}',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Konfigurasi: ${r.configVersion}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
                ),
              ),
            ),
    );
  }
}
