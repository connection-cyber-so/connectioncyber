# Checkpoint: sincronização NDP → ConnectionCyber nº 02 (ponta a ponta)

Aprovado pelo Joaquim em 19/12/2026: "NDP pronta, começa a SYNC-NDP-02 ... executar tudo de ponta a ponta, validar e tudo que não exigir intervenção fazer de ponta a ponta". Ramo `feat/m56-piloto-mania-de-modas`, base `8d41d16` (SYNC-NDP-01 fechada).

Origem (só leitura): `F:\newproject\nuvem-de-papel\nuvem-de-papel-staging`, ref `origin/staging`. Marco anterior `0a80f07` / migrations até `0063`. Alvo `2a7514f` (19/12/2026): 5 commits, 1 migration (`0064_email_cliente.sql`), 31 arquivos de `src/`.

## Decisões que valem para este escopo
- As mesmas da SYNC-NDP-01: a NDP é a referência; `NUVEM_DE_PAPEL_TENANT_ID` vira `getCurrentTenantId()`; a marca, o remetente e o endereço da NDP viram `getMarca()` / `tenant_company`.
- M1 ("esqueci a senha" só para contas da empresa) vem da NDP `096a8fa`, adaptado à empresa atual (Joaquim, 19/12).
- `profiles` da NDP vira `varejo_profiles`, e a checagem de papel usa `varejo_tem_papel` (como na 0072/0077).

## Escopo aprovado (passos AUTO)
1. Levantamento e relatório `RELATORIO-M56-SYNC-NDP-02.md` (cada commit: IGUAL / AJUSTE / FORA).
2. Código dos 5 commits em `apps/storefront`, com tsc, testes, lint e build.
3. Migration `0080` (NDP `0064` adaptada) com preflight, teste, teste adversarial, rollback, verificação e o SQL manual do TESTE: **só os arquivos**.
4. Auditoria `RELATORIO-M56-AUDITORIA-POS-SYNC-02.md`.
5. STATUS-MESTRE (md e html) e retomada.

## Paro aqui (JOAQUIM)
- Rodar a `0080` no TESTE.
- Variáveis novas na Vercel (chave de cifra das credenciais de e-mail, apps OAuth do Google e da Microsoft): segredo e conta externa.
- "commit local" e "push".
- Avançar o marco `NDP-BASE.md` só depois de a `0080` ser testada no TESTE.

## Fora do escopo (parar e chamar o Joaquim)
- Escrita em banco, push, deploy, credencial, escrita na pasta da NDP.

## Regras de parada
- Teste que falhar 3 vezes; resultado diferente do aprovado; algo fora do escopo.

## Andamento
| Passo | Situação | Evidência |
|---|---|---|
| 1 | feito (19/12) | `RELATORIO-M56-SYNC-NDP-02.md` §2: 5 commits (2 IGUAL, 2 AJUSTE, 1 FORA) |
| 2 | feito (19/12) | 31 arquivos em `apps/storefront`; Node 22.23.4: `npm test` 14/14, `type-check` ok, `lint` 0 erros, `build` ok |
| 3 | feito (19/12) | `0080` + preflight, testes (22 e 12), rollback, verificação (12), gerador e pacote `sql-manual/20261219-0515-m56-sync-ndp-02-0080.sql` (SHA-256 `605e2f01…7146`); lab `cc-lab-0080`: pacote 12/12, rollback ok, repetição recusada; lab removido. pgTAP 0079: 14/14 e 9/9 |
| 4 | feito (19/12) | `RELATORIO-M56-AUDITORIA-POS-SYNC-02.md`: 0 bloqueio, 2 médios, 4 baixos; M1 fechado |
| 5 | feito (19/12) | STATUS-MESTRE (md e html) e retomada `docs/retomada/retomada-20261219-0510.md` |
| JOAQUIM 6 | feito (19/12) | `0080` no TESTE: `0080 \| 12 \| 12 \| 0` |
| marco | feito (19/12) | `NDP-BASE.md` → `2a7514f` / `0064` (NDP sem commit novo além do alvo) |
| JOAQUIM 8 e 9 | feito (19/12) | "commit local" e "push": `918232b` em `origin/feat/m56-piloto-mania-de-modas` |
| JOAQUIM 7 | adiado (19/12) | variáveis da Vercel ficam para depois de criar o `connectioncyber-vitrine` (decisão do Joaquim) |

Backups: `H:\backup\connectioncyber\20261219-0442-m56-sync-ndp-02-inicio` (bundle do repo) e `H:\backup\connectioncyber\20261219-0520-m56-sync-ndp-02-passo3` (44 arquivos alterados, `tar.gz` + `SHA256SUMS.txt`).
