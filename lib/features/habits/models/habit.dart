import 'package:flutter/material.dart';

enum FrequencyType { daily, weekly, custom }

class Habit {
  final String id;
  final String name;
  final String? description;
  final FrequencyType frequencyType;
  final String? frequencyDays;
  final int? weeklyFrequency;
  final int color;
  final String? icon;
  final bool isActive;
  final bool showOnDashboard;
  final int sortOrder;
  final bool trackStreak;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Habit({
    required this.id,
    required this.name,
    this.description,
    this.frequencyType = FrequencyType.daily,
    this.frequencyDays,
    this.weeklyFrequency,
    this.color = 0xFF7C4DFF,
    this.icon,
    this.isActive = true,
    this.showOnDashboard = true,
    this.sortOrder = 0,
    this.trackStreak = true,
    required this.createdAt,
    required this.updatedAt,
  });

  Color get colorValue => Color(color);

  Habit copyWith({
    String? id,
    String? name,
    String? description,
    FrequencyType? frequencyType,
    String? frequencyDays,
    int? weeklyFrequency,
    int? color,
    String? icon,
    bool? isActive,
    bool? showOnDashboard,
    int? sortOrder,
    bool? trackStreak,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Habit(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      frequencyType: frequencyType ?? this.frequencyType,
      frequencyDays: frequencyDays ?? this.frequencyDays,
      weeklyFrequency: weeklyFrequency ?? this.weeklyFrequency,
      color: color ?? this.color,
      icon: icon ?? this.icon,
      isActive: isActive ?? this.isActive,
      showOnDashboard: showOnDashboard ?? this.showOnDashboard,
      sortOrder: sortOrder ?? this.sortOrder,
      trackStreak: trackStreak ?? this.trackStreak,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class HabitLog {
  final String id;
  final String habitId;
  final DateTime date;
  final DateTime completedAt;

  const HabitLog({
    required this.id,
    required this.habitId,
    required this.date,
    required this.completedAt,
  });
}
