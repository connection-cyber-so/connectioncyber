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

begin;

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

commit;
