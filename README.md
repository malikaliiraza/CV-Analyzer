# CV Analyzer

**Paste a CV, get an honest ATS score — built for Pakistani students applying for their first internship.**

Most CV checkers are paid, need an account, or upload your CV to a server. CV Analyzer is none of those: paste your CV text or import a `.txt` or `.pdf` file, and the app scores it on your device, matches it against six student-friendly roles, and tells you exactly what to fix — in plain language, with no data leaving the phone.

## What makes it different

- **Pakistan-first role fits** — Flutter Intern, Junior Web Developer, Python Developer Intern, Junior C++ Developer, Data Analyst Intern and UI/UX Design Intern: the roles a Pakistani software-engineering undergraduate realistically applies for, with the skills local recruiters actually screen for.
- **Real PDF text-layer reading** — a pure-Dart extractor pulls text from the PDF files Word, Google Docs and Canva export. A scanned PDF has no text layer, and the app says so honestly instead of inventing a score.
- **The score is never a mystery** — every point is shown in a breakdown (contact info, sections, skills, numbers and action verbs, format), so you can see exactly what earned and what lost points.
- **Offline and private** — rule-based analysis, no AI model, no API key, no account, no upload. Saved analyses live on the device only.

## What it does

- **ATS-style score (0–100)** with a verdict: Strong, Good, Needs work, or Needs a rewrite.
- **Score breakdown** — six scored parts with the detail behind each one.
- **Role-fit matches** — each role shows a match percentage, the skills your CV already proves, and the skills still missing.
- **Skills found** — every detected skill, grouped by category.
- **What to fix** — concrete, prioritised suggestions: add a summary, add numbers to achievements, learn the missing skills for your best-fit role, and more.
- **Import** — paste text, import a `.txt` file, or import a `.pdf` (text layer). Two built-in sample CVs (one strong, one weak) show both ends of the scale.
- **Saved analyses** — save a result on the device and open it again later.

## How the score works

| Part | Points | What earns them |
|---|---|---|
| Contact info | 15 | Email, phone number, LinkedIn/GitHub link |
| Sections | 25 | Summary, Experience/Projects, Education, Skills |
| Skills found | 20 | Skills detected from a curated checklist |
| Quantified results | 10 | Numbers behind achievements (users, %, Rs.) |
| Action verbs | 10 | Built, developed, launched, improved… |
| Format | 10 | Bullet points and a 250–900 word length |

## Tech

- Flutter + Dart, Clean Architecture (core / features / data / domain / presentation)
- `file_picker` for `.txt` / `.pdf` import, `shared_preferences` for saved analyses
- Pure-Dart PDF text extractor (Flate inflation via the `archive` package — `dart:io` zlib is not available on web — `Tj`/`TJ`/hex strings) — no native dependency, works on web and mobile
- Tests: `flutter test` (analyzer rules, PDF extractor, saved analyses, widget flows)

## Getting started

```bash
flutter pub get
flutter run -d chrome   # or: flutter run
flutter test
```

## Roadmap

- More roles (Backend Intern, QA Intern, Data Science Intern)
- Export the result as a shareable summary
- Urdu suggestions alongside English

## Status

v0.1.2 — contrast and width fix: deeper warm background, white cards with visible borders, ink app bar, content column widened to 980px on laptop.

v0.1.1 — visual pass: paper-and-ink theme with one toned redline accent on the score and urgent fixes, quieter chrome, tabular score figures. No scoring or import changes.

v0.1.0 — first working release. The analysis is rule-based by design; there is no AI model behind it, and the README will say so until one is genuinely wired in.
