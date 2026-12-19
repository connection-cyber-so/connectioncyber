// node --test scripts/m56-ndp-diff.test.mjs
import test from "node:test";
import assert from "node:assert/strict";
import { lerMarco, migrationsNovas } from "./m56-ndp-diff.mjs";

test("lê o marco do NDP-BASE.md", () => {
  assert.deepEqual(lerMarco("x\nndp_codigo: bda65d3\nndp_migration: 0061\n"), { codigo: "bda65d3", migration: "0061" });
});

test("marco sem as linhas dá erro", () => {
  assert.throws(() => lerMarco("ndp_codigo: bda65d3\n"), /NDP-BASE/);
});

test("só migrations acima do marco, em ordem", () => {
  const nomes = ["0063_b.sql", "0061_a.sql", "0062_c.sql", "README.md", "0060_x.sql"];
  assert.deepEqual(migrationsNovas(nomes, "0061"), ["0062_c.sql", "0063_b.sql"]);
});
