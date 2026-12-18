-- PROJETO: connectioncyber-staging
-- AMBIENTE: TESTE
-- BANCO: ozvylnaipubrmaadikvk
-- ABRIR EM: https://supabase.com/dashboard/project/ozvylnaipubrmaadikvk/sql/new
--
-- So leitura. Confere se 20261216-1645-g2-dados-empresa-mania.sql gravou.
-- (Aquele SQL respondeu "No rows returned" porque a consulta final do mesmo
-- comando nao enxerga a linha inserida no CTE.)
-- Sempre devolve 1 linha: empresa encontrada? dados gravados?

select
  t.id   as empresa_id,
  t.nome as empresa,
  t.slug,
  c.razao_social,
  c.cnpj,
  c.email,
  c.telefone,
  c.endereco->>'cidade' as cidade,
  case
    when t.id is null then 'EMPRESA NAO ENCONTRADA'
    when c.tenant_id is null then 'SEM DADOS: nao gravou'
    else 'gravado'
  end as situacao
from (select 1) um
left join public.tenants t on t.id = '7f2f05c7-94a0-42dc-bcfc-7b3105c391e3'
left join public.tenant_company c on c.tenant_id = t.id;
