import '../domain/fuzzy/fuzzy_models.dart';

/// Snapshot of a completed Fuzzy Tsukamoto calculation stored locally.
class AnalysisHistoryRecord {
  const AnalysisHistoryRecord({
    required this.id,
    required this.respondentId,
    required this.respondentCode,
    required this.fullName,
    required this.nim,
    required this.gpa,
    required this.attendance,
    required this.selfEfficacy,
    required this.dimensionScores,
    required this.finalScore,
    this.priorityCategory,
    required this.configVersion,
    required this.isSimulationMode,
    required this.analyzedAt,
  });

  final String id;
  final String respondentId;
  final String respondentCode;
  final String fullName;
  final String nim;
  final double gpa;
  final double attendance;
  final double selfEfficacy;
  final Map<String, double> dimensionScores;
  final double finalScore;
  final PriorityCategory? priorityCategory;
  final String configVersion;
  final bool isSimulationMode;
  final DateTime analyzedAt;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'respondent_id': respondentId,
      'respondent_code': respondentCode,
      'full_name': fullName,
      'nim': nim,
      'gpa': gpa,
      'attendance': attendance,
      'self_efficacy': selfEfficacy,
      'dimension_scores': dimensionScores,
      'final_score': finalScore,
      'priority_category': priorityCategory?.name,
      'config_version': configVersion,
      'is_simulation_mode': isSimulationMode,
      'analyzed_at': analyzedAt.toIso8601String(),
    };
  }

  factory AnalysisHistoryRecord.fromJson(Map<String, dynamic> json) {
    final rawCategory = json['priority_category'] as String?;
    final rawDims = json['dimension_scores'] as Map<String, dynamic>? ?? {};
    return AnalysisHistoryRecord(
      id: json['id'] as String,
      respondentId: json['respondent_id'] as String,
      respondentCode: json['respondent_code'] as String,
      fullName: json['full_name'] as String,
      nim: json['nim'] as String,
      gpa: (json['gpa'] as num).toDouble(),
      attendance: (json['attendance'] as num).toDouble(),
      selfEfficacy: (json['self_efficacy'] as num).toDouble(),
      dimensionScores: {
        for (final entry in rawDims.entries)
          entry.key: (entry.value as num).toDouble(),
      },
      finalScore: (json['final_score'] as num).toDouble(),
      priorityCategory: rawCategory != null
          ? PriorityCategory.values.firstWhere(
              (c) => c.name == rawCategory,
              orElse: () => PriorityCategory.medium,
            )
          : null,
      configVersion: json['config_version'] as String,
      isSimulationMode: json['is_simulation_mode'] as bool? ?? true,
      analyzedAt: DateTime.parse(json['analyzed_at'] as String),
    );
  }
}
