# HUD v0.1.2

Optimization update.

Live app: https://hyotynen.github.io/hud/

## Changed

- Reduced redundant Overpass core lookups by reusing fresh map data when it covers the current road.
- Warm core lookup failures now retry after 15 seconds; cold-start retries remain at 3 seconds.
- README includes HUD, Settings, and colour-scheme screenshots.

## Notes

Chrome on Android shows the custom prompt only after the page meets its installability and engagement criteria. If the prompt does not appear, use the browser menu and choose **Install app** or **Add to Home screen**.

HUD remains a static client-side app. The hosting server only serves the app files; map data is requested directly from the configured data providers.

## Licence

The application source code is licensed under CC BY-NC-SA 4.0. You may share and adapt it for noncommercial purposes with attribution and under the same licence. Commercial use is not permitted. Third-party assets and data remain under their respective licences; see `THIRD_PARTY_NOTICES.md`.

## Safety notice

HUD is an informational aid. Always follow posted road signs and local traffic rules.
