# Themes

Colour themes for the Flory shell live here as `*.json`. Any file in this
folder that contains at least one recognisable colour key is listed in
**Settings → Colors → Active theme**; malformed files are skipped.

## Format

```json
{
  "name": "Flory",
  "variant": "dark",
  "colors": {
    "background": "#0d0d1a",
    "surface": "#13131e",
    "surfaceContainer": "#1a1a2a",
    "surfaceContainerHigh": "#222232",
    "outline": "#3d3d4d",
    "onSurface": "#e0d9f0",
    "onSurfaceVariant": "#8888aa",
    "outlineVariant": "#565670",
    "primary": "#d699b6",
    "secondary": "#a79ad4",
    "tertiary": "#89b4c8",
    "error": "#e06b7a",
    "success": "#91c89a",
    "warning": "#c4a882"
  }
}
```

Keys use Material 3 naming. Matugen's snake_case names are accepted too
(`on_surface`, `surface_container`, ...), and the older Flory names (`fg`,
`fgMuted`, `pink`, ...) are still read so old palettes keep working. Missing
keys fall back to the built-in Flory value, so a partial theme is valid.

## Light and dark pairs

A theme can carry both palettes. **Settings → Colors → Mode** chooses which
one is applied; the picker marks a paired theme as `light + dark`.

```json
{
  "name": "Pair Test",
  "variant": "dark",
  "palettes": {
    "dark":  { "background": "#10131c", "primary": "#8fb8ff", "...": "..." },
    "light": { "background": "#f7f6fb", "primary": "#3b5bdb", "...": "..." }
  }
}
```

The older single-palette form (`colors`) still works and is shown in both
modes. **Save current palette** writes the colours on screen into the active
mode and keeps the other mode's palette, so a pair is built by saving in dark,
switching to light, adjusting, and saving again under the same name. The file
also keeps a copy of the active palette under `colors` for older readers.

Built-in Flory has a light counterpart, so the Mode switch also works with no
theme selected.

Only the keys the shell actually draws with are listed above. A palette can be
written by hand, or captured with **Save current palette** in the settings
window, which writes the colours currently on screen to this folder.

## Matugen

Matugen's JSON output can be dropped in here as-is:

```sh
matugen image ~/.config/hypr/images/wallpapers/foo.jpg \
    -m dark -j hex --dry-run --source-color-index 0 > ~/.config/quickshell/themes/foo.json
```

Raw Matugen dumps have no `name`, so the file name is used. The settings window
also runs Matugen itself (**Settings → Colors → Matugen**), writing the result
to `themes/matugen.json` and selecting it. It runs once per mode, so the saved
theme contains both a `dark` and a `light` palette. Success and warning accents
are not part of the Material palette; they are derived from the primary hue.
