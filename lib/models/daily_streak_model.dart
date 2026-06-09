class DailyStreakModel {
  final String id;
  final String userId;
  final int streakCount;
  final DateTime lastPracticeDate;
  final DateTime createdAt;

  DailyStreakModel({
    required this.id,
    required this.userId,
    required this.streakCount,
    required this.lastPracticeDate,
    required this.createdAt,
  });

  factory DailyStreakModel.fromJson(Map<String, dynamic> json) {
    // টাইমস্ট্যাম্প পার্স করার জন্য নিরাপদ মেথড
    DateTime parseDateTime(dynamic value) {
      if (value == null) return DateTime.now();
      if (value is DateTime) return value;
      return DateTime.tryParse(value.toString()) ?? DateTime.now();
    }

    return DailyStreakModel(
      // আপনার SQL স্কিমার কলাম নেম ও সুপাবেস থেকে ফেচ হওয়া ডাটার সাথে ম্যাপিং
      id: json['id']?.toString() ?? '',
      userId: json['userid']?.toString() ?? json['userId']?.toString() ?? '',
      streakCount:
          json['streakcount'] as int? ?? json['streakCount'] as int? ?? 0,
      lastPracticeDate:
          parseDateTime(json['lastpracticedate'] ?? json['lastPracticeDate']),
      createdAt: parseDateTime(json['createdat'] ?? json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'userid': userId,
        'streakcount': streakCount,
        'lastpracticedate': lastPracticeDate.toIso8601String(),
        'createdat': createdAt.toIso8601String(),
      };
}
