// ignore_for_file: use_super_parameters, prefer_const_constructors, use_key_in_widget_constructors, deprecated_member_use, avoid_print

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:englishfun/navigation/app_router.dart';
import 'package:englishfun/core/widgets/custom_widgets.dart';
import 'package:englishfun/core/theme/app_theme.dart';
import 'package:englishfun/core/constants/app_constants.dart';

class PracticeScreen extends ConsumerStatefulWidget {
  const PracticeScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends ConsumerState<PracticeScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  int _currentQuestionIndex = 0;
  List<String> _selectedAnswers = [];
  bool _showFeedback = false;
  bool _isCorrect = false;
  bool _isInitialized = false;

  // 🎯 কুইজ শেষে ইউজার প্রোফাইলে রিয়েল-টাইম XP এবং Words কাউন্ট আপডেট লজিক
  Future<void> _updateUserProgress() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    try {
      // প্রথমে কারেন্ট প্রোফাইল ডেটা নেওয়া হচ্ছে
      final profile = await _supabase
          .from('profiles')
          .select('totalXP, totalWordsLearned')
          .eq('id', userId)
          .single();

      final int currentXP = profile['totalXP'] ?? 0;
      final int currentWords = profile['totalWordsLearned'] ?? 0;

      // ডেটাবেজে সরাসরি রিয়েল-টাইম ইনক্রিমেন্ট পুশ
      await _supabase.from('profiles').update({
        'totalXP': currentXP + 10, // প্রতি সঠিক সেশনের জন্য ১০ এক্সপি বোনাস
        'totalWordsLearned': currentWords + 1, // ১টি নতুন শব্দ যোগ
      }).eq('id', userId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('🎉 কুইজ সফল! +10 XP যুক্ত হয়েছে।')),
        );
        context.go(AppRouter.home);
      }
    } catch (e) {
      print('Error updating progress: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Practice'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(AppRouter.home),
        ),
      ),
      // 🌍 লাইভ প্রশ্ন ব্যাংকের জন্য সরাসরি Supabase Stream Builder ব্যবহার
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _supabase.from('practice_questions').stream(primaryKey: ['id']),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError ||
              !snapshot.hasData ||
              snapshot.data!.isEmpty) {
            print('Error or empty data: ${snapshot.error}');
            return const Center(
                child: Text('No practice questions available in Database'));
          }

          final questionList = snapshot.data!;

          // প্রথমবার রান করার সময় অ্যান্সার লিস্ট ইনিশিয়াল করা হচ্ছে (ক্র্যাশ ফিক্স)
          if (!_isInitialized) {
            _selectedAnswers = List.filled(questionList.length, '');
            _isInitialized = true;
          }

          final question = questionList[_currentQuestionIndex];
          final progress = (_currentQuestionIndex + 1) / questionList.length;

          return _buildPracticeContent(
            context,
            question,
            progress,
            questionList.length,
          );
        },
      ),
    );
  }

  Widget _buildPracticeContent(BuildContext context,
      Map<String, dynamic> question, double progress, int totalQuestions) {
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
            ],
          ),
          const SizedBox(height: 12),
          ProgressBar(
            progress: progress,
            progressColor: AppColors.primary,
          ),
          const SizedBox(height: 32),

          // প্রশ্ন উইজেট কার্ড
          CustomCard(
            backgroundColor: const Color(0xFFF5F7FA),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  question['question_text'] ?? 'Question missing?',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 20),
                _buildMultipleChoice(question),
              ],
            ),
          ),
          const SizedBox(height: 32),

          // ফিডব্যাক মেসেজ প্যানেল
          if (_showFeedback)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _isCorrect ? Colors.green[50] : Colors.red[50],
                border: Border.all(
                  color: _isCorrect ? Colors.green : Colors.red,
                ),
                borderRadius: BorderRadius.circular(AppConstants.radiusSmall),
              ),
              child: Text(
                _isCorrect ? '✓ Correct Answer!' : '✗ Incorrect. Try again!',
                style: TextStyle(
                  color: _isCorrect ? Colors.green : Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          const SizedBox(height: 24),

          // নেভিগেশন কন্ট্রোল বাটন
          Row(
            children: [
              if (_currentQuestionIndex > 0)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _previousQuestion,
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Previous'),
                  ),
                ),
              if (_currentQuestionIndex > 0) const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    if (_currentQuestionIndex < totalQuestions - 1) {
                      _nextQuestion();
                    } else {
                      _updateUserProgress(); // শেষ প্রশ্নে সাবমিট করলে ডেটাবেজ আপডেট হবে
                    }
                  },
                  icon: Icon(_currentQuestionIndex == totalQuestions - 1
                      ? Icons.check
                      : Icons.arrow_forward),
                  label: Text(_currentQuestionIndex == totalQuestions - 1
                      ? 'Submit'
                      : 'Next'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMultipleChoice(Map<String, dynamic> question) {
    // ডাটাবেজের কলাম ফরম্যাট অনুযায়ী কাস্টমাইজড (যেমন JSON বা List আকারে থাকলে)
    final options = question['options'] as List<dynamic>? ?? [];
    final correctAnswer = question['correct_answer'] ?? '';

    return Column(
      children: options.map((option) {
        final optionStr = option.toString();
        final isSelected = _selectedAnswers[_currentQuestionIndex] == optionStr;
        final isCorrect = optionStr == correctAnswer;

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GestureDetector(
            onTap: () {
              setState(() {
                _selectedAnswers[_currentQuestionIndex] = optionStr;
                _isCorrect = optionStr == correctAnswer;
                _showFeedback = true;
              });
            },
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _showFeedback && isCorrect
                    ? Colors.green[100]
                    : _showFeedback && isSelected && !isCorrect
                        ? Colors.red[100]
                        : isSelected
                            ? AppColors.primary.withOpacity(0.1)
                            : Colors.grey[100],
                border: Border.all(
                  color: _showFeedback && isCorrect
                      ? Colors.green
                      : _showFeedback && isSelected && !isCorrect
                          ? Colors.red
                          : isSelected
                              ? AppColors.primary
                              : Colors.grey[300]!,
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
                  if (_showFeedback && isCorrect)
                    const Icon(Icons.check_circle, color: Colors.green),
                  if (_showFeedback && isSelected && !isCorrect)
                    const Icon(Icons.cancel, color: Colors.red),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  void _previousQuestion() {
    if (_currentQuestionIndex > 0) {
      setState(() {
        _showFeedback = false;
        _currentQuestionIndex--;
        _isCorrect = _selectedAnswers[_currentQuestionIndex] ==
            _selectedAnswers[_currentQuestionIndex]; // আগের স্টেট চেক
      });
    }
  }

  void _nextQuestion() {
    setState(() {
      _showFeedback = false;
      _currentQuestionIndex++;
    });
  }
}

class ProgressBar extends StatelessWidget {
  final double progress;
  final Color progressColor;

  const ProgressBar({
    required this.progress,
    required this.progressColor,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppConstants.radiusSmall),
      child: LinearProgressIndicator(
        value: progress,
        minHeight: 8,
        backgroundColor: Colors.grey[300],
        valueColor: AlwaysStoppedAnimation(progressColor),
      ),
    );
  }
}
