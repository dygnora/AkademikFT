import 'package:akademikft/domain/fuzzy/fuzzy_models.dart';
import 'package:akademikft/domain/fuzzy/membership_function.dart';
import 'package:akademikft/domain/fuzzy/tsukamoto_config.dart';
import 'package:akademikft/domain/fuzzy/tsukamoto_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MembershipFunction', () {
    test('LeftShoulderMF evaluates flat, slope, and zero regions accurately', () {
      const mf = LeftShoulderMF(flatEnd: 2.25, zeroStart: 2.75);
      expect(mf.evaluate(0.0), 1.0);
      expect(mf.evaluate(2.25), 1.0);
      expect(mf.evaluate(2.50), closeTo(0.5, 1e-9));
      expect(mf.evaluate(2.75), 0.0);
      expect(mf.evaluate(4.0), 0.0);
    });

    test('RightShoulderMF evaluates zero, slope, and flat regions accurately', () {
      const mf = RightShoulderMF(zeroEnd: 80.0, flatStart: 92.0);
      expect(mf.evaluate(0.0), 0.0);
      expect(mf.evaluate(80.0), 0.0);
      expect(mf.evaluate(86.0), closeTo(0.5, 1e-9));
      expect(mf.evaluate(92.0), 1.0);
      expect(mf.evaluate(100.0), 1.0);
    });

    test('TriangularMF evaluates left, peak, right, and outside regions', () {
      const mf = TriangularMF(left: 2.25, peak: 3.00, right: 3.50);
      expect(mf.evaluate(2.25), 0.0);
      expect(mf.evaluate(2.625), closeTo(0.5, 1e-9));
      expect(mf.evaluate(3.00), 1.0);
      expect(mf.evaluate(3.25), closeTo(0.5, 1e-9));
      expect(mf.evaluate(3.50), 0.0);
      expect(mf.evaluate(4.00), 0.0);
    });

    test('TrapezoidalMF evaluates plateau and slopes accurately', () {
      const mf = TrapezoidalMF(left: 1.0, flatStart: 2.0, flatEnd: 3.0, right: 4.0);
      expect(mf.evaluate(1.0), 0.0);
      expect(mf.evaluate(1.5), closeTo(0.5, 1e-9));
      expect(mf.evaluate(2.0), 1.0);
      expect(mf.evaluate(2.5), 1.0);
      expect(mf.evaluate(3.0), 1.0);
      expect(mf.evaluate(3.5), closeTo(0.5, 1e-9));
      expect(mf.evaluate(4.0), 0.0);
    });
  });

  group('MonotonicConsequentMF', () {
    test('MonotonicDecreasingMF inverts alpha to crisp z_i', () {
      const mf = MonotonicDecreasingMF(minDomain: 0.0, maxDomain: 100.0);
      expect(mf.invert(0.0), 100.0);
      expect(mf.invert(0.25), 75.0);
      expect(mf.invert(0.5), 50.0);
      expect(mf.invert(1.0), 0.0);
    });

    test('MonotonicIncreasingMF inverts alpha to crisp z_i', () {
      const mf = MonotonicIncreasingMF(minDomain: 0.0, maxDomain: 100.0);
      expect(mf.invert(0.0), 0.0);
      expect(mf.invert(0.25), 25.0);
      expect(mf.invert(0.5), 50.0);
      expect(mf.invert(1.0), 100.0);
    });
  });

  group('TsukamotoEngine', () {
    const engine = TsukamotoEngine();

    test('simulationDraft contains exactly 27 unique rules', () {
      final rules = TsukamotoConfig.simulationDraft.rules;
      expect(rules.length, 27);
      final keys = rules
          .map((r) => '${r.gpaLevel}-${r.attendanceLevel}-${r.selfEfficacyLevel}')
          .toSet();
      expect(keys.length, 27);
    });

    test('lowest academic indicators produce high mentoring priority (Z* = 100)', () {
      final result = engine.evaluate(
        const FuzzyInput(gpa: 1.50, attendance: 45.0, selfEfficacy: 1.25),
      );
      expect(result.status, TsukamotoStatus.success);
      expect(result.activeRules.length, 1);
      expect(result.sumAlpha, closeTo(1.0, 1e-9));
      expect(result.finalScore, closeTo(100.0, 1e-9));
      expect(result.priorityCategory, PriorityCategory.high);
    });

    test('highest academic indicators produce low mentoring priority (Z* = 0)', () {
      final result = engine.evaluate(
        const FuzzyInput(gpa: 3.90, attendance: 98.0, selfEfficacy: 3.90),
      );
      expect(result.status, TsukamotoStatus.success);
      expect(result.activeRules.length, 1);
      expect(result.sumAlpha, closeTo(1.0, 1e-9));
      expect(result.finalScore, closeTo(0.0, 1e-9));
      expect(result.priorityCategory, PriorityCategory.low);
    });

    test('matches manual Tsukamoto calculation for overlapping inputs', () {
      // GPA = 2.50 -> low = (2.75 - 2.50)/0.75 = 1/3, medium = (2.50 - 2.35)/0.60 = 0.25, high = 0
      // Attendance = 77.5 -> low = 0, medium = 1.0, high = 0
      // Self-Efficacy = 2.75 -> low = 0, medium = 1.0, high = 0
      // Active rules:
      // R1 (low, medium, medium): risk=2+1+1=4 -> highPriority [50..100], alpha = 1/3, z = 50 + 50/3
      // R2 (medium, medium, medium): risk=1+1+1=3 -> highPriority [50..100], alpha = 0.25, z = 62.5
      final result = engine.evaluate(
        const FuzzyInput(gpa: 2.50, attendance: 77.5, selfEfficacy: 2.75),
      );
      const a1 = 1.0 / 3.0;
      const a2 = 0.25;
      const z1 = 50.0 + (50.0 * a1);
      const z2 = 50.0 + (50.0 * a2);
      const expectedZ = (a1 * z1 + a2 * z2) / (a1 + a2);

      expect(result.status, TsukamotoStatus.success);
      expect(result.activeRules.length, 2);
      expect(result.sumAlpha, closeTo(a1 + a2, 1e-9));
      expect(result.finalScore, closeTo(expectedZ, 1e-9));
    });

    test('high GPA, high attendance, and moderate-high self-efficacy yields low priority', () {
      final result = engine.evaluate(
        const FuzzyInput(gpa: 3.84, attendance: 97.5, selfEfficacy: 3.13),
      );
      // Self-Efficacy = 3.13 -> medium = (3.25-3.13)/0.50 = 0.24, high = (3.13-2.95)/0.45 = 0.40
      // R26 (lowPriority [0..50]): a=0.24, z=38.0; R27 (lowPriority [0..50]): a=0.40, z=30.0
      // Z* = (0.24*38 + 0.40*30) / 0.64 = 33.0
      expect(result.status, TsukamotoStatus.success);
      expect(result.priorityCategory, PriorityCategory.low);
      expect(result.finalScore, closeTo(33.0, 1e-6));
    });

    test('handles domain boundaries cleanly without NaN or Infinity', () {
      final minBound = engine.evaluate(
        const FuzzyInput(gpa: 0.0, attendance: 0.0, selfEfficacy: 1.0),
      );
      final maxBound = engine.evaluate(
        const FuzzyInput(gpa: 4.0, attendance: 100.0, selfEfficacy: 4.0),
      );

      expect(minBound.finalScore!.isFinite, isTrue);
      expect(maxBound.finalScore!.isFinite, isTrue);
    });

    test('returns noActiveRules (and null finalScore) when sum(alpha_i) == 0', () {
      // Custom config with a deliberate gap so no rule activates at gpa=2.0
      final gapConfig = TsukamotoConfig(
        configVersion: 'test-gap',
        isSimulationMode: true,
        validationNote: 'test',
        gpaSets: const VariableFuzzySets(
          variableName: 'IPK',
          domainLabel: '0–4',
          low: LeftShoulderMF(flatEnd: 1.0, zeroStart: 1.5),
          medium: TriangularMF(left: 2.5, peak: 3.0, right: 3.5),
          high: RightShoulderMF(zeroEnd: 3.5, flatStart: 4.0),
        ),
        attendanceSets: TsukamotoConfig.simulationDraft.attendanceSets,
        selfEfficacySets: TsukamotoConfig.simulationDraft.selfEfficacySets,
        lowPriorityConsequent:
            TsukamotoConfig.simulationDraft.lowPriorityConsequent,
        highPriorityConsequent:
            TsukamotoConfig.simulationDraft.highPriorityConsequent,
        rules: TsukamotoConfig.simulationDraft.rules,
      );

      final result = engine.evaluate(
        const FuzzyInput(gpa: 2.0, attendance: 75.0, selfEfficacy: 2.5),
        config: gapConfig,
      );

      expect(result.status, TsukamotoStatus.noActiveRules);
      expect(result.activeRules, isEmpty);
      expect(result.sumAlpha, 0.0);
      expect(result.finalScore, isNull);
      expect(result.priorityCategory, isNull);
    });

    test('throws ArgumentError when input is outside domain', () {
      expect(
        () => engine.evaluate(
          const FuzzyInput(gpa: 4.5, attendance: 80.0, selfEfficacy: 3.0),
        ),
        throwsArgumentError,
      );
      expect(
        () => engine.evaluate(
          const FuzzyInput(gpa: 3.0, attendance: 80.0, selfEfficacy: 0.5),
        ),
        throwsArgumentError,
      );
      expect(
        () => engine.evaluate(
          const FuzzyInput(gpa: double.nan, attendance: 80.0, selfEfficacy: 3.0),
        ),
        throwsArgumentError,
      );
    });
  });
}
