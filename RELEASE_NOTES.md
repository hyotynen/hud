# HUD v0.1.5

Core lookup scheduling update.

Live app: https://hyotynen.github.io/hud/

## Changed

- Map lookups are prioritized over core lookups whenever the map is due for refresh because the map covers the core area.
- Successful core lookups now wait 15 seconds before refreshing, preventing immediate duplicate core requests after a fetch completes while driving.
- The minimap no longer draws a synthetic road extension past road ends or through true dead ends; the driving heading is used only to select a connected real mapped way for highlighting.

## Notes

Chrome on Android shows the custom prompt only after the page meets its installability and engagement criteria. If the prompt does not appear, use the browser menu and choose **Install app** or **Add to Home screen**.

HUD remains a static client-side app. The hosting server only serves the app files; map data is requested directly from the configured data providers.

## Licence

The application source code is licensed under CC BY-NC-SA 4.0. You may share and adapt it for noncommercial purposes with attribution and under the same licence. Commercial use is not permitted. Third-party assets and data remain under their respective licences; see `THIRD_PARTY_NOTICES.md`.

## Safety notice

HUD is an informational aid. Always follow posted road signs and local traffic rules.
