import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/app_constants.dart';
import '../domain/fuzzy/fuzzy_models.dart';
import '../domain/fuzzy/tsukamoto_config.dart';
import '../domain/fuzzy/tsukamoto_engine.dart';
import '../models/respondent_analysis_candidate.dart';
import '../services/supabase_service.dart';

/// Pure helper result for Self-Efficacy scoring from questionnaire items.
class SelfEfficacyComputation {
  const SelfEfficacyComputation({
    required this.averageScore,
    required this.dimensionScores,
    required this.answeredCount,
    required this.totalActiveQuestions,
  });

  final double? averageScore;
  final Map<String, double> dimensionScores;
  final int answeredCount;
  final int totalActiveQuestions;
}

/// Computes Academic Self-Efficacy score (1.00–4.00) and per-dimension averages,
/// respecting `is_reverse_scored` and `answer_options.score_value`.
SelfEfficacyComputation computeSelfEfficacyScore({
  required List<Map<String, dynamic>> activeQuestions,
  required List<Map<String, dynamic>> answerOptions,
  required List<Map<String, dynamic>> answers,
}) {
  if (activeQuestions.isEmpty || answerOptions.isEmpty) {
    return SelfEfficacyComputation(
      averageScore: null,
      dimensionScores: const {},
      answeredCount: 0,
      totalActiveQuestions: activeQuestions.length,
    );
  }

  final optionScoreById = <String, double>{};
  var minScore = double.infinity;
  var maxScore = double.negativeInfinity;

  for (final opt in answerOptions) {
    final id = opt['id'] as String;
    final score = (opt['score_value'] as num).toDouble();
    optionScoreById[id] = score;
    if (score < minScore) minScore = score;
    if (score > maxScore) maxScore = score;
  }

  final answerOptionByQuestionId = <String, String>{};
  for (final ans in answers) {
    final qId = ans['question_id'] as String;
    final oId = ans['answer_option_id'] as String;
    answerOptionByQuestionId[qId] = oId;
  }

  var totalScore = 0.0;
  var answeredCount = 0;
  final dimSums = <String, double>{};
  final dimCounts = <String, int>{};

  for (final q in activeQuestions) {
    final qId = q['id'] as String;
    final isReverse = q['is_reverse_scored'] as bool? ?? false;
    final dimension = (q['dimension'] as String?)?.trim();
    final selectedOptId = answerOptionByQuestionId[qId];
    final rawScore =
        selectedOptId != null ? optionScoreById[selectedOptId] : null;

    if (rawScore != null) {
      final effective =
          isReverse ? (maxScore + minScore) - rawScore : rawScore;
      totalScore += effective;
      answeredCount++;

      if (dimension != null && dimension.isNotEmpty) {
        dimSums[dimension] = (dimSums[dimension] ?? 0.0) + effective;
        dimCounts[dimension] = (dimCounts[dimension] ?? 0) + 1;
      }
    }
  }

  final dimAverages = <String, double>{};
  for (final entry in dimSums.entries) {
    final count = dimCounts[entry.key] ?? 0;
    if (count > 0) {
      dimAverages[entry.key] = entry.value / count;
    }
  }

  final average = answeredCount > 0 ? totalScore / answeredCount : null;

  return SelfEfficacyComputation(
    averageScore: average,
    dimensionScores: Map.unmodifiable(dimAverages),
    answeredCount: answeredCount,
    totalActiveQuestions: activeQuestions.length,
  );
}

/// Read-only repository fetching AkademikQ data from shared Supabase tables/views.
class AcademicDataRepository {
  AcademicDataRepository(this._client, {TsukamotoEngine? engine})
      : _engine = engine ?? const TsukamotoEngine();

  final SupabaseClient _client;
  final TsukamotoEngine _engine;

  Future<List<RespondentAnalysisCandidate>> fetchAllCandidates({
    TsukamotoConfig? config,
  }) async {
    final cfg = config ?? TsukamotoConfig.simulationDraft;

    // Fetch respondent summaries & master lookup tables in parallel.
    final results = await Future.wait([
      _client.from('v_respondent_research_data').select(),
      _client.from('study_programs').select('id, name'),
      _client.from('concentrations').select('id, name'),
      _client.from('questions').select(
            'id, instrument_id, dimension, is_reverse_scored, is_active',
          ),
      _client.from('answer_options').select('id, instrument_id, score_value'),
      _client.from('assessment_answers').select(
            'submission_id, question_id, answer_option_id',
          ),
    ]);

    final summaryRows = results[0];
    final programRows = results[1];
    final concRows = results[2];
    final questionRows = results[3];
    final optionRows = results[4];
    final answerRows = results[5];

    final programNameById = {
      for (final p in programRows) p['id'] as String: p['name'] as String,
    };
    final concNameById = {
      for (final c in concRows) c['id'] as String: c['name'] as String,
    };

    // Group active questions and answer options by instrument_id.
    final questionsByInstrument = <String, List<Map<String, dynamic>>>{};
    for (final q in questionRows) {
      final isActive = q['is_active'] as bool? ?? true;
      if (!isActive) continue;
      final instId = q['instrument_id'] as String;
      questionsByInstrument.putIfAbsent(instId, () => []).add(q);
    }

    final optionsByInstrument = <String, List<Map<String, dynamic>>>{};
    for (final o in optionRows) {
      final instId = o['instrument_id'] as String;
      optionsByInstrument.putIfAbsent(instId, () => []).add(o);
    }

    final answersBySubmission = <String, List<Map<String, dynamic>>>{};
    for (final a in answerRows) {
      final subId = a['submission_id'] as String;
      answersBySubmission.putIfAbsent(subId, () => []).add(a);
    }

    final candidates = <RespondentAnalysisCandidate>[];
    for (final row in summaryRows) {
      final respondentId = row['respondent_id'] as String;
      final studyProgramId = row['study_program_id'] as String;
      final concentrationId = row['concentration_id'] as String;
      final submissionId = row['assessment_submission_id'] as String?;
      final instrumentId = row['instrument_id'] as String?;
      final gpa = (row['gpa'] as num?)?.toDouble();
      final rawAssessmentStatus = row['assessment_status'] as String?;
      final assessmentStatus = rawAssessmentStatus != null
          ? AssessmentStatus.fromDb(rawAssessmentStatus)
          : null;
      final completedSemesters = row['completed_semesters'] as int? ?? 0;
      final attendanceAverage =
          (row['attendance_average'] as num?)?.toDouble();
      final attendanceStatus = AttendanceStatus.fromDb(
        row['attendance_completion_status'] as String? ?? 'NOT_STARTED',
      );

      final activeQuestions = instrumentId != null
          ? (questionsByInstrument[instrumentId] ?? const [])
          : const <Map<String, dynamic>>[];
      final options = instrumentId != null
          ? (optionsByInstrument[instrumentId] ?? const [])
          : const <Map<String, dynamic>>[];
      final answers = submissionId != null
          ? (answersBySubmission[submissionId] ?? const [])
          : const <Map<String, dynamic>>[];

      final efficacyCalc = computeSelfEfficacyScore(
        activeQuestions: activeQuestions,
        answerOptions: options,
        answers: answers,
      );

      final issues = _validateCandidate(
        gpa: gpa,
        assessmentStatus: assessmentStatus,
        completedSemesters: completedSemesters,
        attendanceAverage: attendanceAverage,
        attendanceStatus: attendanceStatus,
        efficacyCalc: efficacyCalc,
      );

      TsukamotoResult? tsukamotoResult;
      if (issues.isEmpty) {
        tsukamotoResult = _engine.evaluate(
          FuzzyInput(
            gpa: gpa!,
            attendance: attendanceAverage!,
            selfEfficacy: efficacyCalc.averageScore!,
          ),
          config: cfg,
        );
      }

      candidates.add(
        RespondentAnalysisCandidate(
          respondentId: respondentId,
          respondentCode: row['respondent_code'] as String,
          fullName: row['full_name'] as String,
          nim: row['nim'] as String,
          classType: ClassType.fromDb(row['class_type'] as String),
          cohortYear: row['cohort_year'] as int,
          studyProgramId: studyProgramId,
          studyProgramName: programNameById[studyProgramId] ?? '-',
          concentrationId: concentrationId,
          concentrationName: concNameById[concentrationId] ?? '-',
          assessmentSubmissionId: submissionId,
          instrumentId: instrumentId,
          gpa: gpa,
          assessmentStatus: assessmentStatus,
          completedSemesters: completedSemesters,
          attendanceAverage: attendanceAverage,
          attendanceCompletionStatus: attendanceStatus,
          selfEfficacyScore: efficacyCalc.averageScore,
          dimensionScores: efficacyCalc.dimensionScores,
          answeredQuestionsCount: efficacyCalc.answeredCount,
          totalActiveQuestionsCount: efficacyCalc.totalActiveQuestions,
          eligibilityIssues: List.unmodifiable(issues),
          tsukamotoResult: tsukamotoResult,
        ),
      );
    }

    candidates.sort((a, b) => a.fullName.compareTo(b.fullName));
    return candidates;
  }

  /// Looks up a single student by exact NIM via the `SECURITY DEFINER` RPC
  /// `lookup_student_tsukamoto_by_nim`, allowing unauthenticated student access
  /// without exposing the full respondent list.
  Future<RespondentAnalysisCandidate?> fetchCandidateByNim(
    String nim, {
    TsukamotoConfig? config,
  }) async {
    final trimmed = nim.trim();
    if (trimmed.isEmpty) return null;

    final cfg = config ?? TsukamotoConfig.simulationDraft;
    final raw = await _client.rpc(
      'lookup_student_tsukamoto_by_nim',
      params: {'p_nim': trimmed},
    );
    if (raw == null) return null;

    final row = Map<String, dynamic>.from(raw as Map);
    final gpa = (row['gpa'] as num?)?.toDouble();
    final rawAssessmentStatus = row['assessment_status'] as String?;
    final assessmentStatus = rawAssessmentStatus != null
        ? AssessmentStatus.fromDb(rawAssessmentStatus)
        : null;
    final completedSemesters = row['completed_semesters'] as int? ?? 0;
    final attendanceAverage = (row['attendance_average'] as num?)?.toDouble();
    final attendanceStatus = AttendanceStatus.fromDb(
      row['attendance_completion_status'] as String? ?? 'NOT_STARTED',
    );
    final selfEfficacyScore = (row['self_efficacy_score'] as num?)?.toDouble();
    final rawDims = row['dimension_scores'] as Map<String, dynamic>? ?? {};
    final dimensionScores = <String, double>{
      for (final entry in rawDims.entries)
        entry.key: (entry.value as num).toDouble(),
    };
    final answeredCount = row['answered_questions_count'] as int? ?? 0;
    final totalActiveQuestions =
        row['total_active_questions_count'] as int? ?? 0;

    final efficacyCalc = SelfEfficacyComputation(
      averageScore: selfEfficacyScore,
      dimensionScores: Map.unmodifiable(dimensionScores),
      answeredCount: answeredCount,
      totalActiveQuestions: totalActiveQuestions,
    );

    final issues = _validateCandidate(
      gpa: gpa,
      assessmentStatus: assessmentStatus,
      completedSemesters: completedSemesters,
      attendanceAverage: attendanceAverage,
      attendanceStatus: attendanceStatus,
      efficacyCalc: efficacyCalc,
    );

    TsukamotoResult? tsukamotoResult;
    if (issues.isEmpty) {
      tsukamotoResult = _engine.evaluate(
        FuzzyInput(
          gpa: gpa!,
          attendance: attendanceAverage!,
          selfEfficacy: selfEfficacyScore!,
        ),
        config: cfg,
      );
    }

    return RespondentAnalysisCandidate(
      respondentId: row['respondent_id'] as String,
      respondentCode: row['respondent_code'] as String,
      fullName: row['full_name'] as String,
      nim: row['nim'] as String,
      classType: ClassType.fromDb(row['class_type'] as String),
      cohortYear: row['cohort_year'] as int,
      studyProgramId: row['study_program_id'] as String,
      studyProgramName: row['study_program_name'] as String? ?? '-',
      concentrationId: row['concentration_id'] as String,
      concentrationName: row['concentration_name'] as String? ?? '-',
      assessmentSubmissionId: row['assessment_submission_id'] as String?,
      instrumentId: row['instrument_id'] as String?,
      gpa: gpa,
      assessmentStatus: assessmentStatus,
      completedSemesters: completedSemesters,
      attendanceAverage: attendanceAverage,
      attendanceCompletionStatus: attendanceStatus,
      selfEfficacyScore: selfEfficacyScore,
      dimensionScores: Map.unmodifiable(dimensionScores),
      answeredQuestionsCount: answeredCount,
      totalActiveQuestionsCount: totalActiveQuestions,
      eligibilityIssues: List.unmodifiable(issues),
      tsukamotoResult: tsukamotoResult,
    );
  }

  List<String> _validateCandidate({
    required double? gpa,
    required AssessmentStatus? assessmentStatus,
    required int completedSemesters,
    required double? attendanceAverage,
    required AttendanceStatus attendanceStatus,
    required SelfEfficacyComputation efficacyCalc,
  }) {
    final issues = <String>[];

    if (assessmentStatus == null) {
      issues.add('Asesmen self-efficacy & IPK belum diisi.');
    } else if (!assessmentStatus.isSubmittedOrLocked) {
      issues.add(
        'Status asesmen masih ${assessmentStatus.dbValue} (harus SUBMITTED/LOCKED).',
      );
    }

    if (gpa == null ||
        gpa < AppConstants.minGpa ||
        gpa > AppConstants.maxGpa) {
      issues.add('IPK belum tersedia atau di luar rentang 0.00–4.00.');
    }

    if (attendanceStatus != AttendanceStatus.complete ||
        completedSemesters < 4) {
      issues.add(
        'Kehadiran belum genap 4 semester ($completedSemesters/4 semester lengkap).',
      );
    } else if (attendanceAverage == null ||
        attendanceAverage < AppConstants.minAttendanceScore ||
        attendanceAverage > AppConstants.maxAttendanceScore) {
      issues.add('Rata-rata kehadiran belum tersedia atau tidak valid.');
    }

    if (efficacyCalc.totalActiveQuestions == 0) {
      issues.add('Butir pertanyaan instrumen tidak ditemukan.');
    } else if (efficacyCalc.answeredCount < efficacyCalc.totalActiveQuestions) {
      issues.add(
        'Jawaban kuesioner belum lengkap (${efficacyCalc.answeredCount}/${efficacyCalc.totalActiveQuestions} item).',
      );
    } else if (efficacyCalc.averageScore == null ||
        efficacyCalc.averageScore! < AppConstants.minSelfEfficacy ||
        efficacyCalc.averageScore! > AppConstants.maxSelfEfficacy) {
      issues.add('Skor Academic Self-Efficacy tidak valid (harus 1.00–4.00).');
    }

    return issues;
  }

  /// Fetches the active self-efficacy instrument, answer options, and active
  /// questions from Supabase for read-only reference in Settings.
  Future<InstrumentReferenceData?> fetchActiveInstrumentReference() async {
    var instRow = await _client
        .from('instruments')
        .select()
        .eq('is_active', true)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();

    instRow ??= await _client
        .from('instruments')
        .select()
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();

    if (instRow == null) return null;

    final instId = instRow['id'] as String;
    final results = await Future.wait([
      _client
          .from('answer_options')
          .select('option_label, score_value, option_order')
          .eq('instrument_id', instId)
          .order('option_order', ascending: true),
      _client
          .from('questions')
          .select(
            'question_code, question_text, dimension, question_order, is_reverse_scored',
          )
          .eq('instrument_id', instId)
          .eq('is_active', true)
          .order('question_order', ascending: true),
    ]);

    final options = results[0]
        .map(
          (o) => InstrumentOptionRef(
            label: o['option_label'] as String,
            scoreValue: (o['score_value'] as num).toDouble(),
            order: o['option_order'] as int,
          ),
        )
        .toList();

    final questions = results[1]
        .map(
          (q) => InstrumentQuestionRef(
            code: q['question_code'] as String,
            text: q['question_text'] as String,
            dimension: (q['dimension'] as String?)?.trim(),
            order: q['question_order'] as int,
            isReverseScored: q['is_reverse_scored'] as bool? ?? false,
          ),
        )
        .toList();

    return InstrumentReferenceData(
      name: instRow['name'] as String,
      version: instRow['version'] as String,
      referenceTitle: instRow['reference_title'] as String?,
      referenceDoi: instRow['reference_doi'] as String?,
      scaleType: instRow['scale_type'] as String? ?? 'Likert',
      scaleCount: instRow['scale_count'] as int? ?? 4,
      options: List.unmodifiable(options),
      questions: List.unmodifiable(questions),
    );
  }
}

class InstrumentOptionRef {
  const InstrumentOptionRef({
    required this.label,
    required this.scoreValue,
    required this.order,
  });

  final String label;
  final double scoreValue;
  final int order;
}

class InstrumentQuestionRef {
  const InstrumentQuestionRef({
    required this.code,
    required this.text,
    this.dimension,
    required this.order,
    required this.isReverseScored,
  });

  final String code;
  final String text;
  final String? dimension;
  final int order;
  final bool isReverseScored;
}

class InstrumentReferenceData {
  const InstrumentReferenceData({
    required this.name,
    required this.version,
    this.referenceTitle,
    this.referenceDoi,
    required this.scaleType,
    required this.scaleCount,
    required this.options,
    required this.questions,
  });

  final String name;
  final String version;
  final String? referenceTitle;
  final String? referenceDoi;
  final String scaleType;
  final int scaleCount;
  final List<InstrumentOptionRef> options;
  final List<InstrumentQuestionRef> questions;
}

final academicDataRepositoryProvider = Provider<AcademicDataRepository>((ref) {
  return AcademicDataRepository(ref.watch(supabaseClientProvider));
});

final candidatesProvider =
    FutureProvider<List<RespondentAnalysisCandidate>>((ref) async {
  return ref.read(academicDataRepositoryProvider).fetchAllCandidates();
});

final activeInstrumentReferenceProvider =
    FutureProvider<InstrumentReferenceData?>((ref) async {
  return ref.read(academicDataRepositoryProvider).fetchActiveInstrumentReference();
});
