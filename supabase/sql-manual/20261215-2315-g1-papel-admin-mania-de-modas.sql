-- PROJETO: connectioncyber-staging
-- AMBIENTE: TESTE
-- BANCO: ozvylnaipubrmaadikvk
-- ABRIR EM: https://supabase.com/dashboard/project/ozvylnaipubrmaadikvk/sql/new
--
-- M56 G1: da ao usuario de teste admin@maniademoda.com.br o papel "master" na Mania de Modas
-- (tabela varejo_profiles do espelho, migration 0072).
-- Usuario criado pelo Joaquim no painel de login em 15/12/2026 23:14 (id 9f8d4fe1-...).
-- Travas: so grava se o id E o e-mail do usuario baterem, e se a empresa tiver "mania" no nome ou slug.
-- Pode rodar de novo: a 2a vez nao duplica (devolve a linha que ja existe).
-- Resultado esperado: 1 linha com email, role = master, status = ativo e o nome da empresa.

with alvo as (
  select u.id as user_id, u.email, t.id as tenant_id, t.nome as empresa
    from auth.users u
    cross join public.tenants t
   where u.id = '9f8d4fe1-f2f7-4218-acf7-adce62aff38f'
     and u.email = 'admin@maniademoda.com.br'
     and t.id = '7f2f05c7-94a0-42dc-bcfc-7b3105c391e3'
     and (t.nome ilike '%mania%' or t.slug ilike '%mania%')
),
gravado as (
  insert into public.varejo_profiles (tenant_id, user_id, email, full_name, role, status)
  select tenant_id, user_id, email, 'Administrador Mania de Modas (teste)', 'master', 'ativo'
    from alvo
  on conflict (tenant_id, user_id) do nothing
  returning tenant_id, user_id
)
select a.email, coalesce(vp.role, 'master') as role, coalesce(vp.status, 'ativo') as status, a.empresa,
       case when g.user_id is not null then 'criado agora' else 'ja existia' end as situacao
  from alvo a
  left join gravado g on g.user_id = a.user_id
  left join public.varejo_profiles vp on vp.tenant_id = a.tenant_id and vp.user_id = a.user_id;
