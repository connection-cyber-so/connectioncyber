// Marca da loja (M56-G2): nome, contato e endereço vêm da empresa resolvida
// pelo endereço do site, nunca de texto fixo da Nuvem de Papel.
// Fontes, por ordem: tenant_company (cadastro da empresa emitente),
// tenant_branding.branding_tokens.marca (logo, frase, redes) e tenants.nome.
// Arquivo sem imports: usado no servidor e no navegador.

export type Marca = {
  /** Nome de exibição: branding_tokens.marca.nome, senão fantasia, razão social, tenants.nome. */
  nome: string;
  razaoSocial: string;
  /** CNPJ formatado (00.000.000/0000-00) ou vazio. */
  cnpj: string;
  email: string;
  telefone: string;
  /** Link wa.me de branding_tokens.marca.whatsapp, senão do telefone; null se inválido. */
  whatsappUrl: string | null;
  /** Endereço em uma linha, ou vazio. */
  endereco: string;
  mapsUrl: string | null;
  site: string;
  /** branding_tokens.marca.logo_url: só caminho local (/...) ou https. */
  logoUrl: string | null;
  /** branding_tokens.marca.slogan */
  slogan: string;
  /** branding_tokens.marca.subtitulo (linha menor abaixo do nome no topo). */
  subtitulo: string;
  redes: { label: string; href: string }[];
};

export type DadosMarca = {
  tenantNome?: string | null;
  empresa?: {
    razao_social?: string | null;
    fantasia?: string | null;
    cnpj?: string | null;
    email?: string | null;
    telefone?: string | null;
    site?: string | null;
    endereco?: Record<string, unknown> | null;
  } | null;
  tokens?: Record<string, unknown> | null;
};

const texto = (v: unknown): string => (typeof v === "string" ? v.trim() : "");

export function formatarCnpj(cnpj: string): string {
  const d = cnpj.replace(/\D/g, "");
  return d.length === 14 ? d.replace(/^(\d{2})(\d{3})(\d{3})(\d{4})(\d{2})$/, "$1.$2.$3/$4-$5") : "";
}

export function linkWhatsapp(telefone: string): string | null {
  let d = telefone.replace(/\D/g, "");
  if (d.length === 10 || d.length === 11) d = "55" + d;
  return d.length >= 12 && d.length <= 13 && d.startsWith("55") ? `https://wa.me/${d}` : null;
}

function urlSegura(v: unknown): string | null {
  const s = texto(v);
  if (!s) return null;
  if (s.startsWith("/") && !s.startsWith("//")) return s;
  return /^https:\/\/[^\s"'<>]+$/i.test(s) ? s : null;
}

function enderecoEmUmaLinha(e: Record<string, unknown> | null | undefined): string {
  if (!e) return "";
  const rua = [texto(e.logradouro), texto(e.numero)].filter(Boolean).join(", ");
  const cidadeUf = [texto(e.cidade), texto(e.uf)].filter(Boolean).join("/");
  const cep = texto(e.cep).replace(/\D/g, "");
  return [rua, texto(e.bairro), cidadeUf, cep.length === 8 ? `CEP ${cep.slice(0, 5)}-${cep.slice(5)}` : ""]
    .filter(Boolean)
    .join(" – ");
}

export function montarMarca(dados: DadosMarca): Marca {
  const emp = dados.empresa ?? {};
  const tokensMarca = (dados.tokens?.marca ?? {}) as Record<string, unknown>;
  // Nome de exibição da marca (branding_tokens.marca.nome) vence o fantasia fiscal:
  // a NF-e segue com o cadastro; a loja mostra o nome do logo.
  const nome =
    texto(tokensMarca.nome) || texto(emp.fantasia) || texto(emp.razao_social) || texto(dados.tenantNome) || "Loja";
  const telefone = texto(emp.telefone);
  const endereco = enderecoEmUmaLinha(emp.endereco ?? null);
  const redesBrutas = (tokensMarca.redes ?? {}) as Record<string, unknown>;
  const redes = (["instagram", "facebook", "youtube", "tiktok"] as const)
    .map((k) => ({ label: k[0].toUpperCase() + k.slice(1), href: urlSegura(redesBrutas[k]) ?? "" }))
    .filter((r) => r.href.startsWith("https://"));
  return {
    nome,
    razaoSocial: texto(emp.razao_social),
    cnpj: formatarCnpj(texto(emp.cnpj)),
    email: texto(emp.email),
    telefone,
    // WhatsApp próprio (branding_tokens.marca.whatsapp) vence o telefone do cadastro,
    // que pode ser fixo.
    whatsappUrl: linkWhatsapp(texto(tokensMarca.whatsapp)) ?? linkWhatsapp(telefone),
    endereco,
    mapsUrl: endereco
      ? `https://www.google.com/maps/search/?api=1&query=${encodeURIComponent(endereco)}`
      : null,
    site: texto(emp.site),
    logoUrl: urlSegura(tokensMarca.logo_url),
    slogan: texto(tokensMarca.slogan),
    subtitulo: texto(tokensMarca.subtitulo),
    redes,
  };
}

export const MARCA_VAZIA: Marca = montarMarca({});
