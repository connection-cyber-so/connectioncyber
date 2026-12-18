-- PROJETO: connectioncyber-staging
-- AMBIENTE: TESTE
-- BANCO: ozvylnaipubrmaadikvk
-- ABRIR EM: https://supabase.com/dashboard/project/ozvylnaipubrmaadikvk/sql/new
--
-- M56 G2: marca da Mania de Modas em tenant_branding.branding_tokens.marca.
-- Fontes:
--   logo: C:\Users\joaqu\Downloads\mania de modas\logos\logo1.jpeg (recortado,
--         gravado em apps/storefront/public/marcas/maniademodas/logo.jpg)
--   instagram, whatsapp, frase e subtitulo: perfil https://www.instagram.com/mdmoda_/
-- So troca as chaves abaixo dentro de "marca"; o resto dos tokens fica igual.
-- Devolve 1 linha (a linha gravada).

insert into public.tenant_branding (tenant_id, branding_tokens)
select t.id,
       jsonb_build_object('marca', jsonb_build_object(
         'logo_url', '/marcas/maniademodas/logo.jpg',
         'slogan', 'Tudo em um só lugar',
         'subtitulo', 'Looks, calçados e acessórios',
         'whatsapp', '5511942967031',
         'redes', jsonb_build_object('instagram', 'https://www.instagram.com/mdmoda_/')
       ))
from public.tenants t
where t.id = '7f2f05c7-94a0-42dc-bcfc-7b3105c391e3'
  and (t.nome ilike '%mania%' or t.slug ilike '%mania%')
on conflict (tenant_id) do update
  set branding_tokens = public.tenant_branding.branding_tokens
        || jsonb_build_object('marca',
             coalesce(public.tenant_branding.branding_tokens->'marca', '{}'::jsonb)
             || (excluded.branding_tokens->'marca')),
      updated_at = now()
returning tenant_id,
          branding_tokens->'marca'->>'logo_url' as logo,
          branding_tokens->'marca'->>'whatsapp' as whatsapp,
          branding_tokens->'marca'->'redes'->>'instagram' as instagram,
          branding_tokens->'marca'->>'slogan' as slogan;
