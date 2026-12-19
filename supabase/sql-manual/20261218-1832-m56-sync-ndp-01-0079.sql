-- PROJETO: connectioncyber-staging
-- AMBIENTE: TESTE
-- BANCO: ozvylnaipubrmaadikvk
-- ABRIR EM: https://supabase.com/dashboard/project/ozvylnaipubrmaadikvk/sql/new
--
-- M56 SYNC-NDP-01: migration 0079 (NDP 0062 + 0063: baixa automática por local e view da
-- vitrine com security_invoker), numa transação só.
-- Gerado a partir de supabase\preflight, supabase\migrations e supabase\verification
-- (SHA-256 abaixo). Não editar à mão: gerar de novo.
-- Ordem: preflight -> 0079 -> verificação. Se qualquer parte falhar, dá erro e NADA fica gravado.
-- Rodar uma vez só. Se rodar de novo, o preflight recusa (funções já existem) e nada muda.
-- Avisos "0079: item ... não alinhado" podem aparecer em Messages: anotar e mandar ao Claude.
-- Resultado esperado no fim: 1 linha, migration 0079, checagens 9, ok 9, falhas 0.
--
-- SHA-256 1198e7b0151510fbb00d4f3b0d8dc0083c0a681196540526a7c536fdcf389802  supabase\preflight\0079_m56_sync_ndp_estoque_baixa_e_view_preflight.sql
-- SHA-256 055a9127a3fb0cd2f751e76fc7baddf84e3a3e234b7572b4eabd5b8a5176a80c  supabase\migrations\0079_m56_sync_ndp_estoque_baixa_e_view.sql
-- SHA-256 7fc308fc8337d24999c69c1388b3477424c01df6f66cead5432a56e0876190b5  supabase\verification\m56_0079_post_apply.sql

begin;
create temp table sync01_verificacao (migration text, checagem text, ok boolean) on commit preserve rows;

-- ======================================================================================
-- preflight 0079
-- ======================================================================================
-- PREFLIGHT 0079 · M56 · SYNC-NDP-01 · Estoque por local com baixa automática + view com security_invoker
-- Somente leitura. Rodar antes de aplicar 0079 (estado: 0072 a 0078 aplicadas).
-- Sem exceção = pronto para aplicar. O SELECT do fim mostra o que o alinhamento vai mexer.

do $$
begin
  if current_setting('server_version_num')::int < 150000 then
    raise exception 'PREFLIGHT 1 FALHOU: security_invoker em view pede PostgreSQL 15 ou mais novo (está %)', current_setting('server_version');
  end if;
  if to_regprocedure('public.register_stock_movement(uuid, text, integer, text, uuid, text, uuid)') is null then
    raise exception 'PREFLIGHT 2 FALHOU: register_stock_movement da 0073 ausente';
  end if;
  if to_regprocedure('public.varejo_preparar_empresa(uuid)') is null then
    raise exception 'PREFLIGHT 3 FALHOU: varejo_preparar_empresa da 0078 ausente (aplicar 0078 antes)';
  end if;
  if to_regclass('public.item_stock_cd_public') is null
     or not exists (select 1 from information_schema.columns
                     where table_schema = 'public' and table_name = 'item_stock_cd_public' and column_name = 'tenant_id') then
    raise exception 'PREFLIGHT 4 FALHOU: view item_stock_cd_public da 0073 (com tenant_id) ausente';
  end if;
  if to_regprocedure('public.estoque_local_aplicar_movimento()') is not null
     or to_regprocedure('public.estoque_local_para_ledger()') is not null then
    raise exception 'PREFLIGHT 5 FALHOU: funções da 0079 já existem (0079 já aplicada?)';
  end if;
  if exists (select 1 from pg_trigger
              where tgname in ('trg_stock_movements_espelho_local', 'trg_item_stock_by_location_ledger')
                and not tgisinternal) then
    raise exception 'PREFLIGHT 6 FALHOU: gatilhos da 0079 já existem';
  end if;
  raise notice 'PREFLIGHT 0079 OK: pode aplicar';
end;
$$;

-- ======================================================================================
-- migration 0079
-- ======================================================================================
-- 0079 · M56 · SYNC-NDP-01 · Estoque por local com baixa automática + view da vitrine com security_invoker
-- Origem: NDP 0062_estoque_baixa_automatica.sql (commit 4c33f8a, 17/12/2026) e
--         NDP 0063_view_estoque_security_invoker.sql (commit 8770f3a, 18/12/2026).
-- Relatório: RELATORIO-M56-SYNC-NDP-01.md §3. Decisão do Joaquim (18/12/2026): opção A,
-- a vitrine usa o saldo LIVRE unificado (loja + depósito + CD) e a view vira security_invoker.
--
-- O que muda em relação à NDP (empresa fixa …0001 → tenant_id da própria linha):
--   1) Ordem da baixa: Loja=1, Depósito=2, CD=3 em TODAS as empresas, e a
--      varejo_preparar_empresa (0078) passa a criar os locais nessa ordem (antes CD=1).
--   2) Ledger → saldo por local (trg_stock_movements_espelho_local): igual à NDP; a empresa
--      vem de stock_movements.tenant_id. Venda tira da Loja, depois Depósito, depois CD;
--      entrada, devolução e ajuste positivo entram no local de menor prioridade.
--   3) Saldo por local → ledger (trg_item_stock_by_location_ledger): mudar o saldo de um
--      local no Cadastro gera um 'ajuste' em register_stock_movement. A trava de transação
--      app.estoque_espelho impede um espelho de disparar o outro.
--   4) Alinhamento inicial, empresa por empresa (a NDP fazia só a …0001).
--   5) item_stock_cd_public: lê item_stock_public (saldo livre = soma dos locais menos a
--      reserva de pedido do site não pago), devolve tenant_id (a vitrine filtra pela sua
--      empresa) e roda com security_invoker: o anônimo só vê o que a RLS de
--      item_stock_public e catalog_items deixa (itens ativos). Colunas e tipos iguais
--      aos da 0073 (tenant_id, item_id, stock_on_hand): create or replace basta.
-- Funções novas: security definer, search_path vazio, sem execute para anon/authenticated.
-- Acesso de escrita continua só service_role. Depende de 0073 e 0078.
-- Quem roda no TESTE é o Joaquim (SQL Editor). Produção: fora do escopo.


-- 1) Prioridade de consumo: Loja=1, Depósito=2, CD=3 --------------------------------------
update public.stock_locations
   set priority = case code when 'loja' then 1 when 'deposito' then 2 when 'cd' then 3 else priority end
 where code in ('loja', 'deposito', 'cd');

comment on column public.stock_locations.priority is
  'Ordem da baixa automática (0079, NDP 0062): menor número primeiro (Loja=1, Depósito=2, CD=3). Entrada, devolução e cancelamento vão para o local de menor número.';

-- 2) Ledger -> saldo por local --------------------------------------------------------------
create function public.estoque_local_aplicar_movimento()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_fis integer;
  v_resta integer;
  v_tira integer;
  v_loc uuid;
  r record;
begin
  if coalesce(current_setting('app.estoque_espelho', true), '') = 'on' then
    return null;
  end if;

  -- quantity já vem com sinal (venda < 0; entrada/devolução > 0; ajuste +/-)
  v_fis := case when new.movement_type in ('venda', 'entrada', 'devolucao', 'ajuste')
                then new.quantity else 0 end;
  if v_fis = 0 then
    return null;
  end if;

  perform set_config('app.estoque_espelho', 'on', true);

  if v_fis > 0 then
    select l.id into v_loc
      from public.stock_locations l
     where l.tenant_id = new.tenant_id and l.active
     order by l.priority, l.code
     limit 1;
    if v_loc is not null then
      insert into public.item_stock_by_location (item_id, location_id, stock_on_hand, updated_at)
      values (new.item_id, v_loc, v_fis, now())
      on conflict (item_id, location_id) do update
        set stock_on_hand = public.item_stock_by_location.stock_on_hand + excluded.stock_on_hand,
            updated_at = now();
    end if;
  else
    v_resta := -v_fis;
    for r in
      select s.location_id, s.stock_on_hand
        from public.item_stock_by_location s
        join public.stock_locations l on l.id = s.location_id
       where s.item_id = new.item_id
         and l.tenant_id = new.tenant_id
         and s.stock_on_hand > 0
       order by l.active desc, l.priority, l.code
         for update of s
    loop
      exit when v_resta <= 0;
      v_tira := least(v_resta, r.stock_on_hand);
      update public.item_stock_by_location
         set stock_on_hand = stock_on_hand - v_tira, updated_at = now()
       where item_id = new.item_id and location_id = r.location_id;
      v_resta := v_resta - v_tira;
    end loop;
    -- v_resta > 0 só acontece se o saldo por local já estava abaixo do ledger:
    -- não há de onde tirar, os locais ficam em 0.
  end if;

  perform set_config('app.estoque_espelho', 'off', true);
  return null;
end;
$$;

create trigger trg_stock_movements_espelho_local
  after insert on public.stock_movements
  for each row execute function public.estoque_local_aplicar_movimento();

-- 3) Saldo por local (Cadastro de Produto) -> ledger ----------------------------------------
create function public.estoque_local_para_ledger()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_item uuid;
  v_delta integer;
begin
  if coalesce(current_setting('app.estoque_espelho', true), '') = 'on' then
    return null;
  end if;

  if tg_op = 'DELETE' then
    v_item := old.item_id;
    v_delta := -old.stock_on_hand;
    -- produto sendo apagado (cascade): não há ledger para acertar
    if not exists (select 1 from public.catalog_items ci where ci.id = v_item) then
      return null;
    end if;
  elsif tg_op = 'INSERT' then
    v_item := new.item_id;
    v_delta := new.stock_on_hand;
  else
    if new.item_id <> old.item_id then
      raise exception 'ESTOQUE_LOCAL_TROCA_ITEM: não mude o item de uma linha de estoque';
    end if;
    v_item := new.item_id;
    v_delta := new.stock_on_hand - old.stock_on_hand;
  end if;

  if v_delta = 0 then
    return null;
  end if;

  perform set_config('app.estoque_espelho', 'on', true);
  perform public.register_stock_movement(
    v_item, 'ajuste', v_delta, 'manual', null, 'cadastro: estoque por local', auth.uid());
  perform set_config('app.estoque_espelho', 'off', true);
  return null;
end;
$$;

create trigger trg_item_stock_by_location_ledger
  after insert or update or delete on public.item_stock_by_location
  for each row execute function public.estoque_local_para_ledger();

revoke execute on function public.estoque_local_aplicar_movimento() from public, anon, authenticated;
revoke execute on function public.estoque_local_para_ledger() from public, anon, authenticated;

-- 4) Alinhamento inicial, por empresa -------------------------------------------------------
--   * item com saldo por local lançado: o ledger passa a ser a soma dos locais;
--   * item só com ledger (ex.: entrada de compra): o saldo vai para a Loja.
--   Item que não pode ser alinhado (ex.: reserva maior que a soma) fica como está e
--   aparece num aviso (NOTICE); não derruba a migration.
do $alinha$
declare
  t record;
  r record;
  v_loja uuid;
begin
  perform set_config('app.estoque_espelho', 'on', true);

  for t in select distinct l.tenant_id from public.stock_locations l loop
    select l.id into v_loja from public.stock_locations l
     where l.tenant_id = t.tenant_id and l.active
     order by l.priority, l.code limit 1;

    for r in
      with soma as (
        select s.item_id, sum(s.stock_on_hand)::integer as total
          from public.item_stock_by_location s
          join public.stock_locations l on l.id = s.location_id
         where l.tenant_id = t.tenant_id
         group by s.item_id
      )
      select so.item_id, so.total - coalesce(i.stock_on_hand, 0) as diff
        from soma so
        left join public.item_stock i on i.item_id = so.item_id
       where so.total - coalesce(i.stock_on_hand, 0) <> 0
         and (i.item_id is not null or so.total > 0)
    loop
      begin
        perform public.register_stock_movement(
          r.item_id, 'ajuste', r.diff, 'manual', null, '0079: alinhado com o estoque por local', null);
      exception when others then
        raise notice '0079: item % não alinhado (%)', r.item_id, sqlerrm;
      end;
    end loop;

    if v_loja is not null then
      insert into public.item_stock_by_location (item_id, location_id, stock_on_hand, updated_at)
      select i.item_id, v_loja, i.stock_on_hand, now()
        from public.item_stock i
       where i.tenant_id = t.tenant_id
         and i.stock_on_hand > 0
         and not exists (select 1 from public.item_stock_by_location s where s.item_id = i.item_id)
      on conflict (item_id, location_id) do nothing;
    end if;
  end loop;

  perform set_config('app.estoque_espelho', 'off', true);
end
$alinha$;

-- 5) Vitrine: saldo livre de todos os locais, com security_invoker ---------------------------
create or replace view public.item_stock_cd_public
  with (security_invoker = true) as
  select ci.tenant_id, p.item_id, p.stock_available as stock_on_hand
    from public.item_stock_public p
    join public.catalog_items ci on ci.id = p.item_id
   where ci.active;

comment on view public.item_stock_cd_public is
  '0079 (NDP 0062 e 0063): saldo LIVRE por item ativo = soma de Loja, Depósito e CD menos o reservado em pedido do site não pago, com tenant_id. security_invoker: vale a RLS de quem lê. Nome antigo (NDP 0049) mantido.';

revoke all on table public.item_stock_cd_public from anon, authenticated;
grant select on table public.item_stock_cd_public to anon, authenticated;
grant all on table public.item_stock_cd_public to service_role;

-- 6) Empresa nova já nasce com a ordem Loja=1, Depósito=2, CD=3 -------------------------------
--    Corpo igual ao da 0078; só mudam as prioridades dos 3 locais.

create or replace function public.varejo_preparar_empresa(p_tenant uuid)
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

  -- 2) locais de estoque (NDP 0044; ordem da baixa: NDP 0062, via 0079)
  insert into public.stock_locations (tenant_id, code, name, tipo, priority)
  values (p_tenant, 'cd', 'Centro de Distribuição', 'cd', 3),
         (p_tenant, 'deposito', 'Depósito', 'deposito', 2),
         (p_tenant, 'loja', 'Loja', 'loja', 1)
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

-- ======================================================================================
-- verificação 0079
-- ======================================================================================
insert into sync01_verificacao (migration, checagem, ok)
select '0079', x.checagem, x.ok from (
-- VERIFICAÇÃO PÓS-APLICAÇÃO 0079 · M56 · SYNC-NDP-01
-- Somente leitura. Cada linha deve sair com ok = true.

select 'funções da 0079 existem, security definer e search_path vazio' as checagem,
       (select count(*) from pg_proc p
         where p.oid in (to_regprocedure('public.estoque_local_aplicar_movimento()'),
                         to_regprocedure('public.estoque_local_para_ledger()'))
           and p.prosecdef and p.proconfig @> array['search_path=""']) = 2 as ok

union all
select 'anon e authenticated não executam as funções novas',
       not has_function_privilege('anon', 'public.estoque_local_aplicar_movimento()', 'execute')
       and not has_function_privilege('authenticated', 'public.estoque_local_aplicar_movimento()', 'execute')
       and not has_function_privilege('anon', 'public.estoque_local_para_ledger()', 'execute')
       and not has_function_privilege('authenticated', 'public.estoque_local_para_ledger()', 'execute')

union all
select 'gatilhos ligados (stock_movements e item_stock_by_location)',
       (select count(*) from pg_trigger
         where tgname in ('trg_stock_movements_espelho_local', 'trg_item_stock_by_location_ledger')
           and not tgisinternal and tgenabled = 'O') = 2

union all
select 'ordem Loja=1, Depósito=2, CD=3 em todas as empresas',
       not exists (select 1 from public.stock_locations
                    where (code = 'loja' and priority <> 1)
                       or (code = 'deposito' and priority <> 2)
                       or (code = 'cd' and priority <> 3))

union all
select 'varejo_preparar_empresa cria a Loja com prioridade 1',
       pg_get_functiondef('public.varejo_preparar_empresa(uuid)'::regprocedure) like '%''loja'', ''Loja'', ''loja'', 1)%'

union all
select 'view item_stock_cd_public com security_invoker',
       (select coalesce(c.reloptions, '{}') @> array['security_invoker=true']
          from pg_class c where c.oid = 'public.item_stock_cd_public'::regclass)

union all
select 'view lê item_stock_public, tem tenant_id e não tem a empresa fixa',
       pg_get_viewdef('public.item_stock_cd_public'::regclass) like '%item_stock_public%'
       and pg_get_viewdef('public.item_stock_cd_public'::regclass) not like '%00000000-0000-0000-0000-000000000001%'
       and exists (select 1 from information_schema.columns
                    where table_schema = 'public' and table_name = 'item_stock_cd_public' and column_name = 'tenant_id')

union all
select 'anon e authenticated só leem a view',
       has_table_privilege('anon', 'public.item_stock_cd_public', 'select')
       and has_table_privilege('authenticated', 'public.item_stock_cd_public', 'select')
       and not has_table_privilege('anon', 'public.item_stock_cd_public', 'insert')

union all
select 'ledger = soma dos locais em todo item com saldo por local',
       not exists (
         select 1
           from (select s.item_id, sum(s.stock_on_hand) as total
                   from public.item_stock_by_location s group by s.item_id) so
           left join public.item_stock i on i.item_id = so.item_id
          where so.total <> coalesce(i.stock_on_hand, 0))
) x;

do $$
declare v_falhas text;
begin
  select string_agg(checagem, ' | ') into v_falhas from sync01_verificacao where ok is not true;
  if v_falhas is not null then
    raise exception 'VERIFICACAO 0079 FALHOU (nada foi gravado): %', v_falhas;
  end if;
end;
$$;

-- histórico do CLI (supabase migration list): registra 0079 como aplicada
do $$
begin
  if to_regclass('supabase_migrations.schema_migrations') is not null then
    insert into supabase_migrations.schema_migrations (version, name)
    values ('0079', 'm56_sync_ndp_estoque_baixa_e_view')
    on conflict (version) do nothing;
  end if;
end;
$$;

commit;

-- Resultado (a única tabela que o SQL Editor mostra)
select migration,
       count(*) as checagens,
       count(*) filter (where ok) as ok,
       count(*) filter (where ok is not true) as falhas
  from sync01_verificacao
 group by migration;
