# HUD v0.1.6

Core lookup scheduling update.

Live app: https://hyotynen.github.io/hud/

## Changed

- A recent successful map fetch now continues to cover core lookups when a later map refresh fails, as long as the map data is still fresh. This avoids redundant core requests after transient map endpoint errors.
- The minimap road highlight now continues along the real connected road across OSM way boundaries. The map fetch radius is 2000 m so the next real way is available before the current way ends; no synthetic road is drawn.
- Added `v1n` as the default variant; `v1m` remains selectable with `?variant=v1m`.

## Notes

Chrome on Android shows the custom prompt only after the page meets its installability and engagement criteria. If the prompt does not appear, use the browser menu and choose **Install app** or **Add to Home screen**.

HUD remains a static client-side app. The hosting server only serves the app files; map data is requested directly from the configured data providers.

## Licence

The application source code is licensed under CC BY-NC-SA 4.0. You may share and adapt it for noncommercial purposes with attribution and under the same licence. Commercial use is not permitted. Third-party assets and data remain under their respective licences; see `THIRD_PARTY_NOTICES.md`.

## Safety notice

HUD is an informational aid. Always follow posted road signs and local traffic rules.
