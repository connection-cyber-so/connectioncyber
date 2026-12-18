-- PROJETO: connectioncyber-staging
-- AMBIENTE: TESTE
-- BANCO: ozvylnaipubrmaadikvk
-- ABRIR EM: https://supabase.com/dashboard/project/ozvylnaipubrmaadikvk/sql/new
--
-- M56 G2: nome exibido na loja = "Mania de Moda" (decisao do Joaquim, 16/12/2026,
-- igual ao logo e ao Instagram). Grava branding_tokens.marca.nome.
-- NAO muda tenant_company.fantasia ("MANIA DE MODAS", do cartao CNPJ), que vai na NF-e.
-- So acrescenta a chave "nome" dentro de "marca"; logo, WhatsApp e redes ficam iguais.
-- Devolve 1 linha (a linha gravada).

update public.tenant_branding b
   set branding_tokens = b.branding_tokens
         || jsonb_build_object('marca',
              coalesce(b.branding_tokens->'marca', '{}'::jsonb)
              || jsonb_build_object('nome', 'Mania de Moda')),
       updated_at = now()
  from public.tenants t
 where b.tenant_id = t.id
   and t.id = '7f2f05c7-94a0-42dc-bcfc-7b3105c391e3'
   and (t.nome ilike '%mania%' or t.slug ilike '%mania%')
returning b.tenant_id,
          b.branding_tokens->'marca'->>'nome' as nome_loja,
          b.branding_tokens->'marca'->>'logo_url' as logo,
          b.branding_tokens->'marca'->>'whatsapp' as whatsapp;
