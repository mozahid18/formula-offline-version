class QbQuestion {
  final int id;
  final String institute;
  final String subject;
  final String paper;
  final String chapter;
  final String topic;
  final String? suggestion;
  final String question;
  final String? explanation;
  final String? aiExplain;
  final String? repeated;
  final String session;
  final String? shift;
  final List<QbOption> options;

  QbQuestion({
    required this.id,
    required this.institute,
    required this.subject,
    required this.paper,
    required this.chapter,
    required this.topic,
    this.suggestion,
    required this.question,
    this.explanation,
    this.aiExplain,
    this.repeated,
    required this.session,
    this.shift,
    required this.options,
  });
}

class QbOption {
  final int id;
  final int questionId;
  final String optionsText;
  final bool isCorrect;

  QbOption({
    required this.id,
    required this.questionId,
    required this.optionsText,
    required this.isCorrect,
  });
}