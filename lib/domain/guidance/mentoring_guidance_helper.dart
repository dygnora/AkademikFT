import '../fuzzy/fuzzy_models.dart';

/// Structured, non-judgmental interpretation and tiered follow-up guidance
/// for Academic Advisors (PA), grounded in actual student indicators and
/// academic advising / self-efficacy literature.
class MentoringGuidance {
  const MentoringGuidance({
    required this.subBandLabel,
    required this.urgencyFrame,
    required this.headline,
    required this.interpretation,
    required this.contributingFactors,
    required this.followUpSuggestions,
    required this.literatureBasis,
  });

  final String subBandLabel;
  final String urgencyFrame;
  final String headline;
  final String interpretation;
  final List<String> contributingFactors;
  final List<String> followUpSuggestions;
  final List<String> literatureBasis;
}

class MentoringGuidanceHelper {
  const MentoringGuidanceHelper._();

  static MentoringGuidance build(
    TsukamotoResult result, {
    Map<String, double> dimensionScores = const {},
  }) {
    final score = result.finalScore ?? 0.0;
    final gpa = result.input.gpa;
    final att = result.input.attendance;
    final eff = result.input.selfEfficacy;

    final gpaLevel = _dominantLevel(result.gpaMembership);
    final attLevel = _dominantLevel(result.attendanceMembership);
    final effLevel = _dominantLevel(result.selfEfficacyMembership);

    final factors = <String>[
      'IPK (${gpa.toStringAsFixed(2)}): kecenderungan ${gpaLevel.label}.',
      'Kehadiran (${att.toStringAsFixed(1)}%): kecenderungan ${attLevel.label}.',
      'Academic Self-Efficacy (${eff.toStringAsFixed(2)}): kecenderungan ${effLevel.label}.',
    ];

    // Identify lowest TIASS dimension factually if provided (PA/Admin view).
    String? lowestDimension;
    double? lowestDimScore;
    if (dimensionScores.isNotEmpty) {
      for (final entry in dimensionScores.entries) {
        if (lowestDimScore == null || entry.value < lowestDimScore) {
          lowestDimScore = entry.value;
          lowestDimension = entry.key;
        }
      }
      if (lowestDimension != null && lowestDimScore != null && lowestDimScore < 3.0) {
        factors.add(
          'Dimensi keyakinan diri terendah berada pada "$lowestDimension" (${lowestDimScore.toStringAsFixed(2)}).',
        );
      }
    }

    final band = _classifySubBand(score);
    final attentionAreas = _collectAttentionAreas(gpaLevel, attLevel, effLevel);
    final interpretation = _buildInterpretation(
      band: band,
      score: score,
      attentionAreas: attentionAreas,
      gpa: gpa,
      att: att,
      eff: eff,
    );

    final suggestions = _buildFollowUpSuggestions(
      band: band,
      gpa: gpa,
      att: att,
      eff: eff,
      gpaLevel: gpaLevel,
      attLevel: attLevel,
      effLevel: effLevel,
      lowestDimension: lowestDimension,
    );

    final literature = _buildLiteratureBasis(
      band: band,
      effLevel: effLevel,
      attLevel: attLevel,
    );

    return MentoringGuidance(
      subBandLabel: band.label,
      urgencyFrame: band.urgencyFrame,
      headline: band.headline,
      interpretation: interpretation,
      contributingFactors: List.unmodifiable(factors),
      followUpSuggestions: List.unmodifiable(suggestions),
      literatureBasis: List.unmodifiable(literature),
    );
  }

  static _ScoreSubBand _classifySubBand(double score) {
    if (score <= 15.0) {
      return const _ScoreSubBand(
        tier: _Tier.lowDeep,
        label: 'Sangat Stabil (0–15)',
        urgencyFrame: 'Tier 1 • Pemantauan Rutin & Pengayaan',
        headline: 'Kondisi Akademik Sangat Stabil',
      );
    }
    if (score <= 35.0) {
      return const _ScoreSubBand(
        tier: _Tier.lowBorder,
        label: 'Stabil dengan Catatan Ringan (15–35)',
        urgencyFrame: 'Tier 1 • Check-in Preventif',
        headline: 'Kondisi Baik dengan Ruang Penguatan Ringan',
      );
    }
    if (score <= 50.0) {
      return const _ScoreSubBand(
        tier: _Tier.mediumEarly,
        label: 'Transisi Awal (35–50)',
        urgencyFrame: 'Tier 2 Awal • Bimbingan Terarah',
        headline: 'Perlu Pemantauan Terarah',
      );
    }
    if (score <= 65.0) {
      return const _ScoreSubBand(
        tier: _Tier.mediumActive,
        label: 'Perlu Perhatian Aktif (50–65)',
        urgencyFrame: 'Tier 2 • Rencana Aksi Terukur',
        headline: 'Perlu Perhatian Aktif Berkala',
      );
    }
    if (score <= 82.0) {
      return const _ScoreSubBand(
        tier: _Tier.highUrgent,
        label: 'Prioritas Segera (65–82)',
        urgencyFrame: 'Tier 2–3 • Penjangkauan Proaktif PA',
        headline: 'Perlu Pendampingan Prioritas Segera',
      );
    }
    return const _ScoreSubBand(
      tier: _Tier.highIntensive,
      label: 'Prioritas Intensif (82–100)',
      urgencyFrame: 'Tier 3 • Pendampingan Intensif & Kolaboratif',
      headline: 'Perlu Pendampingan Intensif',
    );
  }

  static List<String> _collectAttentionAreas(
    FuzzyLevel gpaLevel,
    FuzzyLevel attLevel,
    FuzzyLevel effLevel,
  ) {
    final areas = <String>[];
    if (gpaLevel == FuzzyLevel.low) {
      areas.add('capaian IPK');
    } else if (gpaLevel == FuzzyLevel.medium) {
      areas.add('stabilitas IPK');
    }
    if (attLevel == FuzzyLevel.low) {
      areas.add('tingkat kehadiran');
    } else if (attLevel == FuzzyLevel.medium) {
      areas.add('konsistensi kehadiran');
    }
    if (effLevel == FuzzyLevel.low) {
      areas.add('keyakinan diri akademik');
    } else if (effLevel == FuzzyLevel.medium) {
      areas.add('penguatan keyakinan diri akademik');
    }
    return areas;
  }

  static String _buildInterpretation({
    required _ScoreSubBand band,
    required double score,
    required List<String> attentionAreas,
    required double gpa,
    required double att,
    required double eff,
  }) {
    final areasText = attentionAreas.join(', ');
    return switch (band.tier) {
      _Tier.lowDeep =>
        'Dengan skor ${score.toStringAsFixed(2)}, ketiga indikator (IPK ${gpa.toStringAsFixed(2)}, Kehadiran ${att.toStringAsFixed(1)}%, Self-Efficacy ${eff.toStringAsFixed(2)}) berada pada kondisi sangat baik dan seimbang. Tidak ada sinyal risiko mendesak.',
      _Tier.lowBorder => attentionAreas.isNotEmpty
          ? 'Skor ${score.toStringAsFixed(2)} masih tergolong prioritas rendah, namun mulai menyentuh area transisi pada $areasText. Pendekatan preventif ringan membantu menjaga performa tidak menurun.'
          : 'Skor ${score.toStringAsFixed(2)} berada pada kategori rendah dengan kondisi relatif stabil dan layak dipantau saat perwalian reguler.',
      _Tier.mediumEarly =>
        'Skor ${score.toStringAsFixed(2)} menunjukkan fase transisi awal ke prioritas sedang${attentionAreas.isNotEmpty ? ', terutama terkait $areasText' : ''}. Diskusi terarah lebih awal efektif mencegah penurunan performa lebih lanjut.',
      _Tier.mediumActive =>
        'Skor ${score.toStringAsFixed(2)} berada di paruh atas kategori sedang${attentionAreas.isNotEmpty ? ' karena $areasText berada di area yang perlu diperkuat' : ''}. Mahasiswa membutuhkan rencana tindak lanjut terstruktur bersama Dosen PA.',
      _Tier.highUrgent =>
        'Skor ${score.toStringAsFixed(2)} menandakan prioritas tinggi${attentionAreas.isNotEmpty ? ' yang didorong oleh $areasText' : ''}. Penjangkauan proaktif oleh Dosen PA disarankan sebelum akhir semester.',
      _Tier.highIntensive =>
        'Skor ${score.toStringAsFixed(2)} berada pada rentang tertinggi${attentionAreas.isNotEmpty ? ' akibat kombinasi $areasText' : ''}. Diperlukan pendampingan intensif dan terstruktur untuk mengidentifikasi hambatan studi secara menyeluruh.',
    };
  }

  static List<String> _buildFollowUpSuggestions({
    required _ScoreSubBand band,
    required double gpa,
    required double att,
    required double eff,
    required FuzzyLevel gpaLevel,
    required FuzzyLevel attLevel,
    required FuzzyLevel effLevel,
    String? lowestDimension,
  }) {
    final list = <String>[];

    // 1. Sub-band specific primary cadence (Tier 1 / Tier 2 / Tier 3 EWS)
    switch (band.tier) {
      case _Tier.lowDeep:
        list.add(
          'Apresiasi capaian studi saat perwalian rutin; dorong mahasiswa mengikuti pengayaan seperti asisten praktikum, riset dosen, atau kompetisi akademik.',
        );
      case _Tier.lowBorder:
        list.add(
          'Lakukan check-in singkat (5–10 menit) saat persetujuan KRS untuk memastikan tidak ada kendala tersembunyi pada mata kuliah semester berikutnya.',
        );
      case _Tier.mediumEarly:
        list.add(
          'Jadwalkan sesi bimbingan terarah 1-on-1 di awal/pertengahan semester dan evaluasi distribusi beban SKS agar tetap seimbang.',
        );
      case _Tier.mediumActive:
        list.add(
          'Tetapkan target perbaikan terukur bersama mahasiswa (mis. target nilai UTS/UAS dan kehadiran) serta pertimbangkan rujukan ke peer tutoring atau kelompok belajar.',
        );
      case _Tier.highUrgent:
        list.add(
          'Lakukan penjangkauan proaktif (hubungi mahasiswa untuk konsultasi tatap muka) guna memetakan mata kuliah bermasalah dan rencana perbaikan studi.',
        );
      case _Tier.highIntensive:
        list.add(
          'Terapkan pendampingan intensif berkala (tiap 2–3 minggu) dan koordinasikan dengan kaprodi atau layanan konseling kampus bila terdapat hambatan non-akademik yang memengaruhi studi.',
        );
    }

    // 2. Indicator-specific evidence-based recommendations
    if (gpa < 2.75 || gpaLevel != FuzzyLevel.high) {
      if (gpa < 2.50) {
        list.add(
          'Evaluasi riwayat mata kuliah dengan nilai rendah/mengulang dan pertimbangkan pembatasan atau penataan ulang SKS pada semester berjalan.',
        );
      } else if (gpaLevel == FuzzyLevel.medium) {
        list.add(
          'Tinjau strategi belajar pada mata kuliah inti agar IPK terdorong stabil di atas 3.00.',
        );
      }
    }

    if (att < 75.0) {
      list.add(
        'Konfirmasi alasan ketidakhadiran (< 75% berisiko terhadap syarat evaluasi/UAS); telusuri apakah ada kendala jadwal kerja, transportasi, atau kesehatan.',
      );
    } else if (att < 85.0 && attLevel != FuzzyLevel.high) {
      list.add(
        'Ingatkan mahasiswa untuk menjaga konsistensi kehadiran di atas 80% sebagai penyangga aman sebelum ujian akhir.',
      );
    }

    if (effLevel == FuzzyLevel.low || eff < 2.50) {
      list.add(
        'Terapkan pendekatan penguatan efikasi diri (Bandura): bantu memecah tugas besar menjadi target kecil yang mudah dicapai (mastery experience) serta hubungkan dengan mentor sebaya/kakak tingkat.',
      );
    } else if (effLevel == FuzzyLevel.medium) {
      list.add(
        'Berikan umpan balik positif yang spesifik atas progres tugas untuk memperkuat kepercayaan diri akademik mahasiswa.',
      );
    }

    if (lowestDimension != null && eff < 3.0) {
      list.add(
        'Fokuskan diskusi bimbingan pada aspek "$lowestDimension" karena memiliki rata-rata skor paling rendah di antara dimensi kuesioner.',
      );
    }

    return list;
  }

  static List<String> _buildLiteratureBasis({
    required _ScoreSubBand band,
    required FuzzyLevel effLevel,
    required FuzzyLevel attLevel,
  }) {
    final refs = <String>[
      'Model Intervensi Bertingkat / Early Warning System (MTSS/EWS & NACADA): membedakan dukungan preventif (Tier 1), bimbingan terarah (Tier 2), hingga pendampingan intensif lintas unit (Tier 3).',
    ];
    if (effLevel != FuzzyLevel.high) {
      refs.add(
        'Social Cognitive Theory (Bandura) & TIASS (Darmayanti et al., 2024): efikasi diri akademik memengaruhi ketekunan belajar dan dapat ditingkatkan lewat pengalaman keberhasilan bertahap, teladan sebaya, serta umpan balik konstruktif.',
      );
    }
    if (attLevel != FuzzyLevel.high) {
      refs.add(
        'Literatur Kehadiran & Retensi Mahasiswa: penurunan kehadiran merupakan indikator dini (early flag) keterlibatan belajar sebelum nilai akhir semester turun.',
      );
    }
    return refs;
  }

  static FuzzyLevel _dominantLevel(VariableMembership m) {
    if (m.low >= m.medium && m.low >= m.high) return FuzzyLevel.low;
    if (m.medium >= m.low && m.medium >= m.high) return FuzzyLevel.medium;
    return FuzzyLevel.high;
  }
}

enum _Tier {
  lowDeep,
  lowBorder,
  mediumEarly,
  mediumActive,
  highUrgent,
  highIntensive,
}

class _ScoreSubBand {
  const _ScoreSubBand({
    required this.tier,
    required this.label,
    required this.urgencyFrame,
    required this.headline,
  });

  final _Tier tier;
  final String label;
  final String urgencyFrame;
  final String headline;
}
