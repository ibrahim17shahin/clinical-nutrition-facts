# Nutrition Calculator

A Flutter app for calculating clinical nutrition requirements (BMI, basal
energy expenditure, macronutrient splits, fluid/protein needs) with PDF
report generation in **English and Arabic**, backed by an online
[Supabase](https://supabase.com) database with an offline cache.

## Features

- Patient data entry (name, number, date, weight, height, age, comments)
- Embedded configuration card: gender, activity level, stress factor
- Full nutrition calculation: BMI, ideal body weight, BEE, total daily
  requirements, lean body mass, fat mass, body water, bone mass, and
  protein/fat/carb needs with calorie splits
- Save / update / search / delete patient records
- Patient database screen with search, admin sign-in, import/export (CSV, JSON)
- PDF reports — classic and creative designs, English and Arabic
- **Online-first storage**: Supabase is the source of truth, a local box
  (Hive on desktop/mobile, SharedPreferences on web) mirrors it for offline
  use, and writes made offline are queued and replayed automatically

## Getting started

### Prerequisites

- Flutter SDK (see `pubspec.yaml` for the constraint)
- For Android/iOS/web: nothing else
- For **Windows desktop**: Visual Studio 2022 with the
  *Desktop development with C++* workload

### Run

```bash
flutter pub get
flutter run -d chrome        # web
flutter run -d windows       # desktop (needs VS toolchain)
```

### Tests & analysis

```bash
flutter test                 # 32 tests
flutter analyze              # 0 errors / 0 warnings
```

## Supabase setup (online database)

The app runs fully local out of the box. To connect it to Supabase:

1. Create a project at https://supabase.com
2. Open **SQL Editor → New query**, paste all of
   [`supabase/setup.sql`](supabase/setup.sql) and **Run**. This creates the
   `patients` table, indexes, grants, and the row-level security policies.
3. Put your credentials in [`lib/config/supabase_config.dart`](lib/config/supabase_config.dart):
   - **Project URL**: Project Settings → API → Project URL
   - **Publishable key**: Project Settings → API Keys → publishable key
     (`sb_publishable_…`) or legacy anon key (`eyJ…`)
4. Create an admin account: **Authentication → Users → + Add user**, enable
   **Auto Confirm**, and note the email/password.

### Security model

| Operation | Who |
|---|---|
| Insert / update / delete | Anyone using the app (writes are open) |
| Select (read online records) | **Signed-in admin only** (`authenticated` role) |

The Database screen shows a sign-in card for anonymous visitors; without a
session the app only serves that device's own cached records. Note that the
policies give every signed-in account access to every row — before multiple
admins exist, scope them with a `user_id` column and `auth.uid()`.

### How writes work

`OfflineFirstRepository` (in `lib/services/patient_repository.dart`):

- **Save/delete online** → written to Supabase, then mirrored locally
- **Offline** → written locally and queued in `pending_ops`
- **Next successful load** → the queue is replayed to Supabase automatically
- Saves use plain `INSERT`, falling back to `UPDATE` on duplicate key —
  *not* PostgREST `upsert()`, which is rejected by RLS because it needs read
  access to the conflicting row (reads are admin-only)

## Project structure

```
lib/
├── config/supabase_config.dart   # URL + key (placeholders until configured)
├── main.dart                     # entry point, providers, theme
├── models/                       # PatientModel, PatientRecord, NutritionResult
├── providers/
│   ├── calculation_provider.dart # form state + calculation orchestration
│   └── database_provider.dart    # CRUD, cloud sync status, admin auth
├── screens/
│   ├── home_screen.dart          # main calculator page
│   ├── database_screen.dart      # record list + search + admin sign-in
│   └── database_management_screen.dart  # CSV/JSON import & export
├── services/
│   ├── calculator_service.dart   # pure nutrition math (unit-tested)
│   ├── patient_repository.dart   # local / Supabase / offline-first repos
│   ├── storage_service.dart      # Hive (native) / SharedPreferences (web)
│   ├── pdf_service.dart          # classic PDF report
│   └── creative_pdf_service.dart # modern PDF report
├── widgets/                      # input cards, config card, actions, results
supabase/setup.sql                # schema + RLS policies (run once)
test/                             # calculator, repository, widget tests
```

## Troubleshooting

- **"permission denied for table patients"** → the `GRANT` statements from
  `setup.sql` haven't been run.
- **"new row violates row-level security policy"** on save → the INSERT
  policy is missing; re-run the policy section of `setup.sql`.
- **Orange "saved on this device" banner** → the write is queued locally and
  will sync automatically; check the console for the underlying error.
- **Windows build fails with "Unable to find suitable Visual Studio
  toolchain"** → install Visual Studio 2022 with *Desktop development with
  C++*.
