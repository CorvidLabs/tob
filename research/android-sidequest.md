# Android Side Quest — Game Boy Emulation Research Brief

- **Topic:** Best Game Boy (GB / GBC / GBA) emulators + setup for an Android phone paired with a "Rotate" Android handheld (2D / Game Boy–style device).
- **Type:** Research / planning deliverable (side quest). **Not** part of the TOB Swift CLI project.
- **Repo boundary:** Nothing under `/Users/tob/Development/_tob` was modified or staged. This file lives outside that repo (in `/tmp`).
- **Authorship:** Prepared by an AI research subagent from public sources (libretro releases/cores, F-Droid, general Android docs). Re-verify current versions before installing anything.

---

## 0. Ground rules and safety notes

- The orchestrator (me) **cannot physically access** the user's devices. All steps below must be run by the user on their own hardware.
- The **"Rotate" device must not be assumed to be any particular model.** Before any firmware update, flashing, or compatibility troubleshooting, the user must identify the exact model (see §4).
- Emulator setup on the phone involves enabling developer options and USB debugging. This is a normal Android developer setting but should be done knowingly.
- ROM use should stay within legal/authorized use (only games the user owns or is permitted to play).

---

## 1. Emulator recommendations for Android (2026 research)

### 1.1 Primary recommendation: RetroArch (all-in-one multi-system emulator)

- **Relevance:** RetroArch is the de-facto standard multi-system Android emulator; actively maintained by libretro; supports Android broadly (2.x through recent versions).
- **Current release line (research window):** v1.22.x; latest observed release tag `v1.22.2`.
- **Install sources:**
  - **F-Droid (recommended):** RetroArch is distributed via F-Droid (FOSS source build; recommended for getting current builds and core downloads).
  - **Google Play:** RetroArch is also available on Google Play as an option (F-Droid build preferred when possible).
  - Cores can be fetched via RetroArch's Online Updater (network-enabled), the separate **RetroArch Updater** utility, or manually from libretro core repositories/releases.
- **Cores needed:**
  - **Game Boy / Game Boy Color:** `gambatte_libretro` core (libretro port of the Gambatte emulator — high accuracy for DMG and CGB) and/or `sameboy` core (another accurate Game Boy core). For a handheld, Gambatte is the usual default for accuracy.
  - **Game Boy Advance:** `mupen64plus_libretro` core using the **ParaJelly** video driver (OpenGL ES and/or Vulkan). This is the recommended GBA core in RetroArch.
- **Pros:**
  - Single app for GB/GBC/GBA (and many other systems).
  - Save states, rewind (Braid-style), run-ahead input latency reduction, cheat support, shader support, video recording.
  - Built-in Bluetooth gamepad support and touchscreen/on-screen controls.
  - Controller-first design suited to handheld-style physical controls.
- **Cons:**
  - Cores are separate downloads (need network or manual fetch).
  - GBA core expects OpenGL ES / Vulkan capable GPU; performance is generally good on modern phones but can be tuned.
  - Initial input-mapping setup is a step beyond just installing.

### 1.2 Suitability for a Rotate-style handheld (physical controls, small screen)

- If the Rotate device has **physical controls** (shoulder buttons, D-pad, face buttons), RetroArch maps them through the standard **RetroPad** input layout (Quick Menu → Input → RetroPad). Map A/B/Select/Start and L/R shoulders accordingly (e.g., B = fire, per common GB conventions).
- For **small screens**, GB/GBC cores run at native/small resolution and are light; GBA core may need resolution/driver tuning on weaker GPUs.
- Bluetooth controller pairing with the phone is a prerequisite for physical-control play via RetroArch on the phone.

### 1.3 Alternatives worth knowing (not primary)

- Other Android-focused libretro cores exist for GBA (e.g., `beetle-gba-libretro`, `TempGBA-libretro`, `mgba`); RetroArch's recommended GBA core is the mupen64plus/ParaJelly core.
- Desktop-oriented standalone GB emulators (BGB, SameBoy standalone) are less relevant for an Android handheld setup; RetroArch cores are the practical route.

**Recommendation:** Use RetroArch + `gambatte_libretro` (GB/GBC) + `mupen64plus_libretro` (GBA via ParaJelly) on the phone.

---

## 2. Popular Game Boy games worth playing

### 2.1 Game Boy / Game Boy Color picks

- **Tetris** (GB) — timeless pick, works on any screen size.
- **Super Mario Land** (GB) and **Super Mario Land 2: 6 Golden Coins** (GB).
- **The Legend of Zelda: Link's Awakening** (GB).
- **The Legend of Zelda: Oracle of Ages / Seasons** (GBC).
- **Pokémon Red / Blue / Yellow** (GB) and **Gold / Silver / Crystal** (GBC).
- **Kirby's Dream Land** (GB) and **Kirby's Adventure** (GB).
- **Metroid** (GB) and **Metroid II: Return of Samus** (GB).
- **Wario Land: Super Mario Land 3** (GB).
- **Donkey Kong** (GB).
- **Mega Man: Dr. Wily's Revenge** (GB); **Mega Man X** (GBC).
- **Castlevania: Dracula's Curse** (GB); **Castlevania II: Simon's Quest** (GB).
- **Gradius / Nemesis** (GB).
- **Final Fantasy** (GB-era titles) / **Final Fantasy Adventure** (GB).

### 2.2 Game Boy Advance picks

- **Pokémon Emerald** / **Ruby / Sapphire** (GBA).
- **The Legend of Zelda: The Minish Cap** (GBA).
- **Metroid: Zero Mission** (GBA); **Metroid Fusion** (GBA).
- **Castlevania: Aria of Sorrow** (GBA); **Castlevania: Circle of the Moon** (GBA).
- **Golden Sun** (GBA); **Golden Sun: The Lost Age** (GBA).
- **Advance Wars** (GBA).
- **Mario & Luigi: Superstar Saga** (GBA).
- **Sonic Advance / Sonic Advance 2 / Sonic Advance 3** (GBA).
- **Kirby & the Amazing Mirror** (GBA).
- **Mega Man Battle Network** series (GBA).
- **Dragon Ball Z: Buu's Fury** (GBA).
- **Final Fantasy Advance / Final Fantasy Tactics Advance** (GBA).

### 2.3 Suggested starter set for the handheld

- GB/GBC: Tetris, Super Mario Land (+2), Link's Awakening, Oracle games, Pokémon, Kirby, Metroid, Mega Man, Castlevania.
- GBA: Pokémon Emerald, Minish Cap, Metroid Zero Mission, Castlevania: Aria of Sorrow, Golden Sun.

---

## 3. ADB setup on the user's phone — step-by-step

1. **Enable Developer options:** Settings → About phone → tap **Build number** 7 times → Developer options enabled.
2. **Enable USB debugging:** Developer options → **USB debugging** ON.
3. **Install ADB:**
   - Recommended: install Android SDK **Command-line tools** → install `platform-tools`, or use Homebrew (`brew install android-platform-tools`) / apt package.
   - Verify with `adb version`.
4. **Connect phone to PC/Mac via USB.** Accept the RSA debug authorization prompt on the phone. If previously authorized, no prompt needed.
5. **Verify:** `adb devices` → device should show as `device`. If not listed, check cable, USB mode (File Transfer / MTP), and drivers.
6. **Wireless debugging (optional, Android 11+):** Developer options → Wireless debugging; pair via `adb pair <ip>:<port>` (code shown on device); or `adb connect <ip>:<port>`.
7. **Sideload APK:** download RetroArch APK (F-Droid APK / GitHub release / F-Droid mirror) to the PC, then `adb install -r <retroarch.apk>`. First install can use plain `adb install`.
8. **Backup:** legacy `adb backup` may be limited on modern Android; alternatively `adb pull` for files or use RetroArch's in-app backup/restore and/or Google Play Games sync where applicable.

---

## 4. Rotate device — firmware update checklist (with cautions)

- **Critical:** identify the **exact model first** before any update/flashing. Suggested identification path:
  - Settings → About phone → model number / Android version / build.
  - Physical label on device / serial number.
  - Note device class (handheld console), screen type, controls.
- **Check current firmware:** Settings → System → About phone (Android version), or device-specific software update path (Settings → System → System update / Software update).
- **Check official support:** manufacturer website / forums for firmware for the exact model number.
- **Update paths:**
  - **OTA:** Settings → System → System update → check → download/install if available.
  - **Manual firmware:** download firmware package for the **exact** model from the manufacturer; verify checksum; flash via Fastboot (most devices), Odin (Samsung-class), manufacturer-specific tool, or recovery (e.g., TWRP) method; or SD-card-based flashing per manufacturer instructions.
- **Caution checklist before flashing:**
  - Verify **exact model number** — do not flash generic files.
  - Charge to ≥50–70% battery; use original cable; stable power source.
  - Back up device data first.
  - Use correct flashing tool/recovery for the device.
  - If unsure at any point, do not flash; consult manufacturer/community.
- **Clear warning:** never flash firmware for a different model — risk of bricking. Confirm the model number before downloading or flashing anything.

---

## 5. Controller mapping and game compatibility tips

- Pair Bluetooth controller (8BitDo, Xbox, PS, generic Bluetooth gamepad) with the phone before launching RetroArch; grant BT permissions.
- Map RetroPad controls: Quick Menu → Input → RetroPad (A/B/Select/Start, L/R shoulders). For GBA, map L/R to GBA L/R.
- For phones without physical buttons: enable RetroArch **On-Screen Controls** (Quick Menu → enable on-screen controls) or use BT controller.
- Saves/states: use RetroArch save states / rewind as desired; for GBA, disable rewind on demanding games to keep performance.
- Compatibility:
  - GB/GBC: RetroArch `gambatte_libretro` / `sameboy` cores handle GB and GBC games well (CGB color support).
  - GBA: `mupen64plus_libretro` + ParaJelly; requires decent GPU; generally good on modern phones; tune video driver/resolution if needed.
  - Performance: test with heavier titles (Golden Sun, Advance Wars, etc.); adjust settings as needed.

---

## 6. Next steps for the user (ordered)

1. **Identify the Rotate exact model** (Settings → About; model number; Android version).
2. **Phone:** enable Developer options + USB debugging; install platform-tools; run `adb devices`; install RetroArch APK via `adb install`.
3. **Install cores:** GB (`gambatte_libretro` / `sameboy`), GBA (`mupen64plus_libretro` + ParaJelly) via RetroArch Online Updater / RetroArch Updater / manual core download.
4. **Pair Bluetooth controller** and map RetroPad controls; test with a simple game (Tetris).
5. **Load ROMs** onto the phone (user-provided; legal note).
6. **Test** with starter game list; tune GBA video settings if needed.
7. **Rotate:** check firmware via Settings; apply OTA update if available; only consider manual flashing with exact-model verification.

---

## 7. Escalation points (when to stop and ask)

- Stop/ask before proceeding if the exact Rotate model number is unknown or needed.
- Stop/ask before any ADB, firmware flashing, or APK installation action.

---

**Deliverable location:** `/tmp/AndroidSideQuest_GameBoyEmulation.md` (outside the TOB repo).

**Summary for the user:** Research brief written covering (1) RetroArch as recommended Android emulator with F-Droid/Google Play install sources and GB (`gambatte`/`sameboy`) + GBA (`mupen64plus`/ParaJelly) cores; (2) game lists for GB/GBC and GBA; (3) ADB setup steps (dev options, USB debugging, platform-tools, `adb devices`, sideload, backup); (4) Rotate firmware update checklist with explicit caution to verify exact model before flashing; (5) controller mapping and compatibility tips; (6) ordered next steps. No device access or repo changes performed.