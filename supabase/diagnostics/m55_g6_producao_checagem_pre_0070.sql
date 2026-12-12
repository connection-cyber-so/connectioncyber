-- CHECAGEM M55-G6 · banco de PRODUÇÃO antes da 0070 (loja)
-- Somente leitura: não cria, não altera e não apaga nada.
-- Rodar inteiro no SQL Editor do projeto de produção.
-- Devolve uma tabela só: item, resultado (OK / ATENCAO / FALHA) e detalhe.
-- Esperado: banco na 0049 (0044 a 0049 presentes, 0050 ausente), nenhum objeto loja_*,
-- papel admin existente.

with checagem(ordem, item, ok, detalhe) as (
  select 1, 'Versão do Postgres', true, current_setting('server_version')
  union all
  select 2, 'Tamanho do banco', true, pg_size_pretty(pg_database_size(current_database()))
  union all
  select 3, 'Migrations registradas (supabase_migrations)',
    to_regclass('supabase_migrations.schema_migrations') is not null,
    case when to_regclass('supabase_migrations.schema_migrations') is null
      then 'tabela de controle ausente (migrations aplicadas pelo SQL Editor)'
      else 'última: ' || coalesce((xpath('//v/text()', query_to_xml(
             'select max(version)::text as v from supabase_migrations.schema_migrations',
             false, true, '')))[1]::text, '-')
        || ' · total: ' || coalesce((xpath('//n/text()', query_to_xml(
             'select count(*) as n from supabase_migrations.schema_migrations',
             false, true, '')))[1]::text, '0')
    end
  union all
  select 4, '0001 users / roles / user_roles',
    to_regclass('public.users') is not null
      and to_regclass('public.roles') is not null
      and to_regclass('public.user_roles') is not null,
    'tabelas base usadas pela loja'
  union all
  select 5, '0044 academy_courses', to_regclass('public.academy_courses') is not null, 'tabela'
  union all
  select 6, '0045 handle_new_user + trigger on_auth_user_created',
    to_regprocedure('public.handle_new_user()') is not null
      and exists (select 1 from pg_trigger
                  where tgrelid = 'auth.users'::regclass
                    and tgname = 'on_auth_user_created' and not tgisinternal),
    'cria public.users no cadastro (a loja depende disso)'
  union all
  select 7, '0047 sync_auth_email', to_regprocedure('public.sync_auth_email()') is not null, 'função'
  union all
  select 8, '0048 academy_tenant_courses', to_regclass('public.academy_tenant_courses') is not null, 'tabela'
  union all
  select 9, '0049 academy_sync_links',
    exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
            where n.nspname = 'public' and p.proname = 'academy_sync_links'),
    'função'
  union all
  select 10, '0050 ausente (não deve existir)',
    to_regclass('public.erp_accountant_packages') is null,
    'se FALHA: produção já está além da 0049'
  union all
  select 11, 'Nenhuma tabela loja_*',
    not exists (select 1 from pg_class c join pg_namespace n on n.oid = c.relnamespace
                where n.nspname = 'public' and c.relname like 'loja\_%'),
    'a 0070 cria as tabelas loja_*'
  union all
  select 12, 'Nenhuma função loja_*',
    not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
                where n.nspname = 'public' and p.proname like 'loja\_%'),
    'a 0070 cria as funções loja_*'
  union all
  select 13, 'Papel admin em roles',
    case when to_regclass('public.roles') is null then false
      else coalesce((xpath('//n/text()', query_to_xml(
        'select count(*) as n from public.roles where nome = ''admin''',
        false, true, '')))[1]::text::int, 0) > 0 end,
    'o /loja/admin exige o papel admin'
  union all
  select 14, 'Contas com papel admin', true,
    case when to_regclass('public.user_roles') is null then '-'
      else coalesce((xpath('//n/text()', query_to_xml(
        'select count(distinct ur.user_id) as n from public.user_roles ur
           join public.roles r on r.id = ur.role_id where r.nome = ''admin''',
        false, true, '')))[1]::text, '0') || ' conta(s)' end
  union all
  select 15, 'Contas de login (auth.users)', true,
    (select count(*)::text from auth.users) || ' conta(s)'
  union all
  select 16, 'auth.users sem public.users',
    not exists (select 1 from auth.users u
                where to_regclass('public.users') is not null
                  and not exists (select 1 from public.users w where w.id = u.id)),
    'se ATENCAO: rodar o reparo da 0045 antes do 1º teste da loja'
)
select ordem,
       item,
       case when ok then 'OK'
            when ordem in (3, 16) then 'ATENCAO'
            else 'FALHA' end as resultado,
       detalhe
from checagem
order by ordem;
