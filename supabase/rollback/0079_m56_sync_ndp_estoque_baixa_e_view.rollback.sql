-- ROLLBACK 0079 · M56 · SYNC-NDP-01
-- Só para banco local descartável ou TESTE. Forward-fix é o preferido depois de aplicada.
-- Volta: gatilhos e funções saem, a view volta a ser a da 0073 (saldo do CD, com o dono,
-- sem security_invoker), a ordem volta a CD=1, Depósito=2, Loja=3 e a
-- varejo_preparar_empresa volta ao corpo da 0078.
-- NÃO volta: os movimentos 'ajuste' que o alinhamento gravou (stock_movements é imutável)
-- e as linhas de saldo por local criadas na Loja. O aviso abaixo mostra quantos são.

begin;

do $$
declare v_qtd bigint;
begin
  select count(*) into v_qtd from public.stock_movements
   where notes in ('0079: alinhado com o estoque por local', 'cadastro: estoque por local');
  if v_qtd > 0 then
    raise notice 'ROLLBACK 0079: % movimento(s) de ajuste gravados pela 0079 ficam no ledger', v_qtd;
  end if;
end;
$$;

drop trigger if exists trg_stock_movements_espelho_local on public.stock_movements;
drop trigger if exists trg_item_stock_by_location_ledger on public.item_stock_by_location;
drop function if exists public.estoque_local_aplicar_movimento();
drop function if exists public.estoque_local_para_ledger();

create or replace view public.item_stock_cd_public as
  select l.tenant_id, s.item_id, s.stock_on_hand
    from public.item_stock_by_location s
    join public.stock_locations l on l.id = s.location_id
    join public.catalog_items ci on ci.id = s.item_id and ci.tenant_id = l.tenant_id
   where l.tipo = 'cd'
     and l.active
     and ci.active;
alter view public.item_stock_cd_public reset (security_invoker);

comment on view public.item_stock_cd_public is
  'Saldo do CD por item ativo, com tenant_id. Substitui a view da NDP que fixava a empresa 00000000-...-0001.';

revoke all on table public.item_stock_cd_public from anon, authenticated;
grant select on table public.item_stock_cd_public to anon, authenticated;
grant all on table public.item_stock_cd_public to service_role;

update public.stock_locations
   set priority = case code when 'cd' then 1 when 'deposito' then 2 when 'loja' then 3 else priority end
 where code in ('loja', 'deposito', 'cd');

comment on column public.stock_locations.priority is
  'Ordem de consumo quando a venda não tem origem física (ex.: web): menor número primeiro.';

-- varejo_preparar_empresa com o corpo da 0078 (locais CD=1, Depósito=2, Loja=3)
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

commit;
