# VOICE STUDIO

HeyGen Voice Turbo voice-over studio: Text to Speech, Multi-Narrator stories, Voice Library (~2,600 voices), Voice Design, Voice Cloning, history and usage.

## Run (one click)
**Windows:** copy this whole folder anywhere (or `git clone` it) and double-click **`start.bat`**.
On first run it checks for Node.js and ffmpeg and, if they are missing, downloads portable copies into the
folder `.runtime` (no admin rights, nothing installed system-wide; needs internet once, about 120 MB),
installs the dependencies, starts the studio and opens http://localhost:3000.
Keep the black window open while using it; close it to stop.

**macOS / Linux:** `bash start.sh` (uses Homebrew to install Node/ffmpeg if available, otherwise tells you what to install).

## HeyGen API key
Open **API Settings** in the studio and paste the key (verified first, then stored encrypted in `data/`).
Alternatively put the key in a file named `key.env.txt` next to `start.bat` before the first start.

## Notes
- Pace: HeyGen has no pace control, so a pitch-preserving ffmpeg `atempo` is applied once to the final merged file. Default Natural 0.90x.
- Long scripts: split at sentence boundaries (<=4,500 chars), one HeyGen call per chunk, merged with ffmpeg.
- Multi-Narrator: blocks, each with its own voice; merged in order with a short pause when the narrator changes.
- Human delivery: Emotion intensity (HeyGen `expressiveness_boost`, instant voices) and Studio polish (loudness levelling).
- No login: the server listens on localhost only. Do not expose it to the internet as-is (anyone could use your HeyGen key).
- Everything you create lives in `data/` (database, audio, encryption key). Back it up to keep history. It is not copied by git.
- Do not share `key.env.txt` or `data/secret.key`.
