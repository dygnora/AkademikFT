import 'package:akademikft/domain/fuzzy/fuzzy_models.dart';
import 'package:akademikft/domain/fuzzy/tsukamoto_engine.dart';
import 'package:akademikft/domain/guidance/mentoring_guidance_helper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const engine = TsukamotoEngine();

  test('MentoringGuidanceHelper produces factual, non-judgmental guidance for high priority', () {
    final result = engine.evaluate(
      const FuzzyInput(gpa: 1.90, attendance: 55.0, selfEfficacy: 1.80),
    );
    final guidance = MentoringGuidanceHelper.build(result);

    expect(guidance.headline, contains('Prioritas Tinggi'));
    expect(guidance.contributingFactors.length, 3);
    expect(guidance.followUpSuggestions, isNotEmpty);
    expect(guidance.interpretation, contains('IPK'));
    expect(guidance.interpretation, contains('kehadiran'));
  });

  test('MentoringGuidanceHelper produces stable guidance for low priority', () {
    final result = engine.evaluate(
      const FuzzyInput(gpa: 3.84, attendance: 97.5, selfEfficacy: 3.45),
    );
    final guidance = MentoringGuidanceHelper.build(result);

    expect(guidance.headline, contains('Stabil'));
    expect(guidance.contributingFactors.length, 3);
    expect(guidance.followUpSuggestions.length, 1);
  });
}
