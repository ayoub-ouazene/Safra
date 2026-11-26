# Safra Mobile Design System (from approved Safra Design PDF)

This file records the exact design foundation visible in `Safra Design.pdf` (single-page design board, heading `SAFRA · VISUAL DESIGN SYSTEM`). Do not invent replacement tokens during implementation.

## Colors

| Token | Hex | Intended use |
|---|---|---|
| `ink` | `#24342F` | Main text/headings |
| `muted` | `#66817A` | Secondary text and metadata |
| `background` | `#F4F8F5` | Main app background |
| `surface` | `#FFFFFF` | Cards, sheets, input surfaces |
| `primary` | `#16806C` | Primary actions, active navigation |
| `mint` | `#7ECFBC` | Supporting accent |
| `sage` | `#DCEFE6` | Subtle selected backgrounds |
| `goldenYellow` | `#E9B949` | Carefully used emphasis |
| `paleYellow` | `#FFF4CD` | Soft notice/information background |
| `line` | `#D7E7E0` | 1px borders/dividers |

Do not reintroduce the removed colors `#173B35` or `#F5C84C`. Use semantic tokens rather than hardcoded hex values in screen widgets.

## Typography

- Font family: **Inter**.
- Page title: 24px / SemiBold.
- Section heading: 18px / SemiBold.
- Card title: 15–16px / SemiBold.
- Body: 14–15px / Regular.
- Secondary text: 13px / Regular.
- Caption/metadata: 12px / Regular.
- Button label: 14–15px / Medium or SemiBold.

Use consistent line height and restrained weights. Avoid oversized headings and excessive bold text. Use tabular figures for DZD prices and counts where helpful.

## Spacing and shape

- Screen horizontal padding: 20px.
- Main section spacing: 24px.
- Component gaps: 8–16px.
- Input/button height: 48–52px.
- Card radius: 12px.
- Button radius: 10px.
- Small badge radius: 8px.
- Borders: subtle 1px `line` token.
- Shadows: minimal; do not add shadow by default.
- Use a 4px base spacing grid and prefer multiples of 4/8.

## Interaction states

Reusable controls should provide default, focused, pressed, selected, disabled, loading and error states as appropriate. Use accessible contrast. Do not use color alone to communicate reservation status; pair with text/icon.

## Flutter implementation files

Create these files under `lib/core/theme/`:

- `safra_colors.dart`
- `safra_typography.dart`
- `safra_spacing.dart`
- `safra_shapes.dart`
- `safra_theme.dart`

Create reusable components under `lib/core/widgets/`, not copies inside every feature.

## Brand assets

Place finalized assets in `assets/branding/`:

- `safra_logo_primary.svg` (when approved/exported)
- `safra_logo_arabic.svg` (if part of final brand kit)
- `safra_logo_bilingual.svg` (if available)
- `safra_app_icon.png` or generated platform icon source

The current design PDF includes logo concepts at the top but is not a clean vector export. Do not crop a tiny screenshot and use it as a production logo. Import approved SVG/PNG exports from Figma when the logo is finalized.

## Images and icons

- `assets/images/trips/`: licensed trip/destination photos or controlled development placeholders.
- `assets/icons/`: app-specific custom SVG icons if any.
- Use one coherent icon family (e.g. Material Symbols or Lucide) consistently.
- Do not use emojis as navigation icons.
- Provide image aspect ratios and placeholders; avoid layout shifts while images load.

## Localization readiness

MVP design in the PDF is primarily English. Build text through localization keys (`.arb`) rather than hardcoded labels. Layout must be prepared for Arabic RTL and French later. The Arabic font choice and final translation review remain separate tasks; do not guess Arabic copy for legal/consent text.
