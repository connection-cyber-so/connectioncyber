-- PROJETO: connectioncyber-staging
-- AMBIENTE: TESTE
-- BANCO: ozvylnaipubrmaadikvk
-- ABRIR EM: https://supabase.com/dashboard/project/ozvylnaipubrmaadikvk/sql/new
--
-- M56 G1: SO LEITURA. Nao grava nada.
-- Mostra, para as 2 contas de teste, o que cada uma ja tem de acesso a Mania de Modas:
--   cadastro em public.users, vinculo em erp_tenant_memberships, papeis do ERP (erp_roles)
--   e papel no espelho (varejo_profiles).
-- A vitrine de hoje libera /pdv, /financeiro etc. pela funcao storefront_has_permission,
-- que confere os papeis do ERP; o varejo_profiles so passa a valer na G2.
-- Resultado esperado: 2 linhas, uma por e-mail.

select
  u.email,
  u.id as user_id,
  pu.ativo as cadastro_users_ativo,
  m.status as vinculo_status,
  m.starts_at as vinculo_inicio,
  m.ends_at as vinculo_fim,
  (select string_agg(r.key || case when r.active then '' else ' (inativo)' end, ', ' order by r.key)
     from public.erp_membership_roles mr
     join public.erp_roles r on r.tenant_id = mr.tenant_id and r.id = mr.role_id
    where mr.tenant_id = m.tenant_id and mr.membership_id = m.id) as papeis_erp,
  (select count(*)
     from public.erp_membership_roles mr
     join public.erp_role_permissions rp on rp.tenant_id = mr.tenant_id and rp.role_id = mr.role_id
    where mr.tenant_id = m.tenant_id and mr.membership_id = m.id) as permissoes_erp,
  vp.role as papel_espelho,
  vp.status as status_espelho
from auth.users u
left join public.users pu on pu.id = u.id
left join public.erp_tenant_memberships m
  on m.user_id = u.id and m.tenant_id = '7f2f05c7-94a0-42dc-bcfc-7b3105c391e3'
left join public.varejo_profiles vp
  on vp.user_id = u.id and vp.tenant_id = '7f2f05c7-94a0-42dc-bcfc-7b3105c391e3'
where u.email in ('admin@maniademoda.com.br', 'maniademodacc@gmail.com')
order by u.email;
