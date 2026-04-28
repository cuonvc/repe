import 'package:equatable/equatable.dart';

class VocabItem extends Equatable {
  final String id;
  final String listId;
  final String keyText;
  final String valueText;
  final DateTime createdAt;
  final DateTime updatedAt;

  const VocabItem({
    required this.id,
    required this.listId,
    required this.keyText,
    required this.valueText,
    required this.createdAt,
    required this.updatedAt,
  });

  VocabItem copyWith({
    String? id,
    String? listId,
    String? keyText,
    String? valueText,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return VocabItem(
      id: id ?? this.id,
      listId: listId ?? this.listId,
      keyText: keyText ?? this.keyText,
      valueText: valueText ?? this.valueText,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'listId': listId,
      'keyText': keyText,
      'valueText': valueText,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory VocabItem.fromMap(Map<String, dynamic> map) {
    return VocabItem(
      id: map['id'],
      listId: map['listId'],
      keyText: map['keyText'],
      valueText: map['valueText'],
      createdAt: DateTime.parse(map['createdAt']),
      updatedAt: DateTime.parse(map['updatedAt']),
    );
  }

  @override
  List<Object?> get props =>
      [id, listId, keyText, valueText, createdAt, updatedAt];
}
