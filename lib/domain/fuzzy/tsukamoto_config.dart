import 'fuzzy_models.dart';
import 'membership_function.dart';

/// Membership function triple (Low, Medium, High) for one input variable.
class VariableFuzzySets {
  const VariableFuzzySets({
    required this.variableName,
    required this.domainLabel,
    required this.low,
    required this.medium,
    required this.high,
  });

  final String variableName;
  final String domainLabel;
  final MembershipFunction low;
  final MembershipFunction medium;
  final MembershipFunction high;

  VariableMembership fuzzify(double x) {
    return VariableMembership(
      low: low.evaluate(x),
      medium: medium.evaluate(x),
      high: high.evaluate(x),
    );
  }
}

/// Centralized, versioned configuration for the Fuzzy Tsukamoto model.
///
/// IMPORTANT SCIENTIFIC NOTE:
/// The default [simulationDraft] parameters, 27 rule consequents, and output
/// thresholds are PRELIMINARY SIMULATION VALUES ONLY. They have NOT been
/// scientifically validated by literature review or academic advisor (pakar)
/// consultation. Update these values once expert validation is finalized.
class TsukamotoConfig {
  const TsukamotoConfig({
    required this.configVersion,
    required this.isSimulationMode,
    required this.validationNote,
    required this.gpaSets,
    required this.attendanceSets,
    required this.selfEfficacySets,
    required this.lowPriorityConsequent,
    required this.highPriorityConsequent,
    required this.rules,
    this.outputThresholds,
  });

  final String configVersion;
  final bool isSimulationMode;
  final String validationNote;
  final VariableFuzzySets gpaSets;
  final VariableFuzzySets attendanceSets;
  final VariableFuzzySets selfEfficacySets;
  final MonotonicConsequentMF lowPriorityConsequent;
  final MonotonicConsequentMF highPriorityConsequent;
  final List<TsukamotoRule> rules;
  final OutputThresholds? outputThresholds;

  MonotonicConsequentMF consequentFor(OutputConsequent consequent) {
    return switch (consequent) {
      OutputConsequent.lowPriority => lowPriorityConsequent,
      OutputConsequent.highPriority => highPriorityConsequent,
    };
  }

  /// Preliminary simulation configuration (`DRAFT / SIMULATION ONLY`).
  ///
  /// TODO(research): Replace curve boundaries, rule consequents, and category
  /// thresholds after literature review and lecturer/expert validation.
  static final TsukamotoConfig simulationDraft = TsukamotoConfig(
    configVersion: 'v0.1-simulasi',
    isSimulationMode: true,
    validationNote:
        'Parameter kurva, 27 aturan, dan batas kategori masih bersifat simulasi awal '
        'dan belum divalidasi secara ilmiah oleh pakar/dosen.',
    // TODO(research-gpa): Validate GPA boundaries with academic advising literature/experts.
    gpaSets: const VariableFuzzySets(
      variableName: 'IPK',
      domainLabel: '0.00 – 4.00',
      low: LeftShoulderMF(flatEnd: 2.25, zeroStart: 2.75),
      medium: TriangularMF(left: 2.25, peak: 3.00, right: 3.50),
      high: RightShoulderMF(zeroEnd: 3.25, flatStart: 3.60),
    ),
    // TODO(research-attendance): Validate Attendance boundaries with institutional/literature evidence.
    attendanceSets: const VariableFuzzySets(
      variableName: 'Kehadiran',
      domainLabel: '0 – 100%',
      low: LeftShoulderMF(flatEnd: 60.0, zeroStart: 75.0),
      medium: TriangularMF(left: 65.0, peak: 77.5, right: 90.0),
      high: RightShoulderMF(zeroEnd: 80.0, flatStart: 92.0),
    ),
    // TODO(research-efficacy): Validate Self-Efficacy boundaries against TIASS 16-item adaptation.
    selfEfficacySets: const VariableFuzzySets(
      variableName: 'Academic Self-Efficacy',
      domainLabel: '1.00 – 4.00',
      low: LeftShoulderMF(flatEnd: 1.75, zeroStart: 2.50),
      medium: TriangularMF(left: 2.00, peak: 2.75, right: 3.25),
      high: RightShoulderMF(zeroEnd: 3.00, flatStart: 3.50),
    ),
    // Two monotonic consequents on 0–100 domain as required by Fuzzy Tsukamoto.
    lowPriorityConsequent: const MonotonicDecreasingMF(
      minDomain: 0.0,
      maxDomain: 100.0,
    ),
    highPriorityConsequent: const MonotonicIncreasingMF(
      minDomain: 0.0,
      maxDomain: 100.0,
    ),
    // TODO(research-thresholds): Validate final Z* classification thresholds.
    outputThresholds: const OutputThresholds(
      lowMaxInclusive: 35.0,
      mediumMaxInclusive: 65.0,
    ),
    rules: _buildSimulationRules(),
  );

  /// Generates the complete 27 (3 × 3 × 3) antecedent combinations.
  ///
  /// Preliminary simulation mapping: each `Rendah` antecedent contributes 2 risk
  /// points, `Sedang` contributes 1 risk point, `Tinggi` contributes 0 points.
  /// Total risk >= 3 maps to `highPriority`, otherwise `lowPriority`.
  /// TODO(research-rules): Review and adjust each rule consequent with experts.
  static List<TsukamotoRule> _buildSimulationRules() {
    final rules = <TsukamotoRule>[];
    var number = 1;
    for (final gpa in FuzzyLevel.values) {
      for (final att in FuzzyLevel.values) {
        for (final eff in FuzzyLevel.values) {
          final riskScore =
              _riskPoints(gpa) + _riskPoints(att) + _riskPoints(eff);
          final consequent = riskScore >= 3
              ? OutputConsequent.highPriority
              : OutputConsequent.lowPriority;
          rules.add(
            TsukamotoRule(
              ruleNumber: number++,
              gpaLevel: gpa,
              attendanceLevel: att,
              selfEfficacyLevel: eff,
              consequent: consequent,
              rationale: 'Simulasi awal (skor risiko komposit = $riskScore/6)',
            ),
          );
        }
      }
    }
    return List.unmodifiable(rules);
  }

  static int _riskPoints(FuzzyLevel level) {
    return switch (level) {
      FuzzyLevel.low => 2,
      FuzzyLevel.medium => 1,
      FuzzyLevel.high => 0,
    };
  }
}
