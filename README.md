# CV Analyzer

**Analyse a CV for an honest ATS score, tap "Make my CV best" to fix the CV you already have, or build a free ATS CV with a PDF download. Built for Pakistani students applying for their first internship.**

Most CV checkers and builders are paid, need an account, add a watermark, or upload your CV to a server. CV Analyzer is none of those: paste your CV text or import a `.txt` or `.pdf` file and the app scores it on your device, matches it against nine student-friendly roles, and tells you exactly what to fix. No CV yet? The built-in builder makes an ATS-safe CV with live preview, live score, templates and free PDF/TXT export — in plain language, with no data leaving the phone.

## What makes it different

- **Pakistan-first role fits** — Flutter Intern, Junior Web Developer, Python Developer Intern, Junior C++ Developer, Data Analyst Intern, UI/UX Design Intern, Backend Developer Intern, QA / Software Testing Intern and Data Science Intern: the roles a Pakistani software-engineering undergraduate realistically applies for, with the skills local recruiters actually screen for.
- **A free ATS CV builder** — single column, standard headings (Professional Summary, Skills, Experience, Projects, Education, Certifications, Languages), contact details in the body, hyphen bullets and a clear file name like `FirstName-LastName-CV.pdf`. No tables, columns, icons, photos or skill bars, because those are what ATS parsers choke on. Three ATS-safe templates (Classic navy, Modern teal, Compact ink) and four accent colours change typography and spacing only.
- **Real PDF export and reading** — the exported PDF has real selectable text (written by a pure-Dart PDF writer, no dependency), and the analyser reads the text layer of PDFs exported by Word, Google Docs and Canva. A scanned PDF has no text layer, and the app says so honestly instead of inventing a score.
- **The score is never a mystery** — every point is shown in a breakdown (contact info, sections, skills, numbers, action verbs, format), so you can see exactly what earned and what lost points.
- **Offline and private** — rule-based analysis and generation, no AI model, no API key, no account, no upload.

## Analyse tab

- **ATS-style score (0–100)** with a verdict: Strong, Good, Needs work, or Needs a rewrite. The score ring, breakdown bars and role-fit bars are coloured by band (green/amber/red), always next to the number.
- **Score breakdown** — six scored parts with the detail behind each one.
- **Role-fit matches** — each of the nine roles shows a match percentage, the skills your CV already proves, and the skills still missing.
- **Skills found** — every detected skill, tinted by category (Mobile, Web, Languages, Data, Tools, Core CS).
- **What to fix** — concrete, prioritised suggestions with coloured priority tags.
- **Job description match** — paste a job ad to see matched skills, missing skills and a match percentage.
- **Make my CV best** — as soon as a CV is pasted, imported or analysed, one tap rebuilds your existing CV in ATS format. The full parser recovers your experience, projects, education, skills, certifications and languages (ALL-CAPS and colon headings included), then safe fixes are applied automatically: standard single-column headings, contact at the top, a summary written from facts already in your CV when yours is missing or generic, skills your CV already mentions grouped into the Skills section, bullets cleaned to start with action verbs ("Responsible for developing" becomes "Developed"), dates and links standardised. You get a before/after score, a "What was fixed" list and a "Still to fix" list, then edit and download the PDF. Numbers, skills, experience and achievements are never invented — missing email/phone, bullets without numbers, and missing role or job-description skills are listed for you to add only if they are genuinely true.
- **Import** — paste text, import a `.txt` file, or import a `.pdf` (text layer). Two built-in sample CVs (one strong, one weak) show both ends of the scale.

## Build CV tab

- **Full form** — name, target role, email, phone, city, LinkedIn, GitHub/portfolio; summary with a rule-based "Write my summary" helper built only from your entered role, skills and projects (it invents no numbers or experience, and stays editable); a searchable skills picker grouped by category plus custom skills; repeatable Experience, Projects and Education entries; certifications and languages.
- **Bullet help** — action-verb starter chips (Built, Developed, Designed, Launched…) and a quantified-results prompt. Numbers are always yours to add honestly.
- **Live preview + live score** — the preview is exactly what exports; the live ATS score, completeness checklist, word count and one-page estimate update as you type. Form and preview sit side by side on laptop, stacked on mobile.
- **Templates + accent** — Classic, Modern and Compact templates; navy, teal, maroon and ink accents. Preview and PDF both honour the choice.
- **Export, free, no watermark** — Download PDF (selectable text, named from your name), Download `.txt` (ATS plain text), Copy plain text, and an ATS parser preview showing the exact text an ATS reads. Honest limit: the PDF uses a standard font, so non-Latin characters (for example Urdu) are simplified in the PDF; the `.txt` always keeps your full text.
- **Job description match** — paste a job ad; each missing skill gets an "I have this — add" action. Skills are never auto-added: keyword stuffing fails in the interview.
- **Cover letter** — a simple rule-based generator from your builder data plus company and role. Editable, copyable, downloadable, and built only from facts you entered.
- **Example and blank starts** — "Fill an example" loads clearly editable example data; "Start blank" clears the form. Inline hints check email/phone format, and your name is required before export.

## Saved tab, database and privacy

Drafts and saved analyses are stored in a **local database on your device** (SharedPreferences JSON): multiple named CV drafts (open/edit, duplicate, delete), an autosaved in-progress draft so leaving or refreshing does not lose work, and saved analyses.

There is deliberately **no cloud API and no cloud database**. CVs are private; a cloud store would need accounts, uploads and a server, and would break the free, offline promise. The honest trade-off: clearing browser or site data deletes drafts, so export the PDF/TXT for anything you must keep. Dark mode is available from the app bar and the choice is remembered on the device.

## How the score works

The six maxima total exactly 100.

| Part | Points | What earns them |
|---|---|---|
| Contact info | 15 | Email, phone number, LinkedIn/GitHub link |
| Sections | 25 | Summary, Experience/Projects, Education, Skills |
| Skills found | 25 | Skills detected from a curated checklist (full marks at 10) |
| Quantified results | 15 | Numbers behind achievements (users, %, Rs.) — 3 points each, up to five |
| Action verbs | 10 | Built, developed, launched, improved… |
| Format | 10 | Bullet points and a 250–900 word length |

## Tech

- Flutter + Dart, Clean Architecture (core / features / data / domain / presentation)
- `file_picker` for `.txt` / `.pdf` import and PDF/TXT download, `shared_preferences` for the local database (drafts, autosave, saved analyses, theme)
- Pure-Dart PDF text extractor (Flate inflation via the `archive` package — `dart:io` zlib is not available on web — `Tj`/`TJ`/hex strings) and a pure-Dart PDF writer (A4, Helvetica, selectable text, multi-page) — no native dependency, no new packages, works on web and mobile
- Tests: `flutter test` (analyzer rules, PDF extractor and writer round-trip, builder text/JD match/drafts, widget flows at 390px and 1280px)

## Getting started

```bash
flutter pub get
flutter run -d chrome   # or: flutter run
flutter test
```

## Roadmap

- Urdu suggestions alongside English
- More templates within the same ATS-safe rules

## Status

v0.3.0 — "Make my CV best": upload/paste/analyse a CV and one tap rebuilds it in ATS format. Full section parser (experience/projects/education entries with dates and bullets, skills section tokens plus detected skills, certifications, languages, city; ALL-CAPS/colon/inline headings; heading-less CVs handled without dropping text), safe-fixes improver (standard headings, contact at top, summary from existing facts when missing/generic, grouped skills, action-verb bullet rewrites, normalised dates/links), before/after score with "What was fixed" and "Still to fix" lists in the builder, job-description missing skills reported never auto-added, saved analyses offer it too. Nothing is invented.

v0.2.1 — visual fixes from the live check: selected template/accent/skill chips now show white text on teal (the selected label was hard to read), and entry headings in the builder no longer touch the floating field label below them.

v0.2.0 — colours and dark mode (navy/teal system, band-coloured scores, category skill chips, visible borders, persisted dark theme); score fixed so the six maxima total exactly 100 (Skills 25, Quantified 15); free ATS CV builder (form, live preview and score, checklist, three templates, four accents, PDF/TXT/copy export, ATS parser preview); job-description match in Analyse and Build; nine roles and an expanded skill checklist; saved CV drafts with autosave in the local database; Analyse → Build bridge; cover-letter generator; bullet help.

v0.1.2 — contrast and width fix: deeper warm background, white cards with visible borders, ink app bar, content column widened to 980px on laptop.

v0.1.1 — visual pass: paper-and-ink theme with one toned redline accent on the score and urgent fixes, quieter chrome, tabular score figures. No scoring or import changes.

v0.1.0 — first working release. The analysis is rule-based by design; there is no AI model behind it, and the README will say so until one is genuinely wired in.
