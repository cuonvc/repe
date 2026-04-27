# Flutter Architecture: Feature-First

This project follows a **Feature-First** architecture combined with **Clean Architecture** principles.

## Directory Structure

```
lib/
├── core/                # Cross-cutting concerns
│   ├── constants/       # App-wide constants
│   ├── error/           # Exception and Failure classes
│   ├── theme/           # App themes and colors
│   └── utils/           # Extension methods, formatters, etc.
├── features/            # Independent business features
│   └── [feature_name]/  # Example: "authentication"
│       ├── data/        # Data Layer: Repositories, Data Sources, Models
│       ├── domain/      # Domain Layer: Entities, Use Cases, Repository Interfaces
│       └── presentation/# Presentation Layer: Blocs, Pages, Widgets
└── main.dart            # Entry point
```

## Layers

### 1. Domain Layer (Pure Dart)
The "heart" of the feature. It should NOT depend on any other layers or Flutter-specific packages.
- **Entities:** Simple Dart objects representing the business data.
- **Repositories (Interface):** Abstract classes defining the contract for data operations.
- **Use Cases:** Classes that perform a single business operation.

### 2. Data Layer
Handles data retrieval and persistence.
- **Models:** Extends Entities with JSON serialization logic (e.g., `fromJson`).
- **Data Sources:** API clients (Remote) or Local storage (Local).
- **Repositories (Implementation):** Implements the domain interfaces.

### 3. Presentation Layer
Everything related to the UI and State Management.
- **Blocs/Cubits:** Logic to manage UI state.
- **Pages:** The main screens.
- **Widgets:** Small, reusable UI components specific to the feature.
