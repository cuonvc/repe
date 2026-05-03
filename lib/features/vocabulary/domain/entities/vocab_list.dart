class VocabList {
  final String id;
  final String collectionId;
  final String name;
  final String? description;
  final DateTime createdAt;
  final DateTime updatedAt;

  const VocabList({
    required this.id,
    required this.collectionId,
    required this.name,
    this.description,
    required this.createdAt,
    required this.updatedAt,
  });

  VocabList copyWith({
    String? name,
    String? description,
    DateTime? updatedAt,
  }) =>
      VocabList(
        id: id,
        collectionId: collectionId,
        name: name ?? this.name,
        description: description ?? this.description,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}
