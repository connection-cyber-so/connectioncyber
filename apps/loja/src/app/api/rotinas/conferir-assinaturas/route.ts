import { NextResponse, type NextRequest } from "next/server";
import { acaoParaPendente } from "@/lib/assinatura/regras";
import {
  buscarAssinatura,
  cancelarPreapproval,
  descreverFalha,
  ErroMercadoPago,
  mercadoPagoConfigurado,
  type Preapproval,
} from "@/lib/mercadopago/cliente";
import { adminConfigurado, criarClienteAdmin } from "@/lib/supabase/admin";

// Rotina diaria (D16 e D18), chamada pelo agendamento da Vercel (vercel.json, "schedules").
// Confere no Mercado Pago as assinaturas que no banco estao `pending` ha mais de 1 h:
// grava o status real (o MP cancela apos cartao recusado sem mandar aviso) e cancela
// os checkouts abandonados ha 24 h ou mais. So mexe em assinaturas criadas por esta loja.
// Rota publica: so roda com o CRON_SECRET que a Vercel manda no cabecalho.
export async function GET(request: NextRequest) {
  const segredo = (process.env.CRON_SECRET ?? "").trim();
  if (!segredo || request.headers.get("authorization") !== `Bearer ${segredo}`) {
    return NextResponse.json({ ok: false }, { status: 401 });
  }
  if (!mercadoPagoConfigurado() || !adminConfigurado()) {
    console.error("[rotina] configuracao incompleta no servidor");
    return NextResponse.json({ ok: false }, { status: 500 });
  }

  const admin = criarClienteAdmin();
  const umaHoraAtras = new Date(Date.now() - 60 * 60 * 1000).toISOString();
  const { data: pendentes, error } = await admin
    .from("loja_subscriptions")
    .select("preapproval_id, created_at")
    .eq("status", "pending")
    .lt("created_at", umaHoraAtras)
    .not("preapproval_id", "is", null)
    .order("created_at")
    .limit(50);
  if (error) {
    console.error("[rotina] leitura das pendentes falhou:", error.code);
    return NextResponse.json({ ok: false }, { status: 500 });
  }

  const resumo = { conferidas: 0, sincronizadas: 0, canceladas: 0, aguardando: 0, falhas: 0 };
  for (const p of pendentes ?? []) {
    resumo.conferidas++;
    try {
      let real: Preapproval = await buscarAssinatura(p.preapproval_id!);
      const acao = acaoParaPendente(real.status, p.created_at, Date.now());
      if (acao === "esperar") {
        resumo.aguardando++;
        continue;
      }
      if (acao === "cancelar") {
        real = await cancelarPreapproval(real.id);
        resumo.canceladas++;
      } else {
        resumo.sincronizadas++;
      }
      const { error: erroRpc } = await admin.rpc("loja_sincronizar_assinatura", {
        p_preapproval_id: real.id,
        p_status: real.status,
        p_next_payment_date: real.next_payment_date ?? null,
      });
      if (erroRpc) throw new Error(`rpc ${erroRpc.code}`);
    } catch (e) {
      resumo.falhas++;
      const detalhe = e instanceof ErroMercadoPago ? descreverFalha(e) : (e as Error).message;
      console.error(`[rotina] assinatura ${p.preapproval_id} falhou:`, detalhe);
    }
  }

  console.log("[rotina] conferir-assinaturas", JSON.stringify(resumo));
  return NextResponse.json({ ok: resumo.falhas === 0, ...resumo });
}
