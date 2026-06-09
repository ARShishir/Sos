class UserModel {
  final String id;
  final String name;
  final String email;
  final String avatar;
  final int totalWordsLearned;
  final int dailyStreak;
  final double accuracy;
  final int totalXP;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.avatar,
    required this.totalWordsLearned,
    required this.dailyStreak,
    required this.accuracy,
    required this.totalXP,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      avatar: json['avatar']?.toString() ?? '👤',
      // PostgreSQL lowercase কলাম নেম হ্যান্ডেলিং
      totalWordsLearned: json['totalwordslearned'] as int? ??
          json['totalWordsLearned'] as int? ??
          0,
      dailyStreak:
          json['dailystreak'] as int? ?? json['dailyStreak'] as int? ?? 0,
      accuracy: (json['accuracy'] is int)
          ? (json['accuracy'] as int).toDouble()
          : (json['accuracy'] as double? ?? json['accuracy'] as double? ?? 0.0),
      totalXP: json['totalxp'] as int? ?? json['totalXP'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'avatar': avatar,
        'totalwordslearned': totalWordsLearned,
        'dailystreak': dailyStreak,
        'accuracy': accuracy,
        'totalxp': totalXP,
      };
}
