-- VERIFICAÇÃO PÓS-APLICAÇÃO 0072 · M56-G1 · Espelho NDP: clientes e usuários
-- Somente leitura. Cada linha deve sair com ok = true.

with esperadas(nome) as (
  values ('varejo_profiles'), ('varejo_numeracao'), ('customers'), ('campaigns'), ('addresses'),
         ('audit_log'), ('sellers'), ('corporate_accounts'), ('corporate_buyers')
)
select 'tabela ' || e.nome || ' existe com RLS' as checagem,
       coalesce(c.relrowsecurity, false) as ok
  from esperadas e
  left join pg_class c
    on c.relname = e.nome
   and c.relnamespace = 'public'::regnamespace
   and c.relkind = 'r'

union all
select 'toda tabela da 0072 tem tenant_id not null com FK para tenants',
       count(*) = 9
  from pg_constraint k
  join pg_class c on c.oid = k.conrelid
 where c.relnamespace = 'public'::regnamespace
   and c.relname in ('varejo_profiles', 'varejo_numeracao', 'customers', 'campaigns', 'addresses',
                     'audit_log', 'sellers', 'corporate_accounts', 'corporate_buyers')
   and k.contype = 'f'
   and k.confrelid = 'public.tenants'::regclass

union all
select 'unicidades por empresa (4.3)',
       count(*) = 3
  from pg_constraint
 where conname in ('varejo_profiles_tenant_user_key', 'customers_tenant_auth_user_key',
                   'corporate_buyers_tenant_auth_user_key')

union all
select 'anon sem privilégio nas tabelas da 0072',
       not exists (
         select 1 from information_schema.role_table_grants
          where grantee = 'anon' and table_schema = 'public'
            and table_name in ('varejo_profiles', 'varejo_numeracao', 'customers', 'campaigns', 'addresses',
                               'audit_log', 'sellers', 'corporate_accounts', 'corporate_buyers'))

union all
select 'varejo_proximo_numero só para service_role',
       has_function_privilege('service_role', 'public.varejo_proximo_numero(uuid, text)', 'execute')
       and not has_function_privilege('authenticated', 'public.varejo_proximo_numero(uuid, text)', 'execute')
       and not has_function_privilege('anon', 'public.varejo_proximo_numero(uuid, text)', 'execute')

union all
select 'policies de equipe usam varejo_tem_papel (compara a empresa)',
       count(*) = 5
  from pg_policies
 where schemaname = 'public'
   and tablename in ('varejo_profiles', 'audit_log', 'sellers', 'corporate_accounts', 'corporate_buyers')
   and qual like '%varejo_tem_papel%'

union all
select 'nenhuma policy da 0072 lê public.profiles',
       not exists (
         select 1 from pg_policies
          where schemaname = 'public'
            and tablename in ('varejo_profiles', 'varejo_numeracao', 'customers', 'campaigns', 'addresses',
                              'audit_log', 'sellers', 'corporate_accounts', 'corporate_buyers')
            and qual ~ '\mprofiles\M')
order by 1;
