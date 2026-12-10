"use server";

import { refresh } from "next/cache";
import { z } from "zod";
import { nomeDoPlano, produtos, produtosDoPlano, type PlanoId } from "@/data/catalogo";
import { exigirAdmin } from "@/lib/auth/sessao";
import { fimDoDia, periodoPagoValido } from "@/lib/assinatura/regras";
import { adminConfigurado, criarClienteAdmin } from "@/lib/supabase/admin";

// Liberacao manual de acesso (L3). Toda acao confere o papel de admin de novo e
// passa pelas funcoes do banco, que exigem motivo e gravam audit_logs.
export type EstadoAdmin = { ok?: string; erro?: string };

const SEM_BANCO: EstadoAdmin = { erro: "SUPABASE_SECRET_KEY ausente no servidor." };

// Libera todos os produtos do plano de uma assinatura paga. O prazo e o paid_until
// da assinatura, e cada nova cobranca aprovada estende esse prazo sozinha.
export async function liberarPlano(_a: EstadoAdmin, formData: FormData): Promise<EstadoAdmin> {
  const admin = await exigirAdmin();
  const id = z.uuid().safeParse(formData.get("id"));
  if (!id.success) return { erro: "Assinatura inválida." };
  if (!adminConfigurado()) return SEM_BANCO;

  const db = criarClienteAdmin();
  const { data: sub } = await db
    .from("loja_subscriptions")
    .select("id, owner_user_id, plan, status, paid_until")
    .eq("id", id.data)
    .maybeSingle();
  if (!sub) return { erro: "Assinatura não encontrada." };
  // Sem pagamento aprovado, paid_until e nulo e o direito nasceria sem prazo: bloquear.
  if (!periodoPagoValido(sub.paid_until, Date.now())) {
    return { erro: "Essa assinatura não tem período pago em aberto. Nada foi liberado." };
  }

  const { data: atuais } = await db
    .from("loja_entitlements")
    .select("id, product_slug, origin_id")
    .eq("owner_user_id", sub.owner_user_id)
    .eq("origin", "assinatura")
    .eq("status", "ativo");

  const motivo = `Plano ${nomeDoPlano(sub.plan as PlanoId)} pago`;
  let liberados = 0;
  let jaTinha = 0;
  for (const produto of produtosDoPlano(sub.plan as PlanoId)) {
    const existente = (atuais ?? []).find((e) => e.product_slug === produto.id);
    if (existente?.origin_id === sub.id) {
      jaTinha++;
      continue;
    }
    // Direito de uma assinatura anterior: troca pela atual (o indice so aceita um ativo por origem).
    if (existente) {
      const { error } = await db.rpc("loja_revogar_acesso", {
        p_entitlement_id: existente.id,
        p_reason: "substituído pela assinatura nova",
        p_actor: admin.id,
      });
      if (error) return { erro: `Falha ao trocar ${produto.nome} (${error.message}).` };
    }
    const { error } = await db.rpc("loja_conceder_acesso", {
      p_owner: sub.owner_user_id,
      p_product_slug: produto.id,
      p_origin: "assinatura",
      p_origin_id: sub.id,
      p_valid_until: null,
      p_reason: motivo,
      p_actor: admin.id,
    });
    if (error) return { erro: `Falha ao liberar ${produto.nome} (${error.message}).` };
    liberados++;
  }

  refresh();
  return {
    ok:
      liberados > 0
        ? `${liberados} produto(s) liberado(s)${jaTinha ? `, ${jaTinha} já estavam liberados` : ""}.`
        : "Todos os produtos do plano já estavam liberados.",
  };
}

const manual = z.object({
  email: z.email().transform((e) => e.trim().toLowerCase()),
  produto: z.enum(produtos.map((p) => p.id) as [string, ...string[]]),
  origem: z.enum(["manual", "cortesia"]),
  ate: z.string().optional(),
  motivo: z.string().trim().min(3).max(200),
});

// Acesso avulso (manual ou cortesia), por e-mail de quem ja tem conta.
export async function concederManual(_a: EstadoAdmin, formData: FormData): Promise<EstadoAdmin> {
  const admin = await exigirAdmin();
  const r = manual.safeParse({
    email: formData.get("email"),
    produto: formData.get("produto"),
    origem: formData.get("origem"),
    ate: formData.get("ate") || undefined,
    motivo: formData.get("motivo"),
  });
  if (!r.success) return { erro: "Preencha e-mail, produto, origem e motivo (mínimo 3 letras)." };
  const ate = r.data.ate ? fimDoDia(r.data.ate) : null;
  if (r.data.ate && !ate) return { erro: "Data de validade inválida." };
  if (!adminConfigurado()) return SEM_BANCO;

  const db = criarClienteAdmin();
  const { data: perfil } = await db
    .from("users")
    .select("id")
    .eq("email", r.data.email)
    .maybeSingle();
  if (!perfil) return { erro: "Nenhuma conta com esse e-mail. A pessoa precisa se cadastrar antes." };

  const { error } = await db.rpc("loja_conceder_acesso", {
    p_owner: perfil.id,
    p_product_slug: r.data.produto,
    p_origin: r.data.origem,
    p_origin_id: null,
    p_valid_until: ate,
    p_reason: r.data.motivo,
    p_actor: admin.id,
  });
  if (error?.code === "23505") {
    return { erro: "Essa pessoa já tem esse produto liberado com essa origem." };
  }
  if (error) return { erro: `Falha ao liberar (${error.message}).` };

  refresh();
  return { ok: "Acesso liberado." };
}

const revogacao = z.object({
  id: z.uuid(),
  motivo: z.string().trim().min(3).max(200),
});

export async function revogar(_a: EstadoAdmin, formData: FormData): Promise<EstadoAdmin> {
  const admin = await exigirAdmin();
  const r = revogacao.safeParse({ id: formData.get("id"), motivo: formData.get("motivo") });
  if (!r.success) return { erro: "Escreva o motivo (mínimo 3 letras)." };
  if (!adminConfigurado()) return SEM_BANCO;

  const { error } = await criarClienteAdmin().rpc("loja_revogar_acesso", {
    p_entitlement_id: r.data.id,
    p_reason: r.data.motivo,
    p_actor: admin.id,
  });
  if (error) return { erro: `Falha ao revogar (${error.message}).` };

  refresh();
  return { ok: "Acesso revogado." };
}
