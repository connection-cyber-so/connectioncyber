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

begin;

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

commit;
