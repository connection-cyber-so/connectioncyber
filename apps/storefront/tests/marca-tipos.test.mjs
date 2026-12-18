import { test } from "node:test";
import assert from "node:assert/strict";
import { montarMarca } from "../src/lib/marca-tipos.ts";

const empresa = {
  razao_social: "MARIA DOS REMEDIOS ESTRELA SARMENTO MODAS",
  fantasia: "MANIA DE MODAS",
  cnpj: "09050756000110",
  telefone: "(11) 4342-1726",
  endereco: { logradouro: "R Modesto Salera", numero: "49", bairro: "Alvarenga", cidade: "Sao Bernardo do Campo", uf: "SP", cep: "09850730" },
};

test("whatsapp próprio vence o telefone fixo do cadastro", () => {
  const m = montarMarca({ empresa, tokens: { marca: { whatsapp: "5511942967031" } } });
  assert.equal(m.whatsappUrl, "https://wa.me/5511942967031");
  assert.equal(m.telefone, "(11) 4342-1726");
});

test("sem whatsapp próprio, usa o telefone do cadastro", () => {
  assert.equal(montarMarca({ empresa }).whatsappUrl, "https://wa.me/551143421726");
});

test("cnpj, endereço, logo local e instagram https", () => {
  const m = montarMarca({
    empresa,
    tokens: { marca: { logo_url: "/marcas/maniademodas/logo.jpg", redes: { instagram: "https://www.instagram.com/mdmoda_/", facebook: "javascript:alert(1)" } } },
  });
  assert.equal(m.cnpj, "09.050.756/0001-10");
  assert.match(m.endereco, /Sao Bernardo do Campo\/SP – CEP 09850-730/);
  assert.equal(m.logoUrl, "/marcas/maniademodas/logo.jpg");
  assert.deepEqual(m.redes, [{ label: "Instagram", href: "https://www.instagram.com/mdmoda_/" }]);
});

test("nome de exibição da marca vence o fantasia fiscal", () => {
  assert.equal(montarMarca({ empresa, tokens: { marca: { nome: "Mania de Moda" } } }).nome, "Mania de Moda");
  assert.equal(montarMarca({ empresa }).nome, "MANIA DE MODAS");
});
