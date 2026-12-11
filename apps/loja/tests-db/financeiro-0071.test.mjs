// Testa a migration 0071 (M55-G3, financeiro da Connection Cyber) em PGlite.
// Carrega o shim, a 0045, a 0070 e a 0071. Rodar: npm run test:db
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
let admin;
let suporte;
let cliente;

async function criarUsuario(papel) {
  const id = randomUUID();
  await db.query("insert into auth.users (id, email, raw_user_meta_data) values ($1, $2, $3)", [
    id,
    `${id}@teste.local`,
    JSON.stringify({ full_name: `Teste ${papel}` }),
  ]);
  if (papel !== "cliente") {
    await db.query(
      "insert into public.user_roles (user_id, role_id) select $1, id from public.roles where nome = $2",
      [id, papel],
    );
  }
  return id;
}

async function como(uid, fn) {
  return db.transaction(async (tx) => {
    await tx.query("select set_config('request.jwt.claim.sub', $1, true)", [uid ?? ""]);
    await tx.exec(uid ? "set local role authenticated" : "set local role anon");
    return fn(tx);
  });
}

async function erro(promessa) {
  try {
    await promessa;
  } catch (e) {
    return e.message;
  }
  return null;
}

const venc = async (competencia, dia) =>
  (await db.query("select public.cc_vencimento($1::date, $2)::text as d", [competencia, dia])).rows[0].d;

async function novoContrato(tx, { valor = 11000, dia = 21, inicio = "2026-01-01", tipo = "receber", nome = "Cliente X" } = {}) {
  const c = await tx.query(
    "insert into public.cc_fin_contratos (tipo, contraparte, dia_vencimento, inicio) values ($1, $2, $3, $4) returning id",
    [tipo, nome, dia, inicio],
  );
  const id = c.rows[0].id;
  await tx.query("insert into public.cc_fin_contrato_valores (contrato_id, vigente_desde, valor_cents) values ($1, $2, $3)", [id, "2026-01-01", valor]);
  return id;
}

before(async () => {
  db = new PGlite();
  await db.exec(readFileSync(join(aqui, "supabase-shim.sql"), "utf8"));
  await db.exec(readFileSync(join(migrations, "0045_handle_new_user_drift_fix.sql"), "utf8"));
  await db.exec(readFileSync(join(migrations, "0070_m55_loja_assinaturas.sql"), "utf8"));
  await db.exec(readFileSync(join(migrations, "0071_m55_financeiro_connectioncyber.sql"), "utf8"));
  admin = await criarUsuario("admin");
  suporte = await criarUsuario("suporte");
  cliente = await criarUsuario("cliente");
});

test("vencimento dia 21 cai no proximo dia util (fim de semana e feriado)", async () => {
  assert.equal(await venc("2026-12-01", 21), "2026-12-21"); // segunda
  assert.equal(await venc("2027-02-01", 21), "2027-02-22"); // domingo -> segunda
  assert.equal(await venc("2027-03-01", 21), "2027-03-22"); // domingo -> segunda
  assert.equal(await venc("2026-04-01", 21), "2026-04-22"); // Tiradentes (terca) -> quarta
  assert.equal(await venc("2026-11-01", 21), "2026-11-23"); // sabado -> segunda
  assert.equal(await venc("2027-02-01", 31), "2027-03-01"); // 28/02/2027 domingo -> 01/03
});

test("feriados moveis: Carnaval, Sexta-feira Santa e Corpus Christi nao sao dia util", async () => {
  const util = async (d) => (await db.query("select public.cc_eh_dia_util($1::date) as ok", [d])).rows[0].ok;
  assert.equal(await util("2027-02-08"), false); // Carnaval segunda 2027
  assert.equal(await util("2027-02-09"), false); // Carnaval terca 2027
  assert.equal(await util("2027-03-26"), false); // Sexta-feira Santa 2027
  assert.equal(await util("2027-05-27"), false); // Corpus Christi 2027
  assert.equal(await util("2027-11-20"), false); // sabado + Consciencia Negra
  assert.equal(await util("2027-02-10"), true); // quarta de cinzas
});

test("anonimo, cliente e suporte nao leem nem escrevem o financeiro", async () => {
  for (const uid of [null, cliente, suporte]) {
    const vistos = await erro(como(uid, (tx) => tx.query("select count(*)::int n from public.cc_fin_titulos")));
    if (uid === null) assert.match(vistos ?? "", /permission denied/);
    else {
      const n = await como(uid, async (tx) => (await tx.query("select count(*)::int n from public.cc_fin_titulos")).rows[0].n);
      assert.equal(n, 0);
      assert.match(
        (await erro(como(uid, (tx) => tx.query("insert into public.cc_fin_contratos (tipo, contraparte, dia_vencimento, inicio) values ('receber','Zed',21,'2026-01-01')")))) ?? "",
        /row-level security/,
      );
      assert.equal(await erro(como(uid, (tx) => tx.query("select public.cc_fin_gerar_titulos('2026-12-01')"))), "sem_permissao");
    }
  }
});

test("gerar titulos do mes: valor vigente, idempotente, respeita inicio e fim", async () => {
  await como(admin, async (tx) => {
    const a = await novoContrato(tx, { nome: "Casa de Bolos" });
    await tx.query("insert into public.cc_fin_contrato_valores (contrato_id, vigente_desde, valor_cents) values ($1, '2027-01-01', 12500)", [a]);
    await novoContrato(tx, { nome: "Comeca depois", inicio: "2027-03-10" });
    const fim = await novoContrato(tx, { nome: "Encerrado" });
    await tx.query("update public.cc_fin_contratos set fim = '2026-11-30' where id = $1", [fim]);

    assert.equal((await tx.query("select public.cc_fin_gerar_titulos('2026-12-15') n")).rows[0].n, 1);
    assert.equal((await tx.query("select public.cc_fin_gerar_titulos('2026-12-01') n")).rows[0].n, 0);
    assert.equal((await tx.query("select public.cc_fin_gerar_titulos('2027-01-01') n")).rows[0].n, 1);
    const t = await tx.query(
      "select competencia::text c, vencimento::text v, valor_cents from public.cc_fin_titulos where contrato_id = $1 order by competencia",
      [a],
    );
    assert.deepEqual(t.rows, [
      { c: "2026-12-01", v: "2026-12-21", valor_cents: 11000 },
      { c: "2027-01-01", v: "2027-01-21", valor_cents: 12500 },
    ]);
    assert.equal((await tx.query("select public.cc_fin_gerar_titulos('2027-03-01') n")).rows[0].n, 2);
    await tx.rollback();
  });
  assert.equal((await db.query("select count(*)::int n from public.cc_fin_contratos")).rows[0].n, 0);
});

test("baixa, estorno e cancelamento: so pelas funcoes, com motivo e trilha", async () => {
  const id = await como(admin, async (tx) => {
    const r = await tx.query(
      "insert into public.cc_fin_titulos (tipo, contraparte, descricao, vencimento, valor_cents, forma) values ('pagar', 'Vercel', 'Plano Pro', '2026-12-28', 10000, 'cartao') returning id",
    );
    return r.rows[0].id;
  });
  assert.match((await erro(como(admin, (tx) => tx.query("update public.cc_fin_titulos set status = 'pago' where id = $1", [id])))) ?? "", /permission denied/);
  assert.equal(await erro(como(admin, (tx) => tx.query("select public.cc_fin_baixar_titulo($1, '2099-01-01', 10000, 'cartao')", [id]))), "data_futura");
  await como(admin, (tx) => tx.query("select public.cc_fin_baixar_titulo($1, '2026-12-01', 10000, 'cartao')", [id]));
  assert.equal(await erro(como(admin, (tx) => tx.query("select public.cc_fin_baixar_titulo($1, '2026-12-01', 10000, null)", [id]))), "titulo_nao_aberto");
  assert.equal(await erro(como(admin, (tx) => tx.query("select public.cc_fin_alterar_status($1, 'estornar', '')", [id]))), "motivo_obrigatorio");
  await como(admin, (tx) => tx.query("select public.cc_fin_alterar_status($1, 'estornar', 'baixa errada')", [id]));
  await como(admin, (tx) => tx.query("select public.cc_fin_alterar_status($1, 'cancelar', 'duplicado')", [id]));
  const t = (await db.query("select status, pago_em from public.cc_fin_titulos where id = $1", [id])).rows[0];
  assert.deepEqual(t, { status: "cancelado", pago_em: null });
  const ev = (await db.query("select acao from public.cc_fin_eventos where titulo_id = $1 order by id", [id])).rows.map((r) => r.acao);
  assert.deepEqual(ev, ["baixar", "estornar", "cancelar"]);
  assert.match(
    (await erro(como(admin, (tx) => tx.query("insert into public.cc_fin_titulos (tipo, contraparte, descricao, vencimento, valor_cents, status, pago_em, valor_pago_cents) values ('pagar','X Y','Z W','2026-12-01',1,'pago','2026-12-01',1)")))) ?? "",
    /row-level security/,
  );
});

test("painel da loja: so admin le assinaturas e pagamentos de todos", async () => {
  await db.query("insert into public.loja_subscriptions (owner_user_id, plan, cycle, amount_cents) values ($1, 'negocio', 'mensal', 14900)", [cliente]);
  const linhas = await como(admin, async (tx) => (await tx.query("select cliente, plan from public.loja_painel_assinaturas()")).rows);
  assert.deepEqual(linhas, [{ cliente: "Teste cliente", plan: "negocio" }]);
  assert.equal(await erro(como(suporte, (tx) => tx.query("select * from public.loja_painel_assinaturas()"))), "sem_permissao");
  assert.equal(await erro(como(cliente, (tx) => tx.query("select * from public.loja_painel_pagamentos(null)"))), "sem_permissao");
  assert.match((await erro(como(null, (tx) => tx.query("select * from public.loja_painel_pagamentos(null)")))) ?? "", /permission denied/);
});

test("toda funcao cc_ e loja_painel_ fixa search_path vazio; RLS em todas as tabelas cc_fin_", async () => {
  const f = await db.query(
    "select proname from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and (proname like 'cc\\_%' or proname like 'loja\\_painel\\_%') and coalesce(proconfig, '{}') <> array['search_path=\"\"']",
  );
  assert.deepEqual(f.rows, []);
  const t = await db.query("select relname from pg_class where relname like 'cc\\_fin\\_%' and relkind = 'r' and not relrowsecurity");
  assert.deepEqual(t.rows, []);
});
