-- M55-G2: Loja ConnectionCyber (connectioncyber.com.br/loja).
-- Porta para a plataforma o banco do portal-vendas (projeto vkjkwtskqaeuqsarnvsb), que nunca
-- teve venda real. Tudo com prefixo loja_ porque public.payments ja existe (0001).
-- Diferencas em relacao a origem:
--   * perfil: public.users (0001/0045, criado por handle_new_user). Sem tabela profiles nova.
--   * admin: papel 'admin' em public.user_roles/roles (mesma fonte de is_platform_staff()).
--   * sem revoke em massa no schema: grants so nos objetos desta migration.
--   * pagamento guardado pelo prazo fiscal: on delete restrict (migration 20261206210000 da origem).
--   * aviso de venda: coluna sale_notified_at (migration 20261207120000 da origem).
-- Acesso so nasce do webhook do Mercado Pago (idempotente em loja_webhook_events) ou de
-- liberacao manual com motivo, feita por admin.
-- Additive: nenhuma tabela, funcao ou trigger existente e alterado.
begin;

-- =====================================================================
-- 1. Funcao utilitaria
-- =====================================================================

create or replace function public.loja_definir_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- =====================================================================
-- 2. Tabelas (valores em centavos; catalogo fica no codigo do app loja)
-- =====================================================================

-- Assinatura de plano no Mercado Pago (Preapproval). Anual = 10 mensalidades a cada 12 meses.
create table public.loja_subscriptions (
  id uuid primary key default gen_random_uuid(),
  owner_user_id uuid not null references public.users(id) on delete cascade,
  preapproval_id text unique check (preapproval_id is null or length(preapproval_id) between 1 and 200),
  plan text not null check (plan in ('essencial','negocio','completo')),
  cycle text not null check (cycle in ('mensal','anual')),
  amount_cents int not null check (amount_cents > 0),
  status text not null default 'pending' check (status in ('pending','authorized','paused','cancelled')),
  next_payment_date timestamptz,
  -- fim do periodo pago: o acesso vale ate aqui mesmo depois de cancelar
  paid_until timestamptz,
  cancelled_at timestamptz,
  -- aviso de venda (1a cobranca aprovada) ja enviado; nulo = ainda nao avisado
  sale_notified_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index loja_subscriptions_owner_idx on public.loja_subscriptions (owner_user_id);

-- Cobranca guardada pelo prazo fiscal (5 anos): o banco recusa apagar conta que tem pagamento.
create table public.loja_payments (
  id uuid primary key default gen_random_uuid(),
  owner_user_id uuid not null references public.users(id) on delete restrict,
  subscription_id uuid references public.loja_subscriptions(id),
  payment_id text not null unique check (length(payment_id) between 1 and 200),
  status text not null check (length(status) between 1 and 40),
  amount_cents int not null,
  paid_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index loja_payments_owner_idx on public.loja_payments (owner_user_id);
create index loja_payments_subscription_idx on public.loja_payments (subscription_id);

-- Direito de acesso a um produto. valid_until nulo = sem prazo.
create table public.loja_entitlements (
  id uuid primary key default gen_random_uuid(),
  owner_user_id uuid not null references public.users(id) on delete cascade,
  product_slug text not null check (product_slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  origin text not null check (origin in ('assinatura','manual','cortesia')),
  origin_id uuid,
  status text not null default 'ativo' check (status in ('ativo','revogado','expirado')),
  valid_until timestamptz,
  reason text check (reason is null or length(reason) <= 500),
  granted_by uuid references public.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (origin <> 'assinatura' or origin_id is not null)
);
create unique index loja_entitlements_ativo_unico
  on public.loja_entitlements (owner_user_id, product_slug, origin) where status = 'ativo';
create index loja_entitlements_owner_idx on public.loja_entitlements (owner_user_id);
create index loja_entitlements_origin_idx on public.loja_entitlements (origin_id);

-- Webhooks recebidos. event_key unico = idempotencia. Sem dado pessoal: so ids.
create table public.loja_webhook_events (
  id uuid primary key default gen_random_uuid(),
  provider text not null default 'mercadopago' check (provider = 'mercadopago'),
  event_key text not null unique check (length(event_key) between 1 and 300),
  topic text not null check (length(topic) between 1 and 80),
  resource_id text not null check (length(resource_id) between 1 and 200),
  received_at timestamptz not null default now(),
  processed_at timestamptz,
  error text check (error is null or length(error) <= 2000)
);

create table public.loja_audit_logs (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references public.users(id) on delete set null,
  action text not null check (length(action) between 1 and 80),
  target_table text,
  target_id text,
  before jsonb,
  after jsonb,
  created_at timestamptz not null default now()
);
create index loja_audit_logs_target_idx on public.loja_audit_logs (target_table, target_id);

-- =====================================================================
-- 3. Funcoes de negocio
-- =====================================================================

-- O usuario (ou o ator informado) tem o papel 'admin' da plataforma?
create or replace function public.loja_usuario_eh_admin(p_user uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.user_roles ur
    join public.roles r on r.id = ur.role_id
    where ur.user_id = p_user and r.nome = 'admin'
  );
$$;

create or replace function public.loja_eh_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.loja_usuario_eh_admin((select auth.uid()));
$$;

-- O usuario logado tem direito ativo e dentro do prazo ao produto?
create or replace function public.loja_tem_acesso(p_product_slug text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.loja_entitlements
    where owner_user_id = (select auth.uid())
      and product_slug = p_product_slug
      and status = 'ativo'
      and (valid_until is null or valid_until > now())
  );
$$;

-- Status real da assinatura (lido na API do MP pelo webhook). So o servidor chama.
create or replace function public.loja_sincronizar_assinatura(
  p_preapproval_id text,
  p_status text,
  p_next_payment_date timestamptz
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_sub public.loja_subscriptions;
begin
  if p_status is null or p_status not in ('pending','authorized','paused','cancelled') then
    raise exception 'status_invalido';
  end if;

  select * into v_sub from public.loja_subscriptions
  where preapproval_id = p_preapproval_id
  for update;
  if not found then
    raise exception 'assinatura_inexistente';
  end if;

  if v_sub.status = p_status
     and v_sub.next_payment_date is not distinct from coalesce(p_next_payment_date, v_sub.next_payment_date) then
    return; -- reenvio do mesmo aviso
  end if;

  update public.loja_subscriptions
  set status = p_status,
      next_payment_date = coalesce(p_next_payment_date, next_payment_date),
      cancelled_at = case when p_status = 'cancelled' then coalesce(cancelled_at, now()) else cancelled_at end
  where id = v_sub.id;

  insert into public.loja_audit_logs (action, target_table, target_id, before, after)
  values ('assinatura.status', 'loja_subscriptions', v_sub.id::text,
          jsonb_build_object('status', v_sub.status), jsonb_build_object('status', p_status));
end;
$$;

-- Grava a cobranca de forma idempotente. Na transicao para approved, estende paid_until
-- e o prazo dos direitos da assinatura. Estorno ou chargeback revoga esses direitos.
create or replace function public.loja_registrar_pagamento(
  p_preapproval_id text,
  p_payment_id text,
  p_status text,
  p_amount_cents int,
  p_paid_at timestamptz
)
returns table (subscription_id uuid, paid_until timestamptz)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_sub public.loja_subscriptions;
  v_status_antigo text;
  v_ate timestamptz;
  v_n int;
begin
  select * into v_sub from public.loja_subscriptions s
  where s.preapproval_id = p_preapproval_id
  for update;
  if not found then
    return; -- cobranca de assinatura de fora da loja
  end if;

  select p.status into v_status_antigo from public.loja_payments p where p.payment_id = p_payment_id;

  insert into public.loja_payments (owner_user_id, subscription_id, payment_id, status, amount_cents, paid_at)
  values (v_sub.owner_user_id, v_sub.id, p_payment_id, p_status, p_amount_cents, p_paid_at)
  on conflict (payment_id) do update
    set status = excluded.status,
        amount_cents = excluded.amount_cents,
        paid_at = coalesce(excluded.paid_at, public.loja_payments.paid_at);

  v_ate := v_sub.paid_until;

  if p_status = 'approved' and v_status_antigo is distinct from 'approved' then
    -- conta da data do pagamento; se ainda havia prazo pago, emenda no fim dele (greatest ignora nulo)
    v_ate := greatest(v_sub.paid_until, coalesce(p_paid_at, now()))
             + case v_sub.cycle when 'anual' then interval '12 months' else interval '1 month' end;
    update public.loja_subscriptions set paid_until = v_ate where id = v_sub.id;
    update public.loja_entitlements
      set valid_until = v_ate
      where origin = 'assinatura' and origin_id = v_sub.id and status = 'ativo';
    insert into public.loja_audit_logs (action, target_table, target_id, after)
    values ('pagamento.aprovado', 'loja_payments', p_payment_id, jsonb_build_object('paid_until', v_ate));

  elsif p_status in ('refunded','charged_back') and v_status_antigo is distinct from p_status then
    update public.loja_entitlements
      set status = 'revogado', reason = 'pagamento ' || p_status
      where origin = 'assinatura' and origin_id = v_sub.id and status = 'ativo';
    get diagnostics v_n = row_count;
    insert into public.loja_audit_logs (action, target_table, target_id, after)
    values ('pagamento.' || p_status, 'loja_payments', p_payment_id, jsonb_build_object('direitos_revogados', v_n));
  end if;

  return query select v_sub.id, v_ate;
end;
$$;

-- Liberacao manual pelo painel. Motivo obrigatorio. Direito de assinatura herda o prazo pago.
create or replace function public.loja_conceder_acesso(
  p_owner uuid,
  p_product_slug text,
  p_origin text,
  p_origin_id uuid,
  p_valid_until timestamptz,
  p_reason text,
  p_actor uuid
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_ate timestamptz := p_valid_until;
  v_id uuid;
begin
  if coalesce(btrim(p_reason), '') = '' then
    raise exception 'motivo_obrigatorio';
  end if;
  if not public.loja_usuario_eh_admin(p_actor) then
    raise exception 'sem_permissao';
  end if;

  if p_origin = 'assinatura' then
    select s.paid_until into v_ate from public.loja_subscriptions s
    where s.id = p_origin_id and s.owner_user_id = p_owner;
    if not found then
      raise exception 'assinatura_inexistente';
    end if;
  end if;

  insert into public.loja_entitlements (owner_user_id, product_slug, origin, origin_id, valid_until, reason, granted_by)
  values (p_owner, p_product_slug, p_origin, p_origin_id, v_ate, p_reason, p_actor)
  returning id into v_id;

  insert into public.loja_audit_logs (actor_id, action, target_table, target_id, after)
  values (p_actor, 'acesso.concedido', 'loja_entitlements', v_id::text,
          jsonb_build_object('produto', p_product_slug, 'origem', p_origin, 'ate', v_ate, 'motivo', p_reason));
  return v_id;
end;
$$;

create or replace function public.loja_revogar_acesso(p_entitlement_id uuid, p_reason text, p_actor uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if coalesce(btrim(p_reason), '') = '' then
    raise exception 'motivo_obrigatorio';
  end if;
  if not public.loja_usuario_eh_admin(p_actor) then
    raise exception 'sem_permissao';
  end if;

  update public.loja_entitlements
    set status = 'revogado', reason = p_reason
    where id = p_entitlement_id and status = 'ativo';
  if not found then
    raise exception 'direito_inexistente';
  end if;

  insert into public.loja_audit_logs (actor_id, action, target_table, target_id, after)
  values (p_actor, 'acesso.revogado', 'loja_entitlements', p_entitlement_id::text,
          jsonb_build_object('motivo', p_reason));
end;
$$;

-- =====================================================================
-- 4. Triggers
-- =====================================================================

create trigger loja_subscriptions_updated_at before update on public.loja_subscriptions
  for each row execute function public.loja_definir_updated_at();
create trigger loja_payments_updated_at before update on public.loja_payments
  for each row execute function public.loja_definir_updated_at();
create trigger loja_entitlements_updated_at before update on public.loja_entitlements
  for each row execute function public.loja_definir_updated_at();

-- =====================================================================
-- 5. Row Level Security
-- =====================================================================

alter table public.loja_subscriptions  enable row level security;
alter table public.loja_payments       enable row level security;
alter table public.loja_entitlements   enable row level security;
alter table public.loja_webhook_events enable row level security;
alter table public.loja_audit_logs     enable row level security;

create policy loja_subscriptions_select_own on public.loja_subscriptions
  for select to authenticated using (owner_user_id = (select auth.uid()));
create policy loja_payments_select_own on public.loja_payments
  for select to authenticated using (owner_user_id = (select auth.uid()));
create policy loja_entitlements_select_own on public.loja_entitlements
  for select to authenticated using (owner_user_id = (select auth.uid()));

-- loja_webhook_events e loja_audit_logs: nenhuma policy. So o servidor (service_role) le e escreve.

-- =====================================================================
-- 6. Grants (somente objetos desta migration)
-- =====================================================================

revoke all on public.loja_subscriptions, public.loja_payments, public.loja_entitlements,
  public.loja_webhook_events, public.loja_audit_logs from public, anon, authenticated;
grant select on public.loja_subscriptions, public.loja_payments, public.loja_entitlements to authenticated;
grant all on public.loja_subscriptions, public.loja_payments, public.loja_entitlements,
  public.loja_webhook_events, public.loja_audit_logs to service_role;

revoke all on function public.loja_definir_updated_at(),
  public.loja_usuario_eh_admin(uuid),
  public.loja_eh_admin(),
  public.loja_tem_acesso(text),
  public.loja_sincronizar_assinatura(text, text, timestamptz),
  public.loja_registrar_pagamento(text, text, text, int, timestamptz),
  public.loja_conceder_acesso(uuid, text, text, uuid, timestamptz, text, uuid),
  public.loja_revogar_acesso(uuid, text, uuid)
  from public, anon, authenticated;

grant execute on function public.loja_definir_updated_at(),
  public.loja_usuario_eh_admin(uuid),
  public.loja_eh_admin(),
  public.loja_tem_acesso(text),
  public.loja_sincronizar_assinatura(text, text, timestamptz),
  public.loja_registrar_pagamento(text, text, text, int, timestamptz),
  public.loja_conceder_acesso(uuid, text, text, uuid, timestamptz, text, uuid),
  public.loja_revogar_acesso(uuid, text, uuid)
  to service_role;

grant execute on function public.loja_eh_admin(), public.loja_tem_acesso(text) to authenticated;

commit;
