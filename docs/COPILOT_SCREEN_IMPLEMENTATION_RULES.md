# Safra — Mandatory Screen Implementation Rules

Before implementing any screen, you MUST:

1. Inspect the exact corresponding Figma frame using the connected Figma MCP.
2. Inspect the corresponding screenshot inside `docs/design/traveler/`.
3. Use both references to understand the complete design.
4. Never invent, redesign, simplify, or modify existing design decisions.
5. Use the actual project logos, fonts, icons, images and theme assets. Never generate replacements.
6. Reuse existing widgets and components whenever appropriate.
7. Respect the existing Flutter architecture and folder structure.
8. Implement all visible interactions and navigation.
9. Use the mock repositories and realistic mock data during this phase.
10. Do not introduce backend dependencies prematurely.

For every implementation:

- Match the Figma layout, dimensions, typography, colors, spacing, borders, shadows, icons and component hierarchy.
- Preserve all displayed text and labels.
- Implement loading, empty, error and success states only where supported by the design or required for functional behavior.
- Ensure navigation works in both directions where applicable.
- Avoid duplicated widgets and unnecessary code.
- Do not modify unrelated screens or modules.

After implementation:

1. Run Flutter analysis.
2. Fix compilation and lint errors.
3. Compare the implemented screen against its screenshot and Figma frame.
4. Report completed functionality and remaining differences.

**Important:** The Figma design is the authority. Screenshots are visual verification references. Your personal design preferences are not relevant to this task.