import 'package:flutter/material.dart';

class Project {
  final String id;
  final String name;
  final String? description;
  final int color;
  final String? icon;
  final int totalPomodoroMinutes;
  final bool isActive;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Project({
    required this.id,
    required this.name,
    this.description,
    this.color = 0xFF7C4DFF,
    this.icon,
    this.totalPomodoroMinutes = 0,
    this.isActive = true,
    this.sortOrder = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  Color get colorValue => Color(color);

  Project copyWith({
    String? id,
    String? name,
    String? description,
    int? color,
    String? icon,
    int? totalPomodoroMinutes,
    bool? isActive,
    int? sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Project(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      color: color ?? this.color,
      icon: icon ?? this.icon,
      totalPomodoroMinutes: totalPomodoroMinutes ?? this.totalPomodoroMinutes,
      isActive: isActive ?? this.isActive,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'color': color,
        'icon': icon,
        'totalPomodoroMinutes': totalPomodoroMinutes,
        'isActive': isActive,
        'sortOrder': sortOrder,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Project.fromJson(Map<String, dynamic> json) => Project(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        color: json['color'] as int? ?? 0xFF7C4DFF,
        icon: json['icon'] as String?,
        totalPomodoroMinutes: json['totalPomodoroMinutes'] as int? ?? 0,
        isActive: json['isActive'] as bool? ?? true,
        sortOrder: json['sortOrder'] as int? ?? 0,
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
      );
}

enum SubTaskStatus { backlog, inProgress, done }
