-- PROJETO: connectioncyber-staging
-- AMBIENTE: TESTE
-- BANCO: ozvylnaipubrmaadikvk
-- ABRIR EM: https://supabase.com/dashboard/project/ozvylnaipubrmaadikvk/sql/new
--
-- M56 G1, item 6 do handoff: prepara a empresa Mania de Modas no espelho NDP (migration 0078).
-- Rodar DEPOIS do arquivo 20261215-2157-g1-espelho-ndp.sql (ja rodado em 15/12, 7 de 7 sem falha).
-- Cria so a configuracao inicial da empresa: plano de contas (60), centros de custo (4),
-- locais de estoque (cd, deposito, loja), 3 planos do clube INATIVOS, 5 reguas de cobranca,
-- 3 regras de carrinho abandonado, configuracao de marketing e o cliente balcao.
-- Nao cria produto, pedido, cliente real nem dado ficticio.
-- Trava: so roda se o codigo for de uma empresa com "mania" no nome ou no slug.
-- Pode rodar de novo: a 2a vez nao cria nada (todas as contagens voltam 0).
-- Resultado esperado: 1 linha com nome, slug e "resultado" (jsonb com as contagens criadas).

select t.nome,
       t.slug,
       public.varejo_preparar_empresa(t.id) as resultado
  from public.tenants t
 where t.id = '7f2f05c7-94a0-42dc-bcfc-7b3105c391e3'
   and (t.nome ilike '%mania%' or t.slug ilike '%mania%');
