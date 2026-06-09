// ignore_for_file: use_super_parameters, prefer_const_constructors, avoid_print, deprecated_member_use

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // সরাসরি সুপাবেস ইঞ্জিন ইন্টিগ্রেশন
import 'package:englishfun/navigation/app_router.dart';
import 'package:englishfun/core/widgets/custom_widgets.dart';
import 'package:englishfun/core/theme/app_theme.dart';
import 'package:englishfun/core/constants/app_constants.dart';

class QuizScreen extends ConsumerStatefulWidget {
  const QuizScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  int _currentQuestionIndex = 0;
  int _score = 0;
  String? _selectedAnswer;
  bool _answered = false;

  // 🎯 কুইজ শেষে রিয়েল-টাইম এক্যুরেসি ও এক্সপি ডাটাবেজে পুশ করার মেকানিজম
  Future<void> _submitFinalQuizMetrics(int totalQuestions) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    // ডাইনামিক এক্যুরেসি ক্যালকুলেশন
    final double sessionAccuracy = (_score / totalQuestions) * 100;
    final int earnedXP = _score * 15; // প্রতি সঠিক উত্তরের জন্য ১৫ এক্সপি বোনাস

    try {
      // বর্তমান প্রোফাইলের ডেটা রিড করা হচ্ছে
      final profile = await _supabase
          .from('profiles')
          .select('totalXP, accuracy')
          .eq('id', userId)
          .single();

      final int currentXP = profile['totalXP'] ?? 0;
      final double currentAccuracy =
          (profile['accuracy'] as num?)?.toDouble() ?? 0.0;

      // নতুন এবং পুরাতন এক্যুরেসির গড় (Average Accuracy)
      final double finalAccuracy = currentAccuracy == 0.0
          ? sessionAccuracy
          : (currentAccuracy + sessionAccuracy) / 2;

      // সুপাবেস টেবিলে রিয়েল-টাইম আপডেট পুশ
      await _supabase.from('profiles').update({
        'totalXP': currentXP + earnedXP,
        'accuracy': finalAccuracy,
      }).eq('id', userId);

      if (mounted) {
        _showQuizCompletion(totalQuestions, earnedXP);
      }
    } catch (e) {
      print('Database Update Error: $e');
      // ডাটাবেজ অফলাইন বা এরর হলেও ইউজারকে স্কোরবোর্ড দেখানো হবে
      if (mounted) {
        _showQuizCompletion(totalQuestions, earnedXP);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Advanced Quiz'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(AppRouter.home),
        ),
      ),
      // 🌍 'Advanced' ফিল্টার করা কুইজের জন্য সুপাবেস লাইভ স্ট্রিম
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _supabase
            .from('practice_questions')
            .stream(primaryKey: ['id']).eq(
                'difficulty_level', 'Advanced'), // এডভান্সড ডেটা ফিল্টারিং
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError ||
              !snapshot.hasData ||
              snapshot.data!.isEmpty) {
            print('Error fetching quiz: ${snapshot.error}');
            return const Center(
                child: Text('No advanced quiz questions available.'));
          }

          final questionList = snapshot.data!;
          final currentQuestion = questionList[_currentQuestionIndex];
          final progress = (_currentQuestionIndex + 1) / questionList.length;

          return _buildQuizContent(
              context, currentQuestion, progress, questionList.length);
        },
      ),
    );
  }

  Widget _buildQuizContent(
      BuildContext context,
      Map<String, dynamic> currentQuestion,
      double progress,
      int totalQuestions) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.spacing16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${_currentQuestionIndex + 1}/$totalQuestions',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                'Score: $_score',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: Colors.grey[300],
            valueColor: AlwaysStoppedAnimation(AppColors.primary),
          ),
          const SizedBox(height: 32),

          // প্রশ্ন এবং অপশন কার্ড
          CustomCard(
            backgroundColor: const Color(0xFFF5F7FA),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  currentQuestion['question_text'] ?? 'Question Missing',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 20),
                _buildQuestionOptions(currentQuestion),
              ],
            ),
          ),
          const SizedBox(height: 32),

          // সাবমিট / নেক্সট ডাইনামিক বাটন
          ElevatedButton.icon(
            onPressed: _selectedAnswer == null
                ? null // উত্তর সিলেক্ট না করলে বাটন ডিজেবল থাকবে
                : _answered
                    ? () {
                        if (_currentQuestionIndex < totalQuestions - 1) {
                          setState(() {
                            _currentQuestionIndex++;
                            _selectedAnswer = null;
                            _answered = false;
                          });
                        } else {
                          _submitFinalQuizMetrics(
                              totalQuestions); // শেষ প্রশ্নে ডেটাবেজ আপডেট কল
                        }
                      }
                    : () {
                        setState(() => _answered = true);
                        final isCorrect = _selectedAnswer ==
                            currentQuestion['correct_answer'];
                        if (isCorrect) {
                          setState(() => _score++);
                        }
                      },
            icon: Icon(_answered ? Icons.arrow_forward : Icons.check),
            label: Text(_answered
                ? (_currentQuestionIndex == totalQuestions - 1
                    ? 'Finish'
                    : 'Next')
                : 'Submit Answer'),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionOptions(Map<String, dynamic> currentQuestion) {
    final options = currentQuestion['options'] as List<dynamic>? ?? [];
    final correctAnswer = currentQuestion['correct_answer'] ?? '';

    return Column(
      children: options.map((option) {
        final optionStr = option.toString();
        final isSelected = _selectedAnswer == optionStr;
        final isCorrect = optionStr == correctAnswer;

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GestureDetector(
            onTap: _answered
                ? null
                : () => setState(() => _selectedAnswer = optionStr),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isSelected
                    ? (_answered && isCorrect
                        ? Colors.green[100]
                        : _answered && !isCorrect
                            ? Colors.red[100]
                            : AppColors.primary.withOpacity(0.1))
                    : (_answered && isCorrect
                        ? Colors.green[100]
                        : Colors.grey[100]),
                border: Border.all(
                  color: isSelected
                      ? (_answered && isCorrect
                          ? Colors.green
                          : _answered && !isCorrect
                              ? Colors.red
                              : AppColors.primary)
                      : (_answered && isCorrect
                          ? Colors.green
                          : Colors.grey[300]!),
                  width: isSelected ? 2 : 1,
                ),
                borderRadius: BorderRadius.circular(AppConstants.radiusSmall),
              ),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected ? AppColors.primary : Colors.grey,
                      ),
                      color:
                          isSelected ? AppColors.primary : Colors.transparent,
                    ),
                    child: isSelected
                        ? const Icon(Icons.check, color: Colors.white, size: 16)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      optionStr,
                      style: TextStyle(
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                  if (_answered && isCorrect)
                    const Icon(Icons.check_circle, color: Colors.green),
                  if (_answered && isSelected && !isCorrect)
                    const Icon(Icons.cancel, color: Colors.red),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // 🎁 ডাইনামিক কুইজ কমপ্লিশন পপ-আপ অ্যালার্ট
  void _showQuizCompletion(int totalQuestions, int earnedXP) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Quiz Complete! 🎉', textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Your Score: $_score/$totalQuestions',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Accuracy: ${(_score / totalQuestions * 100).toStringAsFixed(0)}%',
              style: const TextStyle(fontSize: 16, color: Colors.black54),
            ),
            const SizedBox(height: 12),
            Chip(
              backgroundColor: Colors.amber[100],
              label: Text(
                '🔥 +$earnedXP XP Rewards Added!',
                style: const TextStyle(
                    color: Colors.brown, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        actions: [
          Center(
            child: TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                context.go(AppRouter.home);
              },
              child: const Text('Back to Home', style: TextStyle(fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }
}
