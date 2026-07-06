# Hello Home

A Flutter app that runs on **Web** and **Android**, controls real devices over
**MQTT**, and pairs with the included **ESP8266 firmware** to actually switch
relays. Fingerprint/face unlock is real (via `local_auth`). Login is still a
placeholder (any email/password works) — see "What's next" for swapping in
real auth.

## One-time setup (do this first)

This zip contains `lib/`, `pubspec.yaml`, and the ESP8266 firmware, but not the
native Android/iOS/Web platform folders (they're large and machine-generated,
so they're not worth shipping in a zip). Generate them with one command:

```bash
cd hello_home
flutter create .   # safe to run on an existing project - fills in
                    # android/, ios/, web/, etc. without touching your lib/ code
flutter pub get
```

### Enable biometrics on Android (one manual step)

The `local_auth` plugin requires your MainActivity to extend
`FlutterFragmentActivity` instead of the default `FlutterActivity`:

1. Open `android/app/src/main/kotlin/.../MainActivity.kt`
2. Change:
   ```kotlin
   import io.flutter.embedding.android.FlutterFragmentActivity
   class MainActivity: FlutterFragmentActivity()
   ```
3. In `android/app/src/main/AndroidManifest.xml`, add above `</manifest>`:
   ```xml
   <uses-permission android:name="android.permission.USE_BIOMETRIC" />
   ```

(Internet permission for MQTT is included by default in Flutter's template —
no action needed there.)

## Run it

```bash
flutter run -d chrome     # web
flutter run -d android    # connected device or emulator
```

## Build release versions

```bash
# Android APK
flutter build apk --release
# output: build/app/outputs/flutter-apk/app-release.apk

# Web (static site you can host anywhere)
flutter build web --release
# output: build/web/
```

## Get a real installable APK without installing Flutter yourself

A GitHub Actions workflow is already included at
`.github/workflows/build_apk.yml`. To use it:

1. Create a new repo on GitHub and push this folder to it.
2. Go to the repo's **Actions** tab — the build starts automatically on push.
3. When it finishes (2-3 minutes), open the run and download the
   `hello-home-apk` artifact — that's your real, signed-for-testing APK.
4. Copy it to your phone and tap to install (enable "install unknown apps"
   for your file manager/browser when prompted).

This uses GitHub's own build servers, which already have the full Android
toolchain — you don't need Flutter or Android Studio installed locally at all.

## Connect it to a real ESP8266

1. **Get an MQTT broker running.** Easiest options:
   - Install [Mosquitto](https://mosquitto.org/download/) on a spare Raspberry
     Pi, home server, or your own laptop (`mosquitto` runs as a background service).
   - Or use a managed broker like HiveMQ Cloud (free tier) if you don't want to
     host one yourself.
2. **Flash the firmware** in `esp8266_firmware/hello_home_esp8266.ino`:
   - Arduino IDE → Boards Manager → install "esp8266"
   - Library Manager → install "PubSubClient"
   - Edit the top of the file: your WiFi name/password, broker IP, and a
     `DEVICE_ID` (e.g. `livingroom_light`)
   - Wire a relay module to the pin set as `RELAY_PIN` (see wiring notes in
     the file's header comment — **mains wiring is dangerous; use a pre-built
     smart relay if you're not confident doing this yourself**)
   - Upload to the board
3. **In the app**, go to Settings and enter your broker's IP/port. Then tap
   "Add device" and use the *same* `DEVICE_ID` string as the Device ID field.
4. Toggling the device in the app now publishes real MQTT messages the
   ESP8266 receives and acts on; the ESP8266 publishes back its actual relay
   state, so the app reflects reality even if someone flips a physical switch.
5. **OTA updates** are already wired into the firmware (`ArduinoOTA`) — after
   the first USB upload, later updates can be pushed over WiFi from the
   Arduino IDE (Tools → Port → look for the device's network port).

Optional: `esp8266_firmware/energy_monitoring_addon.ino.txt` shows how to
report real wattage if you add an INA219 current sensor.

## Project structure

```
lib/
  main.dart                       # app entry, theme mode switching
  theme/app_theme.dart            # light/dark ThemeData
  models/device.dart              # Device model
  services/device_service.dart    # local cache (shared_preferences)
  services/mqtt_service.dart      # real MQTT client - talks to your broker/ESP8266
  screens/login/login_screen.dart # placeholder email auth + real biometric unlock
  screens/settings/settings_screen.dart  # broker config + biometric toggle
  screens/dashboard/dashboard_screen.dart
  widgets/device_card.dart
esp8266_firmware/
  hello_home_esp8266.ino          # WiFi + MQTT + relay + OTA
  energy_monitoring_addon.ino.txt # optional, needs an INA219 sensor
.github/workflows/build_apk.yml   # builds a real APK on GitHub's servers
```

## What's real vs. what still needs infrastructure

| Feature | Status |
|---|---|
| Dashboard, rooms, add device, theming, local persistence | ✅ Real |
| MQTT device control | ✅ Real — bring your own broker (see above) |
| ESP8266 firmware (WiFi, MQTT, relay control, OTA) | ✅ Real, flashable today |
| Fingerprint/face unlock | ✅ Real (`local_auth`), needs the manifest step above |
| Getting a real APK | ✅ Real, via the included GitHub Actions workflow |
| Energy monitoring | ✅ Real if you add an INA219 sensor (optional add-on file) |
| Login (email/password) | ⚠️ Placeholder — accepts anything. Needs Firebase Auth or your own API |
| Push notifications while app is closed | ⚠️ Not included — needs a Firebase project (your own API keys) and background config |
| Voice assistant ("Hello Home" wake word) | ❌ Not included — needs a wake-word engine (e.g. Picovoice) plus speech-to-text; real scope, its own project phase |
| Family sharing (multiple users/roles) | ❌ Not included — needs a real backend with accounts and permissions, not just local storage |
| Play Store publishing | ❌ You'll do this once you're happy with the app — I can walk through the Play Console steps when you're ready |

## Suggested next steps (pick one at a time)

1. **Real auth** — Firebase Auth or your own login API, replacing the placeholder in `login_screen.dart`.
2. **A small Node.js backend** — if you want scheduling/automation logic to run even when the app is closed (rather than only reacting to MQTT while the app is open).
3. **Push notifications** — Firebase Cloud Messaging, once you have a Firebase project.
4. **Voice assistant** — Picovoice Porcupine (wake word) + `speech_to_text` package.
5. **Family sharing** — accounts + roles in whatever backend you pick in step 2.

Tell me which of these you want to tackle next and I'll build that piece properly, with real working code.
