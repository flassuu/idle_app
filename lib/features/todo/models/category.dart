import 'package:flutter/material.dart';

class TaskCategory {
  final String id;
  final String name;
  final int color;
  final String? icon;
  final int sortOrder;

  const TaskCategory({
    required this.id,
    required this.name,
    this.color = 0xFF7C4DFF,
    this.icon,
    this.sortOrder = 0,
  });

  Color get colorValue => Color(color);

  TaskCategory copyWith({
    String? id,
    String? name,
    int? color,
    String? icon,
    int? sortOrder,
  }) {
    return TaskCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      icon: icon ?? this.icon,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'color': color,
        'icon': icon,
        'sortOrder': sortOrder,
      };

  factory TaskCategory.fromJson(Map<String, dynamic> json) => TaskCategory(
        id: json['id'] as String,
        name: json['name'] as String,
        color: json['color'] as int? ?? 0xFF7C4DFF,
        icon: json['icon'] as String?,
        sortOrder: json['sortOrder'] as int? ?? 0,
      );
}
