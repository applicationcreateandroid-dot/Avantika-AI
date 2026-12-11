# Avantika AI — Developer Roadmap

This roadmap tracks the 15 advanced modules approved for Avantika AI. The existing dark glassmorphism home screen, central Orb, and five-button navigation remain the design baseline; do not add a human avatar to the Home screen.

## Current foundation

- Flutter application with Home, Chat, Voice, History, and Settings destinations.
- Gemini adapter through Firebase AI Logic (requires the owner's Firebase setup).
- Local chat history and a voice-session identifier persisted on-device.
- Hindi/English speech input and Android text-to-speech while the app is open.
- GitHub Actions debug-APK workflow.

## 15 approved modules

| # | Module | Scope | Status |
|---|---|---|---|
| 1 | Smart Voice Engine | Hindi, English, Hinglish voice interaction; speech/TTS controls | Core modes implemented; physical-device validation pending |
| 2 | AI Memory | User-approved preferences and useful conversation context, with clear controls | Local memory implemented (up to 30 notes); device validation pending |
| 3 | Phone Automation | Launch apps and supported Android intents; confirm sensitive actions | Basic app launch, WhatsApp draft and dialer intents implemented; user confirmation required |
| 4 | Vision AI | Camera/gallery image understanding with explicit user selection | Photo analysis MVP implemented with Gemini; real-device validation pending |
| 5 | Live Translator | Speech/text translation between supported languages | AI text translator MVP implemented in Chat; voice/conversation translation planned |
| 6 | Internet Research | Google Search grounded summaries with source links and required Search suggestions UI | MVP implemented; Firebase/model and device validation pending |
| 7 | Smart Reminder | Local one-time and daily/weekly repeating alarms with notifications | One-time/daily/weekly alarms and reboot rescheduling implemented; device test pending |
| 8 | Music Control | Search songs and open supported music apps; direct playback controls remain planned | Music Hub MVP implemented; direct media-session controls and device validation pending |
| 9 | Document AI | Import PDF/TXT/MD/CSV, extract text, summarize and answer document questions | MVP implemented; scanned PDF OCR, DOCX and device validation pending |
| 10 | Smart Home | Optional Home Assistant API connection; discover and control lights, switches, fans and input booleans with confirmation | MVP implemented; server integration and device validation pending |
| 11 | Coding Assistant | Generate, explain, debug, review code and draft tests across common languages | MVP implemented; Firebase/model and device validation pending |
| 12 | Notification AI | Optional notification access, user-controlled reading and reply actions where supported | Notification preview/read-aloud and consent-based WhatsApp AI reply drafts implemented; device test pending |
| 13 | Security Center | Notification-access and wake-listener status, permission guidance, local AI-memory controls | MVP implemented; Android device validation pending |
| 14 | Multi-Agent AI | Task-specific internal agents coordinated by one assistant | Planned |
| 15 | Dynamic Orb System | 15 selectable Orb themes with polished animations | Planned |

## Delivery order

1. Keep auditing the existing app and verify every APK build.
2. Finish physical-device validation of Smart Voice, Phone Automation, Smart Reminder, Notification AI and the wake-phrase handoff.
3. Expand Live Translator from text translation to optional voice/conversation translation.
4. Continue remaining module: Multi-Agent AI; expand voice translation and validate implemented modules on-device.
5. Add Facebook Messenger reply-draft support only where Android notification actions expose a supported reply path; never promise unrestricted messaging.
6. Build and test after each meaningful change.

## Android and privacy constraints

- Background microphone listening is not guaranteed: it requires Android-version-specific permissions, a foreground service with a visible persistent notification, battery-policy handling, and testing on the target phone. Do not claim always-on wake-word support until it is implemented and device-tested.
- Android and third-party apps restrict reading/sending messages. Notification access, supported reply actions, app policies and user confirmation may be required; Facebook/WhatsApp automation is not guaranteed.
- Calls, messages, purchases, account changes and other consequential actions should require confirmation before execution.
- Never silently bypass lock-screen protections, app security, permission prompts, or platform restrictions.
- Do not commit API keys, Firebase private configuration, signing keys, tokens, or personal message contents.
- Keep optional features usable without granting unrelated permissions. Explain each permission before requesting it.

## Definition of done

For every module: implementation committed to main, relevant tests or static checks added where practical, GitHub Actions APK build succeeds, limitations documented, and the feature is not described as working until verified on a real Android device.
