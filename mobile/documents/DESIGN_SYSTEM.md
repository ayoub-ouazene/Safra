# Safra Mobile Design System

The original Safra design board and the Traveler and Agency screenshots guide the app's layout, typography and branding. The application palette below is shared by both portals. The official logo keeps its original green and gold artwork.

## Colors

| Token | Hex | Use |
|---|---|---|
| `background` | `#FAF8F2` | Page canvas |
| `surface` | `#FFFFFF` | Cards, inputs, dialogs and navigation |
| `neutralSurface` | `#F1F0E8` | Disabled controls and draft or inactive surfaces |
| `ink` | `#203C35` | Main text and headings |
| `muted` | `#596F65` | Supporting text and inactive icons |
| `line` | `#E5E5DA` | Dividers and borders |
| `primary` | `#147D6B` | Actions, focus, selected tabs and prices |
| `goldenYellow` | `#E9B44C` | Gold accent |
| `warmSand` | `#F4E7D3` | Welcome and onboarding panels |
| `sage` | `#E4F1EB` | Selected tabs, filters and profile avatars |
| `softGold` | `#FFF1D2` | Pending requests and onboarding highlights |
| `terracotta` | `#C87955` | Landscape icon when an expedition has no available photograph |

Use `SafraStatusTone.fromStatus` for backend statuses. Preserve the status label or icon with its color.

| Meaning | Background | Text |
|---|---|---|
| Confirmed, approved, published, verified | `#E4F1EB` | `#147966` |
| Pending review or cancellation requested | `#FFF1D2` | `#946200` |
| Waiting list or information | `#EAF0FC` | `#365BA3` |
| Rejected, cancelled or error | `#FDEBEC` | `#B83A3A` |
| Draft, inactive or unverified | `#F1F0E8` | `#62695F` |
| Featured or premium | `#FFF1D2` | `#946200` |

All six text and background pairs meet 4.5:1 contrast. Muted sage text and success text use darker shades for small labels on ivory and mint. Enabled secondary actions have an emerald outline. Disabled actions use neutral text and borders. The shared bottom bar pairs a mint indicator with emerald selection.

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

Both portals use `SafraLogo` with the official bilingual artwork in `assets/branding/safra_full_logo.svg`. Preserve its aspect ratio and original colors.

## Images and icons

- `assets/images/trips/`: licensed trip/destination photos or controlled development placeholders.
- `assets/icons/`: app-specific custom SVG icons if any.
- Use one coherent icon family (e.g. Material Symbols or Lucide) consistently.
- Do not use emojis as navigation icons.
- Provide image aspect ratios and placeholders; avoid layout shifts while images load.

## Localization readiness

MVP design in the PDF is primarily English. Build text through localization keys (`.arb`) rather than hardcoded labels. Layout must be prepared for Arabic RTL and French later. The Arabic font choice and final translation review remain separate tasks; do not guess Arabic copy for legal/consent text.
