-- EVOMAC Integrated System: core schema and Row Level Security
-- Apply this file in Supabase SQL Editor while signed in as project owner.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  role text not null default 'parent' check (role in ('admin','coach','parent')),
  phone text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.athletes (
  id uuid primary key default gen_random_uuid(),
  athlete_code text unique,
  full_name text not null,
  birth_date date,
  gender text check (gender in ('L','P')),
  school text,
  level text,
  is_active boolean not null default true,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.athlete_parents (
  athlete_id uuid not null references public.athletes(id) on delete cascade,
  parent_user_id uuid not null references public.profiles(id) on delete cascade,
  relationship text,
  created_at timestamptz not null default now(),
  primary key (athlete_id, parent_user_id)
);

create table if not exists public.coach_athletes (
  athlete_id uuid not null references public.athletes(id) on delete cascade,
  coach_user_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (athlete_id, coach_user_id)
);

create table if not exists public.training_sessions (
  id uuid primary key default gen_random_uuid(),
  session_date date not null default current_date,
  start_time time,
  end_time time,
  title text not null default 'Latihan Panahan',
  location text,
  coach_user_id uuid references public.profiles(id) on delete set null,
  notes text,
  created_at timestamptz not null default now()
);

create table if not exists public.attendance (
  id uuid primary key default gen_random_uuid(),
  session_id uuid not null references public.training_sessions(id) on delete cascade,
  athlete_id uuid not null references public.athletes(id) on delete cascade,
  status text not null default 'present' check (status in ('present','permission','sick','absent')),
  notes text,
  recorded_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  unique (session_id, athlete_id)
);

create table if not exists public.arrow_scores (
  id uuid primary key default gen_random_uuid(),
  session_id uuid not null references public.training_sessions(id) on delete cascade,
  athlete_id uuid not null references public.athletes(id) on delete cascade,
  arrow_1 smallint not null check (arrow_1 between 0 and 10),
  arrow_2 smallint not null check (arrow_2 between 0 and 10),
  arrow_3 smallint not null check (arrow_3 between 0 and 10),
  arrow_4 smallint not null check (arrow_4 between 0 and 10),
  arrow_5 smallint not null check (arrow_5 between 0 and 10),
  arrow_6 smallint not null check (arrow_6 between 0 and 10),
  total_score integer generated always as (arrow_1+arrow_2+arrow_3+arrow_4+arrow_5+arrow_6) stored,
  technique_notes text,
  recorded_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  unique (session_id, athlete_id)
);

create table if not exists public.evaluations (
  id uuid primary key default gen_random_uuid(),
  athlete_id uuid not null references public.athletes(id) on delete cascade,
  session_id uuid references public.training_sessions(id) on delete set null,
  coach_user_id uuid references public.profiles(id) on delete set null,
  technique text,
  discipline text,
  focus text,
  recommendation text,
  created_at timestamptz not null default now()
);

create table if not exists public.athlete_reports (
  id uuid primary key default gen_random_uuid(),
  athlete_id uuid not null references public.athletes(id) on delete cascade,
  period_start date not null,
  period_end date not null,
  summary text,
  achievements text,
  published boolean not null default false,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  check (period_end >= period_start)
);

create table if not exists public.payments (
  id uuid primary key default gen_random_uuid(),
  athlete_id uuid not null references public.athletes(id) on delete cascade,
  amount integer not null check (amount >= 0),
  payment_date date not null default current_date,
  payment_type text not null default 'iuran',
  period_label text,
  status text not null default 'paid' check (status in ('paid','pending','void')),
  notes text,
  recorded_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);

create table if not exists public.events (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  event_date date,
  location text,
  description text,
  created_at timestamptz not null default now()
);

create table if not exists public.athlete_events (
  athlete_id uuid not null references public.athletes(id) on delete cascade,
  event_id uuid not null references public.events(id) on delete cascade,
  result text,
  notes text,
  primary key (athlete_id, event_id)
);

create or replace function public.current_user_role()
returns text language sql stable security definer
set search_path = public
as $$ select role from public.profiles where id = auth.uid() $$;

create or replace function public.is_admin()
returns boolean language sql stable security definer
set search_path = public
as $$ select coalesce(public.current_user_role() = 'admin', false) $$;

create or replace function public.can_access_athlete(target_athlete uuid)
returns boolean language sql stable security definer
set search_path = public
as $$
  select public.is_admin()
  or exists (select 1 from public.athlete_parents ap where ap.athlete_id = target_athlete and ap.parent_user_id = auth.uid())
  or exists (select 1 from public.coach_athletes ca where ca.athlete_id = target_athlete and ca.coach_user_id = auth.uid())
$$;

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, full_name, role)
  values (new.id, coalesce(new.raw_user_meta_data->>'full_name',''), 'parent')
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created_ev on auth.users;
create trigger on_auth_user_created_ev
after insert on auth.users
for each row execute procedure public.handle_new_user();

alter table public.profiles enable row level security;
alter table public.athletes enable row level security;
alter table public.athlete_parents enable row level security;
alter table public.coach_athletes enable row level security;
alter table public.training_sessions enable row level security;
alter table public.attendance enable row level security;
alter table public.arrow_scores enable row level security;
alter table public.evaluations enable row level security;
alter table public.athlete_reports enable row level security;
alter table public.payments enable row level security;
alter table public.events enable row level security;
alter table public.athlete_events enable row level security;

-- Profiles: users read their own profile; admins manage all profiles.
drop policy if exists "profiles_select_self_or_admin" on public.profiles;
create policy "profiles_select_self_or_admin" on public.profiles for select to authenticated
using (id = auth.uid() or public.is_admin());
drop policy if exists "profiles_update_self_or_admin" on public.profiles;
create policy "profiles_update_self_or_admin" on public.profiles for update to authenticated
using (id = auth.uid() or public.is_admin())
with check ((id = auth.uid() and role = public.current_user_role()) or public.is_admin());

-- Club data: admin full access; coaches/parents only linked athletes.
drop policy if exists "athletes_read_linked" on public.athletes;
create policy "athletes_read_linked" on public.athletes for select to authenticated
using (public.can_access_athlete(id));
drop policy if exists "athletes_admin_all" on public.athletes;
create policy "athletes_admin_all" on public.athletes for all to authenticated
using (public.is_admin()) with check (public.is_admin());

drop policy if exists "athlete_parents_read_linked" on public.athlete_parents;
create policy "athlete_parents_read_linked" on public.athlete_parents for select to authenticated
using (parent_user_id = auth.uid() or public.is_admin());
drop policy if exists "athlete_parents_admin_all" on public.athlete_parents;
create policy "athlete_parents_admin_all" on public.athlete_parents for all to authenticated
using (public.is_admin()) with check (public.is_admin());

drop policy if exists "coach_athletes_read_own" on public.coach_athletes;
create policy "coach_athletes_read_own" on public.coach_athletes for select to authenticated
using (coach_user_id = auth.uid() or public.is_admin());
drop policy if exists "coach_athletes_admin_all" on public.coach_athletes;
create policy "coach_athletes_admin_all" on public.coach_athletes for all to authenticated
using (public.is_admin()) with check (public.is_admin());

drop policy if exists "sessions_read_admin_coach_or_linked_parent" on public.training_sessions;
create policy "sessions_read_admin_coach_or_linked_parent" on public.training_sessions for select to authenticated
using (
  public.is_admin()
  or coach_user_id = auth.uid()
  or exists (select 1 from public.attendance a where a.session_id = training_sessions.id and public.can_access_athlete(a.athlete_id))
);
drop policy if exists "sessions_coach_insert" on public.training_sessions;
create policy "sessions_coach_insert" on public.training_sessions for insert to authenticated
with check (public.is_admin() or (public.current_user_role() = 'coach' and coach_user_id = auth.uid()));
drop policy if exists "sessions_coach_update" on public.training_sessions;
create policy "sessions_coach_update" on public.training_sessions for update to authenticated
using (public.is_admin() or (public.current_user_role() = 'coach' and coach_user_id = auth.uid()))
with check (public.is_admin() or (public.current_user_role() = 'coach' and coach_user_id = auth.uid()));
drop policy if exists "sessions_admin_delete" on public.training_sessions;
create policy "sessions_admin_delete" on public.training_sessions for delete to authenticated using (public.is_admin());

drop policy if exists "attendance_read_linked" on public.attendance;
create policy "attendance_read_linked" on public.attendance for select to authenticated
using (public.can_access_athlete(athlete_id));
drop policy if exists "attendance_staff_insert" on public.attendance;
create policy "attendance_staff_insert" on public.attendance for insert to authenticated
with check (public.is_admin() or (public.current_user_role() = 'coach' and exists (select 1 from public.training_sessions s where s.id = session_id and s.coach_user_id = auth.uid()) and exists (select 1 from public.coach_athletes ca where ca.athlete_id = attendance.athlete_id and ca.coach_user_id = auth.uid())));
drop policy if exists "attendance_staff_update" on public.attendance;
create policy "attendance_staff_update" on public.attendance for update to authenticated
using (public.is_admin() or (public.current_user_role() = 'coach' and exists (select 1 from public.training_sessions s where s.id = session_id and s.coach_user_id = auth.uid())))
with check (public.is_admin() or (public.current_user_role() = 'coach' and exists (select 1 from public.training_sessions s where s.id = session_id and s.coach_user_id = auth.uid())));

drop policy if exists "scores_read_linked" on public.arrow_scores;
create policy "scores_read_linked" on public.arrow_scores for select to authenticated using (public.can_access_athlete(athlete_id));
drop policy if exists "scores_staff_insert" on public.arrow_scores;
create policy "scores_staff_insert" on public.arrow_scores for insert to authenticated
with check (public.is_admin() or (public.current_user_role() = 'coach' and exists (select 1 from public.training_sessions s where s.id = session_id and s.coach_user_id = auth.uid()) and exists (select 1 from public.coach_athletes ca where ca.athlete_id = arrow_scores.athlete_id and ca.coach_user_id = auth.uid())));
drop policy if exists "scores_staff_update" on public.arrow_scores;
create policy "scores_staff_update" on public.arrow_scores for update to authenticated
using (public.is_admin() or (public.current_user_role() = 'coach' and exists (select 1 from public.training_sessions s where s.id = session_id and s.coach_user_id = auth.uid())))
with check (public.is_admin() or (public.current_user_role() = 'coach' and exists (select 1 from public.training_sessions s where s.id = session_id and s.coach_user_id = auth.uid())));

drop policy if exists "evaluations_read_linked" on public.evaluations;
create policy "evaluations_read_linked" on public.evaluations for select to authenticated using (public.can_access_athlete(athlete_id));
drop policy if exists "evaluations_staff_manage" on public.evaluations;
create policy "evaluations_staff_manage" on public.evaluations for all to authenticated
using (public.is_admin() or (public.current_user_role() = 'coach' and coach_user_id = auth.uid() and exists (select 1 from public.coach_athletes ca where ca.athlete_id = evaluations.athlete_id and ca.coach_user_id = auth.uid())))
with check (public.is_admin() or (public.current_user_role() = 'coach' and coach_user_id = auth.uid() and exists (select 1 from public.coach_athletes ca where ca.athlete_id = athlete_reports.athlete_id and ca.coach_user_id = auth.uid())));

drop policy if exists "reports_read_published_linked" on public.athlete_reports;
create policy "reports_read_published_linked" on public.athlete_reports for select to authenticated
using ((published and public.can_access_athlete(athlete_id)) or public.is_admin());
drop policy if exists "reports_staff_manage" on public.athlete_reports;
create policy "reports_staff_manage" on public.athlete_reports for all to authenticated
using (public.is_admin() or (public.current_user_role() = 'coach' and exists (select 1 from public.coach_athletes ca where ca.athlete_id = athlete_id and ca.coach_user_id = auth.uid())))
with check (public.is_admin() or (public.current_user_role() = 'coach' and exists (select 1 from public.coach_athletes ca where ca.athlete_id = athlete_id and ca.coach_user_id = auth.uid())));

drop policy if exists "payments_read_linked" on public.payments;
create policy "payments_read_linked" on public.payments for select to authenticated using (public.can_access_athlete(athlete_id));
drop policy if exists "payments_admin_manage" on public.payments;
create policy "payments_admin_manage" on public.payments for all to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "events_read_authenticated" on public.events;
create policy "events_read_authenticated" on public.events for select to authenticated using (true);
drop policy if exists "events_admin_manage" on public.events;
create policy "events_admin_manage" on public.events for all to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "athlete_events_read_linked" on public.athlete_events;
create policy "athlete_events_read_linked" on public.athlete_events for select to authenticated using (public.can_access_athlete(athlete_id));
drop policy if exists "athlete_events_admin_manage" on public.athlete_events;
create policy "athlete_events_admin_manage" on public.athlete_events for all to authenticated using (public.is_admin()) with check (public.is_admin());

grant usage on schema public to authenticated;
grant select, insert, update, delete on all tables in schema public to authenticated;
