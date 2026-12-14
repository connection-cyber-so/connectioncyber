-- 0071 · M55-G3 · Financeiro da própria Connection Cyber + leitura da loja no painel
-- Contas a receber e a pagar da empresa (não dos tenants): contratos recorrentes
-- (ex.: 10 contratos antigos de R$ 110, vencimento dia 21 ou próximo dia útil),
-- títulos avulsos e baixa manual. Só papel admin lê e escreve.
-- Escrita de baixa/cancelamento só por função (com trilha em cc_fin_eventos).
-- Depende de 0070 (loja_usuario_eh_admin) e 0005 (tenants.cnpj).

begin;

-- 1) Calendário bancário: fins de semana, feriados nacionais e os móveis em que
--    banco não abre (Carnaval segunda e terça, Sexta-feira Santa, Corpus Christi).
create or replace function public.cc_pascoa(p_ano int)
returns date
language plpgsql
immutable
set search_path = ''
as $$
declare
  a int := p_ano % 19;
  b int := p_ano / 100;
  c int := p_ano % 100;
  d int := b / 4;
  e int := b % 4;
  f int := (b + 8) / 25;
  g int := (b - f + 1) / 3;
  h int := (19 * a + b - d - g + 15) % 30;
  i int := c / 4;
  k int := c % 4;
  l int := (32 + 2 * e + 2 * i - h - k) % 7;
  m int := (a + 11 * h + 22 * l) / 451;
  mes int := (h + l - 7 * m + 114) / 31;
  dia int := ((h + l - 7 * m + 114) % 31) + 1;
begin
  return make_date(p_ano, mes, dia);
end;
$$;

create or replace function public.cc_eh_dia_util(p_dia date)
returns boolean
language plpgsql
immutable
set search_path = ''
as $$
declare
  v_pascoa date := public.cc_pascoa(extract(year from p_dia)::int);
  v_md text := to_char(p_dia, 'MM-DD');
begin
  if extract(isodow from p_dia) in (6, 7) then
    return false;
  end if;
  if v_md in ('01-01', '04-21', '05-01', '09-07', '10-12', '11-02', '11-15', '11-20', '12-25') then
    return false;
  end if;
  if p_dia in (v_pascoa - 48, v_pascoa - 47, v_pascoa - 2, v_pascoa + 60) then
    return false;
  end if;
  return true;
end;
$$;

create or replace function public.cc_proximo_dia_util(p_dia date)
returns date
language plpgsql
immutable
set search_path = ''
as $$
declare
  v date := p_dia;
begin
  while not public.cc_eh_dia_util(v) loop
    v := v + 1;
  end loop;
  return v;
end;
$$;

-- Vencimento do mês: dia do contrato (limitado ao último dia do mês) e, se não
-- for dia útil, o próximo dia útil.
create or replace function public.cc_vencimento(p_competencia date, p_dia int)
returns date
language sql
immutable
set search_path = ''
as $$
  select public.cc_proximo_dia_util(
    make_date(
      extract(year from p_competencia)::int,
      extract(month from p_competencia)::int,
      least(p_dia, extract(day from (date_trunc('month', p_competencia) + interval '1 month - 1 day'))::int)
    )
  );
$$;

create or replace function public.cc_eh_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.loja_usuario_eh_admin((select auth.uid()));
$$;

-- 2) Tabelas
create table public.cc_fin_contratos (
  id uuid primary key default gen_random_uuid(),
  tipo text not null check (tipo in ('receber', 'pagar')),
  tenant_id uuid references public.tenants(id) on delete restrict,
  contraparte text not null check (length(btrim(contraparte)) between 2 and 160),
  documento text check (documento is null or documento ~ '^[0-9]{11}$|^[0-9]{14}$'),
  descricao text not null default 'Mensalidade' check (length(btrim(descricao)) between 2 and 160),
  dia_vencimento int not null check (dia_vencimento between 1 and 31),
  forma text not null default 'boleto' check (forma in ('boleto', 'pix', 'cartao', 'transferencia', 'debito', 'dinheiro', 'outro')),
  inicio date not null,
  fim date,
  ativo boolean not null default true,
  observacao text check (observacao is null or length(observacao) <= 500),
  created_by uuid references public.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (fim is null or fim >= inicio)
);

create table public.cc_fin_contrato_valores (
  id uuid primary key default gen_random_uuid(),
  contrato_id uuid not null references public.cc_fin_contratos(id) on delete cascade,
  vigente_desde date not null check (extract(day from vigente_desde) = 1),
  valor_cents int not null check (valor_cents > 0),
  created_by uuid references public.users(id) on delete set null,
  created_at timestamptz not null default now(),
  unique (contrato_id, vigente_desde)
);

create table public.cc_fin_titulos (
  id uuid primary key default gen_random_uuid(),
  tipo text not null check (tipo in ('receber', 'pagar')),
  contrato_id uuid references public.cc_fin_contratos(id) on delete restrict,
  competencia date check (competencia is null or extract(day from competencia) = 1),
  contraparte text not null check (length(btrim(contraparte)) between 2 and 160),
  descricao text not null check (length(btrim(descricao)) between 2 and 160),
  categoria text check (categoria is null or length(categoria) <= 60),
  vencimento date not null,
  valor_cents int not null check (valor_cents > 0),
  forma text not null default 'boleto' check (forma in ('boleto', 'pix', 'cartao', 'transferencia', 'debito', 'dinheiro', 'outro')),
  status text not null default 'aberto' check (status in ('aberto', 'pago', 'cancelado')),
  pago_em date,
  valor_pago_cents int check (valor_pago_cents is null or valor_pago_cents > 0),
  observacao text check (observacao is null or length(observacao) <= 500),
  created_by uuid references public.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check ((status = 'pago') = (pago_em is not null and valor_pago_cents is not null)),
  check ((contrato_id is null) = (competencia is null))
);

create unique index cc_fin_titulos_contrato_competencia
  on public.cc_fin_titulos (contrato_id, competencia) where contrato_id is not null;
create index cc_fin_titulos_vencimento on public.cc_fin_titulos (tipo, status, vencimento);

create table public.cc_fin_eventos (
  id bigint generated always as identity primary key,
  titulo_id uuid references public.cc_fin_titulos(id) on delete set null,
  contrato_id uuid references public.cc_fin_contratos(id) on delete set null,
  acao text not null,
  detalhes jsonb not null default '{}'::jsonb,
  ator uuid references public.users(id) on delete set null,
  created_at timestamptz not null default now()
);

create trigger cc_fin_contratos_updated_at before update on public.cc_fin_contratos
  for each row execute function public.loja_definir_updated_at();
create trigger cc_fin_titulos_updated_at before update on public.cc_fin_titulos
  for each row execute function public.loja_definir_updated_at();

-- 3) Funções de escrita (só admin; trilha em cc_fin_eventos)
create or replace function public.cc_fin_exigir_admin()
returns uuid
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_ator uuid := (select auth.uid());
begin
  if v_ator is null or not public.loja_usuario_eh_admin(v_ator) then
    raise exception 'sem_permissao' using errcode = '42501';
  end if;
  return v_ator;
end;
$$;

-- Gera os títulos do mês para os contratos ativos. Idempotente: rodar de novo
-- não duplica (índice único contrato + competência). Devolve quantos criou.
create or replace function public.cc_fin_gerar_titulos(p_competencia date)
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_ator uuid := public.cc_fin_exigir_admin();
  v_mes date := date_trunc('month', p_competencia)::date;
  v_criados int;
begin
  if p_competencia is null then
    raise exception 'competencia_obrigatoria' using errcode = '22023';
  end if;

  with novos as (
    insert into public.cc_fin_titulos
      (tipo, contrato_id, competencia, contraparte, descricao, vencimento, valor_cents, forma, created_by)
    select c.tipo, c.id, v_mes, c.contraparte, c.descricao,
           public.cc_vencimento(v_mes, c.dia_vencimento), v.valor_cents, c.forma, v_ator
    from public.cc_fin_contratos c
    join lateral (
      select cv.valor_cents from public.cc_fin_contrato_valores cv
      where cv.contrato_id = c.id and cv.vigente_desde <= v_mes
      order by cv.vigente_desde desc limit 1
    ) v on true
    where c.ativo
      and date_trunc('month', c.inicio) <= v_mes
      and (c.fim is null or c.fim >= v_mes)
    on conflict (contrato_id, competencia) where contrato_id is not null do nothing
    returning id
  )
  select count(*) into v_criados from novos;

  insert into public.cc_fin_eventos (acao, detalhes, ator)
  values ('gerar_titulos', jsonb_build_object('competencia', v_mes, 'criados', v_criados), v_ator);
  return v_criados;
end;
$$;

create or replace function public.cc_fin_baixar_titulo(
  p_titulo uuid, p_pago_em date, p_valor_cents int, p_forma text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_ator uuid := public.cc_fin_exigir_admin();
  v_status text;
begin
  if p_pago_em is null or p_valor_cents is null or p_valor_cents <= 0 then
    raise exception 'dados_invalidos' using errcode = '22023';
  end if;
  if p_pago_em > (now() at time zone 'America/Sao_Paulo')::date then
    raise exception 'data_futura' using errcode = '22023';
  end if;
  select status into v_status from public.cc_fin_titulos where id = p_titulo for update;
  if v_status is null then
    raise exception 'titulo_inexistente' using errcode = 'P0002';
  end if;
  if v_status <> 'aberto' then
    raise exception 'titulo_nao_aberto' using errcode = '22023';
  end if;
  update public.cc_fin_titulos
     set status = 'pago', pago_em = p_pago_em, valor_pago_cents = p_valor_cents,
         forma = coalesce(p_forma, forma)
   where id = p_titulo;
  insert into public.cc_fin_eventos (titulo_id, acao, detalhes, ator)
  values (p_titulo, 'baixar', jsonb_build_object('pago_em', p_pago_em, 'valor_cents', p_valor_cents, 'forma', p_forma), v_ator);
end;
$$;

-- Desfaz a baixa (pago -> aberto) ou cancela (aberto -> cancelado). Motivo obrigatório.
create or replace function public.cc_fin_alterar_status(p_titulo uuid, p_acao text, p_motivo text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_ator uuid := public.cc_fin_exigir_admin();
  v_status text;
begin
  if p_motivo is null or length(btrim(p_motivo)) < 3 then
    raise exception 'motivo_obrigatorio' using errcode = '22023';
  end if;
  select status into v_status from public.cc_fin_titulos where id = p_titulo for update;
  if v_status is null then
    raise exception 'titulo_inexistente' using errcode = 'P0002';
  end if;
  if p_acao = 'estornar' and v_status = 'pago' then
    update public.cc_fin_titulos set status = 'aberto', pago_em = null, valor_pago_cents = null where id = p_titulo;
  elsif p_acao = 'cancelar' and v_status = 'aberto' then
    update public.cc_fin_titulos set status = 'cancelado' where id = p_titulo;
  elsif p_acao = 'reabrir' and v_status = 'cancelado' then
    update public.cc_fin_titulos set status = 'aberto' where id = p_titulo;
  else
    raise exception 'acao_invalida' using errcode = '22023';
  end if;
  insert into public.cc_fin_eventos (titulo_id, acao, detalhes, ator)
  values (p_titulo, p_acao, jsonb_build_object('motivo', btrim(p_motivo), 'status_anterior', v_status), v_ator);
end;
$$;

-- 4) Leitura da loja no painel (admin): assinaturas e pagamentos com o cliente.
create or replace function public.loja_painel_assinaturas()
returns table (
  id uuid, cliente text, email text, plan text, cycle text, amount_cents int,
  status text, paid_until timestamptz, next_payment_date timestamptz, created_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public.cc_fin_exigir_admin();
  return query
    select s.id, u.nome, u.email, s.plan, s.cycle, s.amount_cents, s.status,
           s.paid_until, s.next_payment_date, s.created_at
    from public.loja_subscriptions s
    join public.users u on u.id = s.owner_user_id
    order by s.created_at desc
    limit 500;
end;
$$;

create or replace function public.loja_painel_pagamentos(p_desde date)
returns table (
  payment_id text, cliente text, email text, status text, amount_cents int,
  paid_at timestamptz, created_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public.cc_fin_exigir_admin();
  return query
    select p.payment_id, u.nome, u.email, p.status, p.amount_cents, p.paid_at, p.created_at
    from public.loja_payments p
    join public.users u on u.id = p.owner_user_id
    where p.created_at >= coalesce(p_desde, date '2000-01-01')
    order by p.created_at desc
    limit 1000;
end;
$$;

-- 5) RLS: só admin. Contratos e valores: lê, cria e edita. Títulos: lê e cria
--    avulso em aberto; mudança de status só pelas funções. Eventos: só leitura.
alter table public.cc_fin_contratos enable row level security;
alter table public.cc_fin_contrato_valores enable row level security;
alter table public.cc_fin_titulos enable row level security;
alter table public.cc_fin_eventos enable row level security;

create policy cc_fin_contratos_admin_select on public.cc_fin_contratos for select to authenticated using (public.cc_eh_admin());
create policy cc_fin_contratos_admin_insert on public.cc_fin_contratos for insert to authenticated with check (public.cc_eh_admin());
create policy cc_fin_contratos_admin_update on public.cc_fin_contratos for update to authenticated using (public.cc_eh_admin()) with check (public.cc_eh_admin());
create policy cc_fin_valores_admin_select on public.cc_fin_contrato_valores for select to authenticated using (public.cc_eh_admin());
create policy cc_fin_valores_admin_insert on public.cc_fin_contrato_valores for insert to authenticated with check (public.cc_eh_admin());
create policy cc_fin_titulos_admin_select on public.cc_fin_titulos for select to authenticated using (public.cc_eh_admin());
create policy cc_fin_titulos_admin_insert on public.cc_fin_titulos for insert to authenticated
  with check (public.cc_eh_admin() and status = 'aberto' and contrato_id is null and pago_em is null);
create policy cc_fin_eventos_admin_select on public.cc_fin_eventos for select to authenticated using (public.cc_eh_admin());

-- 6) Grants explícitos
revoke all on public.cc_fin_contratos, public.cc_fin_contrato_valores, public.cc_fin_titulos, public.cc_fin_eventos
  from public, anon, authenticated;
grant select, insert on public.cc_fin_contratos to authenticated;
grant update (descricao, dia_vencimento, forma, fim, ativo, observacao, documento) on public.cc_fin_contratos to authenticated;
grant select, insert on public.cc_fin_contrato_valores to authenticated;
grant select, insert on public.cc_fin_titulos to authenticated;
grant select on public.cc_fin_eventos to authenticated;
grant all on public.cc_fin_contratos, public.cc_fin_contrato_valores, public.cc_fin_titulos, public.cc_fin_eventos to service_role;

revoke all on function public.cc_pascoa(int), public.cc_eh_dia_util(date), public.cc_proximo_dia_util(date),
  public.cc_vencimento(date, int), public.cc_eh_admin(), public.cc_fin_exigir_admin(),
  public.cc_fin_gerar_titulos(date), public.cc_fin_baixar_titulo(uuid, date, int, text),
  public.cc_fin_alterar_status(uuid, text, text), public.loja_painel_assinaturas(),
  public.loja_painel_pagamentos(date)
  from public, anon;
grant execute on function public.cc_pascoa(int), public.cc_eh_dia_util(date), public.cc_proximo_dia_util(date),
  public.cc_vencimento(date, int), public.cc_eh_admin(), public.cc_fin_exigir_admin(),
  public.cc_fin_gerar_titulos(date), public.cc_fin_baixar_titulo(uuid, date, int, text),
  public.cc_fin_alterar_status(uuid, text, text), public.loja_painel_assinaturas(),
  public.loja_painel_pagamentos(date)
  to authenticated, service_role;

commit;
