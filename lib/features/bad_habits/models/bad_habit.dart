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

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'color': color,
        'icon': icon,
        'isActive': isActive,
        'sortOrder': sortOrder,
        'createdAt': createdAt.toIso8601String(),
      };

  factory BadHabit.fromJson(Map<String, dynamic> json) => BadHabit(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        color: json['color'] as int? ?? 0xFFEF5350,
        icon: json['icon'] as String?,
        isActive: json['isActive'] as bool? ?? true,
        sortOrder: json['sortOrder'] as int? ?? 0,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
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

  Map<String, dynamic> toJson() => {
        'id': id,
        'badHabitId': badHabitId,
        'occurredAt': occurredAt.toIso8601String(),
        'notes': notes,
      };

  factory BadHabitLog.fromJson(Map<String, dynamic> json) => BadHabitLog(
        id: json['id'] as String,
        badHabitId: json['badHabitId'] as String,
        occurredAt: DateTime.parse(json['occurredAt'] as String),
        notes: json['notes'] as String?,
      );
}
