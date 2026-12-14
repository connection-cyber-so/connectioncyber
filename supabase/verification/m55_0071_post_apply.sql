-- Verificação pós-aplicação da 0071 (M55-G3). Somente leitura.
-- Esperado: todas as linhas com resultado = OK.
select checagem, case when ok then 'OK' else 'FALHOU' end as resultado
from (
  select 1 as n, '1 · 4 tabelas cc_fin_' as checagem,
    (select count(*) from pg_class c join pg_namespace s on s.oid = c.relnamespace
      where s.nspname = 'public' and c.relkind = 'r' and c.relname in
      ('cc_fin_contratos','cc_fin_contrato_valores','cc_fin_titulos','cc_fin_eventos')) = 4 as ok
  union all
  select 2, '2 · RLS ligada nas 4',
    not exists (select 1 from pg_class c join pg_namespace s on s.oid = c.relnamespace
      where s.nspname = 'public' and c.relname like 'cc\_fin\_%' and c.relkind = 'r' and not c.relrowsecurity)
  union all
  select 3, '3 · 11 funções com search_path vazio',
    (select count(*) from pg_proc p join pg_namespace s on s.oid = p.pronamespace
      where s.nspname = 'public' and (p.proname like 'cc\_%' or p.proname like 'loja\_painel\_%')
        and p.proconfig = array['search_path=""']) = 11
  union all
  select 4, '4 · anon sem acesso às tabelas',
    not exists (select 1 from information_schema.role_table_grants
      where grantee = 'anon' and table_schema = 'public' and table_name like 'cc\_fin\_%')
  union all
  select 5, '5 · authenticated sem UPDATE em títulos e sem escrita em eventos',
    not has_table_privilege('authenticated', 'public.cc_fin_titulos', 'UPDATE')
    and not has_table_privilege('authenticated', 'public.cc_fin_titulos', 'DELETE')
    and not has_table_privilege('authenticated', 'public.cc_fin_eventos', 'INSERT')
  union all
  select 6, '6 · anon sem execute nas funções de escrita e painel',
    not has_function_privilege('anon', 'public.cc_fin_baixar_titulo(uuid, date, int, text)', 'EXECUTE')
    and not has_function_privilege('anon', 'public.cc_fin_gerar_titulos(date)', 'EXECUTE')
    and not has_function_privilege('anon', 'public.loja_painel_assinaturas()', 'EXECUTE')
  union all
  select 7, '7 · vencimento dia 21/02/2027 (domingo) cai em 22/02',
    public.cc_vencimento(date '2027-02-01', 21) = date '2027-02-22'
) t
order by n;
