# mINFO — User Guide

**mINFO** is a native macOS technical inspector for video, audio, and image files. It reads tracks, codecs, frame rates, color spaces, and metadata without ever modifying source files.

![mINFO preview](screenshot.png)

## 1. Installation and Opening Files

1. Drag `mINFO.app` into your Applications folder.
2. Open one or more files using any of these methods:
   - **Drag and drop** files or an entire folder into the window or onto the Dock icon.
   - **Top-level Finder context menu**: right-click a supported media file → **Inspect with mINFO**.
   - **File → Open…** (`⌘O`) or the **Open files…** button.

Closing the main window quits the application directly.

## 2. Enabling the Finder Extension (Top-Level Right-Click)

On first launch, if the Finder extension is disabled, a banner appears below the drop zone with an **Enable extension** button.

You can check its status at any time in **Settings (`⌘,`) → Finder integration**:
- **✓ Active**: **Inspect with mINFO** appears at the top level of Finder's right-click menu for all supported video, audio, and image files.
- **Disabled**: click **Enable extension** to register it or open macOS Extension Settings directly.

## 3. Three Reading Modes

Switch modes in the top bar:
- **Essential**: key specification chips (container, resolution, frame rate, color, duration, size), automatic status badge, and stream cards (Video, Audio, General, Subtitles & Chapters).
- **Complete**: adds extended technical properties (profile, matrix/transfer, scan type, stream size, encoded date, DPI, camera model).
- **Raw**: full MediaInfo-formatted plain text output, selectable and copyable.

### Automatic Detection
- **VFR (Variable Frame Rate)**: displays a `VFR` pill in the sidebar and a warning badge in the header to spot clips that may drift in editing timelines.
- **HDR**: flags HDR10, HLG, and Dolby Vision profiles.

## 4. Side-by-Side Comparison (A/B)

With two or more files loaded, click **Compare** in the top bar:
- Compares key properties (container, size with percentage delta, video codec, resolution, frame rate, chroma, color space, overall bitrate, audio).
- Differences are highlighted in peach text; size reductions appear in mint.
- **Show differences only** hides matching rows.
- **Swap A ↔ B** swaps reference and target.
- **Copy table** copies the comparison as Markdown.

## 5. Copy and Export

- **Copy summary (`⌘C`)**: copies a compact 2-to-4 line summary ready to paste into messages or emails.
- **Export… (`⌘E`)**: opens the export sheet with live preview and 4 formats:
  - **Summary** (short `.TXT`)
  - **Text** (full `.TXT`)
  - **JSON** (structured `.JSON`)
  - **Markdown** (`.MD` tables)

## 6. Settings (`⌘,`)

- **Appearance**: Dark, Light (sand), or Auto (follows macOS), plus default view mode on open.
- **Analysis & alerts**: toggle VFR warnings and switch between macOS decimal units (GB / MB) and binary units (GiB / MiB).
- **Finder integration**: live extension status and activation button.
- **Updates**: daily check against Developer ID-signed GitHub releases, optional automatic install, and manual check.

## 7. Supported Formats

- **Video**: `.MOV`, `.MP4`, `.M4V`, `.MKV`, `.WEBM`, `.MXF`, `.AVI`, `.TS`, `.M2TS`, `.MPG`, `.R3D`, `.BRAW`…
- **Audio**: `.WAV`, `.FLAC`, `.MP3`, `.AAC`, `.M4A`, `.AIFF`, `.OGG`, `.OPUS`, `.AC3`, `.EAC3`, `.DTS`…
- **Image**: `.PNG`, `.JPG`, `.HEIC`, `.WEBP`, `.TIFF`, `.EXR`, `.DNG`, `.CR2`, `.CR3`, `.NEF`, `.ARW`, `.AVIF`, `.PSD`…
