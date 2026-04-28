import 'package:equatable/equatable.dart';
import '../../models/collection.dart';

abstract class CollectionEvent extends Equatable {
  const CollectionEvent();

  @override
  List<Object> get props => [];
}

class LoadCollections extends CollectionEvent {}

class AddCollection extends CollectionEvent {
  final String name;

  const AddCollection(this.name);

  @override
  List<Object> get props => [name];
}

class UpdateCollection extends CollectionEvent {
  final Collection collection;

  const UpdateCollection(this.collection);

  @override
  List<Object> get props => [collection];
}

class DeleteCollection extends CollectionEvent {
  final String id;

  const DeleteCollection(this.id);

  @override
  List<Object> get props => [id];
}
