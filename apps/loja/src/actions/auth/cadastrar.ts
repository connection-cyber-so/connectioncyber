"use server";

import { z } from "zod";
import { destinoSeguro, INICIO_LOGADO } from "@/lib/destino";
import { criarClienteServidor } from "@/lib/supabase/servidor";
import { urlDoSite } from "@/lib/url";

export type CampoCadastro = "nome" | "email" | "senha";

export type EstadoCadastro = {
  ok?: boolean;
  erro?: string;
  campos?: Partial<Record<CampoCadastro, string>>;
  email?: string;
  valores?: { nome: string; email: string };
};

const MSG_EMAIL_REPETIDO =
  "Este e-mail já tem cadastro. Entre com sua senha ou use “Esqueci a senha”.";
const MSG_GENERICA = "Não foi possível criar sua conta agora. Tente de novo em alguns minutos.";

const schema = z.object({
  nome: z.string().trim().min(3, "Informe seu nome completo.").max(120, "Nome muito longo."),
  email: z.string().trim().toLowerCase().pipe(z.email("E-mail inválido.")),
  senha: z
    .string()
    .min(8, "A senha precisa de pelo menos 8 caracteres.")
    .max(72, "A senha pode ter no máximo 72 caracteres."),
});

export async function cadastrar(
  anterior: EstadoCadastro,
  formData: FormData,
): Promise<EstadoCadastro> {
  const valores = {
    nome: String(formData.get("nome") ?? ""),
    email: String(formData.get("email") ?? ""),
  };
  const r = await processar(anterior, formData);
  return r.ok ? r : { ...r, valores };
}

async function processar(_anterior: EstadoCadastro, formData: FormData): Promise<EstadoCadastro> {
  const entrada = schema.safeParse({
    nome: formData.get("nome") ?? "",
    email: formData.get("email") ?? "",
    senha: formData.get("senha") ?? "",
  });
  if (!entrada.success) {
    const erros = z.flattenError(entrada.error).fieldErrors;
    const campos: EstadoCadastro["campos"] = {};
    for (const [campo, msgs] of Object.entries(erros)) {
      if (msgs?.[0]) campos[campo as CampoCadastro] = msgs[0];
    }
    return { campos };
  }
  const { nome, email, senha } = entrada.data;
  const proximo = destinoSeguro(formData.get("proximo"), INICIO_LOGADO);

  // O perfil nasce no banco (gatilho criar_perfil), sempre como cliente, com o nome abaixo.
  const supabase = await criarClienteServidor();
  const { data, error } = await supabase.auth.signUp({
    email,
    password: senha,
    options: {
      data: { full_name: nome },
      emailRedirectTo: `${await urlDoSite()}/auth/confirmar?proximo=${encodeURIComponent(proximo)}`,
    },
  });
  if (error) {
    if (error.code === "user_already_exists") return { erro: MSG_EMAIL_REPETIDO };
    // So acontece com o SMTP padrao do Supabase (entrega so para a equipe). Com o Resend (D6) nao deve aparecer.
    if (error.code === "email_address_not_authorized") {
      return { campos: { email: "Na fase de testes, só e-mails autorizados recebem a confirmação." } };
    }
    if (error.code === "weak_password") {
      return { campos: { senha: "Senha fraca. Misture letras e números." } };
    }
    if (error.code === "over_email_send_rate_limit" || error.status === 429) {
      return { erro: "Muitas tentativas. Aguarde alguns minutos e tente de novo." };
    }
    return { erro: MSG_GENERICA };
  }
  // E-mail ja confirmado em outra conta: o Supabase devolve usuario sem identidades.
  if (!data.user || data.user.identities?.length === 0) return { erro: MSG_EMAIL_REPETIDO };

  return { ok: true, email };
}
