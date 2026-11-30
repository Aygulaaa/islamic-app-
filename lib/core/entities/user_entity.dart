import 'package:equatable/equatable.dart';

class User extends Equatable {
  final String id;
  final String name;
  final int? age;
  final String? religion;
  final int totalPoints;
  final int coins;
  final int dailyNamaz;
  final int totalNamaz;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const User({
    required this.id,
    required this.name,
    this.age,
    this.religion,
    this.totalPoints = 0,
    this.coins = 0,
    this.dailyNamaz = 0,
    this.totalNamaz = 0,
    this.createdAt,
    this.updatedAt,
  });

  User copyWith({
    String? id,
    String? name,
    int? age,
    String? religion,
    int? totalPoints,
    int? coins,
    int? dailyNamaz,
    int? totalNamaz,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      age: age ?? this.age,
      religion: religion ?? this.religion,
      totalPoints: totalPoints ?? this.totalPoints,
      coins: coins ?? this.coins,
      dailyNamaz: dailyNamaz ?? this.dailyNamaz,
      totalNamaz: totalNamaz ?? this.totalNamaz,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    age,
    religion,
    totalPoints,
    coins,
    dailyNamaz,
    totalNamaz,
    createdAt,
    updatedAt,
  ];
}
