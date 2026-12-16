-- PROJETO: connectioncyber-staging
-- AMBIENTE: TESTE
-- BANCO: ozvylnaipubrmaadikvk
-- ABRIR EM: https://supabase.com/dashboard/project/ozvylnaipubrmaadikvk/sql/new
--
-- M56 G2: da a conta de validacao maniademodacc@gmail.com o papel "master" na Mania de Modas
-- (tabela varejo_profiles do espelho, migration 0072).
-- Motivo: desde a G2 a vitrine libera o painel so pelo varejo_profiles; o papel "owner" do ERP
-- (erp_tenant_memberships / erp_roles) nao abre mais /crm, /pdv, /financeiro etc.
-- Travas: so grava se o e-mail existir em auth.users e se a empresa tiver "mania" no nome ou slug.
-- Pode rodar de novo: a 2a vez nao duplica (devolve a linha que ja existe).
-- Resultado esperado: 1 linha com email, role = master, status = ativo, o nome da empresa
-- e situacao = "criado agora" (ou "ja existia" se rodar de novo).

with alvo as (
  select u.id as user_id, u.email, t.id as tenant_id, t.nome as empresa
    from auth.users u
    cross join public.tenants t
   where u.email = 'maniademodacc@gmail.com'
     and t.id = '7f2f05c7-94a0-42dc-bcfc-7b3105c391e3'
     and (t.nome ilike '%mania%' or t.slug ilike '%mania%')
),
gravado as (
  insert into public.varejo_profiles (tenant_id, user_id, email, full_name, role, status)
  select tenant_id, user_id, email, 'Conta de validacao Mania de Modas (teste)', 'master', 'ativo'
    from alvo
  on conflict (tenant_id, user_id) do nothing
  returning tenant_id, user_id
)
select a.email, coalesce(vp.role, 'master') as role, coalesce(vp.status, 'ativo') as status, a.empresa,
       case when g.user_id is not null then 'criado agora' else 'ja existia' end as situacao
  from alvo a
  left join gravado g on g.user_id = a.user_id
  left join public.varejo_profiles vp on vp.tenant_id = a.tenant_id and vp.user_id = a.user_id;
