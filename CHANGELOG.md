# Changelog

## 0.2.0 — 2026-12-31

### Added
- Added optional turn-by-turn navigation on the minimap with address search, saved favorite destinations, a route line, destination marker, maneuver guidance, and automatic rerouting.
- Added a self-hosted server installer that serves HUD with nginx in Docker and can optionally run a Valhalla routing server behind the same origin.
- The server installer supports a one-liner install, country-based Valhalla map data suggestions, web-only installs, and rerun updates.
- Added navigation guidance icons from Google Material Symbols and updated third-party notices.

### Changed
- Road highlighting is hidden while navigation is active.
- Rerouting replaces the guidance arrow and next-turn distance with an animated progress symbol until the new route is ready.
- Roundabout guidance uses a generic ring-and-four-spokes symbol for both right-hand and left-hand traffic.
- Saved favorite destinations can be renamed with a short custom label.
- The server installer defaults to the `v0.2.0` release tag while still allowing another release tag or branch.
- Unlit DSEG7 speed segments remain visible behind the active speed digits.

### Fixed
- Opposite-lane and untagged cameras no longer trigger warnings or minimap markers on the return leg.
- Digiroad WFS signs are filtered by link road identity, geometry proximity, and bearing so signs from parallel or adjacent roads are excluded.

## 0.1.12 — 2026-12-28

### Added
- Added a fifth numeric speed font, DSEG7 Classic Bold, which renders the speed as a seven-segment display.

## 0.1.11 — 2026-12-27

### Fixed
- Camera-surveillance traffic signs (`I15`/`I16`) no longer create camera warnings or minimap markers. Only actual camera objects trigger camera warnings, including while driving below the speed limit and on the minimap.

## 0.1.10 — 2026-12-26

### Fixed
- Backward minimap highlight no longer records a transient straight-ahead way at an intersection when the vehicle actually turns onto another road. Only ways with real driven progress are added to the route history.

## 0.1.9 — 2026-12-26

### Fixed
- Backward minimap road highlight now follows the driven route through turns instead of falling back to a straight reverse heading.
- Digiroad WFS signs now use the linked Digiroad road geometry for driving direction and are ignored when they belong to a side road rather than the current route.
- Minimap camera markers now hide cameras that monitor the opposite travel direction.

## 0.1.8 — 2026-12-26

### Added
- In Finland, warning and prohibition signs are loaded from Väylävirasto/Fintraffic Digiroad WFS, with OpenStreetMap fallback. Elsewhere OpenStreetMap remains the sign source.
- Added Finnish Digiroad warning and prohibition sign mappings and artwork, including direction-aware signs.

### Fixed
- The minimap road highlight now continues along connected real OSM ways both ahead and behind the vehicle instead of stopping at the next way boundary or only following the forward direction.

## 0.1.7 — 2026-12-22

### Changed
- Kept the former `v1n` fetch policy as the only built-in policy and removed the experimental variant selector and old variant definitions.
- Removed GPS trace recording and the GPS trace controls from Settings. HUD no longer stores GPS samples or fetch events.

### Fixed
- The minimap road highlight now continues along connected real OSM ways ahead instead of stopping at the next way boundary and returning only after the vehicle passes the previous way.

## 0.1.6 — 2026-12-22

### Changed
- A recent successful map fetch now continues to cover core lookups after a later map refresh fails, as long as the map data is still fresh. This prevents redundant core requests after transient map endpoint errors.
- The minimap road highlight now follows the real connected road across OSM way boundaries. The map fetch radius was widened to 2000 m so the next real way is already available before the current way ends; no synthetic road is drawn.
- Added `v1n` as the default variant; `v1m` remains selectable with `?variant=v1m`.

## 0.1.5 — 2026-12-21

### Changed
- Map lookups are prioritized over core lookups whenever the map is due for refresh because the map covers the core area.
- Successful core lookups now wait 15 seconds before refreshing, preventing immediate duplicate core requests after a fetch completes while driving.

### Fixed
- The minimap no longer draws a synthetic tangent extension past road ends or through true dead ends.
- When the current road ends, the driving heading is used only to select a connected real mapped continuation way for highlighting.

## 0.1.4 — 2026-12-18

### Changed
- Overpass lookups now use only the primary endpoint. The two unreliable fallback endpoints are disabled for all lookup types.

## 0.1.3 — 2026-12-17

### Changed
- Overpass endpoint policy now skips the unreliable secondary endpoint for all lookups.
- Map lookups use only the primary Overpass endpoint; core, camera, and sign lookups may still fall back to the third endpoint.

## 0.1.2 — 2026-12-16

### Changed
- Reduced redundant Overpass core lookups by reusing fresh map data when it covers the current road.
- Warm core lookup failures now retry after 15 seconds; cold-start retries remain at 3 seconds.
- README includes HUD, Settings, and colour-scheme screenshots.

## 0.1.1 — 2026-12-13

### Added
- Custom in-app PWA install prompt on supported Android/Chromium browsers.
- Install HUD action in Settings with a browser-menu fallback.
- Automatic install-state handling through `beforeinstallprompt` and `appinstalled`.

## 0.1.0 — 2026-12-12

Initial public release.

### Added
- Fullscreen browser HUD with speed gauge and large speed readout.
- OpenStreetMap speed-limit lookup with winter/seasonal handling.
- Speed-limit warning with configurable margin.
- Speed-camera alerts with direction and traffic-side filtering.
- Warning and prohibition sign display with priority handling.
- Live minimap with north-up and heading-up modes.
- Camera markers and current-way highlighting.
- Weather, clock, brightness, colour, font, and speed-size settings.
- Metric and imperial units, including unit-aware warning margins.
- Local GPS trace recording, download, and clearing.
- PWA manifest, icons, and installable fullscreen layout.
- CC BY-NC-SA 4.0 licence with attribution and modification notice.

### Fixed
- Speed-limit blink is now based on the displayed rounded speed, so the same displayed number and limit cannot alternate between blinking and not blinking.
- Warning margins are interpreted in the active display unit (`km/h` or `mph`).
- Warning, prohibition, and camera signs use a smaller, less obstructive layout.
