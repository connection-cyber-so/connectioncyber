import { test } from "node:test";
import assert from "node:assert/strict";
import { destinoSeguro } from "../src/lib/destino.ts";

test("destinoSeguro aceita caminhos internos, com query", () => {
  assert.equal(destinoSeguro("/minhas-compras", "P"), "/minhas-compras");
  assert.equal(destinoSeguro("/assinar?plano=pro&ciclo=anual", "P"), "/assinar?plano=pro&ciclo=anual");
});

test("destinoSeguro recusa endereco externo ou malformado", () => {
  const ruins = ["//evil.com", "/\\evil.com", "https://evil.com", "evil.com", "", "/a b", null, 42];
  for (const ruim of ruins) {
    assert.equal(destinoSeguro(ruim, "P"), "P", String(ruim));
  }
});
