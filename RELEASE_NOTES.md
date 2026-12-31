# HUD v0.2.0

Turn-by-turn navigation and optional self-hosted routing.

Live app: https://hyotynen.github.io/hud/

## Added

- Optional turn-by-turn navigation on the minimap, with address search, saved favorite destinations, a route line, destination marker, maneuver arrows, next-turn distance in the selected metric or imperial unit, and automatic rerouting after leaving the route.
- Saved favorite destinations can be renamed with a short custom label.
- Self-hosted server installer for HUD and optional Valhalla routing, including a copyable one-liner, country-based map data suggestions, web-only installs, and rerun updates.

## Changed

- Road highlighting is hidden while navigation is active.
- During rerouting, the guidance arrow and next-turn distance are replaced with an animated progress symbol until the new route is ready.
- Roundabout guidance uses a generic ring-and-four-spokes symbol for both traffic sides.
- Unlit DSEG7 speed segments remain visible behind the active speed digits.

## Fixed

- Opposite-lane and untagged cameras no longer trigger warnings or minimap markers on the return leg.
- Digiroad WFS signs are filtered by link road identity, geometry, and bearing so signs from parallel or adjacent roads are excluded.

## Notes

Navigation requires HUD to be installed with routing enabled so the `/valhalla/route` endpoint is available. Address search uses a public geocoder and network access, and browser geolocation requires HTTPS or localhost. HUD remains a client-side app; the optional server serves the app files and proxies the configured routing server.

Chrome on Android shows the custom prompt only after the page meets its installability and engagement criteria. If the prompt does not appear, use the browser menu and choose **Install app** or **Add to Home screen**.

## Licence

The application source code is licensed under CC BY-NC-SA 4.0. You may share and adapt it for noncommercial purposes with attribution and under the same licence. Commercial use is not permitted. Third-party assets and data remain under their respective licences; see `THIRD_PARTY_NOTICES.md`.

## Safety notice

HUD is an informational aid. Always follow posted road signs and local traffic rules.
