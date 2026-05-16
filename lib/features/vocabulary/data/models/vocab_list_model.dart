import '../../domain/entities/vocab_list.dart';

class VocabListModel extends VocabList {
  const VocabListModel({
    required super.id,
    required super.collectionId,
    required super.name,
    super.description,
    super.itemCount,
    super.isCompleted,
    required super.createdAt,
    required super.updatedAt,
  });

  factory VocabListModel.fromMap(Map<String, dynamic> map) => VocabListModel(
        id: map['id'] as String,
        collectionId: map['collection_id'] as String,
        name: map['name'] as String,
        description: map['description'] as String?,
        itemCount: map['itemCount'] as int? ?? 0,
        isCompleted: (map['completed'] as int? ?? 0) == 1,
        createdAt: DateTime.parse(map['created_at'] as String),
        updatedAt: DateTime.parse(map['updated_at'] as String),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'collection_id': collectionId,
        'name': name,
        'description': description,
        'completed': isCompleted ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };
}
