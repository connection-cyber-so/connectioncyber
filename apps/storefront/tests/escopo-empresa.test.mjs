// M56-G2: o envoltório de escopo prende toda consulta à empresa do endereço.
// Roda com: node --test tests/  (Node 22, tipos removidos na importação do .ts)
import { test } from "node:test";
import assert from "node:assert/strict";
import { comEscopoDaEmpresa, TABELAS_SEM_EMPRESA, RPCS_COM_EMPRESA } from "../src/lib/escopo-empresa.ts";

const A = "7f2f05c7-94a0-42dc-bcfc-7b3105c391e3";
const B = "00000000-0000-0000-0000-000000000001";

// Cliente falso que registra a cadeia de chamadas, como o PostgREST montaria.
function clienteFalso() {
  const log = [];
  const filtro = (ops) => {
    const f = {
      ops,
      eq(c, v) { ops.push(["eq", c, v]); return f; },
      in(c, v) { ops.push(["in", c, v]); return f; },
      select(c) { ops.push(["select-retorno", c]); return f; },
      maybeSingle() { ops.push(["maybeSingle"]); return f; },
    };
    return f;
  };
  return {
    log,
    auth: { marca: "auth" },
    storage: { from: (b) => ({ bucket: b }) },
    from(tabela) {
      const ops = [["from", tabela]];
      log.push(ops);
      return {
        select: (c, o) => { ops.push(["select", c, o]); return filtro(ops); },
        delete: () => { ops.push(["delete"]); return filtro(ops); },
        update: (v) => { ops.push(["update", v]); return filtro(ops); },
        insert: (v) => { ops.push(["insert", v]); return filtro(ops); },
        upsert: (v, o) => { ops.push(["upsert", v, o]); return filtro(ops); },
      };
    },
    rpc(fn, args) { log.push([["rpc", fn, args]]); return Promise.resolve({ data: null }); },
  };
}

test("select recebe filtro da empresa, mesmo com filtro de outra empresa no código", () => {
  const c = clienteFalso();
  comEscopoDaEmpresa(c, A).from("customers").select("id").eq("tenant_id", B);
  assert.deepEqual(c.log[0], [["from", "customers"], ["select", "id", undefined], ["eq", "tenant_id", A], ["eq", "tenant_id", B]]);
});

test("select com contagem mantém as opções e filtra", () => {
  const c = clienteFalso();
  comEscopoDaEmpresa(c, A).from("varejo_profiles").select("id", { count: "exact", head: true });
  assert.deepEqual(c.log[0][2], ["eq", "tenant_id", A]);
  assert.deepEqual(c.log[0][1][2], { count: "exact", head: true });
});

test("update e delete só atingem a empresa; update não troca a empresa da linha", () => {
  const c = clienteFalso();
  const s = comEscopoDaEmpresa(c, A);
  s.from("varejo_orders").update({ status: "pago", tenant_id: B }).eq("id", "x");
  s.from("varejo_orders").delete().eq("id", "x");
  assert.deepEqual(c.log[0][1], ["update", { status: "pago", tenant_id: A }]);
  assert.deepEqual(c.log[0][2], ["eq", "tenant_id", A]);
  assert.deepEqual(c.log[1][2], ["eq", "tenant_id", A]);
});

test("insert e upsert gravam a empresa do endereço em cada linha, por cima do código", () => {
  const c = clienteFalso();
  const s = comEscopoDaEmpresa(c, A);
  s.from("audit_log").insert({ action: "x", tenant_id: B });
  s.from("customers").upsert([{ email: "a@a" }, { email: "b@b" }], { onConflict: "tenant_id,email" });
  assert.deepEqual(c.log[0][1], ["insert", { action: "x", tenant_id: A }]);
  assert.deepEqual(c.log[1][1], ["upsert", [{ email: "a@a", tenant_id: A }, { email: "b@b", tenant_id: A }], { onConflict: "tenant_id,email" }]);
});

test("tabelas sem tenant_id passam sem filtro", () => {
  const c = clienteFalso();
  const s = comEscopoDaEmpresa(c, A);
  for (const t of TABELAS_SEM_EMPRESA) s.from(t).select("*");
  for (const ops of c.log) assert.equal(ops.length, 2, ops[0][1]);
});

test("nomes antigos da NDP dão erro com o nome novo", () => {
  const s = comEscopoDaEmpresa(clienteFalso(), A);
  assert.throws(() => s.from("profiles"), /varejo_profiles/);
  assert.throws(() => s.from("orders"), /varejo_orders/);
  assert.throws(() => s.from("order_items"), /varejo_order_items/);
});

test("rpc do espelho recebe p_tenant da empresa; rpc comum passa igual", async () => {
  const c = clienteFalso();
  const s = comEscopoDaEmpresa(c, A);
  await s.rpc("pdv_close_cash", { p_counted_amount: 10, p_tenant: B });
  await s.rpc("resolve_price", { p_item_id: "i" });
  assert.deepEqual(c.log[0][0], ["rpc", "pdv_close_cash", { p_counted_amount: 10, p_tenant: A }]);
  assert.deepEqual(c.log[1][0], ["rpc", "resolve_price", { p_item_id: "i" }]);
  assert.equal(RPCS_COM_EMPRESA.size, 28);
});

test("auth e storage passam sem mudança", () => {
  const c = clienteFalso();
  const s = comEscopoDaEmpresa(c, A);
  assert.equal(s.auth.marca, "auth");
  assert.deepEqual(s.storage.from("produtos"), { bucket: "produtos" });
});

test("empresa inválida é recusada", () => {
  assert.throws(() => comEscopoDaEmpresa(clienteFalso(), ""), /tenant invalido/);
  assert.throws(() => comEscopoDaEmpresa(clienteFalso(), "abc"), /tenant invalido/);
});

test("tenants: lê só a própria empresa pelo id e recusa gravação", () => {
  const c = clienteFalso();
  const s = comEscopoDaEmpresa(c, A);
  s.from("tenants").select("nome");
  assert.deepEqual(c.log[0][2], ["eq", "id", A]);
  assert.throws(() => s.from("tenants").update({ nome: "x" }), /nao grava/);
  assert.throws(() => s.from("tenants").insert({ nome: "x" }), /nao grava/);
  assert.throws(() => s.from("tenants").delete(), /nao grava/);
});
