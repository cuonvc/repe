import 'package:equatable/equatable.dart';

class VocabList extends Equatable {
  final String id;
  final String collectionId;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;

  const VocabList({
    required this.id,
    required this.collectionId,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
  });

  VocabList copyWith({
    String? id,
    String? collectionId,
    String? name,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return VocabList(
      id: id ?? this.id,
      collectionId: collectionId ?? this.collectionId,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'collectionId': collectionId,
      'name': name,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory VocabList.fromMap(Map<String, dynamic> map) {
    return VocabList(
      id: map['id'],
      collectionId: map['collectionId'],
      name: map['name'],
      createdAt: DateTime.parse(map['createdAt']),
      updatedAt: DateTime.parse(map['updatedAt']),
    );
  }

  @override
  List<Object?> get props => [id, collectionId, name, createdAt, updatedAt];
}
