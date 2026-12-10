"use server";

import { redirect } from "next/navigation";
import { z } from "zod";
import { centavosPorCobranca, planos } from "@/data/catalogo";
import { exigirLogin } from "@/lib/auth/sessao";
import { MARCA } from "@/lib/marca";
import { checkoutAindaAberto } from "@/lib/assinatura/regras";
import {
  buscarAssinatura,
  criarPreapproval,
  descreverFalha,
  ErroMercadoPago,
  mercadoPagoConfigurado,
} from "@/lib/mercadopago/cliente";
import { adminConfigurado, criarClienteAdmin } from "@/lib/supabase/admin";
import { criarClienteServidor } from "@/lib/supabase/servidor";
import { urlDoSite } from "@/lib/url";

export type EstadoPagamento = { erro?: string };

const entrada = z.object({
  plano: z.enum(["essencial", "negocio", "completo"]),
  ciclo: z.enum(["mensal", "anual"]),
});

// Cria a assinatura no Mercado Pago e manda o cliente para o checkout.
// Nada e liberado aqui: o status so muda pelo webhook (L4). O valor vem do catalogo
// no servidor, nunca do navegador.
export async function abrirPagamento(
  _anterior: EstadoPagamento,
  formData: FormData,
): Promise<EstadoPagamento> {
  const r = entrada.safeParse({ plano: formData.get("plano"), ciclo: formData.get("ciclo") });
  const voltar = r.success ? `/assinar?plano=${r.data.plano}&ciclo=${r.data.ciclo}` : "/assinar";
  const perfil = await exigirLogin(voltar);
  if (!r.success) return { erro: "Escolha um plano para continuar." };
  if (!mercadoPagoConfigurado() || !adminConfigurado()) {
    return {
      erro: "O pagamento online ainda não está ligado. Fale com a gente para ativar seu plano.",
    };
  }

  const { ciclo } = r.data;
  const plano = planos.find((p) => p.id === r.data.plano)!;

  // Ja assina? O RLS so mostra as assinaturas da propria pessoa.
  const supabase = await criarClienteServidor();
  const { count } = await supabase
    .from("loja_subscriptions")
    .select("id", { count: "exact", head: true })
    .eq("status", "authorized");
  if (count) return { erro: "Você já tem uma assinatura ativa. Ela aparece em Minhas compras." };

  const centavos = centavosPorCobranca(plano, ciclo);

  // D16: checkout da mesma conta, plano, ciclo e valor aberto ha menos de 24 h volta a ser
  // usado, em vez de criar outra assinatura pendente no Mercado Pago a cada clique.
  const reaproveitado = await checkoutAberto(supabase, plano.id, ciclo, centavos);
  if (reaproveitado) redirect(reaproveitado);

  let checkout: string;
  try {
    const pre = await criarPreapproval({
      motivo: `${MARCA} - plano ${plano.nome} (${ciclo})`,
      referencia: perfil.id,
      // Staging: no checkout de teste, o pagador precisa ser o comprador de teste do Mercado Pago.
      emailPagador: process.env.MERCADOPAGO_PAYER_EMAIL_TESTE || perfil.email,
      urlRetorno: `${await urlDoSite()}/assinar/retorno`,
      meses: ciclo === "anual" ? 12 : 1,
      valorReais: centavos / 100,
    });
    if (!pre.init_point) throw new ErroMercadoPago(200, "sem_init_point");

    const { error } = await criarClienteAdmin().from("loja_subscriptions").insert({
      owner_user_id: perfil.id,
      preapproval_id: pre.id,
      plan: plano.id,
      cycle: ciclo,
      amount_cents: centavos,
      status: "pending",
    });
    if (error) throw new ErroMercadoPago(0, `insert_${error.code}`);
    checkout = pre.init_point;
  } catch (e) {
    console.error("[assinatura] falha ao abrir o pagamento:", descreverFalha(e));
    return { erro: "Não foi possível abrir o pagamento agora. Tente de novo em alguns minutos." };
  }

  redirect(checkout);
}

async function checkoutAberto(
  supabase: Awaited<ReturnType<typeof criarClienteServidor>>,
  plano: string,
  ciclo: string,
  centavos: number,
): Promise<string | null> {
  const { data: aberta } = await supabase
    .from("loja_subscriptions")
    .select("preapproval_id, created_at")
    .eq("status", "pending")
    .eq("plan", plano)
    .eq("cycle", ciclo)
    .eq("amount_cents", centavos)
    .order("created_at", { ascending: false })
    .limit(1)
    .maybeSingle();
  if (!aberta?.preapproval_id || !checkoutAindaAberto(aberta.created_at, Date.now())) return null;
  try {
    const real = await buscarAssinatura(aberta.preapproval_id);
    if (real.status === "pending" && real.init_point) return real.init_point;
    // O MP ja mudou o status (ex.: cancelou apos cartao recusado, sem aviso): grava o real.
    await criarClienteAdmin().rpc("loja_sincronizar_assinatura", {
      p_preapproval_id: real.id,
      p_status: real.status,
      p_next_payment_date: real.next_payment_date ?? null,
    });
  } catch (e) {
    console.error("[assinatura] falha ao conferir checkout aberto:", descreverFalha(e));
  }
  return null;
}
