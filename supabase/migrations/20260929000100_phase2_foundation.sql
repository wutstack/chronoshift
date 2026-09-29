-- ChronoShift remote schema. Drift v7 is the canonical application model.
create extension if not exists pgtap with schema extensions;

create or replace function public.set_server_updated_at()
returns trigger language plpgsql set search_path = '' as $$
begin
  new.server_updated_at = clock_timestamp();
  return new;
end;
$$;

create or replace function public.enforce_lww()
returns trigger language plpgsql set search_path = '' as $$
begin
  -- Referential actions such as the Project FK's ON DELETE SET NULL run as
  -- nested trigger updates. They must not be cancelled by client-clock LWW.
  if pg_trigger_depth() > 1 then
    return new;
  end if;
  if new.updated_at <= old.updated_at then
    return null;
  end if;
  return new;
end;
$$;

create table public.projects (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 120),
  color text not null,
  start_date date,
  end_date date,
  created_at timestamptz not null,
  updated_at timestamptz not null,
  deleted_at timestamptz,
  sync_pending boolean not null default true,
  server_updated_at timestamptz not null default clock_timestamp(),
  constraint projects_date_range check (start_date is null or end_date is null or end_date >= start_date),
  constraint projects_id_user_unique unique (id, user_id)
);

create table public.tasks (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  project_id uuid,
  title text not null check (char_length(title) between 1 and 200),
  done boolean not null default false,
  start_date date,
  end_date date,
  detail text not null default '',
  note text not null default '',
  created_at timestamptz not null,
  updated_at timestamptz not null,
  deleted_at timestamptz,
  sync_pending boolean not null default true,
  server_updated_at timestamptz not null default clock_timestamp(),
  constraint tasks_date_range check (start_date is null or end_date is null or end_date >= start_date),
  constraint tasks_project_same_owner foreign key (project_id, user_id)
    references public.projects(id, user_id) on delete set null (project_id)
);

create table public.events (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  project_id uuid,
  title text not null check (char_length(title) between 1 and 200),
  event_date date not null,
  start_time time not null,
  end_time time not null,
  kind text not null check (kind in ('online', 'onsite')),
  meeting_link text not null default '',
  travel_minutes integer not null default 30 check (travel_minutes >= 0),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  deleted_at timestamptz,
  sync_pending boolean not null default true,
  server_updated_at timestamptz not null default clock_timestamp(),
  constraint events_time_range check (end_time >= start_time),
  constraint events_project_same_owner foreign key (project_id, user_id)
    references public.projects(id, user_id) on delete set null (project_id)
);

create table public.subscriptions (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 200),
  category text not null check (category in ('entertain','music','work','cloud','fitness','learn','other')),
  billing_cycle text not null check (billing_cycle in ('daily','monthly','yearly')),
  price double precision not null check (price >= 0),
  currency text not null default 'THB',
  next_billing_date date not null,
  payment text not null default '',
  account text not null default '',
  auto_renew boolean not null default true,
  note text not null default '',
  status text not null check (status in ('active','cancelled')),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  deleted_at timestamptz,
  sync_pending boolean not null default true,
  server_updated_at timestamptz not null default clock_timestamp()
);

create index projects_user_created_idx on public.projects(user_id, created_at);
create index tasks_user_created_idx on public.tasks(user_id, created_at);
create index events_user_date_start_created_idx on public.events(user_id, event_date, start_time, created_at);
create index subscriptions_user_created_idx on public.subscriptions(user_id, created_at);

do $$
declare table_name text;
begin
  foreach table_name in array array['projects','tasks','events','subscriptions'] loop
    execute format('create trigger %I_lww before update on public.%I for each row execute function public.enforce_lww()', table_name, table_name);
    execute format('create trigger %I_server_updated_at before insert or update on public.%I for each row execute function public.set_server_updated_at()', table_name, table_name);
    execute format('alter table public.%I enable row level security', table_name);
    execute format('create policy %I_select_own on public.%I for select to authenticated using ((select auth.uid()) = user_id)', table_name, table_name);
    execute format('create policy %I_insert_own on public.%I for insert to authenticated with check ((select auth.uid()) = user_id)', table_name, table_name);
    execute format('create policy %I_update_own on public.%I for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id)', table_name, table_name);
    execute format('create policy %I_delete_own on public.%I for delete to authenticated using ((select auth.uid()) = user_id)', table_name, table_name);
  end loop;
end
$$;

revoke all on public.projects, public.tasks, public.events, public.subscriptions from anon;
revoke all on public.projects, public.tasks, public.events, public.subscriptions from authenticated;
grant select, insert, update on public.projects, public.tasks, public.events, public.subscriptions to authenticated;

create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from auth.users where id = auth.uid();
end;
$$;

revoke all on function public.delete_my_account() from public;
revoke all on function public.delete_my_account() from anon;
grant execute on function public.delete_my_account() to authenticated;
