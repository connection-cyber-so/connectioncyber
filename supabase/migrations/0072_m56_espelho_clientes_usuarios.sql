-- 0072 · M56-G1 · Espelho NDP: fundação, clientes e usuários
-- Origem: NDP 0003 (customers, campaigns), 0004/0005/0009 (profiles), 0005 (audit_log),
--         0006 (addresses), 0016/0029/0050 (colunas de customers), 0024 (sellers),
--         0059 (corporate_accounts, corporate_buyers).
-- Mapa: docs/m56/G1-MAPA-ESPELHO.md. Decisões aplicadas: D15, 4.1, 4.3, 4.4.
--   * Equipe em varejo_profiles: o TESTE já tem public.profiles (4.1), que não é tocada.
--   * A mesma pessoa pode estar em várias empresas (4.3): unicidade sempre com tenant_id.
--   * Numeração por empresa em varejo_numeracao (4.4): substitui as sequências globais da NDP.
--   * Toda regra de equipe passa por varejo_tem_papel(tenant, papéis): compara a empresa.
-- Escrita: só service_role (padrão da NDP). authenticated só lê o que a policy deixa.
-- Não altera tenants, users, profiles nem erp_*.

begin;

-- 1) Equipe da loja -----------------------------------------------------------
create table public.varejo_profiles (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  user_id uuid not null references auth.users(id) on delete cascade,
  email text not null,
  full_name text,
  role text not null default 'operador'
    check (role in ('master', 'gerente', 'operador', 'vendedor', 'fornecedor', 'revenda')),
  status text not null default 'ativo'
    check (status in ('ativo', 'inativo', 'pendente')),
  created_at timestamptz not null default now(),
  constraint varejo_profiles_tenant_user_key unique (tenant_id, user_id)
);

create index idx_varejo_profiles_user on public.varejo_profiles (user_id);
create index idx_varejo_profiles_tenant_role on public.varejo_profiles (tenant_id, role);

comment on table public.varejo_profiles is
  'Equipe do varejo por empresa (espelho NDP profiles, 0004). Uma linha por (empresa, usuário): a mesma pessoa pode trabalhar em mais de uma loja (decisão 4.3 da M56-G1).';

-- 2) Regra única de acesso da equipe -----------------------------------------
-- Usada por todas as policies de equipe do espelho. Compara SEMPRE a empresa.
create function public.varejo_tem_papel(p_tenant uuid, p_papeis text[])
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
      from public.varejo_profiles p
     where p.user_id = auth.uid()
       and p.tenant_id = p_tenant
       and p.status = 'ativo'
       and p.role = any (p_papeis)
  );
$$;

comment on function public.varejo_tem_papel(uuid, text[]) is
  'true se o usuário logado é da equipe ATIVA da empresa p_tenant com um dos papéis. Base de todas as policies de equipe do espelho M56.';

revoke execute on function public.varejo_tem_papel(uuid, text[]) from public, anon;
grant execute on function public.varejo_tem_papel(uuid, text[]) to authenticated, service_role;

-- 3) Numeração por empresa (decisão 4.4) -------------------------------------
create table public.varejo_numeracao (
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  tipo text not null check (tipo in ('pedido', 'venda', 'compra', 'entrada_direta')),
  ultimo bigint not null default 0 check (ultimo >= 0),
  updated_at timestamptz not null default now(),
  primary key (tenant_id, tipo)
);

comment on table public.varejo_numeracao is
  'Último número usado por empresa e tipo. Substitui seq_pedido_numero, seq_venda_numero, seq_numero_compra e seq_entrada_direta da NDP (globais).';

create function public.varejo_proximo_numero(p_tenant uuid, p_tipo text)
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_numero bigint;
begin
  if p_tenant is null then
    raise exception 'varejo_proximo_numero: empresa obrigatória';
  end if;

  -- Trava a linha da empresa: duas vendas simultâneas não pegam o mesmo número,
  -- e um rollback devolve o número (sem buraco).
  insert into public.varejo_numeracao as n (tenant_id, tipo, ultimo, updated_at)
  values (p_tenant, p_tipo, 1, now())
  on conflict (tenant_id, tipo)
  do update set ultimo = n.ultimo + 1, updated_at = now()
  returning n.ultimo into v_numero;

  return v_numero;
end;
$$;

revoke execute on function public.varejo_proximo_numero(uuid, text) from public, anon, authenticated;
grant execute on function public.varejo_proximo_numero(uuid, text) to service_role;

-- 4) Clientes -----------------------------------------------------------------
create table public.customers (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  name text not null,
  email text not null,
  tier text not null default 'bronze' check (tier in ('bronze', 'prata', 'ouro', 'diamante')),
  points integer not null default 0,
  -- 0016
  documento text,
  ie text,
  uf text,
  -- 0029
  telefone text,
  whatsapp text,
  nascimento date,
  cep text,
  logradouro text,
  numero text,
  complemento text,
  bairro text,
  cidade text,
  observacoes text,
  limite_credito numeric(10, 2) not null default 0,
  ativo boolean not null default true,
  foto_url text,
  -- 0050, com a decisão 4.3: o login vale por empresa
  auth_user_id uuid references auth.users(id) on delete set null,
  -- substitui o e-mail fixo balcao@nuvemdepapel.com.br (mapa 3.3)
  balcao boolean not null default false,
  created_at timestamptz not null default now(),
  constraint customers_tenant_email_key unique (tenant_id, email),
  constraint customers_tenant_auth_user_key unique (tenant_id, auth_user_id),
  constraint customers_documento_check check (documento is null or documento ~ '^[0-9]{11}$|^[0-9]{14}$'),
  constraint customers_uf_check check (uf is null or uf ~ '^[A-Z]{2}$'),
  constraint customers_telefone_check check (telefone is null or telefone ~ '^[0-9]{10,11}$'),
  constraint customers_whatsapp_check check (whatsapp is null or whatsapp ~ '^[0-9]{11}$'),
  constraint customers_cep_check check (cep is null or cep ~ '^[0-9]{8}$'),
  constraint customers_limite_credito_check check (limite_credito >= 0)
);

create index idx_customers_tenant on public.customers (tenant_id);
create unique index customers_um_balcao_por_empresa on public.customers (tenant_id) where balcao;

comment on column public.customers.balcao is
  'Cliente "consumidor balcão" da empresa (um por empresa). Substitui a busca por e-mail fixo da NDP.';

create table public.campaigns (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  name text not null,
  status text not null default 'ativa' check (status in ('ativa', 'agendada', 'encerrada')),
  info text,
  starts_at timestamptz,
  created_at timestamptz not null default now()
);

create index idx_campaigns_tenant on public.campaigns (tenant_id);

-- 5) Endereços do comprador (0006) --------------------------------------------
create table public.addresses (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  user_id uuid not null references auth.users(id) on delete cascade,
  recipient_name text not null,
  cep text not null,
  logradouro text not null,
  numero text not null,
  complemento text,
  bairro text not null,
  cidade text not null,
  uf text not null check (uf ~ '^[A-Z]{2}$'),
  created_at timestamptz not null default now()
);

create index idx_addresses_user on public.addresses (user_id, created_at desc);
create index idx_addresses_tenant_user on public.addresses (tenant_id, user_id);

-- 6) Auditoria (0005) ---------------------------------------------------------
create table public.audit_log (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  actor_user_id uuid,
  action text not null,
  entity text not null,
  entity_id uuid,
  before jsonb,
  after jsonb,
  created_at timestamptz not null default now()
);

create index idx_audit_log_tenant_created on public.audit_log (tenant_id, created_at desc);

-- 7) Vendedores (0024) --------------------------------------------------------
create table public.sellers (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  name text not null,
  email text,
  documento text,
  telefone text,
  ativo boolean not null default true,
  commission_pct numeric not null default 0,
  meta numeric not null default 0,
  profile_id uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint sellers_commission_pct_check check (commission_pct >= 0 and commission_pct <= 100),
  constraint sellers_meta_check check (meta >= 0),
  constraint sellers_documento_check check (documento is null or documento ~ '^[0-9]{11}$|^[0-9]{14}$')
);

create unique index sellers_tenant_id_name_key on public.sellers (tenant_id, name);
create index idx_sellers_tenant_ativo on public.sellers (tenant_id, ativo);

comment on table public.sellers is
  'Vendedores por empresa (nome, contato, comissão e meta). Separado de varejo_profiles: vendedor pode não ter login.';

-- 8) Corporativo (0059) -------------------------------------------------------
create table public.corporate_accounts (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  customer_id uuid not null unique references public.customers(id) on delete restrict,
  razao_social text not null check (char_length(razao_social) between 3 and 160),
  cnpj text not null check (cnpj ~ '^[0-9]{14}$'),
  status text not null default 'pendente'
    check (status in ('pendente', 'ativa', 'bloqueada', 'recusada')),
  limite_credito numeric(12, 2) not null default 0 check (limite_credito >= 0),
  prazo_dias integer not null default 0 check (prazo_dias between 0 and 120),
  motivo text check (motivo is null or char_length(motivo) <= 500),
  aprovado_em timestamptz,
  aprovado_por uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint corporate_accounts_tenant_cnpj_key unique (tenant_id, cnpj),
  constraint corporate_accounts_ativa_aprovada check (status <> 'ativa' or aprovado_em is not null)
);

create index idx_corporate_accounts_status on public.corporate_accounts (tenant_id, status, created_at desc);

create table public.corporate_buyers (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  account_id uuid not null references public.corporate_accounts(id) on delete cascade,
  auth_user_id uuid not null references auth.users(id) on delete cascade,
  papel text not null default 'comprador' check (papel in ('comprador', 'financeiro', 'admin')),
  ativo boolean not null default true,
  created_at timestamptz not null default now(),
  constraint corporate_buyers_tenant_auth_user_key unique (tenant_id, auth_user_id)
);

create index idx_corporate_buyers_account on public.corporate_buyers (account_id);

comment on table public.corporate_buyers is
  'Logins de uma conta corporativa (comprador|financeiro|admin). Um login por empresa: a mesma pessoa pode comprar para outra loja (decisão 4.3).';

-- 9) RLS ----------------------------------------------------------------------
alter table public.varejo_profiles enable row level security;
alter table public.varejo_numeracao enable row level security;
alter table public.customers enable row level security;
alter table public.campaigns enable row level security;
alter table public.addresses enable row level security;
alter table public.audit_log enable row level security;
alter table public.sellers enable row level security;
alter table public.corporate_accounts enable row level security;
alter table public.corporate_buyers enable row level security;

-- customers, campaigns e varejo_numeracao: sem policy = só service_role (igual à NDP).

create policy varejo_profiles_le_proprio on public.varejo_profiles
  for select to authenticated
  using (user_id = auth.uid());

create policy varejo_profiles_gestao_le on public.varejo_profiles
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente']));

create policy addresses_le_proprio on public.addresses
  for select to authenticated using (user_id = auth.uid());
create policy addresses_insere_proprio on public.addresses
  for insert to authenticated with check (user_id = auth.uid());
create policy addresses_atualiza_proprio on public.addresses
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy addresses_apaga_proprio on public.addresses
  for delete to authenticated using (user_id = auth.uid());

create policy audit_log_gestao_le on public.audit_log
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente']));

create policy sellers_gestao_le on public.sellers
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente']));

create policy corporate_accounts_comprador_ou_gestao_le on public.corporate_accounts
  for select to authenticated
  using (
    exists (select 1 from public.corporate_buyers b
             where b.account_id = corporate_accounts.id
               and b.tenant_id = corporate_accounts.tenant_id
               and b.auth_user_id = auth.uid()
               and b.ativo)
    or public.varejo_tem_papel(tenant_id, array['master', 'gerente'])
  );

create policy corporate_buyers_proprio_ou_gestao_le on public.corporate_buyers
  for select to authenticated
  using (
    auth_user_id = auth.uid()
    or public.varejo_tem_papel(tenant_id, array['master', 'gerente'])
  );

-- 10) Privilégios -------------------------------------------------------------
revoke all on public.varejo_profiles, public.varejo_numeracao, public.customers, public.campaigns,
  public.addresses, public.audit_log, public.sellers, public.corporate_accounts, public.corporate_buyers
  from anon, authenticated;

grant select on public.varejo_profiles, public.audit_log, public.sellers,
  public.corporate_accounts, public.corporate_buyers
  to authenticated;
grant select, insert, update, delete on public.addresses to authenticated;

grant all on public.varejo_profiles, public.varejo_numeracao, public.customers, public.campaigns,
  public.addresses, public.audit_log, public.sellers, public.corporate_accounts, public.corporate_buyers
  to service_role;

commit;
