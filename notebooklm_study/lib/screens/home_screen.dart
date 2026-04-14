import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../models/models.dart';
import 'project_detail_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F4FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFF5C3FBE),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'NotebookLM Study',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showFormatInfo(context),
            tooltip: '导入格式说明',
          ),
        ],
      ),
      body: Consumer<AppProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          // 显示错误
          if (provider.errorMessage != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(provider.errorMessage!),
                  backgroundColor: Colors.red,
                  action: SnackBarAction(
                    label: '关闭',
                    textColor: Colors.white,
                    onPressed: provider.clearError,
                  ),
                ),
              );
              provider.clearError();
            });
          }

          if (provider.projects.isEmpty) {
            return _buildEmptyState(context, provider);
          }

          return _buildProjectList(context, provider);
        },
      ),
      floatingActionButton: Consumer<AppProvider>(
        builder: (context, provider, _) => FloatingActionButton.extended(
          onPressed: () => _importFile(context, provider),
          backgroundColor: const Color(0xFF5C3FBE),
          foregroundColor: Colors.white,
          icon: const Icon(Icons.upload_file),
          label: const Text('导入项目'),
        ),
      ),
    );
  }

  // ── 空状态 ──────────────────────────────────────────────
  Widget _buildEmptyState(BuildContext context, AppProvider provider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: const Color(0xFF5C3FBE).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.auto_stories,
                size: 64,
                color: Color(0xFF5C3FBE),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              '还没有导入任何项目',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2D1E6E),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              '将 NotebookLM 的 Flashcard 和 Quiz\n导出为 JSON 文件后，点击下方按钮导入',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: Colors.grey),
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: () => _importFile(context, provider),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF5C3FBE),
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
              ),
              icon: const Icon(Icons.upload_file),
              label: const Text('导入 JSON 文件', style: TextStyle(fontSize: 16)),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => _showFormatInfo(context),
              child: const Text(
                '查看文件格式说明',
                style: TextStyle(color: Color(0xFF5C3FBE)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── 项目列表 ─────────────────────────────────────────────
  Widget _buildProjectList(BuildContext context, AppProvider provider) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: provider.projects.length,
      itemBuilder: (context, index) {
        final project = provider.projects[index];
        return _ProjectCard(
          project: project,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ProjectDetailScreen(projectId: project.id),
            ),
          ),
          onDelete: () => _confirmDelete(context, provider, project),
        );
      },
    );
  }

  // ── 导入文件 ─────────────────────────────────────────────
  Future<void> _importFile(BuildContext context, AppProvider provider) async {
    final error = await provider.importFromFile();
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: Colors.red,
        ),
      );
    } else if (error == null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('导入成功！'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  // ── 删除确认 ─────────────────────────────────────────────
  Future<void> _confirmDelete(
    BuildContext context,
    AppProvider provider,
    NotebookProject project,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除项目'),
        content: Text('确定要删除「${project.title}」吗？此操作无法撤销。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await provider.deleteProject(project.id);
    }
  }

  // ── 格式说明弹窗 ─────────────────────────────────────────
  void _showFormatInfo(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.description, color: Color(0xFF5C3FBE)),
            SizedBox(width: 8),
            Text('JSON 导入格式说明'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '请将以下格式保存为 .json 文件后导入：',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  '''{\n  "title": "项目名称",\n  "flashcards": [\n    {\n      "front": "问题 / 术语",\n      "back": "答案 / 解释"\n    }\n  ],\n  "quiz": [\n    {\n      "question": "题目内容",\n      "options": ["选项A","选项B","选项C","选项D"],\n      "correct": 0,\n      "explanation": "解析（可选）"\n    }\n  ]\n}''',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                '提示：从 NotebookLM 复制 Flashcard 和 Quiz 内容，按此格式整理后保存为 JSON 文件即可。',
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF5C3FBE)),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }
}

// ── 项目卡片 ────────────────────────────────────────────────
class _ProjectCard extends StatelessWidget {
  final NotebookProject project;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _ProjectCard({
    required this.project,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final hasFlashcards = project.flashcards.isNotEmpty;
    final hasQuiz = project.quizQuestions.isNotEmpty;
    final progress = project.overallProgress;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF5C3FBE).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.book,
                      color: Color(0xFF5C3FBE),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      project.title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2D1E6E),
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (v) {
                      if (v == 'delete') onDelete();
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete_outline, color: Colors.red),
                            SizedBox(width: 8),
                            Text('删除', style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                    ],
                    icon: const Icon(Icons.more_vert, color: Colors.grey),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  if (hasFlashcards)
                    _Chip(
                      icon: Icons.style,
                      label: '${project.flashcards.length} 张卡片',
                      color: const Color(0xFF5C3FBE),
                    ),
                  if (hasFlashcards && hasQuiz) const SizedBox(width: 8),
                  if (hasQuiz)
                    _Chip(
                      icon: Icons.quiz,
                      label: '${project.quizQuestions.length} 道题目',
                      color: const Color(0xFF0D7377),
                    ),
                ],
              ),
              if (hasFlashcards) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Text(
                      '掌握进度',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const Spacer(),
                    Text(
                      '${project.masteredCount}/${project.flashcards.length}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF5C3FBE),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: Colors.grey.shade200,
                    color: progress == 1.0 ? Colors.green : const Color(0xFF5C3FBE),
                    minHeight: 6,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _Chip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
