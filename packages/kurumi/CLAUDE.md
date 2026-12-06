# Kurumi design system

Kurumi is the app's design system. New and touched widgets take every color, text style, spacing, radius and icon size from the named roles below. Token values live in one place, so a design change is one edit.

## Rules for new widgets
- Never read raw `ColorScheme` fields (`primary`, `outline`, `surfaceContainer*`, ...) or `TextTheme` styles. Never hardcode `Color(...)`, `Colors.*`, font sizes, paddings, radii or icon sizes. Media overlays and tag category colors are the only exceptions.
- Colors: `context.kurumiColors` (`KurumiSemanticColors`).
- Text: `context.kurumiText` (`KurumiTextStyles`).
- Sizes: `KurumiSpacing`, `KurumiRadius` / `KurumiBorderRadius`, `KurumiIconSize`.
- Icons: `KurumiIcon(KurumiIcons.x)` for everything, `KurumiBrandIcons` for third-party logos. See Icons below.
- Layout: `context.windowClass` (`KurumiWindowClass`), `KurumiInputMode.current()`, `KurumiGridTileSize.columnsFor(width, windowClass)`. Don't add new width breakpoints, and don't branch on platform for layout.
- Saved themes are JSON `ColorScheme`s. Roles are derived at runtime in `theme/color_derivation.dart`. Never add fields to the saved format; add a derivation rule instead.
- Roles are not written back into `ThemeData.colorScheme` yet, so stock Material widgets still read the scheme directly. `withKurumiRoles` exists for when they are.
- No shadows. Depth comes from the surface tiers. Dividers are 1px `border`.

## Colors
| role | use |
|---|---|
| `surface` | page background |
| `surface1` | search field, grouped areas, sidebar |
| `surface2` | cards, sheets, dialogs, inputs, popup menus |
| `surface3` | pressed/selected/nested surfaces, tonal buttons, query chips, toasts, tooltips |
| `border` | dividers, outlined chips |
| `content` | primary text and icons |
| `contentSecondary` | subtitles, captions, group labels, trailing values, sheet/menu row icons |
| `contentDisabled` | disabled content, drag handles |
| `accent` / `onAccent` | the one filled main action, selected filter chip, active indicators, focus ring, selected radio/switch |
| `accentText` | text buttons, links |
| `danger` | filled confirm-destructive button (white label; there is no onDanger role yet) |
| `dangerText` | destructive rows and text on surfaces |
| `dangerTint` | error info box background |

There is no accent tint. Selected and tonal states use `surface3` + `content`.

## Text
`pageTitle` app bar titles, always left-aligned · `title` dialog/sheet/post titles · `sectionTitle` section headers (pair a count with `secondary`) · `groupLabel` labels above row groups (uppercase the string yourself) · `body` row titles · `bodyReading` long-form text (wiki, forum, comments) · `bodySmall` descriptions, dialog body · `secondary` subtitles · `label` buttons, chips, tabs, menu items, trailing values · `caption` timestamps, metadata · `counter` counts, badges · `code` queries, metatags, file names.

Roles without a spec color (everything except `secondary`, `groupLabel`, `caption`) inherit color, so put them on any surface.

## Icons
- Draw every icon with `KurumiIcon(glyph, selected:, filled:, size:, color:)`. Never import `material_symbols_icons` or `font_awesome_flutter`, or use `Icons.*`, outside Kurumi. A test in the app fails on any such use.
- `KurumiIcons` names icons by meaning (`favorite`, `download`, `close`, `more`, `translate`, `multiImage`, `mute`...). Glyph choices all live in `icons/icons.dart`. If a meaning is missing, add it there instead of importing an icon library.
- `KurumiBrandIcons` holds logos (Discord, GitHub, Patreon).
- Some meanings still have older glyph variants that keep today's look until they are unified: `Legacy` names (`closeLegacy`) are Material Icons glyphs, `Fa` names (`settingsFa`) FontAwesome glyphs, and other suffixes (`chevronRightAlt`) alternative Material Symbols glyphs. Each glyph has exactly one entry, so a variant can serve several meanings. Don't pick those for new code.
- Widgets that only take `IconData` (or `FaIconData`) read it from the meaning with `.data`.
- `selected: true` means only "this item is active" (current tab, liked, pinned). It draws the solid variant.
- `filled: true` is for icons that are solid all the time by design, whatever the state (e.g. the donate heart). Don't use `selected` for those.
- One glyph per meaning: reuse the meaning the rest of the app uses for the same thing instead of picking a look-alike.
- Size from `KurumiIconSize`; color defaults to the ambient `IconTheme`. Fill, weight and optical size are set by `KurumiIcon`, never per call site. Weight and optical size follow the ambient `IconTheme` (stock 400 and 48).

## Components
- Buttons are pill-shaped (`KurumiBorderRadius.full`) with `label` text. Height 40 (padding 0 20), small 32, full-width 44.
  - Filled: `accent`/`onAccent`, one per screen.
  - Tonal: `surface3`/`content`, for repeated or secondary actions.
  - Text: `accentText`.
  - Danger: `danger` fill, to confirm a destructive action.
- Filter chips: 32 tall, pill. Off has a 1px `border` and `content` text. On is an `accent` fill with `onAccent` text. The weight never changes.
- Tag chips: 32 tall, radius `sm`, category tint background, category text in `label`, count in `counter`.
- Query chips: radius `sm`, `surface3`, 16 remove icon.
- Rows: 48 dense, 56 one line, 72 two lines.
  - Title in `body`, subtitle in `secondary`.
  - Trailing value in `label` + `contentSecondary`, plus a 20 chevron.
  - Rows sit on the page `surface`.
  - Choice groups: one `surface2` card with radius `md` holding stacked rows.
- Section headers: 48 tall, `sectionTitle`, trailing 40px icon buttons in `contentSecondary`.
- Group labels: `groupLabel`, padding 16 16 8.
- Info boxes: radius `md`, no border, 20 icon in the tone color, 14/600 title, `bodySmall` body, text-button actions in the tone color.
  - Info: `surface3` with an `accent` icon.
  - Error: `dangerTint` with a `dangerText` icon.
- Dialogs: `surface2`, radius `md`, padding 24 24 16, `title`, `bodySmall`. Right-aligned buttons: text Cancel + filled or danger.
- Sheets: `surface2`, `KurumiBorderRadius.sheet`, rows 56 with 24 icons in `contentSecondary`.
- Popup menus: `surface2`, radius `md`, row height `KurumiInputMode.menuRowHeight`, 20 icons.
- Empty states: centered, 40 icon in `contentSecondary`, 16/600 title, `secondary` hint.

## Testing
Pump widgets inside `KurumiTheme(data: KurumiThemeData.fromMaterial(Kurumi.themeFrom(...)))`. `context.kurumiColors` falls back to deriving from `Theme.of(context)` when no `KurumiTheme` is present.
