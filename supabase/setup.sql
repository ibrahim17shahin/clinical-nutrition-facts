-- ============================================================================
-- Nutrition Facts app — Supabase schema
--
-- How to use:
--   1. Create a project at https://supabase.com/dashboard
--   2. Open SQL Editor → New query → paste this whole file → Run
--   3. Put the Project URL and anon key into lib/config/supabase_config.dart
--
-- The anon key is a *client-side* key: it is safe to ship inside the app
-- bundle. Row Level Security (RLS) below controls what it may do.
-- ============================================================================

create table if not exists public.patients (
  id                        text primary key,
  name                      text not null default '',
  patient_number            text not null default '',
  record_date               text not null default '',
  comments                  text not null default '',
  weight                    double precision not null default 0,
  height                    double precision not null default 0,
  age                       integer not null default 0,
  gender                    text not null default 'male',
  stress_factor             double precision not null default 1.2,
  activity_factor           double precision not null default 1.2,
  bmi                       double precision not null default 0,
  bmi_status                text not null default '',
  ideal_body_weight         double precision not null default 0,
  basal_energy_expenditure  double precision not null default 0,
  total_daily_requirements  double precision not null default 0,
  lean_body_mass            double precision not null default 0,
  fat_mass                  double precision not null default 0,
  fat_percentage            double precision not null default 0,
  total_body_water          double precision not null default 0,
  bone_mass                 double precision not null default 0,
  fluid_needs               double precision not null default 0,
  protein_needs             double precision not null default 0,
  protein_calories          double precision not null default 0,
  fat_needs                 double precision not null default 0,
  fat_calories              double precision not null default 0,
  carb_needs                double precision not null default 0,
  carb_calories             double precision not null default 0,
  created_at                timestamptz not null default now()
);

create index if not exists patients_created_at_idx on public.patients (created_at desc);

-- ---------------------------------------------------------------------------
-- Privileges for the client key
--
-- RLS policies only *filter* rows; the role also needs table-level grants
-- or every request fails with "permission denied for table patients".
-- ---------------------------------------------------------------------------
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on public.patients to anon, authenticated;

-- ---------------------------------------------------------------------------
-- Row Level Security
--
-- Reading is ADMIN-ONLY: the SELECT policy applies to the `authenticated`
-- role only, so requests made with just the publishable (anon) key are
-- denied. Signing in through the app's admin login grants `authenticated`
-- and unlocks reads.
--
-- Writing stays open (matches the app's submit-from-anywhere flow):
-- insert/update/update policies apply to `public` (anon + authenticated).
--
-- ⚠ The policies below give every signed-in user access to every row.
--   Before multiple admins exist, scope them with a `user_id` column and
--   `using (auth.uid() = user_id)`.
-- ---------------------------------------------------------------------------
alter table public.patients enable row level security;

drop policy if exists "anon can select patients" on public.patients;
drop policy if exists "admins can select patients" on public.patients;
create policy "admins can select patients"
  on public.patients for select
  to authenticated
  using (true);

drop policy if exists "anon can insert patients" on public.patients;
create policy "anon can insert patients"
  on public.patients for insert
  with check (true);

drop policy if exists "anon can update patients" on public.patients;
create policy "anon can update patients"
  on public.patients for update
  using (true)
  with check (true);

drop policy if exists "anon can delete patients" on public.patients;
create policy "anon can delete patients"
  on public.patients for delete
  using (true);
