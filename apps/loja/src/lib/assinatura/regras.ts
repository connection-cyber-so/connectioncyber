// Regras puras da area do assinante e do /admin. Sem imports: o teste de unidade
// (tests/regras-assinatura.test.ts) importa este arquivo direto.

export type StatusAssinatura = "pending" | "authorized" | "paused" | "cancelled";

const ROTULOS: Record<StatusAssinatura, string> = {
  pending: "Aguardando pagamento",
  authorized: "Ativa",
  paused: "Pausada",
  cancelled: "Cancelada",
};

export function rotuloAssinatura(status: string): string {
  return ROTULOS[status as StatusAssinatura] ?? status;
}

const ROTULOS_PAGAMENTO: Record<string, string> = {
  approved: "Aprovado",
  authorized: "Autorizado",
  pending: "Pendente",
  in_process: "Em análise",
  rejected: "Recusado",
  cancelled: "Cancelado",
  refunded: "Devolvido",
  charged_back: "Contestado no cartão",
};

export function rotuloPagamento(status: string): string {
  return ROTULOS_PAGAMENTO[status] ?? status;
}

// Motivo do cancelamento: uma pergunta de uma linha (ideia aceita no passo 10).
export const MOTIVOS_CANCELAMENTO = [
  { id: "preco", texto: "Ficou caro para mim" },
  { id: "pouco-uso", texto: "Não estou usando o suficiente" },
  { id: "faltou-recurso", texto: "Faltou algo que eu precisava" },
  { id: "dificil", texto: "Achei difícil de usar" },
  { id: "outro-fornecedor", texto: "Vou usar outra solução" },
  { id: "outro", texto: "Outro motivo" },
] as const;

export type MotivoCancelamento = (typeof MOTIVOS_CANCELAMENTO)[number]["id"];

export function textoDoMotivo(id: string): string {
  return MOTIVOS_CANCELAMENTO.find((m) => m.id === id)?.texto ?? id;
}

const FORMATO_DATA = new Intl.DateTimeFormat("pt-BR", {
  day: "2-digit",
  month: "2-digit",
  year: "numeric",
  timeZone: "America/Sao_Paulo",
});

/** Data no formato 05/12/2026, no horario de Brasilia. Vazio se nula. */
export function dataBR(iso: string | null | undefined): string {
  return iso ? FORMATO_DATA.format(new Date(iso)) : "";
}

/** Valor em reais com centavos (R$ 120,00). */
export const reais = new Intl.NumberFormat("pt-BR", { style: "currency", currency: "BRL" });

/** Receita mensal recorrente, em centavos. Anual entra dividido por 12. */
export function mrrCentavos(
  assinaturas: { status: string; cycle: string; amount_cents: number }[],
): number {
  return assinaturas
    .filter((a) => a.status === "authorized")
    .reduce((soma, a) => soma + (a.cycle === "anual" ? Math.round(a.amount_cents / 12) : a.amount_cents), 0);
}

/** A pessoa ainda tem acesso pago (vale mesmo depois de cancelar, ate o fim do periodo, L6)? */
export function periodoPagoValido(paidUntil: string | null, agora: number): boolean {
  return paidUntil != null && Date.parse(paidUntil) > agora;
}

/** Ultima cobranca recusada numa assinatura ainda viva: pedir para trocar o cartao. */
export function precisaTrocarCartao(
  statusAssinatura: string,
  ultimoPagamento: { status: string } | null | undefined,
): boolean {
  if (statusAssinatura !== "authorized" && statusAssinatura !== "paused") return false;
  if (statusAssinatura === "paused") return true;
  return ultimoPagamento?.status === "rejected";
}

/**
 * Inicio e fim de um mes no horario de Brasilia (UTC-3, sem horario de verao desde 2019).
 * Recebe "AAAA-MM". Devolve null se o texto for invalido.
 */
export function limitesDoMes(mes: string): { inicio: string; fim: string } | null {
  const m = /^(\d{4})-(0[1-9]|1[0-2])$/.exec(mes);
  if (!m) return null;
  const ano = Number(m[1]);
  const mesN = Number(m[2]);
  const proxAno = mesN === 12 ? ano + 1 : ano;
  const proxMes = mesN === 12 ? 1 : mesN + 1;
  const dois = (n: number) => String(n).padStart(2, "0");
  return {
    inicio: `${ano}-${dois(mesN)}-01T00:00:00-03:00`,
    fim: `${proxAno}-${dois(proxMes)}-01T00:00:00-03:00`,
  };
}

/** Mes atual ("AAAA-MM") no horario de Brasilia. */
export function mesAtual(agora: number): string {
  const d = new Date(agora - 3 * 60 * 60 * 1000);
  return `${d.getUTCFullYear()}-${String(d.getUTCMonth() + 1).padStart(2, "0")}`;
}

/** Fim do dia (23:59:59 de Brasilia) de uma data "AAAA-MM-DD". null se invalida. */
export function fimDoDia(data: string): string | null {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(data)) return null;
  const iso = `${data}T23:59:59-03:00`;
  return Number.isNaN(Date.parse(iso)) ? null : iso;
}

// CSV para a nota fiscal manual (L7). Separador ";" e BOM: o Excel em portugues abre certo.
function celula(valor: string | number | null | undefined): string {
  let t = valor == null ? "" : String(valor);
  // Evita formula no Excel (injecao de CSV) quando o nome comeca com = + - @.
  if (/^[=+\-@\t\r]/.test(t)) t = `'${t}`;
  return /[";\r\n]/.test(t) ? `"${t.replace(/"/g, '""')}"` : t;
}

export type LinhaNota = {
  data: string;
  nome: string;
  email: string;
  plano: string;
  ciclo: string;
  valorCentavos: number;
  pagamentoId: string;
};

// Id numerico do MP vira texto no Excel (="123"); sem isso aparece 1,92E+11.
function celulaId(id: string): string {
  return /^\d+$/.test(id) ? `="${id}"` : celula(id);
}

export function csvNotaFiscal(linhas: LinhaNota[]): string {
  const cabecalho = ["data_pagamento", "nome", "email", "plano", "ciclo", "valor", "id_pagamento_mp"];
  const corpo = linhas.map((l) =>
    [
      l.data,
      l.nome,
      l.email,
      l.plano,
      l.ciclo,
      (l.valorCentavos / 100).toFixed(2).replace(".", ","),
    ]
      .map(celula)
      .concat(celulaId(l.pagamentoId))
      .join(";"),
  );
  return "﻿" + [cabecalho.join(";"), ...corpo].join("\r\n") + "\r\n";
}

const HORA = 60 * 60 * 1000;

/**
 * D16 e D18: o que a rotina diaria faz com uma assinatura que no banco esta `pending`.
 * - O Mercado Pago ja tem outro status (aprovou ou cancelou sem avisar): gravar o real.
 * - Ainda pendente ha 24 h ou mais (checkout abandonado): cancelar no Mercado Pago.
 * - Pendente ha menos de 24 h: esperar, a pessoa pode estar pagando.
 */
export function acaoParaPendente(
  statusNoMercadoPago: string,
  criadaEm: string,
  agora: number,
): "sincronizar" | "cancelar" | "esperar" {
  if (statusNoMercadoPago !== "pending") return "sincronizar";
  return agora - Date.parse(criadaEm) >= 24 * HORA ? "cancelar" : "esperar";
}

/** D16: checkout aberto ha menos de 24 h pode ser reaproveitado. */
export function checkoutAindaAberto(criadaEm: string, agora: number): boolean {
  return agora - Date.parse(criadaEm) < 24 * HORA;
}

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/**
 * D18: pagamento que o Mercado Pago manda sem `subscription_id` (visto no teste 7.3 com
 * cartao recusado). O `external_reference` traz o id da conta (posto em abrir-pagamento)
 * e a descricao e o `reason` da assinatura. Devolve a conta so se o pagamento for desta
 * loja, e nunca para pagamento aprovado: aprovado chega pelo aviso da cobranca da
 * assinatura e nao pode estender o prazo da assinatura errada.
 */
export function contaDoPagamentoSemAssinatura(
  p: { status: string; external_reference?: string | null; description?: string | null },
  marca: string,
): string | null {
  if (p.status === "approved") return null;
  if (!p.description?.startsWith(`${marca} - plano `)) return null;
  const conta = p.external_reference ?? "";
  return UUID.test(conta) ? conta : null;
}

/**
 * D18: entre as assinaturas da conta, a do pagamento: mesmo valor, criada antes dele,
 * a mais recente. Null se nenhuma servir.
 */
export function assinaturaDoPagamento(
  assinaturas: { preapproval_id: string | null; amount_cents: number; created_at: string }[],
  valorCentavos: number,
  pagoCriadoEm: string | null | undefined,
): string | null {
  const limite = pagoCriadoEm ? Date.parse(pagoCriadoEm) : Number.POSITIVE_INFINITY;
  const candidatas = assinaturas
    .filter((a) => a.preapproval_id && a.amount_cents === valorCentavos)
    .filter((a) => Date.parse(a.created_at) <= limite)
    .sort((a, b) => Date.parse(b.created_at) - Date.parse(a.created_at));
  return candidatas[0]?.preapproval_id ?? null;
}

/**
 * Webhook: um 404 do Mercado Pago so e definitivo (marcar processado, sem reenvio) quando o
 * recurso nunca vai existir, como no "Simular notificacao" do painel. A cobranca da
 * assinatura (`subscription_authorized_payment`) chega antes de existir na API: no teste
 * G5 (11/12/2026) a consulta deu 404 no mesmo segundo do aviso e o pagamento aprovado se
 * perdeu, porque o aprovado so chega por esse aviso. Nesse tipo, 404 e temporario: 500 e o
 * Mercado Pago reenvia.
 */
export function falha404Definitiva(tipo: string): boolean {
  return tipo !== "subscription_authorized_payment";
}
