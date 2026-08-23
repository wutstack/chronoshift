-- ============================================================
-- ChronoShift — Supabase schema + RLS (starter, runnable)
-- Run in the Supabase SQL editor, or save as a migration.
--
-- Model: PER-USER data. Every row is owned by auth.uid().
-- RLS is enabled on every table; users can only touch their own rows.
-- Tables: projects, tasks, events, subscriptions (+ keep_alive for the
-- free-tier anti-pause cron).
-- ============================================================

-- ---------- helper: auto-update updated_at ----------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- ============================================================
-- projects  (the shared axis; has a start–end range)
-- ============================================================
create table if not exists public.projects (
  id          uuid        primary key default gen_random_uuid(),
  user_id     uuid        not null references auth.users (id) on delete cascade,
  name        text        not null check (char_length(name) between 1 and 120),
  color       text        not null default 'gray',
  start_date  date,
  end_date    date,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  constraint projects_date_range
    check (start_date is null or end_date is null or end_date >= start_date)
);
create index if not exists projects_user_idx on public.projects (user_id);

drop trigger if exists projects_set_updated_at on public.projects;
create trigger projects_set_updated_at
  before update on public.projects
  for each row execute function public.set_updated_at();

-- ============================================================
-- tasks  (project_id NULL = Inbox)
-- ============================================================
create table if not exists public.tasks (
  id          uuid        primary key default gen_random_uuid(),
  user_id     uuid        not null references auth.users (id) on delete cascade,
  project_id  uuid        references public.projects (id) on delete set null,
  title       text        not null check (char_length(title) between 1 and 200),
  done        boolean     not null default false,
  start_date  date,
  end_date    date,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  constraint tasks_date_range
    check (start_date is null or end_date is null or end_date >= start_date)
);
create index if not exists tasks_user_idx        on public.tasks (user_id);
create index if not exists tasks_project_idx     on public.tasks (project_id);
create index if not exists tasks_user_dates_idx  on public.tasks (user_id, start_date, end_date);

drop trigger if exists tasks_set_updated_at on public.tasks;
create trigger tasks_set_updated_at
  before update on public.tasks
  for each row execute function public.set_updated_at();

-- ============================================================
-- events  (Time lens; online / onsite, with travel buffer)
-- ============================================================
create table if not exists public.events (
  id             uuid        primary key default gen_random_uuid(),
  user_id        uuid        not null references auth.users (id) on delete cascade,
  project_id     uuid        references public.projects (id) on delete set null,
  title          text        not null check (char_length(title) between 1 and 200),
  event_date     date        not null,
  start_time     time        not null,
  end_time       time,
  kind           text        not null default 'online' check (kind in ('online','onsite')),
  meeting_link   text,                                   -- online events
  travel_minutes integer     default 30 check (travel_minutes is null or travel_minutes >= 0), -- onsite buffer
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),
  constraint events_time_range
    check (end_time is null or end_time >= start_time)
);
create index if not exists events_user_idx       on public.events (user_id);
create index if not exists events_user_date_idx  on public.events (user_id, event_date);

drop trigger if exists events_set_updated_at on public.events;
create trigger events_set_updated_at
  before update on public.events
  for each row execute function public.set_updated_at();

-- ============================================================
-- subscriptions  (Sub lens)
-- ============================================================
create table if not exists public.subscriptions (
  id                uuid          primary key default gen_random_uuid(),
  user_id           uuid          not null references auth.users (id) on delete cascade,
  name              text          not null check (char_length(name) between 1 and 120),
  amount            numeric(12,2) not null default 0 check (amount >= 0),
  currency          text          not null default 'THB',
  billing_cycle     text          not null default 'monthly' check (billing_cycle in ('monthly','yearly')),
  next_billing_date date,
  status            text          not null default 'active' check (status in ('active','cancelled')),
  color             text,
  created_at        timestamptz   not null default now(),
  updated_at        timestamptz   not null default now()
);
create index if not exists subscriptions_user_idx on public.subscriptions (user_id);

drop trigger if exists subscriptions_set_updated_at on public.subscriptions;
create trigger subscriptions_set_updated_at
  before update on public.subscriptions
  for each row execute function public.set_updated_at();

-- ============================================================
-- Row Level Security — enable + per-user policies on every table
-- ============================================================
alter table public.projects      enable row level security;
alter table public.tasks         enable row level security;
alter table public.events        enable row level security;
alter table public.subscriptions enable row level security;

-- projects
create policy projects_select_own on public.projects for select using (auth.uid() = user_id);
create policy projects_insert_own on public.projects for insert with check (auth.uid() = user_id);
create policy projects_update_own on public.projects for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy projects_delete_own on public.projects for delete using (auth.uid() = user_id);

-- tasks
create policy tasks_select_own on public.tasks for select using (auth.uid() = user_id);
create policy tasks_insert_own on public.tasks for insert with check (auth.uid() = user_id);
create policy tasks_update_own on public.tasks for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy tasks_delete_own on public.tasks for delete using (auth.uid() = user_id);

-- events
create policy events_select_own on public.events for select using (auth.uid() = user_id);
create policy events_insert_own on public.events for insert with check (auth.uid() = user_id);
create policy events_update_own on public.events for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy events_delete_own on public.events for delete using (auth.uid() = user_id);

-- subscriptions
create policy subscriptions_select_own on public.subscriptions for select using (auth.uid() = user_id);
create policy subscriptions_insert_own on public.subscriptions for insert with check (auth.uid() = user_id);
create policy subscriptions_update_own on public.subscriptions for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy subscriptions_delete_own on public.subscriptions for delete using (auth.uid() = user_id);

-- ============================================================
-- keep_alive — tiny table the anti-pause cron reads (see README appendix)
-- ============================================================
create table if not exists public.keep_alive (
  id        smallint    primary key default 1,
  pinged_at timestamptz not null default now()
);
insert into public.keep_alive (id) values (1) on conflict (id) do nothing;

alter table public.keep_alive enable row level security;
-- the cron pings with the anon key; allow read only, no writes.
create policy keep_alive_read on public.keep_alive for select using (true);

-- ============================================================
-- Grants — required for the Data API (new explicit-grants rule, 2026)
-- ============================================================
grant usage on schema public to anon, authenticated;

grant select, insert, update, delete
  on public.projects, public.tasks, public.events, public.subscriptions
  to authenticated;

grant select on public.keep_alive to anon, authenticated;
