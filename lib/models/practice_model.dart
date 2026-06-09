class PracticeQuestion {
  final String id;
  final String type;
  final String questionText;
  final List<String> options;
  final String correctAnswer;
  final String explanation;
  final String level;
  final String vocabularyId;

  PracticeQuestion({
    required this.id,
    required this.type,
    required this.questionText,
    required this.options,
    required this.correctAnswer,
    required this.explanation,
    required this.level,
    required this.vocabularyId,
  });

  factory PracticeQuestion.fromJson(Map<String, dynamic> json) {
    return PracticeQuestion(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? 'fillBlank',
      // SQL-এ কলামের নাম 'question'
      questionText: json['question']?.toString() ?? 'No Question Available',
      // TEXT[] Array ডেটাকে নিরাপদভাবে List<String>-এ রূপান্তর
      options: (json['options'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      // PostgreSQL-এর lowercase কলাম নেম "correctanswer" হ্যান্ডেলিং
      correctAnswer: json['correctanswer']?.toString() ??
          json['correctAnswer']?.toString() ??
          json['correct_answer']?.toString() ??
          '',
      explanation: json['explanation']?.toString() ?? '',
      level: json['level']?.toString() ?? 'Beginner',
      // PostgreSQL-এর lowercase কলাম নেম "vocabularyid" হ্যান্ডেলিং
      vocabularyId: json['vocabularyid']?.toString() ??
          json['vocabularyId']?.toString() ??
          json['vocabulary_id']?.toString() ??
          '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'question': questionText,
        'options': options,
        'correctanswer': correctAnswer,
        'explanation': explanation,
        'level': level,
        'vocabularyid': vocabularyId,
      };
}
