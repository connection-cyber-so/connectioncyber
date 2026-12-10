// Para onde mandar a pessoa depois do login. So aceita caminho interno do site,
// para que um link "?proximo=https://outro-site" nao vire redirecionamento aberto.
export function destinoSeguro(proximo: unknown, padrao: string): string {
  const s = typeof proximo === "string" ? proximo : "";
  const interno =
    s.startsWith("/") &&
    s[1] !== "/" &&
    s[1] !== "\\" &&
    !s.includes("\\") &&
    !/\s/.test(s);
  return interno ? s : padrao;
}

// Pagina padrao depois de entrar.
export const INICIO_LOGADO = "/minhas-compras";
