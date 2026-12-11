-- Simula o minimo do ambiente Supabase para testar migrations no PGlite.
-- Nao vai para nenhum banco real.

create role anon nologin;
create role authenticated nologin;
create role service_role nologin bypassrls;

create schema auth;
create table auth.users (
  id uuid primary key,
  email text,
  email_confirmed_at timestamptz,
  raw_user_meta_data jsonb not null default '{}'::jsonb
);

create function auth.uid() returns uuid
language sql stable
as $$
  select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid
$$;

grant usage on schema auth to anon, authenticated, service_role;
grant execute on function auth.uid() to anon, authenticated, service_role;

-- privilegios padrao que o Supabase concede no schema public
grant usage on schema public to anon, authenticated, service_role;
alter default privileges in schema public grant all on tables to anon, authenticated, service_role;

-- Minimo da plataforma ConnectionCyber de que a 0070 depende (0001, 0018 e 0045).
-- O handle_new_user real (0045) e carregado do arquivo pelo teste.
create table public.roles (
  id uuid primary key default gen_random_uuid(),
  nome text unique not null
);
create table public.users (
  id uuid primary key references auth.users (id) on delete cascade,
  nome text not null,
  email text unique not null,
  tenant_id uuid
);
create table public.user_roles (
  user_id uuid not null references public.users (id) on delete cascade,
  role_id uuid not null references public.roles (id) on delete cascade,
  primary key (user_id, role_id)
);
insert into public.roles (nome) values ('admin'), ('suporte'), ('cliente');

alter table public.users enable row level security;
alter table public.roles enable row level security;
alter table public.user_roles enable row level security;
create policy users_select_self on public.users for select to authenticated using (id = (select auth.uid()));
revoke all on table public.users, public.roles, public.user_roles from anon, authenticated;
grant select on table public.users to authenticated;
grant update (nome) on table public.users to authenticated;

-- Minimo de public.tenants (0002 + cnpj da 0005) para a 0071 (contratos ligados a empresas).
create table public.tenants (
  id uuid primary key default gen_random_uuid(),
  nome text not null,
  slug text unique not null,
  cnpj text unique,
  ativo boolean not null default true,
  created_at timestamptz not null default now()
);
