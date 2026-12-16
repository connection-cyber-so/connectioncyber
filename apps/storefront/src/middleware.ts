import { NextRequest, NextResponse } from "next/server";
import { createServerClient, type CookieOptions } from "@supabase/ssr";
import { papelPermitidoNoModulo } from "@/lib/rbac";
import { normalizeRequestHost, resolveTenantIdByHost, TENANT_HEADER } from "@/lib/tenant-host";

// 1) Resolve a empresa pelo endereço e grava x-cc-tenant-id (apaga o que o cliente enviar).
//    Endereço desconhecido → 404. Fail-closed.
// 2) Áreas privadas (/crm, /configuracoes, /pdv, /financeiro, /compras, /vendas, /portal,
//    /email, /logistica): exige sessão Supabase Auth e uma linha ATIVA em varejo_profiles
//    DESTA empresa (M56-G2, espelho NDP 0072), com papel autorizado pelo módulo (rbac.ts).
//    Substitui a checagem pelo ERP (storefront_has_permission, 0061): as policies do
//    espelho usam varejo_tem_papel, então o acesso segue a mesma fonte.

const PRIVATE_PREFIXES = [
  "/crm",
  "/configuracoes",
  "/logistica",
  "/pdv",
  "/financeiro",
  "/compras",
  "/vendas",
  "/email",
  "/portal",
];

function isPrivatePath(pathname: string): boolean {
  return PRIVATE_PREFIXES.some((prefix) => pathname === prefix || pathname.startsWith(`${prefix}/`));
}

export async function middleware(request: NextRequest) {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const key = process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY;

  if (!url || !key) {
    return new NextResponse("Area temporariamente indisponivel (credenciais nao configuradas).", {
      status: 503,
    });
  }

  const host = normalizeRequestHost(request.headers.get("host"));
  const tenantId = host ? await resolveTenantIdByHost(host) : null;

  if (!tenantId) {
    return new NextResponse("Endereco nao associado a nenhuma empresa.", { status: 404 });
  }

  // Cabeçalho do cliente é descartado: só a empresa resolvida pelo endereço segue adiante.
  const requestHeaders = new Headers(request.headers);
  requestHeaders.delete(TENANT_HEADER);
  requestHeaders.set(TENANT_HEADER, tenantId);

  let response = NextResponse.next({ request: { headers: requestHeaders } });

  if (!isPrivatePath(request.nextUrl.pathname)) {
    return response;
  }

  const supabase = createServerClient(url, key, {
    cookies: {
      getAll() {
        return request.cookies.getAll();
      },
      setAll(cookiesToSet: { name: string; value: string; options: CookieOptions }[]) {
        cookiesToSet.forEach(({ name, value }) => request.cookies.set(name, value));
        response = NextResponse.next({ request: { headers: requestHeaders } });
        cookiesToSet.forEach(({ name, value, options }) => response.cookies.set(name, value, options));
      },
    },
  });

  const {
    data: { user },
  } = await supabase.auth.getUser();

  if (!user) {
    const login = new URL("/login", request.url);
    login.searchParams.set("next", request.nextUrl.pathname);
    return NextResponse.redirect(login);
  }

  // Policy varejo_profiles_le_proprio: o usuário só lê as próprias linhas.
  // O filtro por empresa é obrigatório: a mesma pessoa pode estar em várias lojas.
  const { data: perfil } = await supabase
    .from("varejo_profiles")
    .select("role, status")
    .eq("user_id", user.id)
    .eq("tenant_id", tenantId)
    .maybeSingle();

  if (!perfil) {
    return new NextResponse("Acesso restrito: seu usuario nao faz parte da equipe desta empresa.", {
      status: 403,
    });
  }

  if (perfil.status !== "ativo") {
    return new NextResponse("Acesso restrito: perfil desativado.", { status: 403 });
  }

  if (!papelPermitidoNoModulo(request.nextUrl.pathname, perfil.role)) {
    return new NextResponse("Acesso restrito: seu papel nao tem permissao neste modulo.", {
      status: 403,
    });
  }

  return response;
}

export const config = {
  matcher: ["/((?!_next/static|_next/image|favicon.ico|.*\\.(?:png|jpg|jpeg|webp|gif|svg|mp4|css|js|txt)$).*)"],
};
