// Grade cor x tamanho (M56-G3, D22). Regras puras, sem imports: rodam no
// servidor, no navegador e em `node --test`.
//
// Modelo da NDP (0051): o principal tem grupo_pai = o proprio SKU; cada
// variante aponta para o SKU do principal e tem SKU, preco e estoque proprios.
// A G3 so acrescenta o tamanho: cada combinacao cor x tamanho e uma variante.
// A lista de tamanhos da empresa fica em
// tenant_branding.branding_tokens.grade.tamanhos (decisao 1A, 19/12/2026).

export const TAMANHOS_PADRAO: readonly string[] = ["P", "M", "G", "GG", "XG"];

/** Limite da coluna catalog_items.tamanho (check da 0073). */
export const TAMANHO_MAX = 20;
/** Maximo de tamanhos na lista da empresa. */
export const LISTA_TAMANHOS_MAX = 30;

const chave = (v: string | null | undefined): string => (v ?? "").trim().toLocaleLowerCase("pt-BR");

/** Tamanho valido para gravar: 1 a 20 caracteres, sem espaco nas pontas. */
export function limparTamanho(v: unknown): string | null {
  const s = typeof v === "string" ? v.trim() : "";
  if (!s) return null;
  return s.length <= TAMANHO_MAX ? s : null;
}

/**
 * Lista de tamanhos da empresa a partir de branding_tokens.
 * Sem lista valida, devolve a padrao (P, M, G, GG, XG).
 */
export function tamanhosDaEmpresa(tokens: unknown): string[] {
  const grade = (tokens as { grade?: { tamanhos?: unknown } } | null | undefined)?.grade;
  const bruta = Array.isArray(grade?.tamanhos) ? grade.tamanhos : [];
  const vistos = new Set<string>();
  const lista: string[] = [];
  for (const item of bruta) {
    const t = limparTamanho(item);
    if (!t || vistos.has(chave(t))) continue;
    vistos.add(chave(t));
    lista.push(t);
    if (lista.length >= LISTA_TAMANHOS_MAX) break;
  }
  return lista.length > 0 ? lista : [...TAMANHOS_PADRAO];
}

/** Texto digitado no painel ("P, M, G" ou um por linha) vira a lista gravada. */
export function lerListaTamanhos(texto: string): { ok: true; lista: string[] } | { ok: false; erro: string } {
  const partes = String(texto ?? "")
    .split(/[,;\n]/)
    .map((p) => p.trim())
    .filter(Boolean);
  if (partes.length === 0) return { ok: false, erro: "Digite pelo menos um tamanho (ex.: P, M, G)." };
  const longo = partes.find((p) => p.length > TAMANHO_MAX);
  if (longo) return { ok: false, erro: `Tamanho "${longo.slice(0, 25)}" passa de ${TAMANHO_MAX} letras.` };
  const vistos = new Set<string>();
  const lista: string[] = [];
  for (const p of partes) {
    if (vistos.has(chave(p))) continue;
    vistos.add(chave(p));
    lista.push(p);
  }
  if (lista.length > LISTA_TAMANHOS_MAX) {
    return { ok: false, erro: `No máximo ${LISTA_TAMANHOS_MAX} tamanhos.` };
  }
  return { ok: true, lista };
}

/** Rotulo da variante: "Azul · M", "Azul", "M" ou "". */
export function rotuloVariante(cor: string | null | undefined, tamanho: string | null | undefined): string {
  return [(cor ?? "").trim(), (tamanho ?? "").trim()].filter(Boolean).join(" · ");
}

/** Nome com a variante, para carrinho e pedido: "Vestido Midi (Azul · M)". */
export function nomeComVariante(
  nome: string,
  cor: string | null | undefined,
  tamanho: string | null | undefined
): string {
  const rotulo = rotuloVariante(cor, tamanho);
  if (!rotulo) return nome;
  // nome ja traz o rotulo (ex.: item do carrinho salvo antes): nao repete
  if (nome.endsWith(`(${rotulo})`)) return nome;
  return `${nome} (${rotulo})`;
}

/** Ordena tamanhos pela lista da empresa; os de fora vao para o fim, em ordem natural. */
export function ordenarTamanhos(tamanhos: string[], ordem: readonly string[]): string[] {
  const pos = new Map(ordem.map((t, i) => [chave(t), i]));
  return [...tamanhos].sort((a, b) => {
    const pa = pos.get(chave(a));
    const pb = pos.get(chave(b));
    if (pa !== undefined && pb !== undefined) return pa - pb;
    if (pa !== undefined) return -1;
    if (pb !== undefined) return 1;
    return a.localeCompare(b, "pt-BR", { numeric: true, sensitivity: "base" });
  });
}

export type ItemGrade = { id: string; sku: string; cor: string | null; tamanho: string | null };

/**
 * Outra variante do mesmo grupo com a mesma cor e o mesmo tamanho (E3).
 * So confere quando a variante tem cor ou tamanho: grade antiga da NDP, sem
 * rotulo, continua valendo como antes.
 */
export function combinacaoRepetida(
  grupo: ItemGrade[],
  alvo: { id: string | null; cor: string | null; tamanho: string | null }
): ItemGrade | null {
  if (!chave(alvo.cor) && !chave(alvo.tamanho)) return null;
  return (
    grupo.find(
      (i) => i.id !== alvo.id && chave(i.cor) === chave(alvo.cor) && chave(i.tamanho) === chave(alvo.tamanho)
    ) ?? null
  );
}

// ---------- Seletor da pagina do produto (E4, decisao 2A) ----------

export type VarianteSeletor = {
  sku: string;
  cor: string | null;
  tamanho: string | null;
  /** Saldo livre; 0 = sem estoque (sob consulta). */
  estoque: number | null;
};

export type OpcaoCor = {
  cor: string;
  /** SKU que o botao abre. */
  sku: string;
  ativo: boolean;
};

export type OpcaoTamanho = {
  tamanho: string;
  /** SKU da combinacao com a cor escolhida; null = combinacao nao existe. */
  sku: string | null;
  ativo: boolean;
  semEstoque: boolean;
};

export type SeletorGrade = { cores: OpcaoCor[]; tamanhos: OpcaoTamanho[] };

const temEstoque = (v: VarianteSeletor) => v.estoque === null || v.estoque > 0;

/**
 * Monta os 2 seletores (Cor e Tamanho). Devolve null quando nenhuma variante
 * tem tamanho: a pagina continua com o seletor antigo (so Cor/Modelo).
 * A ordem das cores segue a das variantes (principal primeiro).
 */
export function montarSeletorGrade(
  variantes: VarianteSeletor[],
  selecionadoSku: string,
  ordemTamanhos: readonly string[]
): SeletorGrade | null {
  if (!variantes.some((v) => chave(v.tamanho))) return null;
  const atual = variantes.find((v) => v.sku === selecionadoSku) ?? variantes[0];
  if (!atual) return null;

  const coresVistas = new Set<string>();
  const cores: OpcaoCor[] = [];
  for (const v of variantes) {
    const c = chave(v.cor);
    if (!c || coresVistas.has(c)) continue;
    coresVistas.add(c);
    const daCor = variantes.filter((x) => chave(x.cor) === c);
    const destino =
      daCor.find((x) => chave(x.tamanho) === chave(atual.tamanho)) ?? daCor.find(temEstoque) ?? daCor[0];
    cores.push({ cor: (v.cor ?? "").trim(), sku: destino.sku, ativo: c === chave(atual.cor) });
  }

  const nomesTamanho = new Map<string, string>();
  for (const v of variantes) {
    const t = (v.tamanho ?? "").trim();
    if (t && !nomesTamanho.has(chave(t))) nomesTamanho.set(chave(t), t);
  }
  const tamanhos: OpcaoTamanho[] = ordenarTamanhos([...nomesTamanho.values()], ordemTamanhos).map((t) => {
    const combinacao = variantes.find((x) => chave(x.cor) === chave(atual.cor) && chave(x.tamanho) === chave(t));
    return {
      tamanho: t,
      sku: combinacao?.sku ?? null,
      ativo: !!combinacao && combinacao.sku === atual.sku,
      semEstoque: !combinacao || combinacao.estoque === 0,
    };
  });

  return { cores, tamanhos };
}
