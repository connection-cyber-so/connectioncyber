import { test } from "node:test";
import assert from "node:assert/strict";
import { montarAvisoVenda } from "../src/lib/email/aviso-venda.ts";

const base = {
  nomeCliente: "Maria Souza",
  emailCliente: "maria@exemplo.com",
  plano: "Negócio",
  ciclo: "mensal" as const,
  valorCentavos: 18000,
  urlAdmin: "https://loja.connectioncyber.com.br/admin",
};

test("aviso de venda traz cliente, plano, valor e link do admin", () => {
  const a = montarAvisoVenda(base);
  assert.equal(a.assunto, "Nova assinatura paga: Negócio (mensal), Maria Souza");
  assert.match(a.texto, /Cliente: Maria Souza \(maria@exemplo\.com\)/);
  assert.match(a.texto, /Plano: Negócio, mensal/);
  assert.match(a.texto, /Valor: R\$ 180,00/);
  assert.match(a.texto, /https:\/\/loja\.connectioncyber\.com\.br\/admin/);
  assert.match(a.html, /href="https:\/\/loja\.connectioncyber\.com\.br\/admin"/);
});

test("aviso de venda usa o e-mail quando o cliente nao tem nome", () => {
  const a = montarAvisoVenda({ ...base, nomeCliente: "  " });
  assert.equal(a.assunto, "Nova assinatura paga: Negócio (mensal), maria@exemplo.com");
});

test("aviso de venda escapa HTML do nome do cliente", () => {
  const a = montarAvisoVenda({ ...base, nomeCliente: "<b>Ana</b> & Cia" });
  assert.match(a.html, /&lt;b&gt;Ana&lt;\/b&gt; &amp; Cia/);
  assert.doesNotMatch(a.html, /<b>Ana/);
});
