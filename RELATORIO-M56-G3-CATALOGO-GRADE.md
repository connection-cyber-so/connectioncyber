# RELATÓRIO M56-G3 — Catálogo com grade e fotos (Mania de Moda)

Situação: **GATE_CONCLUIDO (19/12/2026)**. Telas conferidas pelo Joaquim; commit `0e7e89f` (G3) e `4f1c65f` (opção 1: banco que diverge da NDP registrado e vigiado), com push em 19/12. Atualizado em 22/12/2026, na SYNC-NDP-04.
Escopo aprovado em 19/12: "aprovado 1A 2A" (lista de tamanhos em `branding_tokens`, sem migration; página com 2 seletores).
Ramo: `feat/m56-piloto-mania-de-modas` (último commit `49efb0a`, com push).
Marco NDP: `f63ad15` / `0064`; `m56-ndp-diff` com 0 commits novos em 19/12 (não precisa de sincronização antes da G3).
Levantamento: `docs/m56/G3-LEVANTAMENTO.md`. Checkpoint: `docs/m56/G3-CHECKPOINT-PONTA-A-PONTA.md`.

## 1. Escopo proposto

Base: plano v0.3 (hub) e as decisões D21, D22 e D24, já tomadas. O que é igual à NDP vale como aprovado (frase do Joaquim, 19/12: "já está aprovado no projeto original NDP"). O que é só da M56 está marcado.

| # | Entrega | Igual à NDP? |
|---|---|---|
| E1 | Campo **Tamanho** no cadastro do produto e da variante, com a lista da empresa (padrão P, M, G, GG, XG) | Não, é a D22 |
| E2 | Lista de tamanhos editável por empresa, gravada em `tenant_branding.branding_tokens.grade.tamanhos`. **Sem migration** | Não, é a D22 |
| E3 | Conferir a grade ao salvar: a mesma cor com o mesmo tamanho não repete no grupo (mesma regra da NDP, com o tamanho a mais) | Regra da NDP + D22 |
| E4 | Página do produto com 2 seletores (Cor e Tamanho). Combinação sem estoque fica apagada; preço e estoque são da combinação; o link `?v=SKU` continua. Produto sem tamanho fica como hoje (igual à NDP) | Não, é a D22 |
| E5 | Rótulo "Azul · M" no card, no carrinho e no pedido | Não, é a D22 |
| E6 | Envio de fotos no painel: capa + 5 (JPG, PNG ou WEBP, até 2 MB), em `produtos/<tenant_id>/<item_id>/`, gravando `item_images`. A galeria da vitrine passa a mostrar 6 fotos | Não, é a D21 (a NDP só tem o script de importação) |
| E7 | e2e da grade (adaptado do `e2e/grade.cjs` da NDP) contra o **banco local no Docker**, com 2 empresas | Adaptação |

Fora da G3:
- produtos fictícios no TESTE (é a G4);
- tema com as cores do guia (depois da G3, decisão de 16/12);
- importação do SICnet (G8);
- checkout e estoque baixando na venda (G5);
- achados A1 e A2 do levantamento (baixos; ficam registrados). O A3 (busca da grade com `.or` montado com o SKU) foi corrigido em `getPaginaProduto`: agora são 2 consultas com `.eq`.

## 2. Riscos

| Risco | Gravidade | Tratamento |
|---|---|---|
| Os seletores de cor e tamanho afastam a página do produto da NDP; a próxima sincronização terá conflito nesse arquivo | médio | Isolar o seletor num componente novo (`SeletorGrade`), com a página da NDP mexendo o mínimo; anotar no `NDP-BASE.md` como arquivo divergente |
| Repetição de cor com tamanho só é barrada no app (no banco não há índice único) | baixo | Igual à NDP para a cor. Índice único no banco fica para uma migration futura, se o Joaquim quiser |
| Upload de foto com a chave de serviço sai da RLS do bucket | médio | O caminho é montado no servidor a partir de `getCurrentTenantId()` e de um `item_id` conferido na empresa; o papel do usuário (`varejo_profiles`) é checado antes; tipo e tamanho são validados; teste no e2e |
| `item_stock_by_location` aceita um local de outra empresa (achado A4) | médio | O e2e cobre; a trava no banco fica para depois, com decisão |
| O e2e local não prova o TESTE | baixo | Depois da G3, a G4 põe produtos fictícios no TESTE e o Joaquim confere |

## 3. Critérios de aceite

1. No painel (`/configuracoes/cadastro`), a equipe cria um produto principal e 4 variantes (2 cores × 2 tamanhos), cada uma com SKU, preço e estoque. Repetir cor com tamanho é recusado com uma mensagem clara.
2. Na vitrine (`/produtos`), aparece 1 card com "4 modelos" e o menor preço.
3. Na página do produto, escolher cor e tamanho mostra o preço e o estoque daquela combinação; a combinação com estoque 0 fica apagada; `?v=SKU` abre já selecionado.
4. No painel, a capa e mais 5 fotos sobem e aparecem na vitrine na ordem certa; um arquivo acima de 2 MB ou fora de JPG/PNG/WEBP é recusado.
5. Com 2 empresas no mesmo banco, a empresa B não vê nem altera o produto, as fotos e a lista de tamanhos da A (e2e).
6. A vitrine passa em `tsc`, `npm test`, lint (0 erros) e `build`, e o e2e da grade roda verde no banco local.
7. Produto sem tamanho (modelo atual da NDP) continua igual.

## 4. Passos

| # | Passo | Quem | Tempo |
|---|---|---|---|
| 1 | Levantamento | AUTO | feito |
| 2 | Escopo, risco e critérios (este relatório) | AUTO | feito |
| 3 | Aprovar o escopo (E1 a E7) e as 2 escolhas abaixo | **JOAQUIM** | feito: "aprovado 1A 2A" |
| 4 | Codar E1 a E6 + testes unitários | AUTO | feito |
| 5 | e2e E7 no Docker com 2 empresas, mais tsc, lint e build | AUTO | feito: 29/29 |
| 6 | Conferir no localhost (Mania) com o banco local; STATUS-MESTRE e relatório | AUTO | feito |
| 7 | Conferir as telas, "commit local" e "push" | **JOAQUIM** | feito em 19/12: `0e7e89f`, `4f1c65f`, push |

Não há SQL para o TESTE nesta fase (E2 usa coluna que já existe).

## 5. Escolhas do Joaquim (passo 3, aprovadas em 19/12: 1A e 2A)

1. **Lista de tamanhos** em `branding_tokens` (sem migration, recomendado) **ou** numa tabela nova (migration `0081`, você roda no TESTE)?
2. **Página do produto:** 2 seletores, Cor e Tamanho (recomendado, D22) **ou** 1 seletor só com "Azul · M" (igual à NDP, sem código novo na página)?

## 6. Evidências

- Backup: `H:\backup\connectioncyber\20261219-0813-m56-g3-inicio` (bundle `2665e72c…2466`, `SHA256SUMS.txt`).
- `node scripts/m56-ndp-diff.mjs`: 0 commits, 0 migrations, 0 arquivos.
- e2e `apps/storefront/e2e/grade-local.mjs` no Supabase local (Docker, 2 empresas fictícias A e B): **29/29 PASS** em 19/12 (rodada `LZ66L`). Cobre os critérios 1, 2, 3, 4, 5 e 7 e o rótulo do carrinho (E5).
- Ataque testado no e2e: a empresa B troca, no pedido da ação do servidor, o id do próprio produto pelo id do produto da A. Enviar e tirar foto respondem "Produto não encontrado" e as fotos da A ficam iguais.
- `tsc --noEmit` limpo; `npm test` 30/30; lint 0 erros (4 avisos de `<img>`, 2 já existiam); `npm run build` OK (51 páginas).
- Banco local: migrations 0079 e 0080 aplicadas **só no Docker** (`supabase migration up --local`); o TESTE já tinha as duas.
- Supabase local reiniciado em 19/12: o Storage `v1.73.1` dava `42P10` em todo upload (esquema `storage` mais novo que o contêiner). Subiu com `v1.77.5`. Backup antes: `H:\backup\connectioncyber\local-docker-20261219-1301\pg_dumpall.sql` (SHA-256 `4da6cfe3510b7392d636da744fdc1cbff1b034224c1e8abb06bf0386719f4c18`).

## 7. Arquivos

| Arquivo | O que mudou |
|---|---|
| `src/lib/grade.ts` (novo) | Lista de tamanhos, ordem, rótulo "Azul · M", conferência de repetição, montagem dos 2 seletores |
| `src/lib/grade-empresa.ts` (novo) | Lê a lista de tamanhos da empresa (`branding_tokens.grade.tamanhos`) |
| `src/lib/foto-produto.ts` (novo) | Tipo real pelo conteúdo (JPG, PNG, WEBP), limite de 2 MB, posição 0 a 5, caminho `<tenant>/<item>/` |
| `src/components/produtos/SeletorGrade.tsx` (novo) | Seletores Cor e Tamanho da página do produto |
| `src/app/configuracoes/cadastro/actions.ts` | Tamanho no produto, repetição barrada, `salvarTamanhosGrade`, `enviarFotoProduto`, `removerFotoProduto` (arquivo antigo fica no bucket; URL antiga no `audit_log`) |
| `src/components/conta/CadastrosTelaUnica.tsx` | Campo Tamanho, editor dos tamanhos da loja, 6 espaços de foto |
| `src/app/produtos/[sku]/page.tsx`, `src/lib/products.ts`, `GaleriaProduto.tsx` | 2 seletores quando a grade tem tamanho; galeria com 6 fotos; correção do A3 |
| `ProductActions.tsx`, `src/app/checkout/actions.ts` | Nome "Produto (Azul · M)" no carrinho e no pedido |
| `tests/grade.test.mjs`, `tests/foto-produto.test.mjs` (novos) | 11 + 5 testes |
| `e2e/grade-local.mjs` (novo) | e2e da grade; só roda contra `127.0.0.1:54321` |

Arquivos que agora diferem da NDP (anotados em `docs/m56/NDP-BASE.md`): `SeletorGrade.tsx`, `page.tsx` do produto, `products.ts`, `GaleriaProduto.tsx`, `ProductActions.tsx`, `checkout/actions.ts`, `cadastro/actions.ts` e `CadastrosTelaUnica.tsx`.
