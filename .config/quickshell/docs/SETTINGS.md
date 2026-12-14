# Settings

`settings.json` is validated against `SettingsCatalog.js` on load.
Entries marked *secret* are stored in `secrets.json` in the shell data
directory (under `~/.local/share/quickshell/`) with owner-only permissions,
never in `settings.json`.
Unknown keys are ignored and reported, wrong types fall back to the
default, and out-of-range numbers are clamped. Problems appear at the
top of the settings window and in the shell log. This page is generated:
run `node scripts/gen-settings-docs.js` after editing the catalog.

## Appearance

Bar shape, spacing and margins.

### Bar shape

| Key | Type | Default | Allowed | Description |
| --- | --- | --- | --- | --- |
| `barHeight` | stepper | `44` | 24 – 80 | Bar height — Height of the bar |
| `barRadius` | stepper | `13` | 0 – 40 | Corner radius |
| `barPadding` | stepper | `12` | 0 – 40 | Bar padding — Space between the bar edge and its modules |
| `moduleSpacing` | stepper | `6` | 0 – 40 | Module spacing — Default gap between modules in each zone |
| `barOpacity` | percent | `0.96` | 0.3 – 1 | Bar opacity |
| `barFloating` | toggle | `false` |  | Floating modules — Give each module its own pill instead of one solid bar |

### Margins

| Key | Type | Default | Allowed | Description |
| --- | --- | --- | --- | --- |
| `marginTop` | stepper | `14` | 0 – 200 | Top margin — Gap above the bar |
| `marginLeft` | stepper | `14` | 0 – 200 | Left margin |
| `marginRight` | stepper | `14` | 0 – 200 | Right margin |

## Accessibility

Text scale, motion and contrast.

### Text

| Key | Type | Default | Allowed | Description |
| --- | --- | --- | --- | --- |
| `fontScale` | percent | `1` | 0.8 – 1.6 | Text scale — Enlarge or shrink text across the bar, panels and settings |

### Motion

| Key | Type | Default | Allowed | Description |
| --- | --- | --- | --- | --- |
| `reduceMotion` | toggle | `false` |  | Reduce motion — Make hover, popup and panel animations instant |

### Contrast

| Key | Type | Default | Allowed | Description |
| --- | --- | --- | --- | --- |
| `highContrast` | toggle | `false` |  | High contrast — Strengthen borders and muted text against the background |

## Bar

Zone layout, module overrides and bar behaviour.

### Bar behaviour

| Key | Type | Default | Allowed | Description |
| --- | --- | --- | --- | --- |
| `barAutoHide` | toggle | `false` |  | Auto-hide — Slide the bar away; touch the top edge to reveal it |
| `barHideOnFullscreen` | toggle | `true` |  | Hide on fullscreen — Hide the bar while a window is fullscreen on its workspace |
| `workspaceScroll` | toggle | `true` |  | Workspace scroll — Wheel over the bar or its spacers switches workspace |

### Widget defaults

| Key | Type | Default | Allowed | Description |
| --- | --- | --- | --- | --- |
| `cavaBars` | stepper | `32` | 8 – 96 | CAVA bands — Default band count when a CAVA module has no override |
| `cavaHeight` | stepper | `26` | 8 – 120 | CAVA height — Default height when a CAVA module has no override |
| `cavaStyle` | choice | `bars` | `bars`, `wave` | CAVA style — Default visualiser when a CAVA module has no override |
| `cavaMirrored` | toggle | `false` |  | CAVA mirrored by default |
| `cavaReversed` | toggle | `false` |  | CAVA reversed by default |
| `cavaCentered` | toggle | `true` |  | CAVA centred by default |
| `cavaShowWhenIdle` | toggle | `true` |  | CAVA when idle by default |
| `showClockSeconds` | toggle | `true` |  | Clock seconds by default — Used by clock modules without their own override |
| `clock24h` | toggle | `false` |  | 24-hour clock by default |

### Desktop visualizer

| Key | Type | Default | Allowed | Description |
| --- | --- | --- | --- | --- |
| `desktopCavaEnabled` | toggle | `false` |  | Enable — Draw a Cava visualizer on the desktop wallpaper |
| `desktopCavaBars` | stepper | `64` | 8 – 128 | CAVA bands — Band count; the cava feed provides 128 |
| `desktopCavaFullWidth` | toggle | `true` |  | Full width — Stretch across the screen edge to edge; overrides bar width |
| `desktopCavaBarWidth` | stepper | `10` | 2 – 80 | Bar width — Width of each visualizer bar |
| `desktopCavaHeight` | stepper | `96` | 8 – 320 | Height — Maximum visualizer height |
| `desktopCavaStyle` | choice | `bars` | `bars`, `wave` | Style |
| `desktopCavaMirrored` | toggle | `false` |  | Mirrored |
| `desktopCavaReversed` | toggle | `false` |  | Reversed |
| `desktopCavaCentered` | toggle | `false` |  | Centred — Grow around the middle instead of up from the bottom |
| `desktopCavaShowWhenIdle` | toggle | `true` |  | Show when idle |
| `desktopCavaMargin` | stepper | `32` | 0 – 500 | Bottom margin — Gap between the visualizer and the screen edge |

## Notifications

Popup timing, filtering rules and the inbox.

### Popups

| Key | Type | Default | Allowed | Description |
| --- | --- | --- | --- | --- |
| `toastTimeout` | stepper | `5200` | 1000 – 30000 | Popup timeout — How long a popup stays before moving to the inbox |
| `toastImages` | toggle | `true` |  | Show artwork — Artwork and app icons in popups |
| `toastMaxVisible` | stepper | `4` | 1 – 10 | Maximum popups — Older popups drop off first; the inbox keeps them |
| `toastPosition` | choice | `top-right` | `top-left`, `top-right`, `bottom-left`, `bottom-right` | Corner |

### Filtering

| Key | Type | Default | Allowed | Description |
| --- | --- | --- | --- | --- |
| `notificationBlocklist` | text | `""` |  | Blocked apps — Comma-separated app names that never notify |
| `notificationRules` | text | `""` |  | Per-app rules — One per line, "app = block" or "app = quiet"; quiet keeps the inbox row but skips the popup. * matches anything |
| `quietHoursEnabled` | toggle | `false` |  | Quiet hours — Suppress popups between the times below; critical alerts still show |
| `quietHoursStart` | text | `22:00` |  | Quiet from — 24-hour time, e.g. 22:00 |
| `quietHoursEnd` | text | `07:00` |  | Quiet until — 24-hour time; a range can cross midnight |

### Inbox

| Key | Type | Default | Allowed | Description |
| --- | --- | --- | --- | --- |
| `notificationHistory` | toggle | `true` |  | Keep history — Restore the inbox after a shell restart |

## Panels

Panel surface, on-screen display and clipboard.

### Panel surface

| Key | Type | Default | Allowed | Description |
| --- | --- | --- | --- | --- |
| `panelBackdrop` | toggle | `false` |  | Dim behind menus — Darken the desktop behind the launcher and popouts |
| `panelOpacity` | percent | `0.985` | 0.3 – 1 | Panel opacity |

### On-screen display

| Key | Type | Default | Allowed | Description |
| --- | --- | --- | --- | --- |
| `osdPosition` | choice | `top-right` | `top-left`, `top-right`, `bottom-left`, `bottom-right` | Position |
| `osdTimeout` | stepper | `1800` | 500 – 10000 | Hide delay |
| `osdMonitor` | text | `pointer` |  | Monitor — pointer, focused, or a monitor name to pin it |
| `osdMargins` | stepper | `10` | 0 – 200 | Margin — Gap between the OSD and the screen edge |
| `osdLayer` | choice | `overlay` | `overlay`, `top` | Layer |

### Clipboard

| Key | Type | Default | Allowed | Description |
| --- | --- | --- | --- | --- |
| `clipboardAutoPaste` | toggle | `false` |  | Paste after selecting — Type the copied item into the focused window (needs wtype) |
| `clipboardRetention` | stepper | `200` | 10 – 750 | History size — How many copies cliphist keeps; restart watchers apply it |
| `clipboardPaused` | toggle | `false` |  | Pause recording — Stop the clipboard watchers until switched back on |

## Launcher

Search width, terminal and launch ranking.

### Launcher

| Key | Type | Default | Allowed | Description |
| --- | --- | --- | --- | --- |
| `launcherWidth` | stepper | `640` | 400 – 1600 | Launcher width |
| `terminal` | text | `kitty` |  | Terminal — Terminal command with any arguments, e.g. kitty --class term |
| `launcherCalculator` | toggle | `true` |  | Calculator — Type maths in the launcher; Enter copies the result |
| `launcherUsageRanking` | toggle | `true` |  | Rank by usage — Move frequently launched apps to the top |

## Session

Power menu, idle inhibition and night light.

### Power menu

| Key | Type | Default | Allowed | Description |
| --- | --- | --- | --- | --- |
| `powerLockCommand` | text | `loginctl lock-session` |  | Lock — Command run by the lock button |
| `powerLogoutCommand` | text | `hyprshutdown` |  | Logout — Command run by the logout button |
| `powerSleepCommand` | text | `systemctl suspend` |  | Sleep — Command run by the sleep button |
| `powerRebootCommand` | text | `hyprshutdown -t 'Restarting...' --post-cmd 'systemctl reboot'` |  | Reboot — Command run by the reboot button |
| `powerShutdownCommand` | text | `hyprshutdown -t 'Shutting down...' --post-cmd 'systemctl poweroff'` |  | Shutdown — Command run by the shutdown button |
| `powerConfirmActions` | toggle | `true` |  | Confirm destructive actions — Ask before logout, reboot and shutdown in the power menu |
| `powerBeforeHook` | text | `""` |  | Before hook — Command run before every power action, from any entry point |
| `powerAfterHook` | text | `""` |  | After hook — Command run after every power action returns |

### Idle

| Key | Type | Default | Allowed | Description |
| --- | --- | --- | --- | --- |
| `idleInhibitOnPlayback` | toggle | `true` |  | Inhibit while playing — Keep the screen awake while media is playing |

### Night light

| Key | Type | Default | Allowed | Description |
| --- | --- | --- | --- | --- |
| `nightLightEnabled` | toggle | `false` |  | Enable — Warm the screen through hyprsunset |
| `nightLightTemperature` | stepper | `4500` | 1000 – 6500 | Temperature — Lower is warmer; 6500 K is neutral |

## Weather

Forecast provider, units and calendar region.

### Weather

| Key | Type | Default | Allowed | Description |
| --- | --- | --- | --- | --- |
| `weatherProvider` | select | `open-meteo` | `open-meteo`, `weatherapi`, `openweathermap` | Provider — Open-Meteo needs no account or key |
| `weatherCity` | text | `""` |  | City — Place name or postcode used for the forecast |
| `weatherApiKey` | text | `""` |  | API key — Only needed for WeatherAPI.com or OpenWeatherMap — secret |
| `weatherUnits` | choice | `fahrenheit` | `celsius`, `fahrenheit` | Units |
| `weatherRefreshMinutes` | stepper | `15` | 5 – 180 | Refresh every |

## Updates

Package checks and the update module default.

### Package checks

| Key | Type | Default | Allowed | Description |
| --- | --- | --- | --- | --- |
| `updateIntervalMinutes` | stepper | `30` | 1 – 1440 | Check every — Default interval; an update module can override it |
| `hideUpdatesWhenZero` | toggle | `true` |  | Hide when zero — Default visibility; an update module can override it |
