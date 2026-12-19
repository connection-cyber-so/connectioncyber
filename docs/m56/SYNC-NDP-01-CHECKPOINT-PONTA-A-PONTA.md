# Checkpoint: sincronização NDP → ConnectionCyber nº 01 (ponta a ponta)

Aprovado pelo Joaquim em 18/12/2026 ("commit local, sim para a grade, ok ponta a ponta"). Ramo `feat/m56-piloto-mania-de-modas`, base `5969cee` (G2 fechada).

Origem (só leitura): `F:\newproject\nuvem-de-papel\nuvem-de-papel-staging`, ref `origin/staging`. Marco anterior `bda65d3` (código) e migrations até `0061`; alvo `0a80f07` (18/12/2026).

## Decisões que valem para este escopo
- A NDP não é migrada agora; ela continua em produção e é a referência (Joaquim, 18/12).
- `0063`: opção A. A `0062` e a `0063` vêm juntas e adaptadas (saldo unificado de CD, depósito e loja). Nunca a `0063` sozinha.
- Grade: modelo da NDP (`grupo_pai`; cada cor é um produto com SKU e código de barras próprios; na vitrine, 1 card com "N modelos").
- O remetente e a marca da NDP não vêm (`contato@nuvemdepapel.com.br` fica fora; aqui sai da empresa).

## Escopo aprovado (passos AUTO 1 a 5)
1. Marco `docs/m56/NDP-BASE.md` e relatório `RELATORIO-M56-SYNC-NDP-01.md` (cada commit: IGUAL / AJUSTE / FORA).
2. Aviso automático (hook ao abrir a sessão: NDP contra o marco) e a regra fixa no STATUS-MESTRE (md e html) e no `CLAUDE.md`/`AGENTS.md` deste projeto.
3. Código dos 12 commits no `apps/storefront`, com a empresa no lugar do `…0001` e a marca no lugar da NDP; tsc, lint, testes e build.
4. Migration `0079` (`0062` + `0063` adaptadas) com preflight, teste, rollback e verificação: **só os arquivos**, sem rodar em banco nenhum.
5. Auditoria nova: `RELATORIO-M56-AUDITORIA-POS-SYNC-01.md`.

## Paro aqui (JOAQUIM)
- Rodar a `0079` no TESTE.
- Lembrete no `CLAUDE.md`/`AGENTS.md` da NDP: escrita e commit em outro repositório.
- "commit local" e "push" deste projeto.

## Fora do escopo (parar e chamar o Joaquim)
- Qualquer escrita em banco (TESTE ou PRODUÇÃO), push, deploy, credencial.
- Qualquer escrita na pasta da NDP.
- Trabalho sem commit da NDP (importação de fornecedor): fica para a sincronização 02.

## Regras de parada
- Teste que falhar 3 vezes; resultado diferente do aprovado; algo fora do escopo.

## Andamento
| Passo | Situação | Evidência |
|---|---|---|
| 1 | feito 18/12 | `docs/m56/NDP-BASE.md`; `RELATORIO-M56-SYNC-NDP-01.md` (12 commits: 3 IGUAL, 8 AJUSTE, 1 FORA; 0062+0063 → 0079); `scripts/m56-ndp-diff.mjs` testado (3/3) |
| 2 | feito 18/12 | Hook `SessionStart` em `.claude/settings.json` (testado: aviso 12 commits/2 migrations; sem a pasta da NDP sai calado); regra em CLAUDE.md = AGENTS.md e no STATUS-MESTRE (md e html, conferido IGUAL); backup `H:/backup/connectioncyber/20261218-1823-m56-sync-ndp-01-passo2` |
| 3 | feito 18/12 | 22 arquivos de `src/` (5 conflitos resolvidos à mão); `NUVEM_DE_PAPEL_TENANT_ID` → `getCurrentTenantId()` (7); login/senha/e-mail com `getMarca()`/`useMarca()`; limite do "esqueci" filtrado pela empresa; tsc 0 erro, testes 14/14, lint 0 erro, build ok; backup `H:/backup/connectioncyber/20261218-*-m56-sync-ndp-01-passo3` |
| 4 | feito 18/12 | `supabase/migrations/0079_m56_sync_ndp_estoque_baixa_e_view.sql` + preflight, teste, teste adversarial, rollback e verificação; SQL do TESTE `supabase/sql-manual/20261218-1832-m56-sync-ndp-01-0079.sql` (preflight → 0079 → 9 checagens numa transação); sintaxe ok no parser do PostgreSQL 17; nada executado em banco; backup `H:/backup/connectioncyber/20261218-1829-m56-sync-ndp-01-passo4` |
| 5 | feito 18/12 | `RELATORIO-M56-AUDITORIA-POS-SYNC-01.md`: 0 bloqueio, 2 médios (M1 esqueci-senha para qualquer conta do Auth; M2 código depende da 0079), 4 baixos, 2 lacunas de teste; backup `H:/backup/connectioncyber/20261218-1832-m56-sync-ndp-01-passo5` |
| 6 (JOAQUIM) | feito 18/12 | `0079` aplicada no TESTE (`ozvylnaipubrmaadikvk`) pelo SQL Editor: migration 0079, checagens 9, ok 9, falhas 0 |
