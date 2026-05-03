import '../../domain/entities/vocab_item.dart';

class VocabItemModel extends VocabItem {
  const VocabItemModel({
    required super.id,
    required super.listId,
    required super.key,
    required super.value,
    required super.sortOrder,
    required super.createdAt,
    required super.updatedAt,
  });

  factory VocabItemModel.fromMap(Map<String, dynamic> map) => VocabItemModel(
        id: map['id'] as String,
        listId: map['list_id'] as String,
        key: map['key_word'] as String,
        value: map['value_word'] as String,
        sortOrder: map['sort_order'] as int,
        createdAt: DateTime.parse(map['created_at'] as String),
        updatedAt: DateTime.parse(map['updated_at'] as String),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'list_id': listId,
        'key_word': key,
        'value_word': value,
        'sort_order': sortOrder,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };
}
