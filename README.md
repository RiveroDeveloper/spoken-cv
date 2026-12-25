# Vivavoz

*De viva voz*: said out loud. Talk about your work and get a finished CV. Each part you say is drawn on the page as ink, turned into words and placed where it belongs. You can edit everything and download a PDF.

**Live:** https://scanner-6c414.web.app (no account needed)

## How it works

1. **Say it or type it.** The CV has seven sections. For each one, press the microphone and talk, or fill in the fields. Both write to the same page.
2. **See it land.** ElevenLabs transcribes the recording and a model on OpenRouter sorts the words into fields, in the language you spoke. If sorting fails, your exact words are kept.
3. **Fix it.** Every field is editable, and each recording can be undone.
4. **Download it.** The PDF holds real, selectable text, so applicant tracking software can read it. Long CVs flow onto more pages.

The draft is saved in your browser. Recordings go to ElevenLabs and the transcript goes to a model on OpenRouter. This app does not store either.

## Run it

You need Flutter with web support and Chrome.

```bash
cp .env.example .env        # add your keys
flutter pub get
flutter run -d chrome --dart-define-from-file=.env
```

Without keys, everything works except the microphone.

```bash
flutter analyze
flutter test
flutter build web --dart-define-from-file=.env
```

> **About the keys.** This is a web app without a server, so the ElevenLabs and OpenRouter keys are part of the public JavaScript. Give them a spending limit, or move the two calls in `lib/voice/transcriber.dart` behind a server.

## Accounts (optional)

Build with `AUTH_DISABLED=false` and the Supabase values to require sign in. The CV is then also kept in the `perfil_information` table, one row per user id. If Supabase cannot be reached, the app keeps working in the browser.

## Code

```
lib/
  main.dart            start-up, and studio or sign in
  config.dart          values passed in by the build
  cv/                  the sections, the draft, the PDF
  voice/               microphone, voice ink, transcription and sorting
  studio/              the workspace: section panel and page
  account/             optional sign in and cloud copy
  ui/theme.dart        colors, type, wordmark
test/cv_test.dart
```

## Publishing

`.github/workflows/deploy.yml` checks, tests, builds and publishes to Firebase Hosting. `main` goes to the live site. The `redesign` branch goes to a temporary preview address, shown at the end of the run.

## Credits

Typeface: Familjen Grotesk, under the SIL Open Font License (`fonts/FamiljenGrotesk-OFL.txt`).
