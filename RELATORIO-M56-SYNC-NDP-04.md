# RELATÓRIO M56 · SYNC-NDP-04: Nuvem de Papel → espelho da Mania de Moda (+ vazamento V1 da vitrine)

| Campo | Valor |
|---|---|
| Situação | `GATE_EM_EXECUCAO`: passos AUTO feitos e validados no localhost (22/12/2026); falta o Joaquim conferir as telas, "commit local" e "push" |
| Ambiente | Supabase local (Docker) para os testes. TESTE (`ozvylnaipubrmaadikvk`) e produção (`qfggetvashdxyuvlhihq`) não foram tocados: sem migration, sem SQL |
| Origem (só leitura) | `F:\newproject\nuvem-de-papel\nuvem-de-papel-staging`, `origin/staging` |
| Marco anterior | código `f63ad15` (19/12), migrations até `0064` |
| Alvo | `cf17b1f` (21/12, merge do PR #170), migrations até `0064` (nenhuma nova) |
| Escopo aprovado | `docs/m56/SYNC-NDP-04-CHECKPOINT-PONTA-A-PONTA.md` (22/12/2026, "ok ponta a ponta", A = sim, B = sim) |
| Base | `4f1c65f` (G3 e opção 1 com commit e push), ramo `feat/m56-piloto-mania-de-modas` |
| Backup | `H:\backup\connectioncyber\20261222-2248-m56-sync-ndp-04-inicio` (bundle `3e944363…ee27` + `SHA256SUMS.txt`) |

## 1. Vazamento V1: a vitrine de uma empresa listava produto de outra (corrigido antes da sync, decisão A)

| Item | Valor |
|---|---|
| Nível | alto (isolamento entre empresas). Só no código da M56; a NDP tem uma empresa só |
| Onde | `apps/storefront/src/lib/products.ts`, lista da vitrine (`getStoreProducts`), usada por `/produtos`, pela busca `/api/produtos/busca` e agora pelo feed do Meta |
| Causa | A consulta parte de `item_prices`, que não tem `tenant_id`. Por isso ela fica fora do escopo automático (`TABELAS_SEM_EMPRESA` em `lib/escopo-empresa.ts`), e a RLS pública `item_prices_vitrine_le` (`0073`) libera o varejo de qualquer item ativo, de qualquer empresa |
| Prova antes | REST local como visitante: 6 preços da empresa A e 1 da B na mesma resposta. e2e: a busca da A trazia `E2EBHC1A0` (produto da B) |
| Correção | `.eq("catalog_items.tenant_id", getCurrentTenantId())` na consulta (o join `catalog_items!inner` já existia). Sem migration |
| Teste unitário | `tests/vitrine-empresa.test.mjs`: toda `.from("item_prices")` do `products.ts` tem o join `!inner` e o filtro da empresa; o detector acha uma consulta sem o filtro |
| e2e | `e2e/grade-local.mjs`, função `vitrineSemOutraEmpresa`: 6 checagens "V1" (busca e `/produtos` da A e da B) |
| Teste de mutação | Filtro removido: e2e 31/35 (as V1 falham). Filtro de volta: 35/35 |

Outras leituras de `item_prices` conferidas, sem vazamento: checkout (`checkout/actions.ts`), orçamento (`orcamento/actions.ts`), preços (`configuracoes/precos`), cadastro e `marketplace/fila.ts` filtram o produto pela empresa em `catalog_items` antes de ler o preço.

Observação baixa, fora do escopo: `infoItensOrcamento` (`orcamento/actions.ts`) lê preço por ids vindos do navegador sem filtro de empresa. Só devolve preço de varejo, que já é público. Fica anotado para uma fase de endurecimento.

## 2. O que mudou na NDP (5 commits + 5 merges, 0 migration)
Legenda: **IGUAL** entra sem mudança · **AJUSTE** entra adaptado · **FORA** não entra.

| # | Commit | O que faz | Classe | O que muda aqui |
|---|---|---|---|---|
| 1 | `e5f9a7d` | Aviso do "esqueci a senha" em negrito, caixa alta e centralizado | IGUAL | `components/login/SenhaForms.tsx` (o trecho entrou igual; a marca da G2 continua) |
| 2 | `7524266` | `/conta/criar` com fundo e cartão de vidro do login; link "Criar minha conta" no `/login` | AJUSTE | Ver §2.1. `e2e/senha.cjs` FORA |
| 3 | `2bd3f7e` | Foto do login encosta no rodapé no celular | IGUAL | `globals.css` (`.fundo-ate-rodape + footer`) e a classe nas 4 telas. `e2e/acessibilidade.cjs` e `e2e/f3.cjs` FORA |
| 4 | `aca0d24` | Inscrição estadual no cadastro corporativo; botão Cadastrar na linha da senha | AJUSTE | Ver §2.1. `e2e/corporativo.cjs` FORA |
| 5 | `a2c696d` | Feed do catálogo do Meta / loja do WhatsApp Business | AJUSTE | Ver §2.2. `e2e/feed-meta.cjs`, `package.json` (script e2e) e `docs/mapa-estrutural.html` FORA |
| – | `0b2f3e3`, `7686c57`, `99f8d87`, `dd298c5`, `cf17b1f` | Merges dos PRs #162 a #170 | sem conteúdo próprio | nada |

### 2.1 Arquivo por arquivo (commits 2 a 4)
| Arquivo (`apps/storefront/src/…`) | Classe | O que entrou |
|---|---|---|
| `components/checkout/CadastroBasicoForm.tsx` | AJUSTE | Cartão de vidro quando `origem="conta"`. O logo e o nome fixos da NDP (`/logo/nuvem-de-papel.png`, "Nuvem de Papel") viraram `useMarca()`, como no `SenhaForms` (sem logo, o nome em texto) |
| `app/conta/criar/page.tsx` | AJUSTE | Fundo rotativo (`CamadasFundo`) e classe `fundo-ate-rodape`, à mão (o patch recusou o trecho). Título continua só "Criar minha conta"; o nome da loja vem do layout |
| `components/login/LoginForm.tsx` | IGUAL | Link "Criar minha conta" |
| `app/login/page.tsx`, `login/esqueci/page.tsx`, `login/nova-senha/page.tsx` | IGUAL | Classe `fundo-ate-rodape` |
| `app/globals.css` | IGUAL | `.fundo-ate-rodape + footer`, `.corp-linha-empresa`, `.corp-linha-senha > .corp-acoes-senha` e a media query |
| `components/corporativo/SolicitarCorporativoForm.tsx` | IGUAL | Campo "Inscrição estadual" |
| `app/corporativo/actions.ts` | AJUSTE | IE no tipo, na validação, no insert, no update e no rollback. O select de `customers` passou a ler `ie` à mão (o patch recusou o trecho), mantendo `.eq("tenant_id", getCurrentTenantId())` |

Banco: `customers.ie` já existe aqui desde a `0072` (espelho do `0016` da NDP). Nenhuma migration.

### 2.2 Feed do Meta (decisão B: trazer agora, adaptado)
| Arquivo | Classe | O que é |
|---|---|---|
| `lib/products.ts` | AJUSTE (arquivo divergente) | Mesma refatoração da NDP: `carregarItensVitrine(supabase, canal)` (consulta, saldo e mapeamento, um item por modelo), `getItensFeedCatalogo()` (sempre varejo) e `getStoreProducts()` (canal do usuário + grade em cards). Mantidos: filtro V1 da empresa, `tamanho`, 2 consultas `.eq` (A3) e fotos 1 a 5. Diff contra a NDP `cf17b1f`: só esses pontos e `varejo_profiles` |
| `lib/feed-meta.ts` (só existe aqui) | novo | Regras do CSV em funções puras (testáveis): `montarFeedMeta`, `tituloFeed`, `COLUNAS_FEED_META` |
| `app/api/produtos/feed-meta/route.ts` | AJUSTE | Mesmas regras da NDP: só varejo; só com preço, foto e saldo > 0; `item_group_id` pelo `grupoPai`; link da variante `?v=`; cabeçalhos `X-Itens-Feed` e `X-Itens-Ignorados`; cache de 1 h na CDN (a chave inclui o endereço, então cada empresa tem o seu) |

Diferenças de propósito em relação à NDP:
1. `brand` = nome da empresa do endereço (`getMarca()`), nunca "Nuvem de Papel".
2. Título com cor e tamanho que o nome ainda não traz ("Blusa - Azul - M"). A comparação é por palavra inteira: "Blusa Premium" com tamanho M vira "Blusa Premium - M" (na NDP, a busca por trecho de texto deixaria a cor de fora em casos assim).
3. Colunas `color` e `size` do Meta (grade cor × tamanho, D22).

Uso real: só quando existir o projeto Vercel `connectioncyber-vitrine` (D20). O endereço do feed será `https://<domínio da loja>/api/produtos/feed-meta`, cadastrado no Gerenciador de Comércio pelo Joaquim.

## 3. Validação (22/12/2026, Node 22.23.4, Supabase local)
| Checagem | Resultado |
|---|---|
| `npm run type-check` | ok, 0 erro |
| `npm test` | 38/38 (inclui `vitrine-empresa` e `feed-meta`, 5 testes novos do feed) |
| `npm run lint` | 0 erro (só os avisos `<img>` antigos) |
| `npm run build` | ok; `/api/produtos/feed-meta` (ƒ) e `/conta/criar` na lista de rotas |
| e2e `node e2e/grade-local.mjs` | 35/35, com as 6 V1 |
| `localhost:3006` (empresa A) | `/conta/criar`, `/login`, `/login/esqueci`, `/corporativo` e `/api/produtos/feed-meta`: 200 |
| Feed da empresa A | 1 item no CSV, 5 ignorados (sem saldo ou sem foto); `brand` "E2E Grade A"; título "Blusa Grade E2E HC1A0 - Azul - P"; `color` Azul, `size` P; `item_group_id` preenchido |
| Feed da empresa B (`Host: e2e-b.localhost`) | 1 item, só o `E2EBHC1A0`; nenhum SKU da A |

## 4. Achados
| Id | Nível | Achado | Ação |
|---|---|---|---|
| V1 | alto | Vitrine listava produto de outra empresa (§1) | Corrigido e testado nesta sync |
| A1 | baixo, antigo | `public/fundos/fundo-1..3.jpg` não existem na vitrine. Agora o `/conta/criar` também usa o fundo rotativo e fica com fundo escuro | Sem mudança. Decidir: fotos de fundo da Mania ou tirar o `CamadasFundo` |
| A2 | baixo | `infoItensOrcamento` lê preço de varejo por ids do navegador sem filtro de empresa (§1) | Anotado; fase de endurecimento |

## 5. Fora desta sincronização
1. Os e2e da NDP (`senha.cjs`, `acessibilidade.cjs`, `f3.cjs`, `corporativo.cjs`, `feed-meta.cjs`) e o script `e2e` do `package.json` dela: rodam contra o Supabase da NDP. A vitrine da M56 tem o seu e2e (`grade-local.mjs`).
2. `docs/mapa-estrutural.html` da NDP.

## 6. Passos do Joaquim
1. Conferir as telas no navegador: `http://localhost:3006/conta/criar`, `/login` (link "Criar minha conta"), `/corporativo` (campo Inscrição estadual) e `/api/produtos/feed-meta`.
2. "commit local" e "push".

Andamento: `docs/m56/SYNC-NDP-04-CHECKPOINT-PONTA-A-PONTA.md`.
