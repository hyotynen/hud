# HUD

**Version 0.1.12**

**Live app:** https://hyotynen.github.io/hud/

![HUD in use, photographed through a car windshield at night](docs/screenshots/HUD.jpg)

HUD is a browser-based, installable heads-up display for driving. It combines a large speed readout, OpenStreetMap speed limits, speed-camera and road-sign alerts, and a compact live map in a high-contrast fullscreen interface. It is designed for phones and tablets mounted in a vehicle, but it also runs on a desktop browser.

> **Safety notice:** HUD is an informational aid, not a certified speed-limit or navigation device. Map data can be incomplete or wrong. Always follow posted road signs and local traffic rules.

## Features

<p align="center">
  <a href="docs/screenshots/settings.png"><img src="docs/screenshots/settings.png" alt="HUD settings screen" width="300"></a>
</p>

### Speed and limits
- Large, glanceable speed display with a smooth circular gauge.
- Speed-limit lookup from OpenStreetMap data via Overpass.
- Seasonal and winter speed-limit support.
- Metric and imperial units (`km/h` / `mph`).
- Configurable speed-limit warning margin in the selected display unit.

### Cameras and road signs
- Speed-camera alerts with distance and direction awareness.
- Automatic left/right-hand traffic camera filtering using embedded region polygons.
- Manual driving-side override.
- Warning signs and prohibition signs rendered as images.
- In Finland, warning and prohibition signs come from Digiroad WFS with OpenStreetMap fallback; elsewhere OpenStreetMap is used.

### Map and driving view
- Minimal live minimap with current road and vehicle position.
- North-up and heading-up map modes.
- Current-road highlighting that continues along connected real roads ahead and behind across OSM way boundaries.
- Camera markers on the minimap using the same visual language as camera alerts.
- Optional turn-by-turn navigation on the minimap, with address search, saved favorite destinations, a route line, destination marker, maneuver arrows, next-turn distance that follows the selected metric/imperial speed unit, and automatic rerouting after leaving the route. Active guidance is preserved when visiting settings.
- High-contrast, distraction-reduced layout for landscape and portrait screens.

### Instrument panel
- 12-hour and 24-hour clock.
- Optional weather display using Open-Meteo.
- Temperature unit selection.
- Adjustable brightness, accent colour, speed font, and speed size.
- Five numeric fonts, including a seven-segment display style.
- Wake-lock support where the browser allows it.
- Fullscreen/PWA presentation with landscape preference.
- Settings are stored locally in the browser.

### Colour schemes

<table>
  <tr>
    <td align="center"><a href="docs/screenshots/hud-green.png"><img src="docs/screenshots/hud-green.png" alt="Green colour scheme" width="100%"></a></td>
    <td align="center"><a href="docs/screenshots/hud-cyan.png"><img src="docs/screenshots/hud-cyan.png" alt="Cyan colour scheme" width="100%"></a></td>
    <td align="center"><a href="docs/screenshots/hud-amber.png"><img src="docs/screenshots/hud-amber.png" alt="Amber colour scheme" width="100%"></a></td>
  </tr>
  <tr>
    <td align="center"><a href="docs/screenshots/hud-pink.png"><img src="docs/screenshots/hud-pink.png" alt="Pink colour scheme" width="100%"></a></td>
    <td align="center"><a href="docs/screenshots/hud-red.png"><img src="docs/screenshots/hud-red.png" alt="Red colour scheme" width="100%"></a></td>
    <td align="center"><a href="docs/screenshots/hud-blue.png"><img src="docs/screenshots/hud-blue.png" alt="Blue colour scheme" width="100%"></a></td>
  </tr>
</table>

### Privacy and diagnostics
- No analytics, accounts, or telemetry.
- HUD does not store a GPS trace.
- Network requests are limited to map, sign, camera, weather, geocoding, and the configured routing server.
- Approximate coordinates are sent to those providers when data is requested. Address search sends the typed query to a public geocoder (Photon with Nominatim fallback).

## Browser requirements

- A modern browser with JavaScript, SVG, and CSS container-query support.
- Geolocation requires HTTPS or `localhost`.
- Wake lock, fullscreen, and PWA installation depend on browser and platform support.
- Chrome/Edge, Safari, and recent Firefox releases are the primary targets.

## Run locally

The app is static HTML, CSS, JavaScript, images, and fonts. No build step or package installation is required.

```bash
python3 -m http.server 8080
```

Open `http://localhost:8080/`. For geolocation on a phone, serve the app over HTTPS.

## Self-host HUD with optional Valhalla routing

`server/install.sh` downloads the latest HUD app from its branch (`feature/navigation` until navigation is merged into `main`) and serves it with nginx in Docker. It can also run a self-hosted Valhalla routing server behind the same origin; choose whether to include routing when prompted. A web-only install skips Valhalla, map data, and the `/valhalla/` proxy. Rerunning the script updates the HUD app and container images while preserving or rebuilding routing data when enabled.

Requirements: Linux with Docker and Docker Compose, plus `curl` and `tar`.

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/hyotynen/hud/feature/navigation/server/install.sh)"
# or, from a checkout:
server/install.sh
```

Prefix the one-liner with `sudo` if the current user cannot access Docker. The `bash -c` form keeps standard input attached to the terminal so the installer prompts work when copied directly from GitHub.

The installer first asks whether to install routing features (Valhalla), then prompts for the install directory, HTTP port and bind address, and HUD version (defaulting to the `feature/navigation` branch; a release tag or another branch name can be entered instead). With routing enabled it also prompts for the Valhalla map data source, build options, and whether to update images. Pressing Enter accepts the defaults. On a fresh routing install it tries to detect the country from the public IP (ipinfo.io, with ifconfig.co as fallback) and suggests that country's Geofabrik PBF; if detection or lookup fails it falls back to Finland. Set `HUD_COUNTRY=XX` to override the detected country, `VALHALLA_TILE_URLS` to choose map data directly, or `HUD_ROUTING=False` to force a web-only install. The first Valhalla tile build can take a while.

On rerun, the script reads the existing `.env` in the install directory, including the routing choice and HUD version. Set `HUD_VERSION` to override the app source for one run. Pass `--yes` to accept the existing settings and defaults for automation. The app is exposed at `http://<host>:8080/`. With routing enabled, nginx proxies `/valhalla/` to Valhalla and HUD uses the fixed `/valhalla/route` endpoint. Routing is enabled or disabled at server install time and is not configurable inside the HUD app.

Browser geolocation requires HTTPS (or `localhost`); put an HTTPS reverse proxy in front of the published port for phone use.

## Install as an app

1. Serve the files over HTTPS.
2. Open the app in a supported mobile browser.
3. Use the browser's **Add to Home Screen** / **Install app** action.
4. Launch from the home screen to use the fullscreen HUD layout.

On supported Android/Chromium browsers, HUD also shows a custom in-app install prompt. The same install action is available in Settings.

The manifest uses relative URLs, so the app can be hosted at a domain root or in a subdirectory.

## Project structure

```text
.
├── index.html              # HUD application
├── finland-polygons.js     # Country boundary for Finland sign-source selection
├── settings.html           # Settings screen
├── install.js              # Custom PWA install flow
├── manifest.json           # PWA manifest
├── manifest.webmanifest    # Duplicate/legacy manifest
├── fonts/                  # Local WOFF2 fonts and OFL licenses
├── signs/                  # Warning, prohibition, and camera sign assets
├── server/                 # Docker/Valhalla installer and server configuration
├── docs/screenshots/       # README screenshots
├── icon-*.png              # App icons
├── apple-touch-icon*.png   # Apple touch icons
├── VERSION                 # Release version
├── LICENSE                 # CC BY-NC-SA 4.0 license text
├── NOTICE                  # Attribution and modification notice
├── CHANGELOG.md
├── RELEASE_NOTES.md
└── THIRD_PARTY_NOTICES.md
```
## 3D Printable mount

3D printable phone mount available for iPhone 15 Pro Max at: https://makerworld.com/en/models/3849230-phone-hud-mount

## Data sources

- **Map, speed-limit, road, and camera data:** OpenStreetMap contributors, queried through public Overpass API endpoints.
- **Road-sign warnings and prohibitions in Finland:** Väylävirasto/Fintraffic Digiroad WFS, with OpenStreetMap fallback.
- **Finland source-selection boundary:** derived from OpenStreetMap data.
- **Weather:** Open-Meteo.
- **Routing:** Valhalla with OpenStreetMap PBF data (the server installer suggests the detected country's Geofabrik extract, falling back to Finland).
- **Address search:** Photon (komoot) with OpenStreetMap Nominatim fallback.
- **Left/right-hand traffic polygons:** derived from Natural Earth data.
- **Road-sign artwork:** Väylävirasto / Finnish Transport Infrastructure Agency (CC0) and Wikimedia Commons public-domain Finnish prohibition-sign files.
- **Fonts:** Orbitron, Archivo Black, Fredoka, Lora, DSEG7, Inter, Space Grotesk, and JetBrains Mono under the SIL Open Font License.

See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for attribution and licence details.

## Limitations

- OpenStreetMap coverage and tagging quality vary by region.
- Public Overpass endpoints can be slow, rate-limited, or unavailable.
- Camera and sign data is advisory and may not reflect temporary or newly installed signs.
- Weather is informational and may lag real conditions.
- Navigation requires HUD to be installed with routing features enabled so the `/valhalla/route` endpoint is available; address search requires a public geocoder and network access.
- Route guidance and map data may be incomplete or inaccurate. Always follow posted signs and local traffic rules.
- This release has no guarantee of fitness for navigation, legal, or safety-critical use.

## Licence

The HUD application source code is licensed under the **Creative Commons Attribution-NonCommercial-ShareAlike 4.0 International License** (CC BY-NC-SA 4.0).

You may share and adapt the code for noncommercial purposes, provided that you:

- give appropriate credit to HUD contributors;
- link to the licence and indicate whether changes were made;
- license your adaptations under the same licence.

Commercial use is not permitted under this licence. This is a source-available licence, not an OSI-approved open-source licence.

- Source: https://github.com/hyotynen/hud
- Licence summary: https://creativecommons.org/licenses/by-nc-sa/4.0/
- Full licence text: [LICENSE](LICENSE)
- Attribution and changes: [NOTICE](NOTICE)

Third-party assets and data remain under their respective licences; see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
