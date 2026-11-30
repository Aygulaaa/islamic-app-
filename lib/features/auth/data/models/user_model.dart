import 'package:islamic_app/core/entities/user_entity.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class UserModel extends User {
  const UserModel({
    required super.id,
    required super.name,
    super.age,
    super.religion,
    super.totalPoints,
    super.coins,
    super.dailyNamaz,
    super.totalNamaz,
    super.createdAt,
    super.updatedAt,
  });

  factory UserModel.fromSupabase(sb.User supabaseUser) {
    final data = supabaseUser.userMetadata ?? {};

    return UserModel(
      id: supabaseUser.id,
      name: data['name'] ?? supabaseUser.email?.split('@')[0] ?? 'User',
      age: data['age'] as int?,
      religion: data['religion'] as String?,
      totalPoints: data['total_points'] ?? 0,
      coins: data['coins'] ?? 0,
      dailyNamaz: data['daily_namaz'] ?? 0,
      totalNamaz: data['total_namaz'] ?? 0,
      createdAt: DateTime.parse(supabaseUser.createdAt),
      updatedAt: supabaseUser.updatedAt != null
          ? DateTime.parse(supabaseUser.updatedAt!)
          : null,
    );
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      name: json['name'] as String,
      age: json['age'] as int?,
      religion: json['religion'] as String?,
      totalPoints: json['total_points'] as int? ?? 0,
      coins: json['coins'] as int? ?? 0,
      dailyNamaz: json['daily_namaz'] as int? ?? 0,
      totalNamaz: json['total_namaz'] as int? ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'age': age,
      'religion': religion,
      'total_points': totalPoints,
      'coins': coins,
      'daily_namaz': dailyNamaz,
      'total_namaz': totalNamaz,
    };
  }
}
