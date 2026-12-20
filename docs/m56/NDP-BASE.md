# Marco da Nuvem de Papel (NDP) no espelho da M56

A NDP continua em produção e é a referência do espelho (decisão do Joaquim, 18/12/2026). Este arquivo diz até onde ela já foi trazida para cá. O hook de início de sessão (`node scripts/m56-ndp-diff.mjs --hook`, em `.claude/settings.json`) lê as duas linhas `ndp_codigo` e `ndp_migration` e avisa, ao abrir a sessão, quando o `origin/staging` da NDP passou deste ponto.

| Item | Valor |
|---|---|
| Origem (só leitura) | `F:\newproject\nuvem-de-papel\nuvem-de-papel-staging`, ref `origin/staging` |
| GitHub da origem | https://github.com/nuvem-de-papel/nuvem-de-papel |

<!-- linhas lidas pelo hook; mudar só ao fechar uma sincronização -->
ndp_codigo: f63ad15
ndp_migration: 0064

## Histórico
| Data | Sincronização | De → até | Relatório |
|---|---|---|---|
| 15 a 16/12/2026 | G1 e G2 (cópia inicial) | migrations até `0061` (`ddd84a1`); código `bda65d3` | `RELATORIO-M56-G1-ESPELHO-NDP.md`, `RELATORIO-M56-G2-VITRINE-ESPELHO.md` |
| 18 e 19/12/2026 | SYNC-NDP-01 (concluída; `0079` no TESTE, 9/9 ok; M1 vai na SYNC-NDP-02) | `bda65d3` → `0a80f07`; `0062` e `0063` | `RELATORIO-M56-SYNC-NDP-01.md` |
| 19/12/2026 | SYNC-NDP-02 (`0080` no TESTE, 12/12 ok; M1 fechado; commit `918232b` com push em 19/12; variáveis da Vercel adiadas até o projeto `connectioncyber-vitrine`) | `0a80f07` → `2a7514f`; `0064` | `RELATORIO-M56-SYNC-NDP-02.md` |
| 19/12/2026 | SYNC-NDP-03 (sem migration; "esqueci a senha" opção 1 e `/conta/criar`; validada no localhost; commit `49efb0a` com push em 19/12) | `2a7514f` → `f63ad15`; `0064` | `RELATORIO-M56-SYNC-NDP-03.md` |

## Arquivos que divergem da NDP de propósito
Na próxima sincronização, um diff da NDP nestes arquivos não entra direto: tem de ser juntado à mão, mantendo o que é só da M56.

| Arquivo (`apps/storefront/src/`) | Desde | Por quê |
|---|---|---|
| `components/produtos/SeletorGrade.tsx` (só existe aqui) | G3, 19/12/2026 | Seletores Cor e Tamanho (D22) |
| `app/produtos/[sku]/page.tsx` | G3 | Usa o `SeletorGrade` quando a grade tem tamanho; o seletor da NDP fica para grade sem tamanho |
| `lib/products.ts` | G3 | Campo `tamanho`; grade buscada com 2 consultas `.eq` (achado A3); galeria com fotos 1 a 5 |
| `components/produtos/GaleriaProduto.tsx` | G3 | Mostra 6 fotos (capa + 5, D21) |
| `components/produtos/ProductActions.tsx`, `app/checkout/actions.ts` | G3 | Nome "Produto (Azul · M)" no carrinho e no pedido |
| `app/configuracoes/cadastro/actions.ts`, `components/conta/CadastrosTelaUnica.tsx` | G3 | Tamanho, lista de tamanhos da loja e envio de fotos no painel |
| `lib/grade.ts`, `lib/grade-empresa.ts`, `lib/foto-produto.ts` (só existem aqui) | G3 | Regras da grade com tamanho e das fotos |

## Como sincronizar (resumo)
1. `node scripts/m56-ndp-diff.mjs` (só leitura): lista commits, migrations e arquivos novos da NDP desde o marco.
2. Gravar `RELATORIO-M56-SYNC-NDP-NN.md`, com cada commit classificado em IGUAL, AJUSTE ou FORA.
3. Código: aplicar o diff de `src/` da NDP em `apps/storefront/src`, com a empresa (`getCurrentTenantId()`) no lugar de `NUVEM_DE_PAPEL_TENANT_ID` e a marca (`getMarca()`) no lugar dos textos da NDP.
4. Banco: cada migration nova da NDP vira uma migration nossa (`00NN_m56_sync_...`) com preflight, teste, rollback e verificação; a empresa fixa `…0001` vira `tenant_id`. O Joaquim roda no TESTE.
5. Só depois de testar: atualizar as linhas `ndp_codigo` e `ndp_migration` acima.
