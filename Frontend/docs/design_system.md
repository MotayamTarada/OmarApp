# BROVIAL Design System

The design system is code in `lib/core/theme/` and `lib/core/widgets/`. This file explains the tokens and the rules behind them. If this file and the code disagree, the code is correct.

## Principles

1. **Black, yellow, white.** `#111111`, `#FFC400`, `#FFFFFF`. Yellow is a fill (buttons, icon tiles, the CTA band) or an accent on dark. It is never text or a thin line on white, because that is only 1.6:1. Text on yellow is always black.
2. **One primary action per screen.** Only the main action is a yellow `BrovialButton`. Other actions use `.secondary` (outlined) or `.ghost` (text).
3. **Light and dark.** The app follows the system setting. Users can override it on the account page (System / Hell / Dunkel), and the choice is stored in secure storage.
4. **Color never carries meaning alone.** Status chips always have a label and an icon.
5. **AA contrast everywhere.** `test/theme_test.dart` checks every text/surface pair and every status tone in both modes.

## Tokens

| File | Contents |
|---|---|
| `app_colors.dart` | `BrovialColors`: brand primitives that look the same in both modes. `BrovialPalette`: semantic colors per mode, read with `context.palette`. `StatusTone` + `ToneColors`: colors for chips, badges and banners. |
| `app_spacing.dart` | 8 px grid: `AppSpacing.s4 … s64`, `card` (24), `cardCompact` (16), `section(compact)`. `Gap.h8`, `Gap.w12`, … for spacing between widgets. |
| `app_radius.dart` | `sm 8`, `md 12` (inputs, buttons, chips), `lg 16` (cards, dialogs), `xl 24`, `pill`. |
| `app_shadows.dart` | `card` / `raised`: soft, low-opacity shadows in light mode. Dark mode uses none and separates elements with a surface step and a border. |
| `app_typography.dart` | Inter (bundled, OFL, Latin subset; no Google CDN request). Display 56/44/36, Headline 32/28/24, Title 20/16/14, Body 16/14/12, Label 14/12/11. Use `AppTypography.tabular` for amounts. |
| `app_motion.dart` | `fast` 150 ms, `medium` 200 ms, `slow` 250 ms, `easeOutCubic`. `AppMotion.of(context, d)` returns `Duration.zero` when the system asks for reduced motion. |
| `app_theme.dart` | `AppTheme.light()` / `AppTheme.dark()`: complete `ThemeData` with component themes for buttons, inputs, chips, dialogs, navigation, tables and pickers. |
| `theme_context.dart` | `context.palette`, `context.colors`, `context.textStyles`, `context.isDark`. |

### Palette roles

| Token | Use |
|---|---|
| `text` / `textMuted` / `textSubtle` | Main text, descriptions and meta lines, hints. All three are AA on every surface. |
| `surface` / `surfaceSubtle` / `surfaceMuted` / `surfaceRaised` | Page, alternate section, chips/skeletons/table headers, cards/dialogs. |
| `border` / `borderStrong` | Dividers and card outlines / input outlines (3:1). |
| `ink` / `inkRaised` / `onInk` / `onInkMuted` | The dark brand bands: app bar, page headers, hero, footer. They stay dark in both modes. |
| `accent` / `onAccent`, `accentSoft` / `onAccentSoft` | Yellow fill with black content / soft yellow for selected and highlighted items. |
| `success` / `warning` / `error` / `info` | Strong semantic colors for text and icons. Use `errorSoft` behind error messages. |
| `focus` | Keyboard focus ring: black in light mode, yellow in dark mode. |

### Status tones

`neutral`, `info`, `accent`, `brand` (full yellow, "needs attention"), `success`, `warning`, `danger`, `progress`, `violet`, `ink`. Each tone is a background/foreground pair that meets AA in both modes. The request statuses are mapped in `requestStatusStyle()` in `features/requests/request_widgets.dart`.

## Components (`lib/core/widgets/`)

| Widget | Notes |
|---|---|
| `BrovialButton` | `primary` (yellow), `.secondary`, `.ghost`, `.destructive`. Optional `icon`, `loading` (spinner, taps ignored) and `expand`. Built on `FilledButton` / `OutlinedButton` / `TextButton`, so it gets the theme, the focus ring and the minimum height of 52. |
| `BrovialTextField` | Label above the field, inline `errorText`, `TextFormField` underneath. |
| `BrovialCard` | Surface, border and soft shadow. With `onTap` it adds a hover lift, a focus ring and a press scale. `selected` adds a soft yellow background with a dark border. |
| `StatusChip` | Label, optional icon and `StatusTone`. `StatusPill` and `RequestStatusChip` are built on it. |
| `SectionHeader` | Optional eyebrow, title, subtitle and trailing action. |
| `EmptyState` / `ErrorState` | Icon, title, text and one action. `ErrorView` is an alias of `ErrorState`. |
| `SkeletonLoader` | Placeholder layouts `list` / `grid` / `detail` with a shimmer that stops when reduced motion is on. `LoadingView` uses it, so the app does not show bare spinners. |
| `PageScaffold` | `PageHeader` (ink band), a centered body with a max width, and an optional footer. |
| `NotYetConnectedBadge` | Violet chip with a tooltip. It marks features with a `TODO(backend)`. |
| `InfoBanner` | Inline message in a tone color (`isError` → danger). Screen readers announce it as a live region. |

## Rules of thumb

- **Spacing:** use `AppSpacing` / `Gap` values instead of raw numbers. Sections use `AppSpacing.section(compact)`.
- **Touch targets:** at least 48 px. Buttons are 52 px.
- **Text:** all UI text lives in the ARB files (`lib/core/l10n`), in German and English. Text scaling is supported up to 200 %, and the app clamps it there.
- **Formats:** amounts, dates and units use German formats and come from `core/formatting.dart`.
- **Destructive actions:** confirm them in a dialog and use `BrovialButton.destructive` or the error color.
- **Icons:** Material `*_rounded`. Each of the 16 trades has its own icon in `service_icon.dart`. No paint-roller or brush icons, because BROVIAL does not offer painting.
- **Page transitions:** intentionally instant. This was an earlier product decision made for speed.
