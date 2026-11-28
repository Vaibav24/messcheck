# MessCheck

Daily hostel mess inspection app for CEG, Anna University. Built for the mess warden.
Android · Flutter · Firebase · English + தமிழ்

## Features
**Inspectors**
- One-time login, with name / phone / role (Mess Inspector or Asst.) / mess entered on first use
- The 14-point checklist from the warden's paper form on one page, grouped by section, with big Pass / Fail buttons
- Notes on failed points, which are auto-added to the defect & corrective action table
- Auto score (x/14) and suggested rating
- Draft auto-saves on the phone, so nothing is lost if the app closes
- Locked after submit: no edits, and only one inspection per mess per morning

**Warden**
- Live dashboard of all 6 messes for any date (submitted / pending, score, rating)
- Per-mess trends: average score, satisfactory days, most-failed points, score chart
- Approve, move or remove inspectors
- Every report can be shared as a PDF that follows the paper form

**Everywhere:** EN | த switch on every screen, saved on the phone.

## Project layout
```
lib/
  data/        checklist.dart (14 points EN+TA), messes.dart (6 messes)
  l10n/        strings.dart (all UI text EN+TA + language switch)
  models/      app_user.dart, inspection.dart
  services/    db.dart (Firebase), local_store.dart (drafts), pdf_export.dart
  screens/     login, profile setup, auth gate, report view
    inspector/ home, checklist form
    warden/    dashboard, mess history, inspectors
  widgets/     shared UI bits
firestore.rules   security rules (paste into Firebase console)
```

Setup steps are in [SETUP.md](SETUP.md).
