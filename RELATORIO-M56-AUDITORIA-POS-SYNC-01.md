# RELATÓRIO M56 · Auditoria depois da SYNC-NDP-01

| Campo | Valor |
|---|---|
| Situação | `GATE_EM_EXECUCAO` (18/12/2026): código e arquivos prontos; falta o Joaquim rodar a `0079` no TESTE |
| Ambiente | TESTE (`ozvylnaipubrmaadikvk`). Produção (`qfggetvashdxyuvlhihq`) não foi tocada |
| Ramo | `feat/m56-piloto-mania-de-modas` (último commit `5969cee`; a sincronização ainda está sem commit) |
| Sincronização auditada | `RELATORIO-M56-SYNC-NDP-01.md` (NDP `bda65d3` → `0a80f07`) |
| Escopo aprovado | `docs/m56/SYNC-NDP-01-CHECKPOINT-PONTA-A-PONTA.md`, passo 5 |

## 1. Resultado em uma linha
A sincronização está completa no código e no banco (em arquivo). Restam **0 bloqueios**, **2 achados médios** (pedem decisão do Joaquim) e **4 baixos**. Nenhum deles muda a NDP nem a produção.

## 2. O que foi conferido e como

| # | Conferência | Como | Resultado |
|---|---|---|---|
| 1 | Os 12 commits da NDP foram trazidos ou ficaram fora com motivo | `node scripts/m56-ndp-diff.mjs` contra a tabela do relatório da sync | 11 trazidos (3 iguais, 8 ajustados), 1 fora (remetente da NDP) |
| 2 | Nada da NDP ficou fixo no código | busca por `NUVEM_DE_PAPEL`, `…0001`, "Nuvem de Papel" e `ndp` em `apps/storefront/src` | 0 no código que roda; restos só em comentário e em chave local (achados B1, B2) |
| 3 | Toda leitura e escrita nova filtra pela empresa | leitura das ações portadas (`cadastro/actions.ts`, `login/esqueci/actions.ts`) e do `comEscopoDaEmpresa` | ok: tabelas sem `tenant_id` são tocadas só depois de conferir o item na empresa |
| 4 | Banco: 0062 + 0063 viraram a `0079` com os irmãos | `supabase/{migrations,preflight,tests,rollback,verification}/…0079…` + SQL do TESTE | 6 arquivos; sintaxe ok no parser do PostgreSQL 17 (`libpg-query`) |
| 5 | Funções novas não abrem porta | teste adversarial e verificação | `security definer`, `search_path` vazio, sem execute para anon/authenticated; escrita continua só `service_role` |
| 6 | A view da vitrine continua mostrando o saldo ao anônimo | teste pgTAP 0079 (itens 11 a 13) | por desenho: `item_stock_public` e `catalog_items` têm leitura pública de item ativo |
| 7 | Qualidade do storefront | `type-check`, `npm test`, `lint`, `build` | 0 erro de tipo; 14/14 testes; 0 erro de lint (avisos em B3); build ok |
| 8 | Aviso automático | `node --test scripts/m56-ndp-diff.test.mjs`; hook com e sem a pasta da NDP | 3/3; aviso aparece; sem a pasta, sai calado |

## 3. Achados

### Médios (pedem decisão)

**M1. "Esqueci minha senha" atende qualquer conta do Supabase, não só as da loja.**
- Onde: `apps/storefront/src/app/login/esqueci/actions.ts`.
- O que acontece: o Supabase do TESTE é um só para site, plataforma, portal e todas as empresas. O link sai para qualquer e-mail que tenha conta no Auth (equipe da plataforma, usuário do portal, cliente de outra empresa), com a marca da Mania.
- Risco: baixo de invasão (o link só chega na caixa do dono do e-mail), mas a pessoa recebe um e-mail de uma loja que ela não usa. Se seguir o link, troca a senha da conta única dela, que vale para os outros apps.
- Na NDP não aparece, porque lá o banco é só dela.
- Correção sugerida (cerca de 20 minutos): só gerar o link se o e-mail tiver `customers` ou `varejo_profiles` na empresa atual. A resposta para a tela continua sempre igual.
- Decisão: Joaquim (fora do escopo aprovado).

**M2. O código novo de estoque depende da `0079` no TESTE.**
- Onde: `cadastro/actions.ts` (linhas ~683 e ~911) grava o saldo por local e conta com o gatilho da `0079` para levar a mudança ao ledger e à vitrine.
- O que acontece sem a `0079`: o Cadastro salva o saldo por local, mas a vitrine e o "Comprar" não mudam.
- Ação: o Joaquim roda `supabase/sql-manual/20261218-1832-m56-sync-ndp-01-0079.sql` no TESTE antes de usar o Cadastro de Produto (passo JOAQUIM do checkpoint).

### Baixos (anotados, sem ação agora)

| # | Achado | Onde | Sugestão |
|---|---|---|---|
| B1 | `verProc` da NF-e é `NUVEM1.0` (identifica o programa emissor) | `apps/storefront/src/lib/sefaz.ts:457` (vem da G1, não desta sync) | trocar no portão fiscal, junto com o certificado A1 |
| B2 | Chaves do navegador com prefixo `ndp_` (`ndp_carrinho_v1`, `ndp_orcamento_v1`) | `CartProvider.tsx:28`, `orcamentoConfig.ts:8` | sem risco (cada domínio tem o seu); renomear na G3 apaga carrinhos de teste |
| B3 | Avisos de lint `no-img-element` | `CadastrosTelaUnica.tsx` (2), `BannerSlider`, `PromoStrip` | trocar por `next/image` no tema (depois da G3) |
| B4 | O link do e-mail de senha usa o `Host` da requisição quando `NEXT_PUBLIC_SITE_URL` não está definida | `login/esqueci/actions.ts`, `baseDoSite()` | na Vercel o host é o do domínio; definir `NEXT_PUBLIC_SITE_URL` no projeto `connectioncyber-vitrine` (D20) quando ele existir |

### Lacunas de teste (já conhecidas)

1. **A vitrine não tem e2e.** A NDP tem `e2e/*.cjs`; a M56 não trouxe. Sugestão: abrir na G3 um e2e mínimo (vitrine, produto, carrinho, esqueci a senha).
2. **Os testes SQL da `0079` ainda não rodaram.** Não há banco local nesta máquina (Docker parado). O pgTAP (`tests/0079_…test.sql` e `…adversarial.test.sql`) e a verificação rodam quando houver banco descartável; no TESTE, a verificação já vai dentro do SQL do Joaquim (9 checagens).

## 4. A `0079` em resumo

| Parte | O que faz |
|---|---|
| 1 | Ordem da baixa Loja=1, Depósito=2, CD=3 em todas as empresas |
| 2 | Venda, entrada, devolução e ajuste no ledger mexem no saldo por local (venda tira da Loja, depois do Depósito, depois do CD) |
| 3 | Mudar o saldo de um local no Cadastro vira `ajuste` no ledger |
| 4 | Alinha ledger e locais, empresa por empresa (item que não der para alinhar sai num aviso e faz a verificação recusar tudo) |
| 5 | `item_stock_cd_public` passa a mostrar o saldo livre de todos os locais, com `tenant_id` e `security_invoker` |
| 6 | `varejo_preparar_empresa` cria os locais já na ordem nova |

SHA-256:
- `supabase/migrations/0079_m56_sync_ndp_estoque_baixa_e_view.sql`: `055a9127a3fb0cd2f751e76fc7baddf84e3a3e234b7572b4eabd5b8a5176a80c`
- `supabase/sql-manual/20261218-1832-m56-sync-ndp-01-0079.sql`: `1af5e5e58e95934df79f4b3cef299257c9c80d0af7b125a285dcb87a02e606b9`

## 5. O que falta (passos JOAQUIM)
1. ~~Rodar o SQL da `0079` no TESTE~~ feito 18/12: 9 checagens, 9 ok, 0 falhas (M2 resolvido).
2. Decidir M1 (filtrar o "esqueci a senha" pela empresa). **Decisão do Joaquim em 19/12/2026:** o M1 vem da NDP (commit `096a8fa`, já testado lá), na SYNC-NDP-02, junto com as demais mudanças da NDP. Não será corrigido à parte aqui.
3. "commit local" e "push" desta sincronização.
4. Gravar o lembrete no CLAUDE.md/AGENTS.md da NDP (escrita em outro repositório).
5. Depois do 1: avançar o marco em `docs/m56/NDP-BASE.md` para `0a80f07` / `0063`.
