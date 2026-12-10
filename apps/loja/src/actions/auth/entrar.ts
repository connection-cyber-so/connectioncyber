"use server";

import { redirect } from "next/navigation";
import { z } from "zod";
import { destinoSeguro, INICIO_LOGADO } from "@/lib/destino";
import { criarClienteServidor } from "@/lib/supabase/servidor";

export type EstadoEntrar = { erro?: string; email?: string };

const schema = z.object({
  email: z.string().trim().toLowerCase().pipe(z.email()),
  senha: z.string().min(1).max(72),
});

export async function entrar(_anterior: EstadoEntrar, formData: FormData): Promise<EstadoEntrar> {
  const email = String(formData.get("email") ?? "");
  const entrada = schema.safeParse({ email, senha: formData.get("senha") ?? "" });
  if (!entrada.success) return { erro: "Informe e-mail e senha.", email };

  const supabase = await criarClienteServidor();
  const { error } = await supabase.auth.signInWithPassword({
    email: entrada.data.email,
    password: entrada.data.senha,
  });
  if (error) {
    if (error.code === "email_not_confirmed") {
      return {
        erro: "Confirme seu e-mail antes de entrar. Procure a mensagem na sua caixa de entrada.",
        email,
      };
    }
    if (error.status === 429) return { erro: "Muitas tentativas. Aguarde alguns minutos.", email };
    return { erro: "E-mail ou senha incorretos.", email };
  }

  redirect(destinoSeguro(formData.get("proximo"), INICIO_LOGADO));
}
