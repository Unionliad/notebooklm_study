import 'package:flutter/material.dart';
import '../models/models.dart';

class QuizScreen extends StatefulWidget {
  final NotebookProject project;
  const QuizScreen({super.key, required this.project});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late List<QuizQuestion> _questions;
  int _currentIndex = 0;
  int? _selectedOption;
  bool _answered = false;
  int _correctCount = 0;
  bool _quizDone = false;

  // 每道题的用户答案记录（用于最终回顾）
  final List<int?> _userAnswers = [];

  @override
  void initState() {
    super.initState();
    _questions = List.from(widget.project.quizQuestions);
    _userAnswers.addAll(List.filled(_questions.length, null));
  }

  void _selectOption(int index) {
    if (_answered) return;
    setState(() {
      _selectedOption = index;
      _answered = true;
      _userAnswers[_currentIndex] = index;
      if (index == _questions[_currentIndex].correctIndex) {
        _correctCount++;
      }
    });
  }

  void _nextQuestion() {
    if (_currentIndex >= _questions.length - 1) {
      setState(() => _quizDone = true);
    } else {
      setState(() {
        _currentIndex++;
        _selectedOption = null;
        _answered = false;
      });
    }
  }

  void _restart() {
    setState(() {
      _currentIndex = 0;
      _selectedOption = null;
      _answered = false;
      _correctCount = 0;
      _quizDone = false;
      _userAnswers.fillRange(0, _userAnswers.length, null);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0FAF9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D7377),
        foregroundColor: Colors.white,
        title: _quizDone
            ? const Text('答题结果', style: TextStyle(fontWeight: FontWeight.bold))
            : Text(
                '题目 ${_currentIndex + 1} / ${_questions.length}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
      ),
      body: _quizDone ? _buildResult() : _buildQuizView(),
    );
  }

  // ── 答题主界面 ───────────────────────────────────────────
  Widget _buildQuizView() {
    final question = _questions[_currentIndex];
    final progress = (_currentIndex + 1) / _questions.length;

    return Column(
      children: [
        // 进度条
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.teal.shade100,
              color: const Color(0xFF0D7377),
              minHeight: 6,
            ),
          ),
        ),
        // 分数统计
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 16),
              const SizedBox(width: 4),
              Text(
                '$_correctCount 正确',
                style: const TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              const SizedBox(width: 12),
              Icon(Icons.cancel,
                  color: Colors.red.shade400, size: 16),
              const SizedBox(width: 4),
              Text(
                '${_currentIndex - _correctCount + (_answered ? 1 : 0) - (_answered && _selectedOption == question.correctIndex ? 1 : 0)} 错误',
                style: TextStyle(
                  color: Colors.red.shade400,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        // 题目卡片
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 题目
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0D7377), Color(0xFF14A085)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Q${_currentIndex + 1}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          question.question,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // 选项列表
                ...List.generate(question.options.length, (i) {
                  return _OptionTile(
                    label: String.fromCharCode(65 + i), // A, B, C, D
                    text: question.options[i],
                    state: _getOptionState(i, question.correctIndex),
                    onTap: () => _selectOption(i),
                  );
                }),
                // 解析（作答后显示）
                if (_answered && question.explanation != null) ...[
                  const SizedBox(height: 8),
                  _ExplanationCard(explanation: question.explanation!),
                ],
              ],
            ),
          ),
        ),
        // 下一题按钮（作答后显示）
        if (_answered)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _nextQuestion,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF0D7377),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                icon: Icon(
                  _currentIndex >= _questions.length - 1
                      ? Icons.bar_chart
                      : Icons.arrow_forward,
                ),
                label: Text(
                  _currentIndex >= _questions.length - 1 ? '查看结果' : '下一题',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ── 选项状态计算 ─────────────────────────────────────────
  _OptionState _getOptionState(int index, int correctIndex) {
    if (!_answered) return _OptionState.normal;
    if (index == correctIndex) return _OptionState.correct;
    if (index == _selectedOption) return _OptionState.wrong;
    return _OptionState.disabled;
  }

  // ── 结果页 ───────────────────────────────────────────────
  Widget _buildResult() {
    final total = _questions.length;
    final rate = total == 0 ? 0.0 : _correctCount / total;
    final emoji = rate >= 0.8
        ? '🏆'
        : rate >= 0.6
            ? '👍'
            : rate >= 0.4
                ? '💪'
                : '📖';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 16),
          Text(emoji, style: const TextStyle(fontSize: 64)),
          const SizedBox(height: 16),
          Text(
            rate >= 0.8
                ? '太棒了！'
                : rate >= 0.6
                    ? '不错，继续加油！'
                    : '多复习几次，你可以的！',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0D4F52),
            ),
          ),
          const SizedBox(height: 24),
          // 分数卡片
          Card(
            elevation: 3,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    '${(rate * 100).toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontSize: 52,
                      fontWeight: FontWeight.bold,
                      color: rate >= 0.6 ? const Color(0xFF0D7377) : Colors.red,
                    ),
                  ),
                  Text(
                    '$_correctCount / $total 题正确',
                    style: const TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: rate,
                      backgroundColor: Colors.grey.shade200,
                      color: rate >= 0.6 ? const Color(0xFF0D7377) : Colors.red,
                      minHeight: 10,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          // 错题回顾
          if (_questions.any((q) =>
              _userAnswers[_questions.indexOf(q)] != q.correctIndex)) ...[
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '错题回顾',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0D4F52),
                ),
              ),
            ),
            const SizedBox(height: 10),
            ..._questions
                .asMap()
                .entries
                .where((e) => _userAnswers[e.key] != e.value.correctIndex)
                .map((e) => _WrongAnswerCard(
                      question: e.value,
                      questionIndex: e.key,
                      userAnswer: _userAnswers[e.key],
                    )),
          ],
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _restart,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF0D7377),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.replay),
              label: const Text('重新答题', style: TextStyle(fontSize: 16)),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: const BorderSide(color: Color(0xFF0D7377)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text(
                '返回项目',
                style:
                    TextStyle(fontSize: 16, color: Color(0xFF0D7377)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── 选项状态枚举 ───────────────────────────────────────────
enum _OptionState { normal, correct, wrong, disabled }

// ── 选项 Tile ──────────────────────────────────────────────
class _OptionTile extends StatelessWidget {
  final String label;
  final String text;
  final _OptionState state;
  final VoidCallback onTap;

  const _OptionTile({
    required this.label,
    required this.text,
    required this.state,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color borderColor;
    Color bgColor;
    Color textColor;
    Widget? trailingIcon;

    switch (state) {
      case _OptionState.correct:
        borderColor = Colors.green;
        bgColor = Colors.green.shade50;
        textColor = Colors.green.shade800;
        trailingIcon = const Icon(Icons.check_circle, color: Colors.green);
        break;
      case _OptionState.wrong:
        borderColor = Colors.red;
        bgColor = Colors.red.shade50;
        textColor = Colors.red.shade800;
        trailingIcon = Icon(Icons.cancel, color: Colors.red.shade400);
        break;
      case _OptionState.disabled:
        borderColor = Colors.grey.shade300;
        bgColor = Colors.grey.shade50;
        textColor = Colors.grey;
        trailingIcon = null;
        break;
      case _OptionState.normal:
        borderColor = const Color(0xFF0D7377).withOpacity(0.3);
        bgColor = Colors.white;
        textColor = const Color(0xFF0D4F52);
        trailingIcon = null;
        break;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: state == _OptionState.normal ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: bgColor,
            border: Border.all(color: borderColor, width: 1.5),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: borderColor.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: borderColor,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 15,
                    fontWeight: state == _OptionState.correct ||
                            state == _OptionState.wrong
                        ? FontWeight.w600
                        : FontWeight.normal,
                  ),
                ),
              ),
              if (trailingIcon != null) trailingIcon,
            ],
          ),
        ),
      ),
    );
  }
}

// ── 解析卡片 ───────────────────────────────────────────────
class _ExplanationCard extends StatelessWidget {
  final String explanation;
  const _ExplanationCard({required this.explanation});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        border: Border.all(color: Colors.amber.shade300),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lightbulb, color: Colors.amber.shade700, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              explanation,
              style: TextStyle(
                color: Colors.amber.shade900,
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── 错题回顾卡片 ───────────────────────────────────────────
class _WrongAnswerCard extends StatelessWidget {
  final QuizQuestion question;
  final int questionIndex;
  final int? userAnswer;

  const _WrongAnswerCard({
    required this.question,
    required this.questionIndex,
    required this.userAnswer,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Q${questionIndex + 1}. ${question.question}',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
            const SizedBox(height: 10),
            if (userAnswer != null &&
                userAnswer! < question.options.length) ...[
              Row(
                children: [
                  Icon(Icons.close, color: Colors.red.shade400, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    '你的答案: ${String.fromCharCode(65 + userAnswer!)}. ${question.options[userAnswer!]}',
                    style: TextStyle(color: Colors.red.shade600, fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(height: 4),
            ],
            Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 16),
                const SizedBox(width: 4),
                Text(
                  '正确答案: ${String.fromCharCode(65 + question.correctIndex)}. ${question.options[question.correctIndex]}',
                  style: const TextStyle(color: Colors.green, fontSize: 13),
                ),
              ],
            ),
            if (question.explanation != null) ...[
              const SizedBox(height: 8),
              Text(
                '解析: ${question.explanation}',
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
