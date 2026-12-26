# HUD v0.1.9

Minimap road highlight, Digiroad sign direction, and camera marker fixes.

Live app: https://hyotynen.github.io/hud/

## Fixed

- The backward minimap road highlight now follows the actually driven route through turns instead of falling back to a straight reverse heading.
- Digiroad WFS signs now use the linked Digiroad road geometry for driving direction and are ignored when they belong to a side road rather than the current route.
- Minimap camera markers now hide cameras that monitor the opposite travel direction.

## Notes

Chrome on Android shows the custom prompt only after the page meets its installability and engagement criteria. If the prompt does not appear, use the browser menu and choose **Install app** or **Add to Home screen**.

HUD remains a static client-side app. The hosting server only serves the app files; map data is requested directly from the configured data providers.

## Licence

The application source code is licensed under CC BY-NC-SA 4.0. You may share and adapt it for noncommercial purposes with attribution and under the same licence. Commercial use is not permitted. Third-party assets and data remain under their respective licences; see `THIRD_PARTY_NOTICES.md`.

## Safety notice

HUD is an informational aid. Always follow posted road signs and local traffic rules.
