# G3 (grade e fotos) — levantamento

Feito em 19/12/2026 (passo 1 do ponta a ponta, `docs/m56/G3-CHECKPOINT-PONTA-A-PONTA.md`). Só leitura: código, migrations, plano v0.3 no hub e NDP `origin/staging` (`f63ad15`). Nenhum dado do banco foi lido.

## 1. O que vale como definição da G3

O texto da G3 no `STATUS-MESTRE-DESENVOLVIMENTO.md` (bloco M56, lista de fases) está **velho**. Ele ainda diz `erp_item_images` e `erp_catalog_items`, que é o plano v0.2. Desde a D15 revista (15/12), a vitrine lê as tabelas do espelho.

A definição que vale é a do plano v0.3, no hub:
`00.07 Roadmap Tecnológico\PLANO-PILOTO-MANIA-DE-MODAS-v0.3-ESPELHO.md`.

| Fase | Entrega | Teste de aceite | Quem | Tempo |
|---|---|---|---|---|
| G3 Grade e fotos | Tamanho na grade (D22: P, M, G, GG, XG); fotos conforme a D21; cadastro da grade no painel | e2e: cadastrar o produto, escolher cor e tamanho na vitrine, ver preço e estoque certos | AUTO | 6 a 10 h |

Decisões já tomadas (v0.3, 15/12):

| Decisão | Conteúdo |
|---|---|
| D21 | Fotos: capa e mais 5 (posições 0 a 5), só no app. |
| D22 | Coluna `tamanho`, igual à `cor`. Cada cor × tamanho tem preço e estoque próprios. Padrão P, M, G, GG, XG, editável por empresa. |
| D24 | Painel de cadastro: as telas da NDP dentro da vitrine, com login de equipe. |
| Grade (18/12) | Modelo `grupo_pai` da NDP (`7a61c65`). Cada variante é um produto com SKU e código de barras próprios. A vitrine mostra 1 card. |

## 2. O que já existe

| Parte | Onde | Situação |
|---|---|---|
| Grade por `grupo_pai` e `cor` | `0073` (`catalog_items`), `lib/products.ts`, `app/produtos/[sku]/page.tsx` | Pronto e igual à NDP. Card único com "N modelos" e seletor "Cor" ou "Modelo". |
| Conferir a grade ao salvar | `app/configuracoes/cadastro/actions.ts` (l. 273 a 340, 764 a 830) | Pronto e igual à NDP (`7a61c65`). |
| Coluna `tamanho` | `0073`: `check` de 1 a 20 caracteres, sem espaço nas pontas | Só no banco. **Nenhuma tela usa.** A NDP não tem tamanho: é delta da M56. |
| Galeria `item_images` | `0073`: `position` de 0 a 5, `unique (item_id, position)`, chave estrangeira na mesma empresa | Banco pronto para capa + 5. |
| Bucket `produtos` | `0073` §10: público para leitura; escrita só em `produtos/<tenant_id>/…` pela equipe da empresa | Pronto. |
| Preço e estoque por SKU | `item_prices`, `item_stock`, `item_stock_by_location` | Prontos. Como cada cor × tamanho é um SKU, preço e estoque por combinação já funcionam no banco. |
| Ferramenta de e2e | `playwright-core` no `package.json` da vitrine | Existe, mas a vitrine não tem nenhum script e2e. A NDP tem `e2e/grade.cjs`, `e2e/produtos.cjs` e `e2e/_vitrine.cjs`. |
| Banco local para teste | Docker com `supabase_db_connectioncyber` | Disponível. As SYNC-01 e 02 já validaram as migrations nele. |

## 3. O que falta (delta da G3)

| # | Falta | Origem | Tamanho |
|---|---|---|---|
| F1 | Campo **Tamanho** no cadastro do produto e da variante (`CadastrosTelaUnica.tsx`, `ProdutoInput`, `salvarProduto`, cópia de modelo) | D22, M56 | médio |
| F2 | Lista de tamanhos da empresa (padrão P, M, G, GG, XG, editável) | D22, M56 | pequeno, se ficar em `tenant_branding.branding_tokens` (jsonb já existente, sem migration) |
| F3 | Conferir a grade com o tamanho: a mesma cor e o mesmo tamanho não podem repetir no mesmo grupo | D22, M56 | pequeno, na regra de salvar que já existe |
| F4 | Página do produto com **dois seletores** (cor e tamanho): combinação sem estoque desabilitada, preço e estoque da combinação escolhida, `?v=SKU` continua valendo | D22, M56 | médio |
| F5 | Rótulo da variante no carrinho, no pedido e no card ("Azul · M") | D22, M56 | pequeno |
| F6 | **Envio de fotos** no painel: capa + 5, JPG/PNG/WEBP até 2 MB, gravando em `produtos/<tenant_id>/<item_id>/…` e em `item_images`. Hoje a galeria do painel é só de leitura; na NDP as fotos só entram pelo script `scripts/importar-jq.cjs` | D21, M56 | médio |
| F7 | A galeria da vitrine mostra até 5 fotos (`GaleriaProduto.tsx`, `slice(0, 5)`); a D21 pede 6 | D21 | pequeno |
| F8 | e2e da grade na vitrine, adaptado do `e2e/grade.cjs` da NDP, rodando contra o banco local (Docker), com 2 empresas | plano v0.3 | médio |

## 4. Achados (fora do delta, registrar)

| # | Gravidade | Achado |
|---|---|---|
| A1 | baixo | Fotos `public/fundos/fundo-*.jpg` da NDP ausentes desde a G2 (vindo da SYNC-NDP-03). |
| A2 | baixo | A foto do cliente (`app/conta/foto-actions.ts`) grava em `produtos/clientes/…` com o cliente admin, fora da pasta da empresa. Não vaza (o bucket já é público), mas mistura empresas na mesma pasta. Igual na NDP. |
| A3 | baixo | `lib/products.ts` (l. 211) monta o filtro `.or(\`sku.eq.${grupo},grupo_pai.eq.${grupo}\`)` com texto do banco. Um SKU com vírgula ou parêntese quebraria o filtro. Só a equipe cadastra SKU, e a consulta continua presa à empresa. Igual na NDP. |
| A4 | médio | Upserts do cadastro com `onConflict` sem `tenant_id` (pendência da G2). Conferido na `0073`: `item_prices` e `item_stock_by_location` não têm `tenant_id` e a chave começa por `item_id` (uuid de um só produto). Não há sobrescrita entre empresas se o `item_id` vier de consulta presa à empresa, e vem. **Lacuna:** `item_stock_by_location` não confere se o `location_id` é da mesma empresa do item (FK simples). Proposta: o e2e F8 testa isso; a trava no banco fica para uma migration futura, com decisão. |
| A5 | baixo | O texto da G3 no STATUS-MESTRE cita `erp_*` (plano v0.2). **Corrigido em 19/12** (passo 6 da G3). |

## 5. Fontes

- `supabase/migrations/0073_m56_espelho_catalogo_estoque.sql` (l. 51 a 91, 203 a 232, 644 a 693)
- `apps/storefront/src/lib/products.ts`, `app/produtos/[sku]/page.tsx`, `app/configuracoes/cadastro/actions.ts` e `page.tsx`, `components/conta/CadastrosTelaUnica.tsx`, `components/produtos/GaleriaProduto.tsx`, `app/conta/foto-actions.ts`
- NDP `origin/staging`: `e2e/grade.cjs`, `e2e/produtos.cjs`, `scripts/importar-jq.cjs`
- Hub: `PLANO-PILOTO-MANIA-DE-MODAS-v0.3-ESPELHO.md` (fases e D21 a D25)
- Memória: grade no modelo da NDP (18/12)
