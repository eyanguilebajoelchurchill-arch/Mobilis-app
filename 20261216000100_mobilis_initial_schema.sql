-- MOBILIS initial schema. Apply only to a dedicated MOBILIS Supabase project.
create extension if not exists pgcrypto;

create type public.app_role as enum ('customer','driver','courier','operations','property_agent','property_owner','finance','support','admin','super_admin');
create type public.service_kind as enum ('transport','delivery','property');
create type public.request_status as enum ('draft','pending','confirmed','assigned','in_progress','completed','cancelled','disputed');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  phone text,
  avatar_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table public.user_roles (
  user_id uuid not null references auth.users(id) on delete cascade,
  role public.app_role not null default 'customer',
  created_at timestamptz not null default now(),
  primary key(user_id, role)
);
create table public.vehicles (
  id uuid primary key default gen_random_uuid(),
  label text not null,
  category text not null check(category in ('moto','voiture','transport')),
  registration_number text unique,
  ownership text not null default 'mobilis_owned' check(ownership in ('mobilis_owned','leased')),
  status text not null default 'pending' check(status in ('pending','available','assigned','maintenance','inactive')),
  created_at timestamptz not null default now()
);
create table public.ride_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id),
  contact_name text not null,
  phone text not null,
  pickup_address text not null,
  dropoff_address text not null,
  details text,
  status public.request_status not null default 'pending',
  estimated_price numeric(12,2),
  payment_method text,
  assigned_vehicle_id uuid references public.vehicles(id),
  created_at timestamptz not null default now()
);
create table public.delivery_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id),
  contact_name text not null,
  phone text not null,
  pickup_address text not null,
  dropoff_address text not null,
  recipient_name text,
  recipient_phone text,
  package_description text,
  vehicle_preference text check(vehicle_preference in ('moto','voiture','indifferent')),
  status public.request_status not null default 'pending',
  estimated_price numeric(12,2),
  payment_method text,
  assigned_vehicle_id uuid references public.vehicles(id),
  created_at timestamptz not null default now()
);
create table public.properties (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text,
  transaction_type text not null check(transaction_type in ('location','vente','location_vente')),
  asset_origin text not null check(asset_origin in ('mobilis_owned','third_party_mandated')),
  category text,
  district text not null,
  address_private text,
  price numeric(14,2),
  price_period text,
  bedrooms integer,
  surface_m2 numeric(10,2),
  status text not null default 'draft' check(status in ('draft','pending_review','published','reserved','sold','rented','archived')),
  owner_user_id uuid references auth.users(id),
  mandate_verified boolean not null default false,
  created_at timestamptz not null default now()
);
create table public.property_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id),
  contact_name text not null,
  phone text not null,
  message text not null,
  transaction_type text not null check(transaction_type in ('Location','Vente','Location-vente','Confier un bien à MOBILIS')),
  status public.request_status not null default 'pending',
  created_at timestamptz not null default now()
);
create table public.property_visits (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id),
  requester_id uuid not null references auth.users(id),
  preferred_at timestamptz,
  message text,
  status text not null default 'pending' check(status in ('pending','confirmed','completed','cancelled')),
  created_at timestamptz not null default now()
);

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.profiles(id,full_name)
  values(new.id, coalesce(new.raw_user_meta_data->>'full_name',''))
  on conflict(id) do nothing;
  insert into public.user_roles(user_id,role) values(new.id,'customer')
  on conflict do nothing;
  return new;
end;
$$;
revoke all on function public.handle_new_user() from public, anon, authenticated;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();

alter table public.profiles enable row level security;
alter table public.user_roles enable row level security;
alter table public.vehicles enable row level security;
alter table public.ride_requests enable row level security;
alter table public.delivery_requests enable row level security;
alter table public.properties enable row level security;
alter table public.property_requests enable row level security;
alter table public.property_visits enable row level security;

create policy "profile_select_own" on public.profiles for select to authenticated using ((select auth.uid()) = id);
create policy "profile_insert_own" on public.profiles for insert to authenticated with check ((select auth.uid()) = id);
create policy "profile_update_own" on public.profiles for update to authenticated using ((select auth.uid()) = id) with check ((select auth.uid()) = id);
create policy "role_read_own" on public.user_roles for select to authenticated using ((select auth.uid()) = user_id);

create policy "ride_insert_own" on public.ride_requests for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "ride_read_own" on public.ride_requests for select to authenticated using ((select auth.uid()) = user_id);
create policy "delivery_insert_own" on public.delivery_requests for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "delivery_read_own" on public.delivery_requests for select to authenticated using ((select auth.uid()) = user_id);
create policy "property_request_insert_own" on public.property_requests for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "property_request_read_own" on public.property_requests for select to authenticated using ((select auth.uid()) = user_id);
create policy "property_visit_insert_own" on public.property_visits for insert to authenticated with check ((select auth.uid()) = requester_id);
create policy "property_visit_read_own" on public.property_visits for select to authenticated using ((select auth.uid()) = requester_id);

create policy "public_read_published_properties" on public.properties for select to anon, authenticated using (status = 'published' and (asset_origin = 'mobilis_owned' or mandate_verified = true));
create policy "vehicle_read_available_authenticated" on public.vehicles for select to authenticated using (status = 'available');

grant usage on type public.app_role, public.service_kind, public.request_status to authenticated;
grant select, insert, update on public.profiles to authenticated;
grant select on public.user_roles to authenticated;
grant insert, select on public.ride_requests, public.delivery_requests, public.property_requests, public.property_visits to authenticated;
grant select on public.properties to anon, authenticated;
grant select on public.vehicles to authenticated;
