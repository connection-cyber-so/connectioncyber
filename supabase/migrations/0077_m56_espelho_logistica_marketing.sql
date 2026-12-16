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

begin;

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

commit;
