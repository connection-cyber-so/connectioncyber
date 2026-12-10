-- VERIFICAÇÃO PÓS-APLICAÇÃO 0070 · M55 · Loja ConnectionCyber
-- Somente leitura. Esperado: todas as linhas com resultado = 'OK'.

with tabelas as (
  select c.relname, c.relrowsecurity
  from pg_class c join pg_namespace n on n.oid = c.relnamespace
  where n.nspname = 'public' and c.relkind = 'r' and c.relname like 'loja\_%'
),
funcoes as (
  select p.proname, p.prosecdef, p.proconfig
  from pg_proc p join pg_namespace n on n.oid = p.pronamespace
  where n.nspname = 'public' and p.proname like 'loja\_%'
)
select '1. cinco tabelas loja_*' as checagem,
       case when (select count(*) from tabelas) = 5 then 'OK' else 'FALHOU: ' || (select count(*) from tabelas) end as resultado
union all
select '2. RLS ligado nas cinco',
       case when not exists (select 1 from tabelas where not relrowsecurity) then 'OK' else 'FALHOU' end
union all
select '3. oito funções loja_* com search_path vazio',
       case when (select count(*) from funcoes) = 8
             and not exists (select 1 from funcoes where coalesce(proconfig, '{}') <> array['search_path=""'])
            then 'OK' else 'FALHOU' end
union all
select '4. anon sem acesso às tabelas',
       case when not exists (
         select 1 from tabelas t
         where has_table_privilege('anon', 'public.' || t.relname, 'select,insert,update,delete')
       ) then 'OK' else 'FALHOU' end
union all
select '5. cliente não lê webhooks nem auditoria',
       case when not has_table_privilege('authenticated', 'public.loja_webhook_events', 'select')
             and not has_table_privilege('authenticated', 'public.loja_audit_logs', 'select')
            then 'OK' else 'FALHOU' end
union all
select '6. cliente não chama função de servidor',
       case when not has_function_privilege('authenticated', 'public.loja_registrar_pagamento(text,text,text,int,timestamptz)', 'execute')
             and not has_function_privilege('authenticated', 'public.loja_conceder_acesso(uuid,text,text,uuid,timestamptz,text,uuid)', 'execute')
            then 'OK' else 'FALHOU' end
union all
select '7. teste não deixou resíduo',
       case when (select count(*) from public.loja_subscriptions) = 0
             and (select count(*) from public.loja_payments) = 0
             and (select count(*) from public.loja_entitlements) = 0
             and not exists (select 1 from auth.users where email like 'm55-%@example.invalid')
            then 'OK' else 'FALHOU' end;
