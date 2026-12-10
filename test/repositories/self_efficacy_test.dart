import 'package:akademikft/repositories/academic_data_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('computeSelfEfficacyScore', () {
    final options = [
      {'id': 'o1', 'score_value': 1.0},
      {'id': 'o2', 'score_value': 2.0},
      {'id': 'o3', 'score_value': 3.0},
      {'id': 'o4', 'score_value': 4.0},
    ];

    test('computes overall average and dimension averages respecting reverse scoring', () {
      final questions = [
        {'id': 'q1', 'dimension': 'D1', 'is_reverse_scored': false},
        {'id': 'q2', 'dimension': 'D1', 'is_reverse_scored': true},
        {'id': 'q3', 'dimension': 'D2', 'is_reverse_scored': false},
      ];
      final answers = [
        {'question_id': 'q1', 'answer_option_id': 'o4'}, // 4.0
        {'question_id': 'q2', 'answer_option_id': 'o1'}, // reversed: (4+1)-1 = 4.0
        {'question_id': 'q3', 'answer_option_id': 'o2'}, // 2.0
      ];

      final result = computeSelfEfficacyScore(
        activeQuestions: questions,
        answerOptions: options,
        answers: answers,
      );

      expect(result.answeredCount, 3);
      expect(result.totalActiveQuestions, 3);
      expect(result.averageScore, closeTo(10.0 / 3.0, 1e-9));
      expect(result.dimensionScores['D1'], closeTo(4.0, 1e-9));
      expect(result.dimensionScores['D2'], closeTo(2.0, 1e-9));
    });

    test('tracks partial answers accurately', () {
      final questions = [
        {'id': 'q1', 'dimension': 'D1', 'is_reverse_scored': false},
        {'id': 'q2', 'dimension': 'D1', 'is_reverse_scored': false},
      ];
      final answers = [
        {'question_id': 'q1', 'answer_option_id': 'o3'},
      ];

      final result = computeSelfEfficacyScore(
        activeQuestions: questions,
        answerOptions: options,
        answers: answers,
      );

      expect(result.answeredCount, 1);
      expect(result.totalActiveQuestions, 2);
      expect(result.averageScore, closeTo(3.0, 1e-9));
    });
  });
}
