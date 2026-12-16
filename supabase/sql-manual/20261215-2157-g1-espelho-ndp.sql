-- PROJETO: connectioncyber-staging
-- AMBIENTE: TESTE
-- BANCO: ozvylnaipubrmaadikvk
-- ABRIR EM: https://supabase.com/dashboard/project/ozvylnaipubrmaadikvk/sql/new
--
-- M56 G1 - Espelho NDP para a Mania de Modas: migrations 0072 a 0078 numa transacao so.
-- Gerado a partir dos arquivos de supabase\migrations, supabase\preflight e supabase\verification
-- (SHA-256 de cada um no fim deste cabecalho). Nao editar a mao: gerar de novo.
-- Ordem: para cada migration, preflight -> migration -> verificacao.
-- Se qualquer preflight ou verificacao falhar, da erro e NADA fica gravado (rollback automatico).
-- Rodar uma vez so. Se rodar de novo, o preflight 0072 recusa (tabelas ja existem) e nada muda.
-- Nao cria empresa nem dado de empresa: varejo_preparar_empresa vem no arquivo do passo 6.
-- Resultado esperado no fim: uma tabela com 7 linhas (0072 a 0078), todas com falhas = 0.
--
-- SHA-256 ef10a39710c96559982ab54f47026adb25c1af5e7d3611219ada6324b8c97249  supabase\preflight\0072_m56_espelho_clientes_usuarios_preflight.sql
-- SHA-256 941593488ddc9b89760fada79308f039213458e247ba4c007df1ec0b128f2670  supabase\migrations\0072_m56_espelho_clientes_usuarios.sql
-- SHA-256 1ac7ceaf427f0e7bebf6e3da2e6b7a143165d2342ab100386e503df59f74c72e  supabase\verification\m56_0072_post_apply.sql
-- SHA-256 262c4c4e2ec792014071ec3b90fc57efbaee9ef8b34da52a076c9d709746cf01  supabase\preflight\0073_m56_espelho_catalogo_estoque_preflight.sql
-- SHA-256 edc4f76c68ac75f59ae2d4d991970fbd639bbfae407edf7c74aade63688b37f6  supabase\migrations\0073_m56_espelho_catalogo_estoque.sql
-- SHA-256 3cfdc3b2442a6560c89d77c0543889cd4a88e4004d09a643fcefa9a29b20a441  supabase\verification\m56_0073_post_apply.sql
-- SHA-256 1bea8492e626221b6a8813b3183cc243cbc054646c7954ad92458e7e69361087  supabase\preflight\0074_m56_espelho_financeiro_preflight.sql
-- SHA-256 7f96f060028fae6356c6c1583262b670f91adfe409afa6e6689d3abbb8320e4d  supabase\migrations\0074_m56_espelho_financeiro.sql
-- SHA-256 31cc6ce4154f579cb4644dc1be8220002cd67955cb3a5e5c8a8332b3e70ee65d  supabase\verification\m56_0074_post_apply.sql
-- SHA-256 cafe655a3224c877829fe9dfcfcbf8e6967d07e0850bae7f3b518602ff959ae7  supabase\preflight\0075_m56_espelho_pedidos_checkout_preflight.sql
-- SHA-256 dcf2063ba23923027b3d13d52ea96852225f7a2535aaa8bcca748ce2993f7ca4  supabase\migrations\0075_m56_espelho_pedidos_checkout.sql
-- SHA-256 b14400c584cd44142bf9f9ca639e77ba11605447a35efea9c2ebd744b0dc1033  supabase\verification\m56_0075_post_apply.sql
-- SHA-256 cddbbc7684112851150ab86c1da6d0ec884965a49a4b38ca38bd0fe42456cd82  supabase\preflight\0076_m56_espelho_compras_fiscal_preflight.sql
-- SHA-256 2c608a59d315704648117daa9f06343bb567d5d2a9f0815524d670a190349175  supabase\migrations\0076_m56_espelho_compras_fiscal.sql
-- SHA-256 0890b6f485ad7f474a7ab00b040205030a5f8daeec5c927d9cce4f4d2f04a653  supabase\verification\m56_0076_post_apply.sql
-- SHA-256 248d8d41491bc01b4cfd946931c68809a6133f27b2c8f84879e97096e69f20b1  supabase\preflight\0077_m56_espelho_logistica_marketing_preflight.sql
-- SHA-256 819e6ec235d9ca4c9400d9c625b501d03743f6f64405e37af1f72e83d6a50e0e  supabase\migrations\0077_m56_espelho_logistica_marketing.sql
-- SHA-256 558a35e4931b5ae3b2bfcf1e4ab89d955248a8b3a89dc190ad0ff27abcbba569  supabase\verification\m56_0077_post_apply.sql
-- SHA-256 660b866a26ccc58934d558c83dcc8574b4f5ec6b8eb2a33c030d8eb8a77e7ecc  supabase\preflight\0078_m56_espelho_preparar_empresa_preflight.sql
-- SHA-256 b82fff51c738cb85e0dfd9a07d4abe092bc17764108018f3816a5c74daa56cf9  supabase\migrations\0078_m56_espelho_preparar_empresa.sql
-- SHA-256 8396f12c0d1d9331cdc5489541b9c8757d9553ec135e0285a276c467f640f337  supabase\verification\m56_0078_post_apply.sql

begin;
create temp table g1_verificacao (migration text, checagem text, ok boolean) on commit preserve rows;

-- ======================================================================================
-- 0072
-- ======================================================================================

-- preflight 0072
-- PREFLIGHT 0072 · M56-G1 · Espelho NDP: clientes e usuários
-- Somente leitura. Rodar antes de aplicar 0072 (estado 0071).
-- Sem exceção = pronto para aplicar.

do $$
declare
  v_existentes text;
begin
  if to_regclass('public.tenants') is null then
    raise exception 'PREFLIGHT 1 FALHOU: public.tenants não existe';
  end if;
  if to_regclass('auth.users') is null then
    raise exception 'PREFLIGHT 2 FALHOU: auth.users não existe';
  end if;

  select string_agg(c.relname, ', ' order by c.relname)
    into v_existentes
    from pg_class c
    join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'public'
     and c.relname = any (array[
       'varejo_profiles', 'varejo_numeracao', 'customers', 'campaigns', 'addresses',
       'audit_log', 'sellers', 'corporate_accounts', 'corporate_buyers',
       'customers_um_balcao_por_empresa', 'idx_customers_tenant', 'idx_campaigns_tenant',
       'idx_addresses_user', 'idx_audit_log_tenant_created', 'idx_corporate_accounts_status',
       'idx_corporate_buyers_account', 'sellers_tenant_id_name_key', 'idx_sellers_tenant_ativo'
     ]);
  if v_existentes is not null then
    raise exception 'PREFLIGHT 3 FALHOU: já existem no schema public: %', v_existentes;
  end if;

  if exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
              where n.nspname = 'public'
                and p.proname in ('varejo_tem_papel', 'varejo_proximo_numero')) then
    raise exception 'PREFLIGHT 4 FALHOU: função varejo_tem_papel ou varejo_proximo_numero já existe';
  end if;

  raise notice 'PREFLIGHT 0072 OK';
end;
$$;

-- migration 0072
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

-- (begin do arquivo original: a transacao e a deste arquivo)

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

-- (commit do arquivo original: a transacao e a deste arquivo)

-- verificacao 0072
insert into g1_verificacao (migration, checagem, ok)
select '0072', v.checagem, v.ok from (
-- VERIFICAÇÃO PÓS-APLICAÇÃO 0072 · M56-G1 · Espelho NDP: clientes e usuários
-- Somente leitura. Cada linha deve sair com ok = true.

with esperadas(nome) as (
  values ('varejo_profiles'), ('varejo_numeracao'), ('customers'), ('campaigns'), ('addresses'),
         ('audit_log'), ('sellers'), ('corporate_accounts'), ('corporate_buyers')
)
select 'tabela ' || e.nome || ' existe com RLS' as checagem,
       coalesce(c.relrowsecurity, false) as ok
  from esperadas e
  left join pg_class c
    on c.relname = e.nome
   and c.relnamespace = 'public'::regnamespace
   and c.relkind = 'r'

union all
select 'toda tabela da 0072 tem tenant_id not null com FK para tenants',
       count(*) = 9
  from pg_constraint k
  join pg_class c on c.oid = k.conrelid
 where c.relnamespace = 'public'::regnamespace
   and c.relname in ('varejo_profiles', 'varejo_numeracao', 'customers', 'campaigns', 'addresses',
                     'audit_log', 'sellers', 'corporate_accounts', 'corporate_buyers')
   and k.contype = 'f'
   and k.confrelid = 'public.tenants'::regclass

union all
select 'unicidades por empresa (4.3)',
       count(*) = 3
  from pg_constraint
 where conname in ('varejo_profiles_tenant_user_key', 'customers_tenant_auth_user_key',
                   'corporate_buyers_tenant_auth_user_key')

union all
select 'anon sem privilégio nas tabelas da 0072',
       not exists (
         select 1 from information_schema.role_table_grants
          where grantee = 'anon' and table_schema = 'public'
            and table_name in ('varejo_profiles', 'varejo_numeracao', 'customers', 'campaigns', 'addresses',
                               'audit_log', 'sellers', 'corporate_accounts', 'corporate_buyers'))

union all
select 'varejo_proximo_numero só para service_role',
       has_function_privilege('service_role', 'public.varejo_proximo_numero(uuid, text)', 'execute')
       and not has_function_privilege('authenticated', 'public.varejo_proximo_numero(uuid, text)', 'execute')
       and not has_function_privilege('anon', 'public.varejo_proximo_numero(uuid, text)', 'execute')

union all
select 'policies de equipe usam varejo_tem_papel (compara a empresa)',
       count(*) = 5
  from pg_policies
 where schemaname = 'public'
   and tablename in ('varejo_profiles', 'audit_log', 'sellers', 'corporate_accounts', 'corporate_buyers')
   and qual like '%varejo_tem_papel%'

union all
select 'nenhuma policy da 0072 lê public.profiles',
       not exists (
         select 1 from pg_policies
          where schemaname = 'public'
            and tablename in ('varejo_profiles', 'varejo_numeracao', 'customers', 'campaigns', 'addresses',
                              'audit_log', 'sellers', 'corporate_accounts', 'corporate_buyers')
            and qual ~ '\mprofiles\M')
order by 1
) v;

do $$
declare v_falhas text;
begin
  select string_agg(checagem, ' | ') into v_falhas from g1_verificacao where migration = '0072' and ok is not true;
  if v_falhas is not null then
    raise exception 'VERIFICACAO 0072 FALHOU (nada foi gravado): %', v_falhas;
  end if;
end;
$$;

-- ======================================================================================
-- 0073
-- ======================================================================================

-- preflight 0073
-- PREFLIGHT 0073 · M56-G1 · Espelho NDP: catálogo e estoque
-- Somente leitura. Rodar antes de aplicar 0073 (estado 0072 aplicada).
-- Sem exceção = pronto para aplicar.

do $$
declare
  v_existentes text;
begin
  if to_regprocedure('public.varejo_tem_papel(uuid,text[])') is null then
    raise exception 'PREFLIGHT 1 FALHOU: public.varejo_tem_papel não existe (aplicar 0072 antes)';
  end if;
  if to_regclass('storage.buckets') is null or to_regclass('storage.objects') is null then
    raise exception 'PREFLIGHT 2 FALHOU: storage.buckets/objects não existem';
  end if;
  if to_regprocedure('storage.foldername(text)') is null then
    raise exception 'PREFLIGHT 3 FALHOU: storage.foldername(text) não existe';
  end if;

  select string_agg(c.relname, ', ' order by c.relname)
    into v_existentes
    from pg_class c
   where c.relnamespace = 'public'::regnamespace
     and c.relname = any (array[
       'catalog_items', 'catalog_grupos', 'catalog_setores', 'item_commercial_data',
       'item_fiscal_data', 'item_prices', 'item_images', 'stock_locations', 'item_stock',
       'item_stock_public', 'item_stock_by_location', 'stock_movements', 'tenant_branding',
       'item_stock_cd_public', 'idx_catalog_items_grupo_pai', 'idx_catalog_setores_grupo',
       'item_fiscal_data_tenant_gtin_key', 'idx_item_images_item',
       'idx_item_stock_by_location_location', 'idx_stock_movements_item',
       'idx_stock_movements_ref', 'idx_stock_movements_tenant'
     ]);
  if v_existentes is not null then
    raise exception 'PREFLIGHT 4 FALHOU: já existem no schema public: %', v_existentes;
  end if;

  if to_regtype('public.sales_channel') is not null then
    raise exception 'PREFLIGHT 5 FALHOU: o tipo public.sales_channel já existe';
  end if;

  select string_agg(p.proname, ', ' order by p.proname)
    into v_existentes
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace
     and p.proname in ('ean_dv_valido', 'item_fiscal_data_define_tenant',
                       'item_stock_by_location_mesma_empresa', 'stock_movements_immutable',
                       'register_stock_movement', 'resolve_price');
  if v_existentes is not null then
    raise exception 'PREFLIGHT 6 FALHOU: funções já existem: %', v_existentes;
  end if;

  select string_agg(policyname, ', ' order by policyname)
    into v_existentes
    from pg_policies
   where schemaname = 'storage' and tablename = 'objects' and policyname like 'varejo_produtos_%';
  if v_existentes is not null then
    raise exception 'PREFLIGHT 7 FALHOU: policies do bucket já existem: %', v_existentes;
  end if;

  if exists (select 1 from storage.buckets where id = 'produtos') then
    raise notice 'PREFLIGHT AVISO: o bucket produtos já existe; a 0073 não o altera (on conflict do nothing)';
  end if;

  raise notice 'PREFLIGHT 0073 OK';
end;
$$;

-- migration 0073
-- 0073 · M56-G1 · Espelho NDP: catálogo e estoque
-- Origem: formato final das tabelas depois das 59 migrations da NDP (0001, 0007, 0013,
--         0032, 0033, 0038, 0043, 0044, 0045, 0048, 0049, 0051, 0053, 0055, 0056, 0057, 0058),
--         extraído de um banco descartável com pg_dump --schema-only.
-- Mapa: docs/m56/G1-MAPA-ESPELHO.md. Decisões aplicadas: D21, D22, 4.2, 4.5, 4.6, 4.7.
--   * Toda FK para tenants é on delete restrict (4.7).
--   * item_fiscal_data ganha tenant_id (gatilho) e GTIN único por empresa (4.2).
--   * Policies de equipe usam varejo_tem_papel (0072): sempre comparam a empresa.
--   * A view item_stock_cd_public deixa de usar a empresa fixa …0001 e devolve tenant_id.
--   * Sem carga de grupos, setores ou locais: isso fica na 0078 (locais) ou na G4.
-- Escrita: só service_role. anon e authenticated só leem o que a policy deixa.
-- Depende de 0072 (varejo_tem_papel).

-- (begin do arquivo original: a transacao e a deste arquivo)

-- 1) Tipo e funções de apoio --------------------------------------------------
create type public.sales_channel as enum ('varejo', 'atacado', 'web');

create function public.ean_dv_valido(p_code text)
returns boolean
language plpgsql
immutable
set search_path = ''
as $$
declare
  d text := regexp_replace(coalesce(p_code, ''), '[^0-9]', '', 'g');
  s integer := 0;
  w integer := 3;
  i integer;
begin
  if d !~ '^[0-9]{8}$' and d !~ '^[0-9]{13}$' then
    return false;
  end if;
  i := length(d) - 1;
  while i >= 1 loop
    s := s + substring(d, i, 1)::integer * w;
    w := case when w = 3 then 1 else 3 end;
    i := i - 1;
  end loop;
  return ((10 - (s % 10)) % 10) = substring(d, length(d), 1)::integer;
end;
$$;

comment on function public.ean_dv_valido(text) is
  'Dígito verificador GS1 mod-10 de EAN-8/EAN-13 (NDP 0013). Usada nos CHECK de item_fiscal_data.';

revoke execute on function public.ean_dv_valido(text) from public, anon, authenticated;
grant execute on function public.ean_dv_valido(text) to service_role;

-- 2) Catálogo -----------------------------------------------------------------
create table public.catalog_items (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  sku text not null,
  name text not null,
  category text,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  fabricante text,
  notes text,
  hide_price_table boolean not null default false,
  last_adjusted_at date,
  foto_url text,
  description text,
  group_name text,
  subgroup_name text,
  detalhes_produto text,
  grupo_pai text,
  cor text,
  tamanho text,
  em_oferta boolean not null default false,
  em_destaque boolean not null default false,
  lancamento_ate date,
  constraint catalog_items_tenant_id_sku_key unique (tenant_id, sku),
  -- alvo das FKs compostas: tabela filha com tenant_id só aponta para item da mesma empresa
  constraint catalog_items_tenant_id_id_key unique (tenant_id, id),
  constraint catalog_items_foto_url_check check (
    foto_url is null
    or (foto_url ~ '^https://' and foto_url ~* '\.(jpg|jpeg|png|webp)(\?|$)')
  ),
  constraint catalog_items_tamanho_check check (
    tamanho is null or (char_length(tamanho) between 1 and 20 and tamanho = btrim(tamanho))
  )
);

create index idx_catalog_items_grupo_pai on public.catalog_items (tenant_id, grupo_pai) where grupo_pai is not null;

comment on column public.catalog_items.group_name is 'Classificação interna do produto. Não usado em NF-e/fiscal.';
comment on column public.catalog_items.subgroup_name is 'Subclassificação dentro do grupo. Não usado em NF-e/fiscal.';
comment on column public.catalog_items.detalhes_produto is 'Texto descritivo do produto. Diferente de notes (observações internas) e de description (texto final da vitrine).';
comment on column public.catalog_items.grupo_pai is 'SKU do produto pai da grade. Itens da mesma grade compartilham o mesmo grupo_pai. Null = item sem grade.';
comment on column public.catalog_items.cor is 'Rótulo da variante dentro da grade (ex.: Azul, Modelo 1). Exibido no seletor da página do produto.';
comment on column public.catalog_items.tamanho is 'Tamanho da variante dentro da grade (D22, ex.: P, M, G, 38). Null = sem tamanho.';
comment on column public.catalog_items.em_oferta is 'Item em oferta: aparece no banner de Ofertas da vitrine.';
comment on column public.catalog_items.em_destaque is 'Item em destaque: aparece no banner de Destaques da vitrine.';
comment on column public.catalog_items.lancamento_ate is 'Lançamento: carrossel Lançamentos e selo Novo até esta data (inclusive, fuso America/Sao_Paulo). Null = produto normal.';

create table public.catalog_grupos (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  slug text not null check (slug ~ '^[a-z0-9-]{2,40}$'),
  nome text not null check (char_length(nome) between 2 and 60 and nome = btrim(nome)),
  icone text not null check (icone ~ '^[a-z-]{2,30}$'),
  ordem integer not null default 0,
  ativo boolean not null default true,
  na_barra boolean not null default false,
  created_at timestamptz not null default now(),
  constraint catalog_grupos_tenant_id_nome_key unique (tenant_id, nome),
  constraint catalog_grupos_tenant_id_slug_key unique (tenant_id, slug),
  constraint catalog_grupos_tenant_id_id_key unique (tenant_id, id)
);

comment on table public.catalog_grupos is 'Grupo de setores do catálogo (menu da loja e catálogo do painel). Sem carga inicial (decisão 4.6).';
comment on column public.catalog_grupos.na_barra is 'true = o grupo aparece como atalho na 2ª linha da barra da loja (ordem = catalog_grupos.ordem).';

create table public.catalog_setores (
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  nome text not null check (char_length(nome) between 2 and 60 and nome = btrim(nome)),
  grupo_id uuid not null,
  ordem integer not null default 0,
  created_at timestamptz not null default now(),
  primary key (tenant_id, nome),
  -- o grupo tem de ser da mesma empresa do setor
  constraint catalog_setores_grupo_mesma_empresa_fkey foreign key (tenant_id, grupo_id)
    references public.catalog_grupos (tenant_id, id) on delete restrict
);

create index idx_catalog_setores_grupo on public.catalog_setores (grupo_id);

comment on table public.catalog_setores is 'Setor (= catalog_items.category) -> grupo. Setor sem linha aqui aparece como "Sem grupo".';

create table public.item_commercial_data (
  item_id uuid primary key references public.catalog_items(id) on delete cascade,
  cost_price numeric(12, 4),
  margin_percent numeric(6, 2),
  min_stock integer not null default 0,
  fob_price numeric(12, 4),
  preco_custo numeric(12, 4) check (preco_custo is null or preco_custo >= 0)
);

comment on table public.item_commercial_data is 'Custo e margem do item. RLS sem policy: só service_role (decisão 4.5).';

-- 3) Dados fiscais: tenant_id por gatilho e GTIN único por empresa (decisão 4.2) ----
create table public.item_fiscal_data (
  item_id uuid primary key,
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  ncm text,
  cst_csosn text,
  icms_rate numeric(7, 4),
  ipi_rate numeric(7, 4),
  weight_kg numeric(10, 3),
  weight_gross_kg numeric(10, 3),
  gtin text,
  gtin_tributavel text,
  cest text,
  origem text not null default '0' check (origem ~ '^[0-7]$'),
  unit text not null default 'UN' check (char_length(unit) between 1 and 6),
  cst_pis text check (cst_pis is null or cst_pis ~ '^[0-9]{2}$'),
  cst_cofins text check (cst_cofins is null or cst_cofins ~ '^[0-9]{2}$'),
  icms_base_pct numeric(7, 4) check (icms_base_pct is null or icms_base_pct between 0 and 100),
  cst_ibscbs text check (cst_ibscbs is null or cst_ibscbs ~ '^[0-9]{3}$'),
  cclass_trib text check (cclass_trib is null or cclass_trib ~ '^[0-9]{6}$'),
  constraint item_fiscal_data_item_mesma_empresa_fkey foreign key (tenant_id, item_id)
    references public.catalog_items (tenant_id, id) on delete cascade,
  constraint item_fiscal_data_gtin_check check (
    gtin is null or ((gtin ~ '^[0-9]{8}$' or gtin ~ '^[0-9]{13}$') and public.ean_dv_valido(gtin))
  ),
  constraint item_fiscal_data_gtin_tributavel_check check (
    gtin_tributavel is null
    or ((gtin_tributavel ~ '^[0-9]{8}$' or gtin_tributavel ~ '^[0-9]{13}$') and public.ean_dv_valido(gtin_tributavel))
  )
);

-- Na NDP o GTIN era único no banco inteiro; aqui é único dentro de cada empresa (4.2).
create unique index item_fiscal_data_tenant_gtin_key
  on public.item_fiscal_data (tenant_id, gtin) where gtin is not null;

comment on table public.item_fiscal_data is
  'Dados fiscais do item (NDP 0001 + 0013 + reforma tributária). tenant_id vem do item pelo gatilho; GTIN único por empresa (decisão 4.2). RLS sem policy: só service_role.';

create function public.item_fiscal_data_define_tenant()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  select ci.tenant_id into new.tenant_id
    from public.catalog_items ci
   where ci.id = new.item_id;
  if new.tenant_id is null then
    raise exception 'ITEM_INEXISTENTE: %', new.item_id;
  end if;
  return new;
end;
$$;

revoke execute on function public.item_fiscal_data_define_tenant() from public, anon, authenticated;

create trigger trg_item_fiscal_data_define_tenant
  before insert or update of item_id, tenant_id on public.item_fiscal_data
  for each row execute function public.item_fiscal_data_define_tenant();

-- 4) Preços e fotos -------------------------------------------------------------
create table public.item_prices (
  item_id uuid not null references public.catalog_items(id) on delete cascade,
  channel public.sales_channel not null default 'varejo',
  price numeric(12, 2) not null,
  min_quantity integer not null default 1,
  valid_from timestamptz not null default '1970-01-01 00:00:00+00',
  valid_until timestamptz,
  primary key (item_id, channel, min_quantity, valid_from),
  constraint item_prices_vigencia check (valid_until is null or valid_until > valid_from)
);

create table public.item_images (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  item_id uuid not null,
  url text not null,
  position smallint not null default 0,
  created_at timestamptz not null default now(),
  constraint item_images_item_id_position_key unique (item_id, position),
  constraint item_images_position_check check (position between 0 and 5),
  constraint item_images_item_mesma_empresa_fkey foreign key (tenant_id, item_id)
    references public.catalog_items (tenant_id, id) on delete cascade
);

create index idx_item_images_item on public.item_images (item_id);

comment on table public.item_images is
  'Galeria de fotos por produto (D21): capa + 5 fotos. position 0 = capa; 1 a 5 = fotos adicionais.';
comment on column public.item_images.position is '0 = foto principal/capa (sempre exibida). 1 a 5 = fotos adicionais (D21).';

-- 5) Estoque --------------------------------------------------------------------
create table public.stock_locations (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  code text not null,
  name text not null,
  tipo text not null check (tipo in ('loja', 'deposito', 'cd')),
  priority integer not null default 99,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  constraint stock_locations_tenant_id_code_key unique (tenant_id, code)
);

comment on table public.stock_locations is
  'Locais físicos de estoque (loja/depósito/CD) de cada empresa. Os locais padrão são criados pela 0078 (varejo_preparar_empresa), não aqui.';
comment on column public.stock_locations.priority is 'Ordem de consumo quando a venda não tem origem física (ex.: web): menor número primeiro.';

create table public.item_stock (
  item_id uuid primary key,
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  stock_available integer not null default 0 check (stock_available >= 0),
  stock_on_hand integer not null default 0 check (stock_on_hand >= 0),
  updated_at timestamptz not null default now(),
  constraint item_stock_item_mesma_empresa_fkey foreign key (tenant_id, item_id)
    references public.catalog_items (tenant_id, id) on delete cascade
);

comment on table public.item_stock is 'Saldo agregado do item (ledger de vendas). Só muda por register_stock_movement.';

create table public.item_stock_public (
  item_id uuid primary key references public.catalog_items(id) on delete cascade,
  stock_available integer not null default 0 check (stock_available >= 0)
);

comment on table public.item_stock_public is 'Espelho público do disponível, para a vitrine. Mantido por register_stock_movement.';

create table public.item_stock_by_location (
  item_id uuid not null references public.catalog_items(id) on delete cascade,
  location_id uuid not null references public.stock_locations(id) on delete restrict,
  stock_on_hand integer not null default 0 check (stock_on_hand >= 0),
  updated_at timestamptz not null default now(),
  primary key (item_id, location_id)
);

create index idx_item_stock_by_location_location on public.item_stock_by_location (location_id);

comment on table public.item_stock_by_location is
  'Saldo físico por item x local. Cadastro manual. Não é o ledger de vendas (ver item_stock/stock_movements).';

-- item e local têm de ser da mesma empresa (a NDP não checava; aqui é obrigatório)
create function public.item_stock_by_location_mesma_empresa()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if not exists (
    select 1
      from public.catalog_items ci
      join public.stock_locations l on l.tenant_id = ci.tenant_id
     where ci.id = new.item_id
       and l.id = new.location_id
  ) then
    raise exception 'ITEM_E_LOCAL_DE_EMPRESAS_DIFERENTES: item % local %', new.item_id, new.location_id;
  end if;
  return new;
end;
$$;

revoke execute on function public.item_stock_by_location_mesma_empresa() from public, anon, authenticated;

create trigger trg_item_stock_by_location_mesma_empresa
  before insert or update of item_id, location_id on public.item_stock_by_location
  for each row execute function public.item_stock_by_location_mesma_empresa();

create table public.stock_movements (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  item_id uuid not null,
  movement_type text not null
    check (movement_type in ('entrada', 'ajuste', 'devolucao', 'reserva', 'liberacao', 'venda')),
  quantity integer not null check (quantity <> 0),
  reference_type text check (reference_type in ('order', 'manual', 'compra')),
  reference_id uuid,
  notes text,
  created_by uuid,
  created_at timestamptz not null default now(),
  constraint stock_movements_item_mesma_empresa_fkey foreign key (tenant_id, item_id)
    references public.catalog_items (tenant_id, id) on delete cascade
);

create index idx_stock_movements_item on public.stock_movements (item_id, created_at desc);
create index idx_stock_movements_ref on public.stock_movements (reference_id, movement_type);
create index idx_stock_movements_tenant on public.stock_movements (tenant_id, created_at desc);

comment on table public.stock_movements is 'Ledger imutável de movimentos de estoque. Só register_stock_movement grava.';

create function public.stock_movements_immutable()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception 'STOCK_MOVEMENTS_IMUTAVEL: % nao permitido em stock_movements', tg_op;
end;
$$;

revoke execute on function public.stock_movements_immutable() from public, anon, authenticated;

create trigger trg_stock_movements_immutable
  before update or delete on public.stock_movements
  for each row execute function public.stock_movements_immutable();

-- 6) Funções de estoque e preço (NDP 0007/0009, nomes qualificados) ---------------
create function public.register_stock_movement(
  p_item_id uuid,
  p_type text,
  p_quantity integer,
  p_reference_type text default null,
  p_reference_id uuid default null,
  p_notes text default null,
  p_created_by uuid default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_tenant uuid;
  v_delta integer;
  v_phys integer;
  v_avail integer;
  v_onhand integer;
begin
  if p_quantity is null or p_quantity = 0 then
    raise exception 'QUANTIDADE_INVALIDA';
  end if;

  case p_type
    when 'entrada' then
      if p_quantity < 0 then raise exception 'QUANTIDADE_INVALIDA'; end if;
      v_delta := p_quantity; v_phys := p_quantity;
    when 'devolucao' then
      if p_quantity < 0 then raise exception 'QUANTIDADE_INVALIDA'; end if;
      v_delta := p_quantity; v_phys := p_quantity;
    when 'ajuste' then
      v_delta := p_quantity; v_phys := p_quantity;
    when 'reserva' then
      if p_quantity < 0 then raise exception 'QUANTIDADE_INVALIDA'; end if;
      v_delta := -p_quantity; v_phys := 0;
    when 'liberacao' then
      if p_quantity < 0 then raise exception 'QUANTIDADE_INVALIDA'; end if;
      v_delta := p_quantity; v_phys := 0;
    when 'venda' then
      if p_quantity < 0 then raise exception 'QUANTIDADE_INVALIDA'; end if;
      v_delta := -p_quantity; v_phys := -p_quantity;
    else
      raise exception 'TIPO_MOVIMENTO_INVALIDO: %', p_type;
  end case;

  select ci.tenant_id into v_tenant
    from public.catalog_items ci
   where ci.id = p_item_id;
  if v_tenant is null then
    raise exception 'ITEM_INEXISTENTE: %', p_item_id;
  end if;

  if not exists (select 1 from public.item_stock s where s.item_id = p_item_id) then
    -- sem linha = sem controle: reservar/vender/liberar item sem controle é no-op
    if p_type in ('reserva', 'liberacao', 'venda') then
      return jsonb_build_object('controlled', false);
    end if;
    insert into public.item_stock (item_id, tenant_id, stock_available, stock_on_hand)
    values (p_item_id, v_tenant, 0, 0)
    on conflict (item_id) do nothing;
  end if;

  -- trava a linha e guarda o saldo: serializa a corrida pelo último item
  update public.item_stock s
     set stock_available = s.stock_available + v_delta,
         stock_on_hand = s.stock_on_hand + v_phys,
         updated_at = now()
   where s.item_id = p_item_id
     and s.stock_available + v_delta >= 0
     and s.stock_on_hand + v_phys >= 0
  returning s.stock_available, s.stock_on_hand into v_avail, v_onhand;

  if not found then
    if not exists (select 1 from public.item_stock s where s.item_id = p_item_id) then
      return jsonb_build_object('controlled', false);
    end if;
    select s.stock_available into v_avail from public.item_stock s where s.item_id = p_item_id;
    raise exception 'ESTOQUE_INSUFICIENTE: % (%) - disponivel %', p_type, p_item_id, v_avail;
  end if;

  insert into public.stock_movements
    (tenant_id, item_id, movement_type, quantity, reference_type, reference_id, notes, created_by)
  values
    (v_tenant, p_item_id, p_type, v_delta, p_reference_type, p_reference_id, p_notes, p_created_by);

  -- espelho público (vitrine) sempre reflete o agregado
  insert into public.item_stock_public (item_id, stock_available)
  values (p_item_id, v_avail)
  on conflict (item_id) do update set stock_available = excluded.stock_available;

  return jsonb_build_object('controlled', true, 'available', v_avail, 'on_hand', v_onhand);
end;
$$;

revoke execute on function public.register_stock_movement(uuid, text, integer, text, uuid, text, uuid)
  from public, anon, authenticated;
grant execute on function public.register_stock_movement(uuid, text, integer, text, uuid, text, uuid)
  to service_role;

-- security invoker: quem chama só enxerga os preços que a RLS de item_prices deixa
create function public.resolve_price(p_item_id uuid, p_channel public.sales_channel, p_qty integer)
returns numeric
language sql
stable
set search_path = ''
as $$
  select coalesce(
    (select ip.price from public.item_prices ip
      where ip.item_id = p_item_id
        and ip.channel = p_channel
        and ip.min_quantity <= p_qty
        and ip.valid_from <= now()
        and (ip.valid_until is null or ip.valid_until > now())
      order by ip.min_quantity desc limit 1),
    (select ip.price from public.item_prices ip
      where ip.item_id = p_item_id
        and ip.channel = 'varejo'
        and ip.min_quantity <= p_qty
        and ip.valid_from <= now()
        and (ip.valid_until is null or ip.valid_until > now())
      order by ip.min_quantity desc limit 1),
    (select ip.price from public.item_prices ip
      where ip.item_id = p_item_id
        and ip.channel = p_channel
        and ip.valid_from <= now()
        and (ip.valid_until is null or ip.valid_until > now())
      order by ip.min_quantity asc limit 1),
    (select ip.price from public.item_prices ip
      where ip.item_id = p_item_id
        and ip.channel = 'varejo'
        and ip.valid_from <= now()
        and (ip.valid_until is null or ip.valid_until > now())
      order by ip.min_quantity asc limit 1)
  );
$$;

revoke execute on function public.resolve_price(uuid, public.sales_channel, integer) from public;
grant execute on function public.resolve_price(uuid, public.sales_channel, integer)
  to anon, authenticated, service_role;

-- 7) Marca da empresa e view pública do CD ----------------------------------------
create table public.tenant_branding (
  tenant_id uuid primary key references public.tenants(id) on delete restrict,
  branding_tokens jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

comment on table public.tenant_branding is 'Cores, fontes e logo da vitrine de cada empresa. Leitura pública.';

-- Na NDP a view fixava a empresa …0001. Aqui devolve tenant_id e a vitrine filtra pela sua.
-- Roda com o dono (sem security_invoker) para a vitrine anônima ler o saldo do CD sem
-- abrir item_stock_by_location; só expõe item, empresa e saldo de itens ativos.
create view public.item_stock_cd_public as
  select l.tenant_id, s.item_id, s.stock_on_hand
    from public.item_stock_by_location s
    join public.stock_locations l on l.id = s.location_id
    join public.catalog_items ci on ci.id = s.item_id and ci.tenant_id = l.tenant_id
   where l.tipo = 'cd'
     and l.active
     and ci.active;

comment on view public.item_stock_cd_public is
  'Saldo do CD por item ativo, com tenant_id. Substitui a view da NDP que fixava a empresa 00000000-...-0001.';

-- 8) RLS e policies ----------------------------------------------------------------
-- Vitrine (anon e authenticated): só o que aparece na loja (decisão 4.5).
-- Equipe: só a própria empresa, por varejo_tem_papel (nunca profiles).
alter table public.catalog_items enable row level security;
alter table public.catalog_grupos enable row level security;
alter table public.catalog_setores enable row level security;
alter table public.item_commercial_data enable row level security;
alter table public.item_fiscal_data enable row level security;
alter table public.item_prices enable row level security;
alter table public.item_images enable row level security;
alter table public.stock_locations enable row level security;
alter table public.item_stock enable row level security;
alter table public.item_stock_public enable row level security;
alter table public.item_stock_by_location enable row level security;
alter table public.stock_movements enable row level security;
alter table public.tenant_branding enable row level security;

create policy catalog_items_vitrine_le on public.catalog_items
  for select to anon, authenticated
  using (active);

create policy catalog_items_equipe_le on public.catalog_items
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente', 'operador', 'vendedor']));

create policy catalog_grupos_vitrine_le on public.catalog_grupos
  for select to anon, authenticated
  using (ativo);

create policy catalog_grupos_equipe_le on public.catalog_grupos
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente', 'operador', 'vendedor']));

create policy catalog_setores_vitrine_le on public.catalog_setores
  for select to anon, authenticated
  using (true);

create policy item_images_vitrine_le on public.item_images
  for select to anon, authenticated
  using (exists (
    select 1 from public.catalog_items ci
     where ci.id = item_images.item_id and ci.active
  ));

create policy item_images_equipe_le on public.item_images
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente', 'operador', 'vendedor']));

-- preço de varejo de item ativo é público; os outros canais, só a equipe da empresa do item
create policy item_prices_vitrine_le on public.item_prices
  for select to anon, authenticated
  using (
    channel = 'varejo'
    and exists (
      select 1 from public.catalog_items ci
       where ci.id = item_prices.item_id and ci.active
    )
  );

create policy item_prices_equipe_le on public.item_prices
  for select to authenticated
  using (exists (
    select 1 from public.catalog_items ci
     where ci.id = item_prices.item_id
       and public.varejo_tem_papel(ci.tenant_id, array['master', 'gerente', 'operador', 'vendedor', 'revenda'])
  ));

create policy item_stock_public_vitrine_le on public.item_stock_public
  for select to anon, authenticated
  using (exists (
    select 1 from public.catalog_items ci
     where ci.id = item_stock_public.item_id and ci.active
  ));

create policy stock_locations_equipe_le on public.stock_locations
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente', 'operador', 'vendedor']));

create policy item_stock_equipe_le on public.item_stock
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente', 'operador', 'vendedor']));

create policy item_stock_by_location_equipe_le on public.item_stock_by_location
  for select to authenticated
  using (exists (
    select 1 from public.stock_locations l
     where l.id = item_stock_by_location.location_id
       and public.varejo_tem_papel(l.tenant_id, array['master', 'gerente', 'operador', 'vendedor'])
  ));

create policy stock_movements_equipe_le on public.stock_movements
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente', 'operador', 'vendedor']));

create policy tenant_branding_vitrine_le on public.tenant_branding
  for select to anon, authenticated
  using (true);

-- item_commercial_data e item_fiscal_data: RLS sem policy (só service_role).

-- 9) Privilégios -------------------------------------------------------------------
-- O Supabase dá ALL a anon/authenticated em toda tabela nova de public: tira tudo e
-- devolve só a leitura. Escrita: só service_role (servidor).
revoke all on table
  public.catalog_items, public.catalog_grupos, public.catalog_setores,
  public.item_commercial_data, public.item_fiscal_data, public.item_prices,
  public.item_images, public.stock_locations, public.item_stock,
  public.item_stock_public, public.item_stock_by_location, public.stock_movements,
  public.tenant_branding, public.item_stock_cd_public
  from anon, authenticated;

grant select on table
  public.catalog_items, public.catalog_grupos, public.catalog_setores,
  public.item_prices, public.item_images, public.item_stock_public,
  public.tenant_branding, public.item_stock_cd_public
  to anon, authenticated;

grant select on table
  public.stock_locations, public.item_stock, public.item_stock_by_location,
  public.stock_movements
  to authenticated;

grant all on table
  public.catalog_items, public.catalog_grupos, public.catalog_setores,
  public.item_commercial_data, public.item_fiscal_data, public.item_prices,
  public.item_images, public.stock_locations, public.item_stock,
  public.item_stock_public, public.item_stock_by_location, public.stock_movements,
  public.tenant_branding, public.item_stock_cd_public
  to service_role;

-- 10) Bucket de fotos ----------------------------------------------------------------
-- Público para leitura (URL da foto na vitrine). Não sobrescreve um bucket que já exista.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('produtos', 'produtos', true, 2097152, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

-- Escrita só em produtos/<tenant_id>/..., pela equipe daquela empresa.
-- O case evita converter para uuid uma pasta que não é uuid.
create policy varejo_produtos_equipe_insere on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'produtos'
    and case
      when (storage.foldername(name))[1] ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
        then public.varejo_tem_papel(((storage.foldername(name))[1])::uuid, array['master', 'gerente', 'operador'])
      else false
    end
  );

create policy varejo_produtos_equipe_altera on storage.objects
  for update to authenticated
  using (
    bucket_id = 'produtos'
    and case
      when (storage.foldername(name))[1] ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
        then public.varejo_tem_papel(((storage.foldername(name))[1])::uuid, array['master', 'gerente', 'operador'])
      else false
    end
  )
  with check (
    bucket_id = 'produtos'
    and case
      when (storage.foldername(name))[1] ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
        then public.varejo_tem_papel(((storage.foldername(name))[1])::uuid, array['master', 'gerente', 'operador'])
      else false
    end
  );

create policy varejo_produtos_equipe_apaga on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'produtos'
    and case
      when (storage.foldername(name))[1] ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
        then public.varejo_tem_papel(((storage.foldername(name))[1])::uuid, array['master', 'gerente', 'operador'])
      else false
    end
  );

-- (commit do arquivo original: a transacao e a deste arquivo)

-- verificacao 0073
insert into g1_verificacao (migration, checagem, ok)
select '0073', v.checagem, v.ok from (
-- VERIFICAÇÃO PÓS-APLICAÇÃO 0073 · M56-G1 · Espelho NDP: catálogo e estoque
-- Somente leitura. Cada linha deve sair com ok = true.

with esperadas(nome) as (
  values ('catalog_items'), ('catalog_grupos'), ('catalog_setores'), ('item_commercial_data'),
         ('item_fiscal_data'), ('item_prices'), ('item_images'), ('stock_locations'), ('item_stock'),
         ('item_stock_public'), ('item_stock_by_location'), ('stock_movements'), ('tenant_branding')
)
select 'tabela ' || e.nome || ' existe com RLS' as checagem,
       coalesce(c.relrowsecurity, false) as ok
  from esperadas e
  left join pg_class c
    on c.relname = e.nome
   and c.relnamespace = 'public'::regnamespace
   and c.relkind = 'r'

union all
select '8 tabelas com tenant_id: FK para tenants com on delete restrict',
       count(*) = 8
  from pg_constraint k
  join pg_class c on c.oid = k.conrelid
 where c.relnamespace = 'public'::regnamespace
   and c.relname in ('catalog_items', 'catalog_grupos', 'catalog_setores', 'item_fiscal_data',
                     'item_images', 'stock_locations', 'item_stock', 'stock_movements')
   and k.contype = 'f'
   and k.confrelid = 'public.tenants'::regclass
   and k.confdeltype = 'r'

union all
select 'tenant_branding: FK para tenants com on delete restrict',
       exists (select 1 from pg_constraint k
                where k.conrelid = 'public.tenant_branding'::regclass and k.contype = 'f'
                  and k.confrelid = 'public.tenants'::regclass and k.confdeltype = 'r')

union all
select '5 FKs compostas (tenant_id, item/grupo) garantem a mesma empresa',
       count(*) = 5
  from pg_constraint k
 where k.contype = 'f'
   and k.conname in ('catalog_setores_grupo_mesma_empresa_fkey', 'item_fiscal_data_item_mesma_empresa_fkey',
                     'item_images_item_mesma_empresa_fkey', 'item_stock_item_mesma_empresa_fkey',
                     'stock_movements_item_mesma_empresa_fkey')

union all
select 'GTIN único por empresa (4.2) e sem índice de GTIN global',
       exists (select 1 from pg_indexes where schemaname = 'public' and indexname = 'item_fiscal_data_tenant_gtin_key'
                 and indexdef like '%(tenant_id, gtin)%')
       and not exists (select 1 from pg_indexes where schemaname = 'public' and indexname = 'item_fiscal_data_gtin_key')

union all
select 'gatilho de tenant em item_fiscal_data e imutabilidade de stock_movements',
       count(*) = 3
  from pg_trigger t
 where not t.tgisinternal
   and t.tgname in ('trg_item_fiscal_data_define_tenant', 'trg_stock_movements_immutable',
                    'trg_item_stock_by_location_mesma_empresa')

union all
select 'catalog_items.tamanho existe (D22)',
       exists (select 1 from information_schema.columns
                where table_schema = 'public' and table_name = 'catalog_items' and column_name = 'tamanho')

union all
select 'item_images aceita só posições 0 a 5 (D21)',
       exists (select 1 from pg_constraint where conname = 'item_images_position_check'
                 and pg_get_constraintdef(oid) like '%0%5%')

union all
select 'view item_stock_cd_public sem empresa fixa e com tenant_id',
       pg_get_viewdef('public.item_stock_cd_public'::regclass) not like '%00000000-0000-0000-0000-000000000001%'
       and exists (select 1 from information_schema.columns
                    where table_schema = 'public' and table_name = 'item_stock_cd_public' and column_name = 'tenant_id')

union all
select 'anon sem escrita em nenhuma tabela da 0073',
       not exists (
         select 1 from information_schema.role_table_grants
          where grantee = 'anon' and table_schema = 'public'
            and privilege_type in ('INSERT', 'UPDATE', 'DELETE', 'TRUNCATE')
            and table_name in ('catalog_items', 'catalog_grupos', 'catalog_setores', 'item_commercial_data',
                               'item_fiscal_data', 'item_prices', 'item_images', 'stock_locations', 'item_stock',
                               'item_stock_public', 'item_stock_by_location', 'stock_movements', 'tenant_branding',
                               'item_stock_cd_public'))

union all
select 'anon e authenticated sem leitura de item_fiscal_data e item_commercial_data (4.5)',
       not exists (
         select 1 from information_schema.role_table_grants
          where grantee in ('anon', 'authenticated') and table_schema = 'public'
            and table_name in ('item_fiscal_data', 'item_commercial_data'))

union all
select 'register_stock_movement só para service_role',
       not has_function_privilege('anon', 'public.register_stock_movement(uuid,text,integer,text,uuid,text,uuid)', 'execute')
       and not has_function_privilege('authenticated', 'public.register_stock_movement(uuid,text,integer,text,uuid,text,uuid)', 'execute')
       and has_function_privilege('service_role', 'public.register_stock_movement(uuid,text,integer,text,uuid,text,uuid)', 'execute')

union all
select '8 policies de equipe usam varejo_tem_papel',
       count(*) = 8
  from pg_policies
 where schemaname = 'public'
   and policyname like '%_equipe_le'
   and qual like '%varejo_tem_papel%'
   and tablename in ('catalog_items', 'catalog_grupos', 'item_images', 'item_prices', 'stock_locations',
                     'item_stock', 'item_stock_by_location', 'stock_movements')

union all
select 'nenhuma policy da 0073 lê profiles',
       not exists (
         select 1 from pg_policies
          where schemaname = 'public'
            and tablename in ('catalog_items', 'catalog_grupos', 'catalog_setores', 'item_prices', 'item_images',
                              'stock_locations', 'item_stock', 'item_stock_public', 'item_stock_by_location',
                              'stock_movements', 'tenant_branding')
            and (coalesce(qual, '') ~ '\mprofiles\M' or coalesce(with_check, '') ~ '\mprofiles\M'))

union all
select 'bucket produtos existe e 3 policies de escrita por empresa em storage.objects',
       exists (select 1 from storage.buckets where id = 'produtos')
       and (select count(*) from pg_policies
             where schemaname = 'storage' and tablename = 'objects'
               and policyname like 'varejo_produtos_equipe_%') = 3
) v;

do $$
declare v_falhas text;
begin
  select string_agg(checagem, ' | ') into v_falhas from g1_verificacao where migration = '0073' and ok is not true;
  if v_falhas is not null then
    raise exception 'VERIFICACAO 0073 FALHOU (nada foi gravado): %', v_falhas;
  end if;
end;
$$;

-- ======================================================================================
-- 0074
-- ======================================================================================

-- preflight 0074
-- PREFLIGHT 0074 · M56-G1 · Espelho NDP: financeiro
-- Somente leitura. Rodar antes de aplicar 0074 (estado 0072 e 0073 aplicadas).
-- Sem exceção = pronto para aplicar.

do $$
declare
  v_existentes text;
begin
  if to_regprocedure('public.varejo_tem_papel(uuid,text[])') is null then
    raise exception 'PREFLIGHT 1 FALHOU: public.varejo_tem_papel não existe (aplicar 0072 antes)';
  end if;
  if to_regclass('public.catalog_items') is null then
    raise exception 'PREFLIGHT 2 FALHOU: public.catalog_items não existe (aplicar 0073 antes)';
  end if;
  if current_setting('server_version_num')::integer < 150000 then
    raise exception 'PREFLIGHT 3 FALHOU: Postgres % não aceita "on delete set null (coluna)"; precisa 15 ou mais',
      current_setting('server_version');
  end if;

  select string_agg(c.relname, ', ' order by c.relname)
    into v_existentes
    from pg_class c
   where c.relnamespace = 'public'::regnamespace
     and c.relname = any (array[
       'account_catalog', 'tenant_accounts', 'cost_centers', 'caixa_sessions',
       'caixa_movements', 'financial_titles', 'financial_installments',
       'financial_settlements', 'journal_entries', 'journal_entry_lines', 'expenses',
       'bank_extratos', 'bank_linhas', 'v_dre',
       'idx_tenant_accounts_tenant', 'caixa_sessions_one_open', 'idx_caixa_movements_session',
       'idx_financial_titles_status', 'idx_financial_installments_due',
       'idx_financial_settlements_inst', 'idx_journal_entries_mes', 'idx_journal_lines_conta',
       'idx_journal_lines_entry', 'idx_expenses_mes', 'idx_bank_linhas_mes',
       'idx_bank_linhas_status', 'uq_bank_linhas_fitid'
     ]);
  if v_existentes is not null then
    raise exception 'PREFLIGHT 4 FALHOU: já existem no schema public: %', v_existentes;
  end if;

  select string_agg(p.proname, ', ' order by p.proname)
    into v_existentes
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace
     and p.proname in ('caixa_movements_immutable', 'financial_settlements_immutable',
                       'journal_entries_immutable', 'journal_lines_immutable',
                       'journal_check_balance', 'journal_line_leaf_check',
                       'seed_chart_of_accounts', 'seed_cost_centers', 'journal_post',
                       'financial_settle', 'post_expense_accounting',
                       'post_settlement_accounting', 'trg_post_expense', 'trg_post_settlement');
  if v_existentes is not null then
    raise exception 'PREFLIGHT 5 FALHOU: funções já existem: %', v_existentes;
  end if;

  raise notice 'PREFLIGHT 0074 OK: pode aplicar';
end;
$$;

-- migration 0074
-- 0074 · M56-G1 · Espelho NDP: financeiro (caixa, títulos, plano de contas, diário, DRE, conciliação)
-- Origem: formato final das tabelas e funções depois das migrations da NDP (0008, 0015, 0021,
--         0022, 0023, 0027), extraído de um banco descartável com pg_dump --schema-only.
-- Mapa: docs/m56/G1-MAPA-ESPELHO.md. Decisões aplicadas: 4.4, 4.6, 4.7.
--   * Toda FK para tenants é on delete restrict (4.7).
--   * FKs internas compostas (tenant_id, x): o pai precisa ser da mesma empresa.
--   * As 7 policies da NDP sem empresa (0008: 5; 0027: 2) passam a comparar a empresa,
--     com varejo_tem_papel (0072). Nenhuma policy usa profiles.
--   * financial_settle recebe p_tenant (sem a empresa fixa …0001).
--   * account_catalog é GLOBAL (plano padrão, 60 contas) e entra aqui, como na NDP 0021.
--     tenant_accounts e cost_centers NÃO são carregados: seed_* só existe como função;
--     quem chama é a 0078 (varejo_preparar_empresa).
--   * v_dre passa a security_invoker: cada um vê só a própria empresa (RLS do diário).
--   * Funções de contabilidade de pedido e de compra (post_order_accounting,
--     post_purchase_receipt_accounting) e as de caixa do PDV ficam na 0075/0076, junto
--     das tabelas que leem, para poderem ser testadas.
-- Escrita: só service_role. anon não lê nada; authenticated só o que a policy deixa.
-- Depende de 0072 (varejo_tem_papel).

-- (begin do arquivo original: a transacao e a deste arquivo)

-- 1) Plano de contas padrão (global) ---------------------------------------------
create table public.account_catalog (
  code text primary key,
  name text not null,
  classe smallint not null check (classe between 1 and 6),
  tipo text not null check (tipo in ('ativo', 'passivo', 'patrimonio', 'receita', 'custo', 'despesa')),
  natureza text not null check (natureza in ('debito', 'credito')),
  parent_code text,
  nivel smallint not null default 1 check (nivel between 1 and 3),
  ordem integer not null,
  aceita_lancamento boolean not null default false,
  dre_grupo text check (dre_grupo is null or dre_grupo in (
    'receita_bruta', 'deducoes_receita', 'custo_vendidos', 'despesa_operacional',
    'outras_receitas', 'despesa_financeira', 'ir_csf')),
  ativo boolean not null default true,
  constraint chk_catalog_leaf_grupo check (classe <= 3 or aceita_lancamento = false or dre_grupo is not null),
  constraint account_catalog_parent_code_fkey foreign key (parent_code)
    references public.account_catalog(code) deferrable initially deferred
);

comment on table public.account_catalog is
  'Plano de contas padrão da plataforma (NBC TG 1000, classes 1-6). Global: entra uma vez, cada empresa habilita em tenant_accounts.';

insert into public.account_catalog
  (code, name, classe, tipo, natureza, parent_code, nivel, ordem, aceita_lancamento, dre_grupo, ativo)
values
  ('1', 'Ativo', 1, 'ativo', 'debito', null, 1, 10, false, null, true),
  ('1.1', 'Ativo Circulante', 1, 'ativo', 'debito', '1', 2, 20, false, null, true),
  ('1.1.1', 'Caixa e equivalentes de caixa', 1, 'ativo', 'debito', '1.1', 3, 30, true, null, true),
  ('1.1.2', 'Contas a receber de clientes', 1, 'ativo', 'debito', '1.1', 3, 40, true, null, true),
  ('1.1.3', 'Mercadorias em estoque', 1, 'ativo', 'debito', '1.1', 3, 50, true, null, true),
  ('1.1.4', 'Tributos a recuperar', 1, 'ativo', 'debito', '1.1', 3, 60, true, null, true),
  ('1.1.5', 'Aplicacoes de liquidez', 1, 'ativo', 'debito', '1.1', 3, 70, true, null, true),
  ('1.2', 'Ativo Nao Circulante', 1, 'ativo', 'debito', '1', 2, 80, false, null, true),
  ('1.2.1', 'Imovel, maquinas e equipamentos', 1, 'ativo', 'debito', '1.2', 3, 90, true, null, true),
  ('1.2.2', 'Depreciacao acumulada', 1, 'ativo', 'credito', '1.2', 3, 100, true, null, true),
  ('1.2.3', 'Permanencias e aplicacoes', 1, 'ativo', 'debito', '1.2', 3, 110, true, null, true),
  ('2', 'Passivo', 2, 'passivo', 'credito', null, 1, 200, false, null, true),
  ('2.1', 'Passivo Circulante', 2, 'passivo', 'credito', '2', 2, 210, false, null, true),
  ('2.1.1', 'Fornecedores', 2, 'passivo', 'credito', '2.1', 3, 220, true, null, true),
  ('2.1.2', 'Obrigacoes trabalhistas', 2, 'passivo', 'credito', '2.1', 3, 230, true, null, true),
  ('2.1.3', 'Tributos a pagar', 2, 'passivo', 'credito', '2.1', 3, 240, true, null, true),
  ('2.1.4', 'Emprestimos e financiamentos', 2, 'passivo', 'credito', '2.1', 3, 250, true, null, true),
  ('2.1.5', 'Dividendos a pagar', 2, 'passivo', 'credito', '2.1', 3, 260, true, null, true),
  ('2.2', 'Passivo Nao Circulante', 2, 'passivo', 'credito', '2', 2, 270, false, null, true),
  ('2.2.1', 'Emprestimos longo prazo', 2, 'passivo', 'credito', '2.2', 3, 280, true, null, true),
  ('3', 'Patrimonio Liquido', 3, 'patrimonio', 'credito', null, 1, 300, false, null, true),
  ('3.1', 'Capital Social', 3, 'patrimonio', 'credito', '3', 2, 310, false, null, true),
  ('3.1.1', 'Capital integralizado', 3, 'patrimonio', 'credito', '3.1', 3, 320, true, null, true),
  ('3.2', 'Resultados acumulados', 3, 'patrimonio', 'credito', '3', 2, 330, false, null, true),
  ('3.2.1', 'Lucros ou prejuizos acumulados', 3, 'patrimonio', 'credito', '3.2', 3, 340, true, null, true),
  ('4', 'Receitas', 4, 'receita', 'credito', null, 1, 400, false, null, true),
  ('4.1', 'Receita Bruta', 4, 'receita', 'credito', '4', 2, 410, false, 'receita_bruta', true),
  ('4.1.1', 'Vendas de mercadorias', 4, 'receita', 'credito', '4.1', 3, 420, true, 'receita_bruta', true),
  ('4.1.2', 'Prestacao de servicos', 4, 'receita', 'credito', '4.1', 3, 430, true, 'receita_bruta', true),
  ('4.2', 'Deducoes da Receita Bruta', 4, 'receita', 'debito', '4', 2, 440, false, 'deducoes_receita', true),
  ('4.2.1', 'Tributos sobre vendas', 4, 'receita', 'debito', '4.2', 3, 450, true, 'deducoes_receita', true),
  ('4.2.2', 'Devolucoes de vendas', 4, 'receita', 'debito', '4.2', 3, 460, true, 'deducoes_receita', true),
  ('4.2.3', 'Descontos concedidos', 4, 'receita', 'debito', '4.2', 3, 470, true, 'deducoes_receita', true),
  ('4.3', 'Outras Receitas', 4, 'receita', 'credito', '4', 2, 480, false, 'outras_receitas', true),
  ('4.3.1', 'Receitas financeiras', 4, 'receita', 'credito', '4.3', 3, 490, true, 'outras_receitas', true),
  ('4.3.2', 'Venda de ativos', 4, 'receita', 'credito', '4.3', 3, 500, true, 'outras_receitas', true),
  ('5', 'Custo dos Produtos Vendidos', 5, 'custo', 'debito', null, 1, 600, false, null, true),
  ('5.1', 'Custo de aquisicao', 5, 'custo', 'debito', '5', 2, 610, false, 'custo_vendidos', true),
  ('5.1.1', 'Custo das mercadorias vendidas (CMV)', 5, 'custo', 'debito', '5.1', 3, 620, true, 'custo_vendidos', true),
  ('5.1.2', 'Frete sobre compras', 5, 'custo', 'debito', '5.1', 3, 630, true, 'custo_vendidos', true),
  ('5.1.3', 'Custo de servicos prestados', 5, 'custo', 'debito', '5.1', 3, 640, true, 'custo_vendidos', true),
  ('6', 'Despesas', 6, 'despesa', 'debito', null, 1, 700, false, null, true),
  ('6.1', 'Despesas Administrativas', 6, 'despesa', 'debito', '6', 2, 710, false, 'despesa_operacional', true),
  ('6.1.1', 'Pessoal e encargos', 6, 'despesa', 'debito', '6.1', 3, 720, true, 'despesa_operacional', true),
  ('6.1.2', 'Aluguel e condominio', 6, 'despesa', 'debito', '6.1', 3, 730, true, 'despesa_operacional', true),
  ('6.1.3', 'Energia, agua e telefone', 6, 'despesa', 'debito', '6.1', 3, 740, true, 'despesa_operacional', true),
  ('6.1.4', 'Softwares e sistemas', 6, 'despesa', 'debito', '6.1', 3, 750, true, 'despesa_operacional', true),
  ('6.1.5', 'Depreciacao e amortizacao', 6, 'despesa', 'debito', '6.1', 3, 760, true, 'despesa_operacional', true),
  ('6.2', 'Despesas Comerciais', 6, 'despesa', 'debito', '6', 2, 770, false, 'despesa_operacional', true),
  ('6.2.1', 'Comissoes de vendedores', 6, 'despesa', 'debito', '6.2', 3, 780, true, 'despesa_operacional', true),
  ('6.2.2', 'Marketing e propaganda', 6, 'despesa', 'debito', '6.2', 3, 790, true, 'despesa_operacional', true),
  ('6.2.3', 'Frete de vendas', 6, 'despesa', 'debito', '6.2', 3, 800, true, 'despesa_operacional', true),
  ('6.3', 'Despesas Financeiras', 6, 'despesa', 'debito', '6', 2, 810, false, 'despesa_financeira', true),
  ('6.3.1', 'Juros e multas', 6, 'despesa', 'debito', '6.3', 3, 820, true, 'despesa_financeira', true),
  ('6.3.2', 'Taxas de cartao e maquininha', 6, 'despesa', 'debito', '6.3', 3, 830, true, 'despesa_financeira', true),
  ('6.4', 'Outras Despesas', 6, 'despesa', 'debito', '6', 2, 840, false, 'despesa_operacional', true),
  ('6.4.1', 'Tributos e multas', 6, 'despesa', 'debito', '6.4', 3, 850, true, 'despesa_operacional', true),
  ('6.4.2', 'Despesas diversas', 6, 'despesa', 'debito', '6.4', 3, 860, true, 'despesa_operacional', true),
  ('6.5', 'Despesas Tributarias', 6, 'despesa', 'debito', '6', 2, 870, false, 'ir_csf', true),
  ('6.5.1', 'IRPJ, CSLL e contribuicoes', 6, 'despesa', 'debito', '6.5', 3, 880, true, 'ir_csf', true);

-- A FK pai é adiada: confere agora, senão o alter table da seção 9 recusa (eventos pendentes).
set constraints public.account_catalog_parent_code_fkey immediate;

-- 2) Plano habilitado e centros de custo, por empresa --------------------------
create table public.tenant_accounts (
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  code text not null references public.account_catalog(code) on delete restrict,
  name_override text,
  ativo boolean not null default true,
  created_at timestamptz not null default now(),
  primary key (tenant_id, code)
);

comment on table public.tenant_accounts is
  'Plano de contas habilitado por empresa. Trocar `ativo` é o equivalente a uma feature flag de conta: não exige migration.';

create index idx_tenant_accounts_tenant on public.tenant_accounts (tenant_id, ativo);

create table public.cost_centers (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  code text not null,
  name text not null,
  ativo boolean not null default true,
  created_at timestamptz not null default now(),
  constraint cost_centers_tenant_id_code_key unique (tenant_id, code),
  constraint cost_centers_tenant_id_id_key unique (tenant_id, id)
);

-- 3) Caixa ------------------------------------------------------------------------
create table public.caixa_sessions (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  operator_id uuid,
  status text not null default 'aberto' check (status in ('aberto', 'fechado')),
  opened_at timestamptz not null default now(),
  closed_at timestamptz,
  opening_amount numeric(12,2) not null default 0 check (opening_amount >= 0),
  expected_amount numeric(12,2),
  counted_amount numeric(12,2),
  difference_amount numeric(12,2),
  idempotency_key text not null,
  created_at timestamptz not null default now(),
  constraint caixa_sessions_check check (
    (status = 'fechado' and closed_at is not null and counted_amount is not null)
    or status <> 'fechado'),
  constraint caixa_sessions_tenant_id_idempotency_key_key unique (tenant_id, idempotency_key),
  constraint caixa_sessions_tenant_id_id_key unique (tenant_id, id)
);

-- Um caixa aberto por empresa de cada vez.
create unique index caixa_sessions_one_open on public.caixa_sessions (tenant_id) where status = 'aberto';

create table public.caixa_movements (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  session_id uuid not null,
  movement_type text not null check (movement_type in ('abertura', 'venda', 'suprimento', 'sangria', 'estorno')),
  direction text not null check (direction in ('in', 'out')),
  amount numeric(12,2) not null check (amount > 0),
  order_id uuid,
  reason text,
  idempotency_key text not null,
  created_by uuid,
  created_at timestamptz not null default now(),
  constraint caixa_movements_tenant_id_idempotency_key_key unique (tenant_id, idempotency_key),
  constraint caixa_movements_sessao_mesma_empresa_fkey foreign key (tenant_id, session_id)
    references public.caixa_sessions(tenant_id, id) on delete restrict
);

comment on column public.caixa_movements.order_id is 'Pedido da venda. A FK para varejo_orders entra na 0075.';

create index idx_caixa_movements_session on public.caixa_movements (session_id);

-- 4) Títulos, parcelas e liquidações -------------------------------------------------
create table public.financial_titles (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  code text not null,
  direction text not null default 'receivable' check (direction in ('receivable', 'payable')),
  status text not null default 'aberto' check (status in ('aberto', 'parcial', 'liquidado', 'cancelado')),
  principal_amount numeric(12,2) not null check (principal_amount > 0),
  issue_date date not null default current_date,
  due_date date not null,
  source_type text not null check (source_type in ('pdv', 'web', 'purchase_receipt', 'manual', 'corporativo')),
  source_id uuid,
  customer_id uuid,
  notes text,
  idempotency_key text not null,
  created_by uuid,
  created_at timestamptz not null default now(),
  constraint financial_titles_tenant_id_code_key unique (tenant_id, code),
  constraint financial_titles_tenant_id_idempotency_key_key unique (tenant_id, idempotency_key),
  constraint financial_titles_tenant_id_id_key unique (tenant_id, id)
);

create index idx_financial_titles_status on public.financial_titles (status, due_date);

create table public.financial_installments (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  title_id uuid not null,
  number integer not null check (number > 0),
  status text not null default 'aberto' check (status in ('aberto', 'parcial', 'liquidado', 'vencido', 'cancelado')),
  due_date date not null,
  principal_amount numeric(12,2) not null check (principal_amount > 0),
  paid_amount numeric(12,2) not null default 0,
  settled_at timestamptz,
  created_at timestamptz not null default now(),
  constraint financial_installments_check check (paid_amount >= 0 and paid_amount <= principal_amount),
  constraint financial_installments_tenant_id_title_id_number_key unique (tenant_id, title_id, number),
  constraint financial_installments_tenant_id_id_key unique (tenant_id, id),
  constraint financial_installments_titulo_mesma_empresa_fkey foreign key (tenant_id, title_id)
    references public.financial_titles(tenant_id, id) on delete restrict
);

create index idx_financial_installments_due on public.financial_installments (status, due_date);

create table public.financial_settlements (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  installment_id uuid not null,
  type text not null default 'liquidacao' check (type in ('liquidacao', 'estorno')),
  amount numeric(12,2) not null check (amount > 0),
  method text not null check (method in ('pix', 'cartao', 'debito', 'dinheiro', 'boleto', 'transferencia')),
  notes text,
  idempotency_key text not null,
  created_by uuid,
  created_at timestamptz not null default now(),
  constraint financial_settlements_tenant_id_idempotency_key_key unique (tenant_id, idempotency_key),
  constraint financial_settlements_parcela_mesma_empresa_fkey foreign key (tenant_id, installment_id)
    references public.financial_installments(tenant_id, id) on delete restrict
);

create index idx_financial_settlements_inst on public.financial_settlements (installment_id);

-- 5) Diário e despesas ----------------------------------------------------------------
create table public.journal_entries (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  competencia date not null,
  entry_date date not null default current_date,
  source_type text not null check (source_type in ('venda', 'recebimento', 'compra', 'pagamento', 'despesa', 'manual', 'ajuste')),
  source_id uuid,
  document text,
  description text not null check (char_length(description) >= 3),
  cost_center_id uuid,
  status text not null default 'aberto' check (status in ('aberto', 'estornado')),
  reverses_entry_id uuid,
  created_by uuid,
  created_at timestamptz not null default now(),
  idempotency_key text not null,
  constraint journal_entries_tenant_id_idempotency_key_key unique (tenant_id, idempotency_key),
  constraint journal_entries_tenant_id_id_key unique (tenant_id, id),
  constraint journal_entries_centro_mesma_empresa_fkey foreign key (tenant_id, cost_center_id)
    references public.cost_centers(tenant_id, id) on delete set null (cost_center_id),
  constraint journal_entries_estorno_mesma_empresa_fkey foreign key (tenant_id, reverses_entry_id)
    references public.journal_entries(tenant_id, id) on delete set null (reverses_entry_id)
);

create index idx_journal_entries_mes on public.journal_entries (tenant_id, competencia);

create table public.journal_entry_lines (
  id uuid primary key default gen_random_uuid(),
  entry_id uuid not null,
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  code text not null references public.account_catalog(code) on delete restrict,
  debit numeric(14,2) not null default 0 check (debit >= 0),
  credit numeric(14,2) not null default 0 check (credit >= 0),
  constraint journal_entry_lines_check check (not (debit > 0 and credit > 0)),
  constraint journal_entry_lines_check1 check (debit > 0 or credit > 0),
  constraint journal_entry_lines_lancamento_mesma_empresa_fkey foreign key (tenant_id, entry_id)
    references public.journal_entries(tenant_id, id) on delete cascade
);

create index idx_journal_lines_conta on public.journal_entry_lines (code, tenant_id);
create index idx_journal_lines_entry on public.journal_entry_lines (entry_id);

create table public.expenses (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  competencia date not null,
  description text not null check (char_length(description) >= 3),
  account_code text not null references public.account_catalog(code) on delete restrict,
  cost_center_id uuid,
  amount numeric(12,2) not null check (amount > 0),
  recurring boolean not null default false,
  paid_at date,
  created_by uuid,
  created_at timestamptz not null default now(),
  constraint expenses_centro_mesma_empresa_fkey foreign key (tenant_id, cost_center_id)
    references public.cost_centers(tenant_id, id) on delete set null (cost_center_id)
);

create index idx_expenses_mes on public.expenses (tenant_id, competencia);

-- 6) Conciliação bancária -----------------------------------------------------------
create table public.bank_extratos (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  fonte text not null default 'csv' check (fonte in ('ofx', 'csv')),
  arquivo_nome text,
  competencia date not null,
  linhas_total integer not null default 0 check (linhas_total >= 0),
  linhas_novas integer not null default 0 check (linhas_novas >= 0),
  created_by uuid,
  created_at timestamptz not null default now(),
  constraint bank_extratos_check check (linhas_novas <= linhas_total),
  constraint bank_extratos_tenant_id_id_key unique (tenant_id, id)
);

create table public.bank_linhas (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  extrato_id uuid not null,
  seq integer not null check (seq > 0),
  data date not null,
  descricao text not null,
  valor numeric(12,2) not null,
  fitid text,
  status text not null default 'pendente' check (status in ('pendente', 'conciliada', 'ignorada')),
  ref_tipo text check (ref_tipo in ('liquidacao', 'despesa')),
  ref_id uuid,
  conciliada_em timestamptz,
  conciliada_by uuid,
  created_at timestamptz not null default now(),
  constraint bank_linhas_check check ((status = 'conciliada') = (ref_tipo is not null and ref_id is not null)),
  constraint bank_linhas_tenant_id_extrato_id_seq_key unique (tenant_id, extrato_id, seq),
  constraint bank_linhas_extrato_mesma_empresa_fkey foreign key (tenant_id, extrato_id)
    references public.bank_extratos(tenant_id, id) on delete cascade
);

create index idx_bank_linhas_mes on public.bank_linhas (tenant_id, data);
create index idx_bank_linhas_status on public.bank_linhas (tenant_id, status, data);
create unique index uq_bank_linhas_fitid on public.bank_linhas (tenant_id, fitid) where fitid is not null;

-- 7) Funções e gatilhos -------------------------------------------------------------
-- 7.1 Travas de imutabilidade e de partida dobrada (iguais às da NDP).
create function public.caixa_movements_immutable()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception 'CAIXA_MOVEMENTS_IMUTAVEL: % nao permitido em caixa_movements', tg_op;
end $$;

create function public.financial_settlements_immutable()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception 'FINANCIAL_SETTLEMENTS_IMUTAVEL: % nao permitido', tg_op;
end $$;

create function public.journal_entries_immutable()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'DELETE' then
    raise exception 'DIARIO_CABECALHO_IMUTAVEL: delete nao permitido (crie um estorno)';
  end if;
  return new;
end $$;

create function public.journal_lines_immutable()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception 'DIARIO_LINHA_IMUTAVEL: % nao permitido (crie um estorno)', tg_op;
end $$;

create function public.journal_check_balance()
returns trigger
language plpgsql
set search_path = ''
as $$
declare v_entry uuid; v_d numeric; v_c numeric;
begin
  if tg_op = 'DELETE' then
    v_entry := old.entry_id;
  else
    v_entry := new.entry_id;
  end if;
  select coalesce(sum(debit), 0), coalesce(sum(credit), 0)
    into v_d, v_c
    from public.journal_entry_lines
   where entry_id = v_entry;
  if v_d <> v_c then
    raise exception 'DIARIO_DESVIO: lancamento % com debito % <> credito %', v_entry, v_d, v_c;
  end if;
  return null;
end $$;

create function public.journal_line_leaf_check()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare v boolean;
begin
  select aceita_lancamento into v
    from public.account_catalog
   where code = new.code;
  if v is distinct from true then
    raise exception 'DIARIO_CONTA_NAO_FOLHA: % nao aceita lancamento direto', new.code;
  end if;
  return new;
end $$;

create trigger trg_caixa_movements_immutable before update or delete on public.caixa_movements
  for each row execute function public.caixa_movements_immutable();
create trigger trg_financial_settlements_immutable before update or delete on public.financial_settlements
  for each row execute function public.financial_settlements_immutable();
create trigger trg_journal_entries_immutable before delete on public.journal_entries
  for each row execute function public.journal_entries_immutable();
create trigger trg_journal_lines_immutable before update or delete on public.journal_entry_lines
  for each row execute function public.journal_lines_immutable();
create trigger trg_journal_line_leaf before insert on public.journal_entry_lines
  for each row execute function public.journal_line_leaf_check();
create constraint trigger trg_journal_balance after insert or delete on public.journal_entry_lines
  deferrable initially deferred
  for each row execute function public.journal_check_balance();

-- 7.2 Cargas por empresa: só a função. Quem chama é a 0078 (varejo_preparar_empresa).
create function public.seed_chart_of_accounts(p_tenant uuid)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare v integer;
begin
  if p_tenant is null then
    raise exception 'SEED_PLANO_TENANT_NULO';
  end if;
  insert into public.tenant_accounts (tenant_id, code)
  select p_tenant, c.code
    from public.account_catalog c
  on conflict (tenant_id, code) do nothing;
  get diagnostics v = row_count;
  return v;
end $$;

create function public.seed_cost_centers(p_tenant uuid)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare v integer;
begin
  if p_tenant is null then
    raise exception 'SEED_CENTROS_TENANT_NULO';
  end if;
  insert into public.cost_centers (tenant_id, code, name)
  values (p_tenant, 'ADM', 'Administrativo'),
         (p_tenant, 'COM', 'Comercial'),
         (p_tenant, 'LOG', 'Logistica'),
         (p_tenant, 'FIN', 'Financeiro')
  on conflict (tenant_id, code) do nothing;
  get diagnostics v = row_count;
  return v;
end $$;

-- 7.3 Lançamento no diário (partida dobrada, idempotente).
create function public.journal_post(
  p_tenant uuid, p_competencia date, p_source_type text, p_source_id uuid,
  p_description text, p_document text, p_cost_center uuid, p_lines jsonb, p_idem text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare v_entry uuid; v_d numeric := 0; v_c numeric := 0; l jsonb; v_ok boolean;
begin
  if p_tenant is null then raise exception 'DIARIO_TENANT_NULO'; end if;
  if p_lines is null or jsonb_typeof(p_lines) <> 'array' or jsonb_array_length(p_lines) < 2 then
    raise exception 'DIARIO_LANCAMENTO_INVALIDO: precisa de pelo menos 2 linhas';
  end if;
  if p_idem is null then raise exception 'DIARIO_IDEMPOTENCIA_NULA'; end if;

  -- idempotência: repetir não duplica o lançamento
  select id into v_entry
    from public.journal_entries
   where tenant_id = p_tenant and idempotency_key = p_idem;
  if v_entry is not null then return v_entry; end if;

  -- garante o plano habilitado da empresa
  perform public.seed_chart_of_accounts(p_tenant);

  for l in select * from jsonb_array_elements(p_lines) loop
    if coalesce(l->>'code', '') = '' then
      raise exception 'DIARIO_LINHA_SEM_CONTA';
    end if;
    if coalesce((l->>'debit')::numeric, 0) < 0
       or coalesce((l->>'credit')::numeric, 0) < 0 then
      raise exception 'DIARIO_VALOR_NEGATIVO';
    end if;
    v_d := v_d + coalesce((l->>'debit')::numeric, 0);
    v_c := v_c + coalesce((l->>'credit')::numeric, 0);
  end loop;

  if v_d <> v_c then
    raise exception 'DIARIO_DESVIO: debito % <> credito %', v_d, v_c;
  end if;
  if v_d = 0 then
    raise exception 'DIARIO_LANCAMENTO_ZERADO';
  end if;

  -- toda conta usada precisa estar habilitada nesta empresa
  select bool_and(exists (
    select 1 from public.tenant_accounts ta
     where ta.tenant_id = p_tenant and ta.code = (x->>'code') and ta.ativo
  )) into v_ok
  from jsonb_array_elements(p_lines) x;
  if v_ok is distinct from true then
    raise exception 'DIARIO_CONTA_NAO_HABILITADA';
  end if;

  insert into public.journal_entries
    (tenant_id, competencia, entry_date, source_type, source_id,
     description, document, cost_center_id, idempotency_key, created_by)
  values
    (p_tenant, p_competencia, current_date, p_source_type, p_source_id,
     p_description, p_document, p_cost_center, p_idem, auth.uid())
  returning id into v_entry;

  insert into public.journal_entry_lines (entry_id, tenant_id, code, debit, credit)
  select v_entry, p_tenant,
         x->>'code',
         coalesce((x->>'debit')::numeric, 0),
         coalesce((x->>'credit')::numeric, 0)
    from jsonb_array_elements(p_lines) x;

  return v_entry;
end $$;

-- 7.4 Liquidação de parcela. Mudança da NDP: recebe p_tenant (era a empresa fixa …0001).
create function public.financial_settle(
  p_tenant uuid, p_installment_id uuid, p_amount numeric, p_method text,
  p_idempotency_key text, p_notes text default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_key text := coalesce(nullif(trim(p_idempotency_key), ''), '');
  v_settle uuid;
  v_inst record;
  v_paid numeric(12,2);
  v_status text;
begin
  if p_tenant is null then
    raise exception 'EMPRESA_OBRIGATORIA';
  end if;
  if length(v_key) < 8 then
    raise exception 'CHAVE_IDEMPOTENCIA_INVALIDA';
  end if;
  if p_amount is null or p_amount <= 0 then
    raise exception 'VALOR_INVALIDO';
  end if;
  if p_method is null or p_method not in ('pix', 'cartao', 'debito', 'dinheiro', 'boleto', 'transferencia') then
    raise exception 'METODO_INVALIDO: %', p_method;
  end if;

  select id into v_settle from public.financial_settlements
   where tenant_id = p_tenant and idempotency_key = v_key;
  if v_settle is not null then
    return jsonb_build_object('settlement_id', v_settle, 'duplicate', true);
  end if;

  select * into v_inst
    from public.financial_installments
   where id = p_installment_id and tenant_id = p_tenant
     for update;
  if not found then
    raise exception 'PARCELA_INEXISTENTE';
  end if;
  if v_inst.status in ('liquidado', 'cancelado') then
    raise exception 'PARCELA_ENCERRADA: %', v_inst.status;
  end if;
  if v_inst.paid_amount + p_amount > v_inst.principal_amount then
    raise exception 'SOBRELIQUIDACAO: parcela %, recebido %, pedido %',
      v_inst.principal_amount, v_inst.paid_amount, p_amount;
  end if;

  insert into public.financial_settlements
    (tenant_id, installment_id, type, amount, method, notes, idempotency_key)
  values
    (p_tenant, p_installment_id, 'liquidacao', p_amount, p_method,
     nullif(trim(coalesce(p_notes, '')), ''), v_key)
  returning id into v_settle;

  v_paid := v_inst.paid_amount + p_amount;
  v_status := case when v_paid >= v_inst.principal_amount then 'liquidado' else 'parcial' end;

  update public.financial_installments
     set paid_amount = v_paid,
         status = v_status,
         settled_at = case when v_status = 'liquidado' then now() else settled_at end
   where id = p_installment_id and tenant_id = p_tenant;

  update public.financial_titles t
     set status = case
       when not exists (
         select 1 from public.financial_installments i
          where i.title_id = t.id and i.status <> 'liquidado'
       ) then 'liquidado'
       when exists (
         select 1 from public.financial_installments i
          where i.title_id = t.id and i.paid_amount > 0
       ) then 'parcial'
       else 'aberto'
     end
   where id = v_inst.title_id and tenant_id = p_tenant;

  return jsonb_build_object(
    'settlement_id', v_settle,
    'installment_status', v_status,
    'duplicate', false
  );
end $$;

-- 7.5 Lançamentos automáticos de despesa e de liquidação (NDP 0022/0023).
create function public.post_expense_accounting(p_expense uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  r       record;
  v_lines jsonb;
begin
  -- relê a linha atual: o gatilho é adiado e amount/paid_at podem ter mudado.
  select id, tenant_id, competencia, description, account_code,
         cost_center_id, amount, paid_at
    into r
    from public.expenses
   where id = p_expense;

  if not found then return; end if;
  if r.amount is null or r.amount <= 0 then return; end if;

  if not exists (select 1 from public.account_catalog
                  where code = r.account_code and aceita_lancamento) then
    raise exception 'DESPESA_CONTA_NAO_FOLHA: % nao e conta folha do plano', r.account_code;
  end if;

  perform public.seed_chart_of_accounts(r.tenant_id);

  if exists (select 1 from public.journal_entries
              where tenant_id = r.tenant_id
                and idempotency_key = 'despesa:' || r.id) then
    return;
  end if;

  v_lines := jsonb_build_array(
    jsonb_build_object('code', r.account_code, 'debit', r.amount, 'credit', 0),
    jsonb_build_object('code', case when r.paid_at is null then '2.1.1' else '1.1.1' end,
                       'debit', 0, 'credit', r.amount)
  );

  perform public.journal_post(
    p_tenant       => r.tenant_id,
    p_competencia  => r.competencia,
    p_source_type  => 'despesa',
    p_source_id    => r.id,
    p_description  => 'Despesa: ' || r.description,
    p_document     => null,
    p_cost_center  => r.cost_center_id,
    p_lines        => v_lines,
    p_idem         => 'despesa:' || r.id
  );
end $$;

create function public.post_settlement_accounting(p_settlement uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  s        record;
  v_dir    text;
  v_origem text;
  v_lines  jsonb;
begin
  select id, tenant_id, type, amount, installment_id, created_at::date as liquidado
    into s
    from public.financial_settlements
   where id = p_settlement;

  if not found then return; end if;
  if s.amount is null or s.amount <= 0 then return; end if;

  select t.direction
    into v_dir
    from public.financial_installments i
    join public.financial_titles t on t.id = i.title_id and t.tenant_id = i.tenant_id
   where i.id = s.installment_id and i.tenant_id = s.tenant_id;

  if v_dir is null then return; end if;

  perform public.seed_chart_of_accounts(s.tenant_id);

  if s.type = 'estorno' then
    v_origem := 'ajuste';
  elsif v_dir = 'receivable' then
    v_origem := 'recebimento';
  else
    v_origem := 'pagamento';
  end if;

  if exists (select 1 from public.journal_entries
              where tenant_id = s.tenant_id
                and idempotency_key = 'titulo-' || coalesce(s.type, 'liquidacao') || ':' || s.id) then
    return;
  end if;

  if v_dir = 'receivable' then
    if coalesce(s.type, 'liquidacao') = 'estorno' then
      v_lines := jsonb_build_array(
        jsonb_build_object('code', '1.1.2', 'debit', s.amount, 'credit', 0),
        jsonb_build_object('code', '1.1.1', 'debit', 0,        'credit', s.amount));
    else
      v_lines := jsonb_build_array(
        jsonb_build_object('code', '1.1.1', 'debit', s.amount, 'credit', 0),
        jsonb_build_object('code', '1.1.2', 'debit', 0,        'credit', s.amount));
    end if;
  else
    if coalesce(s.type, 'liquidacao') = 'estorno' then
      v_lines := jsonb_build_array(
        jsonb_build_object('code', '1.1.1', 'debit', s.amount, 'credit', 0),
        jsonb_build_object('code', '2.1.1', 'debit', 0,        'credit', s.amount));
    else
      v_lines := jsonb_build_array(
        jsonb_build_object('code', '2.1.1', 'debit', s.amount, 'credit', 0),
        jsonb_build_object('code', '1.1.1', 'debit', 0,        'credit', s.amount));
    end if;
  end if;

  perform public.journal_post(
    p_tenant       => s.tenant_id,
    p_competencia  => s.liquidado,
    p_source_type  => v_origem,
    p_source_id    => s.id,
    p_description  => 'Liquidacao da parcela do titulo',
    p_document     => null,
    p_cost_center  => null,
    p_lines        => v_lines,
    p_idem         => 'titulo-' || coalesce(s.type, 'liquidacao') || ':' || s.id
  );
end $$;

create function public.trg_post_expense()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.post_expense_accounting(case when tg_op = 'DELETE' then old.id else new.id end);
  return null;
end $$;

create function public.trg_post_settlement()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.post_settlement_accounting(new.id);
  return null;
end $$;

create constraint trigger trg_post_expense_accounting after insert or update on public.expenses
  deferrable initially deferred
  for each row execute function public.trg_post_expense();
create constraint trigger trg_post_settlement_accounting after insert on public.financial_settlements
  deferrable initially deferred
  for each row execute function public.trg_post_settlement();

-- 8) DRE ------------------------------------------------------------------------------
-- security_invoker: quem consulta só soma o diário que a RLS deixa ver (a própria empresa).
create view public.v_dre with (security_invoker = true) as
select e.tenant_id,
       date_trunc('month', e.competencia::timestamptz)::date as mes,
       a.classe,
       a.tipo,
       a.dre_grupo,
       a.code,
       a.name,
       sum(l.debit) as total_debito,
       sum(l.credit) as total_credito,
       case when a.classe = 4 then sum(l.credit) - sum(l.debit)
            else sum(l.debit) - sum(l.credit) end as valor
  from public.journal_entry_lines l
  join public.journal_entries e on e.id = l.entry_id and e.tenant_id = l.tenant_id and e.status <> 'estornado'
  join public.account_catalog a on a.code = l.code
 where a.classe in (4, 5, 6)
 group by e.tenant_id, date_trunc('month', e.competencia::timestamptz)::date,
          a.classe, a.tipo, a.dre_grupo, a.code, a.name;

comment on view public.v_dre is
  'DRE por competência (mês), agrupada por seção (receita_bruta, deducoes_receita, custo_vendidos, despesa_operacional, outras_receitas, despesa_financeira, ir_csf). security_invoker: respeita a RLS do diário.';

-- 9) RLS e policies ---------------------------------------------------------------
-- Equipe: só a própria empresa, por varejo_tem_papel (nunca profiles).
-- Gestão (master, gerente): títulos, diário, despesas, plano, centros, conciliação.
-- Operacional (master, gerente, operador, vendedor): sessões e movimentos de caixa.
alter table public.account_catalog enable row level security;
alter table public.tenant_accounts enable row level security;
alter table public.cost_centers enable row level security;
alter table public.caixa_sessions enable row level security;
alter table public.caixa_movements enable row level security;
alter table public.financial_titles enable row level security;
alter table public.financial_installments enable row level security;
alter table public.financial_settlements enable row level security;
alter table public.journal_entries enable row level security;
alter table public.journal_entry_lines enable row level security;
alter table public.expenses enable row level security;
alter table public.bank_extratos enable row level security;
alter table public.bank_linhas enable row level security;

create policy account_catalog_equipe_le on public.account_catalog
  for select to authenticated
  using (true);

create policy tenant_accounts_gestao_le on public.tenant_accounts
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente']));

create policy cost_centers_gestao_le on public.cost_centers
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente']));

create policy caixa_sessions_operacional_le on public.caixa_sessions
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente', 'operador', 'vendedor']));

create policy caixa_movements_operacional_le on public.caixa_movements
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente', 'operador', 'vendedor']));

create policy financial_titles_gestao_le on public.financial_titles
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente']));

create policy financial_installments_gestao_le on public.financial_installments
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente']));

create policy financial_settlements_gestao_le on public.financial_settlements
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente']));

create policy journal_entries_gestao_le on public.journal_entries
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente']));

create policy journal_entry_lines_gestao_le on public.journal_entry_lines
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente']));

create policy expenses_gestao_le on public.expenses
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente']));

create policy bank_extratos_gestao_le on public.bank_extratos
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente']));

create policy bank_linhas_gestao_le on public.bank_linhas
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente']));

-- 10) Privilégios --------------------------------------------------------------------
-- O Supabase dá ALL a anon/authenticated em toda tabela nova de public: tira tudo e
-- devolve só a leitura a authenticated. anon não lê nada do financeiro.
revoke all on table
  public.account_catalog, public.tenant_accounts, public.cost_centers,
  public.caixa_sessions, public.caixa_movements,
  public.financial_titles, public.financial_installments, public.financial_settlements,
  public.journal_entries, public.journal_entry_lines, public.expenses,
  public.bank_extratos, public.bank_linhas, public.v_dre
  from anon, authenticated;

grant select on table
  public.account_catalog, public.tenant_accounts, public.cost_centers,
  public.caixa_sessions, public.caixa_movements,
  public.financial_titles, public.financial_installments, public.financial_settlements,
  public.journal_entries, public.journal_entry_lines, public.expenses,
  public.bank_extratos, public.bank_linhas, public.v_dre
  to authenticated;

grant all on table
  public.account_catalog, public.tenant_accounts, public.cost_centers,
  public.caixa_sessions, public.caixa_movements,
  public.financial_titles, public.financial_installments, public.financial_settlements,
  public.journal_entries, public.journal_entry_lines, public.expenses,
  public.bank_extratos, public.bank_linhas, public.v_dre
  to service_role;

-- Funções: ninguém além do servidor (service_role) chama. Os gatilhos continuam disparando.
revoke execute on function
  public.caixa_movements_immutable(), public.financial_settlements_immutable(),
  public.journal_entries_immutable(), public.journal_lines_immutable(),
  public.journal_check_balance(), public.journal_line_leaf_check(),
  public.seed_chart_of_accounts(uuid), public.seed_cost_centers(uuid),
  public.journal_post(uuid, date, text, uuid, text, text, uuid, jsonb, text),
  public.financial_settle(uuid, uuid, numeric, text, text, text),
  public.post_expense_accounting(uuid), public.post_settlement_accounting(uuid),
  public.trg_post_expense(), public.trg_post_settlement()
  from public, anon, authenticated;

grant execute on function
  public.seed_chart_of_accounts(uuid), public.seed_cost_centers(uuid),
  public.journal_post(uuid, date, text, uuid, text, text, uuid, jsonb, text),
  public.financial_settle(uuid, uuid, numeric, text, text, text),
  public.post_expense_accounting(uuid), public.post_settlement_accounting(uuid)
  to service_role;

-- (commit do arquivo original: a transacao e a deste arquivo)

-- verificacao 0074
insert into g1_verificacao (migration, checagem, ok)
select '0074', v.checagem, v.ok from (
-- VERIFICAÇÃO PÓS-APLICAÇÃO 0074 · M56-G1 · Espelho NDP: financeiro
-- Somente leitura. Cada linha deve sair com ok = true.

with esperadas(nome) as (
  values ('account_catalog'), ('tenant_accounts'), ('cost_centers'), ('caixa_sessions'),
         ('caixa_movements'), ('financial_titles'), ('financial_installments'),
         ('financial_settlements'), ('journal_entries'), ('journal_entry_lines'),
         ('expenses'), ('bank_extratos'), ('bank_linhas')
)
select 'tabela ' || e.nome || ' existe com RLS' as checagem,
       coalesce(c.relrowsecurity, false) as ok
  from esperadas e
  left join pg_class c
    on c.relname = e.nome
   and c.relnamespace = 'public'::regnamespace
   and c.relkind = 'r'

union all
select '12 tabelas com tenant_id: FK para tenants com on delete restrict',
       count(*) = 12
  from pg_constraint k
  join pg_class c on c.oid = k.conrelid
 where c.relnamespace = 'public'::regnamespace
   and c.relname in ('tenant_accounts', 'cost_centers', 'caixa_sessions', 'caixa_movements',
                     'financial_titles', 'financial_installments', 'financial_settlements',
                     'journal_entries', 'journal_entry_lines', 'expenses', 'bank_extratos', 'bank_linhas')
   and k.contype = 'f'
   and k.confrelid = 'public.tenants'::regclass
   and k.confdeltype = 'r'

union all
select '7 FKs internas compostas (pai da mesma empresa)',
       count(*) = 7
  from pg_constraint k
 where k.contype = 'f'
   and k.connamespace = 'public'::regnamespace
   and k.conname in ('caixa_movements_sessao_mesma_empresa_fkey',
                     'financial_installments_titulo_mesma_empresa_fkey',
                     'financial_settlements_parcela_mesma_empresa_fkey',
                     'journal_entries_centro_mesma_empresa_fkey',
                     'journal_entry_lines_lancamento_mesma_empresa_fkey',
                     'expenses_centro_mesma_empresa_fkey',
                     'bank_linhas_extrato_mesma_empresa_fkey')
   and array_length(k.conkey, 1) = 2

union all
select 'caixa_sessions aceita FK composta (tenant_id, id) para a 0075',
       exists (select 1 from pg_constraint
                where conname = 'caixa_sessions_tenant_id_id_key' and contype = 'u')

union all
select 'um caixa aberto por empresa (indice unico parcial)',
       exists (select 1 from pg_indexes
                where schemaname = 'public' and indexname = 'caixa_sessions_one_open'
                  and indexdef ilike '%unique%' and indexdef ilike '%aberto%')

union all
select 'account_catalog: 60 contas, 39 aceitam lancamento',
       (select count(*) = 60 and count(*) filter (where aceita_lancamento) = 39
          from public.account_catalog)

union all
select 'tenant_accounts e cost_centers sem carga (fica para a 0078)',
       not exists (select 1 from public.tenant_accounts)
   and not exists (select 1 from public.cost_centers)

union all
select 'v_dre roda com quem consulta (security_invoker)',
       coalesce((select 'security_invoker=true' = any (c.reloptions)
                   from pg_class c
                  where c.relname = 'v_dre' and c.relnamespace = 'public'::regnamespace
                    and c.relkind = 'v'), false)

union all
select '13 policies de leitura nas tabelas da 0074',
       count(*) = 13
  from pg_policies
 where schemaname = 'public'
   and tablename in ('account_catalog', 'tenant_accounts', 'cost_centers', 'caixa_sessions',
                     'caixa_movements', 'financial_titles', 'financial_installments',
                     'financial_settlements', 'journal_entries', 'journal_entry_lines',
                     'expenses', 'bank_extratos', 'bank_linhas')
   and cmd = 'SELECT'

union all
select '12 policies de equipe usam varejo_tem_papel e nenhuma usa profiles',
       count(*) filter (where qual ilike '%varejo_tem_papel%') = 12
   and count(*) filter (where qual ilike '%profiles%') = 0
  from pg_policies
 where schemaname = 'public'
   and tablename in ('tenant_accounts', 'cost_centers', 'caixa_sessions',
                     'caixa_movements', 'financial_titles', 'financial_installments',
                     'financial_settlements', 'journal_entries', 'journal_entry_lines',
                     'expenses', 'bank_extratos', 'bank_linhas')

union all
select 'anon sem leitura em nada do financeiro',
       not bool_or(has_table_privilege('anon', ('public.' || t)::regclass, 'SELECT'))
  from unnest(array['account_catalog', 'tenant_accounts', 'cost_centers', 'caixa_sessions',
                    'caixa_movements', 'financial_titles', 'financial_installments',
                    'financial_settlements', 'journal_entries', 'journal_entry_lines',
                    'expenses', 'bank_extratos', 'bank_linhas', 'v_dre']) t

union all
select 'authenticated so le (sem insert, update, delete)',
       not bool_or(has_table_privilege('authenticated', ('public.' || t)::regclass, 'INSERT, UPDATE, DELETE, TRUNCATE'))
  from unnest(array['account_catalog', 'tenant_accounts', 'cost_centers', 'caixa_sessions',
                    'caixa_movements', 'financial_titles', 'financial_installments',
                    'financial_settlements', 'journal_entries', 'journal_entry_lines',
                    'expenses', 'bank_extratos', 'bank_linhas', 'v_dre']) t

union all
select '14 funcoes da 0074 com search_path vazio',
       count(*) = 14
  from pg_proc p
 where p.pronamespace = 'public'::regnamespace
   and p.proname in ('caixa_movements_immutable', 'financial_settlements_immutable',
                     'journal_entries_immutable', 'journal_lines_immutable',
                     'journal_check_balance', 'journal_line_leaf_check',
                     'seed_chart_of_accounts', 'seed_cost_centers', 'journal_post',
                     'financial_settle', 'post_expense_accounting',
                     'post_settlement_accounting', 'trg_post_expense', 'trg_post_settlement')
   and p.proconfig @> array['search_path=""']

union all
select 'nenhuma funcao da 0074 executavel por anon ou authenticated',
       not bool_or(has_function_privilege('anon', p.oid, 'EXECUTE')
                or has_function_privilege('authenticated', p.oid, 'EXECUTE'))
  from pg_proc p
 where p.pronamespace = 'public'::regnamespace
   and p.proname in ('caixa_movements_immutable', 'financial_settlements_immutable',
                     'journal_entries_immutable', 'journal_lines_immutable',
                     'journal_check_balance', 'journal_line_leaf_check',
                     'seed_chart_of_accounts', 'seed_cost_centers', 'journal_post',
                     'financial_settle', 'post_expense_accounting',
                     'post_settlement_accounting', 'trg_post_expense', 'trg_post_settlement')

union all
select 'financial_settle recebe p_tenant (sem empresa fixa)',
       to_regprocedure('public.financial_settle(uuid,uuid,numeric,text,text,text)') is not null

union all
select 'nenhuma funcao da 0074 com a empresa fixa 0001 ou dado da NDP',
       not exists (
         select 1 from pg_proc p
          where p.pronamespace = 'public'::regnamespace
            and p.proname in ('seed_chart_of_accounts', 'seed_cost_centers', 'journal_post',
                              'financial_settle', 'post_expense_accounting', 'post_settlement_accounting')
            and (p.prosrc like '%00000000-0000-0000-0000-000000000001%' or p.prosrc ilike '%nuvemdepapel%'))

union all
select '8 gatilhos do financeiro (6 comuns + 2 de lancamento automatico)',
       count(*) = 8
  from pg_trigger g
  join pg_class c on c.oid = g.tgrelid
 where c.relnamespace = 'public'::regnamespace
   and not g.tgisinternal
   and g.tgname in ('trg_caixa_movements_immutable', 'trg_financial_settlements_immutable',
                    'trg_journal_entries_immutable', 'trg_journal_lines_immutable',
                    'trg_journal_line_leaf', 'trg_journal_balance',
                    'trg_post_expense_accounting', 'trg_post_settlement_accounting')
) v;

do $$
declare v_falhas text;
begin
  select string_agg(checagem, ' | ') into v_falhas from g1_verificacao where migration = '0074' and ok is not true;
  if v_falhas is not null then
    raise exception 'VERIFICACAO 0074 FALHOU (nada foi gravado): %', v_falhas;
  end if;
end;
$$;

-- ======================================================================================
-- 0075
-- ======================================================================================

-- preflight 0075
-- PREFLIGHT 0075 · M56-G1 · Espelho NDP: pedidos, PDV, vendas e checkout
-- Somente leitura. Rodar antes de aplicar 0075 (estado 0072, 0073 e 0074 aplicadas).
-- Sem exceção = pronto para aplicar.

do $$
declare
  v_existentes text;
begin
  if to_regprocedure('public.varejo_proximo_numero(uuid,text)') is null
     or to_regprocedure('public.varejo_tem_papel(uuid,text[])') is null then
    raise exception 'PREFLIGHT 1 FALHOU: funções da 0072 ausentes (aplicar 0072 antes)';
  end if;
  if to_regclass('public.item_stock') is null
     or to_regprocedure('public.register_stock_movement(uuid,text,integer,text,uuid,text,uuid)') is null then
    raise exception 'PREFLIGHT 2 FALHOU: estoque da 0073 ausente (aplicar 0073 antes)';
  end if;
  if to_regclass('public.caixa_sessions') is null
     or to_regprocedure('public.financial_settle(uuid,uuid,numeric,text,text,text)') is null
     or to_regprocedure('public.journal_post(uuid,date,text,uuid,text,text,uuid,jsonb,text)') is null then
    raise exception 'PREFLIGHT 3 FALHOU: financeiro da 0074 ausente (aplicar 0074 antes)';
  end if;
  if not exists (select 1 from pg_constraint where conname = 'caixa_sessions_tenant_id_id_key' and contype = 'u') then
    raise exception 'PREFLIGHT 4 FALHOU: caixa_sessions sem unique (tenant_id, id) da 0074';
  end if;
  if current_setting('server_version_num')::integer < 150000 then
    raise exception 'PREFLIGHT 5 FALHOU: Postgres % não aceita "on delete set null (coluna)"; precisa 15 ou mais',
      current_setting('server_version');
  end if;

  select string_agg(c.relname, ', ' order by c.relname)
    into v_existentes
    from pg_class c
   where c.relnamespace = 'public'::regnamespace
     and c.relname = any (array[
       'varejo_orders', 'varejo_order_items', 'quote_requests', 'quote_request_items',
       'corporate_alerts', 'webhook_events', 'v_comissao',
       'idx_varejo_orders_tenant', 'idx_varejo_orders_customer', 'idx_varejo_orders_etapa',
       'idx_varejo_orders_loja_pendente', 'idx_varejo_orders_seller', 'idx_varejo_orders_user',
       'idx_varejo_orders_corporate_account', 'varejo_orders_pedido_numero_key',
       'varejo_orders_venda_numero_key', 'varejo_orders_tenant_idempotency',
       'idx_varejo_order_items_order', 'idx_quote_requests_status', 'idx_quote_items_quote'
     ]);
  if v_existentes is not null then
    raise exception 'PREFLIGHT 6 FALHOU: já existem no schema public: %', v_existentes;
  end if;

  select string_agg(p.proname, ', ' order by p.proname)
    into v_existentes
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace
     and p.proname in ('reserve_order_stock', 'settle_order_stock', 'release_order_stock',
                       'enforce_orders_transition', 'garantir_titulo_web', 'orders_titulo_web',
                       'pdv_open_cash', 'pdv_cash_supply', 'pdv_close_cash', 'pdv_register_sale',
                       'post_order_accounting', 'trg_post_order', 'sale_cancel',
                       'manual_register_sale', 'vendas_convert_to_sale', 'vendas_import_loja',
                       'corporate_credit', 'corporate_place_order');
  if v_existentes is not null then
    raise exception 'PREFLIGHT 7 FALHOU: funções já existem: %', v_existentes;
  end if;

  select string_agg(conname, ', ' order by conname)
    into v_existentes
    from pg_constraint
   where connamespace = 'public'::regnamespace
     and conname in ('customers_tenant_id_id_key', 'sellers_tenant_id_id_key',
                     'corporate_accounts_tenant_id_id_key', 'caixa_movements_pedido_mesma_empresa_fkey');
  if v_existentes is not null then
    raise exception 'PREFLIGHT 8 FALHOU: constraints já existem: %', v_existentes;
  end if;

  raise notice 'PREFLIGHT 0075 OK: pode aplicar';
end;
$$;

-- migration 0075
-- 0075 · M56-G1 · Espelho NDP: pedidos, PDV, vendas e checkout
-- Origem: formato final depois das migrations da NDP 0003, 0006, 0007, 0008, 0012, 0015,
--         0018, 0022, 0023, 0024, 0025, 0036, 0040, 0049, 0050, 0054, 0059, 0060 e 0061,
--         extraído de um banco descartável com pg_dump --schema-only.
-- Mapa: docs/m56/G1-MAPA-ESPELHO.md (3.1, 3.7, 3.8). Decisões aplicadas: D25, 4.3, 4.4, 4.7, 4.8.
--   * orders / order_items viram varejo_orders / varejo_order_items (D25): o portal já tem orders.
--   * Toda função recebe p_tenant e confere a empresa do pedido (nada de …0001).
--   * Números V- e P- por empresa em varejo_numeracao (4.4); as sequências globais não entram.
--   * Cliente balcão por customers.balcao (4.8); e-mails com domínio da NDP saem.
--   * FKs compostas (tenant_id, x): pedido, item, cliente, caixa, vendedor e conta corporativa
--     precisam ser da mesma empresa. customers, sellers e corporate_accounts ganham unique (tenant_id, id).
--   * entregas, entrega_eventos (0077) e nfe_emissoes (0076) ainda não existem: as funções só
--     tocam nelas quando to_regclass encontra a tabela. Pedido com entrega antes da 0077 é recusado.
--   * Contabilidade do pedido (post_order_accounting) fica aqui, pela regra do mapa 3.8.
-- Acesso: anon sem nada. O comprador lê os próprios pedidos; a gestão lê os alertas corporativos
--   da própria empresa. Toda escrita e toda função: só service_role.
-- Depende de 0072, 0073 e 0074.

-- (begin do arquivo original: a transacao e a deste arquivo)

-- 1) Alvos das FKs compostas (tabelas do próprio espelho, criadas na 0072) -------------
alter table public.customers
  add constraint customers_tenant_id_id_key unique (tenant_id, id);
alter table public.sellers
  add constraint sellers_tenant_id_id_key unique (tenant_id, id);
alter table public.corporate_accounts
  add constraint corporate_accounts_tenant_id_id_key unique (tenant_id, id);

-- 2) Pedidos (NDP orders) -----------------------------------------------------------
create table public.varejo_orders (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  customer_id uuid not null,
  channel public.sales_channel not null default 'varejo',
  status text not null default 'processando',
  total_amount numeric(10,2) not null,
  created_at timestamptz not null default now(),
  user_id uuid references auth.users(id) on delete set null,
  address_snapshot jsonb,
  payment_method text,
  mp_preference_id text,
  mp_payment_id text,
  idempotency_key text,
  discount_amount numeric(10,2) not null default 0,
  origem text not null default 'erp',
  caixa_sessao_id uuid,
  etapa text,
  pedido_numero text,
  venda_numero text,
  convertido_em timestamptz,
  cancelado_em timestamptz,
  frete numeric(12,2) not null default 0,
  condicao text not null default 'À vista',
  seller_id uuid,
  mp_init_point text,
  cancelado_motivo text,
  cancelado_por uuid references auth.users(id) on delete set null,
  corporate_account_id uuid,
  documento_cupom text,
  constraint varejo_orders_cancelado_motivo_check check (
    cancelado_motivo is null or char_length(cancelado_motivo) between 5 and 500),
  constraint varejo_orders_condicao_check check (
    condicao in ('À vista', '30 dias', '30/60', '30/60/90')
    or condicao ~ '^[0-9]{1,2}x$' or condicao ~ '^[0-9]{1,3} dias$'),
  constraint varejo_orders_discount_amount_check check (discount_amount >= 0),
  constraint varejo_orders_documento_cupom_check check (
    documento_cupom is null or documento_cupom ~ '^([0-9]{11}|[0-9]{14})$'),
  constraint varejo_orders_etapa_check check (etapa is null or etapa in ('pedido', 'venda')),
  constraint varejo_orders_frete_check check (frete >= 0),
  constraint varejo_orders_origem_check check (origem in ('erp', 'pdv', 'loja', 'manual', 'corporativo')),
  constraint varejo_orders_payment_method_check check (
    payment_method in ('pix', 'cartao', 'boleto', 'dinheiro', 'debito', 'fiado')),
  constraint varejo_orders_status_check check (
    status in ('aguardando_pagamento', 'pago', 'processando', 'em_rota', 'entregue', 'cancelado')),
  constraint varejo_orders_total_amount_check check (total_amount >= 0),
  constraint varejo_orders_tenant_id_id_key unique (tenant_id, id),
  constraint varejo_orders_cliente_mesma_empresa_fkey foreign key (tenant_id, customer_id)
    references public.customers (tenant_id, id) on delete restrict,
  constraint varejo_orders_caixa_mesma_empresa_fkey foreign key (tenant_id, caixa_sessao_id)
    references public.caixa_sessions (tenant_id, id) on delete set null (caixa_sessao_id),
  constraint varejo_orders_vendedor_mesma_empresa_fkey foreign key (tenant_id, seller_id)
    references public.sellers (tenant_id, id) on delete set null (seller_id),
  constraint varejo_orders_conta_corp_mesma_empresa_fkey foreign key (tenant_id, corporate_account_id)
    references public.corporate_accounts (tenant_id, id) on delete set null (corporate_account_id)
);

comment on table public.varejo_orders is
  'Pedidos e vendas do varejo (NDP orders, D25). O portal já tem public.orders, que não é tocada.';
comment on column public.varejo_orders.seller_id is
  'Vendedor responsável (sellers.id, mesma empresa). on delete set null: apagar o vendedor não apaga o histórico.';
comment on column public.varejo_orders.documento_cupom is
  'CPF (11) ou CNPJ (14) só com dígitos, impresso no comprovante NÃO fiscal da venda direta. Não é o documento do cliente.';

create index idx_varejo_orders_tenant on public.varejo_orders (tenant_id);
create index idx_varejo_orders_customer on public.varejo_orders (customer_id);
create index idx_varejo_orders_etapa on public.varejo_orders (tenant_id, etapa, created_at desc);
create index idx_varejo_orders_loja_pendente on public.varejo_orders (tenant_id, created_at desc)
  where origem = 'loja' and pedido_numero is null;
create index idx_varejo_orders_seller on public.varejo_orders (tenant_id, seller_id, created_at desc);
create index idx_varejo_orders_user on public.varejo_orders (user_id, created_at desc);
create index idx_varejo_orders_corporate_account on public.varejo_orders (corporate_account_id)
  where corporate_account_id is not null;
create unique index varejo_orders_pedido_numero_key on public.varejo_orders (tenant_id, pedido_numero)
  where pedido_numero is not null;
create unique index varejo_orders_venda_numero_key on public.varejo_orders (tenant_id, venda_numero)
  where venda_numero is not null;
create unique index varejo_orders_tenant_idempotency on public.varejo_orders (tenant_id, idempotency_key)
  where idempotency_key is not null;

create table public.varejo_order_items (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  order_id uuid not null,
  item_id uuid,
  sku text not null,
  name text not null,
  unit_price numeric(10,2) not null check (unit_price >= 0),
  quantity integer not null check (quantity > 0),
  total numeric(10,2) not null check (total >= 0),
  constraint varejo_order_items_pedido_mesma_empresa_fkey foreign key (tenant_id, order_id)
    references public.varejo_orders (tenant_id, id) on delete cascade,
  constraint varejo_order_items_item_mesma_empresa_fkey foreign key (tenant_id, item_id)
    references public.catalog_items (tenant_id, id) on delete set null (item_id)
);

create index idx_varejo_order_items_order on public.varejo_order_items (order_id);

-- O caixa da 0074 guardava order_id sem FK: agora aponta para o pedido da mesma empresa.
alter table public.caixa_movements
  add constraint caixa_movements_pedido_mesma_empresa_fkey foreign key (tenant_id, order_id)
  references public.varejo_orders (tenant_id, id) on delete restrict;

comment on column public.caixa_movements.order_id is 'Pedido da venda (varejo_orders, mesma empresa).';

-- 3) Orçamento sob consulta (NDP 0049/0050) -------------------------------------------
create table public.quote_requests (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  customer_id uuid not null,
  cep text not null check (cep ~ '^[0-9]{8}$'),
  prazo_encomenda_dias integer check (prazo_encomenda_dias is null or prazo_encomenda_dias between 1 and 365),
  mensagem text check (mensagem is null or char_length(mensagem) <= 1000),
  status text not null default 'novo' check (status in ('novo', 'em_atendimento', 'respondido', 'fechado')),
  created_at timestamptz not null default now(),
  constraint quote_requests_tenant_id_id_key unique (tenant_id, id),
  constraint quote_requests_cliente_mesma_empresa_fkey foreign key (tenant_id, customer_id)
    references public.customers (tenant_id, id) on delete restrict
);

create index idx_quote_requests_status on public.quote_requests (tenant_id, status, created_at desc);

create table public.quote_request_items (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  quote_id uuid not null,
  item_id uuid,
  sku text not null,
  product_name text not null,
  quantidade integer not null check (quantidade between 1 and 10000),
  tipo_prazo text not null check (tipo_prazo in ('estoque', 'encomenda')),
  created_at timestamptz not null default now(),
  constraint quote_request_items_orcamento_mesma_empresa_fkey foreign key (tenant_id, quote_id)
    references public.quote_requests (tenant_id, id) on delete cascade,
  constraint quote_request_items_item_mesma_empresa_fkey foreign key (tenant_id, item_id)
    references public.catalog_items (tenant_id, id) on delete set null (item_id)
);

create index idx_quote_items_quote on public.quote_request_items (quote_id);

-- 4) Alerta corporativo (NDP 0059) ----------------------------------------------------
create table public.corporate_alerts (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  order_id uuid not null,
  account_id uuid,
  canal text not null check (canal in ('whatsapp', 'email')),
  status text not null default 'pendente' check (status in ('pendente', 'enviado', 'falhou')),
  erro text,
  created_at timestamptz not null default now(),
  constraint corporate_alerts_order_id_key unique (order_id),
  constraint corporate_alerts_pedido_mesma_empresa_fkey foreign key (tenant_id, order_id)
    references public.varejo_orders (tenant_id, id) on delete cascade,
  constraint corporate_alerts_conta_mesma_empresa_fkey foreign key (tenant_id, account_id)
    references public.corporate_accounts (tenant_id, id) on delete set null (account_id)
);

comment on table public.corporate_alerts is
  'Trilha do aviso de pedido corporativo (WhatsApp/e-mail); um por pedido (0059).';

-- 5) Eventos de webhook (NDP 0006) -----------------------------------------------------
-- Na NDP a unicidade era global; aqui a empresa entra na chave (cada loja tem sua conta).
create table public.webhook_events (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  provider text not null,
  external_id text not null,
  event_type text not null,
  payload jsonb,
  processed_at timestamptz not null default now(),
  constraint webhook_events_tenant_provider_external_event_key
    unique (tenant_id, provider, external_id, event_type)
);

comment on table public.webhook_events is
  'Idempotência dos webhooks do varejo, por empresa. Diferente de loja_webhook_events (loja M55), que não é tocada.';

-- 6) Comissão por vendedor (NDP 0024) ----------------------------------------------------
create view public.v_comissao
with (security_invoker = true) as
select o.tenant_id,
       o.seller_id,
       s.name as vendedor,
       date_trunc('month', o.created_at)::date as periodo,
       count(*) as pedidos,
       coalesce(sum(o.total_amount), 0) as base,
       s.commission_pct as pct,
       round(coalesce(sum(o.total_amount), 0) * s.commission_pct / 100.0, 2) as comissao
  from public.varejo_orders o
  join public.sellers s on s.id = o.seller_id and s.tenant_id = o.tenant_id
 where o.status not in ('aguardando_pagamento', 'cancelado')
 group by o.tenant_id, o.seller_id, s.name, s.commission_pct, date_trunc('month', o.created_at)::date;

comment on view public.v_comissao is
  'Comissão por vendedor e por mês. Base = pedidos faturados. Percentual de sellers.commission_pct. security_invoker: respeita a RLS de quem consulta.';

-- 7) Estoque do pedido (NDP 0007), com a empresa conferida --------------------------------
create function public.reserve_order_stock(p_tenant uuid, p_order_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare r record;
begin
  if not exists (select 1 from public.varejo_orders
                  where id = p_order_id and tenant_id = p_tenant) then
    raise exception 'PEDIDO_INEXISTENTE: %', p_order_id;
  end if;
  for r in
    select item_id, quantity from public.varejo_order_items
     where order_id = p_order_id and tenant_id = p_tenant and item_id is not null
  loop
    perform public.register_stock_movement(
      r.item_id, 'reserva', r.quantity, 'order', p_order_id, null, null);
  end loop;
end $$;

create function public.settle_order_stock(p_tenant uuid, p_order_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare r record;
begin
  -- trava o pedido: serializa webhook x estorno x expedição
  perform 1 from public.varejo_orders
   where id = p_order_id and tenant_id = p_tenant
     for update;
  if not found then
    raise exception 'PEDIDO_INEXISTENTE: %', p_order_id;
  end if;
  for r in
    select item_id, quantity from public.varejo_order_items
     where order_id = p_order_id and tenant_id = p_tenant and item_id is not null
  loop
    if not exists (
      select 1 from public.stock_movements
       where tenant_id = p_tenant and reference_id = p_order_id
         and item_id = r.item_id and movement_type = 'venda'
    ) then
      perform public.register_stock_movement(
        r.item_id, 'venda', r.quantity, 'order', p_order_id, null, null);
      perform public.register_stock_movement(
        r.item_id, 'liberacao', r.quantity, 'order', p_order_id, 'consumo da reserva', null);
    end if;
  end loop;
end $$;

create function public.release_order_stock(p_tenant uuid, p_order_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare r record;
begin
  perform 1 from public.varejo_orders
   where id = p_order_id and tenant_id = p_tenant
     for update;
  if not found then
    raise exception 'PEDIDO_INEXISTENTE: %', p_order_id;
  end if;
  for r in
    select item_id, quantity from public.varejo_order_items
     where order_id = p_order_id and tenant_id = p_tenant and item_id is not null
  loop
    if exists (
      select 1 from public.stock_movements
       where tenant_id = p_tenant and reference_id = p_order_id
         and item_id = r.item_id and movement_type = 'venda'
    ) then
      if not exists (
        select 1 from public.stock_movements
         where tenant_id = p_tenant and reference_id = p_order_id
           and item_id = r.item_id and movement_type = 'devolucao'
      ) then
        perform public.register_stock_movement(
          r.item_id, 'devolucao', r.quantity, 'order', p_order_id,
          'cancelamento com pagamento estornado', null);
      end if;
    elsif exists (
      select 1 from public.stock_movements
       where tenant_id = p_tenant and reference_id = p_order_id
         and item_id = r.item_id and movement_type = 'reserva'
    ) then
      if not exists (
        select 1 from public.stock_movements
         where tenant_id = p_tenant and reference_id = p_order_id
           and item_id = r.item_id and movement_type = 'liberacao'
      ) then
        perform public.register_stock_movement(
          r.item_id, 'liberacao', r.quantity, 'order', p_order_id,
          'cancelamento antes do pagamento', null);
      end if;
    end if;
    -- item sem controle de estoque: nenhum movimento, nada a devolver
  end loop;
end $$;

-- 8) Transição de status (NDP 0007) ------------------------------------------------------
create function public.enforce_orders_transition()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.status = old.status then
    return new;
  end if;
  if (old.status = 'aguardando_pagamento' and new.status in ('pago', 'cancelado'))
    or (old.status = 'pago' and new.status in ('processando', 'cancelado'))
    or (old.status = 'processando' and new.status in ('em_rota', 'cancelado'))
    or (old.status = 'em_rota' and new.status in ('entregue', 'cancelado'))
  then
    return new;
  end if;
  raise exception 'TRANSICAO_INVALIDA: % -> %', old.status, new.status;
end $$;

create trigger trg_orders_transition
  before update of status on public.varejo_orders
  for each row execute function public.enforce_orders_transition();

-- 9) Título a receber do checkout web (NDP 0025) ------------------------------------------
create function public.garantir_titulo_web(
  p_tenant uuid, p_order uuid, p_origem text, p_status text, p_total numeric, p_customer uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_key       text := 'web:' || p_order::text;
  v_titulo    uuid;
  v_liquidado boolean;
begin
  -- só o checkout web; PDV e venda manual ficam de fora.
  if p_origem is distinct from 'loja' then
    return;
  end if;

  -- UM título por pedido, seja quem o tenha criado: a identidade é source_id.
  select id into v_titulo
    from public.financial_titles
   where tenant_id = p_tenant and source_id = p_order
   limit 1;

  if p_status in ('pago', 'processando', 'em_rota', 'entregue') then
    if v_titulo is not null then
      return;
    end if;
    if p_total is null or p_total <= 0 then
      return;
    end if;

    v_titulo := gen_random_uuid();
    insert into public.financial_titles
      (id, tenant_id, code, direction, status, principal_amount, issue_date,
       due_date, source_type, source_id, customer_id, idempotency_key, notes)
    values
      (v_titulo, p_tenant, 'FIN-' || upper(substr(v_titulo::text, 1, 8)),
       'receivable', 'aberto', p_total, current_date, current_date + 1,
       'web', p_order, p_customer, v_key,
       'Venda da loja online (checkout web)');

    insert into public.financial_installments
      (tenant_id, title_id, number, due_date, principal_amount)
    values
      (p_tenant, v_titulo, 1, current_date + 1, p_total);
    return;
  end if;

  if p_status = 'cancelado' then
    if v_titulo is null then
      return;
    end if;

    select exists (
      select 1 from public.financial_installments i
       where i.tenant_id = p_tenant and i.title_id = v_titulo
         and (i.paid_amount > 0 or i.status in ('liquidado', 'parcial'))
    ) into v_liquidado;
    if v_liquidado then
      return;
    end if;

    update public.financial_installments
       set status = 'cancelado'
     where tenant_id = p_tenant and title_id = v_titulo
       and status in ('aberto', 'vencido');

    update public.financial_titles
       set status = 'cancelado'
     where tenant_id = p_tenant and id = v_titulo
       and status in ('aberto', 'parcial');
  end if;
end $$;

create function public.orders_titulo_web()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  perform public.garantir_titulo_web(
    new.tenant_id, new.id, new.origem, new.status, new.total_amount, new.customer_id);
  return null;
end $$;

create trigger trg_orders_titulo_web
  after insert or update of status on public.varejo_orders
  for each row when (new.origem = 'loja')
  execute function public.orders_titulo_web();

-- 10) Caixa do PDV (NDP 0036/0040), por empresa ---------------------------------------
create function public.pdv_open_cash(
  p_tenant uuid, p_opening_amount numeric, p_operator_id uuid, p_idempotency_key text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id  uuid;
  v_key text := coalesce(nullif(trim(p_idempotency_key), ''), '');
begin
  if p_tenant is null then
    raise exception 'EMPRESA_OBRIGATORIA';
  end if;
  if length(v_key) < 8 then
    raise exception 'CHAVE_IDEMPOTENCIA_INVALIDA';
  end if;
  if p_opening_amount is null or p_opening_amount < 0 then
    raise exception 'ABERTURA_INVALIDA';
  end if;

  select id into v_id from public.caixa_sessions
   where tenant_id = p_tenant and idempotency_key = v_key;
  if v_id is not null then
    return jsonb_build_object('session_id', v_id, 'duplicate', true);
  end if;

  begin
    insert into public.caixa_sessions (tenant_id, operator_id, opening_amount, idempotency_key)
    values (p_tenant, p_operator_id, p_opening_amount, v_key)
    returning id into v_id;
  exception when unique_violation then
    -- corrida com outra abertura: devolve a sessão vencedora
    select id into v_id from public.caixa_sessions
     where tenant_id = p_tenant and status = 'aberto';
    if v_id is null then raise; end if;
    return jsonb_build_object('session_id', v_id, 'duplicate', true);
  end;

  if p_opening_amount > 0 then
    insert into public.caixa_movements
      (tenant_id, session_id, movement_type, direction, amount, reason,
       idempotency_key, created_by)
    values
      (p_tenant, v_id, 'abertura', 'in', p_opening_amount, 'Abertura de caixa',
       v_key || ':abertura', p_operator_id);
  end if;

  return jsonb_build_object('session_id', v_id, 'duplicate', false);
end $$;

create function public.pdv_cash_supply(
  p_tenant uuid, p_type text, p_amount numeric, p_reason text, p_idempotency_key text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id      uuid;
  v_session uuid;
  v_key     text := coalesce(nullif(trim(p_idempotency_key), ''), '');
  v_dir     text;
  v_gaveta  numeric(12,2);
begin
  if p_tenant is null then
    raise exception 'EMPRESA_OBRIGATORIA';
  end if;
  if p_type not in ('suprimento', 'sangria') then
    raise exception 'TIPO_MOVIMENTO_INVALIDO: %', p_type;
  end if;
  if p_amount is null or p_amount <= 0 then
    raise exception 'VALOR_INVALIDO';
  end if;
  if length(v_key) < 8 then
    raise exception 'CHAVE_IDEMPOTENCIA_INVALIDA';
  end if;
  -- CX-04: sangria/suprimento exigem motivo descrito
  if nullif(trim(coalesce(p_reason, '')), '') is null then
    raise exception 'MOTIVO_OBRIGATORIO';
  end if;

  select id into v_id from public.caixa_movements
   where tenant_id = p_tenant and idempotency_key = v_key;
  if v_id is not null then
    return jsonb_build_object('movement_id', v_id, 'duplicate', true);
  end if;

  select id into v_session
    from public.caixa_sessions
   where tenant_id = p_tenant and status = 'aberto'
     for update;
  if v_session is null then
    raise exception 'CAIXA_FECHADO';
  end if;

  -- CX-05: sangria limitada ao dinheiro físico da gaveta
  if p_type = 'sangria' then
    select coalesce(sum(case when direction = 'in' then amount else -amount end), 0)
      into v_gaveta
      from public.caixa_movements
     where tenant_id = p_tenant and session_id = v_session;
    if p_amount > v_gaveta then
      raise exception 'GAVETA_INSUFICIENTE: A gaveta tem só R$ % em dinheiro.',
        replace(to_char(v_gaveta, 'FM999999990.00'), '.', ',');
    end if;
  end if;

  v_dir := case when p_type = 'suprimento' then 'in' else 'out' end;
  insert into public.caixa_movements
    (tenant_id, session_id, movement_type, direction, amount, reason, idempotency_key)
  values
    (p_tenant, v_session, p_type, v_dir, p_amount, nullif(trim(p_reason), ''), v_key)
  returning id into v_id;

  return jsonb_build_object('movement_id', v_id, 'duplicate', false);
end $$;

create function public.pdv_close_cash(p_tenant uuid, p_counted_amount numeric)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id       uuid;
  v_expected numeric(12,2);
begin
  if p_tenant is null then
    raise exception 'EMPRESA_OBRIGATORIA';
  end if;
  if p_counted_amount is null or p_counted_amount < 0 then
    raise exception 'CONTAGEM_INVALIDA';
  end if;

  select id into v_id
    from public.caixa_sessions
   where tenant_id = p_tenant and status = 'aberto'
     for update;
  if v_id is null then
    raise exception 'CAIXA_FECHADO';
  end if;

  -- a abertura também é movimento ('abertura' in): esperado = Σ(in) − Σ(out)
  select coalesce(sum(case when direction = 'in' then amount else -amount end), 0)
    into v_expected
    from public.caixa_movements
   where tenant_id = p_tenant and session_id = v_id;

  update public.caixa_sessions
     set status = 'fechado',
         closed_at = now(),
         expected_amount = v_expected,
         counted_amount = p_counted_amount,
         difference_amount = p_counted_amount - v_expected
   where tenant_id = p_tenant and id = v_id;

  return jsonb_build_object(
    'session_id', v_id,
    'expected', v_expected,
    'counted', p_counted_amount,
    'difference', p_counted_amount - v_expected);
end $$;

-- 11) Venda no PDV (NDP 0036/0040/0054) --------------------------------------------------
-- Cliente balcão: customers.balcao (4.8). Se faltar, é criado com e-mail marcador
-- 'balcao@cliente.invalid' (domínio reservado .invalid, nunca entrega e-mail).
create function public.pdv_register_sale(
  p_tenant uuid,
  p_items jsonb,
  p_payment_method text,
  p_channel public.sales_channel default 'varejo',
  p_installments integer default 1,
  p_customer_id uuid default null,
  p_idempotency_key text default null,
  p_discount numeric default 0)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_key      text := coalesce(nullif(trim(coalesce(p_idempotency_key, '')), ''), '');
  v_order    uuid;
  v_session  uuid;
  v_customer uuid;
  v_title    uuid;
  v_sub      numeric(12,2) := 0;
  v_desc     numeric(12,2) := coalesce(p_discount, 0);
  v_total    numeric(12,2);
  v_base     numeric(12,2);
  v_amount   numeric(12,2);
  v_price    numeric(12,2);
  v_dup      jsonb;
  rec        record;
begin
  if p_tenant is null then
    raise exception 'EMPRESA_OBRIGATORIA';
  end if;
  if length(v_key) < 8 then
    raise exception 'CHAVE_IDEMPOTENCIA_INVALIDA';
  end if;
  if p_payment_method is null or p_payment_method not in ('dinheiro', 'pix', 'debito', 'cartao') then
    raise exception 'FORMA_PAGAMENTO_INVALIDA: %', p_payment_method;
  end if;
  if p_installments is null or p_installments < 1 or p_installments > 12 then
    raise exception 'PARCELAS_INVALIDAS';
  end if;
  if p_payment_method <> 'cartao' and p_installments <> 1 then
    raise exception 'PARCELAS_SO_NO_CREDITO';
  end if;
  if p_items is null or jsonb_typeof(p_items) <> 'array'
     or jsonb_array_length(p_items) = 0 then
    raise exception 'CARRINHO_VAZIO';
  end if;
  if v_desc < 0 then
    raise exception 'DESCONTO_INVALIDO';
  end if;

  -- idempotência: a mesma chave nunca cria duas vendas.
  select jsonb_build_object('order_id', o.id, 'total', o.total_amount, 'duplicate', true)
    into v_dup
    from public.varejo_orders o
   where o.tenant_id = p_tenant and o.idempotency_key = v_key;
  if v_dup is not null then
    return v_dup;
  end if;

  -- PDV exige gaveta aberta; o lock serializa venda x fechamento.
  select id into v_session
    from public.caixa_sessions
   where tenant_id = p_tenant and status = 'aberto'
     for update;
  if v_session is null then
    raise exception 'CAIXA_FECHADO';
  end if;

  v_customer := p_customer_id;
  if v_customer is null then
    select id into v_customer from public.customers
     where tenant_id = p_tenant and balcao;
    if v_customer is null then
      insert into public.customers (tenant_id, name, email, balcao)
      values (p_tenant, 'Cliente Balcão', 'balcao@cliente.invalid', true)
      on conflict do nothing;
      select id into v_customer from public.customers
       where tenant_id = p_tenant and balcao;
      if v_customer is null then
        raise exception 'BALCAO_AUSENTE';
      end if;
    end if;
  elsif not exists (
    select 1 from public.customers where id = v_customer and tenant_id = p_tenant
  ) then
    raise exception 'CLIENTE_INEXISTENTE';
  end if;

  -- validação antes de gravar
  for rec in
    select elem->>'item_id' as item_id,
           (elem->>'quantity')::integer as quantity
      from jsonb_array_elements(p_items) as elem
  loop
    if rec.item_id is null
       or rec.item_id !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then
      raise exception 'ITEM_INVALIDO: %', rec.item_id;
    end if;
    if rec.quantity is null or rec.quantity < 1 or rec.quantity > 99999 then
      raise exception 'QUANTIDADE_INVALIDA';
    end if;
  end loop;

  insert into public.varejo_orders
    (tenant_id, customer_id, channel, status, total_amount, payment_method,
     idempotency_key, origem, caixa_sessao_id, etapa, venda_numero, discount_amount)
  values
    (p_tenant, v_customer, p_channel, 'pago', 0, p_payment_method, v_key,
     'pdv', v_session, 'venda',
     'V-' || lpad(public.varejo_proximo_numero(p_tenant, 'venda')::text, 4, '0'), v_desc)
  returning id into v_order;

  for rec in
    select (elem->>'item_id')::uuid as item_id,
           (elem->>'quantity')::integer as quantity
      from jsonb_array_elements(p_items) as elem
  loop
    -- preço do canal com fallback varejo; item inativo, inexistente ou de outra empresa não passa
    select public.resolve_price(rec.item_id, p_channel, rec.quantity)
      into v_price
      from public.catalog_items ci
     where ci.id = rec.item_id and ci.tenant_id = p_tenant and ci.active;
    if v_price is null then
      raise exception 'SEM_PRECO_OU_INATIVO: %', rec.item_id;
    end if;

    v_sub := v_sub + v_price * rec.quantity;

    insert into public.varejo_order_items
      (tenant_id, order_id, item_id, sku, name, unit_price, quantity, total)
    select p_tenant, v_order, ci.id, ci.sku, ci.name, v_price, rec.quantity, v_price * rec.quantity
      from public.catalog_items ci
     where ci.id = rec.item_id and ci.tenant_id = p_tenant;

    -- baixa direta (sem reserva); saldo insuficiente derruba a venda inteira
    perform public.register_stock_movement(
      rec.item_id, 'venda', rec.quantity, 'order', v_order, 'pdv', null);
  end loop;

  if v_sub <= 0 then
    raise exception 'TOTAL_INVALIDO';
  end if;
  if v_desc >= v_sub then
    raise exception 'DESCONTO_EXCEDE_SUBTOTAL';
  end if;
  v_total := v_sub - v_desc;

  update public.varejo_orders set total_amount = v_total
   where tenant_id = p_tenant and id = v_order;

  -- dinheiro/débito/pix entram na gaveta; crédito fica a receber (título)
  if p_payment_method in ('dinheiro', 'debito', 'pix') then
    insert into public.caixa_movements
      (tenant_id, session_id, movement_type, direction, amount, order_id, idempotency_key)
    values
      (p_tenant, v_session, 'venda', 'in', v_total, v_order, v_key || ':caixa');
  end if;

  if p_payment_method = 'cartao' then
    v_base := trunc(v_total / p_installments, 2);
    if v_base = 0 then
      raise exception 'VALOR_PARCELA_INVALIDA';
    end if;
    v_title := gen_random_uuid();
    insert into public.financial_titles
      (id, tenant_id, code, direction, status, principal_amount, issue_date,
       due_date, source_type, source_id, customer_id, idempotency_key)
    values
      (v_title, p_tenant, 'FIN-' || upper(substr(v_title::text, 1, 8)),
       'receivable', 'aberto', v_total, current_date,
       (current_date + make_interval(months => p_installments))::date,
       'pdv', v_order, v_customer, v_key || ':titulo');
    for i in 1..p_installments loop
      v_amount := case when i = p_installments
                       then v_total - v_base * (p_installments - 1)
                       else v_base end;
      insert into public.financial_installments
        (tenant_id, title_id, number, due_date, principal_amount)
      values
        (p_tenant, v_title, i, (current_date + make_interval(months => i))::date, v_amount);
    end loop;
  end if;

  return jsonb_build_object(
    'order_id', v_order, 'total', v_total, 'subtotal', v_sub,
    'desconto', v_desc, 'title_id', v_title, 'duplicate', false);
end $$;

-- 12) Contabilidade do pedido (NDP 0061; mapa 3.8: fica com a tabela que lê) -------------
create function public.post_order_accounting(p_order uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  o          record;
  v_cmv      numeric := 0;
  v_dinheiro text;
  v_lines    jsonb;
begin
  select id, tenant_id, status, total_amount, origem,
         coalesce(venda_numero, pedido_numero, left(id::text, 8)) as numero,
         created_at::date as emitido
    into o
    from public.varejo_orders
   where id = p_order;

  if not found then return; end if;

  -- pedido que só espera pagamento não é receita de nada
  if o.status = 'aguardando_pagamento' then
    return;
  end if;
  if o.total_amount is null or o.total_amount <= 0 then
    return;
  end if;

  -- título a receber do pedido => a receita fica a receber; sem título => caixa.
  select case when exists (
           select 1 from public.financial_titles t
            where t.tenant_id = o.tenant_id
              and t.direction = 'receivable'
              and t.source_id = o.id
         ) then '1.1.2' else '1.1.1' end
    into v_dinheiro;

  select coalesce(sum(oi.quantity * icd.cost_price), 0)
    into v_cmv
    from public.varejo_order_items oi
    join public.item_commercial_data icd on icd.item_id = oi.item_id
   where oi.order_id = o.id
     and oi.tenant_id = o.tenant_id;

  if o.status = 'cancelado' then
    -- cancelamento de pedido que nunca faturou não tem nada a estornar.
    if not exists (select 1 from public.journal_entries
                    where tenant_id = o.tenant_id
                      and idempotency_key = 'venda:' || o.id) then
      return;
    end if;
    if exists (select 1 from public.journal_entries
                where tenant_id = o.tenant_id
                  and idempotency_key = 'venda-estorno:' || o.id) then
      return;
    end if;

    perform public.seed_chart_of_accounts(o.tenant_id);

    v_lines := jsonb_build_array(
      jsonb_build_object('code', v_dinheiro, 'debit', 0,              'credit', o.total_amount),
      jsonb_build_object('code', '4.1.1',    'debit', o.total_amount, 'credit', 0));
    if v_cmv > 0 then
      v_lines := v_lines || jsonb_build_array(
        jsonb_build_object('code', '5.1.1', 'debit', 0,     'credit', v_cmv),
        jsonb_build_object('code', '1.1.3', 'debit', v_cmv, 'credit', 0));
    end if;

    perform public.journal_post(
      p_tenant      => o.tenant_id,
      p_competencia => current_date,
      p_source_type => 'ajuste',
      p_source_id   => o.id,
      p_description => 'Estorno da venda ' || o.origem || ' ' || o.numero,
      p_document    => null,
      p_cost_center => null,
      p_lines       => v_lines,
      p_idem        => 'venda-estorno:' || o.id);
    return;
  end if;

  -- faturado: pago, processando, em_rota ou entregue
  if exists (select 1 from public.journal_entries
              where tenant_id = o.tenant_id
                and idempotency_key = 'venda:' || o.id) then
    return;
  end if;

  perform public.seed_chart_of_accounts(o.tenant_id);

  v_lines := jsonb_build_array(
    jsonb_build_object('code', v_dinheiro, 'debit', o.total_amount, 'credit', 0),
    jsonb_build_object('code', '4.1.1',    'debit', 0,              'credit', o.total_amount));
  if v_cmv > 0 then
    v_lines := v_lines || jsonb_build_array(
      jsonb_build_object('code', '5.1.1', 'debit', v_cmv, 'credit', 0),
      jsonb_build_object('code', '1.1.3', 'debit', 0,     'credit', v_cmv));
  end if;

  perform public.journal_post(
    p_tenant      => o.tenant_id,
    p_competencia => o.emitido,
    p_source_type => 'venda',
    p_source_id   => o.id,
    p_description => 'Venda ' || o.origem || ' ' || o.numero,
    p_document    => null,
    p_cost_center => null,
    p_lines       => v_lines,
    p_idem        => 'venda:' || o.id);
end $$;

create function public.trg_post_order()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.post_order_accounting(new.id);
  return null;
end $$;

-- adiado: a venda do PDV grava o pedido com total 0 e só depois os itens e o total.
create constraint trigger trg_post_order_accounting
  after insert or update on public.varejo_orders
  deferrable initially deferred
  for each row execute function public.trg_post_order();

-- 13) Cancelamento de venda manual (NDP 0060) ---------------------------------------------
-- nfe_emissoes (0076) e entregas/entrega_eventos (0077) ainda não existem nesta migration:
-- são lidas por SQL dinâmico só quando to_regclass as encontra. Sem elas, nada a conferir.
create function public.sale_cancel(
  p_tenant uuid, p_order_id uuid, p_motivo text, p_actor uuid default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_order        public.varejo_orders%rowtype;
  v_motivo       text := btrim(coalesce(p_motivo, ''));
  v_ja_cancelada boolean;
  v_nf           text;
  v_entrega_id   uuid;
  v_entrega_de   text;
  v_entrega_st   text := null;
  v_liq          record;
  v_estornos     integer := 0;
  v_estornado    numeric(12,2) := 0;
  v_parcelas     integer := 0;
  v_dev_antes    integer;
  v_dev_depois   integer;
begin
  if p_tenant is null then
    raise exception 'EMPRESA_OBRIGATORIA';
  end if;
  if char_length(v_motivo) < 5 or char_length(v_motivo) > 500 then
    raise exception 'MOTIVO_INVALIDO';
  end if;

  select * into v_order from public.varejo_orders
   where id = p_order_id and tenant_id = p_tenant
     for update;
  if not found then
    raise exception 'VENDA_NAO_ENCONTRADA';
  end if;
  if v_order.etapa is distinct from 'venda' then
    raise exception 'NAO_E_VENDA';
  end if;
  if v_order.origem is distinct from 'manual' then
    raise exception 'ORIGEM_NAO_SUPORTADA: %', v_order.origem;
  end if;

  v_ja_cancelada := v_order.status = 'cancelado';

  if to_regclass('public.entregas') is not null then
    execute 'select id, status from public.entregas
              where order_id = $1 and tenant_id = $2 for update'
       into v_entrega_id, v_entrega_de
      using p_order_id, p_tenant;
  end if;

  if not v_ja_cancelada then
    if v_order.status not in ('pago', 'processando', 'em_rota') then
      raise exception 'VENDA_ENTREGUE';
    end if;

    if to_regclass('public.nfe_emissoes') is not null then
      execute 'select n.numero::text from public.nfe_emissoes n
                where n.order_id = $1 and n.tenant_id = $2
                  and n.status in (''pendente'', ''transmitida'', ''autorizada'')
                limit 1'
         into v_nf
        using p_order_id, p_tenant;
      if v_nf is not null then
        raise exception 'NOTA_FISCAL_ATIVA: %', v_nf;
      end if;
    end if;

    if v_entrega_de = 'em_transito' then
      raise exception 'ENTREGA_EM_TRANSITO';
    end if;
    if v_entrega_de = 'entregue' then
      raise exception 'VENDA_ENTREGUE';
    end if;
  end if;

  -- estorno de cada liquidação ainda sem estorno
  for v_liq in
    select s.id, s.installment_id, s.amount, s.method
      from public.financial_settlements s
      join public.financial_installments i on i.id = s.installment_id and i.tenant_id = s.tenant_id
      join public.financial_titles t on t.id = i.title_id and t.tenant_id = i.tenant_id
     where t.tenant_id = p_tenant
       and t.source_id = p_order_id
       and t.direction = 'receivable'
       and s.type = 'liquidacao'
       and not exists (
         select 1 from public.financial_settlements e
          where e.tenant_id = p_tenant
            and e.idempotency_key = 'cancelamento:' || s.id)
     order by s.created_at
  loop
    insert into public.financial_settlements
      (tenant_id, installment_id, type, amount, method, notes, idempotency_key, created_by)
    values
      (p_tenant, v_liq.installment_id, 'estorno', v_liq.amount, v_liq.method,
       left('cancelamento da venda: ' || v_motivo, 500), 'cancelamento:' || v_liq.id, p_actor);
    v_estornos := v_estornos + 1;
    v_estornado := v_estornado + v_liq.amount;
  end loop;

  -- parcelas e título
  update public.financial_installments i
     set status = 'cancelado', paid_amount = 0
    from public.financial_titles t
   where t.id = i.title_id
     and t.tenant_id = p_tenant
     and i.tenant_id = p_tenant
     and t.source_id = p_order_id
     and t.direction = 'receivable'
     and (i.status <> 'cancelado' or i.paid_amount <> 0);
  get diagnostics v_parcelas = row_count;

  update public.financial_titles
     set status = 'cancelado'
   where tenant_id = p_tenant
     and source_id = p_order_id
     and direction = 'receivable'
     and status <> 'cancelado';

  -- estoque (idempotente pelos marcadores venda/devolucao)
  select count(*) into v_dev_antes
    from public.stock_movements
   where tenant_id = p_tenant and reference_id = p_order_id and movement_type = 'devolucao';
  perform public.release_order_stock(p_tenant, p_order_id);
  select count(*) into v_dev_depois
    from public.stock_movements
   where tenant_id = p_tenant and reference_id = p_order_id and movement_type = 'devolucao';

  -- entrega que não saiu vira 'devolvido' (com trilha)
  if v_entrega_de in ('aguardando', 'separado', 'falhou') then
    execute 'update public.entregas set status = ''devolvido'', updated_at = now()
              where id = $1 and tenant_id = $2'
      using v_entrega_id, p_tenant;
    execute 'insert into public.entrega_eventos
               (tenant_id, entrega_id, de_status, para_status, nota, created_by)
             values ($1, $2, $3, ''devolvido'', $4, $5)'
      using p_tenant, v_entrega_id, v_entrega_de,
            left('Venda cancelada: ' || v_motivo, 500), p_actor;
    v_entrega_st := 'devolvido';
  end if;

  -- pedido (o gatilho adiado estorna receita e CMV no COMMIT)
  if v_ja_cancelada then
    update public.varejo_orders
       set cancelado_em = coalesce(cancelado_em, now()),
           cancelado_motivo = coalesce(cancelado_motivo, v_motivo),
           cancelado_por = coalesce(cancelado_por, p_actor)
     where tenant_id = p_tenant and id = p_order_id;
  else
    update public.varejo_orders
       set status = 'cancelado',
           cancelado_em = now(),
           cancelado_motivo = v_motivo,
           cancelado_por = p_actor
     where tenant_id = p_tenant and id = p_order_id;
  end if;

  insert into public.audit_log (tenant_id, actor_user_id, action, entity, entity_id, before, after)
  values (
    p_tenant, p_actor, 'venda.cancelar', 'varejo_orders', p_order_id,
    jsonb_build_object('status', v_order.status, 'cancelado_em', v_order.cancelado_em),
    jsonb_build_object(
      'venda_numero', v_order.venda_numero,
      'motivo', v_motivo,
      'ja_cancelada', v_ja_cancelada,
      'estornos', v_estornos,
      'valor_estornado', v_estornado,
      'parcelas_canceladas', v_parcelas,
      'estoque_devolvido', v_dev_depois - v_dev_antes,
      'entrega', v_entrega_st));

  return jsonb_build_object(
    'order_id', p_order_id,
    'venda_numero', v_order.venda_numero,
    'ja_cancelada', v_ja_cancelada,
    'estornos', v_estornos,
    'valor_estornado', v_estornado,
    'parcelas_canceladas', v_parcelas,
    'estoque_devolvido', v_dev_depois - v_dev_antes,
    'entrega', v_entrega_st);
end $$;

-- 14) Venda manual (NDP 0054/0060) ---------------------------------------------------------
-- Balcão: só procura (customers.balcao), nunca cria. Cliente rápido recebe e-mail marcador
-- 'venda-manual-<8>@cliente.invalid'. Venda com entrega exige a tabela entregas (0077):
-- antes dela, p_entrega preenchido dá ENTREGA_INDISPONIVEL e nada é gravado.
create function public.manual_register_sale(
  p_tenant uuid,
  p_items jsonb,
  p_payment_method text,
  p_channel public.sales_channel default 'varejo',
  p_installments integer default 1,
  p_discount numeric default 0,
  p_customer_id uuid default null,
  p_customer jsonb default null,
  p_entrega jsonb default null,
  p_idempotency_key text default null,
  p_documento_cupom text default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_key      text := coalesce(nullif(trim(coalesce(p_idempotency_key, '')), ''), '');
  v_order    uuid;
  v_customer uuid;
  v_balcao   uuid;
  v_title    uuid;
  v_inst     uuid;
  v_entrega  uuid;
  v_sub      numeric(12,2) := 0;
  v_desc     numeric(12,2) := coalesce(p_discount, 0);
  v_total    numeric(12,2);
  v_base     numeric(12,2);
  v_amount   numeric(12,2);
  v_price    numeric;
  v_doc      text;
  v_cupom    text := nullif(regexp_replace(coalesce(p_documento_cupom, ''), '[^0-9]', '', 'g'), '');
  v_dup      jsonb;
  rec        record;
begin
  if p_tenant is null then
    raise exception 'EMPRESA_OBRIGATORIA';
  end if;
  if length(v_key) < 8 then
    raise exception 'CHAVE_IDEMPOTENCIA_INVALIDA';
  end if;
  if p_payment_method is null
     or p_payment_method not in ('dinheiro', 'pix', 'debito', 'cartao', 'boleto', 'fiado') then
    raise exception 'FORMA_PAGAMENTO_INVALIDA: %', p_payment_method;
  end if;
  if p_installments is null or p_installments < 1 or p_installments > 12 then
    raise exception 'PARCELAS_INVALIDAS';
  end if;
  if p_payment_method in ('dinheiro', 'pix', 'debito') and p_installments <> 1 then
    raise exception 'PARCELAS_SO_NO_PRAZO';
  end if;
  if p_items is null or jsonb_typeof(p_items) <> 'array'
     or jsonb_array_length(p_items) = 0 then
    raise exception 'CARRINHO_VAZIO';
  end if;
  if v_desc < 0 then
    raise exception 'DESCONTO_INVALIDO';
  end if;
  if v_cupom is not null and v_cupom !~ '^([0-9]{11}|[0-9]{14})$' then
    raise exception 'DOCUMENTO_CUPOM_INVALIDO';
  end if;

  -- idempotência: a mesma chave nunca cria duas vendas.
  select jsonb_build_object('order_id', o.id, 'total', o.total_amount, 'duplicate', true)
    into v_dup
    from public.varejo_orders o
   where o.tenant_id = p_tenant and o.idempotency_key = v_key;
  if v_dup is not null then
    return v_dup;
  end if;

  select id into v_balcao from public.customers
   where tenant_id = p_tenant and balcao;

  v_customer := p_customer_id;
  if v_customer is not null then
    select id into v_customer from public.customers
     where id = v_customer and tenant_id = p_tenant and ativo;
    if v_customer is null then
      raise exception 'CLIENTE_INEXISTENTE_OU_BLOQUEADO';
    end if;
  elsif p_customer is not null and jsonb_typeof(p_customer) = 'object' then
    v_doc := regexp_replace(coalesce(p_customer->>'documento', ''), '[^0-9]', '', 'g');
    if coalesce(nullif(trim(p_customer->>'nome'), ''), '') = '' then
      raise exception 'CLIENTE_NOME_OBRIGATORIO';
    end if;
    if v_doc !~ '^[0-9]{11}$|^[0-9]{14}$' then
      raise exception 'CLIENTE_DOCUMENTO_INVALIDO: %', v_doc;
    end if;
    if coalesce(nullif(trim(p_customer->>'telefone'), ''), '') !~ '^[0-9]{10,11}$' then
      raise exception 'CLIENTE_TELEFONE_INVALIDO';
    end if;
    select id into v_customer from public.customers
     where tenant_id = p_tenant and documento = v_doc
     limit 1;
    if v_customer is not null then
      select id into v_customer from public.customers
       where id = v_customer and tenant_id = p_tenant and ativo;
      if v_customer is null then
        raise exception 'CLIENTE_BLOQUEADO';
      end if;
    else
      insert into public.customers (tenant_id, name, email, documento, telefone,
                                    whatsapp, cep, logradouro, numero, complemento,
                                    bairro, cidade, uf)
      values (p_tenant,
              nullif(trim(p_customer->>'nome'), ''),
              'venda-manual-' || left(gen_random_uuid()::text, 8) || '@cliente.invalid',
              v_doc,
              regexp_replace(coalesce(p_customer->>'telefone', ''), '[^0-9]', '', 'g'),
              nullif(regexp_replace(coalesce(p_customer->>'whatsapp', ''), '[^0-9]', '', 'g'), ''),
              nullif(regexp_replace(coalesce(p_customer->>'cep', ''), '[^0-9]', '', 'g'), ''),
              nullif(trim(coalesce(p_customer->>'logradouro', '')), ''),
              nullif(trim(coalesce(p_customer->>'numero', '')), ''),
              nullif(trim(coalesce(p_customer->>'complemento', '')), ''),
              nullif(trim(coalesce(p_customer->>'bairro', '')), ''),
              nullif(trim(coalesce(p_customer->>'cidade', '')), ''),
              nullif(upper(trim(coalesce(p_customer->>'uf', ''))), ''))
      returning id into v_customer;
    end if;
  else
    if v_balcao is null then
      raise exception 'BALCAO_AUSENTE';
    end if;
    v_customer := v_balcao;
  end if;

  -- boleto e fiado: só com cliente identificado.
  if p_payment_method in ('boleto', 'fiado')
     and v_balcao is not null and v_customer = v_balcao then
    raise exception 'CLIENTE_OBRIGATORIO_PRAZO';
  end if;

  for rec in
    select elem->>'item_id' as item_id,
           (elem->>'quantity')::integer as quantity
      from jsonb_array_elements(p_items) as elem
  loop
    if rec.item_id is null
       or rec.item_id !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then
      raise exception 'ITEM_INVALIDO: %', rec.item_id;
    end if;
    if rec.quantity is null or rec.quantity < 1 or rec.quantity > 99999 then
      raise exception 'QUANTIDADE_INVALIDA';
    end if;
  end loop;

  if p_entrega is not null then
    if to_regclass('public.entregas') is null then
      raise exception 'ENTREGA_INDISPONIVEL';
    end if;
    if jsonb_typeof(p_entrega) <> 'object'
       or coalesce(nullif(trim(p_entrega->>'logradouro'), ''), '') = '' then
      raise exception 'ENTREGA_ENDERECO_INVALIDO';
    end if;
    if coalesce(p_entrega->>'prazo', '') <> ''
       and coalesce(p_entrega->>'prazo', '') !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' then
      raise exception 'ENTREGA_PRAZO_INVALIDO';
    end if;
  end if;

  insert into public.varejo_orders
    (tenant_id, customer_id, channel, status, total_amount, payment_method,
     idempotency_key, origem, etapa, convertido_em, venda_numero, condicao,
     discount_amount, documento_cupom)
  values
    (p_tenant, v_customer, p_channel, 'pago', 0, p_payment_method, v_key,
     'manual', 'venda', now(),
     'V-' || lpad(public.varejo_proximo_numero(p_tenant, 'venda')::text, 4, '0'),
     case when p_installments > 1 then p_installments || 'x' else 'À vista' end,
     v_desc, v_cupom)
  returning id into v_order;

  for rec in
    select (elem->>'item_id')::uuid as item_id,
           (elem->>'quantity')::integer as quantity
      from jsonb_array_elements(p_items) as elem
  loop
    select public.resolve_price(rec.item_id, p_channel, rec.quantity)
      into v_price
      from public.catalog_items ci
     where ci.id = rec.item_id and ci.tenant_id = p_tenant and ci.active;
    if v_price is null then
      raise exception 'SEM_PRECO_OU_INATIVO: %', rec.item_id;
    end if;

    v_sub := v_sub + v_price * rec.quantity;

    insert into public.varejo_order_items
      (tenant_id, order_id, item_id, sku, name, unit_price, quantity, total)
    select p_tenant, v_order, ci.id, ci.sku, ci.name, v_price, rec.quantity, v_price * rec.quantity
      from public.catalog_items ci
     where ci.id = rec.item_id and ci.tenant_id = p_tenant;

    perform public.register_stock_movement(
      rec.item_id, 'venda', rec.quantity, 'order', v_order, 'venda manual', null);
  end loop;

  if v_sub <= 0 then
    raise exception 'TOTAL_INVALIDO';
  end if;
  if v_desc >= v_sub then
    raise exception 'DESCONTO_EXCEDE_SUBTOTAL';
  end if;
  v_total := v_sub - v_desc;

  update public.varejo_orders set total_amount = v_total
   where tenant_id = p_tenant and id = v_order;

  v_title := gen_random_uuid();
  insert into public.financial_titles
    (id, tenant_id, code, direction, status, principal_amount, issue_date,
     due_date, source_type, source_id, customer_id, idempotency_key)
  values
    (v_title, p_tenant, 'FIN-' || upper(substr(v_title::text, 1, 8)),
     'receivable', 'aberto', v_total, current_date,
     case p_payment_method
       when 'cartao' then (current_date + make_interval(months => p_installments))::date
       when 'boleto' then (current_date + 3 + make_interval(months => p_installments - 1))::date
       else (current_date + 30 + make_interval(months => p_installments - 1))::date
     end,
     'manual', v_order, v_customer, v_key || ':titulo');

  v_base := trunc(v_total / p_installments, 2);
  if v_base = 0 then
    raise exception 'VALOR_PARCELA_INVALIDA';
  end if;
  for i in 1..p_installments loop
    v_amount := case when i = p_installments
                     then v_total - v_base * (p_installments - 1)
                     else v_base end;
    insert into public.financial_installments
      (tenant_id, title_id, number, due_date, principal_amount)
    values
      (p_tenant, v_title, i,
       case p_payment_method
         when 'cartao' then (current_date + make_interval(months => i))::date
         when 'boleto' then (current_date + 3 + make_interval(months => i - 1))::date
         else (current_date + 30 + make_interval(months => i - 1))::date
       end, v_amount)
    returning id into v_inst;
  end loop;

  if p_payment_method in ('dinheiro', 'pix', 'debito') then
    perform public.financial_settle(
      p_tenant, v_inst, v_total, p_payment_method, v_key || ':baixa', 'venda manual');
  end if;

  if p_entrega is not null then
    execute 'insert into public.entregas
               (tenant_id, order_id, status, endereco, transportadora, prazo, observacao)
             values ($1, $2, ''aguardando'', $3, $4, $5, $6)
             returning id'
       into v_entrega
      using p_tenant, v_order,
            jsonb_build_object(
              'cep', nullif(regexp_replace(coalesce(p_entrega->>'cep', ''), '[^0-9]', '', 'g'), ''),
              'logradouro', nullif(trim(coalesce(p_entrega->>'logradouro', '')), ''),
              'numero', nullif(trim(coalesce(p_entrega->>'numero', '')), ''),
              'complemento', nullif(trim(coalesce(p_entrega->>'complemento', '')), ''),
              'bairro', nullif(trim(coalesce(p_entrega->>'bairro', '')), ''),
              'cidade', nullif(trim(coalesce(p_entrega->>'cidade', '')), ''),
              'uf', nullif(upper(trim(coalesce(p_entrega->>'uf', ''))), '')),
            nullif(trim(coalesce(p_entrega->>'transportadora', '')), ''),
            nullif(coalesce(p_entrega->>'prazo', ''), '')::date,
            nullif(trim(coalesce(p_entrega->>'observacao', '')), '');
  end if;

  return jsonb_build_object(
    'order_id', v_order,
    'customer_id', v_customer,
    'title_id', v_title,
    'entrega_id', v_entrega,
    'total', v_total,
    'subtotal', v_sub,
    'desconto', v_desc,
    'consumidor_final', coalesce(v_customer = v_balcao, false),
    'documento_cupom', v_cupom,
    'duplicate', false);
end $$;

-- 15) Pedido -> venda e importação da loja (NDP 0022/0050) ---------------------------------
create function public.vendas_convert_to_sale(p_tenant uuid, p_order_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_order  public.varejo_orders%rowtype;
  v_doc    text;
  v_nome   text;
  v_numero text;
  v_item   record;
begin
  if p_tenant is null then
    raise exception 'EMPRESA_OBRIGATORIA';
  end if;

  -- trava o pedido: duas conversões simultâneas não baixam o estoque duas vezes
  select * into v_order from public.varejo_orders
   where id = p_order_id and tenant_id = p_tenant
     for update;
  if not found then
    raise exception 'PEDIDO_NAO_ENCONTRADO';
  end if;
  if v_order.cancelado_em is not null then
    raise exception 'DOCUMENTO_CANCELADO';
  end if;
  if v_order.etapa = 'venda' then
    raise exception 'JA_E_VENDA';
  end if;
  if v_order.etapa is distinct from 'pedido' then
    raise exception 'ETAPA_NAO_E_PEDIDO';
  end if;

  -- VL-01
  if not exists (select 1 from public.varejo_order_items
                  where order_id = p_order_id and tenant_id = p_tenant) then
    raise exception 'SEM_ITENS';
  end if;

  select coalesce(c.documento, ''), coalesce(c.name, '')
    into v_doc, v_nome
    from public.customers c
   where c.id = v_order.customer_id and c.tenant_id = p_tenant;
  v_doc := coalesce(regexp_replace(v_doc, '\D', '', 'g'), '');

  -- VL-02 (atacado exige CNPJ de 14 dígitos)
  if v_order.channel = 'atacado' and v_doc !~ '^[0-9]{14}$' then
    raise exception 'ATACADO_SEM_CNPJ';
  end if;
  -- VL-03 (canal exige nome do cliente)
  if v_order.channel <> 'varejo' and nullif(trim(v_nome), '') is null then
    raise exception 'SEM_NOME_CLIENTE';
  end if;

  -- baixa direta por item (sem reserva); item sem item_id não movimenta estoque.
  for v_item in
    select item_id, quantity from public.varejo_order_items
     where order_id = p_order_id and tenant_id = p_tenant and item_id is not null
  loop
    perform public.register_stock_movement(
      v_item.item_id, 'venda', v_item.quantity, 'order', p_order_id, 'vendas', null);
  end loop;

  v_numero := 'V-' || lpad(public.varejo_proximo_numero(p_tenant, 'venda')::text, 4, '0');
  update public.varejo_orders
     set etapa = 'venda',
         convertido_em = coalesce(convertido_em, now()),
         venda_numero = v_numero
   where tenant_id = p_tenant and id = p_order_id
  returning venda_numero into v_numero;

  return jsonb_build_object('order_id', p_order_id, 'venda_numero', v_numero);
end $$;

create function public.vendas_import_loja(p_tenant uuid, p_ids uuid[])
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
  v_n  integer := 0;
begin
  if p_tenant is null then
    raise exception 'EMPRESA_OBRIGATORIA';
  end if;
  if coalesce(array_length(p_ids, 1), 0) = 0 or array_length(p_ids, 1) > 200 then
    raise exception 'LISTA_INVALIDA';
  end if;

  foreach v_id in array p_ids loop
    -- guarda idempotente: só pedidos da loja, desta empresa, ainda sem número
    perform 1 from public.varejo_orders
     where id = v_id and tenant_id = p_tenant
       and origem = 'loja' and pedido_numero is null and cancelado_em is null
       for update;
    if found then
      update public.varejo_orders
         set pedido_numero = 'P-' || lpad(public.varejo_proximo_numero(p_tenant, 'pedido')::text, 4, '0'),
             etapa = 'pedido'
       where id = v_id and tenant_id = p_tenant;
      v_n := v_n + 1;
    end if;
  end loop;

  return jsonb_build_object('importados', v_n);
end $$;

-- 16) Cliente corporativo (NDP 0059) ---------------------------------------------------------
create function public.corporate_credit(p_tenant uuid, p_account uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with abertas as (
    select fi.principal_amount - fi.paid_amount as saldo, fi.due_date
      from public.financial_installments fi
      join public.financial_titles ft on ft.id = fi.title_id and ft.tenant_id = fi.tenant_id
      join public.varejo_orders o on o.id = ft.source_id and o.tenant_id = ft.tenant_id
     where o.tenant_id = p_tenant
       and o.corporate_account_id = p_account
       and ft.direction = 'receivable'
       and ft.source_type = 'corporativo'
       and fi.status in ('aberto', 'parcial', 'vencido')
  )
  select jsonb_build_object(
    'limite', ca.limite_credito,
    'em_aberto', coalesce((select sum(saldo) from abertas), 0),
    'disponivel', greatest(ca.limite_credito - coalesce((select sum(saldo) from abertas), 0), 0),
    'vencido', coalesce((select sum(saldo) from abertas where due_date < current_date), 0),
    'prazo_dias', ca.prazo_dias,
    'status', ca.status)
    from public.corporate_accounts ca
   where ca.id = p_account and ca.tenant_id = p_tenant;
$$;

-- Pedido corporativo com entrega exige entregas (0077): antes dela, ENTREGA_INDISPONIVEL.
create function public.corporate_place_order(
  p_tenant uuid,
  p_user uuid,
  p_items jsonb,
  p_entrega jsonb default null,
  p_observacao text default null,
  p_idempotency_key text default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_key        text := coalesce(nullif(trim(coalesce(p_idempotency_key, '')), ''), '');
  v_buyer      record;
  v_conta      record;
  v_credito    jsonb;
  v_disponivel numeric(12,2);
  v_order      uuid;
  v_title      uuid;
  v_entrega    uuid;
  v_total      numeric(12,2) := 0;
  v_price      numeric;
  v_due        date;
  v_dup        jsonb;
  rec          record;
begin
  if p_tenant is null then
    raise exception 'EMPRESA_OBRIGATORIA';
  end if;
  if length(v_key) < 8 then
    raise exception 'CHAVE_IDEMPOTENCIA_INVALIDA';
  end if;
  if p_items is null or jsonb_typeof(p_items) <> 'array'
     or jsonb_array_length(p_items) = 0 then
    raise exception 'CARRINHO_VAZIO';
  end if;
  if jsonb_array_length(p_items) > 100 then
    raise exception 'ITENS_DEMAIS';
  end if;
  if p_observacao is not null and char_length(p_observacao) > 500 then
    raise exception 'OBSERVACAO_LONGA';
  end if;

  select b.account_id, b.papel into v_buyer
    from public.corporate_buyers b
   where b.auth_user_id = p_user and b.ativo and b.tenant_id = p_tenant;
  if v_buyer is null then
    raise exception 'COMPRADOR_INEXISTENTE';
  end if;
  if v_buyer.papel not in ('comprador', 'admin') then
    raise exception 'COMPRADOR_SEM_PERMISSAO';
  end if;

  -- trava a conta: pedidos simultâneos esperam um pelo outro
  select ca.id, ca.customer_id, ca.status, ca.prazo_dias into v_conta
    from public.corporate_accounts ca
   where ca.id = v_buyer.account_id and ca.tenant_id = p_tenant
     for update;
  if v_conta.id is null then
    raise exception 'COMPRADOR_INEXISTENTE';
  end if;
  if v_conta.status <> 'ativa' then
    raise exception 'CONTA_NAO_ATIVA: %', v_conta.status;
  end if;
  if not exists (select 1 from public.customers c
                  where c.id = v_conta.customer_id and c.tenant_id = p_tenant and c.ativo) then
    raise exception 'CLIENTE_BLOQUEADO';
  end if;

  -- idempotência: a mesma chave nunca cria dois pedidos
  select jsonb_build_object('order_id', o.id, 'total', o.total_amount, 'duplicate', true)
    into v_dup
    from public.varejo_orders o
   where o.tenant_id = p_tenant and o.idempotency_key = v_key;
  if v_dup is not null then
    return v_dup;
  end if;

  -- precifica tudo ANTES de gravar (o crédito é conferido sobre o total real)
  for rec in
    select elem->>'item_id' as item_id_raw, (elem->>'quantity') as qty_raw
      from jsonb_array_elements(p_items) as elem
  loop
    if rec.item_id_raw is null
       or rec.item_id_raw !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then
      raise exception 'ITEM_INVALIDO: %', rec.item_id_raw;
    end if;
    if rec.qty_raw is null or rec.qty_raw !~ '^[0-9]{1,5}$' or rec.qty_raw::integer < 1 then
      raise exception 'QUANTIDADE_INVALIDA';
    end if;
    select public.resolve_price(ci.id, 'atacado', rec.qty_raw::integer) into v_price
      from public.catalog_items ci
     where ci.id = rec.item_id_raw::uuid and ci.tenant_id = p_tenant and ci.active;
    if v_price is null then
      raise exception 'SEM_PRECO_OU_INATIVO: %', rec.item_id_raw;
    end if;
    v_total := v_total + round(v_price * rec.qty_raw::integer, 2);
  end loop;
  if v_total <= 0 then
    raise exception 'TOTAL_INVALIDO';
  end if;

  v_credito := public.corporate_credit(p_tenant, v_conta.id);
  if (v_credito->>'vencido')::numeric > 0 then
    raise exception 'TITULO_VENCIDO: %', v_credito->>'vencido';
  end if;
  v_disponivel := (v_credito->>'disponivel')::numeric;
  if v_total > v_disponivel then
    raise exception 'LIMITE_INSUFICIENTE: disponivel % total %', v_disponivel, v_total;
  end if;

  if p_entrega is not null then
    if to_regclass('public.entregas') is null then
      raise exception 'ENTREGA_INDISPONIVEL';
    end if;
    if jsonb_typeof(p_entrega) <> 'object'
       or coalesce(nullif(trim(p_entrega->>'logradouro'), ''), '') = '' then
      raise exception 'ENTREGA_ENDERECO_INVALIDO';
    end if;
  end if;

  v_due := current_date + v_conta.prazo_dias;

  insert into public.varejo_orders
    (tenant_id, customer_id, channel, status, total_amount, payment_method,
     idempotency_key, origem, etapa, convertido_em, venda_numero, condicao,
     discount_amount, corporate_account_id, user_id)
  values
    (p_tenant, v_conta.customer_id, 'atacado', 'pago', v_total, 'boleto', v_key,
     'corporativo', 'venda', now(),
     'V-' || lpad(public.varejo_proximo_numero(p_tenant, 'venda')::text, 4, '0'),
     case when v_conta.prazo_dias = 0 then 'À vista' else v_conta.prazo_dias || ' dias' end,
     0, v_conta.id, p_user)
  returning id into v_order;

  for rec in
    select (elem->>'item_id')::uuid as item_id, (elem->>'quantity')::integer as quantity
      from jsonb_array_elements(p_items) as elem
  loop
    v_price := public.resolve_price(rec.item_id, 'atacado', rec.quantity);
    insert into public.varejo_order_items
      (tenant_id, order_id, item_id, sku, name, unit_price, quantity, total)
    select p_tenant, v_order, ci.id, ci.sku, ci.name, v_price, rec.quantity,
           round(v_price * rec.quantity, 2)
      from public.catalog_items ci
     where ci.id = rec.item_id and ci.tenant_id = p_tenant;

    -- baixa direta; saldo insuficiente derruba o pedido inteiro
    perform public.register_stock_movement(
      rec.item_id, 'venda', rec.quantity, 'order', v_order, 'pedido corporativo', null);
  end loop;

  v_title := gen_random_uuid();
  insert into public.financial_titles
    (id, tenant_id, code, direction, status, principal_amount, issue_date,
     due_date, source_type, source_id, customer_id, idempotency_key)
  values
    (v_title, p_tenant, 'FIN-' || upper(substr(v_title::text, 1, 8)),
     'receivable', 'aberto', v_total, current_date, v_due,
     'corporativo', v_order, v_conta.customer_id, v_key || ':titulo');

  insert into public.financial_installments
    (tenant_id, title_id, number, due_date, principal_amount)
  values (p_tenant, v_title, 1, v_due, v_total);

  if p_entrega is not null then
    execute 'insert into public.entregas (tenant_id, order_id, status, endereco, observacao)
             values ($1, $2, ''aguardando'', $3, $4)
             returning id'
       into v_entrega
      using p_tenant, v_order,
            jsonb_build_object(
              'cep', nullif(regexp_replace(coalesce(p_entrega->>'cep', ''), '[^0-9]', '', 'g'), ''),
              'logradouro', nullif(trim(coalesce(p_entrega->>'logradouro', '')), ''),
              'numero', nullif(trim(coalesce(p_entrega->>'numero', '')), ''),
              'complemento', nullif(trim(coalesce(p_entrega->>'complemento', '')), ''),
              'bairro', nullif(trim(coalesce(p_entrega->>'bairro', '')), ''),
              'cidade', nullif(trim(coalesce(p_entrega->>'cidade', '')), ''),
              'uf', nullif(upper(trim(coalesce(p_entrega->>'uf', ''))), '')),
            nullif(trim(coalesce(p_observacao, '')), '');
  end if;

  return jsonb_build_object(
    'order_id', v_order,
    'account_id', v_conta.id,
    'title_id', v_title,
    'entrega_id', v_entrega,
    'total', v_total,
    'vencimento', v_due,
    'disponivel_antes', v_disponivel,
    'duplicate', false);
end $$;

-- 17) RLS ----------------------------------------------------------------------------------
alter table public.varejo_orders enable row level security;
alter table public.varejo_order_items enable row level security;
alter table public.quote_requests enable row level security;
alter table public.quote_request_items enable row level security;
alter table public.corporate_alerts enable row level security;
alter table public.webhook_events enable row level security;

-- comprador: só os próprios pedidos e itens
create policy varejo_orders_comprador_le on public.varejo_orders
  for select to authenticated
  using (user_id = (select auth.uid()));

create policy varejo_order_items_comprador_le on public.varejo_order_items
  for select to authenticated
  using (exists (select 1 from public.varejo_orders o
                  where o.id = varejo_order_items.order_id
                    and o.tenant_id = varejo_order_items.tenant_id
                    and o.user_id = (select auth.uid())));

-- equipe da empresa: pedidos e itens
create policy varejo_orders_operacional_le on public.varejo_orders
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente', 'operador', 'vendedor']));

create policy varejo_order_items_operacional_le on public.varejo_order_items
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente', 'operador', 'vendedor']));

-- alerta corporativo: só a gestão
create policy corporate_alerts_gestao_le on public.corporate_alerts
  for select to authenticated
  using (public.varejo_tem_papel(tenant_id, array['master', 'gerente']));

-- quote_requests, quote_request_items e webhook_events: sem policy (só service_role), como na NDP.

-- 18) Privilégios ---------------------------------------------------------------------------
revoke all on table
  public.varejo_orders, public.varejo_order_items, public.quote_requests,
  public.quote_request_items, public.corporate_alerts, public.webhook_events,
  public.v_comissao
  from anon, authenticated;

grant select on table
  public.varejo_orders, public.varejo_order_items, public.corporate_alerts, public.v_comissao
  to authenticated;

grant all on table
  public.varejo_orders, public.varejo_order_items, public.quote_requests,
  public.quote_request_items, public.corporate_alerts, public.webhook_events,
  public.v_comissao
  to service_role;

revoke execute on function
  public.reserve_order_stock(uuid, uuid),
  public.settle_order_stock(uuid, uuid),
  public.release_order_stock(uuid, uuid),
  public.enforce_orders_transition(),
  public.garantir_titulo_web(uuid, uuid, text, text, numeric, uuid),
  public.orders_titulo_web(),
  public.pdv_open_cash(uuid, numeric, uuid, text),
  public.pdv_cash_supply(uuid, text, numeric, text, text),
  public.pdv_close_cash(uuid, numeric),
  public.pdv_register_sale(uuid, jsonb, text, public.sales_channel, integer, uuid, text, numeric),
  public.post_order_accounting(uuid),
  public.trg_post_order(),
  public.sale_cancel(uuid, uuid, text, uuid),
  public.manual_register_sale(uuid, jsonb, text, public.sales_channel, integer, numeric, uuid, jsonb, jsonb, text, text),
  public.vendas_convert_to_sale(uuid, uuid),
  public.vendas_import_loja(uuid, uuid[]),
  public.corporate_credit(uuid, uuid),
  public.corporate_place_order(uuid, uuid, jsonb, jsonb, text, text)
  from public, anon, authenticated;

grant execute on function
  public.reserve_order_stock(uuid, uuid),
  public.settle_order_stock(uuid, uuid),
  public.release_order_stock(uuid, uuid),
  public.garantir_titulo_web(uuid, uuid, text, text, numeric, uuid),
  public.pdv_open_cash(uuid, numeric, uuid, text),
  public.pdv_cash_supply(uuid, text, numeric, text, text),
  public.pdv_close_cash(uuid, numeric),
  public.pdv_register_sale(uuid, jsonb, text, public.sales_channel, integer, uuid, text, numeric),
  public.post_order_accounting(uuid),
  public.sale_cancel(uuid, uuid, text, uuid),
  public.manual_register_sale(uuid, jsonb, text, public.sales_channel, integer, numeric, uuid, jsonb, jsonb, text, text),
  public.vendas_convert_to_sale(uuid, uuid),
  public.vendas_import_loja(uuid, uuid[]),
  public.corporate_credit(uuid, uuid),
  public.corporate_place_order(uuid, uuid, jsonb, jsonb, text, text)
  to service_role;

-- (commit do arquivo original: a transacao e a deste arquivo)

-- verificacao 0075
insert into g1_verificacao (migration, checagem, ok)
select '0075', v.checagem, v.ok from (
-- VERIFICAÇÃO PÓS-APLICAÇÃO 0075 · M56-G1 · Espelho NDP: pedidos, PDV, vendas e checkout
-- Somente leitura. Cada linha deve sair com ok = true.

with esperadas(nome) as (
  values ('varejo_orders'), ('varejo_order_items'), ('quote_requests'), ('quote_request_items'),
         ('corporate_alerts'), ('webhook_events')
)
select 'tabela ' || e.nome || ' existe com RLS' as checagem,
       coalesce(c.relrowsecurity, false) as ok
  from esperadas e
  left join pg_class c
    on c.relname = e.nome
   and c.relnamespace = 'public'::regnamespace
   and c.relkind = 'r'

union all
select '6 tabelas com tenant_id: FK para tenants com on delete restrict',
       count(*) = 6
  from pg_constraint k
  join pg_class c on c.oid = k.conrelid
 where c.relnamespace = 'public'::regnamespace
   and c.relname in ('varejo_orders', 'varejo_order_items', 'quote_requests', 'quote_request_items',
                     'corporate_alerts', 'webhook_events')
   and k.contype = 'f'
   and k.confrelid = 'public.tenants'::regclass
   and k.confdeltype = 'r'

union all
select '12 FKs compostas (pai da mesma empresa)',
       count(*) = 12
  from pg_constraint k
 where k.contype = 'f'
   and k.connamespace = 'public'::regnamespace
   and k.conname in ('varejo_orders_cliente_mesma_empresa_fkey', 'varejo_orders_caixa_mesma_empresa_fkey',
                     'varejo_orders_vendedor_mesma_empresa_fkey', 'varejo_orders_conta_corp_mesma_empresa_fkey',
                     'varejo_order_items_pedido_mesma_empresa_fkey', 'varejo_order_items_item_mesma_empresa_fkey',
                     'caixa_movements_pedido_mesma_empresa_fkey', 'quote_requests_cliente_mesma_empresa_fkey',
                     'quote_request_items_orcamento_mesma_empresa_fkey', 'quote_request_items_item_mesma_empresa_fkey',
                     'corporate_alerts_pedido_mesma_empresa_fkey', 'corporate_alerts_conta_mesma_empresa_fkey')
   and array_length(k.conkey, 1) = 2

union all
select '5 uniques (tenant_id, id) para as FKs compostas',
       count(*) = 5
  from pg_constraint
 where contype = 'u'
   and connamespace = 'public'::regnamespace
   and conname in ('customers_tenant_id_id_key', 'sellers_tenant_id_id_key',
                   'corporate_accounts_tenant_id_id_key', 'varejo_orders_tenant_id_id_key',
                   'quote_requests_tenant_id_id_key')

union all
select 'numeros de pedido, venda e idempotencia unicos por empresa',
       count(*) = 3
  from pg_indexes
 where schemaname = 'public'
   and indexname in ('varejo_orders_pedido_numero_key', 'varejo_orders_venda_numero_key',
                     'varejo_orders_tenant_idempotency')
   and indexdef ilike '%unique%'
   and indexdef ilike '%tenant_id%'

union all
select 'webhook_events: unicidade inclui a empresa',
       exists (select 1 from pg_constraint
                where conname = 'webhook_events_tenant_provider_external_event_key' and contype = 'u'
                  and array_length(conkey, 1) = 4)

union all
select 'v_comissao roda com quem consulta (security_invoker)',
       coalesce((select 'security_invoker=true' = any (c.reloptions)
                   from pg_class c
                  where c.relname = 'v_comissao' and c.relnamespace = 'public'::regnamespace
                    and c.relkind = 'v'), false)

union all
select '5 policies de leitura (comprador 2, equipe 2, gestao 1)',
       count(*) = 5
  from pg_policies
 where schemaname = 'public'
   and tablename in ('varejo_orders', 'varejo_order_items', 'corporate_alerts')
   and cmd = 'SELECT'

union all
select 'quote_* e webhook_events sem policy (so service_role)',
       not exists (select 1 from pg_policies
                    where schemaname = 'public'
                      and tablename in ('quote_requests', 'quote_request_items', 'webhook_events'))

union all
select '3 policies de equipe usam varejo_tem_papel e nenhuma usa profiles',
       count(*) filter (where qual ilike '%varejo_tem_papel%') = 3
   and count(*) filter (where qual ilike '%profiles%' and qual not ilike '%varejo_tem_papel%') = 0
  from pg_policies
 where schemaname = 'public'
   and policyname in ('varejo_orders_operacional_le', 'varejo_order_items_operacional_le',
                      'corporate_alerts_gestao_le')

union all
select 'anon sem leitura em nada da 0075',
       not bool_or(has_table_privilege('anon', ('public.' || t)::regclass, 'SELECT'))
  from unnest(array['varejo_orders', 'varejo_order_items', 'quote_requests', 'quote_request_items',
                    'corporate_alerts', 'webhook_events', 'v_comissao']) t

union all
select 'authenticated so le pedidos, itens, alertas e comissao; nada de quote/webhook',
       not bool_or(has_table_privilege('authenticated', ('public.' || t)::regclass, 'INSERT, UPDATE, DELETE, TRUNCATE'))
   and not has_table_privilege('authenticated', 'public.quote_requests', 'SELECT')
   and not has_table_privilege('authenticated', 'public.quote_request_items', 'SELECT')
   and not has_table_privilege('authenticated', 'public.webhook_events', 'SELECT')
  from unnest(array['varejo_orders', 'varejo_order_items', 'quote_requests', 'quote_request_items',
                    'corporate_alerts', 'webhook_events', 'v_comissao']) t

union all
select '18 funcoes da 0075 com search_path vazio',
       count(*) = 18
  from pg_proc p
 where p.pronamespace = 'public'::regnamespace
   and p.proname in ('reserve_order_stock', 'settle_order_stock', 'release_order_stock',
                     'enforce_orders_transition', 'garantir_titulo_web', 'orders_titulo_web',
                     'pdv_open_cash', 'pdv_cash_supply', 'pdv_close_cash', 'pdv_register_sale',
                     'post_order_accounting', 'trg_post_order', 'sale_cancel',
                     'manual_register_sale', 'vendas_convert_to_sale', 'vendas_import_loja',
                     'corporate_credit', 'corporate_place_order')
   and p.proconfig @> array['search_path=""']

union all
select 'nenhuma funcao da 0075 executavel por anon ou authenticated',
       not bool_or(has_function_privilege('anon', p.oid, 'EXECUTE')
                or has_function_privilege('authenticated', p.oid, 'EXECUTE'))
  from pg_proc p
 where p.pronamespace = 'public'::regnamespace
   and p.proname in ('reserve_order_stock', 'settle_order_stock', 'release_order_stock',
                     'enforce_orders_transition', 'garantir_titulo_web', 'orders_titulo_web',
                     'pdv_open_cash', 'pdv_cash_supply', 'pdv_close_cash', 'pdv_register_sale',
                     'post_order_accounting', 'trg_post_order', 'sale_cancel',
                     'manual_register_sale', 'vendas_convert_to_sale', 'vendas_import_loja',
                     'corporate_credit', 'corporate_place_order')

union all
select '14 RPCs da 0075 recebem p_tenant como 1o parametro',
       count(*) = 14
  from pg_proc p
 where p.pronamespace = 'public'::regnamespace
   and p.proname in ('reserve_order_stock', 'settle_order_stock', 'release_order_stock',
                     'garantir_titulo_web', 'pdv_open_cash', 'pdv_cash_supply', 'pdv_close_cash',
                     'pdv_register_sale', 'sale_cancel', 'manual_register_sale',
                     'vendas_convert_to_sale', 'vendas_import_loja', 'corporate_credit',
                     'corporate_place_order')
   and p.proargnames[1] = 'p_tenant'

union all
select 'nenhuma funcao da 0075 com a empresa fixa 0001 ou dado da NDP',
       not exists (
         select 1 from pg_proc p
          where p.pronamespace = 'public'::regnamespace
            and p.proname in ('pdv_open_cash', 'pdv_cash_supply', 'pdv_close_cash', 'pdv_register_sale',
                              'post_order_accounting', 'sale_cancel', 'manual_register_sale',
                              'vendas_convert_to_sale', 'vendas_import_loja', 'corporate_credit',
                              'corporate_place_order', 'garantir_titulo_web')
            and (p.prosrc like '%00000000-0000-0000-0000-000000000001%' or p.prosrc ilike '%nuvemdepapel%'))

union all
select '3 gatilhos de pedido (transicao, titulo web, lancamento adiado)',
       count(*) = 3
   and bool_and(g.tgname <> 'trg_post_order_accounting' or (g.tgdeferrable and g.tginitdeferred))
  from pg_trigger g
  join pg_class c on c.oid = g.tgrelid
 where c.relnamespace = 'public'::regnamespace
   and c.relname = 'varejo_orders'
   and not g.tgisinternal
   and g.tgname in ('trg_orders_transition', 'trg_orders_titulo_web', 'trg_post_order_accounting')

union all
select 'varejo_orders vazia apos aplicar (sem carga de dados)',
       not exists (select 1 from public.varejo_orders)
) v;

do $$
declare v_falhas text;
begin
  select string_agg(checagem, ' | ') into v_falhas from g1_verificacao where migration = '0075' and ok is not true;
  if v_falhas is not null then
    raise exception 'VERIFICACAO 0075 FALHOU (nada foi gravado): %', v_falhas;
  end if;
end;
$$;

-- ======================================================================================
-- 0076
-- ======================================================================================

-- preflight 0076
-- PREFLIGHT 0076 · M56-G1 · Espelho NDP: compras e fiscal
-- Somente leitura. Rodar antes de aplicar 0076 (estado 0072, 0073, 0074 e 0075 aplicadas).
-- Sem exceção = pronto para aplicar.

do $$
declare
  v_existentes text;
begin
  if to_regprocedure('public.varejo_proximo_numero(uuid,text)') is null
     or to_regprocedure('public.varejo_tem_papel(uuid,text[])') is null then
    raise exception 'PREFLIGHT 1 FALHOU: funções da 0072 ausentes (aplicar 0072 antes)';
  end if;
  if to_regclass('public.item_commercial_data') is null
     or to_regprocedure('public.ean_dv_valido(text)') is null
     or to_regprocedure('public.register_stock_movement(uuid,text,integer,text,uuid,text,uuid)') is null
     or not exists (select 1 from pg_constraint where conname = 'catalog_items_tenant_id_id_key' and contype = 'u') then
    raise exception 'PREFLIGHT 2 FALHOU: catálogo e estoque da 0073 ausentes (aplicar 0073 antes)';
  end if;
  if to_regclass('public.financial_installments') is null
     or to_regprocedure('public.seed_chart_of_accounts(uuid)') is null
     or to_regprocedure('public.journal_post(uuid,date,text,uuid,text,text,uuid,jsonb,text)') is null then
    raise exception 'PREFLIGHT 3 FALHOU: financeiro da 0074 ausente (aplicar 0074 antes)';
  end if;
  if not exists (select 1 from pg_constraint where conname = 'varejo_orders_tenant_id_id_key' and contype = 'u') then
    raise exception 'PREFLIGHT 4 FALHOU: varejo_orders sem unique (tenant_id, id) da 0075';
  end if;
  if current_setting('server_version_num')::integer < 150000 then
    raise exception 'PREFLIGHT 5 FALHOU: Postgres % não aceita "on delete set null (coluna)"; precisa 15 ou mais',
      current_setting('server_version');
  end if;

  select string_agg(c.relname, ', ' order by c.relname)
    into v_existentes
    from pg_class c
   where c.relnamespace = 'public'::regnamespace
     and c.relname = any (array[
       'tenant_company', 'sefaz_config', 'ncm_referencia', 'suppliers', 'purchase_orders', 'purchase_order_items', 'purchase_receipts', 'purchase_receipt_items', 'compra_envios', 'compra_importacao', 'compra_transporte', 'compra_transporte_eventos', 'nfe_recebidas', 'notas_entrada', 'nfe_emissoes', 'supplier_item_map', 'item_supplier_data',
       'ncm_referencia_id_seq', 'idx_purchase_orders_supplier', 'purchase_order_items_po_item_key',
       'idx_purchase_receipts_po', 'idx_purchase_receipt_items_poi', 'idx_compra_envios_po',
       'idx_transporte_eventos_po', 'idx_nfe_recebidas_pendentes', 'idx_notas_entrada_status',
       'idx_nfe_emissoes_order', 'idx_nfe_emissoes_tenant_created', 'nfe_emissoes_chave_key',
       'item_supplier_data_item_sku_key', 'item_supplier_data_supplier_idx'
     ]);
  if v_existentes is not null then
    raise exception 'PREFLIGHT 6 FALHOU: já existem no schema public: %', v_existentes;
  end if;

  select string_agg(p.proname, ', ' order by p.proname)
    into v_existentes
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace
     and p.proname in ('dun14_dv_valido', 'compra_proximo_codigo', 'compra_proxima_entrada_direta',
                       'post_purchase_receipt_accounting', 'trg_post_receipt', 'purchase_receive');
  if v_existentes is not null then
    raise exception 'PREFLIGHT 7 FALHOU: funções já existem: %', v_existentes;
  end if;

  raise notice 'PREFLIGHT 0076 OK: pode aplicar';
end;
$$;

-- migration 0076
-- 0076 · M56-G1 · Espelho NDP: compras e fiscal
-- Origem: formato final depois das migrations da NDP 0009, 0011, 0013, 0014, 0017, 0019,
--         0022, 0031, 0046 e 0047, extraído de um banco descartável com pg_dump --schema-only.
-- Mapa: docs/m56/G1-MAPA-ESPELHO.md (3.7, 3.8). Decisões aplicadas: 4.4, 4.5, 4.7.
--   * Toda FK para tenants é on delete restrict (4.7).
--   * FKs compostas (tenant_id, x): pedido de compra, item, fornecedor, nota e pedido de venda
--     precisam ser da mesma empresa.
--   * Policies de equipe usam varejo_tem_papel (0072). As da NDP 0009 não comparavam a empresa.
--   * item_supplier_data deixa de ter leitura pública: só a gestão da empresa (4.5).
--   * compra_proximo_codigo e compra_proxima_entrada_direta numeram por empresa
--     (varejo_proximo_numero, 4.4); seq_numero_compra e seq_entrada_direta não entram.
--   * purchase_receive recebe p_tenant como 1º parâmetro (nada de …0001).
--   * nfe_emissoes.order_id aponta para varejo_orders (0075).
--   * Contabilidade da compra (post_purchase_receipt_accounting) fica aqui (mapa 3.8).
--   * ean_dv_valido já veio na 0073; aqui entra só dun14_dv_valido.
--   * ncm_referencia é global (lista fixa de globais) e entra com a carga da NDP 0046.
-- Acesso: anon sem nada. authenticated só lê o que a policy deixa. sefaz_config e
--   ncm_referencia sem policy (só service_role). Toda escrita e toda função: só service_role.
-- Depende de 0072, 0073, 0074 e 0075.

-- (begin do arquivo original: a transacao e a deste arquivo)

-- 1) Função de apoio -------------------------------------------------------------------
create function public.dun14_dv_valido(p_code text)
returns boolean
language plpgsql
immutable
set search_path = ''
as $$
declare
  d text := regexp_replace(coalesce(p_code, ''), '[^0-9]', '', 'g');
  s integer := 0;
  w integer := 3;
  i integer;
begin
  if d !~ '^[0-9]{14}$' then
    return false;
  end if;
  -- soma os 13 primeiros, pesos 3/1 alternando da direita (pos 13) p/ esquerda
  i := length(d) - 1;
  while i >= 1 loop
    s := s + substring(d, i, 1)::integer * w;
    w := case when w = 3 then 1 else 3 end;
    i := i - 1;
  end loop;
  return ((10 - (s % 10)) % 10) = substring(d, length(d), 1)::integer;
end;
$$;

comment on function public.dun14_dv_valido(text) is
  'Dígito verificador GS1 mod-10 de DUN-14 (NDP 0031). Usada no CHECK de item_supplier_data.gtin_master.';

-- 2) Empresa emitente e SEFAZ (NDP 0013/0014) -------------------------------------------
create table public.tenant_company (
  tenant_id uuid primary key references public.tenants(id) on delete restrict,
  razao_social text not null check (char_length(razao_social) >= 2),
  fantasia text not null default '',
  cnpj text not null check (cnpj ~ '^[0-9]{14}$'),
  ie text not null default '',
  im text not null default '',
  regime text not null default 'simples' check (regime in ('simples', 'normal', 'mei')),
  email text not null default '',
  telefone text not null default '',
  endereco jsonb not null default '{}'::jsonb,
  site text not null default '',
  updated_at timestamptz not null default now(),
  updated_by uuid references auth.users(id) on delete set null
);

comment on table public.tenant_company is 'Dados do emitente da empresa (NF-e). Leitura: gestão da empresa.';

create table public.sefaz_config (
  tenant_id uuid primary key references public.tenants(id) on delete restrict,
  ambiente text not null default 'homologacao' check (ambiente in ('homologacao', 'producao')),
  serie_nfe integer not null default 1 check (serie_nfe >= 1),
  serie_nfce integer not null default 1 check (serie_nfce >= 1),
  cfop_padrao text not null default '5102' check (cfop_padrao ~ '^[0-9]{4}$'),
  pedir_documento boolean not null default true,
  csc_id text not null default '',
  csc_token text not null default '',
  updated_at timestamptz not null default now()
);

comment on table public.sefaz_config is 'Configuração SEFAZ da empresa. Tem o token CSC: RLS sem policy, só service_role.';

-- 3) NCM de referência (global, NDP 0046/0047) -------------------------------------------
create table public.ncm_referencia (
  id bigint generated by default as identity primary key,
  categoria_papelaria text not null unique,
  ncm text not null,
  descricao_oficial text not null,
  confianca text not null default 'confirmado'
    check (confianca in ('confirmado', 'inferido', 'nao_confirmado')),
  observacao text,
  fonte_url text,
  created_at timestamptz not null default now()
);

comment on table public.ncm_referencia is
  'Tabela de referencia (consulta manual) de NCM para produtos de papelaria. Nao alimenta nenhum matching automatico - cadastro feito deliberadamente a parte (decisao de 2026-11-09).';
comment on column public.ncm_referencia.categoria_papelaria is
  'Categoria interna de papelaria usada para localizar o NCM (ex.: cadernos, fita_adesiva). Chave unica.';
comment on column public.ncm_referencia.confianca is
  'confirmado = NCM validado em fonte oficial/especializada. inferido = deduzido por regras (gramatura, etc), sem fonte que cite o produto final. nao_confirmado = melhor candidato encontrado, precisa checar com contador antes de usar.';
comment on column public.ncm_referencia.observacao is
  'Ressalvas (ex.: depende de gramatura, composicao de fibra, material da superficie) que podem mudar o NCM do produto real.';

-- 4) Fornecedores (NDP 0009) ---------------------------------------------------------------
create table public.suppliers (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  name text not null,
  contact_email text,
  cnpj text,
  user_id uuid references auth.users(id) on delete set null,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  ie text,
  uf character(2) check (uf is null or uf ~ '^[A-Z]{2}$'),
  pais text not null default 'Brasil',
  constraint suppliers_tenant_id_id_key unique (tenant_id, id),
  constraint suppliers_tenant_id_name_key unique (tenant_id, name)
);

-- 5) Pedidos de compra e recebimento (NDP 0009/0017/0019) ---------------------------------
create table public.purchase_orders (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  supplier_id uuid not null,
  code text not null,
  status text not null default 'aberto' check (status in ('aberto', 'parcial', 'recebido', 'cancelado')),
  total numeric(12,2) not null default 0 check (total >= 0),
  notes text,
  expected_at date,
  created_by uuid references auth.users(id),
  idempotency_key text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  origem text not null default 'nacional' check (origem in ('nacional', 'importacao')),
  tipo text not null default 'pedido' check (tipo in ('pedido', 'entrada_direta')),
  frete numeric(12,2) not null default 0 check (frete >= 0),
  desconto numeric(12,2) not null default 0 check (desconto >= 0),
  condicao text not null default '28 dias' check (condicao in ('À vista', '28 dias', '30/60', '30/60/90')),
  conferido_em timestamptz,
  concluida_em timestamptz,
  cancelada_em timestamptz,
  constraint purchase_orders_tenant_id_code_key unique (tenant_id, code),
  constraint purchase_orders_tenant_id_idempotency_key_key unique (tenant_id, idempotency_key),
  constraint purchase_orders_tenant_id_id_key unique (tenant_id, id),
  constraint purchase_orders_fornecedor_mesma_empresa_fkey foreign key (tenant_id, supplier_id)
    references public.suppliers (tenant_id, id)
);

create index idx_purchase_orders_supplier on public.purchase_orders (tenant_id, supplier_id, created_at desc);

create table public.purchase_order_items (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  purchase_order_id uuid not null,
  item_id uuid not null,
  sku_snapshot text not null,
  name_snapshot text not null,
  quantity integer not null check (quantity > 0),
  unit_cost numeric(12,4) not null check (unit_cost >= 0),
  line_total numeric(12,2) not null check (line_total >= 0),
  created_at timestamptz not null default now(),
  qtd_recebida integer not null default 0 check (qtd_recebida >= 0),
  custo_final numeric(12,4),
  constraint purchase_order_items_tenant_id_id_key unique (tenant_id, id),
  constraint purchase_order_items_pedido_mesma_empresa_fkey foreign key (tenant_id, purchase_order_id)
    references public.purchase_orders (tenant_id, id) on delete cascade,
  constraint purchase_order_items_item_mesma_empresa_fkey foreign key (tenant_id, item_id)
    references public.catalog_items (tenant_id, id)
);

create unique index purchase_order_items_po_item_key on public.purchase_order_items (purchase_order_id, item_id);

create table public.purchase_receipts (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  purchase_order_id uuid not null,
  code text not null,
  status text not null default 'postado' check (status in ('postado', 'cancelado')),
  received_at timestamptz not null default now(),
  total numeric(12,2) not null default 0 check (total >= 0),
  notes text,
  idempotency_key text not null,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  constraint purchase_receipts_tenant_id_code_key unique (tenant_id, code),
  constraint purchase_receipts_tenant_id_idempotency_key_key unique (tenant_id, idempotency_key),
  constraint purchase_receipts_tenant_id_id_key unique (tenant_id, id),
  constraint purchase_receipts_pedido_mesma_empresa_fkey foreign key (tenant_id, purchase_order_id)
    references public.purchase_orders (tenant_id, id)
);

create index idx_purchase_receipts_po on public.purchase_receipts (tenant_id, purchase_order_id);

create table public.purchase_receipt_items (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  receipt_id uuid not null,
  purchase_order_item_id uuid not null,
  quantity integer not null check (quantity > 0),
  created_at timestamptz not null default now(),
  constraint purchase_receipt_items_nota_mesma_empresa_fkey foreign key (tenant_id, receipt_id)
    references public.purchase_receipts (tenant_id, id) on delete cascade,
  constraint purchase_receipt_items_item_pedido_mesma_empresa_fkey foreign key (tenant_id, purchase_order_item_id)
    references public.purchase_order_items (tenant_id, id)
);

create index idx_purchase_receipt_items_poi on public.purchase_receipt_items (purchase_order_item_id);

-- 6) Acompanhamento da compra (NDP 0019) ---------------------------------------------------
create table public.compra_envios (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  purchase_order_id uuid not null,
  para text not null,
  enviado_em timestamptz not null default now(),
  constraint compra_envios_pedido_mesma_empresa_fkey foreign key (tenant_id, purchase_order_id)
    references public.purchase_orders (tenant_id, id) on delete cascade
);

create index idx_compra_envios_po on public.compra_envios (purchase_order_id, enviado_em desc);

create table public.compra_importacao (
  purchase_order_id uuid primary key,
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  moeda text not null default 'USD' check (moeda in ('USD', 'EUR', 'JPY', 'CNY')),
  cambio numeric(12,4) not null check (cambio > 0),
  di text,
  frete_int numeric(12,2) not null default 0 check (frete_int >= 0),
  seguro numeric(12,2) not null default 0 check (seguro >= 0),
  aliq_ii numeric(5,2) not null default 0 check (aliq_ii >= 0 and aliq_ii <= 100),
  aliq_ipi numeric(5,2) not null default 0 check (aliq_ipi >= 0 and aliq_ipi <= 100),
  aliq_pis numeric(5,2) not null default 2.10 check (aliq_pis >= 0 and aliq_pis <= 100),
  aliq_cofins numeric(5,2) not null default 9.65 check (aliq_cofins >= 0 and aliq_cofins <= 100),
  aliq_icms numeric(5,2) not null default 0 check (aliq_icms >= 0 and aliq_icms < 100),
  despesas numeric(12,2) not null default 0 check (despesas >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint compra_importacao_pedido_mesma_empresa_fkey foreign key (tenant_id, purchase_order_id)
    references public.purchase_orders (tenant_id, id) on delete cascade
);

create table public.compra_transporte (
  purchase_order_id uuid primary key,
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  transportadora text,
  codigo text,
  previsao date,
  status text not null default 'aguardando'
    check (status in ('aguardando', 'transito', 'saiu', 'chegou', 'producao', 'embarcado',
                      'transito_int', 'porto', 'desembaraco', 'liberado')),
  updated_at timestamptz not null default now(),
  constraint compra_transporte_pedido_mesma_empresa_fkey foreign key (tenant_id, purchase_order_id)
    references public.purchase_orders (tenant_id, id) on delete cascade
);

create table public.compra_transporte_eventos (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  purchase_order_id uuid not null,
  status text not null,
  texto text not null,
  local text,
  ocorrido_em timestamptz not null default now(),
  constraint compra_transporte_eventos_pedido_mesma_empresa_fkey foreign key (tenant_id, purchase_order_id)
    references public.purchase_orders (tenant_id, id) on delete cascade
);

create index idx_transporte_eventos_po on public.compra_transporte_eventos (purchase_order_id, ocorrido_em);

-- 7) Notas fiscais (NDP 0011/0014/0017) -----------------------------------------------------
create table public.nfe_recebidas (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  chave character(44) not null,
  numero text not null,
  serie text not null,
  emitente_cnpj text not null,
  emitente_nome text not null,
  emitente_uf character(2),
  emitida_em timestamptz not null,
  valor_total numeric(12,2) not null check (valor_total >= 0),
  xml_url text,
  itens jsonb,
  manifestacao text not null default 'pendente'
    check (manifestacao in ('pendente', 'ciencia', 'confirmada', 'desconhecida', 'nao_realizada')),
  purchase_order_id uuid,
  baixada_em timestamptz not null default now(),
  created_at timestamptz not null default now(),
  constraint nfe_recebidas_tenant_id_chave_key unique (tenant_id, chave),
  constraint nfe_recebidas_tenant_id_id_key unique (tenant_id, id),
  constraint nfe_recebidas_pedido_mesma_empresa_fkey foreign key (tenant_id, purchase_order_id)
    references public.purchase_orders (tenant_id, id) on delete set null (purchase_order_id)
);

create index idx_nfe_recebidas_pendentes on public.nfe_recebidas (tenant_id, manifestacao, emitida_em desc);

create table public.notas_entrada (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  purchase_order_id uuid not null,
  tipo text not null check (tipo in ('fornecedor', 'propria')),
  nfe_recebida_id uuid,
  numero text not null,
  serie text not null,
  chave character(44),
  cfop text not null check (cfop in ('1102', '2102', '3102')),
  status text not null check (status in ('ok', 'divergente', 'transmitida', 'rejeitada')),
  divergencias text[] not null default '{}'::text[],
  aceita_com text[],
  emitida_em timestamptz,
  created_at timestamptz not null default now(),
  constraint notas_entrada_purchase_order_id_key unique (purchase_order_id),
  constraint notas_entrada_pedido_mesma_empresa_fkey foreign key (tenant_id, purchase_order_id)
    references public.purchase_orders (tenant_id, id) on delete cascade,
  constraint notas_entrada_nfe_mesma_empresa_fkey foreign key (tenant_id, nfe_recebida_id)
    references public.nfe_recebidas (tenant_id, id) on delete set null (nfe_recebida_id)
);

create index idx_notas_entrada_status on public.notas_entrada (tenant_id, status);

create table public.nfe_emissoes (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  tipo text not null default 'saida' check (tipo in ('saida', 'entrada')),
  order_id uuid,
  purchase_order_id uuid,
  numero bigint not null check (numero > 0),
  serie integer not null default 1 check (serie >= 1),
  natureza_operacao text not null default 'Venda de mercadoria',
  cfop text not null default '5102',
  destinatario jsonb not null default '{}'::jsonb,
  frete jsonb not null default '{}'::jsonb,
  itens jsonb not null default '[]'::jsonb,
  totais jsonb not null default '{}'::jsonb,
  dados_adicionais text,
  status text not null default 'pendente'
    check (status in ('pendente', 'transmitida', 'autorizada', 'rejeitada', 'cancelada')),
  cancelada_em timestamptz,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  ambiente text not null default 'homologacao' check (ambiente in ('homologacao', 'producao')),
  modelo smallint not null default 55 check (modelo in (55, 65)),
  chave text check (chave is null or chave ~ '^[0-9]{44}$'),
  recibo text,
  protocolo text,
  xml text,
  motivo text,
  transmitida_em timestamptz,
  autorizada_em timestamptz,
  constraint nfe_emissoes_check check (order_id is not null or purchase_order_id is not null),
  constraint nfe_emissoes_autorizada_ok
    check (status <> 'autorizada' or (chave is not null and protocolo is not null and autorizada_em is not null)),
  constraint nfe_emissoes_pendente_ok
    check (status <> 'pendente' or (recibo is null and transmitida_em is null)),
  constraint nfe_emissoes_transmitida_ok check (status <> 'transmitida' or recibo is not null),
  constraint nfe_emissoes_tenant_id_serie_numero_key unique (tenant_id, serie, numero),
  constraint nfe_emissoes_venda_mesma_empresa_fkey foreign key (tenant_id, order_id)
    references public.varejo_orders (tenant_id, id) on delete set null (order_id),
  constraint nfe_emissoes_compra_mesma_empresa_fkey foreign key (tenant_id, purchase_order_id)
    references public.purchase_orders (tenant_id, id) on delete set null (purchase_order_id)
);

create index idx_nfe_emissoes_order on public.nfe_emissoes (order_id) where order_id is not null;
create index idx_nfe_emissoes_tenant_created on public.nfe_emissoes (tenant_id, created_at desc);
create unique index nfe_emissoes_chave_key on public.nfe_emissoes (tenant_id, chave) where chave is not null;

-- 8) Fornecedor x item (NDP 0017/0031) ----------------------------------------------------
create table public.supplier_item_map (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  supplier_id uuid not null,
  fornecedor_codigo text not null,
  item_id uuid not null,
  created_at timestamptz not null default now(),
  constraint supplier_item_map_tenant_id_supplier_id_fornecedor_codigo_key
    unique (tenant_id, supplier_id, fornecedor_codigo),
  constraint supplier_item_map_fornecedor_mesma_empresa_fkey foreign key (tenant_id, supplier_id)
    references public.suppliers (tenant_id, id) on delete cascade,
  constraint supplier_item_map_item_mesma_empresa_fkey foreign key (tenant_id, item_id)
    references public.catalog_items (tenant_id, id) on delete cascade
);

create table public.item_supplier_data (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  item_id uuid not null,
  supplier_id uuid,
  supplier_sku text,
  manufacturer_ref text,
  supplier_name text,
  manufacturer text,
  source_type text not null default 'manual' check (source_type in ('reval', 'manual', 'outro')),
  source_url text,
  pack_qty integer check (pack_qty is null or pack_qty >= 1),
  master_qty integer check (master_qty is null or master_qty >= 1),
  gtin_inner text check (gtin_inner is null
    or ((gtin_inner ~ '^[0-9]{8}$' or gtin_inner ~ '^[0-9]{13}$') and public.ean_dv_valido(gtin_inner))),
  gtin_master text check (gtin_master is null
    or ((gtin_master ~ '^[0-9]{8}$' or gtin_master ~ '^[0-9]{13}$') and public.ean_dv_valido(gtin_master))
    or (gtin_master ~ '^[0-9]{14}$' and public.dun14_dv_valido(gtin_master))),
  emb_comprimento_cm numeric(8,2) check (emb_comprimento_cm is null or emb_comprimento_cm >= 0),
  emb_altura_cm numeric(8,2) check (emb_altura_cm is null or emb_altura_cm >= 0),
  emb_largura_cm numeric(8,2) check (emb_largura_cm is null or emb_largura_cm >= 0),
  emb_peso_kg numeric(10,3) check (emb_peso_kg is null or emb_peso_kg >= 0),
  master_comprimento_cm numeric(8,2) check (master_comprimento_cm is null or master_comprimento_cm >= 0),
  master_altura_cm numeric(8,2) check (master_altura_cm is null or master_altura_cm >= 0),
  master_largura_cm numeric(8,2) check (master_largura_cm is null or master_largura_cm >= 0),
  master_peso_kg numeric(10,3) check (master_peso_kg is null or master_peso_kg >= 0),
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint item_supplier_data_item_mesma_empresa_fkey foreign key (tenant_id, item_id)
    references public.catalog_items (tenant_id, id) on delete cascade,
  constraint item_supplier_data_fornecedor_mesma_empresa_fkey foreign key (tenant_id, supplier_id)
    references public.suppliers (tenant_id, id) on delete set null (supplier_id)
);

create unique index item_supplier_data_item_sku_key on public.item_supplier_data (item_id, supplier_sku)
  where supplier_sku is not null;
create index item_supplier_data_supplier_idx on public.item_supplier_data (supplier_id)
  where supplier_id is not null;

comment on table public.item_supplier_data is
  'Fornecedor, código no fornecedor, fabricante e embalagem do item. Sem leitura pública (4.5): só a gestão da empresa.';

-- 9) Carga global do NCM (NDP 0046, igual) ---------------------------------------------
insert into public.ncm_referencia (categoria_papelaria, ncm, descricao_oficial, confianca, observacao, fonte_url) values
('cadernos', '4820.20.00', 'Cadernos', 'confirmado', null, 'https://actana.com.br/tabela-ncm/48204000'),
('classificadores_encadernacao', '4820.30.00', 'Classificadores, encadernacoes (exceto capas para livros) e capas de processos', 'confirmado', null, 'https://actana.com.br/tabela-ncm/48203000'),
('blocos_notas', '4820.40.00', 'Formularios comerciais continuos / blocos (impressos em formularios de multiplas vias)', 'confirmado', null, 'https://buscadorncm.com.br/ncm/4820'),
('albuns', '4820.50.00', 'Albuns para amostras ou para colecoes', 'confirmado', null, 'https://buscadorncm.com.br/ncm/4820'),
('envelopes', '4817.10.00', 'Envelopes de papel ou cartao', 'confirmado', null, 'https://taxradar.app/ncm/48'),
('etiquetas_papel', '4821.10.00', 'Etiquetas de qualquer especie, de papel ou cartao, impressas', 'confirmado', 'Se a etiqueta NAO for impressa, o codigo correto passa a ser 4821.90.00.', 'https://taxradar.app/ncm/48'),
('papel_sulfite_impressao', '4802.56.10', 'Papel e cartao, nao revestidos, p/ escrita/impressao, 40-150 g/m2, em folhas, nenhum lado > 360mm, sem dobras', 'inferido', 'Inferencia por gramatura (sulfite comum ~75g/m2) e formato A4 (297x210mm cabe no limite). A fonte nao cita "sulfite" ou "A4" literalmente - confirme a gramatura/composicao de fibra do papel real antes de usar em nota fiscal.', 'https://buscadorncm.com.br/ncm/4802'),
('cartolina', '4802.58.99', 'Papel e cartao, nao revestidos, p/ escrita/impressao, acima de 150 g/m2, outros', 'inferido', 'Cartolina tipicamente tem gramatura >150g/m2, mas a fonte nao define "cartolina" explicitamente. Se o produto tiver mais de 10% de fibra mecanica, o codigo correto muda para a serie 4802.6x. Confirme com o fabricante.', 'https://buscadorncm.com.br/ncm/4802'),
('papel_crepom', '4808.90.00', 'Papel e cartao ondulados/encrespados/plissados/gofrados/estampados/perfurados - outros', 'nao_confirmado', 'Nenhuma fonte pesquisada cita "papel crepom" diretamente. Este e o melhor candidato dentro da posicao 4808 (que cobre papel encrespado/plissado), mas NAO esta confirmado - verifique com o fornecedor/contador antes de usar.', 'https://taxradar.app/ncm/4808'),
('papel_cartao_adesivo', '4811.41.90', 'Papel e cartao gomados ou adesivos (autoadesivos) - outros', 'inferido', 'Cobre fita crepe/fita adesiva DE PAPEL (base de papel, nao de plastico) e etiquetas adesivas de papel. Fita adesiva de plastico (BOPP/durex transparente) fica em 3919.10.90, nao aqui.', 'https://ncm.fazcomex.com.br/48114-papel-e-cartao-gomados-ou-adesivos/'),
('fita_adesiva_plastico', '3919.10.90', 'Chapas, folhas, tiras, fitas, peliculas e outras formas planas, autoadesivas, de plastico, em rolos de largura <=20cm - outras', 'confirmado', 'Fita adesiva com base de plastico (ex.: durex/scotch transparente, BOPP). Fita crepe de papel vai em 4811.41.90.', 'https://actana.com.br/tabela-ncm/39191090'),
('artigos_escritorio_escolar_plastico', '3926.10.00', 'Artigos de escritorio e artigos escolares (de plastico)', 'confirmado', 'Codigo residual da posicao 39.26 (outras obras de plastico), usado por decisao de consulta Cosit p/ caixas/pastas plasticas de arquivo; tambem cobre reguas, estojos e afins de plastico sem posicao mais especifica.', 'https://tributodevido.com.br/portal/classificacao-fiscal-de-caixas-plasticas-para-arquivos-em-escritorios/'),
('pasta_arquivo_plastico', '3926.10.00', 'Artigos de escritorio e artigos escolares (de plastico)', 'confirmado', 'Mesmo codigo de artigos_escritorio_escolar_plastico - Solucao de Consulta Cosit no 98.105 classificou caixa plastica p/ guardar documentos aqui (Cap. 39, posicao residual 39.26, subposicao 3926.10).', 'https://tributodevido.com.br/portal/classificacao-fiscal-de-caixas-plasticas-para-arquivos-em-escritorios/'),
('mochila_escolar', '4202.92.00', 'Malas e artigos semelhantes com superficie exterior de folhas de plastico ou de materias texteis - outros', 'confirmado', 'Vale para mochila com superficie em tecido/sintetico/plastico (caso comum escolar). Se a superficie for de couro natural, o codigo muda (posicao 4202.1x).', 'https://buscadorncm.com.br/ncm/42029200'),
('borracha_apagar', '4016.92.00', 'Obras de borracha vulcanizada nao endurecida - borrachas de apagar', 'confirmado', null, null),
('caneta_esferografica', '9608.10.00', 'Canetas esferograficas', 'confirmado', null, null),
('marca_texto', '9608.20.00', 'Canetas e marcadores com ponta de feltro ou outras pontas porosas (marca-texto)', 'confirmado', null, null),
('lapis_giz_cera', '9609.10.00', 'Lapis e giz de cera', 'confirmado', null, null),
('lapiseira', '9608.40.00', 'Lapiseiras', 'confirmado', null, null),
('tesoura', '8213.00.00', 'Tesouras e suas laminas', 'confirmado', null, null),
('apontador_grampeador_perfurador', '8472.90.40', 'Apontadores de lapis, grampeadores, perfuradores e desgrampeadores (de escritorio)', 'confirmado', null, null),
('cola_geral', '3505.20.00', 'Colas (a base de amido/fecula ou de dextrina/outros amidos modificados) - inclui cola bastao escolar', 'confirmado', null, 'https://www.remessaonline.com.br/ncm/colas-3505-20-00/')
on conflict (categoria_papelaria) do nothing;

-- 10) Numeração por empresa (NDP 0019, decisão 4.4) ----------------------------------------
create function public.compra_proximo_codigo(p_tenant uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_tenant is null then
    raise exception 'EMPRESA_OBRIGATORIA';
  end if;
  return 'PC-' || lpad(public.varejo_proximo_numero(p_tenant, 'compra')::text, 8, '0');
end $$;

create function public.compra_proxima_entrada_direta(p_tenant uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_tenant is null then
    raise exception 'EMPRESA_OBRIGATORIA';
  end if;
  return 'EN-' || lpad(public.varejo_proximo_numero(p_tenant, 'entrada_direta')::text, 4, '0');
end $$;

-- 11) Contabilidade da compra (NDP 0022, mapa 3.8) -----------------------------------------
create function public.post_purchase_receipt_accounting(p_receipt uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  r       record;
  v_lines jsonb;
begin
  -- relê status/total FINAIS: o update total do purchase_receive vem depois do insert.
  select id, tenant_id, status, total, code, received_at::date as recebido
    into r
    from public.purchase_receipts
   where id = p_receipt;

  if not found then return; end if;
  if r.status is distinct from 'postado' then return; end if;
  if r.total is null or r.total <= 0 then return; end if;

  perform public.seed_chart_of_accounts(r.tenant_id);

  if exists (select 1 from public.journal_entries
              where tenant_id = r.tenant_id
                and idempotency_key = 'compra:' || r.id) then
    return;
  end if;

  v_lines := jsonb_build_array(
    jsonb_build_object('code', '1.1.3', 'debit', r.total, 'credit', 0),
    jsonb_build_object('code', '2.1.1', 'debit', 0,       'credit', r.total)
  );

  perform public.journal_post(
    p_tenant       => r.tenant_id,
    p_competencia  => r.recebido,
    p_source_type  => 'compra',
    p_source_id    => r.id,
    p_description  => 'Recebimento da compra ' || r.code,
    p_document     => r.code,
    p_cost_center  => null,
    p_lines        => v_lines,
    p_idem         => 'compra:' || r.id
  );
end $$;

create function public.trg_post_receipt()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.post_purchase_receipt_accounting(new.id);
  return null;
end $$;

create constraint trigger trg_post_receipt_accounting after insert or update on public.purchase_receipts
  deferrable initially deferred
  for each row execute function public.trg_post_receipt();

-- 12) Recebimento da compra (NDP 0017, versão final, com p_tenant) --------------------------
create function public.purchase_receive(
  p_tenant uuid,
  p_purchase_order_id uuid,
  p_items jsonb,
  p_idempotency_key text,
  p_notes text default null,
  p_created_by uuid default null,
  p_conferido boolean default false
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_key text := coalesce(nullif(trim(coalesce(p_idempotency_key, '')), ''), '');
  v_po record;
  v_receipt uuid;
  v_code text;
  v_total numeric(12,2) := 0;
  v_title uuid := null;
  v_dup jsonb;
  v_elem jsonb;
  v_poi record;
  v_qty integer;
  v_mercadorias numeric(12,4) := 0;
  v_total_po numeric(12,2) := 0;
  v_receipt_value numeric(12,2) := 0;
  v_import record;
  v_fob numeric(12,2);
  v_cif numeric(12,2);
  v_ii numeric(12,2);
  v_ipi numeric(12,2);
  v_pis numeric(12,2);
  v_cofins numeric(12,2);
  v_icms numeric(12,2);
  v_saldo numeric(12,4);
  v_offsets integer[];
  v_base numeric(12,2);
  v_amount numeric(12,2);
  rec record;
begin
  if p_tenant is null then
    raise exception 'EMPRESA_OBRIGATORIA';
  end if;
  if length(v_key) < 8 then
    raise exception 'CHAVE_IDEMPOTENCIA_INVALIDA';
  end if;
  if p_items is null or jsonb_typeof(p_items) <> 'array'
     or jsonb_array_length(p_items) = 0 then
    raise exception 'RECEBIMENTO_VAZIO';
  end if;

  -- idempotência: a mesma chave nunca gera duas notas na mesma empresa.
  select jsonb_build_object('receipt_id', r.id, 'total', r.total, 'duplicate', true)
    into v_dup
    from public.purchase_receipts r
   where r.tenant_id = p_tenant and r.idempotency_key = v_key;
  if v_dup is not null then
    return v_dup;
  end if;

  select * into v_po
    from public.purchase_orders po
   where po.id = p_purchase_order_id and po.tenant_id = p_tenant
     for update;
  if not found then
    raise exception 'PEDIDO_INEXISTENTE';
  end if;
  if v_po.status in ('recebido', 'cancelado') then
    raise exception 'PO_NAO_RECEBIVEL: %', v_po.status;
  end if;

  -- RC-05: só a conferência do console exige a nota de entrada vinculada.
  if p_conferido and not exists (
    select 1 from public.notas_entrada ne
     where ne.purchase_order_id = v_po.id and ne.tenant_id = p_tenant and ne.status = 'ok'
  ) then
    raise exception 'NOTA_OBRIGATORIA';
  end if;

  v_receipt := gen_random_uuid();
  v_code := 'NR-' || upper(substr(v_receipt::text, 1, 8));

  insert into public.purchase_receipts
    (id, tenant_id, purchase_order_id, code, notes, idempotency_key, created_by)
  values
    (v_receipt, p_tenant, v_po.id, v_code,
     nullif(trim(coalesce(p_notes, '')), ''), v_key, p_created_by);

  for v_elem in select elem from jsonb_array_elements(p_items) as elem loop
    v_qty := (v_elem->>'quantity')::integer;
    if v_qty is null or v_qty < 1 or v_qty > 999999 then
      raise exception 'QUANTIDADE_INVALIDA';
    end if;

    select poi.*,
           coalesce((select sum(ri.quantity)
                       from public.purchase_receipt_items ri
                      where ri.purchase_order_item_id = poi.id
                        and ri.tenant_id = p_tenant), 0) as ja_recebido
      into v_poi
      from public.purchase_order_items poi
     where poi.id = (v_elem->>'purchase_order_item_id')::uuid
       and poi.purchase_order_id = v_po.id
       and poi.tenant_id = p_tenant;
    if not found then
      raise exception 'ITEM_FORA_DO_PEDIDO';
    end if;
    if v_poi.ja_recebido + v_qty > v_poi.quantity then
      raise exception 'QTD_ACIMA_DO_PEDIDO: % (pendente %)',
        v_poi.sku_snapshot, v_poi.quantity - v_poi.ja_recebido;
    end if;

    insert into public.purchase_receipt_items
      (tenant_id, receipt_id, purchase_order_item_id, quantity)
    values
      (p_tenant, v_receipt, v_poi.id, v_qty);

    v_total := v_total + v_qty * v_poi.unit_cost;

    update public.purchase_order_items
       set qtd_recebida = v_poi.ja_recebido + v_qty
     where id = v_poi.id;

    perform public.register_stock_movement(
      v_poi.item_id, 'entrada', v_qty, 'compra', v_receipt,
      'recebimento ' || v_code, p_created_by);
  end loop;

  if v_total <= 0 then
    raise exception 'TOTAL_INVALIDO';
  end if;

  update public.purchase_receipts set total = v_total where id = v_receipt;

  -- custos (5.2): rateio de custo_final por item antes de fechar valores
  select coalesce(sum(i.quantity * i.unit_cost), 0)
    into v_mercadorias
    from public.purchase_order_items i
   where i.purchase_order_id = v_po.id;

  if v_po.origem = 'nacional' then
    v_total_po := greatest(0, v_mercadorias + v_po.frete - v_po.desconto);
    update public.purchase_order_items
       set custo_final = round(unit_cost * (v_total_po / v_mercadorias), 4)
     where purchase_order_id = v_po.id;
  else
    -- nacionalização da importação (5.2). Pendência da NDP: validar com a contabilidade.
    select * into v_import from public.compra_importacao ci
     where ci.purchase_order_id = v_po.id and ci.tenant_id = p_tenant;
    if not found then
      raise exception 'IMPORTACAO_SEM_DADOS';
    end if;
    v_fob := v_mercadorias * v_import.cambio;
    v_cif := v_fob + (v_import.frete_int + v_import.seguro) * v_import.cambio;
    v_ii := v_cif * v_import.aliq_ii / 100;
    v_ipi := (v_cif + v_ii) * v_import.aliq_ipi / 100;
    v_pis := v_cif * v_import.aliq_pis / 100;
    v_cofins := v_cif * v_import.aliq_cofins / 100;
    v_icms := ((v_cif + v_ii + v_ipi + v_pis + v_cofins + v_import.despesas)
               / (1 - v_import.aliq_icms / 100)) * v_import.aliq_icms / 100;
    v_total_po := v_cif + v_ii + v_ipi + v_pis + v_cofins
                  + v_import.despesas + v_icms;
    update public.purchase_order_items
       set custo_final = round(unit_cost * v_total_po / v_mercadorias, 4)
     where purchase_order_id = v_po.id;
  end if;

  -- valor deste recebimento já nacionalizado (base do título a pagar)
  select coalesce(sum(ri.quantity * poi.custo_final), 0)
    into v_receipt_value
    from public.purchase_receipt_items ri
    join public.purchase_order_items poi on poi.id = ri.purchase_order_item_id
   where ri.receipt_id = v_receipt;

  -- custo médio ponderado (RC-06): o saldo atual já inclui esta entrada
  for rec in
    select ri.quantity, poi.item_id, poi.custo_final
      from public.purchase_receipt_items ri
      join public.purchase_order_items poi on poi.id = ri.purchase_order_item_id
     where ri.receipt_id = v_receipt
  loop
    select coalesce(s.stock_available, 0)
      into v_saldo
      from public.item_stock s
     where s.item_id = rec.item_id and s.tenant_id = p_tenant;
    if coalesce(v_saldo, 0) <= 0 then
      insert into public.item_commercial_data (item_id, cost_price)
      values (rec.item_id, rec.custo_final)
      on conflict (item_id) do update set cost_price = excluded.cost_price;
    else
      insert into public.item_commercial_data (item_id, cost_price)
      values (rec.item_id, rec.custo_final)
      on conflict (item_id) do update
        set cost_price = round(
          ((v_saldo - rec.quantity)
             * coalesce(public.item_commercial_data.cost_price, rec.custo_final)
           + rec.quantity * rec.custo_final) / v_saldo, 4);
    end if;
  end loop;

  -- pedido: status, total cheio (mercadorias+frete-desconto) e marcadoras
  update public.purchase_orders po
     set status = case
       when not exists (
         select 1 from public.purchase_order_items i
          where i.purchase_order_id = po.id
            and coalesce((select sum(ri.quantity)
                            from public.purchase_receipt_items ri
                           where ri.purchase_order_item_id = i.id), 0)
                < i.quantity
       ) then 'recebido'
       else 'parcial'
     end,
     total = v_total_po,
     conferido_em = case when p_conferido then now() else po.conferido_em end,
     concluida_em = case
       when p_conferido or not exists (
         select 1 from public.purchase_order_items i
          where i.purchase_order_id = po.id
            and coalesce((select sum(ri.quantity)
                            from public.purchase_receipt_items ri
                           where ri.purchase_order_item_id = i.id), 0)
                < i.quantity
       ) then coalesce(po.concluida_em, now())
       else po.concluida_em
     end,
     updated_at = now()
   where po.id = v_po.id;

  -- título a pagar com N parcelas pela condição (5.6); a última absorve o arredondamento.
  v_title := gen_random_uuid();
  insert into public.financial_titles
    (id, tenant_id, code, direction, status, principal_amount, issue_date,
     due_date, source_type, source_id, customer_id, idempotency_key, created_by)
  values
    (v_title, p_tenant, 'FIN-' || upper(substr(v_title::text, 1, 8)),
     'payable', 'aberto', v_receipt_value, current_date,
     current_date + case v_po.condicao
       when 'À vista' then 0
       when '30/60' then 30
       when '30/60/90' then 30
       else 28
     end,
     'purchase_receipt', v_receipt, null, v_key || ':payable', p_created_by);

  v_offsets := case v_po.condicao
    when 'À vista' then array[0]
    when '30/60' then array[30, 60]
    when '30/60/90' then array[30, 60, 90]
    else array[28]
  end;
  v_base := trunc(v_receipt_value / array_length(v_offsets, 1), 2);
  if v_base = 0 then
    raise exception 'VALOR_PARCELA_INVALIDA';
  end if;
  for i in 1..array_length(v_offsets, 1) loop
    v_amount := case
      when i = array_length(v_offsets, 1)
        then v_receipt_value - v_base * (array_length(v_offsets, 1) - 1)
      else v_base
    end;
    insert into public.financial_installments
      (tenant_id, title_id, number, due_date, principal_amount)
    values
      (p_tenant, v_title, i, current_date + v_offsets[i], v_amount);
  end loop;

  return jsonb_build_object(
    'receipt_id', v_receipt,
    'title_id', v_title,
    'total', v_receipt_value,
    'duplicate', false
  );
end $$;

-- 13) RLS -------------------------------------------------------------------------------
alter table public.tenant_company enable row level security;
alter table public.sefaz_config enable row level security;
alter table public.ncm_referencia enable row level security;
alter table public.suppliers enable row level security;
alter table public.purchase_orders enable row level security;
alter table public.purchase_order_items enable row level security;
alter table public.purchase_receipts enable row level security;
alter table public.purchase_receipt_items enable row level security;
alter table public.compra_envios enable row level security;
alter table public.compra_importacao enable row level security;
alter table public.compra_transporte enable row level security;
alter table public.compra_transporte_eventos enable row level security;
alter table public.nfe_recebidas enable row level security;
alter table public.notas_entrada enable row level security;
alter table public.nfe_emissoes enable row level security;
alter table public.supplier_item_map enable row level security;
alter table public.item_supplier_data enable row level security;

-- sefaz_config (token CSC) e ncm_referencia ficam sem policy: só service_role.
create policy tenant_company_gestao_le on public.tenant_company
  for select to authenticated
  using (public.varejo_tem_papel(tenant_company.tenant_id, array['master', 'gerente']));

create policy suppliers_gestao_le on public.suppliers
  for select to authenticated
  using (public.varejo_tem_papel(suppliers.tenant_id, array['master', 'gerente']));

create policy purchase_orders_gestao_le on public.purchase_orders
  for select to authenticated
  using (public.varejo_tem_papel(purchase_orders.tenant_id, array['master', 'gerente']));

create policy purchase_order_items_gestao_le on public.purchase_order_items
  for select to authenticated
  using (public.varejo_tem_papel(purchase_order_items.tenant_id, array['master', 'gerente']));

create policy purchase_receipts_gestao_le on public.purchase_receipts
  for select to authenticated
  using (public.varejo_tem_papel(purchase_receipts.tenant_id, array['master', 'gerente']));

create policy purchase_receipt_items_gestao_le on public.purchase_receipt_items
  for select to authenticated
  using (public.varejo_tem_papel(purchase_receipt_items.tenant_id, array['master', 'gerente']));

create policy compra_envios_gestao_le on public.compra_envios
  for select to authenticated
  using (public.varejo_tem_papel(compra_envios.tenant_id, array['master', 'gerente']));

create policy compra_importacao_gestao_le on public.compra_importacao
  for select to authenticated
  using (public.varejo_tem_papel(compra_importacao.tenant_id, array['master', 'gerente']));

create policy compra_transporte_gestao_le on public.compra_transporte
  for select to authenticated
  using (public.varejo_tem_papel(compra_transporte.tenant_id, array['master', 'gerente']));

create policy compra_transporte_eventos_gestao_le on public.compra_transporte_eventos
  for select to authenticated
  using (public.varejo_tem_papel(compra_transporte_eventos.tenant_id, array['master', 'gerente']));

create policy nfe_recebidas_gestao_le on public.nfe_recebidas
  for select to authenticated
  using (public.varejo_tem_papel(nfe_recebidas.tenant_id, array['master', 'gerente']));

create policy notas_entrada_gestao_le on public.notas_entrada
  for select to authenticated
  using (public.varejo_tem_papel(notas_entrada.tenant_id, array['master', 'gerente']));

create policy nfe_emissoes_gestao_le on public.nfe_emissoes
  for select to authenticated
  using (public.varejo_tem_papel(nfe_emissoes.tenant_id, array['master', 'gerente']));

create policy supplier_item_map_gestao_le on public.supplier_item_map
  for select to authenticated
  using (public.varejo_tem_papel(supplier_item_map.tenant_id, array['master', 'gerente']));

create policy item_supplier_data_gestao_le on public.item_supplier_data
  for select to authenticated
  using (public.varejo_tem_papel(item_supplier_data.tenant_id, array['master', 'gerente']));

-- 14) Privilégios -----------------------------------------------------------------------
revoke all on public.tenant_company from anon, authenticated;
revoke all on public.sefaz_config from anon, authenticated;
revoke all on public.ncm_referencia from anon, authenticated;
revoke all on public.suppliers from anon, authenticated;
revoke all on public.purchase_orders from anon, authenticated;
revoke all on public.purchase_order_items from anon, authenticated;
revoke all on public.purchase_receipts from anon, authenticated;
revoke all on public.purchase_receipt_items from anon, authenticated;
revoke all on public.compra_envios from anon, authenticated;
revoke all on public.compra_importacao from anon, authenticated;
revoke all on public.compra_transporte from anon, authenticated;
revoke all on public.compra_transporte_eventos from anon, authenticated;
revoke all on public.nfe_recebidas from anon, authenticated;
revoke all on public.notas_entrada from anon, authenticated;
revoke all on public.nfe_emissoes from anon, authenticated;
revoke all on public.supplier_item_map from anon, authenticated;
revoke all on public.item_supplier_data from anon, authenticated;

grant select on public.tenant_company to authenticated;
grant select on public.suppliers to authenticated;
grant select on public.purchase_orders to authenticated;
grant select on public.purchase_order_items to authenticated;
grant select on public.purchase_receipts to authenticated;
grant select on public.purchase_receipt_items to authenticated;
grant select on public.compra_envios to authenticated;
grant select on public.compra_importacao to authenticated;
grant select on public.compra_transporte to authenticated;
grant select on public.compra_transporte_eventos to authenticated;
grant select on public.nfe_recebidas to authenticated;
grant select on public.notas_entrada to authenticated;
grant select on public.nfe_emissoes to authenticated;
grant select on public.supplier_item_map to authenticated;
grant select on public.item_supplier_data to authenticated;

grant all on public.tenant_company to service_role;
grant all on public.sefaz_config to service_role;
grant all on public.ncm_referencia to service_role;
grant all on public.suppliers to service_role;
grant all on public.purchase_orders to service_role;
grant all on public.purchase_order_items to service_role;
grant all on public.purchase_receipts to service_role;
grant all on public.purchase_receipt_items to service_role;
grant all on public.compra_envios to service_role;
grant all on public.compra_importacao to service_role;
grant all on public.compra_transporte to service_role;
grant all on public.compra_transporte_eventos to service_role;
grant all on public.nfe_recebidas to service_role;
grant all on public.notas_entrada to service_role;
grant all on public.nfe_emissoes to service_role;
grant all on public.supplier_item_map to service_role;
grant all on public.item_supplier_data to service_role;
revoke all on sequence public.ncm_referencia_id_seq from anon, authenticated;
grant usage, select on sequence public.ncm_referencia_id_seq to service_role;

revoke execute on function public.dun14_dv_valido(text) from public, anon, authenticated;
revoke execute on function public.compra_proximo_codigo(uuid) from public, anon, authenticated;
revoke execute on function public.compra_proxima_entrada_direta(uuid) from public, anon, authenticated;
revoke execute on function public.post_purchase_receipt_accounting(uuid) from public, anon, authenticated;
revoke execute on function public.trg_post_receipt() from public, anon, authenticated;
revoke execute on function public.purchase_receive(uuid, uuid, jsonb, text, text, uuid, boolean) from public, anon, authenticated;

grant execute on function public.dun14_dv_valido(text) to service_role;
grant execute on function public.compra_proximo_codigo(uuid) to service_role;
grant execute on function public.compra_proxima_entrada_direta(uuid) to service_role;
grant execute on function public.post_purchase_receipt_accounting(uuid) to service_role;
grant execute on function public.purchase_receive(uuid, uuid, jsonb, text, text, uuid, boolean) to service_role;

-- (commit do arquivo original: a transacao e a deste arquivo)

-- verificacao 0076
insert into g1_verificacao (migration, checagem, ok)
select '0076', v.checagem, v.ok from (
-- VERIFICAÇÃO PÓS-APLICAÇÃO 0076 · M56-G1 · Espelho NDP: compras e fiscal
-- Somente leitura. Cada linha deve sair com ok = true.

with esperadas(nome) as (
  values ('tenant_company'), ('sefaz_config'), ('ncm_referencia'), ('suppliers'), ('purchase_orders'),
         ('purchase_order_items'), ('purchase_receipts'), ('purchase_receipt_items'), ('compra_envios'),
         ('compra_importacao'), ('compra_transporte'), ('compra_transporte_eventos'), ('nfe_recebidas'),
         ('notas_entrada'), ('nfe_emissoes'), ('supplier_item_map'), ('item_supplier_data')
)
select 'tabela ' || e.nome || ' existe com RLS' as checagem,
       coalesce(c.relrowsecurity, false) as ok
  from esperadas e
  left join pg_class c
    on c.relname = e.nome
   and c.relnamespace = 'public'::regnamespace
   and c.relkind = 'r'

union all
select '16 tabelas com tenant_id: FK para tenants com on delete restrict (ncm e global)',
       count(*) = 16
  from pg_constraint k
  join pg_class c on c.oid = k.conrelid
 where c.relnamespace = 'public'::regnamespace
   and c.relname in ('tenant_company', 'sefaz_config', 'ncm_referencia', 'suppliers', 'purchase_orders',
                    'purchase_order_items', 'purchase_receipts', 'purchase_receipt_items', 'compra_envios',
                    'compra_importacao', 'compra_transporte', 'compra_transporte_eventos', 'nfe_recebidas',
                    'notas_entrada', 'nfe_emissoes', 'supplier_item_map', 'item_supplier_data')
   and k.contype = 'f'
   and k.confrelid = 'public.tenants'::regclass
   and k.confdeltype = 'r'

union all
select 'ncm_referencia global, sem tenant_id',
       not exists (select 1 from information_schema.columns
                    where table_schema = 'public' and table_name = 'ncm_referencia' and column_name = 'tenant_id')

union all
select '19 FKs compostas (pai da mesma empresa)',
       count(*) = 19
  from pg_constraint k
 where k.contype = 'f'
   and k.connamespace = 'public'::regnamespace
   and k.conname like '%mesma_empresa_fkey'
   and k.conrelid::regclass::text in ('purchase_orders', 'purchase_order_items', 'purchase_receipts',
                                      'purchase_receipt_items', 'compra_envios', 'compra_importacao',
                                      'compra_transporte', 'compra_transporte_eventos', 'nfe_recebidas',
                                      'notas_entrada', 'nfe_emissoes', 'supplier_item_map', 'item_supplier_data')
   and array_length(k.conkey, 1) = 2

union all
select 'nfe_emissoes aponta para varejo_orders (0075)',
       exists (select 1 from pg_constraint
                where conname = 'nfe_emissoes_venda_mesma_empresa_fkey'
                  and confrelid = 'public.varejo_orders'::regclass)

union all
select '5 uniques (tenant_id, id) para as FKs compostas',
       count(*) = 5
  from pg_constraint
 where contype = 'u'
   and connamespace = 'public'::regnamespace
   and conname in ('suppliers_tenant_id_id_key', 'purchase_orders_tenant_id_id_key',
                   'purchase_order_items_tenant_id_id_key', 'purchase_receipts_tenant_id_id_key',
                   'nfe_recebidas_tenant_id_id_key')

union all
select 'codigo e idempotencia de compra e recebimento unicos por empresa',
       count(*) = 4
  from pg_constraint
 where contype = 'u'
   and connamespace = 'public'::regnamespace
   and conname in ('purchase_orders_tenant_id_code_key', 'purchase_orders_tenant_id_idempotency_key_key',
                   'purchase_receipts_tenant_id_code_key', 'purchase_receipts_tenant_id_idempotency_key_key')

union all
select '15 policies de gestao, todas com varejo_tem_papel e nenhuma com profiles',
       count(*) = 15
   and count(*) filter (where qual ilike '%varejo_tem_papel%') = 15
   and count(*) filter (where qual ilike '%profiles%' and qual not ilike '%varejo_tem_papel%') = 0
  from pg_policies
 where schemaname = 'public'
   and tablename in ('tenant_company', 'sefaz_config', 'ncm_referencia', 'suppliers', 'purchase_orders',
                    'purchase_order_items', 'purchase_receipts', 'purchase_receipt_items', 'compra_envios',
                    'compra_importacao', 'compra_transporte', 'compra_transporte_eventos', 'nfe_recebidas',
                    'notas_entrada', 'nfe_emissoes', 'supplier_item_map', 'item_supplier_data')
   and cmd = 'SELECT'

union all
select 'sefaz_config e ncm_referencia sem policy (so service_role)',
       not exists (select 1 from pg_policies
                    where schemaname = 'public' and tablename in ('sefaz_config', 'ncm_referencia'))

union all
select 'item_supplier_data sem leitura publica (4.5)',
       not exists (select 1 from pg_policies
                    where schemaname = 'public' and tablename = 'item_supplier_data'
                      and (roles @> array['anon']::name[] or roles @> array['public']::name[]))

union all
select 'anon sem leitura em nada da 0076',
       not bool_or(has_table_privilege('anon', ('public.' || t)::regclass, 'SELECT'))
  from unnest(array['tenant_company', 'sefaz_config', 'ncm_referencia', 'suppliers', 'purchase_orders',
                    'purchase_order_items', 'purchase_receipts', 'purchase_receipt_items', 'compra_envios',
                    'compra_importacao', 'compra_transporte', 'compra_transporte_eventos', 'nfe_recebidas',
                    'notas_entrada', 'nfe_emissoes', 'supplier_item_map', 'item_supplier_data']) t

union all
select 'authenticated so le; nada em sefaz_config e ncm_referencia',
       not bool_or(has_table_privilege('authenticated', ('public.' || t)::regclass, 'INSERT, UPDATE, DELETE, TRUNCATE'))
   and not has_table_privilege('authenticated', 'public.sefaz_config', 'SELECT')
   and not has_table_privilege('authenticated', 'public.ncm_referencia', 'SELECT')
  from unnest(array['tenant_company', 'sefaz_config', 'ncm_referencia', 'suppliers', 'purchase_orders',
                    'purchase_order_items', 'purchase_receipts', 'purchase_receipt_items', 'compra_envios',
                    'compra_importacao', 'compra_transporte', 'compra_transporte_eventos', 'nfe_recebidas',
                    'notas_entrada', 'nfe_emissoes', 'supplier_item_map', 'item_supplier_data']) t

union all
select '6 funcoes da 0076 com search_path vazio',
       count(*) = 6
  from pg_proc p
 where p.pronamespace = 'public'::regnamespace
   and p.proname in ('dun14_dv_valido', 'compra_proximo_codigo', 'compra_proxima_entrada_direta',
                     'post_purchase_receipt_accounting', 'trg_post_receipt', 'purchase_receive')
   and p.proconfig @> array['search_path=""']

union all
select 'nenhuma funcao da 0076 executavel por anon ou authenticated',
       not bool_or(has_function_privilege('anon', p.oid, 'EXECUTE')
                or has_function_privilege('authenticated', p.oid, 'EXECUTE'))
  from pg_proc p
 where p.pronamespace = 'public'::regnamespace
   and p.proname in ('dun14_dv_valido', 'compra_proximo_codigo', 'compra_proxima_entrada_direta',
                     'post_purchase_receipt_accounting', 'trg_post_receipt', 'purchase_receive')

union all
select '3 RPCs da 0076 recebem p_tenant como 1o parametro',
       count(*) = 3
  from pg_proc p
 where p.pronamespace = 'public'::regnamespace
   and p.proname in ('compra_proximo_codigo', 'compra_proxima_entrada_direta', 'purchase_receive')
   and p.proargnames[1] = 'p_tenant'

union all
select 'nenhuma funcao da 0076 com a empresa fixa 0001 ou dado da NDP',
       not exists (
         select 1 from pg_proc p
          where p.pronamespace = 'public'::regnamespace
            and p.proname in ('dun14_dv_valido', 'compra_proximo_codigo', 'compra_proxima_entrada_direta',
                     'post_purchase_receipt_accounting', 'trg_post_receipt', 'purchase_receive')
            and (p.prosrc like '%00000000-0000-0000-0000-000000000001%' or p.prosrc ilike '%nuvemdepapel%'))

union all
select 'gatilho de lancamento do recebimento adiado',
       exists (select 1 from pg_trigger g
                where g.tgrelid = 'public.purchase_receipts'::regclass
                  and g.tgname = 'trg_post_receipt_accounting'
                  and g.tgdeferrable and g.tginitdeferred)

union all
select 'ncm_referencia com as 22 linhas da NDP 0046',
       (select count(*) from public.ncm_referencia) = 22

union all
select 'tabelas por empresa vazias apos aplicar (sem carga de dados)',
       not exists (select 1 from public.suppliers)
   and not exists (select 1 from public.purchase_orders)
   and not exists (select 1 from public.tenant_company)
   and not exists (select 1 from public.sefaz_config)
   and not exists (select 1 from public.nfe_emissoes)
) v;

do $$
declare v_falhas text;
begin
  select string_agg(checagem, ' | ') into v_falhas from g1_verificacao where migration = '0076' and ok is not true;
  if v_falhas is not null then
    raise exception 'VERIFICACAO 0076 FALHOU (nada foi gravado): %', v_falhas;
  end if;
end;
$$;

-- ======================================================================================
-- 0077
-- ======================================================================================

-- preflight 0077
-- PREFLIGHT 0077 · M56-G1 · Espelho NDP: logística e marketing
-- Somente leitura. Rodar antes de aplicar 0077 (estado 0072 a 0076 aplicadas).
-- Sem exceção = pronto para aplicar.

do $$
declare
  v_existentes text;
begin
  if to_regprocedure('public.varejo_tem_papel(uuid,text[])') is null
     or to_regclass('public.varejo_profiles') is null
     or to_regclass('public.customers') is null then
    raise exception 'PREFLIGHT 1 FALHOU: equipe e clientes da 0072 ausentes (aplicar 0072 antes)';
  end if;
  if not exists (select 1 from pg_constraint where conname = 'catalog_items_tenant_id_id_key' and contype = 'u') then
    raise exception 'PREFLIGHT 2 FALHOU: catalog_items sem unique (tenant_id, id) da 0073';
  end if;
  if to_regclass('public.financial_installments') is null
     or not exists (select 1 from pg_constraint where conname = 'financial_installments_tenant_id_id_key' and contype = 'u') then
    raise exception 'PREFLIGHT 3 FALHOU: parcelas da 0074 ausentes ou sem unique (tenant_id, id)';
  end if;
  if not exists (select 1 from pg_constraint where conname = 'varejo_orders_tenant_id_id_key' and contype = 'u')
     or not exists (select 1 from pg_constraint where conname = 'customers_tenant_id_id_key' and contype = 'u')
     or to_regprocedure('public.sale_cancel(uuid,uuid,text,uuid)') is null then
    raise exception 'PREFLIGHT 4 FALHOU: pedidos e vendas da 0075 ausentes (aplicar 0075 antes)';
  end if;
  if current_setting('server_version_num')::integer < 150000 then
    raise exception 'PREFLIGHT 5 FALHOU: Postgres % não aceita "on delete set null (coluna)"; precisa 15 ou mais',
      current_setting('server_version');
  end if;
  if to_regclass('storage.buckets') is null then
    raise exception 'PREFLIGHT 6 FALHOU: schema storage ausente';
  end if;

  select string_agg(c.relname, ', ' order by c.relname)
    into v_existentes
    from pg_class c
   where c.relnamespace = 'public'::regnamespace
     and c.relname = any (array[
       'entregas', 'entrega_eventos', 'freight_tabelas', 'email_messages', 'club_plans',
       'club_subscriptions', 'cobranca_reguas', 'cobranca_envios', 'cart_recovery_rules',
       'cart_recovery_sends', 'marketing_config', 'customer_reactivation', 'review_requests',
       'product_reviews', 'insight_cartas', 'publications', 'marketplace_channels',
       'marketplace_accounts', 'marketplace_listings', 'marketplace_jobs', 'marketplace_orders',
       'marketplace_webhooks',
       'idx_entregas_status', 'idx_entrega_eventos_entrega', 'idx_freight_cotacao',
       'idx_email_messages_tenant_dir_created', 'idx_email_messages_nao_lidas',
       'uq_email_messages_dedupe_inbound', 'uq_email_messages_resend_id', 'idx_club_plans_tenant_active',
       'idx_club_subscriptions_profile', 'idx_club_subscriptions_preapproval', 'uq_club_subscriptions_ativa',
       'idx_cobranca_envios_inst', 'idx_cart_recovery_sends_order', 'idx_customer_reactivation_status',
       'idx_review_requests_reclamacao', 'idx_product_reviews_item', 'insight_cartas_tenant_created_idx',
       'marketplace_accounts_tenant_idx', 'marketplace_listings_externo_unico', 'marketplace_listings_item_idx',
       'marketplace_jobs_dedupe_ativo', 'marketplace_jobs_fila_idx', 'marketplace_orders_tenant_idx',
       'marketplace_webhooks_tenant_idx', 'varejo_profiles_tenant_id_id_key'
     ]);
  if v_existentes is not null then
    raise exception 'PREFLIGHT 7 FALHOU: já existem no schema public: %', v_existentes;
  end if;

  if exists (select 1 from pg_constraint where conname = 'varejo_profiles_tenant_id_id_key') then
    raise exception 'PREFLIGHT 8 FALHOU: varejo_profiles já tem a constraint varejo_profiles_tenant_id_id_key';
  end if;

  select string_agg(p.proname, ', ' order by p.proname)
    into v_existentes
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace
     and p.proname in ('marketplace_enqueue', 'marketplace_claim', 'marketplace_finish', 'marketplace_reprocess');
  if v_existentes is not null then
    raise exception 'PREFLIGHT 9 FALHOU: funções já existem: %', v_existentes;
  end if;

  if exists (select 1 from storage.buckets where id = 'email-attachments' and public) then
    raise exception 'PREFLIGHT 10 FALHOU: bucket email-attachments já existe e está PÚBLICO';
  end if;
  if exists (select 1 from storage.buckets where id = 'email-attachments') then
    raise notice 'PREFLIGHT 0077: bucket email-attachments já existe (privado); a 0077 não mexe nele';
  end if;

  raise notice 'PREFLIGHT 0077 OK: pode aplicar';
end;
$$;

-- migration 0077
-- 0077 · M56-G1 · Espelho NDP: logística e marketing
-- Origem: formato final depois das migrations da NDP 0002, 0010, 0012, 0016, 0026, 0028, 0035,
--         0036, 0037, 0039 e 0048, extraído de um banco descartável com pg_dump --schema-only.
-- Mapa: docs/m56/G1-MAPA-ESPELHO.md (3.4, 3.5, 3.8, 3.9). Decisões aplicadas: 4.3, 4.5, 4.7.
--   * Toda FK para tenants é on delete restrict (4.7).
--   * FKs compostas (tenant_id, x): pedido de venda, item, cliente, parcela, régua, regra,
--     entrega, conta e anúncio de marketplace, plano do clube, pessoa da equipe e e-mail
--     precisam ser da mesma empresa.
--   * entregas, marketplace_orders, cart_recovery_sends e review_requests apontam para
--     varejo_orders (0075). As colunas de entregas e entrega_eventos usadas pela 0075 em SQL
--     dinâmico (sale_cancel, manual_register_sale, corporate_place_order) ficam iguais.
--   * club_subscriptions.profile_id aponta para varejo_profiles (mapa, linha 0004). O próprio
--     assinante lê a assinatura pelo user_id da varejo_profiles.
--   * Policies de equipe usam varejo_tem_papel (0072). As da NDP 0035, 0036, 0037 e 0039 não
--     comparavam a empresa.
--   * Leitura pública (4.5): planos ativos do clube, avaliações aprovadas de item ativo e
--     publicações já publicadas. O filtro por domínio fica na vitrine.
--   * freight_tabelas e marketplace_*: RLS sem policy (só service_role), como na NDP 0026/0028.
--   * marketplace_channels é global (lista fixa de globais) e entra com a carga da NDP 0026.
--   * marketplace_webhooks: o único passa a incluir a empresa (como webhook_events, 0075).
--   * As 4 funções da fila de marketplace recebem p_tenant como 1º parâmetro.
--   * Bucket email-attachments: privado e sem policy, como na NDP 0010.
--   * Sem carga por empresa: planos do clube, réguas, regras de carrinho e marketing_config
--     vão para varejo_preparar_empresa (0078), com o nome da empresa no lugar de "Nuvem de Papel".
-- Acesso: anon só lê planos, avaliações e publicações. authenticated só lê o que a policy deixa.
--   Toda escrita e toda função: só service_role.
-- Depende de 0072, 0073, 0074 e 0075.

-- (begin do arquivo original: a transacao e a deste arquivo)

-- 1) Chave para FK composta na equipe -----------------------------------------------------
alter table public.varejo_profiles
  add constraint varejo_profiles_tenant_id_id_key unique (tenant_id, id);

-- 2) Entregas (NDP 0016) -----------------------------------------------------------------
create table public.entregas (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  order_id uuid not null,
  status text not null default 'aguardando'
    check (status in ('aguardando', 'separado', 'em_transito', 'entregue', 'falhou', 'devolvido')),
  transportadora text,
  rastreio text,
  prazo date,
  endereco jsonb not null default '{}'::jsonb,
  observacao text,
  enviado_em timestamptz,
  entregue_em timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint entregas_tenant_id_id_key unique (tenant_id, id),
  constraint entregas_tenant_id_order_id_key unique (tenant_id, order_id),
  constraint entregas_order_mesma_empresa_fkey foreign key (tenant_id, order_id)
    references public.varejo_orders (tenant_id, id) on delete cascade
);
create index idx_entregas_status on public.entregas (tenant_id, status, prazo);

create table public.entrega_eventos (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  entrega_id uuid not null,
  de_status text,
  para_status text not null,
  nota text,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  constraint entrega_eventos_entrega_mesma_empresa_fkey foreign key (tenant_id, entrega_id)
    references public.entregas (tenant_id, id) on delete cascade
);
create index idx_entrega_eventos_entrega on public.entrega_eventos (entrega_id, created_at);

-- 3) Tabela de frete (NDP 0028) ------------------------------------------------------------
create table public.freight_tabelas (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  origem_cep text not null check (origem_cep ~ '^[0-9]{8}$'),
  destino_regiao character(1) not null check (destino_regiao ~ '^[0-9]$'),
  servico text not null check (servico in ('pac', 'sedex')),
  peso_ate numeric(6,3) not null check (peso_ate > 0),
  valor numeric(12,2) not null check (valor >= 0),
  prazo_dias integer not null check (prazo_dias >= 0),
  fonte text not null default 'correios_publica',
  atualizado_em timestamptz not null default now(),
  constraint freight_tabelas_tenant_id_origem_cep_destino_regiao_servico_key
    unique (tenant_id, origem_cep, destino_regiao, servico, peso_ate)
);
create index idx_freight_cotacao on public.freight_tabelas (tenant_id, origem_cep, destino_regiao, peso_ate);

-- 4) E-mail (NDP 0010) ----------------------------------------------------------------------
create table public.email_messages (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  direction text not null check (direction in ('outbound', 'inbound')),
  status text not null default 'queued'
    check (status in ('queued', 'sent', 'delivered', 'opened', 'clicked', 'bounced',
                      'complained', 'received', 'failed', 'canceled')),
  source text not null default 'system' check (source in ('system', 'manual')),
  from_email text not null,
  from_name text,
  to_emails jsonb not null default '[]'::jsonb,
  cc_emails jsonb not null default '[]'::jsonb,
  reply_to jsonb not null default '[]'::jsonb,
  subject text not null default '',
  html text,
  text text,
  headers jsonb,
  resend_id text,
  external_message_id text,
  thread_id text,
  in_reply_to text,
  attachments jsonb not null default '[]'::jsonb,
  read_at timestamptz,
  error text,
  actor_user_id uuid,
  related_entity text,
  related_id uuid,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint email_messages_tenant_id_id_key unique (tenant_id, id)
);
create index idx_email_messages_tenant_dir_created on public.email_messages (tenant_id, direction, created_at desc);
create index idx_email_messages_nao_lidas on public.email_messages (tenant_id, created_at desc)
  where direction = 'inbound' and read_at is null;
create unique index uq_email_messages_dedupe_inbound on public.email_messages (tenant_id, external_message_id)
  where direction = 'inbound' and external_message_id is not null;
create unique index uq_email_messages_resend_id on public.email_messages (resend_id)
  where resend_id is not null;

-- 5) Clube (NDP 0012; os planos da NDP vão para a 0078) -----------------------------------
create table public.club_plans (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  code text not null check (code ~ '^[a-z0-9_-]{2,40}$'),
  name text not null check (char_length(name) between 2 and 80),
  description text not null default '',
  price_monthly numeric(10,2) not null check (price_monthly > 0),
  discount_pct numeric(5,2) not null default 0 check (discount_pct >= 0 and discount_pct <= 100),
  free_shipping boolean not null default true,
  gift text not null default '',
  mp_plan_id text,
  active boolean not null default true,
  sort integer not null default 0,
  created_at timestamptz not null default now(),
  constraint club_plans_tenant_id_id_key unique (tenant_id, id),
  constraint club_plans_tenant_id_code_key unique (tenant_id, code)
);
create index idx_club_plans_tenant_active on public.club_plans (tenant_id, active, sort);

create table public.club_subscriptions (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  profile_id uuid not null,
  plan_id uuid not null,
  status text not null default 'pendente' check (status in ('pendente', 'ativa', 'cancelada', 'pausada')),
  mp_preapproval_id text,
  current_period_start timestamptz,
  current_period_end timestamptz,
  cancel_at_period_end boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint club_subscriptions_profile_mesma_empresa_fkey foreign key (tenant_id, profile_id)
    references public.varejo_profiles (tenant_id, id) on delete cascade,
  constraint club_subscriptions_plan_mesma_empresa_fkey foreign key (tenant_id, plan_id)
    references public.club_plans (tenant_id, id) on delete restrict
);
create index idx_club_subscriptions_profile on public.club_subscriptions (profile_id, created_at desc);
create index idx_club_subscriptions_preapproval on public.club_subscriptions (mp_preapproval_id)
  where mp_preapproval_id is not null;
create unique index uq_club_subscriptions_ativa on public.club_subscriptions (tenant_id, profile_id)
  where status in ('pendente', 'ativa');

-- 6) Régua de cobrança (NDP 0035; as réguas da NDP vão para a 0078) -----------------------
create table public.cobranca_reguas (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  dias integer not null,
  canal text not null default 'email' check (canal in ('email', 'whatsapp', 'ambos')),
  ativo boolean not null default true,
  texto text not null,
  created_at timestamptz not null default now(),
  constraint cobranca_reguas_tenant_id_id_key unique (tenant_id, id),
  constraint cobranca_reguas_tenant_id_dias_key unique (tenant_id, dias)
);

create table public.cobranca_envios (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  installment_id uuid not null,
  regua_id uuid not null,
  canal text not null check (canal in ('email', 'whatsapp')),
  enviado_em timestamptz not null default now(),
  sucesso boolean not null,
  erro text,
  email_message_id uuid,
  constraint cobranca_envios_installment_id_regua_id_canal_key unique (installment_id, regua_id, canal),
  constraint cobranca_envios_parcela_mesma_empresa_fkey foreign key (tenant_id, installment_id)
    references public.financial_installments (tenant_id, id) on delete cascade,
  constraint cobranca_envios_regua_mesma_empresa_fkey foreign key (tenant_id, regua_id)
    references public.cobranca_reguas (tenant_id, id) on delete cascade,
  constraint cobranca_envios_email_mesma_empresa_fkey foreign key (tenant_id, email_message_id)
    references public.email_messages (tenant_id, id) on delete set null (email_message_id)
);
create index idx_cobranca_envios_inst on public.cobranca_envios (installment_id);

-- 7) Recuperação de carrinho (NDP 0036; as regras da NDP vão para a 0078) ------------------
create table public.cart_recovery_rules (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  dias integer not null,
  ativo boolean not null default true,
  texto text not null,
  created_at timestamptz not null default now(),
  constraint cart_recovery_rules_tenant_id_id_key unique (tenant_id, id),
  constraint cart_recovery_rules_tenant_id_dias_key unique (tenant_id, dias)
);

create table public.cart_recovery_sends (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  order_id uuid not null,
  rule_id uuid not null,
  enviado_em timestamptz not null default now(),
  sucesso boolean not null,
  erro text,
  email_message_id uuid,
  constraint cart_recovery_sends_order_id_rule_id_key unique (order_id, rule_id),
  constraint cart_recovery_sends_order_mesma_empresa_fkey foreign key (tenant_id, order_id)
    references public.varejo_orders (tenant_id, id) on delete cascade,
  constraint cart_recovery_sends_regra_mesma_empresa_fkey foreign key (tenant_id, rule_id)
    references public.cart_recovery_rules (tenant_id, id) on delete cascade,
  constraint cart_recovery_sends_email_mesma_empresa_fkey foreign key (tenant_id, email_message_id)
    references public.email_messages (tenant_id, id) on delete set null (email_message_id)
);
create index idx_cart_recovery_sends_order on public.cart_recovery_sends (order_id);

-- 8) Reativação e avaliações (NDP 0037/0048; a carga da marketing_config vai para a 0078) --
create table public.marketing_config (
  tenant_id uuid primary key references public.tenants(id) on delete restrict,
  google_review_link text not null default '',
  reativacao_dias integer not null default 90,
  reativacao_cooldown_dias integer not null default 60,
  avaliacao_atraso_dias integer not null default 3,
  atualizado_em timestamptz not null default now()
);

create table public.customer_reactivation (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  customer_id uuid not null,
  status text not null default 'na_base'
    check (status in ('na_base', 'em_campanha', 'respondeu', 'voltou', 'saiu', 'nao_incomodar')),
  ultimo_contato_em timestamptz,
  descadastro_token uuid not null default gen_random_uuid(),
  created_at timestamptz not null default now(),
  constraint customer_reactivation_tenant_id_customer_id_key unique (tenant_id, customer_id),
  constraint customer_reactivation_cliente_mesma_empresa_fkey foreign key (tenant_id, customer_id)
    references public.customers (tenant_id, id) on delete cascade
);
create index idx_customer_reactivation_status on public.customer_reactivation (tenant_id, status);

create table public.review_requests (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  order_id uuid not null,
  customer_id uuid,
  enviado_em timestamptz not null default now(),
  link_clicado_em timestamptz,
  nota integer check (nota >= 1 and nota <= 5),
  comentario text,
  reclamacao boolean not null default false,
  resolvida boolean not null default false,
  email_message_id uuid,
  constraint review_requests_tenant_id_order_id_key unique (tenant_id, order_id),
  constraint review_requests_order_mesma_empresa_fkey foreign key (tenant_id, order_id)
    references public.varejo_orders (tenant_id, id) on delete cascade,
  constraint review_requests_cliente_mesma_empresa_fkey foreign key (tenant_id, customer_id)
    references public.customers (tenant_id, id) on delete set null (customer_id),
  constraint review_requests_email_mesma_empresa_fkey foreign key (tenant_id, email_message_id)
    references public.email_messages (tenant_id, id) on delete set null (email_message_id)
);
create index idx_review_requests_reclamacao on public.review_requests (tenant_id, reclamacao, resolvida);

create table public.product_reviews (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  item_id uuid not null,
  customer_id uuid,
  nota smallint not null check (nota >= 1 and nota <= 5),
  comentario text,
  aprovado boolean not null default false,
  created_at timestamptz not null default now(),
  constraint product_reviews_item_mesma_empresa_fkey foreign key (tenant_id, item_id)
    references public.catalog_items (tenant_id, id) on delete cascade,
  constraint product_reviews_cliente_mesma_empresa_fkey foreign key (tenant_id, customer_id)
    references public.customers (tenant_id, id)
);
create index idx_product_reviews_item on public.product_reviews (item_id);
comment on table public.product_reviews is
  'Avaliações por produto (nota 1-5 + comentário). Separada de review_requests, que é por pedido.';
comment on column public.product_reviews.aprovado is
  'Moderação antes de aparecer na vitrine. false = ainda não revisado, não aparece.';

-- 9) Cartas de insight (NDP 0039) ----------------------------------------------------------
create table public.insight_cartas (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  tipo text not null default 'semanal' check (tipo in ('semanal', 'mensal')),
  periodo_inicio date not null,
  periodo_fim date not null,
  indicadores jsonb not null default '{}'::jsonb,
  texto jsonb not null default '{}'::jsonb,
  status text not null default 'completa' check (status in ('completa', 'incompleta', 'falhou')),
  reprovados jsonb,
  enviada_em timestamptz,
  created_at timestamptz not null default now()
);
create index insight_cartas_tenant_created_idx on public.insight_cartas (tenant_id, created_at desc);

-- 10) Publicações (NDP 0002) ----------------------------------------------------------------
create table public.publications (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  slug text not null,
  title text not null,
  category text not null,
  excerpt text,
  reading_minutes integer,
  published_at timestamptz not null default now(),
  constraint publications_tenant_id_slug_key unique (tenant_id, slug)
);

-- 11) Marketplace (NDP 0026) ----------------------------------------------------------------
create table public.marketplace_channels (
  id uuid primary key default gen_random_uuid(),
  slug text not null,
  name text not null,
  segmento text not null check (segmento in ('generalista', 'nicho')),
  api_docs text,
  ativo boolean not null default true,
  created_at timestamptz not null default now(),
  constraint marketplace_channels_slug_key unique (slug)
);
comment on table public.marketplace_channels is
  'Catálogo global (sem tenant) dos marketplaces suportados. Lista fixa de globais.';

create table public.marketplace_accounts (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  channel_id uuid not null references public.marketplace_channels(id),
  label text not null check (char_length(label) between 2 and 80),
  client_ref text,
  status text not null default 'desconectado' check (status in ('desconectado', 'conectado', 'erro')),
  auth_mode text not null default 'oauth2' check (auth_mode in ('oauth2', 'api_key')),
  access_token text,
  refresh_token text,
  token_expires_at timestamptz,
  last_ping_at timestamptz,
  last_error text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint marketplace_accounts_tenant_id_id_key unique (tenant_id, id),
  constraint marketplace_accounts_tenant_id_channel_id_label_key unique (tenant_id, channel_id, label)
);
create index marketplace_accounts_tenant_idx on public.marketplace_accounts (tenant_id);

create table public.marketplace_listings (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  account_id uuid not null,
  item_id uuid not null,
  external_id text,
  status text not null default 'pendente' check (status in ('pendente', 'publicado', 'erro', 'removido')),
  external_price numeric(12,2),
  last_sync_at timestamptz,
  last_error text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint marketplace_listings_tenant_id_id_key unique (tenant_id, id),
  constraint marketplace_listings_account_id_item_id_key unique (account_id, item_id),
  constraint marketplace_listings_conta_mesma_empresa_fkey foreign key (tenant_id, account_id)
    references public.marketplace_accounts (tenant_id, id) on delete cascade,
  constraint marketplace_listings_item_mesma_empresa_fkey foreign key (tenant_id, item_id)
    references public.catalog_items (tenant_id, id) on delete cascade
);
create unique index marketplace_listings_externo_unico on public.marketplace_listings (account_id, external_id)
  where external_id is not null;
create index marketplace_listings_item_idx on public.marketplace_listings (item_id);

create table public.marketplace_jobs (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  channel_id uuid not null references public.marketplace_channels(id),
  account_id uuid,
  listing_id uuid,
  tipo text not null
    check (tipo in ('ping', 'validar_item', 'publicar_item', 'atualizar_preco', 'atualizar_estoque',
                    'puxar_pedidos', 'refresh_token', 'processar_webhook')),
  payload jsonb not null default '{}'::jsonb,
  status text not null default 'pendente' check (status in ('pendente', 'processando', 'concluido', 'falhou')),
  attempts integer not null default 0 check (attempts >= 0),
  max_attempts integer not null default 5 check (max_attempts >= 1 and max_attempts <= 20),
  next_run_at timestamptz not null default now(),
  locked_at timestamptz,
  last_error text,
  result text,
  dedupe_key text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint marketplace_jobs_conta_mesma_empresa_fkey foreign key (tenant_id, account_id)
    references public.marketplace_accounts (tenant_id, id) on delete set null (account_id),
  constraint marketplace_jobs_anuncio_mesma_empresa_fkey foreign key (tenant_id, listing_id)
    references public.marketplace_listings (tenant_id, id) on delete set null (listing_id)
);
create unique index marketplace_jobs_dedupe_ativo on public.marketplace_jobs (tenant_id, dedupe_key)
  where dedupe_key is not null and status in ('pendente', 'processando');
create index marketplace_jobs_fila_idx on public.marketplace_jobs (tenant_id, status, next_run_at);

create table public.marketplace_orders (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  account_id uuid not null,
  channel_order_id text not null,
  status_externo text not null,
  status_local text not null default 'novo' check (status_local in ('novo', 'importado', 'ignorado')),
  order_id uuid,
  buyer_name text,
  total_amount numeric(12,2),
  raw jsonb not null default '{}'::jsonb,
  received_at timestamptz not null default now(),
  constraint marketplace_orders_account_id_channel_order_id_key unique (account_id, channel_order_id),
  constraint marketplace_orders_conta_mesma_empresa_fkey foreign key (tenant_id, account_id)
    references public.marketplace_accounts (tenant_id, id) on delete cascade,
  constraint marketplace_orders_order_mesma_empresa_fkey foreign key (tenant_id, order_id)
    references public.varejo_orders (tenant_id, id) on delete set null (order_id)
);
create index marketplace_orders_tenant_idx on public.marketplace_orders (tenant_id, received_at desc);

create table public.marketplace_webhooks (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete restrict,
  channel_id uuid not null references public.marketplace_channels(id),
  event_id text not null,
  topic text not null,
  payload jsonb not null default '{}'::jsonb,
  status text not null default 'recebido' check (status in ('recebido', 'processado', 'ignorado', 'erro')),
  received_at timestamptz not null default now(),
  processed_at timestamptz,
  constraint marketplace_webhooks_tenant_id_channel_id_event_id_key unique (tenant_id, channel_id, event_id)
);
create index marketplace_webhooks_tenant_idx on public.marketplace_webhooks (tenant_id, received_at desc);

-- 12) Carga global dos canais (NDP 0026, igual) -------------------------------------------
insert into public.marketplace_channels (slug, name, segmento, api_docs) values
  ('mercado-livre',   'Mercado Livre',                         'generalista', 'https://developers.mercadolivre.com.br'),
  ('amazon-brasil',   'Amazon Brasil (SP-API)',                'generalista', 'https://developer.sp-api.amazon.com'),
  ('shopee',          'Shopee',                                'generalista', 'https://open.shopee.com'),
  ('magalu',          'Magazine Luiza',                        'generalista', 'https://developer.magazineluiza.com.br'),
  ('aliexpress',      'AliExpress (sellers locais)',           'generalista', 'https://open.aliexpress.com'),
  ('via-marketplace', 'Via Marketplace (Casas Bahia e Ponto)', 'generalista', null),
  ('shein',           'Shein (sellers locais)',                'generalista', null),
  ('madeiramadeira',  'MadeiraMadeira',                        'nicho',       null),
  ('netshoes',        'Netshoes',                              'nicho',       null),
  ('dafiti',          'Dafiti',                                'nicho',       null)
on conflict (slug) do nothing;

-- 13) Fila de marketplace (NDP 0026, com p_tenant) ------------------------------------------
-- Enfileira um job. Com dedupe, um job ativo com a mesma chave na mesma empresa é devolvido.
-- Conta e anúncio de outra empresa são barrados pelas FKs compostas.
create function public.marketplace_enqueue(
  p_tenant uuid,
  p_channel uuid,
  p_account uuid default null,
  p_listing uuid default null,
  p_tipo text default 'ping',
  p_payload jsonb default '{}'::jsonb,
  p_dedupe text default null,
  p_max_attempts integer default 5
) returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
begin
  if p_tenant is null then
    raise exception 'EMPRESA_OBRIGATORIA';
  end if;

  if p_dedupe is not null then
    select id into v_id
      from public.marketplace_jobs
     where tenant_id = p_tenant
       and dedupe_key = p_dedupe
       and status in ('pendente', 'processando');
    if v_id is not null then
      return v_id;
    end if;
  end if;

  insert into public.marketplace_jobs
    (tenant_id, channel_id, account_id, listing_id, tipo, payload, dedupe_key, max_attempts)
  values
    (p_tenant, p_channel, p_account, p_listing, p_tipo,
     coalesce(p_payload, '{}'::jsonb), p_dedupe,
     greatest(1, least(p_max_attempts, 20)))
  returning id into v_id;

  return v_id;
end $$;

-- Pega até p_limit jobs vencidos da empresa e marca como 'processando'.
create function public.marketplace_claim(p_tenant uuid, p_limit integer default 10)
returns setof public.marketplace_jobs
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_tenant is null then
    raise exception 'EMPRESA_OBRIGATORIA';
  end if;

  return query
  with alvo as (
    select j.id
      from public.marketplace_jobs j
     where j.tenant_id = p_tenant
       and j.status = 'pendente'
       and j.next_run_at <= now()
     order by j.next_run_at, j.created_at
     limit greatest(1, least(coalesce(p_limit, 10), 50))
       for update skip locked
  )
  update public.marketplace_jobs j
     set status = 'processando',
         attempts = j.attempts + 1,
         locked_at = now(),
         updated_at = now()
    from alvo
   where j.id = alvo.id
  returning j.*;
end $$;

-- Fecha o job em processamento: ok = concluído; erro = nova tentativa com espera 2^n s
-- (máx. 300 s) ou 'falhou' quando acabam as tentativas. Job de outra empresa: nada acontece.
create function public.marketplace_finish(p_tenant uuid, p_job uuid, p_ok boolean, p_msg text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v record;
begin
  if p_tenant is null then
    raise exception 'EMPRESA_OBRIGATORIA';
  end if;

  select * into v from public.marketplace_jobs where id = p_job and tenant_id = p_tenant;
  if not found then
    return;
  end if;
  if v.status <> 'processando' then
    return;
  end if;

  if p_ok then
    update public.marketplace_jobs
       set status = 'concluido',
           result = left(coalesce(p_msg, 'ok'), 500),
           last_error = null,
           locked_at = null,
           updated_at = now()
     where id = p_job and tenant_id = p_tenant;
    return;
  end if;

  if v.attempts >= v.max_attempts then
    update public.marketplace_jobs
       set status = 'falhou',
           last_error = left(coalesce(p_msg, 'erro desconhecido'), 500),
           locked_at = null,
           updated_at = now()
     where id = p_job and tenant_id = p_tenant;
  else
    update public.marketplace_jobs
       set status = 'pendente',
           last_error = left(coalesce(p_msg, 'erro desconhecido'), 500),
           locked_at = null,
           next_run_at = now() + (least(power(2, v.attempts), 300) * interval '1 second'),
           updated_at = now()
     where id = p_job and tenant_id = p_tenant;
  end if;
end $$;

-- Volta para a fila um job que falhou, zerando as tentativas. true = voltou.
create function public.marketplace_reprocess(p_tenant uuid, p_job uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_tenant is null then
    raise exception 'EMPRESA_OBRIGATORIA';
  end if;

  update public.marketplace_jobs
     set status = 'pendente',
         attempts = 0,
         next_run_at = now(),
         locked_at = null,
         updated_at = now()
   where id = p_job
     and tenant_id = p_tenant
     and status = 'falhou';
  return found;
end $$;

-- 14) RLS -------------------------------------------------------------------------------
alter table public.entregas enable row level security;
alter table public.entrega_eventos enable row level security;
alter table public.freight_tabelas enable row level security;
alter table public.email_messages enable row level security;
alter table public.club_plans enable row level security;
alter table public.club_subscriptions enable row level security;
alter table public.cobranca_reguas enable row level security;
alter table public.cobranca_envios enable row level security;
alter table public.cart_recovery_rules enable row level security;
alter table public.cart_recovery_sends enable row level security;
alter table public.marketing_config enable row level security;
alter table public.customer_reactivation enable row level security;
alter table public.review_requests enable row level security;
alter table public.product_reviews enable row level security;
alter table public.insight_cartas enable row level security;
alter table public.publications enable row level security;
alter table public.marketplace_channels enable row level security;
alter table public.marketplace_accounts enable row level security;
alter table public.marketplace_listings enable row level security;
alter table public.marketplace_jobs enable row level security;
alter table public.marketplace_orders enable row level security;
alter table public.marketplace_webhooks enable row level security;

-- Operação (NDP 0016 já comparava a empresa)
create policy entregas_operacao_le on public.entregas
  for select to authenticated
  using (public.varejo_tem_papel(entregas.tenant_id, array['master', 'gerente', 'operador']));

create policy entrega_eventos_operacao_le on public.entrega_eventos
  for select to authenticated
  using (public.varejo_tem_papel(entrega_eventos.tenant_id, array['master', 'gerente', 'operador']));

-- Gestão (NDP 0010 e 0012 já comparavam; 0035, 0036, 0037 e 0039 não comparavam)
create policy email_messages_gestao_le on public.email_messages
  for select to authenticated
  using (public.varejo_tem_papel(email_messages.tenant_id, array['master', 'gerente']));

create policy cobranca_reguas_gestao_le on public.cobranca_reguas
  for select to authenticated
  using (public.varejo_tem_papel(cobranca_reguas.tenant_id, array['master', 'gerente']));

create policy cobranca_envios_gestao_le on public.cobranca_envios
  for select to authenticated
  using (public.varejo_tem_papel(cobranca_envios.tenant_id, array['master', 'gerente']));

create policy cart_recovery_rules_gestao_le on public.cart_recovery_rules
  for select to authenticated
  using (public.varejo_tem_papel(cart_recovery_rules.tenant_id, array['master', 'gerente']));

create policy cart_recovery_sends_gestao_le on public.cart_recovery_sends
  for select to authenticated
  using (public.varejo_tem_papel(cart_recovery_sends.tenant_id, array['master', 'gerente']));

create policy marketing_config_gestao_le on public.marketing_config
  for select to authenticated
  using (public.varejo_tem_papel(marketing_config.tenant_id, array['master', 'gerente']));

create policy customer_reactivation_gestao_le on public.customer_reactivation
  for select to authenticated
  using (public.varejo_tem_papel(customer_reactivation.tenant_id, array['master', 'gerente']));

create policy review_requests_gestao_le on public.review_requests
  for select to authenticated
  using (public.varejo_tem_papel(review_requests.tenant_id, array['master', 'gerente']));

create policy insight_cartas_gestao_le on public.insight_cartas
  for select to authenticated
  using (public.varejo_tem_papel(insight_cartas.tenant_id, array['master', 'gerente']));

-- Assinatura do clube: o próprio assinante ou a gestão da empresa
create policy club_subscriptions_assinante_le on public.club_subscriptions
  for select to authenticated
  using (exists (
    select 1 from public.varejo_profiles p
     where p.id = club_subscriptions.profile_id
       and p.tenant_id = club_subscriptions.tenant_id
       and p.user_id = (select auth.uid())
  ));

create policy club_subscriptions_gestao_le on public.club_subscriptions
  for select to authenticated
  using (public.varejo_tem_papel(club_subscriptions.tenant_id, array['master', 'gerente']));

-- Vitrine (4.5). A NDP lia todos os planos (using true); aqui, só os ativos.
create policy club_plans_vitrine_le on public.club_plans
  for select to anon, authenticated
  using (active);

create policy club_plans_gestao_le on public.club_plans
  for select to authenticated
  using (public.varejo_tem_papel(club_plans.tenant_id, array['master', 'gerente']));

create policy product_reviews_vitrine_le on public.product_reviews
  for select to anon, authenticated
  using (
    aprovado
    and exists (
      select 1 from public.catalog_items ci
       where ci.id = product_reviews.item_id
         and ci.tenant_id = product_reviews.tenant_id
         and ci.active
    )
  );

create policy publications_vitrine_le on public.publications
  for select to anon, authenticated
  using (published_at <= now());

-- freight_tabelas e marketplace_*: RLS sem policy (só service_role).

-- 15) Privilégios -----------------------------------------------------------------------
revoke all on
  public.entregas, public.entrega_eventos, public.freight_tabelas, public.email_messages,
  public.club_plans, public.club_subscriptions, public.cobranca_reguas, public.cobranca_envios,
  public.cart_recovery_rules, public.cart_recovery_sends, public.marketing_config,
  public.customer_reactivation, public.review_requests, public.product_reviews,
  public.insight_cartas, public.publications, public.marketplace_channels,
  public.marketplace_accounts, public.marketplace_listings, public.marketplace_jobs,
  public.marketplace_orders, public.marketplace_webhooks
  from anon, authenticated;

grant select on public.club_plans, public.product_reviews, public.publications
  to anon, authenticated;

grant select on
  public.entregas, public.entrega_eventos, public.email_messages, public.club_subscriptions,
  public.cobranca_reguas, public.cobranca_envios, public.cart_recovery_rules,
  public.cart_recovery_sends, public.marketing_config, public.customer_reactivation,
  public.review_requests, public.insight_cartas
  to authenticated;

grant all on
  public.entregas, public.entrega_eventos, public.freight_tabelas, public.email_messages,
  public.club_plans, public.club_subscriptions, public.cobranca_reguas, public.cobranca_envios,
  public.cart_recovery_rules, public.cart_recovery_sends, public.marketing_config,
  public.customer_reactivation, public.review_requests, public.product_reviews,
  public.insight_cartas, public.publications, public.marketplace_channels,
  public.marketplace_accounts, public.marketplace_listings, public.marketplace_jobs,
  public.marketplace_orders, public.marketplace_webhooks
  to service_role;

revoke execute on function public.marketplace_enqueue(uuid, uuid, uuid, uuid, text, jsonb, text, integer)
  from public, anon, authenticated;
revoke execute on function public.marketplace_claim(uuid, integer) from public, anon, authenticated;
revoke execute on function public.marketplace_finish(uuid, uuid, boolean, text) from public, anon, authenticated;
revoke execute on function public.marketplace_reprocess(uuid, uuid) from public, anon, authenticated;

grant execute on function public.marketplace_enqueue(uuid, uuid, uuid, uuid, text, jsonb, text, integer)
  to service_role;
grant execute on function public.marketplace_claim(uuid, integer) to service_role;
grant execute on function public.marketplace_finish(uuid, uuid, boolean, text) to service_role;
grant execute on function public.marketplace_reprocess(uuid, uuid) to service_role;

-- 16) Bucket de anexos de e-mail (NDP 0010, igual) ----------------------------------------
-- Privado e sem policy: só service_role (upload no webhook, download por URL assinada).
insert into storage.buckets (id, name, public)
values ('email-attachments', 'email-attachments', false)
on conflict (id) do nothing;

-- (commit do arquivo original: a transacao e a deste arquivo)

-- verificacao 0077
insert into g1_verificacao (migration, checagem, ok)
select '0077', v.checagem, v.ok from (
-- VERIFICAÇÃO PÓS-APLICAÇÃO 0077 · M56-G1 · Espelho NDP: logística e marketing
-- Somente leitura. Cada linha deve sair com ok = true.

with esperadas(nome) as (
  values ('entregas'), ('entrega_eventos'), ('freight_tabelas'), ('email_messages'), ('club_plans'),
         ('club_subscriptions'), ('cobranca_reguas'), ('cobranca_envios'), ('cart_recovery_rules'),
         ('cart_recovery_sends'), ('marketing_config'), ('customer_reactivation'), ('review_requests'),
         ('product_reviews'), ('insight_cartas'), ('publications'), ('marketplace_channels'),
         ('marketplace_accounts'), ('marketplace_listings'), ('marketplace_jobs'), ('marketplace_orders'),
         ('marketplace_webhooks')
)
select 'tabela ' || e.nome || ' existe com RLS' as checagem,
       coalesce(c.relrowsecurity, false) as ok
  from esperadas e
  left join pg_class c
    on c.relname = e.nome
   and c.relnamespace = 'public'::regnamespace
   and c.relkind = 'r'

union all
select '21 tabelas por empresa: FK para tenants com on delete restrict',
       count(*) = 21
  from pg_constraint k
  join pg_class c on c.oid = k.conrelid
 where c.relnamespace = 'public'::regnamespace
   and c.relname in ('entregas', 'entrega_eventos', 'freight_tabelas', 'email_messages', 'club_plans',
                    'club_subscriptions', 'cobranca_reguas', 'cobranca_envios', 'cart_recovery_rules',
                    'cart_recovery_sends', 'marketing_config', 'customer_reactivation', 'review_requests',
                    'product_reviews', 'insight_cartas', 'publications', 'marketplace_accounts',
                    'marketplace_listings', 'marketplace_jobs', 'marketplace_orders', 'marketplace_webhooks')
   and k.contype = 'f'
   and k.confrelid = 'public.tenants'::regclass
   and k.confdeltype = 'r'

union all
select 'marketplace_channels global, sem tenant_id',
       not exists (select 1 from information_schema.columns
                    where table_schema = 'public' and table_name = 'marketplace_channels' and column_name = 'tenant_id')

union all
select '22 FKs compostas (pai da mesma empresa)',
       count(*) = 22
  from pg_constraint k
 where k.contype = 'f'
   and k.connamespace = 'public'::regnamespace
   and k.conname like '%mesma_empresa_fkey'
   and k.conrelid::regclass::text in ('entregas', 'entrega_eventos', 'club_subscriptions', 'cobranca_envios',
                                      'cart_recovery_sends', 'customer_reactivation', 'review_requests',
                                      'product_reviews', 'marketplace_listings', 'marketplace_jobs',
                                      'marketplace_orders')
   and array_length(k.conkey, 1) = 2

union all
select 'entregas aponta para varejo_orders (0075)',
       exists (select 1 from pg_constraint
                where conname = 'entregas_order_mesma_empresa_fkey'
                  and confrelid = 'public.varejo_orders'::regclass)

union all
select 'club_subscriptions aponta para varejo_profiles (mapa 0004)',
       exists (select 1 from pg_constraint
                where conname = 'club_subscriptions_profile_mesma_empresa_fkey'
                  and confrelid = 'public.varejo_profiles'::regclass)

union all
select '8 uniques (tenant_id, id) para as FKs compostas, inclusive varejo_profiles',
       count(*) = 8
  from pg_constraint
 where contype = 'u'
   and connamespace = 'public'::regnamespace
   and conname in ('varejo_profiles_tenant_id_id_key', 'entregas_tenant_id_id_key', 'email_messages_tenant_id_id_key',
                   'club_plans_tenant_id_id_key', 'cobranca_reguas_tenant_id_id_key',
                   'cart_recovery_rules_tenant_id_id_key', 'marketplace_accounts_tenant_id_id_key',
                   'marketplace_listings_tenant_id_id_key')

union all
select 'webhook de marketplace unico por empresa (tenant, canal, evento)',
       exists (select 1 from pg_constraint
                where conname = 'marketplace_webhooks_tenant_id_channel_id_event_id_key' and contype = 'u')

union all
select '17 policies de leitura, nenhuma com profiles fora de varejo_tem_papel',
       count(*) = 17
   and count(*) filter (where qual ilike '%profiles%' and qual not ilike '%varejo_tem_papel%'
                          and policyname <> 'club_subscriptions_assinante_le') = 0
  from pg_policies
 where schemaname = 'public'
   and tablename in ('entregas', 'entrega_eventos', 'email_messages', 'club_plans', 'club_subscriptions',
                    'cobranca_reguas', 'cobranca_envios', 'cart_recovery_rules', 'cart_recovery_sends',
                    'marketing_config', 'customer_reactivation', 'review_requests', 'product_reviews',
                    'insight_cartas', 'publications')
   and cmd = 'SELECT'

union all
select 'freight_tabelas e marketplace_* sem policy (so service_role)',
       not exists (select 1 from pg_policies
                    where schemaname = 'public'
                      and (tablename = 'freight_tabelas' or tablename like 'marketplace\_%'))

union all
select 'anon le so club_plans, product_reviews e publications',
       has_table_privilege('anon', 'public.club_plans', 'SELECT')
   and has_table_privilege('anon', 'public.product_reviews', 'SELECT')
   and has_table_privilege('anon', 'public.publications', 'SELECT')
   and not bool_or(has_table_privilege('anon', ('public.' || t)::regclass, 'SELECT'))
  from unnest(array['entregas', 'entrega_eventos', 'freight_tabelas', 'email_messages', 'club_subscriptions',
                    'cobranca_reguas', 'cobranca_envios', 'cart_recovery_rules', 'cart_recovery_sends',
                    'marketing_config', 'customer_reactivation', 'review_requests', 'insight_cartas',
                    'marketplace_channels', 'marketplace_accounts', 'marketplace_listings', 'marketplace_jobs',
                    'marketplace_orders', 'marketplace_webhooks']) t

union all
select 'policies publicas: plano so ativo, avaliacao so aprovada, publicacao so publicada',
       exists (select 1 from pg_policies where policyname = 'club_plans_vitrine_le' and qual = 'active')
   and exists (select 1 from pg_policies where policyname = 'product_reviews_vitrine_le' and qual ilike '%aprovado%')
   and exists (select 1 from pg_policies where policyname = 'publications_vitrine_le' and qual ilike '%published_at <= now()%')

union all
select 'authenticated so le; nada em frete e marketplace',
       not bool_or(has_table_privilege('authenticated', ('public.' || t)::regclass, 'INSERT, UPDATE, DELETE, TRUNCATE'))
   and not has_table_privilege('authenticated', 'public.freight_tabelas', 'SELECT')
   and not has_table_privilege('authenticated', 'public.marketplace_jobs', 'SELECT')
   and not has_table_privilege('authenticated', 'public.marketplace_accounts', 'SELECT')
  from unnest(array['entregas', 'entrega_eventos', 'freight_tabelas', 'email_messages', 'club_plans',
                    'club_subscriptions', 'cobranca_reguas', 'cobranca_envios', 'cart_recovery_rules',
                    'cart_recovery_sends', 'marketing_config', 'customer_reactivation', 'review_requests',
                    'product_reviews', 'insight_cartas', 'publications', 'marketplace_channels',
                    'marketplace_accounts', 'marketplace_listings', 'marketplace_jobs', 'marketplace_orders',
                    'marketplace_webhooks']) t

union all
select '4 funcoes de fila com search_path vazio e security definer',
       count(*) = 4
  from pg_proc p
 where p.pronamespace = 'public'::regnamespace
   and p.proname in ('marketplace_enqueue', 'marketplace_claim', 'marketplace_finish', 'marketplace_reprocess')
   and p.proconfig @> array['search_path=""']
   and p.prosecdef

union all
select 'nenhuma funcao da fila executavel por anon ou authenticated',
       not bool_or(has_function_privilege('anon', p.oid, 'EXECUTE')
                or has_function_privilege('authenticated', p.oid, 'EXECUTE'))
  from pg_proc p
 where p.pronamespace = 'public'::regnamespace
   and p.proname in ('marketplace_enqueue', 'marketplace_claim', 'marketplace_finish', 'marketplace_reprocess')

union all
select '4 funcoes da fila recebem p_tenant como 1o parametro',
       count(*) = 4
  from pg_proc p
 where p.pronamespace = 'public'::regnamespace
   and p.proname in ('marketplace_enqueue', 'marketplace_claim', 'marketplace_finish', 'marketplace_reprocess')
   and p.proargnames[1] = 'p_tenant'

union all
select 'nenhuma funcao da 0077 com a empresa fixa 0001 ou dado da NDP',
       not exists (
         select 1 from pg_proc p
          where p.pronamespace = 'public'::regnamespace
            and p.proname in ('marketplace_enqueue', 'marketplace_claim', 'marketplace_finish', 'marketplace_reprocess')
            and (p.prosrc like '%00000000-0000-0000-0000-000000000001%' or p.prosrc ilike '%nuvemdepapel%'))

union all
select 'marketplace_channels com os 10 canais da NDP 0026',
       (select count(*) from public.marketplace_channels) = 10

union all
select 'bucket email-attachments privado',
       exists (select 1 from storage.buckets where id = 'email-attachments' and not public)

union all
select 'tabelas por empresa vazias apos aplicar (carga por empresa fica na 0078)',
       not exists (select 1 from public.club_plans)
   and not exists (select 1 from public.cobranca_reguas)
   and not exists (select 1 from public.cart_recovery_rules)
   and not exists (select 1 from public.marketing_config)
   and not exists (select 1 from public.entregas)
   and not exists (select 1 from public.marketplace_accounts)
) v;

do $$
declare v_falhas text;
begin
  select string_agg(checagem, ' | ') into v_falhas from g1_verificacao where migration = '0077' and ok is not true;
  if v_falhas is not null then
    raise exception 'VERIFICACAO 0077 FALHOU (nada foi gravado): %', v_falhas;
  end if;
end;
$$;

-- ======================================================================================
-- 0078
-- ======================================================================================

-- preflight 0078
-- PREFLIGHT 0078 · M56-G1 · Espelho NDP: preparar empresa
-- Somente leitura. Rodar antes de aplicar 0078 (estado 0072 a 0077 aplicadas).
-- Sem exceção = pronto para aplicar.

do $$
begin
  if to_regclass('public.customers') is null
     or not exists (select 1 from pg_attribute
                     where attrelid = 'public.customers'::regclass and attname = 'balcao' and not attisdropped) then
    raise exception 'PREFLIGHT 1 FALHOU: customers.balcao da 0072 ausente (aplicar 0072 antes)';
  end if;
  if not exists (select 1 from pg_constraint where conname = 'stock_locations_tenant_id_code_key' and contype = 'u') then
    raise exception 'PREFLIGHT 2 FALHOU: stock_locations sem unique (tenant_id, code) da 0073';
  end if;
  if to_regprocedure('public.seed_chart_of_accounts(uuid)') is null
     or to_regprocedure('public.seed_cost_centers(uuid)') is null then
    raise exception 'PREFLIGHT 3 FALHOU: seed_chart_of_accounts / seed_cost_centers da 0074 ausentes';
  end if;
  if (select count(*) from public.account_catalog) = 0 then
    raise exception 'PREFLIGHT 4 FALHOU: account_catalog vazio (a 0074 carrega 60 contas)';
  end if;
  if not exists (select 1 from pg_constraint where conname = 'club_plans_tenant_id_code_key' and contype = 'u')
     or not exists (select 1 from pg_constraint where conname = 'cobranca_reguas_tenant_id_dias_key' and contype = 'u')
     or not exists (select 1 from pg_constraint where conname = 'cart_recovery_rules_tenant_id_dias_key' and contype = 'u')
     or to_regclass('public.marketing_config') is null then
    raise exception 'PREFLIGHT 5 FALHOU: clube, régua, carrinho ou marketing_config da 0077 ausentes (aplicar 0077 antes)';
  end if;
  if to_regprocedure('public.varejo_preparar_empresa(uuid)') is not null then
    raise exception 'PREFLIGHT 6 FALHOU: varejo_preparar_empresa(uuid) já existe';
  end if;
  raise notice 'PREFLIGHT 0078 OK: pode aplicar';
end;
$$;

-- migration 0078
-- 0078 · M56-G1 · Espelho NDP: preparar empresa (cargas iniciais por empresa)
-- Origem: as cargas que a NDP fazia para todas as empresas ou para a empresa fixa …0001:
--         0021 (laço seed_chart_of_accounts / seed_cost_centers), 0012 (3 planos do clube),
--         0035 (5 passos da régua de cobrança), 0036 (3 passos do carrinho),
--         0037 (marketing_config) e 0044 (locais cd, deposito, loja).
-- Mapa: docs/m56/G1-MAPA-ESPELHO.md, seção 3.9. Decisões aplicadas: 4.4, 4.6, 4.8.
--   * Uma função só, varejo_preparar_empresa(p_tenant), que roda de novo sem duplicar
--     nada (on conflict do nothing nas uniques por empresa).
--   * Nenhuma linha é criada nesta migration: quem chama a função é o Joaquim, por empresa.
--   * Textos da régua e do carrinho: "Nuvem de Papel" sai e entra tenants.nome.
--   * Grupos e setores NÃO são criados (4.6): cadastro pela tela na G4.
--   * Planos do clube: os 3 níveis da NDP (preço, desconto, frete grátis e ordem iguais),
--     com nome e texto neutros (os da NDP falam de papelaria) e INATIVOS: a vitrine só
--     mostra plano ativo (0077), então a dona revisa e ativa na G4.
--   * Cliente balcão (4.8): criado aqui, com o mesmo marcador da 0075
--     ('balcao@cliente.invalid'), para a venda manual funcionar antes da 1ª venda no PDV.
-- Acesso: só service_role executa.
-- Depende de 0072 a 0077.

-- (begin do arquivo original: a transacao e a deste arquivo)

create function public.varejo_preparar_empresa(p_tenant uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_nome     text;
  v_contas   integer;
  v_centros  integer;
  v_locais   integer;
  v_planos   integer;
  v_reguas   integer;
  v_carrinho integer;
  v_mkt      integer;
  v_balcao   integer;
begin
  if p_tenant is null then
    raise exception 'EMPRESA_OBRIGATORIA';
  end if;

  -- trava a empresa: duas chamadas ao mesmo tempo esperam uma pela outra
  select btrim(t.nome) into v_nome
    from public.tenants t
   where t.id = p_tenant
     for update;
  if not found then
    raise exception 'EMPRESA_INEXISTENTE';
  end if;
  if coalesce(v_nome, '') = '' then
    raise exception 'EMPRESA_SEM_NOME';
  end if;

  -- 1) plano de contas e centros de custo (NDP 0021; funções da 0074)
  v_contas  := public.seed_chart_of_accounts(p_tenant);
  v_centros := public.seed_cost_centers(p_tenant);

  -- 2) locais de estoque (NDP 0044)
  insert into public.stock_locations (tenant_id, code, name, tipo, priority)
  values (p_tenant, 'cd', 'Centro de Distribuição', 'cd', 1),
         (p_tenant, 'deposito', 'Depósito', 'deposito', 2),
         (p_tenant, 'loja', 'Loja', 'loja', 3)
  on conflict (tenant_id, code) do nothing;
  get diagnostics v_locais = row_count;

  -- 3) planos do clube (NDP 0012): mesmos números, texto neutro, inativos
  insert into public.club_plans
    (tenant_id, code, name, description, price_monthly, discount_pct, free_shipping, gift, active, sort)
  values
    (p_tenant, 'essencial', 'Clube Essencial',
     'Entrada no clube: desconto em todas as compras e frete grátis.', 19.90, 5.00, true, '', false, 1),
    (p_tenant, 'plus', 'Clube Plus',
     'Desconto maior em todas as compras e frete grátis.', 34.90, 8.00, true, '', false, 2),
    (p_tenant, 'completo', 'Clube Completo',
     'O plano completo: maior desconto e frete grátis.', 59.90, 12.00, true, '', false, 3)
  on conflict (tenant_id, code) do nothing;
  get diagnostics v_planos = row_count;

  -- 4) régua de cobrança (NDP 0035), com o nome da empresa
  insert into public.cobranca_reguas (tenant_id, dias, canal, texto)
  select p_tenant, v.dias, 'email', replace(v.texto, '{loja}', v_nome)
    from (values
      (-3, 'Olá {nome}! Tudo bem? Aqui é a {loja}. Passando para avisar que o pagamento {descricao}, no valor de {valor}, vence em {vencimento}. Se já programou o pagamento, pode desconsiderar esta mensagem. Qualquer dúvida, é só responder este e-mail.'),
      (0,  'Olá {nome}! A {loja} lembra que o pagamento {descricao}, no valor de {valor}, vence hoje ({vencimento}). Se já pagou, muito obrigado! Se preferir combinar outra data, é só responder este e-mail.'),
      (3,  'Olá {nome}! O pagamento {descricao}, no valor de {valor}, venceu em {vencimento} e ainda não foi localizado. Se já pagou, pode desconsiderar esta mensagem. Se precisar combinar, é só responder - estamos à disposição.'),
      (7,  'Olá {nome}! Retomando o assunto: o pagamento {descricao}, no valor de {valor}, com vencimento em {vencimento}, ainda está em aberto. Se houver algum imprevisto, podemos combinar. Basta responder este e-mail.'),
      (15, 'Olá {nome}! Sobre o pagamento {descricao}, no valor de {valor}, com vencimento em {vencimento}: gostaríamos de saber se podemos ajudar com alguma questão. Se preferir negociar as condições, é só responder este e-mail.')
    ) v(dias, texto)
  on conflict (tenant_id, dias) do nothing;
  get diagnostics v_reguas = row_count;

  -- 5) recuperação de carrinho (NDP 0036), com o nome da empresa
  insert into public.cart_recovery_rules (tenant_id, dias, texto)
  select p_tenant, v.dias, replace(v.texto, '{loja}', v_nome)
    from (values
      (1, 'Oi {nome}! Tudo bem? Aqui é a {loja}. Notei que o pedido {codigo} ainda está aguardando pagamento. Ficou alguma dúvida? Se quiser finalizar, o link de pagamento é este: {link}'),
      (3, 'Oi {nome}, tudo bem? O pedido {codigo}, no valor de {valor}, ainda está reservado pra você. Consegue finalizar? Se esbarrou em algum problema no pagamento, é só responder este e-mail que a gente ajuda.'),
      (7, 'Oi {nome}! Passando só pra avisar que a reserva do pedido {codigo} está prestes a expirar. Se ainda quiser, finalize por aqui: {link}. Se mudou de ideia, sem problema — é só nos avisar.')
    ) v(dias, texto)
  on conflict (tenant_id, dias) do nothing;
  get diagnostics v_carrinho = row_count;

  -- 6) configuração de marketing (NDP 0037)
  insert into public.marketing_config (tenant_id)
  values (p_tenant)
  on conflict (tenant_id) do nothing;
  get diagnostics v_mkt = row_count;

  -- 7) cliente balcão (4.8), mesmo marcador da 0075
  insert into public.customers (tenant_id, name, email, balcao)
  select p_tenant, 'Cliente Balcão', 'balcao@cliente.invalid', true
   where not exists (select 1 from public.customers c where c.tenant_id = p_tenant and c.balcao)
  on conflict do nothing;
  get diagnostics v_balcao = row_count;

  return jsonb_build_object(
    'tenant_id', p_tenant,
    'empresa', v_nome,
    'contas', v_contas,
    'centros_de_custo', v_centros,
    'locais_de_estoque', v_locais,
    'planos_do_clube', v_planos,
    'regua_de_cobranca', v_reguas,
    'regras_de_carrinho', v_carrinho,
    'marketing_config', v_mkt,
    'cliente_balcao', v_balcao
  );
end;
$$;

comment on function public.varejo_preparar_empresa(uuid) is
  'Cargas iniciais de uma empresa (plano de contas, centros, locais, clube inativo, réguas, carrinho, marketing, balcão). Roda de novo sem duplicar; devolve quantas linhas criou.';

revoke execute on function public.varejo_preparar_empresa(uuid) from public, anon, authenticated;
grant execute on function public.varejo_preparar_empresa(uuid) to service_role;

-- (commit do arquivo original: a transacao e a deste arquivo)

-- verificacao 0078
insert into g1_verificacao (migration, checagem, ok)
select '0078', v.checagem, v.ok from (
-- VERIFICAÇÃO PÓS-APLICAÇÃO 0078 · M56-G1 · Espelho NDP: preparar empresa
-- Somente leitura. Cada linha deve sair com ok = true.

with f as (
  select p.*
    from pg_proc p
   where p.oid = to_regprocedure('public.varejo_preparar_empresa(uuid)')
)
select 'varejo_preparar_empresa(uuid) existe e devolve jsonb' as checagem,
       exists (select 1 from f where prorettype = 'jsonb'::regtype) as ok

union all
select 'security definer e search_path vazio',
       exists (select 1 from f where prosecdef and proconfig @> array['search_path=""'])

union all
select 'anon e authenticated não executam; service_role executa',
       not has_function_privilege('anon', 'public.varejo_preparar_empresa(uuid)', 'execute')
       and not has_function_privilege('authenticated', 'public.varejo_preparar_empresa(uuid)', 'execute')
       and has_function_privilege('service_role', 'public.varejo_preparar_empresa(uuid)', 'execute')

union all
select 'PUBLIC não executa',
       not exists (select 1 from f, aclexplode(coalesce(f.proacl, acldefault('f', f.proowner))) a
                    where a.grantee = 0 and a.privilege_type = 'EXECUTE')

union all
select 'sem texto nem empresa fixa da NDP no corpo',
       exists (select 1 from f
                where prosrc not ilike '%nuvem%'
                  and prosrc not ilike '%papel%'
                  and prosrc not like '%00000000-0000-0000-0000-000000000001%'
                  and prosrc not like '%eeeeeeee-%')

union all
select 'não cria grupos nem setores (4.6)',
       exists (select 1 from f where prosrc not ilike '%catalog_grupos%' and prosrc not ilike '%catalog_setores%')

union all
select 'recusa empresa nula (EMPRESA_OBRIGATORIA)',
       exists (select 1 from f where prosrc like '%EMPRESA_OBRIGATORIA%' and prosrc like '%EMPRESA_INEXISTENTE%')

union all
select '6 cargas idempotentes (on conflict do nothing)',
       exists (select 1 from f
                where (length(prosrc) - length(replace(prosrc, 'on conflict', ''))) / length('on conflict') >= 6)

union all
select 'comentário da função gravado',
       obj_description(to_regprocedure('public.varejo_preparar_empresa(uuid)'), 'pg_proc') is not null
) v;

do $$
declare v_falhas text;
begin
  select string_agg(checagem, ' | ') into v_falhas from g1_verificacao where migration = '0078' and ok is not true;
  if v_falhas is not null then
    raise exception 'VERIFICACAO 0078 FALHOU (nada foi gravado): %', v_falhas;
  end if;
end;
$$;

-- ========================================================================================
-- historico do CLI (supabase migration list): registra 0072 a 0078 como aplicadas
-- ========================================================================================
do $$
begin
  if to_regclass('supabase_migrations.schema_migrations') is not null then
    insert into supabase_migrations.schema_migrations (version, name)
    values ('0072', 'm56_espelho_clientes_usuarios'),
           ('0073', 'm56_espelho_catalogo_estoque'),
           ('0074', 'm56_espelho_financeiro'),
           ('0075', 'm56_espelho_pedidos_checkout'),
           ('0076', 'm56_espelho_compras_fiscal'),
           ('0077', 'm56_espelho_logistica_marketing'),
           ('0078', 'm56_espelho_preparar_empresa')
    on conflict (version) do nothing;
  end if;
end;
$$;

commit;

-- Resultado (a unica tabela que o SQL Editor mostra)
select migration,
       count(*) as checagens,
       count(*) filter (where ok) as ok,
       count(*) filter (where ok is not true) as falhas
  from g1_verificacao
 group by migration
 order by migration;
