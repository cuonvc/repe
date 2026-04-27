# BLoC & State Management Patterns

We use the `flutter_bloc` package for predictable state management.

## Naming Conventions

### Events
Events should be named in the **Past Tense** as they describe something that *happened*.
- **Format:** `[Subject][Verb]` (e.g., `CounterIncremented`, `UserLoggedOut`, `SettingsChanged`).
- **Avoid:** `IncrementCounter` (this is a command, not an event).

### States
States should represent a **Snapshot** of the UI at a point in time.
- **Format:** `[Feature][Status]` (e.g., `LoginInitial`, `LoginInProgress`, `LoginSuccess`, `LoginFailure`).
- **Standard States:** Always include `Initial`, `Loading`, `Loaded`, and `Error` if applicable.

## Best Practices

1.  **Immutability:** All States and Events MUST extend `Equatable` to ensure efficient UI rebuilds.
2.  **Logic-Free UI:** Pages should only dispatch events and react to states. No business logic in the `build` method.
3.  **One BLoC per Feature/Major Widget:** Don't create a "God BLoC" for the entire app. Split them by responsibility.
4.  **Use Cubit for Simple Logic:** If there are no complex event transformations (like debouncing), prefer `Cubit` for brevity.

## Example

```dart
// Event
class SearchSubmitted extends SearchEvent {
  final String query;
  const SearchSubmitted(this.query);
  @override
  List<Object> get props => [query];
}

// State
class SearchSuccess extends SearchState {
  final List<Result> results;
  const SearchSuccess(this.results);
}
```
