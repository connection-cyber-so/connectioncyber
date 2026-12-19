-- ConnectionCyber — M56 SYNC-NDP-01 — testes pgTAP da 0079 (estoque por local com baixa automática)
-- Executar em banco local descartável, depois de aplicar 0072 a 0079:
--   supabase test db supabase/tests/0079_m56_sync_ndp_estoque_baixa.test.sql
-- Todo dado sintético fica nesta transação e é descartado no rollback.
-- Confere:
--   1) ordem Loja=1, Depósito=2, CD=3 numa empresa nova;
--   2) saldo lançado por local vira 'ajuste' no ledger (e o ledger bate com a soma dos locais);
--   3) venda tira da Loja, depois do Depósito; entrada vai para a Loja;
--   4) reserva não mexe nos locais, mas baixa o saldo livre da vitrine;
--   5) a baixa de uma empresa não toca nos locais da outra;
--   6) a view tem security_invoker e o anônimo lê o saldo livre só de item ativo;
--   7) mudar o item de uma linha de saldo por local é recusado.

begin;

set local role postgres;

create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions, pgtap;

select plan(14);

insert into public.tenants (id, nome, slug, vertical, ativo) values
  ('a7900000-0000-4000-8000-00000000000a', 'Empresa 0079 A', 'm56-0079-a', 'varejo', true),
  ('b7900000-0000-4000-8000-00000000000b', 'Empresa 0079 B', 'm56-0079-b', 'varejo', true);

select public.varejo_preparar_empresa('a7900000-0000-4000-8000-00000000000a');
select public.varejo_preparar_empresa('b7900000-0000-4000-8000-00000000000b');

insert into public.catalog_items (id, tenant_id, sku, name, active) values
  ('a7900000-0000-4000-8000-0000000000e1', 'a7900000-0000-4000-8000-00000000000a', 'M56-0079-A', 'Blusa 0079 A', true),
  ('b7900000-0000-4000-8000-0000000000e1', 'b7900000-0000-4000-8000-00000000000b', 'M56-0079-B', 'Blusa 0079 B', true);

-- 1) ordem de baixa da empresa nova
select is(
  (select string_agg(code || '=' || priority, ',' order by priority)
     from public.stock_locations where tenant_id = 'a7900000-0000-4000-8000-00000000000a'),
  'loja=1,deposito=2,cd=3',
  'empresa nova nasce com Loja=1, Depósito=2, CD=3'
);

-- 2) saldo por local -> ledger
insert into public.item_stock_by_location (item_id, location_id, stock_on_hand)
select 'a7900000-0000-4000-8000-0000000000e1', l.id, v.qtd
  from public.stock_locations l
  join (values ('loja', 2), ('deposito', 3)) v(code, qtd) on v.code = l.code
 where l.tenant_id = 'a7900000-0000-4000-8000-00000000000a';

select is(
  (select stock_on_hand from public.item_stock where item_id = 'a7900000-0000-4000-8000-0000000000e1'),
  5, 'saldo lançado por local (2 + 3) vira 5 no ledger');

select is(
  (select count(*)::int from public.stock_movements
    where item_id = 'a7900000-0000-4000-8000-0000000000e1'
      and movement_type = 'ajuste' and notes = 'cadastro: estoque por local'),
  2, 'cada local lançado gera um ajuste no ledger');

-- 3) venda de 4: tira 2 da Loja e 2 do Depósito
select public.register_stock_movement('a7900000-0000-4000-8000-0000000000e1', 'venda', 4, 'manual', null, 'teste 0079', null);

select is(
  (select string_agg(l.code || '=' || s.stock_on_hand, ',' order by l.priority)
     from public.item_stock_by_location s join public.stock_locations l on l.id = s.location_id
    where s.item_id = 'a7900000-0000-4000-8000-0000000000e1'),
  'loja=0,deposito=1',
  'venda tira primeiro da Loja e depois do Depósito');

select is(
  (select stock_on_hand from public.item_stock where item_id = 'a7900000-0000-4000-8000-0000000000e1'),
  1, 'ledger e soma dos locais batem depois da venda (1)');

-- entrada de 6 vai para a Loja
select public.register_stock_movement('a7900000-0000-4000-8000-0000000000e1', 'entrada', 6, 'manual', null, 'teste 0079', null);

select is(
  (select s.stock_on_hand from public.item_stock_by_location s join public.stock_locations l on l.id = s.location_id
    where s.item_id = 'a7900000-0000-4000-8000-0000000000e1' and l.code = 'loja'),
  6, 'entrada vai para a Loja (menor prioridade)');

-- 4) reserva de 2: locais iguais, saldo livre 5
select public.register_stock_movement('a7900000-0000-4000-8000-0000000000e1', 'reserva', 2, 'manual', null, 'teste 0079', null);

select is(
  (select sum(s.stock_on_hand)::int from public.item_stock_by_location s
    where s.item_id = 'a7900000-0000-4000-8000-0000000000e1'),
  7, 'reserva não mexe no saldo físico dos locais (6 + 1)');

select is(
  (select stock_on_hand from public.item_stock_cd_public where item_id = 'a7900000-0000-4000-8000-0000000000e1'),
  5, 'vitrine mostra o saldo livre de todos os locais (7 - 2 reservados)');

-- 5) empresa B: entrada vai para a Loja de B e não mexe em A
select public.register_stock_movement('b7900000-0000-4000-8000-0000000000e1', 'entrada', 4, 'manual', null, 'teste 0079', null);

select is(
  (select l.tenant_id from public.item_stock_by_location s join public.stock_locations l on l.id = s.location_id
    where s.item_id = 'b7900000-0000-4000-8000-0000000000e1'),
  'b7900000-0000-4000-8000-00000000000b'::uuid,
  'entrada do item de B cai num local de B');

select is(
  (select sum(s.stock_on_hand)::int from public.item_stock_by_location s
    where s.item_id = 'a7900000-0000-4000-8000-0000000000e1'),
  7, 'movimento de B não mexe nos locais de A');

-- 6) view com security_invoker e leitura anônima
select ok(
  (select coalesce(c.reloptions, '{}') @> array['security_invoker=true']
     from pg_class c where c.oid = 'public.item_stock_cd_public'::regclass),
  'item_stock_cd_public roda com security_invoker');

update public.catalog_items set active = false where id = 'b7900000-0000-4000-8000-0000000000e1';

set local role anon;
select set_config('request.jwt.claims', '{"role":"anon"}', true);

select is(
  (select stock_on_hand from public.item_stock_cd_public
    where tenant_id = 'a7900000-0000-4000-8000-00000000000a'
      and item_id = 'a7900000-0000-4000-8000-0000000000e1'),
  5, 'anônimo lê o saldo livre do item ativo pela view');

select is(
  (select count(*)::int from public.item_stock_cd_public where item_id = 'b7900000-0000-4000-8000-0000000000e1'),
  0, 'anônimo não vê saldo de item inativo');

reset role;
set local role postgres;

-- 7) trocar o item de uma linha é recusado (item da MESMA empresa: com item de outra empresa
--    a trava da 0073, ITEM_E_LOCAL_DE_EMPRESAS_DIFERENTES, recusa antes; corrigido em 19/12, SYNC-NDP-02)
insert into public.catalog_items (id, tenant_id, sku, name, active) values
  ('a7900000-0000-4000-8000-0000000000e2', 'a7900000-0000-4000-8000-00000000000a', 'M56-0079-A2', 'Blusa 0079 A2', true);
select throws_like(
  $$update public.item_stock_by_location
       set item_id = 'a7900000-0000-4000-8000-0000000000e2'
     where item_id = 'a7900000-0000-4000-8000-0000000000e1'
       and location_id = (select id from public.stock_locations
                           where tenant_id = 'a7900000-0000-4000-8000-00000000000a' and code = 'loja')$$,
  '%ESTOQUE_LOCAL_TROCA_ITEM%',
  'mudar o item de uma linha de saldo por local é recusado');

select * from finish();

rollback;
