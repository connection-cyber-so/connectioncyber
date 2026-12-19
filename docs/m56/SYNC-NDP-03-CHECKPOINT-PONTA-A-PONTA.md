# Checkpoint: sincronização NDP → ConnectionCyber nº 03 (ponta a ponta)

Aprovado pelo Joaquim em 19/12/2026: "SYNC-NDP-03 liberada. A NDP andou desde o marco." Ramo `feat/m56-piloto-mania-de-modas`, base `918232b` (SYNC-NDP-02 com commit e push).

Origem (só leitura): `F:\newproject\nuvem-de-papel\nuvem-de-papel-staging`, ref `origin/staging`. Marco anterior `2a7514f` / migrations até `0064`. Alvo `f63ad15` (19/12/2026): 1 commit (`6f9996d`) + merge do PR #160, sem migration, 5 arquivos de `src/`. Na NDP já está em produção (`main` `299dd60`, PR #161).

## Decisões que valem para este escopo
- Opção 1 do "esqueci a senha" (Joaquim, 19/12): a tela continua sem dizer se o e-mail é cliente (OWASP/LGPD); mostra "Criar minha conta" e "Falar no WhatsApp".
- "Nuvem de Papel" no texto vira a marca (`getMarca()`); `NUVEM_DE_PAPEL_TENANT_ID` vira `getCurrentTenantId()`.
- WhatsApp: o da empresa/marca da M56, nunca o da NDP (`5519993631145`).
- Alteração manual anterior no `/login/esqueci` da Mania: descartar e seguir a NDP.
- SYNC-NDP-02: commit e push feitos; variáveis da Vercel adiadas por decisão do Joaquim (19/12), não travam esta sync.

## Escopo aprovado (passos AUTO)
1. `node scripts/m56-ndp-diff.mjs` e relatório `RELATORIO-M56-SYNC-NDP-03.md` (IGUAL / AJUSTE / FORA).
2. Código em `apps/storefront/src` com type-check, lint, build e testes.
3. Validar no localhost (`/login/esqueci` com 2 botões; `/conta/criar` sem login).
4. Só então: marco `NDP-BASE.md` → `f63ad15` / `0064` e linha no Histórico. Corrigir os documentos da SYNC-NDP-02 que ainda dizem "falta commit e push". STATUS-MESTRE (md e html).

## Paro aqui (JOAQUIM)
- Conferir as telas no navegador.
- "commit local", "push", merge.

## Fora do escopo (parar e chamar o Joaquim)
- Escrita em banco, push, deploy, credencial, escrita na pasta da NDP.

## Regras de parada
- Teste que falhar 3 vezes; resultado diferente do aprovado; algo fora do escopo.

## Andamento
| Passo | Situação | Evidência |
|---|---|---|
| 0 backup | feito (19/12) | `H:\backup\connectioncyber\20261219-0726-m56-sync-ndp-03-inicio` (bundle + `SHA256SUMS.txt`, bundle `bc89aae1…0280`) |
| 1 | feito (19/12) | `RELATORIO-M56-SYNC-NDP-03.md` §2: 1 commit (`6f9996d`, AJUSTE) + merge; 1 IGUAL e 4 AJUSTE por arquivo; e2e e mapa FORA |
| 2 | feito (19/12) | 5 arquivos em `apps/storefront/src` (1 novo: `app/conta/criar/page.tsx`); Node 22.23.4: type-check ok, `npm test` 14/14, lint 0 erros, build ok |
| 3 | feito (19/12) | `localhost:3005` (Mania): `/login/esqueci` com texto "conta na Mania de Moda … até 5 minutos" e os 2 botões; WhatsApp `5511942967031` (da Mania); `/conta/criar` sem login 200, sem carrinho, título "Criar minha conta — Mania de Moda". Criar conta de verdade não foi feito (escrita no TESTE) |
| 4 | feito (19/12) | `NDP-BASE.md` → `f63ad15` / `0064` + Histórico; SYNC-02 (relatório, checkpoint, NDP-BASE) sem "falta commit e push"; STATUS-MESTRE md e html |
| JOAQUIM | aguardando | telas; "commit local"; "push" |
