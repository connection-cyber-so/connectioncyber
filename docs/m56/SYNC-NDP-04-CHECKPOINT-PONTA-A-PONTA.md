# Checkpoint: vazamento da vitrine + sincronização NDP → ConnectionCyber nº 04 (ponta a ponta)

Aprovado pelo Joaquim em 22/12/2026: "ok ponta a ponta (corrigir antes a vitrine que lista produtos de outras empresas e trazer agora o feed do Meta)". Decisões A = sim e B = sim. Ramo `feat/m56-piloto-mania-de-modas`, base `4f1c65f` (G3 e opção 1 com commit e push).

Origem (só leitura): `F:\newproject\nuvem-de-papel\nuvem-de-papel-staging`, ref `origin/staging`. Marco anterior `f63ad15` / migrations até `0064`. Alvo `cf17b1f` (21/12/2026): 5 commits + 5 merges, sem migration.

## Decisões que valem para este escopo
- A: corrigir antes o vazamento da vitrine (a lista parte de `item_prices`, que não tem `tenant_id` e fica fora do escopo automático; a RLS pública libera o varejo de toda empresa). No Supabase local, um visitante vê 6 preços da empresa A e 1 da B.
- B: trazer o feed do Meta agora, adaptado: marca da empresa (`getMarca()`), título com cor e tamanho, colunas `color` e `size`. Só terá uso quando existir o projeto Vercel `connectioncyber-vitrine` (D20).
- Regras de sempre: `NUVEM_DE_PAPEL_TENANT_ID` → empresa do endereço; textos e cores da NDP → marca; `products.ts` é arquivo divergente (juntar à mão, manter tamanho e fotos 1 a 5).

## Escopo aprovado (passos AUTO)
1. Vazamento: filtro pela empresa em toda consulta pública da vitrine que parte de tabela sem `tenant_id`; teste unitário e e2e "a vitrine da A não lista produto da B".
2. SYNC-NDP-04: os 5 commits em `apps/storefront/src`, com os ajustes acima.
3. type-check, `npm test`, lint, build, e2e local; relatório `RELATORIO-M56-SYNC-NDP-04.md`; marco `NDP-BASE.md` → `cf17b1f` / `0064`; G3 marcada CONCLUÍDA no STATUS-MESTRE (md e html) e no relatório da G3.

## Paro aqui (JOAQUIM)
- Conferir as telas no navegador.
- "commit local", "push".

## Fora do escopo (parar e chamar o Joaquim)
- Escrita em banco remoto, push, deploy, credencial, escrita na pasta da NDP, migration nova.

## Regras de parada
- Teste que falhar 3 vezes; resultado diferente do aprovado; algo fora do escopo.

## Andamento
| Passo | Situação | Evidência |
|---|---|---|
| 0 backup | feito (22/12) | `H:\backup\connectioncyber\20261222-2248-m56-sync-ndp-04-inicio` (bundle + `SHA256SUMS.txt`, bundle `3e944363…ee27`) |
| 1 vazamento V1 | feito (22/12) | filtro `catalog_items.tenant_id` em `lib/products.ts`; `tests/vitrine-empresa.test.mjs`; e2e 35/35 com 6 V1; mutação sem o filtro 31/35 |
| 2 SYNC-NDP-04 | feito (22/12) | 5 commits (2 IGUAL, 3 AJUSTE); patch com `--reject` e 2 trechos à mão (`.rej` guardados no scratchpad); logo da NDP → `useMarca()`; feed do Meta em `lib/feed-meta.ts` + rota |
| 3 testes e documentos | feito (22/12) | tsc 0 erro; `npm test` 38/38; lint 0 erro; build ok; e2e 35/35; feed A só da A, B só da B; `RELATORIO-M56-SYNC-NDP-04.md`; `NDP-BASE.md` → `cf17b1f`; STATUS-MESTRE (md e html) e relatório da G3 |
| JOAQUIM | pendente | telas; "commit local"; "push" |
