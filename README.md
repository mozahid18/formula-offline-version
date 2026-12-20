## The Story

Before **AccessED Hacks**, I had already built and published **Formula** on the Google Play Store ([Formula on Google Play](https://play.google.com/store/apps/details?id=com.redwrite.formula)), where many science-stream students were already using its free core experience—including the question bank, exams, tier-wise ranking, and supporting study features. While that online platform served learners with regular internet access, it still left a gap for students facing unstable signals, strict data limits, or older shared devices.

When I read the **Connect** theme for AccessED Hacks—focusing on offline activities, low-bandwidth resources, and tools designed for shared or older devices—it pushed me to build an **offline version** of Formula rather than treating connectivity as an afterthought. For this hackathon contribution, I adapted the experience toward a zero-connectivity workflow centered on local access to study material and made the interface and learning flow more friendly to the local language so students in remote areas can keep studying without relying on a live connection.

### What Was Pre-Existing vs. Built for AccessED Hacks
- **Pre-existing foundation:** The original published Formula app on Google Play (Flutter frontend, Go/Gin-Gonic + PostgreSQL backend architecture, existing question bank, exam, and ranking workflows).
- **Hackathon focus:** The offline-first adaptation, local-language accessibility refinements, and clear separation between online-dependent features and zero-connectivity study access.

### Before and After (Synthetic Example)
- **Before:** A student in a remote area with intermittent mobile data could browse Formula when signal allowed, but lost access to study materials the moment connectivity dropped.
- **After:** With the offline version, the learner can open local-language study resources and continue practicing with zero connectivity, reducing immediate friction on low-end or shared devices.

### Limitations & Next Steps
- Full real-time syncing, live exams, and dynamic ranking features still require network access when used in the broader Formula ecosystem, and offline packaging constraints remain an active area to test.
- Next, I plan to expand this offline version with additional carefully scoped features while keeping low-bandwidth usability intact.

### Credits & AI Assistance

#### Development Environment (Firebase Studio)
- Because I do not own a desktop or laptop computer, I developed this project using **Firebase Studio** (a cloud development environment) directly from my mobile device with **desktop mode** enabled.
- Building in a mobile-accessible cloud workspace reflects the same constraint addressed by this project—creating practical educational tools without relying on expensive hardware.

#### Pre-Existing Work & AI Tools
- Built as an independent student submission referencing the pre-existing Formula (`com.redwrite.formula`) codebase and ecosystem.
- AI coding assistants (including Gemini and DeepSeek) were used during development, debugging, and code auditing alongside standard mobile and backend tooling.
