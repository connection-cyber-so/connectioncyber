import { randomUUID } from "node:crypto";
import { NextResponse, type NextRequest } from "next/server";
import { adminConfigurado, criarClienteAdmin } from "@/lib/supabase/admin";
import {
  buscarAssinatura,
  buscarPagamento,
  buscarPagamentoAutorizado,
  descreverFalha,
  ErroMercadoPago,
  mercadoPagoConfigurado,
} from "@/lib/mercadopago/cliente";
import { assinaturaWebhookValida } from "@/lib/mercadopago/assinatura-webhook";
import {
  assinaturaDoPagamento,
  contaDoPagamentoSemAssinatura,
  falha404Definitiva,
} from "@/lib/assinatura/regras";
import { MARCA } from "@/lib/marca";
import { EMPRESA } from "@/lib/empresa";
import { urlDoSite } from "@/lib/url";
import { nomeDoPlano, type PlanoId } from "@/data/catalogo";
import { montarAvisoVenda } from "@/lib/email/aviso-venda";
import { enviarEmail, resendConfigurado } from "@/lib/email/resend";

// Webhook do Mercado Pago (decisoes L1 e L4). Nunca confia no corpo: confere o HMAC,
// busca o estado real na API e so entao grava. Cada aviso fica em webhook_events;
// aviso ja processado volta 200 sem efeito. As funcoes do banco tambem sao idempotentes.
// Respostas: 401 assinatura invalida; 200 processado ou ignorado; 500 falha temporaria (o MP reenvia).
const TIPOS = new Set(["subscription_preapproval", "subscription_authorized_payment", "payment"]);

type Corpo = { id?: string | number; type?: string; data?: { id?: string | number } };

export async function POST(request: NextRequest) {
  const url = request.nextUrl;
  const corpo = (await request.json().catch(() => ({}))) as Corpo;
  const dataId =
    url.searchParams.get("data.id") ?? (corpo.data?.id != null ? String(corpo.data.id) : null);
  const tipo = corpo.type ?? url.searchParams.get("type") ?? url.searchParams.get("topic");
  const xRequestId = request.headers.get("x-request-id");

  const valida = assinaturaWebhookValida({
    xSignature: request.headers.get("x-signature"),
    xRequestId,
    dataId,
    // trim: espaco ou quebra de linha colados junto no painel da Vercel quebram o HMAC.
    segredo: (process.env.MERCADOPAGO_WEBHOOK_SECRET ?? "").trim(),
  });
  if (!valida) return NextResponse.json({ ok: false }, { status: 401 });
  if (!dataId || !tipo || !TIPOS.has(tipo)) {
    return NextResponse.json({ ok: true, ignorado: tipo ?? "sem_tipo" });
  }
  if (!mercadoPagoConfigurado() || !adminConfigurado()) {
    // 500 de proposito: o MP reenvia depois que as variaveis forem configuradas.
    console.error("[webhook mp] configuracao incompleta no servidor");
    return NextResponse.json({ ok: false }, { status: 500 });
  }

  // Chave do aviso: o id da notificacao (igual nos reenvios). Sem ele, nao ha como deduplicar.
  const chave = `mp:${corpo.id ?? xRequestId ?? randomUUID()}`;
  const admin = criarClienteAdmin();

  const { error: erroRegistro } = await admin
    .from("loja_webhook_events")
    .upsert(
      { event_key: chave, topic: tipo, resource_id: dataId },
      { onConflict: "event_key", ignoreDuplicates: true },
    );
  if (erroRegistro) {
    console.error(`[webhook mp] registro ${tipo} falhou:`, erroRegistro.code);
    return NextResponse.json({ ok: false }, { status: 500 });
  }
  const { data: evento } = await admin
    .from("loja_webhook_events")
    .select("processed_at")
    .eq("event_key", chave)
    .maybeSingle();
  if (evento?.processed_at) return NextResponse.json({ ok: true, ignorado: "repetido" });

  try {
    if (tipo === "subscription_preapproval") await processarAssinatura(dataId);
    else if (tipo === "subscription_authorized_payment") await processarPagamentoAutorizado(dataId);
    else await processarPagamento(dataId);
  } catch (e) {
    // Recurso inexistente (ex.: "Simular notificacao" do painel): reenviar nao adianta.
    // Excecao: a cobranca da assinatura ainda nao existe na API no 1o aviso (falha404Definitiva).
    const inexistente =
      e instanceof ErroMercadoPago && e.status === 404 && falha404Definitiva(tipo);
    const detalhe = e instanceof ErroMercadoPago ? descreverFalha(e) : (e as Error).message;
    await admin
      .from("loja_webhook_events")
      .update({
        error: detalhe.slice(0, 200),
        processed_at: inexistente ? new Date().toISOString() : null,
      })
      .eq("event_key", chave);
    if (inexistente) return NextResponse.json({ ok: true, ignorado: "recurso_inexistente" });
    console.error(`[webhook mp] ${tipo} ${dataId} falhou:`, detalhe);
    return NextResponse.json({ ok: false }, { status: 500 });
  }

  await admin
    .from("loja_webhook_events")
    .update({ processed_at: new Date().toISOString(), error: null })
    .eq("event_key", chave);
  return NextResponse.json({ ok: true });
}

async function processarAssinatura(preapprovalId: string) {
  const real = await buscarAssinatura(preapprovalId);
  const { error } = await criarClienteAdmin().rpc("loja_sincronizar_assinatura", {
    p_preapproval_id: real.id,
    p_status: real.status,
    p_next_payment_date: real.next_payment_date ?? null,
  });
  // Assinatura criada fora deste portal (a conta do MP recebe outros portais): nada a fazer.
  if (error && !error.message.includes("assinatura_inexistente")) {
    throw new Error(`rpc ${error.code}`);
  }
}

async function processarPagamentoAutorizado(id: string) {
  const ap = await buscarPagamentoAutorizado(id);
  // Cobranca agendada ainda sem pagamento: o proximo aviso traz o pagamento.
  if (!ap.payment?.id) return;
  const status = ap.payment.status ?? ap.status;
  await gravarPagamento({
    preapprovalId: ap.preapproval_id,
    paymentId: String(ap.payment.id),
    status,
    valorReais: ap.transaction_amount,
    pagoEm: status === "approved" ? (ap.debit_date ?? new Date().toISOString()) : null,
  });
}

async function processarPagamento(id: string) {
  const p = await buscarPagamento(id);
  const preapprovalId =
    p.point_of_interaction?.transaction_data?.subscription_id ??
    (await assinaturaPelaConta(p));
  if (!preapprovalId) return; // pagamento avulso ou de fora da loja: fora do lancamento (L1)
  await gravarPagamento({
    preapprovalId,
    paymentId: String(p.id),
    status: p.status,
    valorReais: p.transaction_amount,
    pagoEm: p.status === "approved" ? (p.date_approved ?? null) : null,
  });
}

// D18: o MP pode mandar a primeira cobranca recusada sem `subscription_id` (teste 7.3).
// Acha a assinatura pela conta no `external_reference`, so para pagamento nao aprovado.
async function assinaturaPelaConta(p: Awaited<ReturnType<typeof buscarPagamento>>) {
  const conta = contaDoPagamentoSemAssinatura(p, MARCA);
  if (!conta) return null;
  const { data, error } = await criarClienteAdmin()
    .from("loja_subscriptions")
    .select("preapproval_id, amount_cents, created_at")
    .eq("owner_user_id", conta);
  if (error) throw new Error(`select ${error.code}`);
  return assinaturaDoPagamento(data ?? [], Math.round(p.transaction_amount * 100), p.date_created);
}

async function gravarPagamento(d: {
  preapprovalId: string;
  paymentId: string;
  status: string;
  valorReais: number;
  pagoEm: string | null;
}) {
  // Assinatura de fora do portal: a funcao do banco nao grava nada.
  const { error } = await criarClienteAdmin().rpc("loja_registrar_pagamento", {
    p_preapproval_id: d.preapprovalId,
    p_payment_id: d.paymentId,
    p_status: d.status,
    p_amount_cents: Math.round(d.valorReais * 100),
    p_paid_at: d.pagoEm,
  });
  if (error) throw new Error(`rpc ${error.code}`);
  if (d.status === "approved") await avisarVenda(d.preapprovalId);
}

// L3 (passo 12b): e-mail ao Joaquim na 1a cobranca aprovada de cada assinatura.
// O update so pega a linha com sale_notified_at nulo: um aviso por assinatura, mesmo com avisos
// repetidos do MP. Extra: qualquer falha fica no log e nunca derruba o webhook.
async function avisarVenda(preapprovalId: string) {
  if (!resendConfigurado()) {
    console.error("[aviso venda] RESEND_API_KEY ausente: aviso nao enviado");
    return;
  }
  try {
    const admin = criarClienteAdmin();
    const { data: sub, error } = await admin
      .from("loja_subscriptions")
      .update({ sale_notified_at: new Date().toISOString() })
      .eq("preapproval_id", preapprovalId)
      .is("sale_notified_at", null)
      .select("plan, cycle, amount_cents, owner_user_id")
      .maybeSingle();
    if (error) throw new Error(`update ${error.code}`);
    if (!sub) return; // ja avisado, ou assinatura de fora do portal

    const { data: perfil } = await admin
      .from("users")
      .select("full_name:nome, email")
      .eq("id", sub.owner_user_id)
      .maybeSingle();
    const aviso = montarAvisoVenda({
      nomeCliente: perfil?.full_name ?? "",
      emailCliente: perfil?.email ?? "(sem e-mail)",
      plano: nomeDoPlano(sub.plan as PlanoId),
      ciclo: sub.cycle as "mensal" | "anual",
      valorCentavos: sub.amount_cents,
      urlAdmin: `${await urlDoSite()}/admin`,
    });
    await enviarEmail({ para: process.env.AVISO_VENDA_EMAIL?.trim() || EMPRESA.email, ...aviso });
  } catch (e) {
    console.error("[aviso venda] falhou:", (e as Error).message);
  }
}
