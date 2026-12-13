# HUD v0.1.1

Feature update for the initial public release.

Live app: https://hyotynen.github.io/hud/

## Added

- Custom in-app PWA install prompt on supported Android/Chromium browsers.
- **Install HUD** action in Settings.
- Fallback instructions for browsers that do not expose an install prompt.
- Automatic install-state handling through `beforeinstallprompt` and `appinstalled`.

## Notes

Chrome on Android shows the custom prompt only after the page meets its installability and engagement criteria. If the prompt does not appear, use the browser menu and choose **Install app** or **Add to Home screen**.

HUD remains a static client-side app. The hosting server only serves the app files; map data is requested directly from the configured data providers.

## Licence

The application source code is licensed under CC BY-NC-SA 4.0. You may share and adapt it for noncommercial purposes with attribution and under the same licence. Commercial use is not permitted. Third-party assets and data remain under their respective licences; see `THIRD_PARTY_NOTICES.md`.

## Safety notice

HUD is an informational aid. Always follow posted road signs and local traffic rules.
