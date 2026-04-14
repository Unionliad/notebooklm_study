import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class AppProvider extends ChangeNotifier {
  List<NotebookProject> _projects = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<NotebookProject> get projects => _projects;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // ── 初始化：从本地读取已保存项目 ──────────────────────────
  Future<void> loadProjects() async {
    _isLoading = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('projects');
      if (raw != null) {
        final List<dynamic> list = jsonDecode(raw);
        _projects = list
            .map((e) => NotebookProject.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      _errorMessage = '加载数据失败: $e';
    }
    _isLoading = false;
    notifyListeners();
  }

  // ── 持久化保存 ────────────────────────────────────────────
  Future<void> _saveProjects() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_projects.map((p) => p.toJson()).toList());
    await prefs.setString('projects', encoded);
  }

  // ── 从 JSON 文件导入 ──────────────────────────────────────
  Future<String?> importFromFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json', 'txt'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return null;

      final file = result.files.first;
      final bytes = file.bytes;
      if (bytes == null) return '无法读取文件内容';

      final content = utf8.decode(bytes);
      final project = _parseContent(content, file.name);
      if (project == null) {
        return '文件格式无效，请检查 JSON 格式是否正确';
      }

      // 避免重复导入（按 title 去重）
      _projects.removeWhere((p) => p.title == project.title);
      _projects.insert(0, project);
      await _saveProjects();
      notifyListeners();
      return null; // null = success
    } catch (e) {
      return '导入失败: $e';
    }
  }

  // ── 解析文件内容 ──────────────────────────────────────────
  NotebookProject? _parseContent(String content, String fileName) {
    try {
      final decoded = jsonDecode(content);
      // 支持单个 project 对象 或 数组
      if (decoded is Map<String, dynamic>) {
        return NotebookProject.fromJson(decoded);
      } else if (decoded is List && decoded.isNotEmpty) {
        return NotebookProject.fromJson(decoded.first as Map<String, dynamic>);
      }
    } catch (_) {
      // 不是合法 JSON，暂不支持
    }
    return null;
  }

  // ── 删除项目 ──────────────────────────────────────────────
  Future<void> deleteProject(String id) async {
    _projects.removeWhere((p) => p.id == id);
    await _saveProjects();
    notifyListeners();
  }

  // ── 更新 Flashcard 记忆评分 ───────────────────────────────
  Future<void> rateFlashcard({
    required String projectId,
    required String cardId,
    required bool known,
  }) async {
    final project = _projects.firstWhere((p) => p.id == projectId);
    final card = project.flashcards.firstWhere((c) => c.id == cardId);
    if (known) {
      card.knownCount++;
    } else {
      card.unknownCount++;
    }
    await _saveProjects();
    notifyListeners();
  }

  // ── 重置某项目的 Flashcard 进度 ───────────────────────────
  Future<void> resetFlashcardProgress(String projectId) async {
    final project = _projects.firstWhere((p) => p.id == projectId);
    for (final card in project.flashcards) {
      card.knownCount = 0;
      card.unknownCount = 0;
    }
    await _saveProjects();
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
