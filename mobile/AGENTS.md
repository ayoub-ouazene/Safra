# Safra Mobile - Flutter Instructions

## Read first
- ../AGENTS.md
- ../docs/SAFRA_MASTER_CONTEXT.md
- documents/DESIGN_SYSTEM.md
- documents/FLUTTER_GUIDE.md
- documents/LOCAL_CACHE_SCHEMA.md
- ../docs/API_CONTRACT.md

## Architecture
Use feature-first architecture.

Each complex feature should separate:
- data/
  - datasources/
  - models/
  - repositories/
- domain/
  - entities/
  - repositories/
  - usecases/
- presentation/
  - pages/
  - providers/
  - widgets/

Keep the architecture proportional to feature complexity.

## Existing application
- lib/main.dart
- lib/app/app.dart
- lib/app/app_router.dart
- lib/core/theme/
- lib/features/welcome/

Do not replace the existing application foundation.

## State management
- Use Riverpod.
- Use GoRouter for navigation.
- Use Dio through the shared network layer.
- Widgets must not directly call APIs or databases.

## Design
- Follow the existing Safra theme.
- Font: Inter.
- Primary: #16806C.
- Background: #F4F8F5.
- Text: #24342F.
- Follow existing spacing, typography and shapes.
- Reuse shared widgets.

## Quality
- Handle loading, error, empty and success states.
- Support responsive layouts.
- Prepare layouts for Arabic RTL and French.
- Add widget and unit tests.
- Never hardcode API secrets.
- Never implement backend business rules only in Flutter.
