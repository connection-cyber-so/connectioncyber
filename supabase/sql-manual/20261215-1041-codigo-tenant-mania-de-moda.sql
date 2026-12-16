-- PROJETO: connectioncyber-staging
-- AMBIENTE: TESTE
-- BANCO: ozvylnaipubrmaadikvk
-- ABRIR EM: https://supabase.com/dashboard/project/ozvylnaipubrmaadikvk/sql/new

-- So leitura: mostra o codigo (id) da empresa Mania de Moda(s) no banco TESTE.
-- Nao altera nada.
select id, nome, slug, dominio, ativo
from public.tenants
where slug ilike '%mania%'
   or nome ilike '%mania%'
   or dominio ilike '%mania%';
