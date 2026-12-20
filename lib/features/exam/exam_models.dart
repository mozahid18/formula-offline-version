import '../question_bank/models.dart';

/// Immutable config produced by the exam selection screen.
class ExamConfig {
  final String institute;
  final String subject;
  final Set<String> chapters; // empty = all chapters
  final int questionCount;
  final int timeMinutes;
  final bool negativeMarking;
  final double penaltyPerWrong;

  const ExamConfig({
    required this.institute,
    required this.subject,
    required this.chapters,
    required this.questionCount,
    required this.timeMinutes,
    required this.negativeMarking,
    this.penaltyPerWrong = 0.25,
  });

  int get durationSeconds => timeMinutes * 60;
}

/// A running exam session — questions + timer state.
class ExamSession {
  final List<QbQuestion> questions;
  final DateTime startedAt;
  final int durationSeconds;
  final bool negativeMarking;
  final double penaltyPerWrong;

  ExamSession({
    required this.questions,
    required this.startedAt,
    required this.durationSeconds,
    required this.negativeMarking,
    required this.penaltyPerWrong,
  });

  DateTime get endsAt =>
      startedAt.add(Duration(seconds: durationSeconds));

  int get remainingSeconds {
    final diff = endsAt.difference(DateTime.now()).inSeconds;
    return diff < 0 ? 0 : diff;
  }

  int get elapsedSeconds {
    final diff = DateTime.now().difference(startedAt).inSeconds;
    return diff < 0 ? 0 : diff;
  }
}

/// Per-question result snapshot.
class QuestionResult {
  final QbQuestion question;
  final int? selectedOptionId;
  final int? correctOptionId;
  final bool isCorrect;
  final bool isSkipped;

  const QuestionResult({
    required this.question,
    required this.selectedOptionId,
    required this.correctOptionId,
    required this.isCorrect,
    required this.isSkipped,
  });
}

/// Fully calculated exam result — frontend only.
class ExamResult {
  final int totalQuestions;
  final int correctCount;
  final int wrongCount;
  final int skippedCount;
  final double penalty;
  final double finalScore; // 0..100
  final int timeTakenSeconds;
  final int durationSeconds;
  final List<QuestionResult> questionResults;

  const ExamResult({
    required this.totalQuestions,
    required this.correctCount,
    required this.wrongCount,
    required this.skippedCount,
    required this.penalty,
    required this.finalScore,
    required this.timeTakenSeconds,
    required this.durationSeconds,
    required this.questionResults,
  });

  /// Compute the full result from raw answers.
  /// `userAnswers` = { questionId : selectedOptionId } (null = skipped).
  factory ExamResult.calculate({
    required ExamSession session,
    required Map<int, int?> userAnswers,
    required int timeTakenSeconds,
  }) {
    int correct = 0;
    int wrong = 0;
    int skipped = 0;
    final results = <QuestionResult>[];

    for (final q in session.questions) {
      final selectedOptId = userAnswers[q.id];

      // Find correct option
      int? correctOptId;
      try {
        correctOptId =
            q.options.firstWhere((o) => o.isCorrect).id;
      } catch (_) {
        correctOptId = null;
      }

      if (selectedOptId == null) {
        skipped++;
        results.add(QuestionResult(
          question: q,
          selectedOptionId: null,
          correctOptionId: correctOptId,
          isCorrect: false,
          isSkipped: true,
        ));
        continue;
      }

      final selectedOpt = q.options.firstWhere(
        (o) => o.id == selectedOptId,
        orElse: () => QbOption(
          id: selectedOptId,
          questionId: q.id,
          optionsText: '',
          isCorrect: false,
        ),
      );

      if (selectedOpt.isCorrect) {
        correct++;
        results.add(QuestionResult(
          question: q,
          selectedOptionId: selectedOptId,
          correctOptionId: correctOptId,
          isCorrect: true,
          isSkipped: false,
        ));
      } else {
        wrong++;
        results.add(QuestionResult(
          question: q,
          selectedOptionId: selectedOptId,
          correctOptionId: correctOptId,
          isCorrect: false,
          isSkipped: false,
        ));
      }
    }

    final total = session.questions.length;
    final penalty = session.negativeMarking
        ? wrong * session.penaltyPerWrong
        : 0.0;

    double score = 0.0;
    if (total > 0) {
      final rawScore = correct - penalty;
      score = (rawScore / total) * 100;
      if (score < 0) score = 0;
    }

    return ExamResult(
      totalQuestions: total,
      correctCount: correct,
      wrongCount: wrong,
      skippedCount: skipped,
      penalty: penalty,
      finalScore: score,
      timeTakenSeconds: timeTakenSeconds,
      durationSeconds: session.durationSeconds,
      questionResults: results,
    );
  }
}