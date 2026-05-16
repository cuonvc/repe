class VocabList {
  final String id;
  final String collectionId;
  final String name;
  final String? description;
  final int itemCount;
  final bool isCompleted;
  final DateTime createdAt;
  final DateTime updatedAt;

  const VocabList({
    required this.id,
    required this.collectionId,
    required this.name,
    this.description,
    this.itemCount = 0,
    this.isCompleted = false,
    required this.createdAt,
    required this.updatedAt,
  });

  VocabList copyWith({
    String? name,
    String? description,
    int? itemCount,
    bool? isCompleted,
    DateTime? updatedAt,
  }) =>
      VocabList(
        id: id,
        collectionId: collectionId,
        name: name ?? this.name,
        description: description ?? this.description,
        itemCount: itemCount ?? this.itemCount,
        isCompleted: isCompleted ?? this.isCompleted,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}
