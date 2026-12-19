# RELATÓRIO M56 · SYNC-NDP-01: Nuvem de Papel → espelho da Mania de Moda

| Campo | Valor |
|---|---|
| Situação | `GATE_EM_EXECUCAO` (18/12/2026) |
| Ambiente | TESTE (`ozvylnaipubrmaadikvk`). Produção (`qfggetvashdxyuvlhihq`) fora do escopo |
| Origem (só leitura) | `F:\newproject\nuvem-de-papel\nuvem-de-papel-staging`, `origin/staging` (https://github.com/nuvem-de-papel/nuvem-de-papel) |
| Marco anterior | código `bda65d3` (16/12), migrations até `0061` |
| Alvo | `0a80f07` (18/12), migrations até `0063` |
| Escopo aprovado | `docs/m56/SYNC-NDP-01-CHECKPOINT-PONTA-A-PONTA.md` ("commit local, sim para a grade, ok ponta a ponta", 18/12/2026) |
| Levantamento | `node scripts/m56-ndp-diff.mjs` (só leitura; `git --no-optional-locks`) |

## 1. Decisões que regem esta sincronização
1. A NDP não migra agora: ela segue em produção e é a referência. A sincronização acontece antes de cada fase da M56.
2. A migration 0063 da NDP entra na opção A. A vitrine lê o saldo unificado (loja + depósito + CD) de `item_stock_public`, já com leitura pública no espelho, e a view passa a `security_invoker`.
3. A grade segue o modelo da NDP: cada cor é um produto, com SKU e código de barras próprios, ligado ao principal por `grupo_pai`. A vitrine mostra 1 card.
4. Nada da marca da NDP entra: nem remetente, nem nome, nem logo, nem cor de botão de e-mail. Esses dados vêm da empresa (`getMarca()`, `tenant_company`) e a empresa fixa vem de `getCurrentTenantId()`.

## 2. O que mudou na NDP (12 commits, 2 migrations, 22 arquivos de `src/`)
Legenda:
- **IGUAL:** entra sem mudança.
- **AJUSTE:** entra adaptado (empresa, marca ou conflito com o código da M56).
- **FORA:** não entra; o motivo vai ao lado.

| # | Commit | O que faz | Classe | O que muda aqui |
|---|---|---|---|---|
| 1 | `fec7cc4` | Ficha do livro sem o menu do painel para a equipe: o `AdminShell` sai do `produtos/layout.tsx` e vai para `produtos/page.tsx` | AJUSTE | Conflito de import em `produtos/page.tsx`. O `layout.tsx` sai (backup no H:) |
| 2 | `4c33f8a` | Baixa automática por local (loja, depois depósito, depois CD) e "Comprar" com saldo livre | AJUSTE | Código: `NUVEM_DE_PAPEL_TENANT_ID` → `getCurrentTenantId()`. Banco: a 0062 vira a nossa `0079`. `e2e/` fica FORA (a vitrine não tem e2e) |
| 3 | `069e2ab` | "Esqueci minha senha" com link por e-mail (Resend), rota `auth/confirmar` e tela de nova senha | AJUSTE | Títulos, textos e logo da NDP → `getMarca()`. Template do e-mail sem o nome nem a cor da NDP. A trilha sem o link secreto entra igual |
| 4 | `78cb1a2` | Busca de produto com foto, preço e setor, igual à home | IGUAL | Só o import de `ProductImage`, que conflitou de posição |
| 5 | `7a61c65` | Grade: confere a grade ao salvar, card com os modelos, lista no cadastro | AJUSTE | Empresa fixa → `getCurrentTenantId()`. É a base da G3 |
| 6 | `b5e3aa0` | Botões Replicar e Excluir no cadastro de produto | AJUSTE | Empresa fixa → `getCurrentTenantId()`. A nota no AGENTS/CLAUDE.md da NDP fica FORA |
| 7 | `cd934ed` | Salvar rápido de custo, venda e quantidade na busca | AJUSTE | Empresa fixa → `getCurrentTenantId()` |
| 8 | `2e62e1e` | Caixinha "Ativar" colada no texto | IGUAL | — |
| 9 | `9a31a33` | Fundo de fotos do login no acesso corporativo | AJUSTE | Conflito de import em `corporativo/page.tsx`. As cores do CSS são neutras (texto `#1f1f1f`) |
| 10 | `09c2ae6` | Remetente passa a `contato@nuvemdepapel.com.br` | **FORA** | Aqui o remetente vem da empresa (M56-G2, `lib/email.ts`: `remetente()`) |
| 11 | `798c4a1` | Aviso de envio ao lado do botão e links do e-mail em nova guia | IGUAL | — |
| 12 | `8770f3a` | View `item_stock_cd_public` com `security_invoker` (alerta do Security Advisor) | AJUSTE | Entra na nossa `0079`, junto com a 0062, com `tenant_id` |

## 3. Banco: migrations novas
| NDP | Nossa | O que leva | Adaptação |
|---|---|---|---|
| `0062_estoque_baixa_automatica.sql` | `0079_m56_sync_ndp_estoque_baixa_e_view.sql` | Gatilho que espelha a venda no saldo por local (loja → depósito → CD); gatilho que leva o ajuste manual por local ao ledger; alinhamento inicial; view `item_stock_cd_public` lendo `item_stock_public` | Empresa fixa `…0001` → `tenant_id` da própria linha; a view devolve `tenant_id` (a vitrine filtra por empresa) |
| `0063_view_estoque_security_invoker.sql` | mesma `0079` | `security_invoker = true` na view | Igual; o teste confere que o anônimo continua vendo o saldo dos itens ativos |

A `0079` sai só em arquivo (preflight, teste, teste adversarial, rollback e verificação). Quem roda no TESTE é o Joaquim, pelo SQL Editor, com `supabase/sql-manual/20261218-1832-m56-sync-ndp-01-0079.sql` (preflight → 0079 → 9 checagens, numa transação só).

Diferenças em relação à NDP, além da empresa:
- `varejo_preparar_empresa` (0078) passa a criar os locais na ordem Loja=1, Depósito=2, CD=3.
- O alinhamento roda empresa por empresa.
- A verificação recusa tudo se o ledger não bater com a soma dos locais depois do alinhamento (a NDP só avisava).

## 4. Fora desta sincronização
1. `e2e/*.cjs` da NDP: a vitrine da M56 não tem e2e. Fica anotado na auditoria como lacuna.
2. `docs/mapa-estrutural.html`, `package.json` (só o script de e2e) e as notas no AGENTS/CLAUDE.md da NDP.
3. Trabalho sem commit na pasta da NDP (ramo `fix/busca-web-redirect-e-salvar-produto`: `e2e/produto-import.cjs`, `src/lib/fornecedor-import.ts`). Entra na próxima sincronização, depois de ir para o `origin/staging` da NDP.

## 5. Aviso automático
- `docs/m56/NDP-BASE.md` guarda o marco (`ndp_codigo`, `ndp_migration`).
- Ao abrir a sessão do Claude neste projeto, o hook roda `node scripts/m56-ndp-diff.mjs --hook`. Se a NDP tiver commit ou migration além do marco, avisa quantos são.
- O marco só avança depois de a sincronização ser testada.

## 6. Andamento
Veja a tabela do checkpoint `docs/m56/SYNC-NDP-01-CHECKPOINT-PONTA-A-PONTA.md`. Passos 1 a 5 (AUTO) feitos em 18/12/2026. Auditoria: `RELATORIO-M56-AUDITORIA-POS-SYNC-01.md`. `0079` aplicada no TESTE em 18/12/2026 (9 checagens, 9 ok, 0 falhas). Falta: decisão do achado M1, commit, e avançar o marco da NDP.
