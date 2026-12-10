// Testa a migration 0070 (M55, loja) num Postgres em memoria (PGlite): sem Docker e sem banco remoto.
// Carrega um minimo da plataforma (supabase-shim.sql), o handle_new_user real (0045) e a 0070.
// Rodar: npm run test:db
import { test, before } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { randomUUID } from "node:crypto";
import { PGlite } from "@electric-sql/pglite";

const aqui = dirname(fileURLToPath(import.meta.url));
const migrations = join(aqui, "..", "..", "..", "supabase", "migrations");
let db;

async function criarUsuario({ nome = "Fulano Teste", admin = false } = {}) {
  const id = randomUUID();
  await db.query("insert into auth.users (id, email, raw_user_meta_data) values ($1, $2, $3)", [
    id,
    `${id}@Teste.Local`,
    JSON.stringify({ full_name: nome, role: "admin" }),
  ]);
  if (admin) {
    await db.query(
      "insert into public.user_roles (user_id, role_id) select $1, id from public.roles where nome = 'admin'",
      [id],
    );
  }
  return id;
}

// Executa fn como usuario autenticado (uid) ou anonimo (uid = null), numa transacao.
async function como(uid, fn) {
  return db.transaction(async (tx) => {
    if (uid) {
      await tx.query("select set_config('request.jwt.claim.sub', $1, true)", [uid]);
      await tx.exec("set local role authenticated");
    } else {
      await tx.exec("set local role anon");
    }
    return fn(tx);
  });
}

let seq = 1;
async function criarAssinatura(uid, { cycle = "mensal", plan = "negocio" } = {}) {
  const pre = `pre-${seq++}`;
  const r = await db.query(
    "insert into public.loja_subscriptions (owner_user_id, preapproval_id, plan, cycle, amount_cents) values ($1, $2, $3, $4, 14900) returning id",
    [uid, pre, plan, cycle],
  );
  return { id: r.rows[0].id, pre };
}

const pagar = (pre, paymentId, status, paidAt = "2026-12-02T12:00:00Z") =>
  db.query("select * from public.loja_registrar_pagamento($1, $2, $3, 14900, $4)", [pre, paymentId, status, paidAt]);

const conceder = (owner, produto, origem, origemId, actor, motivo = "assinatura paga") =>
  db.query("select public.loja_conceder_acesso($1, $2, $3, $4, null, $5, $6) as id", [owner, produto, origem, origemId, motivo, actor]);

const temAcesso = (uid, produto) =>
  como(uid, async (tx) => (await tx.query("select public.loja_tem_acesso($1) as ok", [produto])).rows[0].ok);

const TABELAS = ["loja_subscriptions", "loja_payments", "loja_entitlements", "loja_webhook_events", "loja_audit_logs"];

before(async () => {
  db = new PGlite();
  await db.exec(readFileSync(join(aqui, "supabase-shim.sql"), "utf8"));
  await db.exec(readFileSync(join(migrations, "0045_handle_new_user_drift_fix.sql"), "utf8"));
  await db.exec(readFileSync(join(migrations, "0070_m55_loja_assinaturas.sql"), "utf8"));
});

test("RLS habilitado em todas as tabelas da loja", async () => {
  const { rows } = await db.query(
    "select relname from pg_class c join pg_namespace n on n.oid = c.relnamespace where n.nspname = 'public' and c.relkind = 'r' and relname like 'loja_%' and c.relrowsecurity",
  );
  assert.deepEqual(rows.map((r) => r.relname).sort(), [...TABELAS].sort());
});

test("toda funcao loja_ security definer fixa search_path vazio", async () => {
  const { rows } = await db.query(
    "select proname, proconfig from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and proname like 'loja_%'",
  );
  assert.equal(rows.length, 8);
  for (const r of rows) assert.deepEqual(r.proconfig, ['search_path=""'], r.proname);
});

test("cadastro cria o perfil unico em public.users, sem papel de admin", async () => {
  const u = await criarUsuario({ nome: "Maria Silva" });
  const p = (await db.query("select nome, email from public.users where id = $1", [u])).rows[0];
  assert.deepEqual(p, { nome: "Maria Silva", email: `${u}@teste.local` });
  assert.equal(await como(u, async (tx) => (await tx.query("select public.loja_eh_admin() as ok")).rows[0].ok), false);
});

test("admin vem de user_roles da plataforma", async () => {
  const adm = await criarUsuario({ admin: true });
  assert.equal(await como(adm, async (tx) => (await tx.query("select public.loja_eh_admin() as ok")).rows[0].ok), true);
});

test("anonimo nao le nenhuma tabela da loja", async () => {
  for (const t of TABELAS) {
    await assert.rejects(como(null, (tx) => tx.query(`select * from public.${t}`)), /permission denied/, t);
  }
});

test("cliente A nao ve assinatura, pagamento nem direito do cliente B", async () => {
  const a = await criarUsuario();
  const b = await criarUsuario();
  const adm = await criarUsuario({ admin: true });
  const sub = await criarAssinatura(b);
  await pagar(sub.pre, "pay-b1", "approved");
  await conceder(b, "pdv-adega", "assinatura", sub.id, adm);
  for (const t of ["loja_subscriptions", "loja_payments", "loja_entitlements"]) {
    const r = await como(a, (tx) => tx.query(`select * from public.${t} where owner_user_id = $1`, [b]));
    assert.equal(r.rows.length, 0, t);
  }
  const proprio = await como(b, (tx) => tx.query("select * from public.loja_entitlements"));
  assert.equal(proprio.rows.length, 1);
});

test("cliente nao escreve em assinatura, pagamento, direito, webhook nem auditoria", async () => {
  const u = await criarUsuario();
  for (const sql of [
    `insert into public.loja_subscriptions (owner_user_id, plan, cycle, amount_cents) values ('${u}', 'completo', 'anual', 1)`,
    `insert into public.loja_entitlements (owner_user_id, product_slug, origin) values ('${u}', 'pdv-adega', 'cortesia')`,
    `insert into public.loja_payments (owner_user_id, payment_id, status, amount_cents) values ('${u}', 'x', 'approved', 1)`,
    "insert into public.loja_webhook_events (event_key, topic, resource_id) values ('k', 't', 'r')",
    "insert into public.loja_audit_logs (action) values ('x')",
    "update public.loja_subscriptions set status = 'authorized'",
  ]) {
    await assert.rejects(como(u, (tx) => tx.query(sql)), /permission denied/, sql);
  }
});

test("funcoes de servidor nao rodam como cliente", async () => {
  const u = await criarUsuario();
  for (const sql of [
    "select public.loja_sincronizar_assinatura('pre-x', 'authorized', null)",
    "select * from public.loja_registrar_pagamento('pre-x', 'p', 'approved', 1, null)",
    `select public.loja_conceder_acesso('${u}', 'pdv-adega', 'cortesia', null, null, 'x', '${u}')`,
    `select public.loja_revogar_acesso('${u}', 'x', '${u}')`,
    `select public.loja_usuario_eh_admin('${u}')`,
  ]) {
    await assert.rejects(como(u, (tx) => tx.query(sql)), /permission denied/, sql);
  }
});

test("webhook repetido: event_key unico recusa o segundo", async () => {
  await db.query("insert into public.loja_webhook_events (event_key, topic, resource_id) values ('req-1', 'payment', '123')");
  const r = await db.query(
    "insert into public.loja_webhook_events (event_key, topic, resource_id) values ('req-1', 'payment', '123') on conflict (event_key) do nothing",
  );
  assert.equal(r.affectedRows, 0);
});

test("pagamento aprovado estende o prazo uma vez so; anual soma 12 meses", async () => {
  const u = await criarUsuario();
  const mensal = await criarAssinatura(u);
  await pagar(mensal.pre, "pay-m1", "approved");
  await pagar(mensal.pre, "pay-m1", "approved");
  const m = (await db.query("select paid_until from public.loja_subscriptions where id = $1", [mensal.id])).rows[0];
  assert.equal(m.paid_until.toISOString(), "2027-01-02T12:00:00.000Z");
  assert.equal((await db.query("select count(*)::int as n from public.loja_payments where subscription_id = $1", [mensal.id])).rows[0].n, 1);

  await pagar(mensal.pre, "pay-m2", "approved", "2026-12-30T12:00:00Z");
  const m2 = (await db.query("select paid_until from public.loja_subscriptions where id = $1", [mensal.id])).rows[0];
  assert.equal(m2.paid_until.toISOString(), "2027-02-02T12:00:00.000Z");

  const anual = await criarAssinatura(u, { cycle: "anual" });
  await pagar(anual.pre, "pay-a1", "approved");
  const a = (await db.query("select paid_until from public.loja_subscriptions where id = $1", [anual.id])).rows[0];
  assert.equal(a.paid_until.toISOString(), "2027-12-02T12:00:00.000Z");
});

test("cobranca pendente nao estende o prazo; aprovada depois estende", async () => {
  const u = await criarUsuario();
  const s = await criarAssinatura(u);
  await pagar(s.pre, "pay-p1", "pending");
  assert.equal((await db.query("select paid_until from public.loja_subscriptions where id = $1", [s.id])).rows[0].paid_until, null);
  await pagar(s.pre, "pay-p1", "approved");
  assert.ok((await db.query("select paid_until from public.loja_subscriptions where id = $1", [s.id])).rows[0].paid_until);
});

test("acesso manual: so admin concede, motivo obrigatorio, prazo segue o periodo pago", async () => {
  const u = await criarUsuario();
  const adm = await criarUsuario({ admin: true });
  const s = await criarAssinatura(u);
  await pagar(s.pre, "pay-c1", "approved", new Date().toISOString());

  await assert.rejects(conceder(u, "crm-vendas", "assinatura", s.id, u), /sem_permissao/);
  await assert.rejects(conceder(u, "crm-vendas", "assinatura", s.id, adm, " "), /motivo_obrigatorio/);
  await conceder(u, "crm-vendas", "assinatura", s.id, adm);
  assert.equal(await temAcesso(u, "crm-vendas"), true);
  assert.equal(await temAcesso(u, "portal-ead"), false);

  const e = (await db.query("select e.valid_until = s.paid_until as igual from public.loja_entitlements e join public.loja_subscriptions s on s.id = e.origin_id where e.owner_user_id = $1", [u])).rows[0];
  assert.equal(e.igual, true);
  const log = (await db.query("select count(*)::int as n from public.loja_audit_logs where action = 'acesso.concedido' and actor_id = $1", [adm])).rows[0];
  assert.equal(log.n, 1);
});

test("papel suporte nao concede acesso (so admin)", async () => {
  const u = await criarUsuario();
  const sup = await criarUsuario();
  await db.query("insert into public.user_roles (user_id, role_id) select $1, id from public.roles where nome = 'suporte'", [sup]);
  await assert.rejects(conceder(u, "kit-posts", "cortesia", null, sup, "teste"), /sem_permissao/);
});

test("cancelada: acesso vale ate o fim do periodo pago e depois some", async () => {
  const u = await criarUsuario();
  const adm = await criarUsuario({ admin: true });
  const s = await criarAssinatura(u);
  await pagar(s.pre, "pay-x1", "approved", new Date().toISOString());
  await conceder(u, "cardapio", "assinatura", s.id, adm);
  await db.query("select public.loja_sincronizar_assinatura($1, 'cancelled', null)", [s.pre]);
  assert.equal(await temAcesso(u, "cardapio"), true);

  await db.query("update public.loja_entitlements set valid_until = now() - interval '1 second' where owner_user_id = $1", [u]);
  assert.equal(await temAcesso(u, "cardapio"), false);
  const sub = (await db.query("select status, cancelled_at is not null as tem from public.loja_subscriptions where id = $1", [s.id])).rows[0];
  assert.deepEqual(sub, { status: "cancelled", tem: true });
});

test("estorno revoga os direitos da assinatura e grava auditoria", async () => {
  const u = await criarUsuario();
  const adm = await criarUsuario({ admin: true });
  const s = await criarAssinatura(u);
  await pagar(s.pre, "pay-r1", "approved", new Date().toISOString());
  await conceder(u, "autozap", "assinatura", s.id, adm);
  await pagar(s.pre, "pay-r1", "refunded");
  assert.equal(await temAcesso(u, "autozap"), false);
  const log = (await db.query("select after from public.loja_audit_logs where action = 'pagamento.refunded' and target_id = 'pay-r1'")).rows[0];
  assert.deepEqual(log.after, { direitos_revogados: 1 });
});

test("revogar manual exige admin e motivo; nao repete", async () => {
  const u = await criarUsuario();
  const adm = await criarUsuario({ admin: true });
  const id = (await conceder(u, "kit-posts", "cortesia", null, adm, "parceria")).rows[0].id;
  await assert.rejects(db.query("select public.loja_revogar_acesso($1, 'x', $2)", [id, u]), /sem_permissao/);
  await assert.rejects(db.query("select public.loja_revogar_acesso($1, '', $2)", [id, adm]), /motivo_obrigatorio/);
  await db.query("select public.loja_revogar_acesso($1, 'fim da parceria', $2)", [id, adm]);
  assert.equal(await temAcesso(u, "kit-posts"), false);
  await assert.rejects(db.query("select public.loja_revogar_acesso($1, 'de novo', $2)", [id, adm]), /direito_inexistente/);
});

test("sincronizar_assinatura recusa status e id invalidos", async () => {
  const u = await criarUsuario();
  const s = await criarAssinatura(u);
  await assert.rejects(db.query("select public.loja_sincronizar_assinatura($1, 'approved', null)", [s.pre]), /status_invalido/);
  await assert.rejects(db.query("select public.loja_sincronizar_assinatura('nao-existe', 'authorized', null)"), /assinatura_inexistente/);
});

test("conta com pagamento nao pode ser apagada (guarda fiscal); sem pagamento pode", async () => {
  const pagou = await criarUsuario();
  const s1 = await criarAssinatura(pagou);
  await pagar(s1.pre, "pay-guarda-1", "approved");
  await assert.rejects(db.query("delete from auth.users where id = $1", [pagou]), /foreign key/);
  assert.equal((await db.query("select 1 from public.loja_payments where payment_id = 'pay-guarda-1'")).rows.length, 1);

  const naoPagou = await criarUsuario();
  await criarAssinatura(naoPagou);
  await db.query("delete from auth.users where id = $1", [naoPagou]);
  assert.equal((await db.query("select 1 from public.loja_subscriptions where owner_user_id = $1", [naoPagou])).rows.length, 0);
});
