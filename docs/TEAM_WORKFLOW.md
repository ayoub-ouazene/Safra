# Safra Development Workflow

## 1. Team roles

| Responsibility | Owner | Collaboration |
|---|---|---|
| Project/technical leadership and backend | Team Member 1 | All members review integration and domain behavior |
| Flutter development lead | Team Member 2 | All members contribute to Flutter screens/components |
| UI/UX design lead | Team Member 3 | All members collaborate on UI decisions |
| Test and integration | All members | Feature owner supplies test cases |

## 2. Branch strategy

Use short-lived feature branches, for example:

- `feat/flutter-design-system`
- `feat/traveler-auth`
- `feat/trip-discovery`
- `feat/dynamic-booking-form`
- `feat/reservation-api`

Protect the main branch. Require a pull request and at least one reviewer. Avoid long-lived branches that diverge for weeks.

## 3. Vertical-slice workflow

For each feature:

1. Read the relevant master context, API contract and Copilot prompt.
2. Confirm acceptance criteria and any open decision.
3. Define/confirm API contract and data model.
4. Build backend/service/test or Flutter UI/repository/test in small steps.
5. Use mock repositories when API is not ready; keep the same repository interface.
6. Integrate against staging API.
7. Test loading, empty, error, success and offline states.
8. Review permissions, logs, accessibility and responsiveness.
9. Update docs and decision register.
10. Merge after review and CI checks.

## 4. Definition of ready

- User story and role are clear.
- Figma screen exists or design decision is explicit.
- Data ownership and access rules are defined.
- API request/response shape is agreed.
- Acceptance criteria and edge cases listed.

## 5. Definition of done

- Code follows the selected architecture.
- Input, permission and state validation occur on backend where authoritative.
- Unit/integration/widget tests cover critical paths.
- Lint/type checks pass.
- Error/loading/empty/offline states are implemented.
- Accessibility and localization are considered.
- Docs and API contract updated.
- No hardcoded secrets or future-scope functionality added.

## 6. Copilot collaboration

- Ask Copilot to inspect the repository and summarize before large edits.
- Give it one numbered prompt from `.github/prompts/` at a time.
- Require it to list files changed and commands/tests actually run.
- Review migrations, authorization and transaction logic manually.
- Do not accept broad refactors mixed into a feature task.
