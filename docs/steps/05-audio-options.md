# Step 05 — Audio options, volume, gapless and crossfade

Options › audio (Figma: Desktop - 13), adjusted:
- **output device**: dropdown of the system's outputs, plus "system default",
  which follows the default when it changes. A chosen device that's unplugged
  falls back to the default and is used again when it comes back. Switching
  keeps the song and position.
- **input device** is left out: Musica never records.
- **global app volume** (Figma: "volume slider maximum"): 10–100%. Musica's
  overall level (100% = the file's full level, never louder). The new player-bar
  volume slider is a share of it: sound = global × bar, so changing the global
  volume scales everything and the bar slider stays where it is. The bar shows a speaker
  icon (click to mute) and, when the window is wide enough, the slider; the
  mouse wheel over it works too. The slider is perceptual (logarithmic).
- **crossfade? / how much?**: 0–5 s in 0.5 s steps. The last seconds of a song
  fade out while the next fades in (equal-power curve). With crossfade off,
  songs still play back to back without gaps.

Sliders and checkbox follow the Figma (Material 3 kit colours `#6750a4`,
`#e8def8`, `#6b548d`). Settings are saved under `audio/*` in QSettings.

## Engine
`AudioEngine` decodes the current song and preloads the next one (set by
`Player` whenever the queue or current song changes) into float buffers, mixes
them in the audio callback, and converts to 16-bit only if the device needs it.
A seek during a crossfade cancels it and restarts the next song's preload.
