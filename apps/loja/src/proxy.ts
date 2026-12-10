import { NextResponse, type NextRequest } from "next/server";
import { createServerClient } from "@supabase/ssr";
import { comBase } from "@/lib/base";
import { destinoSeguro, INICIO_LOGADO } from "@/lib/destino";

// A vitrine e aberta. So estas areas exigem login.
const PROTEGIDAS = ["/assinar", "/minhas-compras", "/nova-senha", "/admin"];
// Quem ja entrou nao precisa destas telas.
const SO_VISITANTE = ["/entrar", "/cadastro"];

function dentroDe(caminho: string, lista: string[]) {
  return lista.some((p) => caminho === p || caminho.startsWith(`${p}/`));
}

// Checagem otimista: renova a sessao e redireciona por login.
// Cada pagina e cada Server Action conferem a sessao de novo (src/lib/auth/sessao.ts).
export async function proxy(request: NextRequest) {
  const caminho = request.nextUrl.pathname;

  // Webhooks nao usam sessao: a autenticidade e conferida na propria rota.
  if (caminho.startsWith("/api/webhooks/")) return NextResponse.next();
  // Rotinas agendadas da Vercel: conferem o CRON_SECRET na propria rota.
  if (caminho.startsWith("/api/rotinas/")) return NextResponse.next();

  // Link de e-mail que caiu na raiz (endereco fora da lista de Redirect URLs do Supabase).
  if (caminho === "/" && request.nextUrl.searchParams.has("code")) {
    const url = request.nextUrl.clone();
    url.pathname = "/auth/confirmar";
    return NextResponse.redirect(url);
  }

  let response = NextResponse.next({ request });

  const supabase = createServerClient(
    process.env.NEXT_PUBLIC_SUPABASE_URL!,
    process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY!,
    {
      cookies: {
        getAll() {
          return request.cookies.getAll();
        },
        setAll(cookiesToSet, headers) {
          cookiesToSet.forEach(({ name, value }) => request.cookies.set(name, value));
          response = NextResponse.next({ request });
          cookiesToSet.forEach(({ name, value, options }) =>
            response.cookies.set(name, value, options),
          );
          Object.entries(headers ?? {}).forEach(([k, v]) => response.headers.set(k, v));
        },
      },
    },
  );

  const { data } = await supabase.auth.getClaims();
  const logado = Boolean(data?.claims?.sub);

  // `destino` ja vem validado: caminho interno, com ou sem query.
  const redirecionar = (destino: string) => {
    // request.nextUrl.pathname vem sem o /loja (basePath); o redirect absoluto precisa dele.
    const r = NextResponse.redirect(new URL(comBase(destino), request.nextUrl.origin));
    response.cookies.getAll().forEach((c) => r.cookies.set(c));
    return r;
  };

  if (!logado && dentroDe(caminho, PROTEGIDAS)) {
    const voltar = caminho + request.nextUrl.search;
    return redirecionar(`/entrar?proximo=${encodeURIComponent(voltar)}`);
  }
  // So em GET: um POST de Server Action que recebe redirect quebra no navegador.
  if (logado && SO_VISITANTE.includes(caminho) && request.method === "GET") {
    const proximo = request.nextUrl.searchParams.get("proximo");
    return redirecionar(destinoSeguro(proximo, INICIO_LOGADO));
  }
  return response;
}

export const config = {
  matcher: [
    "/((?!_next/static|_next/image|favicon.ico|.*\\.(?:svg|png|jpg|jpeg|gif|webp|ico)$).*)",
  ],
};
