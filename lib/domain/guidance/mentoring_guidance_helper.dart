import '../fuzzy/fuzzy_models.dart';

/// Structured, non-judgmental interpretation and follow-up guidance for Academic Advisors (PA),
/// derived strictly from observed indicators and Fuzzy Tsukamoto membership levels.
class MentoringGuidance {
  const MentoringGuidance({
    required this.headline,
    required this.interpretation,
    required this.contributingFactors,
    required this.followUpSuggestions,
  });

  final String headline;
  final String interpretation;
  final List<String> contributingFactors;
  final List<String> followUpSuggestions;
}

class MentoringGuidanceHelper {
  const MentoringGuidanceHelper._();

  static MentoringGuidance build(TsukamotoResult result) {
    final gpaLevel = _dominantLevel(result.gpaMembership);
    final attLevel = _dominantLevel(result.attendanceMembership);
    final effLevel = _dominantLevel(result.selfEfficacyMembership);

    final factors = <String>[
      'IPK (${result.input.gpa.toStringAsFixed(2)}) berada pada kecenderungan ${gpaLevel.label}.',
      'Kehadiran (${result.input.attendance.toStringAsFixed(1)}%) berada pada kecenderungan ${attLevel.label}.',
      'Academic Self-Efficacy (${result.input.selfEfficacy.toStringAsFixed(2)}) berada pada kecenderungan ${effLevel.label}.',
    ];

    final attentionAreas = <String>[];
    if (gpaLevel == FuzzyLevel.low) {
      attentionAreas.add('capaian IPK');
    } else if (gpaLevel == FuzzyLevel.medium) {
      attentionAreas.add('stabilitas IPK');
    }

    if (attLevel == FuzzyLevel.low) {
      attentionAreas.add('tingkat kehadiran');
    } else if (attLevel == FuzzyLevel.medium) {
      attentionAreas.add('konsistensi kehadiran');
    }

    if (effLevel == FuzzyLevel.low) {
      attentionAreas.add('keyakinan diri akademik');
    } else if (effLevel == FuzzyLevel.medium) {
      attentionAreas.add('penguatan keyakinan diri akademik');
    }

    final category = result.priorityCategory;
    final headline = switch (category) {
      PriorityCategory.high => 'Perlu Pendampingan Prioritas Tinggi',
      PriorityCategory.medium => 'Perlu Pemantauan Berkala',
      PriorityCategory.low || null => 'Kondisi Akademik Relatif Stabil',
    };

    final interpretation = switch (category) {
      PriorityCategory.high => attentionAreas.isNotEmpty
          ? 'Berdasarkan kombinasi data aktual, prioritas pendampingan tinggi dipengaruhi terutama oleh ${attentionAreas.join(', ')}. Hasil ini menjadi indikator awal agar Dosen PA dapat menjadwalkan diskusi lebih cepat.'
          : 'Berdasarkan kombinasi ketiga indikator, sistem menempatkan mahasiswa pada prioritas pendampingan tinggi sebagai bahan pertimbangan Dosen PA.',
      PriorityCategory.medium => attentionAreas.isNotEmpty
          ? 'Mahasiswa menunjukkan kondisi cukup baik pada sebagian indikator, namun terdapat ruang penguatan pada ${attentionAreas.join(', ')}. Pemantauan berkala dapat membantu menjaga perkembangan studi.'
          : 'Kombinasi indikator menunjukkan kondisi menengah. Pemantauan rutin saat sesi bimbingan akademik tetap disarankan.',
      PriorityCategory.low || null =>
        'Ketiga indikator akademik berada pada kondisi yang relatif baik dan seimbang berdasarkan data yang tercatat. Pendampingan rutin standar dapat tetap dilanjutkan sesuai jadwal prodi.',
    };

    final suggestions = <String>[];
    if (gpaLevel == FuzzyLevel.low || gpaLevel == FuzzyLevel.medium) {
      suggestions.add(
        'Pertimbangkan untuk meninjau beban SKS, mata kuliah yang menantang, dan strategi belajar pada semester berjalan.',
      );
    }
    if (attLevel == FuzzyLevel.low || attLevel == FuzzyLevel.medium) {
      suggestions.add(
        'Diskusikan pola kehadiran perkuliahan untuk mengetahui apakah terdapat kendala jadwal, kesehatan, atau non-akademik.',
      );
    }
    if (effLevel == FuzzyLevel.low || effLevel == FuzzyLevel.medium) {
      suggestions.add(
        'Ajak mahasiswa berdiskusi mengenai kepercayaan diri dalam menyelesaikan tugas, manajemen waktu, dan pemanfaatan konsultasi dosen.',
      );
    }
    if (suggestions.isEmpty) {
      suggestions.add(
        'Pertahankan komunikasi bimbingan rutin dan dorong mahasiswa menjaga konsistensi capaian studi.',
      );
    }

    return MentoringGuidance(
      headline: headline,
      interpretation: interpretation,
      contributingFactors: List.unmodifiable(factors),
      followUpSuggestions: List.unmodifiable(suggestions),
    );
  }

  static FuzzyLevel _dominantLevel(VariableMembership m) {
    if (m.low >= m.medium && m.low >= m.high) return FuzzyLevel.low;
    if (m.medium >= m.low && m.medium >= m.high) return FuzzyLevel.medium;
    return FuzzyLevel.high;
  }
}
