// Texto do e-mail de aviso de venda (L3, passo 12b). Funcao pura, testada em tests/aviso-venda.test.ts.
// Vai para o Joaquim na 1a cobranca aprovada de cada assinatura, com o link do /admin para liberar o acesso.

export type DadosAvisoVenda = {
  nomeCliente: string;
  emailCliente: string;
  plano: string;
  ciclo: "mensal" | "anual";
  valorCentavos: number;
  urlAdmin: string;
};

const reais = new Intl.NumberFormat("pt-BR", { style: "currency", currency: "BRL" });

function escapar(t: string) {
  return t
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;");
}

export function montarAvisoVenda(d: DadosAvisoVenda) {
  const cliente = d.nomeCliente.trim() || d.emailCliente;
  const valor = reais.format(d.valorCentavos / 100).replace(/ /g, " ");
  const linhas: [string, string][] = [
    ["Cliente", `${cliente} (${d.emailCliente})`],
    ["Plano", `${d.plano}, ${d.ciclo}`],
    ["Valor", valor],
  ];

  const assunto = `Nova assinatura paga: ${d.plano} (${d.ciclo}), ${cliente}`;
  const texto = [
    "Nova assinatura paga na loja.",
    "",
    ...linhas.map(([k, v]) => `${k}: ${v}`),
    "",
    `Libere o acesso em até 1 dia útil: ${d.urlAdmin}`,
  ].join("\n");
  const html = [
    "<p>Nova assinatura paga na loja.</p>",
    "<ul>",
    ...linhas.map(([k, v]) => `<li><strong>${k}:</strong> ${escapar(v)}</li>`),
    "</ul>",
    `<p>Libere o acesso em até 1 dia útil: <a href="${escapar(d.urlAdmin)}">${escapar(d.urlAdmin)}</a></p>`,
  ].join("\n");

  return { assunto, texto, html };
}
