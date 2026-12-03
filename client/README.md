# MindCare Flutter client

A mobile-first mental wellbeing companion built with Flutter. The client uses a
feature-based structure and connects to the FastAPI chat endpoint in `../server`.
It includes a three-step onboarding flow, a personalized Today dashboard, an
education library, daily check-ins and a journal, guided breathing and grounding,
and a Care area with professional support resources. Navigation adapts from a raised-center bottom bar on phones to a sidebar on
desktop. A shared header provides profile, search, conversations, and settings. It does not provide diagnosis or replace professional care.

## Run locally

Start the API from the repository root:

```bash
cd server
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

In another terminal:

```bash
cd client
flutter pub get
flutter run
```

The default API URL is selected for common local targets:

- Android emulator: `http://10.0.2.2:8000`
- iOS simulator: `http://127.0.0.1:8000`
- Flutter web: `http://localhost:8000`

For web development, run Flutter on the backend's default CORS origin:

```bash
flutter run -d chrome --web-port 5173
```

For a physical device or another host, pass the API URL at build/run time:

```bash
flutter run --dart-define=API_BASE_URL=http://YOUR_COMPUTER_LAN_IP:8000
```

The computer and device must be on the same network, and the API must listen on
`0.0.0.0`. Android debug builds allow cleartext HTTP for local development; use
HTTPS in production. For Flutter web, configure the backend's CORS allow-list
to include the web app's origin. iOS devices may require a local-network ATS
exception when connecting to a non-HTTPS development server.

The client reuses the API's returned session ID during the active chat. The
current backend keeps sessions in memory, so server restarts clear chat history;
the Flutter app does not persist conversation content locally.

### Voice messages

Tap the microphone in chat, grant microphone access when prompted, stop the
recording, then choose **Send voice message**. You can discard a take before
sending it. The app records mono WAV locally for up to two minutes and uploads
it only after you choose to send. The API sends it to Groq's
`whisper-large-v3-turbo` speech-to-text endpoint, passes the transcript through
the normal chat/safety flow, and returns the transcript with the reply. The
application does not retain the recording; chat text remains subject to the
backend's in-memory session behavior. The first-use notice explains this flow.

Android and iOS request microphone permission only when recording is started.
For production, use HTTPS and make sure your privacy notice covers the
transcription provider's data handling.

## Project structure

```text
lib/
  app/                 App composition, navigation, and theme
  core/                API configuration and shared network errors
  features/
    chat/
      data/            HTTP data source and repository implementation
      domain/          Chat entities and repository contract
      presentation/    Chat controller, screen, and message widgets
    home/presentation/ Home and mood check-in
    wellbeing/          Breathing and grounding tools
test/                   API and widget tests
assets/images/           Existing project artwork
```

## Validation

```bash
flutter analyze
flutter test
```

## Wellbeing experience

- Onboarding saves an optional name and intentions. Choosing “Sleep better” puts
  the sleep lesson first on Today. You can edit these choices in Your space.
- Check-ins save a mood and optional reflection. My journal shows the latest
  check-in for each day of the past week, a reflection history, and deletion.
- Explore provides six lessons with search, topic filters, and saved bookmarks.
  Source links open the original WHO or NHS resource.
- The toolkit offers a one-minute breathing timer with pause/continue, a guided
  five-senses exercise with skip/restart, gratitude writing, and sleep education.
- Care explains how to seek support and opens Waspito as an external service.
  There is no clinician booking, clinician messaging, or community backend.
- Journal, onboarding, and bookmarks use device-local SharedPreferences. They are
  not sent to the chat API and are not encrypted by MindCare. They are not synced
  between devices. Clearing browser/app data can erase them; Your space includes
  a confirmed local-data deletion action. AI text/voice use the existing API.

## Design references and educational sources

The visual direction uses the supplied Waspito references for familiar care
navigation, alongside daily-practice and check-in patterns explored through
[Headspace](https://www.headspace.com/app) and
[Calm](https://support.calm.com/hc/en-us/articles/9699990936731-How-to-Use-Check-Ins-Mood-Sleep-Gratitude-Tracker).
It uses an original green/cream palette, bundled Lato typography (SIL license in
`assets/fonts/OFL.txt`), and original artwork. No provider logos, fabricated
clinicians, availability claims, community counts, or testimonials are used.

Lessons are written in original words with links to:

- [WHO: Stress](https://www.who.int/news-room/questions-and-answers/item/stress)
- [WHO: Doing What Matters in Times of Stress](https://www.who.int/publications/i/item/9789240003927)
- [WHO: Mental health](https://www.who.int/news-room/fact-sheets/detail/mental-health-strengthening-our-response)
- [NHS: Sleep](https://www.nhs.uk/every-mind-matters/mental-health-issues/sleep/)

## Artwork provenance

Both illustrations were generated using the built-in imagegen tool and encoded
as WebP for the app (about 300 KB combined). Original PNGs remain in the imagegen
output directory. Full prompts are saved in `assets/images/generation-prompts.txt`.
Project assets:

- `assets/images/mindcare-garden.webp`: editorial illustration of a Black woman
  taking a mindful pause in a lush garden, cream daisies, warm sunlight, emerald,
  mint, lime, cream and peach palette, flat cut-paper shapes with subtle grain;
  landscape composition, no text, logo, watermark, or UI.
- `assets/images/mindcare-connection.webp`: matching editorial illustration of two
  Black adults having a supportive conversation in green armchairs in a warm,
  plant-filled room; emerald, lime, cream and peach palette, flat cut-paper shapes
  and subtle grain, landscape composition, no text, logo, watermark, or UI.

## Validate

```bash
flutter analyze
flutter test
flutter build web --release --no-web-resources-cdn
```

The tests cover onboarding, persisted check-ins/reflections, local-data deletion,
bookmarks, existing chat text/audio behavior, and navigation layouts at phone,
tablet and desktop widths, including larger phone text.

### Header, navigation, and illustration refinements

The phone navigation keeps Today, Explore, My journal, and Care within reach.
The raised green Tools button opens six working shortcuts; AI chat remains one
header tap away through Conversations. Header search filters the education
library and links to the wellbeing toolkit. Settings stores larger-text,
reduced-motion, and daily-inspiration preferences locally. Reduced motion removes
page transitions and breathing-pulse scaling while preserving exercise timing.

All five existing wellbeing illustrations are used: the text-free diverse-minds
image appears on emotion, relationship, and self-kindness lesson cards, and the
four campaign posters appear in an awareness collection on Today and Explore.
Poster text remains visible without cropping; the collection explicitly describes
awareness content as relevant throughout the year. Existing application screenshots
are retained as references. The original two generated illustrations remain in use.

A profile suggestion is shown when an optional name or intentions are missing;
its progress reflects those two fields and the suggestion can be dismissed.

### Brain branding, startup, and awareness calendar

The original brain mark lives in `assets/brand/brain-mark.svg` and the full-bleed
launcher composition in `assets/brand/app-icon.svg`. Flutter draws the same mark
with a CustomPainter, so the animated startup remains crisp. Native launcher PNGs,
Android adaptive icons, iOS launch images, and web/PWA icons are generated by:

```bash
python3 scripts/generate_brand_assets.py
```

This development script requires CairoSVG and ImageMagick. Icon backgrounds are
opaque; adaptive and maskable variants retain platform-safe margins. The native
launch screen hands off to a 2.2-second Flutter startup with a gentle brain pulse
and an original neural garden background. Reduced motion disables the pulse.
The web loader uses the same branding while Flutter initializes.

Launcher and native splash changes require a full rebuild/reinstall; hot reload
only updates the Flutter interface. iOS native builds require macOS/Xcode.

The awareness calendar opens from the center Tools menu and the wellbeing toolkit.
It includes 18 sourced recurring observances, month and annual agenda views, day
selection, focus filters, month-long campaigns, and organizer links. Maternal
Mental Health Day is calculated as the first Wednesday of May for the selected
year. Mental-health-specific events, related wellbeing observances, and US-scoped
campaigns are labeled separately. No OS reminders or personal-calendar access
are requested. Sources were checked on 3 December 2026, including:

- [WHO mental health campaigns](https://www.who.int/campaigns/world-mental-health-day)
- [World Maternal Mental Health Day](https://wmmhday.org/)
- [Mental Health America](https://mhanational.org/mental-health-month/)
- [Men’s Health Month](https://menshealthmonth.org/)
- [United Nations observances](https://www.un.org/en/observances/list-days-weeks)
- [ISBD World Bipolar Day](https://www.isbd.org/world-bipolar-day/)
- [GLAAD community calendar](https://glaad.org/reference/calendar/)

Every entry carries its own source URL in
`lib/features/calendar/domain/awareness_dates.dart`.
