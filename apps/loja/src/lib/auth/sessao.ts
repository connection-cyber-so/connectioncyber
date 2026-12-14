import "server-only";
import { cache } from "react";
import { notFound, redirect } from "next/navigation";
import { connection } from "next/server";
import { INICIO_LOGADO } from "@/lib/destino";
import { criarClienteServidor } from "@/lib/supabase/servidor";

export type Perfil = {
  id: string;
  full_name: string;
  email: string;
  role: "cliente" | "admin";
};

// Le a sessao (JWT conferido) e o perfil uma vez por requisicao.
export const obterSessao = cache(async () => {
  // A sessao e sempre por requisicao: o getClaims compara a validade do JWT com a hora atual,
  // o que o cacheComponents nao aceita no prerender.
  await connection();
  const supabase = await criarClienteServidor();
  const { data } = await supabase.auth.getClaims();
  const uid = data?.claims?.sub;
  if (!uid) return { uid: null, perfil: null };

  // Perfil unico da plataforma (public.users, criado no cadastro por handle_new_user).
  const [{ data: usuario }, { data: ehAdmin }] = await Promise.all([
    supabase
      .from("users")
      .select("id, full_name:nome, email")
      .eq("id", uid)
      .maybeSingle<Omit<Perfil, "role">>(),
    supabase.rpc("loja_eh_admin"),
  ]);
  // O papel vem do banco (user_roles da plataforma), nunca dos metadados.
  const perfil: Perfil | null = usuario ? { ...usuario, role: ehAdmin === true ? "admin" : "cliente" } : null;
  return { uid, perfil };
});

// Paginas da area logada. `voltar` e o caminho para onde voltar depois de entrar.
export async function exigirLogin(voltar = INICIO_LOGADO): Promise<Perfil> {
  const { uid, perfil } = await obterSessao();
  if (!uid) redirect(`/entrar?proximo=${encodeURIComponent(voltar)}`);
  if (!perfil) redirect("/auth/sair");
  return perfil;
}

// Paginas e acoes do /admin. Quem nao e admin ve "pagina nao encontrada":
// nao revela que o painel existe. Admin = papel 'admin' em user_roles da plataforma.
export async function exigirAdmin(voltar = "/admin"): Promise<Perfil> {
  const perfil = await exigirLogin(voltar);
  if (perfil.role !== "admin") notFound();
  return perfil;
}

export function primeiroNome(nome: string): string {
  return nome.trim().split(/\s+/)[0] ?? "";
}
