"use server";

import { z } from "zod";
import { criarClienteServidor } from "@/lib/supabase/servidor";
import { urlDoSite } from "@/lib/url";

export type EstadoPedido = { ok?: boolean; erro?: string; email?: string };

const schema = z.string().trim().toLowerCase().pipe(z.email());

export async function pedirNovaSenha(
  _anterior: EstadoPedido,
  formData: FormData,
): Promise<EstadoPedido> {
  const email = String(formData.get("email") ?? "");
  const entrada = schema.safeParse(email);
  if (!entrada.success) return { erro: "Informe um e-mail válido.", email };

  const supabase = await criarClienteServidor();
  const { error } = await supabase.auth.resetPasswordForEmail(entrada.data, {
    redirectTo: `${await urlDoSite()}/auth/confirmar?proximo=${encodeURIComponent("/nova-senha")}`,
  });
  if (error) {
    if (error.code === "over_email_send_rate_limit" || error.status === 429) {
      return { erro: "Muitas tentativas. Aguarde alguns minutos e tente de novo.", email };
    }
    if (error.code === "email_address_not_authorized") {
      return { erro: "Na fase de testes, só e-mails autorizados recebem o link.", email };
    }
  }
  // Mesma resposta com ou sem conta: a tela nao revela quais e-mails estao cadastrados.
  return { ok: true, email: entrada.data };
}
