-- VERIFICAÇÃO PÓS-APLICAÇÃO 0078 · M56-G1 · Espelho NDP: preparar empresa
-- Somente leitura. Cada linha deve sair com ok = true.

with f as (
  select p.*
    from pg_proc p
   where p.oid = to_regprocedure('public.varejo_preparar_empresa(uuid)')
)
select 'varejo_preparar_empresa(uuid) existe e devolve jsonb' as checagem,
       exists (select 1 from f where prorettype = 'jsonb'::regtype) as ok

union all
select 'security definer e search_path vazio',
       exists (select 1 from f where prosecdef and proconfig @> array['search_path=""'])

union all
select 'anon e authenticated não executam; service_role executa',
       not has_function_privilege('anon', 'public.varejo_preparar_empresa(uuid)', 'execute')
       and not has_function_privilege('authenticated', 'public.varejo_preparar_empresa(uuid)', 'execute')
       and has_function_privilege('service_role', 'public.varejo_preparar_empresa(uuid)', 'execute')

union all
select 'PUBLIC não executa',
       not exists (select 1 from f, aclexplode(coalesce(f.proacl, acldefault('f', f.proowner))) a
                    where a.grantee = 0 and a.privilege_type = 'EXECUTE')

union all
select 'sem texto nem empresa fixa da NDP no corpo',
       exists (select 1 from f
                where prosrc not ilike '%nuvem%'
                  and prosrc not ilike '%papel%'
                  and prosrc not like '%00000000-0000-0000-0000-000000000001%'
                  and prosrc not like '%eeeeeeee-%')

union all
select 'não cria grupos nem setores (4.6)',
       exists (select 1 from f where prosrc not ilike '%catalog_grupos%' and prosrc not ilike '%catalog_setores%')

union all
select 'recusa empresa nula (EMPRESA_OBRIGATORIA)',
       exists (select 1 from f where prosrc like '%EMPRESA_OBRIGATORIA%' and prosrc like '%EMPRESA_INEXISTENTE%')

union all
select '6 cargas idempotentes (on conflict do nothing)',
       exists (select 1 from f
                where (length(prosrc) - length(replace(prosrc, 'on conflict', ''))) / length('on conflict') >= 6)

union all
select 'comentário da função gravado',
       obj_description(to_regprocedure('public.varejo_preparar_empresa(uuid)'), 'pg_proc') is not null;
