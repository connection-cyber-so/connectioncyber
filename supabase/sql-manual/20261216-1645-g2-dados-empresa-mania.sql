-- PROJETO: connectioncyber-staging
-- AMBIENTE: TESTE
-- BANCO: ozvylnaipubrmaadikvk
-- ABRIR EM: https://supabase.com/dashboard/project/ozvylnaipubrmaadikvk/sql/new
--
-- M56 G2: grava os dados da Mania de Modas em tenant_company (a loja le
-- CNPJ, razao social, endereco, e-mail e telefone desta tabela).
-- Fonte: cartao CNPJ em
--   F:\newproject\connectioncyber\connectioncyber-clientes\CNPJs\
--   MARIA DOS REMEDIOS ESTRELA SARMENTO MODAS - nome fantasia-site maniademodas.pdf
--   (emitido 17/08/2026)
-- E-mail: o do cartao (a regra contatos@connectioncyber.com.br vale so para
-- empresa sem e-mail no cartao). IE em branco: nao consta no cartao.
-- Nao sobrescreve: se ja houver linha da Mania, nada muda (situacao = "ja existia").

with alvo as (
  select t.id
  from public.tenants t
  where t.id = '7f2f05c7-94a0-42dc-bcfc-7b3105c391e3'
    and (t.nome ilike '%mania%' or t.slug ilike '%mania%')
),
gravado as (
  insert into public.tenant_company
    (tenant_id, razao_social, fantasia, cnpj, ie, im, regime, email, telefone, endereco, site)
  select
    alvo.id,
    'MARIA DOS REMEDIOS ESTRELA SARMENTO MODAS',
    'MANIA DE MODAS',
    '09050756000110',
    '',
    '',
    'simples',
    'virginalda@ig.com.br',
    '(11) 4342-1726',
    jsonb_build_object(
      'logradouro', 'R Modesto Salera (Jd Thelma)',
      'numero', '49',
      'complemento', '',
      'bairro', 'Alvarenga',
      'cidade', 'Sao Bernardo do Campo',
      'uf', 'SP',
      'cep', '09850730'
    ),
    ''
  from alvo
  on conflict (tenant_id) do nothing
  returning tenant_id
)
select c.razao_social, c.fantasia, c.cnpj, c.email, c.telefone,
       c.endereco->>'cidade' as cidade,
       case when exists (select 1 from gravado) then 'criado agora' else 'ja existia' end as situacao
from public.tenant_company c
join alvo on alvo.id = c.tenant_id;
