"use server";

import { redirect } from "next/navigation";
import { z } from "zod";
import { exigirLogin } from "@/lib/auth/sessao";
import { MOTIVOS_CANCELAMENTO } from "@/lib/assinatura/regras";
import {
  buscarAssinatura,
  cancelarPreapproval,
  descreverFalha,
  ErroMercadoPago,
  mercadoPagoConfigurado,
} from "@/lib/mercadopago/cliente";
import { adminConfigurado, criarClienteAdmin } from "@/lib/supabase/admin";
import { criarClienteServidor } from "@/lib/supabase/servidor";

export type EstadoCancelar = { erro?: string };

const entrada = z.object({
  id: z.uuid(),
  motivo: z.enum(MOTIVOS_CANCELAMENTO.map((m) => m.id) as [string, ...string[]]),
  detalhe: z.string().trim().max(300).optional(),
});

// Cancelamento pelo proprio cliente (L6): cancela no Mercado Pago e grava o estado real
// lido na API. O acesso continua ate paid_until. O webhook tambem chega e e idempotente.
export async function cancelarAssinatura(
  _anterior: EstadoCancelar,
  formData: FormData,
): Promise<EstadoCancelar> {
  const perfil = await exigirLogin();
  const r = entrada.safeParse({
    id: formData.get("id"),
    motivo: formData.get("motivo"),
    detalhe: formData.get("detalhe") || undefined,
  });
  if (!r.success) return { erro: "Escolha o motivo do cancelamento para continuar." };
  if (!mercadoPagoConfigurado() || !adminConfigurado()) {
    return { erro: "Não foi possível cancelar agora. Fale com a gente pelo e-mail de suporte." };
  }

  // RLS: so encontra a assinatura se ela for desta pessoa.
  const supabase = await criarClienteServidor();
  const { data: assinatura } = await supabase
    .from("loja_subscriptions")
    .select("id, preapproval_id, status")
    .eq("id", r.data.id)
    .maybeSingle();
  if (!assinatura?.preapproval_id) return { erro: "Assinatura não encontrada." };
  if (assinatura.status === "cancelled") redirect("/minhas-compras?assinatura=cancelada");

  try {
    await cancelarPreapproval(assinatura.preapproval_id);
    const real = await buscarAssinatura(assinatura.preapproval_id);
    const admin = criarClienteAdmin();
    const { error } = await admin.rpc("loja_sincronizar_assinatura", {
      p_preapproval_id: real.id,
      p_status: real.status,
      p_next_payment_date: real.next_payment_date ?? null,
    });
    if (error) throw new Error(`rpc ${error.code}`);
    // Motivo fica no audit_logs: nao precisa de coluna nova.
    await admin.from("loja_audit_logs").insert({
      actor_id: perfil.id,
      action: "assinatura.cancelada_pelo_cliente",
      target_table: "subscriptions",
      target_id: assinatura.id,
      after: { motivo: r.data.motivo, detalhe: r.data.detalhe ?? null },
    });
  } catch (e) {
    const detalhe = e instanceof ErroMercadoPago ? descreverFalha(e) : (e as Error).message;
    console.error("[assinatura] falha ao cancelar:", detalhe);
    return { erro: "Não foi possível cancelar agora. Tente de novo em alguns minutos." };
  }

  redirect("/minhas-compras?assinatura=cancelada");
}
