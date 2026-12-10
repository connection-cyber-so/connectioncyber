"use server";

import { redirect } from "next/navigation";
import { z } from "zod";
import { INICIO_LOGADO } from "@/lib/destino";
import { criarClienteServidor } from "@/lib/supabase/servidor";

export type EstadoTroca = { erro?: string; campo?: string };

const schema = z
  .object({
    senha: z
      .string()
      .min(8, "A senha precisa de pelo menos 8 caracteres.")
      .max(72, "A senha pode ter no máximo 72 caracteres."),
    repetir: z.string(),
  })
  .refine((v) => v.senha === v.repetir, { message: "As duas senhas não são iguais." });

export async function trocarSenha(_anterior: EstadoTroca, formData: FormData): Promise<EstadoTroca> {
  const entrada = schema.safeParse({
    senha: formData.get("senha") ?? "",
    repetir: formData.get("repetir") ?? "",
  });
  if (!entrada.success) return { campo: entrada.error.issues[0]?.message };

  // A troca vale so para quem esta com sessao (veio do link do e-mail ou ja entrou).
  const supabase = await criarClienteServidor();
  const { data } = await supabase.auth.getClaims();
  if (!data?.claims?.sub) redirect("/esqueci-a-senha?expirado=1");

  const { error } = await supabase.auth.updateUser({ password: entrada.data.senha });
  if (error) {
    if (error.code === "same_password") return { campo: "Use uma senha diferente da anterior." };
    if (error.code === "weak_password") return { campo: "Senha fraca. Misture letras e números." };
    if (error.status === 429) return { erro: "Muitas tentativas. Aguarde alguns minutos." };
    return { erro: "Não foi possível trocar a senha agora. Peça um novo link." };
  }

  redirect(`${INICIO_LOGADO}?senha=trocada`);
}
