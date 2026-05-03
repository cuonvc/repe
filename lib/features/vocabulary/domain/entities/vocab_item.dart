class VocabItem {
  final String id;
  final String listId;
  final String key;
  final String value;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  const VocabItem({
    required this.id,
    required this.listId,
    required this.key,
    required this.value,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
  });

  VocabItem copyWith({
    String? key,
    String? value,
    int? sortOrder,
    DateTime? updatedAt,
  }) =>
      VocabItem(
        id: id,
        listId: listId,
        key: key ?? this.key,
        value: value ?? this.value,
        sortOrder: sortOrder ?? this.sortOrder,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}
