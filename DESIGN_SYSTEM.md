# Lounge design system: "Calm"

Modern, airy and relaxed. Soft color washes, frosted surfaces, rounded type, pill buttons and one accent color per theme. Every token lives in [`Theme/DesignSystem.swift`](Packages/LoungeGameUI/Sources/LoungeGameUI/Theme/DesignSystem.swift) and [`Theme/BackgroundTheme.swift`](Packages/LoungeGameUI/Sources/LoungeGameUI/Theme/BackgroundTheme.swift).

## Principles

1. **Quiet by default.** One accent per screen state. Everything else is neutral, translucent or secondary text.
2. **Room to breathe.** A 4-pt grid, 24-pt screen margins, 32-pt gaps between sections.
3. **Soft edges.** Continuous corners everywhere. Hairline borders and shadows instead of heavy fills.
4. **Rounded voice.** SF Rounded for all text. Bold only for titles; semibold for labels.
5. **Gentle motion.** Springs that settle without bouncing (`Lounge.Motion.gentle`). Buttons press down to 97%.

## What it replaced (extracted from the old UI)

| Area | Before | Now |
|---|---|---|
| Backgrounds | 6 hard two-stop gradients (4 dark, 2 light) | 6 soft washes with two blurred glows (`LoungeBackdrop`) |
| Accent | System blue, fixed | One accent per theme (`theme.accent`, `theme.onAccent`) |
| Light/dark | Forced `foregroundStyle(.white)` on dark themes | Real `colorScheme` per theme, so system controls adapt |
| Surfaces | `.ultraThinMaterial`, radius 12/16/20 | `.loungeSurface()`: frosted, hairline, soft shadow |
| Buttons | `.borderedProminent` / `.bordered` | `.loungePrimary`, `.loungeSecondary`, `.loungeChip`, `.loungeGhost` |
| Type | Default SF, mixed weights | SF Rounded scale (`Lounge.Typeface`) |
| Spacing | Ad hoc 4–28 | `Lounge.Space` tokens |
| Seat colors | Saturated | Softer, still distinct |
| Card colors | Primary red/yellow/green/blue | Coral, sunflower, sage, ocean; top-light sheen |
| Card back | Black field with tilted red oval | Ink field, hairline inset, four color dots |

## Tokens

### Spacing: `Lounge.Space`
`xxs 4` · `xs 8` · `sm 12` · `md 16` · `lg 24` · `xl 32` · `xxl 48`

Screen margin: `lg`. Between sections: `xl`. Inside a surface: `md`. Between rows: `xs`.

### Radius: `Lounge.Radius`
`sm 12` (seat chips, tiles) · `md 18` (default surface) · `lg 24` (feature cards) · `xl 32` (sheets, dialogs). Buttons are capsules.

### Typography: `Lounge.Typeface` (SF Rounded)
| Token | Use |
|---|---|
| `display` 40 bold | Lobby title, player name on pass gate and results |
| `title` title2 bold | Screen titles, dialog titles |
| `headline` semibold | Row titles, buttons |
| `body` / `callout` | Body copy, settings rows |
| `caption` medium | Secondary descriptions |
| `eyebrow` caption2 bold, uppercase, tracking 1.2 | `SectionLabel` |
| `number` title semibold | Counts, `+N` draw stack |

### Themes: `BackgroundTheme`
| Theme | Mode | Wash (top → bottom) | Accent |
|---|---|---|---|
| Mist (default) | Light | `#EEF6F3` → `#DDEAF1` | Lagoon `#2E9C89` |
| Sand | Light | `#F8F3EC` → `#EFE4D6` | Clay `#C97A5A` |
| Dusk | Dark | `#2B3050` → `#3A3352` | Lavender `#B2A6F5` |
| Grove | Dark | `#1F3B35` → `#152B26` | Mint `#84D6B4` |
| Ember | Dark | `#3B2925` → `#271B1D` | Apricot `#F3A884` |
| Ink | Dark | `#141922` → `#1B212B` | Ice `#8DCBEB` |

Text on the accent uses `theme.onAccent` (white on light themes, ink `#1D2A2E` on dark themes). Raw values are persisted, so never rename a case.

### Neutrals: `Lounge.Palette`
`ink #1D2A2E` · `cloud #FBFCFB` · `danger #E0675F`

### Seat markers
coral `#F08B7E` · teal `#4DB8AA` · gold `#E9BA4C` · violet `#9D8DE8` · sky `#69AEE8` · lime `#97CB72` · rose `#EA8BB0` · slate `#8D9AAB`

### Card colors
red `#E8605A` · yellow `#F2C04A` (ink text `#3A2E0C`) · green `#45B183` · blue `#4D7FDB`

## Components

| Component | What it is |
|---|---|
| `.loungeTheme(theme)` | Apply once at the root: sets the accent tint, color scheme and theme environment |
| `LoungeBackdrop(theme:)` | Full-bleed canvas with glows |
| `.loungeSurface(radius:padding:highlighted:)` | Frosted card; `highlighted` draws an accent ring (active seat, selected row) |
| `.loungePrimary` | Full-width accent pill. One per screen |
| `.loungeSecondary` | Full-width frosted pill for alternatives |
| `.loungeChip` / `.loungeChipDestructive` | Compact pill for inline actions (Draw, Done, End game) |
| `.loungeGhost` | Text-only, secondary (Back, Cancel, debug actions) |
| `ScreenHeader` | Title plus soft subtitle; `large:` for the lobby |
| `SectionLabel` | Uppercase eyebrow above a group |
| `MarkerDot` | Seat color dot with a halo |
| `SelectionMark` | Accent check or quiet ring for selectable rows |
| `SeatChip`, `TrophyBadge`, `CardView` | Game pieces, restyled on the tokens above |

## Usage

```swift
VStack(alignment: .leading, spacing: Lounge.Space.xl) {
    ScreenHeader("Choose a game", subtitle: "Uno is ready now.")
    VStack(alignment: .leading, spacing: Lounge.Space.sm) {
        SectionLabel("Preset")
        Text("Classic").loungeSurface(highlighted: true)
    }
    Button("Start match") { … }.buttonStyle(.loungePrimary)
}
.padding(.horizontal, Lounge.Space.lg)
```

Rules of thumb: never hard-code a color or radius in a screen; use `.secondary` for supporting text rather than opacity; use only one `.loungePrimary` per screen.
