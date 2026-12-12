-- ProxiBase single-company EV operations core.
-- Access is authenticated-only; the browser publishable key is never a substitute for a user session.
create extension if not exists pgcrypto;

create table if not exists public.branches (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  city text not null default 'Nairobi',
  country text not null default 'KE',
  created_at timestamptz not null default now()
);

create table if not exists public.riders (
  id uuid primary key default gen_random_uuid(),
  employee_code text unique,
  full_name text not null,
  phone text,
  email text,
  branch_id uuid references public.branches(id) on delete set null,
  status text not null default 'active' check (status in ('active','inactive','suspended')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.fleet_vehicles (
  id uuid primary key default gen_random_uuid(),
  vehicle_code text not null unique,
  model text not null,
  vehicle_type text not null default 'motorcycle' check (vehicle_type in ('motorcycle','scooter','cargo','car','other')),
  registration_number text unique,
  branch_id uuid references public.branches(id) on delete set null,
  rider_id uuid references public.riders(id) on delete set null,
  status text not null default 'available' check (status in ('available','on_trip','charging','maintenance','offline','retired')),
  battery_percent integer not null default 100 check (battery_percent between 0 and 100),
  latitude double precision check (latitude between -90 and 90),
  longitude double precision check (longitude between -180 and 180),
  last_seen_at timestamptz,
  commissioned_at date,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.trackers (
  id uuid primary key default gen_random_uuid(),
  device_code text not null unique,
  vehicle_id uuid unique references public.fleet_vehicles(id) on delete set null,
  status text not null default 'active' check (status in ('active','offline','faulty','unassigned')),
  signal_strength integer check (signal_strength between 0 and 100),
  firmware_version text,
  last_seen_at timestamptz,
  installed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.trips (
  id uuid primary key default gen_random_uuid(),
  trip_reference text not null unique,
  vehicle_id uuid not null references public.fleet_vehicles(id) on delete restrict,
  rider_id uuid references public.riders(id) on delete set null,
  status text not null default 'in_progress' check (status in ('scheduled','in_progress','completed','cancelled')),
  started_at timestamptz not null default now(),
  ended_at timestamptz,
  distance_km numeric(9,2),
  energy_kwh numeric(9,3),
  start_latitude double precision,
  start_longitude double precision,
  end_latitude double precision,
  end_longitude double precision,
  created_at timestamptz not null default now()
);

create table if not exists public.maintenance_orders (
  id uuid primary key default gen_random_uuid(),
  work_order text not null unique,
  vehicle_id uuid not null references public.fleet_vehicles(id) on delete restrict,
  branch_id uuid references public.branches(id) on delete set null,
  issue text not null,
  priority text not null default 'normal' check (priority in ('low','normal','high','critical')),
  status text not null default 'open' check (status in ('open','in_progress','waiting_parts','completed','cancelled')),
  assigned_to text,
  opened_at timestamptz not null default now(),
  due_at timestamptz,
  completed_at timestamptz,
  cost numeric(12,2),
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.tracker_events (
  id bigint generated always as identity primary key,
  tracker_id uuid not null references public.trackers(id) on delete cascade,
  vehicle_id uuid references public.fleet_vehicles(id) on delete set null,
  recorded_at timestamptz not null default now(),
  latitude double precision,
  longitude double precision,
  battery_percent integer check (battery_percent between 0 and 100),
  signal_strength integer check (signal_strength between 0 and 100),
  event_type text not null default 'heartbeat',
  payload jsonb not null default '{}'::jsonb
);

create index if not exists fleet_vehicles_status_idx on public.fleet_vehicles(status);
create index if not exists fleet_vehicles_branch_idx on public.fleet_vehicles(branch_id);
create index if not exists trackers_status_idx on public.trackers(status);
create index if not exists trips_vehicle_started_idx on public.trips(vehicle_id, started_at desc);
create index if not exists maintenance_orders_status_idx on public.maintenance_orders(status, due_at);
create index if not exists tracker_events_tracker_recorded_idx on public.tracker_events(tracker_id, recorded_at desc);

-- Keep updated_at current for editable operational records.
create or replace function public.set_updated_at()
returns trigger language plpgsql set search_path = '' as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists branches_set_updated_at on public.branches;
drop trigger if exists riders_set_updated_at on public.riders;
drop trigger if exists fleet_vehicles_set_updated_at on public.fleet_vehicles;
drop trigger if exists trackers_set_updated_at on public.trackers;
drop trigger if exists maintenance_orders_set_updated_at on public.maintenance_orders;
create trigger riders_set_updated_at before update on public.riders for each row execute function public.set_updated_at();
create trigger fleet_vehicles_set_updated_at before update on public.fleet_vehicles for each row execute function public.set_updated_at();
create trigger trackers_set_updated_at before update on public.trackers for each row execute function public.set_updated_at();
create trigger maintenance_orders_set_updated_at before update on public.maintenance_orders for each row execute function public.set_updated_at();

alter table public.branches enable row level security;
alter table public.riders enable row level security;
alter table public.fleet_vehicles enable row level security;
alter table public.trackers enable row level security;
alter table public.trips enable row level security;
alter table public.maintenance_orders enable row level security;
alter table public.tracker_events enable row level security;

do $$
declare table_name text;
begin
  foreach table_name in array array['branches','riders','fleet_vehicles','trackers','trips','maintenance_orders','tracker_events'] loop
    execute format('drop policy if exists %I on public.%I', 'authenticated_all_' || table_name, table_name);
    execute format('create policy %I on public.%I for all to authenticated using (auth.uid() is not null) with check (auth.uid() is not null)', 'authenticated_all_' || table_name, table_name);
    execute format('grant select, insert, update, delete on public.%I to authenticated', table_name);
  end loop;
end $$;
grant usage, select on sequence public.tracker_events_id_seq to authenticated;

-- No anonymous access to company operations. Use Supabase Auth to manage named team accounts.
revoke all on public.branches, public.riders, public.fleet_vehicles, public.trackers, public.trips, public.maintenance_orders, public.tracker_events from anon;
