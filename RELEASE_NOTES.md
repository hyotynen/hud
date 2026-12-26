# HUD v0.1.8

Digiroad sign support and backward minimap road highlight.

Live app: https://hyotynen.github.io/hud/

## Added

- In Finland, warning and prohibition signs are now loaded from Väylävirasto/Fintraffic Digiroad WFS, with OpenStreetMap fallback. Elsewhere OpenStreetMap remains the sign source.
- Added Finnish Digiroad warning and prohibition sign mappings and artwork, including direction-aware signs.

## Fixed

- The minimap road highlight now continues along connected real OSM ways both ahead and behind the vehicle across way boundaries. It highlights real mapped roads only and never draws a synthetic road.

## Notes

Chrome on Android shows the custom prompt only after the page meets its installability and engagement criteria. If the prompt does not appear, use the browser menu and choose **Install app** or **Add to Home screen**.

HUD remains a static client-side app. The hosting server only serves the app files; map data is requested directly from the configured data providers.

## Licence

The application source code is licensed under CC BY-NC-SA 4.0. You may share and adapt it for noncommercial purposes with attribution and under the same licence. Commercial use is not permitted. Third-party assets and data remain under their respective licences; see `THIRD_PARTY_NOTICES.md`.

## Safety notice

HUD is an informational aid. Always follow posted road signs and local traffic rules.
