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
}

enum SubTaskStatus { backlog, inProgress, done }
