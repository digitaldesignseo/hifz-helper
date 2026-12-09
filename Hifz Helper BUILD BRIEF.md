# Hifz Helper – Build Brief (MVP)

Give this file to any AI coding tool or developer before starting. Every fact below was checked against the real data files and a real ASR test (Dec 2026). Do not re-research these points; follow them.

## 1. What the app is

An Android app for a **blind hafiz** practising hifz, with a **teacher (ustaad)** watching the screen.
The hafiz recites; the app recognises which ayah he is reading, highlights it on a 16-line Indo-Pak Quran page, plays it back in a qari's voice (repeat), and waits for a voice command to move on.

Language of spoken prompts: Urdu. UI labels: simple English/Urdu.

## 2. MVP scope (build only this)

1. One Quran page screen (16-line Taj Company Indo-Pak layout, real font).
2. Live highlight of the ayah being recited (yellow).
3. Repeat engine: after the ayah is recognised, play it in Husary's voice N times (default 3, range 1–10).
4. Prompt "Agli ayat par jaoon?" → hafiz presses Stop and says "Go to Next" (next ayah) or "Repeat" / silence (same ayah again).
5. Teacher ON/OFF switch (separate from the hafiz's button). OFF = everything stops immediately, hafiz button disabled.
6. Big full-width Start/Stop button at the bottom (Start green, Stop red).
7. "Bismillah" audio on app open, "Sadaqa Allahul Azeem" on exit (own Exit button / long-press).
8. Page auto-advances when the last ayah on the page is done.

**Not in MVP** (later): Tutor word-level error detection (red word), mistake history, offline ASR, multiple qaris, settings screen beyond repeat count, TalkBack polish.

## 3. Tech stack

- **App:** Flutter (Android only for now).
- **ASR for MVP:** small Python server (FastAPI) running on a laptop on the same Wi-Fi. The phone sends 3–4 second audio chunks; the server returns the matched ayah. Move ASR on-device later (whisper.cpp or ONNX) once everything else works.
- **ASR model:** `tarteel-ai/whisper-tiny-ar-quran` (Hugging Face, Apache-2.0, ~151 MB). Free.

## 4. Data files (all from qul.tarteel.ai, already downloaded)

| File | Use |
|---|---|
| `indopak-nastaleeq.json` | Quran text, word by word (Indopak Nastaleeq script) |
| `taj-indopak-16-lines.db` | 16-line page layout (SQLite) |
| `font.ttf` (Indopak Nastaleeq font) | Required to render the text and ayah markers |
| `ayah-recitation-mahmoud-khalil-al-husary-murattal-hafs-957.json` | Husary audio URLs + word timings |

QUL lists the licence of all four as **"not yet confirmed"**. Confirm with the publisher before a public Play Store release.

### 4.1 `indopak-nastaleeq.json`
- A dict keyed `"surah:ayah:word"`, e.g. `"1:1:1"`. Each value: `id, surah, ayah, word, location, text` (surah/ayah/word are **strings**).
- 83,668 entries; `id` runs 1…83,668 with no gaps. 6,236 ayahs.
- **Ayah-end markers are separate "words"** (6,238 entries with no Arabic letters, e.g. `"۟"`). They contain Private Use Area characters that only the Indopak Nastaleeq font can draw (the circled ayah number). Render them; skip them when matching speech.
- Some words carry waqf signs (ۚ ۙ ؕ) inside the same string.

### 4.2 `taj-indopak-16-lines.db`
- Table `pages(page_number, line_number, line_type, is_centered, first_word_id, last_word_id, surah_number)`; table `info` → `('Indopak 16 lines', 548, 16, 'indopak-nastaleeq')`.
- `line_type`: `ayah` (8,598 lines), `surah_name` (114), `basmallah` (30). For `ayah` lines, render words `first_word_id … last_word_id` from the JSON.
- Ayah lines cover all words exactly once (verified).
- 548 pages, 16 lines each, except: page 1 and 2 = 7 lines, 548 = 10 lines, **529 and 530 = 15 lines** (to verify against a printed copy).
- 82 surahs have no separate Basmallah line after the surah name (e.g. Aal-e-Imran, page 45). Decide how to show Basmallah there (e.g. inside the header line).
- Compared with the user's own 16-line mushaf app: page breaks match exactly but numbering is offset by one (their page 215 = layout page 214), and a few line breaks differ by one word.

### 4.3 Font
- `font.ttf` covers every character used on the pages (checked). Without it, ayah markers show as boxes.

### 4.4 Husary audio JSON
- A dict keyed `"surah:ayah"`. Each value: `surah_number, ayah_number, audio_url, duration (always null), segments`.
- `audio_url` example: `https://audio-cdn.tarteel.ai/quran/husary/002009.mp3`. **This CDN returned HTTP 403 to scripts.** A working fallback for the same reciter: `https://everyayah.com/data/Husary_128kbps/002009.mp3` (SSSAAA format).
- `segments` = `[word_number, start_ms, end_ms]`. Word timings are **unreliable**: about 17,600 of 77,897 are exactly 100 ms (placeholders). Fine for whole-ayah playback (MVP). For Tutor (later), play a short span around a word, or generate new timings with forced alignment.
- 363 ayahs have one segment more than the Indo-Pak word count, because `یٰۤاَیُّهَا` is one word in Indo-Pak but two in the timing data (the first segment is a ~70 ms junk piece). Merge the first two segments in those ayahs.
- Offline mode needs the mp3s downloaded and stored (6,236 files); download per page or per juz.

## 5. Page rendering rules

- Right-to-left. Each `ayah` line is justified edge to edge (like a printed mushaf). Last line of a surah / `is_centered=1` lines are centred.
- Scale the font so the longest line on the page fits the screen width (a fixed size overflowed on line 11 of page 3 in the mockup).
- Ayah markers: draw in blue.
- Current ayah: one continuous yellow background (#FAC775) across the whole ayah, including spaces and its marker, even across two lines.
- Reference render: page 3 (Al-Baqarah 2:5–2:17) has been drawn correctly with this data and font.

## 6. ASR – tested approach (follow this)

**Test result (tiny model, Husary clean audio, page 3, 13 ayahs):** 13/13 ayahs identified correctly; 94% of words heard correctly (per ayah 74–100%; the two lowest were long ayahs cut at 28 s in the test).
**Accent test (real phone recording, two Pakistani reciters, Al-Isra 17:59–60, page 259, 10 s chunks, page-limited matching):**
- tiny: 3 of 4 chunks matched the right ayah (the 4th was weak and would be rejected); only ~22% of words heard exactly right.
- base (`tarteel-ai/whisper-base-ar-quran`): **4 of 4 chunks matched the right ayah**; ~30% of words exactly right, many more close.
- **Decision: use the base model for MVP ayah detection.** Neither model is good enough for word-level Tutor on Pakistani accents; Tutor needs fine-tuning on local recordings (post-MVP).

Rules learned from the test:
1. **Match only against the ayahs of the current page** (10–15 candidates), never the whole Quran.
2. **Audio chunks ≤ 28 seconds.** Longer audio makes the pipeline switch to long-form mode, which needs timestamps; this model's generation config does not support timestamps and throws `ValueError`. Do not request timestamps.
3. Pass `generate_kwargs={'max_new_tokens': 120}` (or 200) to stop runaway output.
4. Accept a match only if similarity ≥ 0.5; otherwise say "Samajh nahi aaya, dobara parhein".
5. Speed on a free 1-CPU Colab machine was 40–120 s per ayah. That is the machine, not the app; a laptop or phone is far faster. Still, send short chunks (3–4 s) for live highlighting.

Normalisation used before matching (Python, port to Dart if needed):

```python
import re, difflib
def norm(t):
    t = re.sub(r'[ؐ-ًؚ-ٰٟۖ-ۭ-ـ]', '', t)
    for a, b in {'ی': 'ي', 'ى': 'ي', 'ک': 'ك', 'ہ': 'ه', 'ة': 'ه',
                 'ٱ': 'ا', 'أ': 'ا', 'إ': 'ا', 'آ': 'ا', 'ؤ': 'و', 'ئ': 'ي'}.items():
        t = t.replace(a, b)
    return re.sub(r'[^ء-ي ]', '', t).split()

# page_ayahs: {"2:9": [normalised words], ...} built from the layout + JSON
def best_ayah(heard_text, page_ayahs):
    h = norm(heard_text)
    s, key = max((difflib.SequenceMatcher(None, h, w).ratio(), k) for k, w in page_ayahs.items() if w)
    return key if s >= 0.5 else None
```

## 7. Screen (one screen for MVP)

Top to bottom:
1. Header: surah name, "Safha N · Para N"; on the right two switches: **Ustaad** (teacher) and **Tutor** (disabled in MVP).
2. Status line: e.g. "Ayah 9 · Repeat 2 of 3" + a state pill (Listening / Repeating / Asking / Waiting).
3. The 16-line page.
4. Full-width Start/Stop button (~76 px high; green Start, red Stop).

Keep the screen on, lock portrait. Every action also gives a beep, vibration and a spoken prompt (the hafiz cannot see the screen).

## 8. State machine (single source of truth)

States: `Idle → Listening → Repeating → Asking → WaitingForCommand → (Next | Repeat) → Listening …`

- Two inputs drive it: the hafiz's Start/Stop button and the teacher's switch. Teacher OFF forces `Idle` from any state and disables the hafiz button; announce "Ustaad ne roka" / "Ustaad ne shuru kiya" with vibration.
- `WaitingForCommand`: mic on for 5–8 s after a beep. Commands: "Go to Next", "Repeat", "Previous", "Cancel" (Urdu/English/Arabic variants). Unclear → "Samajh nahi aaya, dobara bolein". A short on-device keyword list is enough; do not send commands to the Quran ASR.
- Exit always plays "Sadaqa Allahul Azeem" (Android cannot play audio when the app is force-killed, so provide an in-app Exit).

## 9. Build order

1. Data loader (JSON + SQLite + font) → render any page correctly. Check pages 1, 2, 3, 45, 529, 530, 548.
2. Highlight an ayah by key; Start/Stop button; Ustaad switch; state machine with fake ASR (tap to simulate a recognised ayah).
3. Husary playback + repeat count + "Agli ayat par jaoon?" + voice commands.
4. FastAPI server with the tested ASR code; phone sends 3–4 s chunks; connect to the state machine.
5. Bismillah / Sadaqa audio, Exit, page auto-advance.
6. Test with a real hafiz: quiet room, noisy room, fast reading.

## 10. Rules for the AI tool (to save tokens)

- Do not open or print the big data files; their structure is described above. Read at most a few entries to confirm.
- One build step per session. Before ending a session, update a short `PROGRESS.md` (done / next / known bugs).
- When a build fails, work from the 5–10 relevant error lines only.
- Do not invent Quran text or audio. Only use the files listed here.

## 11. Known risks

- ASR on a real hafiz (accent, noise, speed) is still untested.
- Word timings are unreliable (see 4.4); matters only for Tutor.
- Licences of text, font, layout and audio are unconfirmed.
- "Sadaqa Allahul Azeem" audio is usually not available; it will need to be recorded.
- Tutor (later) must stay cautious: on low ASR confidence say "Dobara parhein" instead of reporting a mistake. Default level "Aasaan". The ustaad has the final word.
