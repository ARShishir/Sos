class PracticeAttemptModel {
  final String id;
  final String userId;
  final String questionId;
  final String userAnswer;
  final bool isCorrect;
  final int xpGained;
  final DateTime attemptedAt;

  PracticeAttemptModel({
    required this.id,
    required this.userId,
    required this.questionId,
    required this.userAnswer,
    required this.isCorrect,
    required this.xpGained,
    required this.attemptedAt,
  });

  factory PracticeAttemptModel.fromJson(Map<String, dynamic> json) {
    // টাইমস্ট্যাম্প সঠিকভাবে ডার্ট DateTime-এ পার্স করার হেল্পার মেথড
    DateTime parseDateTime(dynamic value) {
      if (value == null) return DateTime.now();
      if (value is DateTime) return value;
      return DateTime.tryParse(value.toString()) ?? DateTime.now();
    }

    return PracticeAttemptModel(
      id: json['id']?.toString() ?? '',
      // PostgreSQL লোয়ারকেস কলাম নেম হ্যান্ডেলিং
      userId: json['userid']?.toString() ?? json['userId']?.toString() ?? '',
      questionId: json['questionid']?.toString() ??
          json['questionId']?.toString() ??
          '',
      userAnswer: json['useranswer']?.toString() ??
          json['userAnswer']?.toString() ??
          '',
      isCorrect:
          json['iscorrect'] as bool? ?? json['isCorrect'] as bool? ?? false,
      xpGained: json['xpgained'] as int? ?? json['xpGained'] as int? ?? 0,
      attemptedAt: parseDateTime(json['attemptedat'] ?? json['attemptedAt']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'userid': userId,
        'questionid': questionId,
        'userandwer': userAnswer,
        'iscorrect': isCorrect,
        'xpgained': xpGained,
        'attemptedat': attemptedAt.toIso8601String(),
      };
}
