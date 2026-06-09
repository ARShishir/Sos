class QuizResultModel {
  final String id;
  final String userId;
  final int score;
  final int totalQuestions;
  final double accuracy;
  final DateTime completedAt;

  QuizResultModel({
    required this.id,
    required this.userId,
    required this.score,
    required this.totalQuestions,
    required this.accuracy,
    required this.completedAt,
  });

  factory QuizResultModel.fromJson(Map<String, dynamic> json) {
    DateTime parseDateTime(dynamic value) {
      if (value == null) return DateTime.now();
      if (value is DateTime) return value;
      return DateTime.tryParse(value.toString()) ?? DateTime.now();
    }

    return QuizResultModel(
      id: json['id']?.toString() ?? '',
      userId: json['userid']?.toString() ?? json['userId']?.toString() ?? '',
      score: json['score'] as int? ?? 0,
      // PostgreSQL lowercase কলাম নেম "totalquestions" হ্যান্ডেলিং
      totalQuestions:
          json['totalquestions'] as int? ?? json['totalQuestions'] as int? ?? 0,
      accuracy: (json['accuracy'] is int)
          ? (json['accuracy'] as int).toDouble()
          : (json['accuracy'] as double? ?? json['accuracy'] as double? ?? 0.0),
      completedAt: parseDateTime(json['completedat'] ?? json['completedAt']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'userid': userId,
        'score': score,
        'totalquestions': totalQuestions,
        'accuracy': accuracy,
        'completedat': completedAt.toIso8601String(),
      };
}
