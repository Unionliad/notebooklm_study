import 'package:flutter/foundation.dart';

// ─────────────────────────────────────────────
//  Flashcard
// ─────────────────────────────────────────────
class Flashcard {
  String id;
  String front;
  String back;
  int knownCount;
  int unknownCount;

  Flashcard({
    required this.id,
    required this.front,
    required this.back,
    this.knownCount = 0,
    this.unknownCount = 0,
  });

  double get masteryRate {
    final total = knownCount + unknownCount;
    if (total == 0) return 0.0;
    return knownCount / total;
  }

  bool get isMastered => masteryRate >= 0.75 && knownCount >= 2;

  factory Flashcard.fromJson(Map<String, dynamic> json) => Flashcard(
        id: json['id']?.toString() ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        front: json['front'] ?? json['term'] ?? json['question'] ?? '',
        back: json['back'] ?? json['definition'] ?? json['answer'] ?? '',
        knownCount: json['knownCount'] ?? 0,
        unknownCount: json['unknownCount'] ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'front': front,
        'back': back,
        'knownCount': knownCount,
        'unknownCount': unknownCount,
      };

  Flashcard copyWith({
    String? id,
    String? front,
    String? back,
    int? knownCount,
    int? unknownCount,
  }) =>
      Flashcard(
        id: id ?? this.id,
        front: front ?? this.front,
        back: back ?? this.back,
        knownCount: knownCount ?? this.knownCount,
        unknownCount: unknownCount ?? this.unknownCount,
      );
}

// ─────────────────────────────────────────────
//  QuizQuestion
// ─────────────────────────────────────────────
class QuizQuestion {
  String id;
  String question;
  List<String> options;
  int correctIndex;
  String? explanation;

  QuizQuestion({
    required this.id,
    required this.question,
    required this.options,
    required this.correctIndex,
    this.explanation,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    int correctIndex = 0;
    if (json['correct'] is int) {
      correctIndex = json['correct'];
    } else if (json['correctIndex'] is int) {
      correctIndex = json['correctIndex'];
    } else if (json['answer'] is String) {
      final ans = (json['answer'] as String).trim().toUpperCase();
      if (ans.isNotEmpty && ans.codeUnitAt(0) >= 65) {
        correctIndex = ans.codeUnitAt(0) - 65; // 'A' = 65
      }
    }

    final List<String> opts = [];
    if (json['options'] is List) {
      opts.addAll((json['options'] as List).map((e) => e.toString()));
    }

    return QuizQuestion(
      id: json['id']?.toString() ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      question: json['question'] ?? '',
      options: opts,
      correctIndex: opts.isEmpty ? 0 : correctIndex.clamp(0, opts.length - 1),
      explanation: json['explanation'],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'question': question,
        'options': options,
        'correctIndex': correctIndex,
        'explanation': explanation,
      };
}

// ─────────────────────────────────────────────
//  NotebookProject
// ─────────────────────────────────────────────
class NotebookProject {
  String id;
  String title;
  List<Flashcard> flashcards;
  List<QuizQuestion> quizQuestions;
  DateTime createdAt;

  NotebookProject({
    required this.id,
    required this.title,
    required this.flashcards,
    required this.quizQuestions,
    required this.createdAt,
  });

  int get masteredCount => flashcards.where((f) => f.isMastered).length;

  double get overallProgress =>
      flashcards.isEmpty ? 0.0 : masteredCount / flashcards.length;

  factory NotebookProject.fromJson(Map<String, dynamic> json) {
    final flashcardList = (json['flashcards'] as List? ?? [])
        .map((e) => Flashcard.fromJson(e as Map<String, dynamic>))
        .toList();

    final rawQuiz =
        json['quiz'] as List? ?? json['quizQuestions'] as List? ?? [];
    final quizList = rawQuiz
        .map((e) => QuizQuestion.fromJson(e as Map<String, dynamic>))
        .toList();

    return NotebookProject(
      id: json['id']?.toString() ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      title: json['title'] ?? 'Unnamed Project',
      flashcards: flashcardList,
      quizQuestions: quizList,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt']) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'flashcards': flashcards.map((f) => f.toJson()).toList(),
        'quiz': quizQuestions.map((q) => q.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
      };
}
