# TitanBand

A watch face for Apple Watch that looks like a device from the future. It's a fan project inspired by the
bracelet in *Sym-Bionic Titan*: a thick ring with white markers around a deep black dial, with bright yellow
energy at the centre. The proportions follow the reference, but the artwork is original and drawn in code.

Apple doesn't allow third-party watch faces, so TitanBand is a full-screen watchOS app that you keep
in front instead of the clock (see below).

## Features

- **Proportions from the reference**: a thick ring, with the black dial at about 62% of its diameter and
  sixteen evenly spaced markers.
- **Smoked-glass ring**:
  - The markers are emissive light bars with bloom, plus hairline micro-ticks.
  - A faint refraction sheen drifts through the glass.
  - A scanner light passes under the glass every 8 seconds, brightening each marker as it goes.
- **Deep dial**: faint holographic grid lines and particles drifting at different depths give it volume. A
  seconds bead of light runs along the dial's bright inner edge.
- **Energy core**: a white-hot yellow core with a breathing halo and counter-rotating rings.
- **Light-shard hands**: tapered shards of light that float clear of the core. They spring into place when
  the face appears.
- **Micro readouts**: a 24-hour digital time and the date in thin monospaced type.
- **Activation** (tap the screen, or automatically at the top of every hour), with a haptic:
  - The core flashes.
  - Thin white beams and warm orange beams shoot out.
  - An anamorphic lens flare streaks across the face.
  - A wavefront with red and blue fringes expands outward.
  - The markers fire in sequence.
- **Digital Crown** changes the energy colour: SOLAR (yellow), PLASMA (cyan) or EMBER (red).
- **Always-On**: the face dims to outlines, markers and the time, with no bloom or particles.

## Preview in a browser

Open `preview/index.html`. It's a JavaScript port of the same renderer, with buttons for themes,
activation and always-on mode.

## Build and install (needs a Mac with Xcode 15 or later)

1. Install XcodeGen with `brew install xcodegen`, then run `xcodegen` in this folder to generate `TitanBand.xcodeproj`.
   You can skip XcodeGen instead: in Xcode, create a new **watchOS → App** project named TitanBand
   (Watch-only), and drag the four files from `TitanBand/` into it, replacing the template files.
2. Open the project. Under *Signing & Capabilities*, select your Apple ID team and change the bundle ID
   from `com.example.titanband` to something unique.
3. Pair your iPhone and Apple Watch with Xcode, select the watch as the run destination and press Run.
   A free Apple ID works, but the app has to be reinstalled every 7 days.

## Make it act like a watch face

On the watch, go to **Settings → General → Return to Clock → TitanBand** and turn on
**Return to App**. When you raise your wrist, TitanBand stays on screen, including in always-on mode.
You can also add the app to the Smart Stack or a complication slot so it's one tap away.

## Files

| File | What it does |
| --- | --- |
| `TitanBand/FaceRenderer.swift` | Draws every layer of the face with a SwiftUI `Canvas` |
| `TitanBand/FaceView.swift` | Timeline loop, tap and crown input, haptics, battery |
| `TitanBand/Theme.swift` | Colour themes |
| `preview/index.html` | Browser preview |
