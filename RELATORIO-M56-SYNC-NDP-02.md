# RELATÓRIO M56 · SYNC-NDP-02: Nuvem de Papel → espelho da Mania de Moda

| Campo | Valor |
|---|---|
| Situação | `GATE_CONCLUIDO` (19/12/2026): `0080` aplicada no TESTE pelo Joaquim (12/12 ok); marco avançado para `2a7514f` / `0064`; commit `918232b` com push. Variáveis da Vercel adiadas até o projeto `connectioncyber-vitrine` (decisão do Joaquim, 19/12) |
| Ambiente | TESTE (`ozvylnaipubrmaadikvk`). Produção (`qfggetvashdxyuvlhihq`) fora do escopo |
| Origem (só leitura) | `F:\newproject\nuvem-de-papel\nuvem-de-papel-staging`, `origin/staging` |
| Marco anterior | código `0a80f07` (18/12), migrations até `0063` |
| Alvo | `2a7514f` (19/12), migrations até `0064` |
| Escopo aprovado | `docs/m56/SYNC-NDP-02-CHECKPOINT-PONTA-A-PONTA.md` (19/12/2026, "executar tudo de ponta a ponta") |
| Base | `8d41d16` (SYNC-NDP-01 fechada), ramo `feat/m56-piloto-mania-de-modas` |

## 1. Decisões que regem esta sincronização
1. As mesmas da SYNC-NDP-01: a NDP é a referência; `NUVEM_DE_PAPEL_TENANT_ID` → `getCurrentTenantId()`; nome, logo, remetente e endereço da NDP → `getMarca()` / `tenant_company`.
2. `profiles` da NDP → `varejo_profiles` (uma linha por empresa; o id da pessoa é `user_id`, o id do Auth).
3. O achado M1 da auditoria SYNC-01 ("esqueci a senha" para qualquer conta) entra pela correção da própria NDP (`096a8fa`), presa à empresa atual (Joaquim, 19/12).

## 2. O que mudou na NDP (5 commits de código + 1 de docs, 1 migration, 31 arquivos de `src/`)
Legenda: **IGUAL** entra sem mudança · **AJUSTE** entra adaptado · **FORA** não entra.

| # | Commit | O que faz | Classe | O que muda aqui |
|---|---|---|---|---|
| 1 | `af815c4` | Busca web segue cada redirecionamento pelo mesmo filtro de SSRF; salvar produto confere GTIN e estoque antes de gravar e desfaz produto novo que falhou | IGUAL | `fornecedor-import.ts` idêntico. `cadastro/actions.ts`: mesmo trecho; a conferência do GTIN fica presa à empresa pelo cliente admin com escopo (o índice aqui é `(tenant_id, gtin)`, 0073). e2e FORA |
| 2 | `096a8fa` | "Esqueci a senha" só manda link para conta da loja | AJUSTE | `profiles` → `varejo_profiles`, filtro `tenant_id` da empresa atual, texto "conta na loja" e nome da marca no e-mail. Fecha o M1. e2e FORA |
| 3 | `c6aafcc` | E-mail: anexar arquivos, baixar todos em .zip, apagar recebida | IGUAL | `email-anexos.ts`, `zip.ts`, `next.config.mjs` idênticos. `CaixaEmail.tsx` foi substituído no commit 5. e2e e `mapa-estrutural.html` FORA |
| 4 | `a9fafd8` | Cliente de e-mail completo: contas Gmail/Outlook, chave do master, pastas, regras, rascunho, Lixo, busca periódica | AJUSTE | Ver §2.1. Banco: NDP `0064` → nossa `0080` (§3) |
| 5 | `2521456` | Docs da NDP registram a loja como referência do espelho M56 | **FORA** | Só AGENTS/CLAUDE.md da NDP |

Os 4 merges (`f572c71`, `c4f5579`, `76f2cf6`, `2a7514f`) não trazem conteúdo próprio.

### 2.1 Ajustes do commit `a9fafd8`
| Arquivo | Ajuste |
|---|---|
| `app/email/page.tsx` | Título sem "Nuvem de Papel"; lista de gestores de `varejo_profiles` (`user_id`) |
| `app/email/actions-contas.ts` | Pessoa da chave lida em `varejo_profiles` por `user_id` (o cliente admin prende à empresa) |
| `lib/email-acesso.ts` | Mesma regra da `email_pode_ver_conta` da `0080`, com `varejo_profiles` |
| `lib/email-envio.ts` | Remetente de `remetenteFormatado()` (empresa), não o endereço fixo da NDP; sem `RESEND_FROM` válido, recusa |
| `lib/email.ts` | Sem `contato@nuvemdepapel` como padrão; remetente com nome da empresa e sem aspas, `<>`, `\` ou quebra de linha |
| `components/email/cliente/ClienteEmail.tsx` | Logo de `useMarca().logoUrl`, não `/logo/nuvem-de-papel.png` |
| `api/webhooks/resend/route.ts` | Empresa do endereço (`getCurrentTenantId()`) |
| Os outros 22 arquivos | Idênticos à NDP (`actions.ts`, `email.css`, rotas Outlook e sync, `email-gmail/outlook/sync/cripto`, componentes do cliente) |
| `package.json` | Mesmas faixas da NDP (`@tiptap/* ^3.35.3`, `imapflow ^2.15.0`, `mailparser ^3.15.5`, `nodemailer ^10.6.8`, tipos). `hoodiecrow-imap` e `smtp-server` FORA (só e2e) |
| `vercel.json` | Cron diário `/api/email/sync` (41 6 * * *) |

## 3. Banco: migration nova
| NDP | Nossa | O que leva |
|---|---|---|
| `0064_email_cliente.sql` | `0080_m56_sync_ndp_email_cliente.sql` | `email_accounts`, `email_account_access`, `email_folders`, `email_rules`; colunas de conta, pasta, Lixo e rascunho em `email_messages`; gatilhos de chegada (conta empresa, pasta padrão, regras), de pasta (ciclo, apagar devolve à Entrada); `email_pode_ver_conta`; policy `email_messages_caixa_le` |

Diferenças em relação à NDP, além da empresa:
1. Sem o endereço fixo da NDP. A conta "empresa" nasce do último remetente, do último destino recebido ou do e-mail do `tenant_company`; o nome vem da fantasia ou do nome da empresa.
2. FKs compostas `(tenant_id, …)` em tudo: conta, chave, pasta, regra e mensagem nunca apontam para outra empresa nem para pasta de outra conta.
3. Dono e chave precisam estar em `varejo_profiles` da mesma empresa.
4. Regra de domínio sem `LIKE` (sem curinga `%`/`_`); pega subdomínio.
5. Funções `security definer` com `search_path` vazio; `anon` sem execute; tabelas novas com RLS e sem policy (só `service_role`).

Arquivos: `supabase/migrations/0080_…sql`, `preflight/0080_…_preflight.sql`, `tests/0080_….test.sql` (22), `tests/0080_….adversarial.test.sql` (12), `rollback/0080_….rollback.sql`, `verification/m56_0080_post_apply.sql` (12), gerador `validation/build-0080-transaction.mjs` e pacote `sql-manual/20261219-0515-m56-sync-ndp-02-0080.sql` (SHA-256 `605e2f01c33f520b8fdaa9f4ba429dcb4b70bdcac2ff93e0fd99d2595e937146`).

## 4. Validação (19/12/2026)
| Checagem | Resultado |
|---|---|
| Lab Docker descartável `cc-lab-0080` (PostgreSQL 17, 0001 a 0079 aplicadas) | criado e removido no fim; o banco local do Supabase não foi tocado |
| `0080` sobre dados antigos (2 empresas com mensagens, 1 só com cadastro) | contas empresa com o endereço certo, pastas preenchidas, gerentes com chave |
| Verificação pós-aplicação | 12/12 |
| Rollback → preflight de novo | ok (volta ao estado 0079) |
| pgTAP `0080` | 22/22 |
| pgTAP `0080` adversarial | 12/12 |
| pgTAP `0079` (lacuna da SYNC-01) | 14/14 e 9/9, depois de corrigir o teste 14 (esperava a mensagem errada; a trava funciona) |
| Pacote do SQL Editor, rodado inteiro | 1 linha: `0080`, 12, 12, 0. Segunda vez: preflight recusa, nada muda |
| Vitrine (Node 22.23.4) | `npm test` 14/14, `type-check` ok, `lint` 0 erros (3 avisos `<img>` antigos), `build` ok |

## 5. Fora desta sincronização
1. `e2e/*.cjs` da NDP (inclui os servidores IMAP/SMTP falsos) e as dependências `hoodiecrow-imap` / `smtp-server`.
2. `docs/mapa-estrutural.html`, `docs/email-cliente-guia.md` e as notas no AGENTS/CLAUDE.md da NDP (`2521456`).
3. Remetente, endereço, nome e logo da NDP.

## 6. Passos do Joaquim
1. ~~Rodar o pacote da `0080` no TESTE~~: feito em 19/12/2026, `0080 | 12 | 12 | 0`.
2. Variáveis na Vercel do projeto da vitrine: `EMAIL_CRED_KEY` (32 bytes em base64), `CRON_SECRET`, `MS_CLIENT_ID` / `MS_CLIENT_SECRET` (app Azure com retorno `https://<domínio>/api/email/outlook/retorno`), `RESEND_FROM`.
3. ~~"commit local" e "push"~~: feito em 19/12/2026, `918232b` em `origin/feat/m56-piloto-mania-de-modas`.
4. ~~Avançar `docs/m56/NDP-BASE.md`~~: feito em 19/12/2026 (`2a7514f` / `0064`).

Auditoria: `RELATORIO-M56-AUDITORIA-POS-SYNC-02.md`. Andamento: `docs/m56/SYNC-NDP-02-CHECKPOINT-PONTA-A-PONTA.md`.
