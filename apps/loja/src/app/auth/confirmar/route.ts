import { NextResponse, type NextRequest } from "next/server";
import type { EmailOtpType } from "@supabase/supabase-js";
import { destinoSeguro, INICIO_LOGADO } from "@/lib/destino";
import { criarClienteServidor } from "@/lib/supabase/servidor";
import { urlDoSite } from "@/lib/url";

// Destino dos links de e-mail: confirmacao de cadastro e troca de senha.
export async function GET(request: NextRequest) {
  const url = request.nextUrl;
  const code = url.searchParams.get("code");
  const tokenHash = url.searchParams.get("token_hash");
  const tipo = url.searchParams.get("type") as EmailOtpType | null;
  const supabase = await criarClienteServidor();

  let erro: { code?: string; message: string } | null = { message: "link sem code nem token_hash" };
  if (code) {
    erro = (await supabase.auth.exchangeCodeForSession(code)).error;
  } else if (tokenHash && tipo) {
    erro = (await supabase.auth.verifyOtp({ token_hash: tokenHash, type: tipo })).error;
  }
  // So o codigo e a mensagem do Supabase: sem e-mail, token ou dados da pessoa.
  if (erro) console.warn("[auth/confirmar] falha:", erro.code ?? "", erro.message);

  const proximo = destinoSeguro(url.searchParams.get("proximo"), INICIO_LOGADO);
  const recuperacao = tipo === "recovery" || proximo === "/nova-senha";

  let destino = proximo;
  if (erro) {
    // Troca de senha: o link venceu ou foi aberto em outro navegador. Pede um novo.
    // Cadastro: o Supabase ja confirmou o e-mail; a pessoa so precisa entrar com a senha.
    destino = recuperacao
      ? "/esqueci-a-senha?expirado=1"
      : `/entrar?confirmado=1&proximo=${encodeURIComponent(proximo)}`;
  }
  // Endereco publico, nao url.origin: atras de tunel o Host chega como localhost.
  // urlDoSite() ja termina em /loja; new URL(destino, base) perderia o prefixo.
  return NextResponse.redirect(`${await urlDoSite()}${destino}`);
}
