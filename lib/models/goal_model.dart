import 'package:flutter/material.dart';

/// Goal Model - V6 Soul Update
/// Modelo para metas financeiras (Cofres Líquidos)
class Goal {
  final String id;
  final String title;
  final double targetAmount;
  final double currentAmount;
  final Color color;
  final DateTime? deadline;
  final String? icon;

  Goal({
    required this.id,
    required this.title,
    required this.targetAmount,
    required this.currentAmount,
    required this.color,
    this.deadline,
    this.icon,
  });

  /// Porcentagem de conclusão (0.0 a 1.0)
  double get progress => (currentAmount / targetAmount).clamp(0.0, 1.0);
  
  /// Valor restante para atingir a meta
  double get remaining => (targetAmount - currentAmount).clamp(0.0, double.infinity);
  
  /// Meta atingida?
  bool get isCompleted => currentAmount >= targetAmount;

  /// Criar a partir de JSON (Firestore)
  factory Goal.fromJson(Map<String, dynamic> json, String id) {
    return Goal(
      id: id,
      title: json['title'] ?? 'Meta',
      targetAmount: (json['targetAmount'] ?? 0).toDouble(),
      currentAmount: (json['currentAmount'] ?? 0).toDouble(),
      color: Color(json['color'] ?? 0xFF6C63FF),
      deadline: json['deadline'] != null ? DateTime.parse(json['deadline']) : null,
      icon: json['icon'],
    );
  }

  /// Converter para JSON (Firestore)
  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'targetAmount': targetAmount,
      'currentAmount': currentAmount,
      'color': color.value,
      'deadline': deadline?.toIso8601String(),
      'icon': icon,
    };
  }

  /// Copiar com alterações
  Goal copyWith({
    String? title,
    double? targetAmount,
    double? currentAmount,
    Color? color,
    DateTime? deadline,
    String? icon,
  }) {
    return Goal(
      id: id,
      title: title ?? this.title,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      color: color ?? this.color,
      deadline: deadline ?? this.deadline,
      icon: icon ?? this.icon,
    );
  }
}
