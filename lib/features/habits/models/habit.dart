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

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'frequencyType': frequencyType.index,
        'frequencyDays': frequencyDays,
        'weeklyFrequency': weeklyFrequency,
        'color': color,
        'icon': icon,
        'isActive': isActive,
        'showOnDashboard': showOnDashboard,
        'sortOrder': sortOrder,
        'trackStreak': trackStreak,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Habit.fromJson(Map<String, dynamic> json) => Habit(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        frequencyType: FrequencyType.values[json['frequencyType'] as int? ?? 0],
        frequencyDays: json['frequencyDays'] as String?,
        weeklyFrequency: json['weeklyFrequency'] as int?,
        color: json['color'] as int? ?? 0xFF7C4DFF,
        icon: json['icon'] as String?,
        isActive: json['isActive'] as bool? ?? true,
        showOnDashboard: json['showOnDashboard'] as bool? ?? true,
        sortOrder: json['sortOrder'] as int? ?? 0,
        trackStreak: json['trackStreak'] as bool? ?? true,
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
      );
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

  Map<String, dynamic> toJson() => {
        'id': id,
        'habitId': habitId,
        'date': date.toIso8601String(),
        'completedAt': completedAt.toIso8601String(),
      };

  factory HabitLog.fromJson(Map<String, dynamic> json) => HabitLog(
        id: json['id'] as String,
        habitId: json['habitId'] as String,
        date: DateTime.parse(json['date'] as String),
        completedAt: DateTime.parse(json['completedAt'] as String),
      );
}
