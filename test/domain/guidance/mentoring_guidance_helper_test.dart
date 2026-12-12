import 'package:akademikft/domain/fuzzy/fuzzy_models.dart';
import 'package:akademikft/domain/fuzzy/tsukamoto_engine.dart';
import 'package:akademikft/domain/guidance/mentoring_guidance_helper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const engine = TsukamotoEngine();

  test('distinguishes deep-low (0-15) from border-low (15-35) guidance', () {
    final deepLow = engine.evaluate(
      const FuzzyInput(gpa: 3.90, attendance: 98.0, selfEfficacy: 3.90),
    );
    final borderLow = engine.evaluate(
      const FuzzyInput(gpa: 3.84, attendance: 97.5, selfEfficacy: 3.13),
    );

    final gDeep = MentoringGuidanceHelper.build(deepLow);
    final gBorder = MentoringGuidanceHelper.build(borderLow);

    expect(gDeep.subBandLabel, contains('0–15'));
    expect(gBorder.subBandLabel, contains('15–35'));
    expect(gDeep.followUpSuggestions.first, isNot(gBorder.followUpSuggestions.first));
  });

  test('distinguishes urgent-high (65-82) from intensive-high (82-100) guidance', () {
    final intensiveHigh = engine.evaluate(
      const FuzzyInput(gpa: 1.50, attendance: 45.0, selfEfficacy: 1.25),
    );
    final urgentHigh = engine.evaluate(
      const FuzzyInput(gpa: 2.20, attendance: 60.0, selfEfficacy: 2.20),
    );

    final gIntensive = MentoringGuidanceHelper.build(intensiveHigh);
    final gUrgent = MentoringGuidanceHelper.build(
      urgentHigh,
      dimensionScores: const {
        'Interaksi Lingkungan Kampus': 3.2,
        'Keseimbangan Kuliah & Pribadi': 2.2,
      },
    );

    expect(gIntensive.subBandLabel, contains('82–100'));
    expect(gUrgent.subBandLabel, contains('65–82'));
    expect(
      gUrgent.contributingFactors.any((f) => f.contains('Keseimbangan Kuliah & Pribadi')),
      isTrue,
    );
    expect(gIntensive.followUpSuggestions.first, isNot(gUrgent.followUpSuggestions.first));
  });

  test('student audience uses natural direct "Anda" phrasing without KRS/SKS terms', () {
    final res = engine.evaluate(
      const FuzzyInput(gpa: 2.20, attendance: 60.0, selfEfficacy: 2.20),
    );
    final studentGuidance = MentoringGuidanceHelper.build(
      res,
      isStudentAudience: true,
    );

    expect(studentGuidance.interpretation, contains('Anda'));
    expect(
      studentGuidance.followUpSuggestions.any((s) => s.contains('Anda')),
      isTrue,
    );
    expect(
      studentGuidance.followUpSuggestions.any(
        (s) => s.contains('KRS') || s.contains('SKS'),
      ),
      isFalse,
    );
  });
}
