import 'package:flutter/material.dart';

class BadHabit {
  final String id;
  final String name;
  final String? description;
  final int color;
  final String? icon;
  final bool isActive;
  final int sortOrder;
  final DateTime createdAt;

  const BadHabit({
    required this.id,
    required this.name,
    this.description,
    this.color = 0xFFEF5350,
    this.icon,
    this.isActive = true,
    this.sortOrder = 0,
    required this.createdAt,
  });

  Color get colorValue => Color(color);

  BadHabit copyWith({
    String? id,
    String? name,
    String? description,
    int? color,
    String? icon,
    bool? isActive,
    int? sortOrder,
    DateTime? createdAt,
  }) {
    return BadHabit(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      color: color ?? this.color,
      icon: icon ?? this.icon,
      isActive: isActive ?? this.isActive,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class BadHabitLog {
  final String id;
  final String badHabitId;
  final DateTime occurredAt;
  final String? notes;

  const BadHabitLog({
    required this.id,
    required this.badHabitId,
    required this.occurredAt,
    this.notes,
  });
}
