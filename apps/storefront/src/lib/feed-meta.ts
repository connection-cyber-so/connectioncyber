// Feed do catalogo do Meta (NDP a2c696d, 21/12/2026; na M56 desde a SYNC-NDP-04,
// 22/12/2026). O Gerenciador de Comercio le este CSV em horario agendado e o
// catalogo vai para a loja do WhatsApp Business.
//
// Regras da NDP: um item por modelo (grade junta pelo item_group_id), so preco
// de varejo (atacado e corporativo nunca saem aqui), so produto ativo e com
// saldo, e fica de fora o que o Meta recusaria (sem preco ou sem foto).
//
// Ajustes da M56:
//   - marca = a da empresa do endereco (getMarca), nunca "Nuvem de Papel";
//   - titulo leva cor e tamanho da variante ("Blusa - Azul - M");
//   - colunas color e size do Meta (grade cor x tamanho, D22).
//
// Regras puras, sem imports de valor: rodam em `node --test`.
import type { VarejoProduct } from "./products";

export const COLUNAS_FEED_META = [
  "id",
  "title",
  "description",
  "availability",
  "condition",
  "price",
  "link",
  "image_link",
  "brand",
  "item_group_id",
  "color",
  "size",
] as const;

type Coluna = (typeof COLUNAS_FEED_META)[number];

export type ItemFeed = Pick<
  VarejoProduct,
  "sku" | "name" | "description" | "price" | "estoque" | "fotoUrl" | "grupoPai" | "cor" | "tamanho"
>;

function celula(valor: string) {
  const limpo = valor.replace(/\s+/g, " ").trim();
  return `"${limpo.replace(/"/g, '""')}"`;
}

function absoluta(url: string, origem: string) {
  if (/^https?:\/\//i.test(url)) return url;
  return `${origem}${url.startsWith("/") ? "" : "/"}${url}`;
}

/** O nome ja traz a palavra inteira? ("Blusa Azul" traz "Azul"; "Premium" nao traz "M"). */
function nomeTraz(nome: string, valor: string): boolean {
  const escapado = valor.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
  return new RegExp(`(^|[^\\p{L}\\p{N}])${escapado}($|[^\\p{L}\\p{N}])`, "iu").test(nome);
}

/** "Blusa - Azul - M": acrescenta cor e tamanho que o nome ainda nao traz. */
export function tituloFeed(nome: string, cor: string | null, tamanho: string | null): string {
  const partes = [nome.trim()];
  for (const extra of [cor, tamanho]) {
    const v = (extra ?? "").trim();
    if (v && !nomeTraz(nome, v)) partes.push(v);
  }
  return partes.join(" - ");
}

export function montarFeedMeta(
  itens: ItemFeed[],
  opcoes: { origem: string; marca: string }
): { csv: string; total: number; ignorados: number } {
  // Principal de grade (tem modelos apontando para ele) tambem leva o item_group_id.
  const paisComModelos = new Set(itens.map((p) => p.grupoPai).filter((g): g is string => !!g));

  const linhas: string[] = [COLUNAS_FEED_META.join(",")];
  let ignorados = 0;
  for (const p of itens) {
    if (!(p.price > 0) || !p.fotoUrl || !((p.estoque ?? 0) > 0)) {
      ignorados++;
      continue;
    }
    const ehModelo = !!p.grupoPai && p.grupoPai !== p.sku;
    const grupo = ehModelo ? p.grupoPai! : paisComModelos.has(p.sku) ? p.sku : "";
    const caminho = ehModelo
      ? `/produtos/${encodeURIComponent(p.grupoPai!)}?v=${encodeURIComponent(p.sku)}`
      : `/produtos/${encodeURIComponent(p.sku)}`;
    const titulo = tituloFeed(p.name, p.cor, p.tamanho);
    const valores: Record<Coluna, string> = {
      id: p.sku,
      title: titulo.slice(0, 200),
      description: (p.description?.trim() || titulo).slice(0, 9999),
      availability: "in stock",
      condition: "new",
      price: `${p.price.toFixed(2)} BRL`,
      link: `${opcoes.origem}${caminho}`,
      image_link: absoluta(p.fotoUrl, opcoes.origem),
      brand: opcoes.marca,
      item_group_id: grupo,
      color: (p.cor ?? "").trim(),
      size: (p.tamanho ?? "").trim(),
    };
    linhas.push(COLUNAS_FEED_META.map((c) => celula(valores[c])).join(","));
  }
  return { csv: linhas.join("\n") + "\n", total: linhas.length - 1, ignorados };
}
