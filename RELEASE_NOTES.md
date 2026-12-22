# HUD v0.1.7

Variant cleanup, privacy cleanup, and minimap highlight fix.

Live app: https://hyotynen.github.io/hud/

## Changed

- The tested `v1n` fetch policy is now the only built-in policy. Experimental variant selection and old variant definitions were removed.
- GPS trace recording was removed, and the GPS trace controls were removed from Settings. HUD no longer stores GPS samples or fetch events.
- The minimap road highlight now continues along connected real OSM ways ahead across way boundaries. It highlights real mapped roads only and never draws a synthetic road.

## Notes

Chrome on Android shows the custom prompt only after the page meets its installability and engagement criteria. If the prompt does not appear, use the browser menu and choose **Install app** or **Add to Home screen**.

HUD remains a static client-side app. The hosting server only serves the app files; map data is requested directly from the configured data providers.

## Licence

The application source code is licensed under CC BY-NC-SA 4.0. You may share and adapt it for noncommercial purposes with attribution and under the same licence. Commercial use is not permitted. Third-party assets and data remain under their respective licences; see `THIRD_PARTY_NOTICES.md`.

## Safety notice

HUD is an informational aid. Always follow posted road signs and local traffic rules.
