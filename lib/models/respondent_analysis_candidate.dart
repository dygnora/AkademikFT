import '../core/constants/app_constants.dart';
import '../domain/fuzzy/fuzzy_models.dart';

/// Combined respondent academic data + strict eligibility validation for Fuzzy Tsukamoto.
class RespondentAnalysisCandidate {
  const RespondentAnalysisCandidate({
    required this.respondentId,
    required this.respondentCode,
    required this.fullName,
    required this.nim,
    required this.classType,
    required this.cohortYear,
    required this.studyProgramId,
    required this.studyProgramName,
    required this.concentrationId,
    required this.concentrationName,
    this.assessmentSubmissionId,
    this.instrumentId,
    this.gpa,
    this.assessmentStatus,
    required this.completedSemesters,
    this.attendanceAverage,
    required this.attendanceCompletionStatus,
    this.selfEfficacyScore,
    this.dimensionScores = const {},
    this.answeredQuestionsCount = 0,
    this.totalActiveQuestionsCount = 0,
    required this.eligibilityIssues,
    this.tsukamotoResult,
  });

  final String respondentId;
  final String respondentCode;
  final String fullName;
  final String nim;
  final ClassType classType;
  final int cohortYear;
  final String studyProgramId;
  final String studyProgramName;
  final String concentrationId;
  final String concentrationName;

  final String? assessmentSubmissionId;
  final String? instrumentId;
  final double? gpa;
  final AssessmentStatus? assessmentStatus;

  final int completedSemesters;
  final double? attendanceAverage;
  final AttendanceStatus attendanceCompletionStatus;

  final double? selfEfficacyScore;
  final Map<String, double> dimensionScores;
  final int answeredQuestionsCount;
  final int totalActiveQuestionsCount;

  final List<String> eligibilityIssues;
  final TsukamotoResult? tsukamotoResult;

  bool get isEligibleForTsukamoto => eligibilityIssues.isEmpty;
}
