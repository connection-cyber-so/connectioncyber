-- PROJETO: connectioncyber-staging
-- AMBIENTE: TESTE
-- BANCO: ozvylnaipubrmaadikvk
-- ABRIR EM: https://supabase.com/dashboard/project/ozvylnaipubrmaadikvk/sql/new
--
-- M56 G1, decisao 4.1 do docs\m56\G1-MAPA-ESPELHO.md.
-- SO LEITURA: nao cria, nao altera, nao apaga nada.
-- Devolve uma tabela unica: cada nome do espelho NDP e se ja existe no banco.

with espelho(nome) as (
  values
    ('profiles'), ('varejo_profiles'), ('customers'), ('campaigns'), ('addresses'),
    ('sellers'), ('audit_log'), ('corporate_accounts'), ('corporate_buyers'),
    ('catalog_items'), ('item_images'), ('catalog_grupos'), ('catalog_setores'),
    ('stock_locations'), ('item_stock'), ('stock_movements'), ('tenant_branding'),
    ('caixa_sessions'), ('financial_titles'), ('account_catalog'), ('cost_centers'),
    ('journal_entries'), ('expenses'), ('bank_extratos'),
    ('varejo_orders'), ('varejo_order_items'), ('quote_requests'),
    ('suppliers'), ('purchase_orders'), ('nfe_emissoes'), ('tenant_company'),
    ('sefaz_config'), ('ncm_referencia'),
    ('entregas'), ('freight_tabelas'), ('marketplace_channels'), ('email_messages'),
    ('cobranca_reguas'), ('cart_recovery_rules'), ('marketing_config'),
    ('product_reviews'), ('club_plans'), ('insight_cartas'), ('publications')
)
select
  e.nome,
  case when c.oid is null then 'nao existe' else 'JA EXISTE (' || c.relkind::text || ')' end as situacao,
  (select count(*) from information_schema.columns ic
    where ic.table_schema = 'public' and ic.table_name = e.nome) as colunas
from espelho e
left join pg_class c
  on c.relname = e.nome
 and c.relnamespace = 'public'::regnamespace
union all
select 'bucket ' || b.id, 'JA EXISTE', null
from storage.buckets b
where b.id in ('produtos', 'email-attachments')
order by 2, 1;
