# Parecer Técnico M55-G0 - Loja ConnectionCyber em connectioncyber.com.br/loja

**Data:** 10/12/2026
**Módulo:** M55 - Loja de assinaturas (antigo portal-vendas) dentro da plataforma
**Ambiente:** staging (`ozvylnaipubrmaadikvk`, religado em 10/12/2026)
**Status:** aprovado pelo Joaquim em 10/12/2026 (plano de 5 passos); G0 a G2 feitos, 0070 no staging

## 1. Contexto e objetivo

A loja (vitrine, planos Essencial/Negócio/Completo, assinatura mensal ou anual pelo
Mercado Pago Preapproval, área "Minhas compras" e painel admin) nasceu num repositório
próprio (`connection-cyber-so/portal-vendas`) com Supabase próprio
(`vkjkwtskqaeuqsarnvsb`). O Joaquim decidiu trazê-la para esta plataforma para ter:

- um endereço só: `connectioncyber.com.br/loja` (links para cliente no formato `/loja/...`);
- um login só (`auth.users` + `public.users` da plataforma);
- um painel só (`apps/platform`) para a loja e o financeiro (contas a pagar e a receber,
  10 contratos antigos de R$ 110 com vencimento no dia 21 ou próximo dia útil);
- sem custo novo de Supabase (o projeto da loja é pausado; o staging da plataforma volta).

Lançamento adiado de 14/12 para cerca de 21/12/2026, já na versão integrada.

## 2. Decisão

1. **`apps/loja`** é a loja copiada sem mudar o visual: Next 16.4.6, React 19.3, porta
   3031, `basePath: "/loja"`. Caminhos que o Next não prefixa sozinho (`<a href>`,
   `next/image src`, `form action`, redirect com URL absoluta) usam `comBase()` de
   `src/lib/base.ts`. `urlDoSite()` já devolve o endereço com `/loja`.
2. **Tabelas com prefixo `loja_`** (migration 0070), porque `public.payments` já existe
   (0001): `loja_subscriptions`, `loja_payments`, `loja_entitlements`,
   `loja_webhook_events`, `loja_audit_logs`. Separadas do M25 (`saas_*`), que cria
   empresa; a loja só libera acesso a produto.
3. **Perfil e papel da plataforma**: o dono é `public.users` (criado pelo
   `handle_new_user` da 0045). Admin da loja = papel `admin` em `user_roles`
   (`loja_usuario_eh_admin`). `suporte` não concede acesso. Metadado do cadastro nunca
   vira admin.
4. **Acesso só nasce do webhook** do Mercado Pago, idempotente em `loja_webhook_events`.
   Pagamento aprovado estende `paid_until` (mensal +1 mês, anual +1 ano); estorno ou
   chargeback revoga; cancelada mantém o acesso até o fim do período pago. Acesso manual
   só por admin, com motivo, e fica em `loja_audit_logs`.
5. **Guarda fiscal**: `loja_payments.owner_user_id` é `on delete restrict`; conta com
   pagamento não é apagada. O rollback recusa rodar se houver pagamento aprovado.

## 3. Segurança

- RLS nas 5 tabelas. Cliente lê só o que é dele (subscriptions, payments, entitlements).
  Webhooks e auditoria sem policy: só `service_role`.
- Grants explícitos; `anon` sem nada. Funções `security definer` com `search_path = ''`;
  `authenticated` executa só `loja_eh_admin` e `loja_tem_acesso`.
- Segredos (token do Mercado Pago, Resend, service role) só no `.env.local` e na Vercel.

## 4. Evidência (10/12/2026, local)

- `apps/loja`: `npm test` 27/27 (unidade) + 18/18 (banco em PGlite com a 0045 real e a
  0070); `type-check`, `lint` e `build` limpos (21 rotas sob `/loja`); `npm audit` sem
  vulnerabilidade; varredura de segredos OK.
- Teste HTTP local (`next start`): `/loja`, `/loja/entrar`, `/loja/termos`,
  `/loja/demo/casa-de-bolos` 200; rotas protegidas 307 para `/loja/entrar`; nenhum link
  interno sem `/loja`.
- SQL: preflight 0070, migration 0070, `supabase/tests/0070_m55_loja_assinaturas.test.sql`
  e rollback rodados em PGlite; teste sem resíduo; rollback remove as 5 tabelas.
- CI: job `loja` em `.github/workflows/quality.yml` (test, type-check, lint, build) e
  `loja` no audit de dependências.

## 5. Riscos

1. **Webhook único por aplicação no Mercado Pago**: a aplicação aceita uma URL. Em
   produção, se o site já usa o webhook (M25), a loja precisa ser roteada a partir dele
   ou usar outra aplicação. Decidir antes do G5.
2. **Multi-zones**: `apps/site` precisa de rewrite `/loja` → deploy da loja. Cookies de
   sessão do Supabase passam a ser do mesmo domínio que o site.
3. Clientes já cadastrados no Supabase da loja não migram sozinhos (staging: só teste).
4. `portal-vendas-staging` (`vkjkwtskqaeuqsarnvsb`) pausado em 10/12/2026; retomável até 14/01/2028.

## 6. Gates

| Gate | Escopo | Estado |
|---|---|---|
| G0 | Este parecer | feito |
| G1 | `apps/loja` + CI | feito local, sem commit |
| G2 | 0070 aplicada no staging (preflight, teste, verificação) | feito 10/12/2026: preflight OK, teste OK, pós-aplicação 7/7 |
| G3 | Painel `apps/platform`: loja + contas a pagar/receber + 10 contratos | a fazer |
| G4 | `apps/site`: botão Loja + rewrite `/loja` | a fazer |
| G5 | Vercel, webhook MP, teste ponta a ponta, lançamento ~21/12 | a fazer |

Produção (`qfggetvashdxyuvlhihq`) intocada. Nada em produção sem aprovação escrita.
