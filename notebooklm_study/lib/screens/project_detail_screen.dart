import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../models/models.dart';
import 'flashcard_study_screen.dart';
import 'quiz_screen.dart';

class ProjectDetailScreen extends StatefulWidget {
  final String projectId;
  const ProjectDetailScreen({super.key, required this.projectId});

  @override
  State<ProjectDetailScreen> createState() => _ProjectDetailScreenState();
}

class _ProjectDetailScreenState extends State<ProjectDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(builder: (context, provider, _) {
      final project = provider.projects.firstWhere(
        (p) => p.id == widget.projectId,
        orElse: () => NotebookProject(
          id: '',
          title: '项目不存在',
          flashcards: [],
          quizQuestions: [],
          createdAt: DateTime.now(),
        ),
      );

      return Scaffold(
        backgroundColor: const Color(0xFFF6F4FF),
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverAppBar(
              expandedHeight: 160,
              floating: false,
              pinned: true,
              backgroundColor: const Color(0xFF5C3FBE),
              foregroundColor: Colors.white,
              flexibleSpace: FlexibleSpaceBar(
                title: Text(
                  project.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF5C3FBE), Color(0xFF9B59B6)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),
              ),
              actions: [
                if (project.flashcards.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    tooltip: '重置卡片进度',
                    onPressed: () => _confirmReset(context, provider, project),
                  ),
              ],
              bottom: TabBar(
                controller: _tabController,
                indicatorColor: Colors.white,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white60,
                tabs: [
                  Tab(
                    icon: const Icon(Icons.style),
                    text: 'Flashcard (${project.flashcards.length})',
                  ),
                  Tab(
                    icon: const Icon(Icons.quiz),
                    text: 'Quiz (${project.quizQuestions.length})',
                  ),
                ],
              ),
            ),
          ],
          body: TabBarView(
            controller: _tabController,
            children: [
              _FlashcardTab(project: project),
              _QuizTab(project: project),
            ],
          ),
        ),
      );
    });
  }

  Future<void> _confirmReset(
    BuildContext context,
    AppProvider provider,
    NotebookProject project,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('重置学习进度'),
        content: const Text('将清除所有卡片的"记住/未记住"记录，确定继续吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('重置'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await provider.resetFlashcardProgress(project.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('进度已重置'), backgroundColor: Colors.orange),
        );
      }
    }
  }
}

// ── Flashcard Tab ──────────────────────────────────────────
class _FlashcardTab extends StatelessWidget {
  final NotebookProject project;
  const _FlashcardTab({required this.project});

  @override
  Widget build(BuildContext context) {
    if (project.flashcards.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.style_outlined, size: 60, color: Colors.grey),
            SizedBox(height: 12),
            Text('该项目没有 Flashcard', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    final masteredCount = project.masteredCount;
    final total = project.flashcards.length;
    final progress = project.overallProgress;

    return Column(
      children: [
        // 进度卡片
        Padding(
          padding: const EdgeInsets.all(16),
          child: Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _StatItem(
                          label: '总卡片数',
                          value: '$total',
                          color: const Color(0xFF5C3FBE),
                        ),
                      ),
                      Expanded(
                        child: _StatItem(
                          label: '已掌握',
                          value: '$masteredCount',
                          color: Colors.green,
                        ),
                      ),
                      Expanded(
                        child: _StatItem(
                          label: '待复习',
                          value: '${total - masteredCount}',
                          color: Colors.orange,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      backgroundColor: Colors.grey.shade200,
                      color: progress == 1.0 ? Colors.green : const Color(0xFF5C3FBE),
                      minHeight: 8,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '掌握率 ${(progress * 100).toStringAsFixed(0)}%',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
        ),
        // 开始学习按钮
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => FlashcardStudyScreen(project: project),
                ),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF5C3FBE),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.play_arrow),
              label: const Text('开始学习', style: TextStyle(fontSize: 16)),
            ),
          ),
        ),
        const SizedBox(height: 16),
        // 卡片列表预览
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: project.flashcards.length,
            itemBuilder: (context, index) {
              final card = project.flashcards[index];
              return _FlashcardListItem(card: card, index: index);
            },
          ),
        ),
      ],
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatItem({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }
}

class _FlashcardListItem extends StatelessWidget {
  final Flashcard card;
  final int index;

  const _FlashcardListItem({required this.card, required this.index});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: card.isMastered
              ? Colors.green.shade50
              : const Color(0xFF5C3FBE).withOpacity(0.1),
          child: Icon(
            card.isMastered ? Icons.check : Icons.style,
            color: card.isMastered ? Colors.green : const Color(0xFF5C3FBE),
            size: 18,
          ),
        ),
        title: Text(
          card.front,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        subtitle: Text(
          card.back,
          style: const TextStyle(color: Colors.grey, fontSize: 13),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: card.knownCount + card.unknownCount > 0
            ? _MasteryBadge(rate: card.masteryRate)
            : null,
      ),
    );
  }
}

class _MasteryBadge extends StatelessWidget {
  final double rate;
  const _MasteryBadge({required this.rate});

  @override
  Widget build(BuildContext context) {
    final color = rate >= 0.75
        ? Colors.green
        : rate >= 0.5
            ? Colors.orange
            : Colors.red;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '${(rate * 100).toStringAsFixed(0)}%',
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }
}

// ── Quiz Tab ───────────────────────────────────────────────
class _QuizTab extends StatelessWidget {
  final NotebookProject project;
  const _QuizTab({required this.project});

  @override
  Widget build(BuildContext context) {
    if (project.quizQuestions.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.quiz_outlined, size: 60, color: Colors.grey),
            SizedBox(height: 12),
            Text('该项目没有 Quiz 题目', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0D7377).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.quiz, color: Color(0xFF0D7377), size: 28),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${project.quizQuestions.length} 道题目',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0D7377),
                        ),
                      ),
                      const Text(
                        '单项选择，答题后查看解析',
                        style: TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => QuizScreen(project: project),
                ),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF0D7377),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.play_arrow),
              label: const Text('开始答题', style: TextStyle(fontSize: 16)),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: project.quizQuestions.length,
            itemBuilder: (context, index) {
              final q = project.quizQuestions[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                elevation: 1,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFF0D7377).withOpacity(0.1),
                    child: Text(
                      '${index + 1}',
                      style: const TextStyle(
                        color: Color(0xFF0D7377),
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  title: Text(
                    q.question,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${q.options.length} 个选项',
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
