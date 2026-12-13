import "server-only";
import { randomUUID } from "node:crypto";

// Cliente minimo da API REST do Mercado Pago (adaptado do CyberCalorias).
// O token vive so no servidor e nunca aparece em log.
const BASE = "https://api.mercadopago.com";

export class ErroMercadoPago extends Error {
  constructor(
    public status: number,
    public detalhe: string,
  ) {
    super(`mercadopago_${status}`);
  }
}

export function mercadoPagoConfigurado() {
  return Boolean(process.env.MERCADOPAGO_ACCESS_TOKEN);
}

async function mp<T>(
  caminho: string,
  init?: { method?: "GET" | "POST" | "PUT"; body?: unknown },
): Promise<T> {
  const token = process.env.MERCADOPAGO_ACCESS_TOKEN;
  if (!token) throw new ErroMercadoPago(0, "token_ausente");
  const resp = await fetch(`${BASE}${caminho}`, {
    method: init?.method ?? "GET",
    headers: {
      Authorization: `Bearer ${token}`,
      "Content-Type": "application/json",
      ...(init?.method === "POST" ? { "X-Idempotency-Key": randomUUID() } : {}),
    },
    body: init?.body ? JSON.stringify(init.body) : undefined,
    cache: "no-store",
    signal: AbortSignal.timeout(15000),
  });
  if (!resp.ok) {
    // So o codigo e a mensagem da API: nunca dado do cliente.
    const corpo = (await resp.json().catch(() => ({}))) as { message?: string };
    throw new ErroMercadoPago(resp.status, corpo.message ?? "sem_detalhe");
  }
  return (await resp.json()) as T;
}

export type StatusPreapproval = "pending" | "authorized" | "paused" | "cancelled";

export type Preapproval = {
  id: string;
  status: StatusPreapproval;
  init_point?: string;
  external_reference?: string;
  next_payment_date?: string | null;
};

// Assinatura com cartao (L1). Anual: cobra a cada 12 meses o valor de 10 mensalidades (L6).
export function criarPreapproval(d: {
  motivo: string;
  referencia: string;
  emailPagador: string;
  urlRetorno: string;
  meses: 1 | 12;
  valorReais: number;
}) {
  return mp<Preapproval>("/preapproval", {
    method: "POST",
    body: {
      reason: d.motivo,
      external_reference: d.referencia,
      payer_email: d.emailPagador,
      back_url: d.urlRetorno,
      status: "pending",
      auto_recurring: {
        frequency: d.meses,
        frequency_type: "months",
        transaction_amount: d.valorReais,
        currency_id: "BRL",
      },
    },
  });
}

export const buscarAssinatura = (id: string) =>
  mp<Preapproval>(`/preapproval/${encodeURIComponent(id)}`);

// Cancelamento pelo proprio cliente (L6). O MP para de cobrar; o acesso vale ate paid_until.
export const cancelarPreapproval = (id: string) =>
  mp<Preapproval>(`/preapproval/${encodeURIComponent(id)}`, {
    method: "PUT",
    body: { status: "cancelled" },
  });

// Onde o comprador troca o cartao de uma assinatura no Mercado Pago.
export const URL_ASSINATURAS_MP = "https://www.mercadopago.com.br/subscriptions";

// Cobranca recorrente de uma assinatura (aviso subscription_authorized_payment).
export type PagamentoAutorizado = {
  id: number | string;
  preapproval_id: string;
  transaction_amount: number;
  status: string;
  debit_date?: string | null;
  payment?: { id?: number | string | null; status?: string | null } | null;
};
export const buscarPagamentoAutorizado = (id: string) =>
  mp<PagamentoAutorizado>(`/authorized_payments/${encodeURIComponent(id)}`);

export type Pagamento = {
  id: number | string;
  status: string;
  transaction_amount: number;
  date_approved?: string | null;
  date_created?: string | null;
  // id da conta da loja (posto na assinatura) e o `reason` da assinatura (D18)
  external_reference?: string | null;
  description?: string | null;
  point_of_interaction?: { transaction_data?: { subscription_id?: string | null } | null } | null;
};
export const buscarPagamento = (id: string) =>
  mp<Pagamento>(`/v1/payments/${encodeURIComponent(id)}`);

export function descreverFalha(e: unknown) {
  return e instanceof ErroMercadoPago ? `${e.status} ${e.detalhe}` : "erro_inesperado";
}
