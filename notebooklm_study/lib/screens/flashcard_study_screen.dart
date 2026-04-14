import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../models/models.dart';

class FlashcardStudyScreen extends StatefulWidget {
  final NotebookProject project;
  const FlashcardStudyScreen({super.key, required this.project});

  @override
  State<FlashcardStudyScreen> createState() => _FlashcardStudyScreenState();
}

class _FlashcardStudyScreenState extends State<FlashcardStudyScreen>
    with SingleTickerProviderStateMixin {
  late List<Flashcard> _cards;
  int _currentIndex = 0;
  bool _isFlipped = false;
  bool _isShuffled = false;
  int _knownInSession = 0;
  int _unknownInSession = 0;
  bool _sessionDone = false;

  // 翻转动画
  late AnimationController _flipController;
  late Animation<double> _flipAnimation;

  @override
  void initState() {
    super.initState();
    _cards = List.from(widget.project.flashcards);

    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _flipAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _flipController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _flipController.dispose();
    super.dispose();
  }

  // ── 翻转卡片 ─────────────────────────────────────────────
  void _flipCard() {
    if (_flipController.isAnimating) return;
    if (_isFlipped) {
      _flipController.reverse();
    } else {
      _flipController.forward();
    }
    setState(() => _isFlipped = !_isFlipped);
  }

  // ── 评分并前进 ───────────────────────────────────────────
  Future<void> _rate(bool known) async {
    final card = _cards[_currentIndex];
    await context.read<AppProvider>().rateFlashcard(
          projectId: widget.project.id,
          cardId: card.id,
          known: known,
        );
    if (known) {
      _knownInSession++;
    } else {
      _unknownInSession++;
    }
    _nextCard();
  }

  void _nextCard() {
    if (_currentIndex >= _cards.length - 1) {
      setState(() {
        _sessionDone = true;
        _isFlipped = false;
      });
      _flipController.reset();
    } else {
      setState(() {
        _currentIndex++;
        _isFlipped = false;
      });
      _flipController.reset();
    }
  }

  // ── 打乱顺序 ─────────────────────────────────────────────
  void _toggleShuffle() {
    setState(() {
      _isShuffled = !_isShuffled;
      if (_isShuffled) {
        _cards.shuffle(Random());
      } else {
        _cards = List.from(widget.project.flashcards);
      }
      _currentIndex = 0;
      _isFlipped = false;
      _sessionDone = false;
      _knownInSession = 0;
      _unknownInSession = 0;
    });
    _flipController.reset();
  }

  // ── 重新开始 ─────────────────────────────────────────────
  void _restart() {
    setState(() {
      _currentIndex = 0;
      _isFlipped = false;
      _sessionDone = false;
      _knownInSession = 0;
      _unknownInSession = 0;
      if (_isShuffled) _cards.shuffle(Random());
    });
    _flipController.reset();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F4FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFF5C3FBE),
        foregroundColor: Colors.white,
        title: const Text(
          'Flashcard 学习',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: Icon(_isShuffled ? Icons.shuffle_on_outlined : Icons.shuffle),
            tooltip: _isShuffled ? '取消随机' : '随机排序',
            onPressed: _toggleShuffle,
          ),
        ],
      ),
      body: _sessionDone ? _buildSummary() : _buildStudyView(),
    );
  }

  // ── 学习主界面 ───────────────────────────────────────────
  Widget _buildStudyView() {
    final total = _cards.length;
    final progress = (_currentIndex + 1) / total;

    return Column(
      children: [
        // 顶部进度条
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Text(
                    '${_currentIndex + 1} / $total',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF5C3FBE),
                    ),
                  ),
                  const Spacer(),
                  _SessionStat(
                    icon: Icons.check,
                    count: _knownInSession,
                    color: Colors.green,
                  ),
                  const SizedBox(width: 12),
                  _SessionStat(
                    icon: Icons.close,
                    count: _unknownInSession,
                    color: Colors.red,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.grey.shade200,
                  color: const Color(0xFF5C3FBE),
                  minHeight: 6,
                ),
              ),
            ],
          ),
        ),
        // 卡片区域（可点击翻转）
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: GestureDetector(
              onTap: _flipCard,
              child: AnimatedBuilder(
                animation: _flipAnimation,
                builder: (context, child) {
                  final angle = _flipAnimation.value * pi;
                  final isShowingBack = angle > pi / 2;
                  return Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.001)
                      ..rotateY(angle),
                    child: isShowingBack
                        ? Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.identity()..rotateY(pi),
                            child: _buildCardFace(
                              isBack: true,
                              card: _cards[_currentIndex],
                            ),
                          )
                        : _buildCardFace(
                            isBack: false,
                            card: _cards[_currentIndex],
                          ),
                  );
                },
              ),
            ),
          ),
        ),
        // 提示文字
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            _isFlipped ? '选择你对这张卡片的掌握情况' : '点击卡片翻转查看答案',
            style: const TextStyle(color: Colors.grey, fontSize: 14),
          ),
        ),
        // 评分按钮（只在翻面后显示）
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: _isFlipped
              ? Padding(
                  key: const ValueKey('buttons_visible'),
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                  child: Row(
                    children: [
                      Expanded(
                        child: _RatingButton(
                          icon: Icons.close,
                          label: '还没记住',
                          color: Colors.red.shade400,
                          onTap: () => _rate(false),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _RatingButton(
                          icon: Icons.check,
                          label: '记住了',
                          color: Colors.green.shade500,
                          onTap: () => _rate(true),
                        ),
                      ),
                    ],
                  ),
                )
              : const Padding(
                  key: ValueKey('buttons_hidden'),
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 28),
                  child: SizedBox(height: 60),
                ),
        ),
      ],
    );
  }

  // ── 卡片正/反面 ──────────────────────────────────────────
  Widget _buildCardFace({required bool isBack, required Flashcard card}) {
    return Card(
      elevation: 6,
      shadowColor: const Color(0xFF5C3FBE).withOpacity(0.2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: isBack
                ? [const Color(0xFF0D7377), const Color(0xFF14A085)]
                : [const Color(0xFF5C3FBE), const Color(0xFF7B5EA7)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isBack ? '答案' : '问题',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                isBack ? card.back : card.front,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              if (!isBack) ...[
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.touch_app, color: Colors.white38, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      '点击翻转',
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.5), fontSize: 13),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ── 本轮总结页 ───────────────────────────────────────────
  Widget _buildSummary() {
    final total = _knownInSession + _unknownInSession;
    final rate = total == 0 ? 0.0 : _knownInSession / total;
    final emoji = rate >= 0.8
        ? '🎉'
        : rate >= 0.5
            ? '💪'
            : '📚';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 64)),
            const SizedBox(height: 20),
            const Text(
              '本轮学习完成！',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2D1E6E),
              ),
            ),
            const SizedBox(height: 24),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _SummaryStatItem(
                      value: '$_knownInSession',
                      label: '记住了',
                      color: Colors.green,
                      icon: Icons.check_circle,
                    ),
                    Container(width: 1, height: 50, color: Colors.grey.shade200),
                    _SummaryStatItem(
                      value: '$_unknownInSession',
                      label: '未记住',
                      color: Colors.red,
                      icon: Icons.cancel,
                    ),
                    Container(width: 1, height: 50, color: Colors.grey.shade200),
                    _SummaryStatItem(
                      value: '${(rate * 100).toStringAsFixed(0)}%',
                      label: '正确率',
                      color: const Color(0xFF5C3FBE),
                      icon: Icons.bar_chart,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _restart,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF5C3FBE),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.replay),
                label: const Text('再学一遍', style: TextStyle(fontSize: 16)),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: const BorderSide(color: Color(0xFF5C3FBE)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text(
                  '返回项目',
                  style: TextStyle(
                      fontSize: 16, color: Color(0xFF5C3FBE)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── 辅助 Widgets ───────────────────────────────────────────
class _SessionStat extends StatelessWidget {
  final IconData icon;
  final int count;
  final Color color;

  const _SessionStat({
    required this.icon,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 3),
        Text(
          '$count',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: color,
            fontSize: 15,
          ),
        ),
      ],
    );
  }
}

class _RatingButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _RatingButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 2,
      ),
      icon: Icon(icon),
      label: Text(label, style: const TextStyle(fontSize: 15)),
    );
  }
}

class _SummaryStatItem extends StatelessWidget {
  final String value;
  final String label;
  final Color color;
  final IconData icon;

  const _SummaryStatItem({
    required this.value,
    required this.label,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ],
    );
  }
}
