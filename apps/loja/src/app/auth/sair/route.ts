import { NextResponse } from "next/server";
import { criarClienteServidor } from "@/lib/supabase/servidor";
import { urlDoSite } from "@/lib/url";

// Sessao sem perfil no banco (conta apagada ou quebrada): encerra e volta ao login.
export async function GET() {
  const supabase = await criarClienteServidor();
  await supabase.auth.signOut();
  return NextResponse.redirect(`${await urlDoSite()}/entrar?motivo=perfil`);
}
