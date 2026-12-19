# RELATÓRIO M56 · Auditoria depois da SYNC-NDP-02

| Campo | Valor |
|---|---|
| Data | 19/12/2026 |
| Ambiente | TESTE (`ozvylnaipubrmaadikvk`), só em arquivo e no lab local. Produção fora do escopo |
| Ramo | `feat/m56-piloto-mania-de-modas` (base `8d41d16`; a sincronização está sem commit) |
| Sincronização auditada | `RELATORIO-M56-SYNC-NDP-02.md` (NDP `0a80f07` → `2a7514f`) |

## 1. Resultado em uma linha
**0 bloqueios, 2 achados médios (anotados para o 2º cliente, não travam o piloto), 4 baixos.** O M1 da SYNC-01 está fechado. A lacuna "pgTAP da 0079 não rodou" está fechada.

## 2. O que foi conferido e como
| Frente | Como | Resultado |
|---|---|---|
| Empresa em toda leitura e gravação do e-mail | Leitura dos 31 arquivos; o cliente admin é `comEscopoDaEmpresa()` (filtra e grava `tenant_id` sempre) | ok |
| Restos da NDP (empresa fixa, `profiles`, endereço, logo) | `grep` em `app/email`, `api/email`, `lib/email*`, `components/email` | 0 restos (só comentários que explicam a troca) |
| Isolamento no banco | pgTAP adversarial da `0080` (12): conta, pasta, regra, chave e dono de outra empresa; `anon`/`authenticated` nas tabelas novas | 12/12 |
| Regras da caixa (RLS) | pgTAP da `0080` (22): master vê tudo, dono vê a sua, chave vê a da empresa, outra empresa nada | 22/22 |
| Dados que já existem | `0080` aplicada sobre 3 empresas sintéticas com mensagens antigas | conta empresa com o endereço certo, pastas preenchidas |
| Pacote do SQL Editor | rodado inteiro no lab e de novo (repetição) | 12/12; repetição recusada pelo preflight |
| `0079` (lacuna da SYNC-01) | pgTAP no mesmo lab | 14/14 e 9/9 (teste 14 corrigido, §3) |
| Vitrine | Node 22: `npm test`, `type-check`, `lint`, `build` | 14/14, ok, 0 erros, ok |
| Segurança de rede | `buscarSeguindoRedirectsSeguros` (SSRF em cada salto), OAuth Outlook (state cifrado + nonce em cookie httpOnly, 10 min) | ok |
| Segredos | credenciais IMAP/OAuth cifradas (AES-256-GCM, `EMAIL_CRED_KEY`); `email_accounts` sem leitura para `authenticated` | ok |

## 3. Achados

### Médios (não travam o piloto de uma empresa)
| # | Achado | Onde | Proposta |
|---|---|---|---|
| A1 | A busca periódica das contas Gmail/Outlook só alcança a empresa do endereço chamado (o cliente admin é preso à empresa do domínio). Com 2 ou mais empresas, a VPS-A e o cron precisam chamar `/api/email/sync` em cada domínio | `api/email/sync/route.ts`, `lib/email-sync.ts` | Hoje só a Mania usa: sem ação. No 2º cliente: um POST por domínio na VPS-A (lista de domínios ativos) |
| A2 | O retorno do login da Microsoft é `https://<domínio>/api/email/outlook/retorno`: cada domínio de empresa precisa estar no app do Azure | `api/email/outlook/*` | Registrar o domínio da Mania ao criar o app; anotar no checklist de empresa nova |

### Baixos (anotados, sem ação agora)
| # | Achado | Onde | Proposta |
|---|---|---|---|
| B1 | Cookie do OAuth com prefixo da NDP (`np_ms_nonce`) | `api/email/outlook/*` | Manter igual à NDP (facilita a próxima sincronização); cada domínio tem o seu |
| B2 | Comentários citam a numeração da NDP ("0062", "0064") | `configuracoes/cadastro/actions.ts`, `lib/email-acesso.ts` (este já cita as duas) | Só leitura; sem efeito |
| B3 | Trocar ou perder `EMAIL_CRED_KEY` invalida as credenciais gravadas: as contas Gmail/Outlook precisam ser reconectadas | `lib/email-cripto.ts` | Guardar a chave junto dos outros segredos da Vercel; nunca trocar sem avisar |
| B4 | O teste 14 da `0079` esperava a mensagem errada (a trava da 0073 recusava antes). A trava sempre funcionou; o teste agora troca por item da mesma empresa | `supabase/tests/0079_…test.sql` | Corrigido nesta sincronização |

Os baixos da SYNC-01 (B1 `verProc` NF-e, B2 chaves `ndp_` do navegador, B3 avisos `<img>`, B4 host do link de senha) continuam como estavam.

### Fechados
- **M1 (SYNC-01):** "esqueci a senha" só manda link se o e-mail estiver em `varejo_profiles` ou `customers` da empresa atual (NDP `096a8fa`, adaptado).
- **Lacuna pgTAP 0079:** rodou no lab (14/14, 9/9).

### Lacunas de teste
1. A vitrine continua sem e2e (os e2e da NDP usam servidores IMAP/SMTP falsos e ficaram fora).
2. Gmail e Outlook reais só podem ser testados depois das variáveis na Vercel e de uma conta de teste (passo do Joaquim).

## 4. Evidência do lab (19/12/2026)
- Container `cc-lab-0080` (imagem PostgreSQL 17 do Supabase), migrations `0001` a `0079` aplicadas, stub de `storage` e `pgtap`. Removido no fim (`docker rm -f cc-lab-0080`). O banco local `supabase_db_connectioncyber` não foi tocado.
- Backfill: empresa A → `loja@empresaa.test` (último remetente), empresa B → `contato@lojab.test` (cadastro, nome "Loja B"), 1 chave de gerente por empresa; "Pedido 1" em `sent`, "Re: Pedido 1" em `inbox`.
- Ajuste de teste: a imagem do lab tem o `auth.uid()` antigo (lê `request.jwt.claim.sub`). Os testes gravam as duas chaves; no Supabase atual vale `request.jwt.claims`.

## 5. O que falta (passos JOAQUIM)
1. Rodar `supabase/sql-manual/20261219-0515-m56-sync-ndp-02-0080.sql` no TESTE. Esperado: `0080 | 12 | 12 | 0`.
2. Variáveis da Vercel: `EMAIL_CRED_KEY`, `CRON_SECRET`, `MS_CLIENT_ID`, `MS_CLIENT_SECRET`, `RESEND_FROM`.
3. "commit local" e "push".
4. Depois: o Claude avança o marco `NDP-BASE.md` para `2a7514f` / `0064`.
