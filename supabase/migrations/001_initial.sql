-- Quesitos: esquema inicial. Ejecutar en Supabase SQL Editor.
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text not null unique check (username ~ '^[a-z0-9_]{3,30}$'),
  role text not null default 'member' check (role in ('admin','member')),
  points integer not null default 5 check (points between 0 and 100),
  active boolean not null default true,
  created_at timestamptz not null default now()
);
create table if not exists public.polls (
  id text primary key,
  data jsonb not null,
  created_by uuid not null references public.profiles(id),
  updated_at timestamptz not null default now()
);
create table if not exists public.votes (
  user_id uuid not null references public.profiles(id) on delete cascade,
  poll_id text not null references public.polls(id) on delete cascade,
  answers jsonb not null default '[]'::jsonb,
  request_access boolean not null default false,
  updated_at timestamptz not null default now(),
  primary key(user_id,poll_id)
);
create or replace function public.is_admin() returns boolean language sql stable security definer set search_path=public as $$
  select exists(select 1 from public.profiles where id=auth.uid() and role='admin' and active=true);
$$;
create or replace function public.is_active_member() returns boolean language sql stable security definer set search_path=public as $$
  select exists(select 1 from public.profiles where id=auth.uid() and active=true);
$$;
alter table public.profiles enable row level security;
alter table public.polls enable row level security;
alter table public.votes enable row level security;
-- Cada miembro puede consultar perfiles básicos del grupo; solo admin modifica permisos/saldos.
create policy "active members read profiles" on public.profiles for select to authenticated using (public.is_active_member());
create policy "admins manage profiles" on public.profiles for update to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "members read polls" on public.polls for select to authenticated using (public.is_active_member());
create policy "admins insert polls" on public.polls for insert to authenticated with check (public.is_admin());
create policy "admins update polls" on public.polls for update to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "admins delete polls" on public.polls for delete to authenticated using (public.is_admin());
create policy "members read votes" on public.votes for select to authenticated using (public.is_active_member());
create policy "members insert own votes" on public.votes for insert to authenticated with check (user_id=auth.uid() and public.is_active_member());
create policy "members update own votes" on public.votes for update to authenticated using (user_id=auth.uid() and public.is_active_member()) with check (user_id=auth.uid() and public.is_active_member());
create policy "admins manage all votes" on public.votes for all to authenticated using (public.is_admin()) with check (public.is_admin());
-- Publicar tablas para sincronización Realtime.
alter publication supabase_realtime add table public.polls;
alter publication supabase_realtime add table public.votes;
