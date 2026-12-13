<!-- BEGIN:nextjs-agent-rules -->

## This is NOT the Next.js you know

This version has breaking changes — APIs, conventions, and file structure may all differ from your training data. Read the relevant guide in `node_modules/next/dist/docs/` (resolved from this file's directory; in monorepos the `next` package may not be visible from the repo root) before writing any code. Heed deprecation notices.

This block is written and re-added by `next dev` — verify at `node_modules/next/dist/server/lib/generate-agent-files.js`. Removing it from a diff only re-creates the uncommitted change; committing it with your work keeps the tree clean.

<!-- END:nextjs-agent-rules -->

# AGENTS.md - apps/loja (Connection Cyber)

Loja de assinaturas servida em `connectioncyber.com.br/loja`. Parecer: `../../PARECER-TECNICO-M55-LOJA-CONNECTIONCYBER.md`.

- Next 16 com `basePath: "/loja"` (`src/lib/base.ts`). `Link` e `redirect()` prefixam sozinhos; `<a href>`, `next/image src`, `form action` e URL absoluta usam `comBase()`.
- Porta local 3031. Nunca `npm run build` com o `next dev` ligado. Para parar servidor, só pelo PID da porta, nunca matar todos os `node`.
- Banco: Supabase da plataforma, tabelas `loja_*` (migration 0070). Perfil em `public.users`, admin = papel `admin` em `user_roles`.
- Acesso só nasce do webhook do Mercado Pago (idempotente em `loja_webhook_events`).
- Gates: `npm test` (unidade + banco em PGlite), `npm run type-check`, `npm run lint`, `npm run build`.
- Segredos só em `.env.local` e no painel da Vercel.
