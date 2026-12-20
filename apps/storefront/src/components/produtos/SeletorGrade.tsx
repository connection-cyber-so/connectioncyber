import Link from "next/link";
import type { CSSProperties } from "react";
import type { VarejoProduct } from "@/lib/products";
import { ProductImage } from "@/components/ProductImage";
import { montarSeletorGrade } from "@/lib/grade";

// Seletor cor x tamanho da pagina do produto (M56-G3, decisao 2A).
// Arquivo so da M56 (divergente da NDP, registrado em docs/m56/NDP-BASE.md):
// a pagina chama este componente so quando alguma variante tem tamanho; sem
// tamanho continua o seletor antigo (Cor/Modelo) igual ao da NDP.
// Cada botao e um link para ?v=SKU: funciona sem JavaScript e o endereco
// pode ser compartilhado com a combinacao escolhida.

const titulo: CSSProperties = {
  fontSize: 13,
  fontWeight: 700,
  textTransform: "uppercase",
  color: "var(--ink-soft)",
  marginBottom: 10,
};

export function SeletorGrade({
  principalSku,
  variantes,
  selecionadoSku,
  ordemTamanhos,
}: {
  principalSku: string;
  variantes: VarejoProduct[];
  selecionadoSku: string;
  ordemTamanhos: readonly string[];
}) {
  const seletor = montarSeletorGrade(variantes, selecionadoSku, ordemTamanhos);
  if (!seletor) return null;
  const href = (sku: string) =>
    sku === principalSku
      ? `/produtos/${encodeURIComponent(principalSku)}`
      : `/produtos/${encodeURIComponent(principalSku)}?v=${encodeURIComponent(sku)}`;
  const corAtiva = seletor.cores.find((c) => c.ativo)?.cor;
  const tamanhoAtivo = seletor.tamanhos.find((t) => t.ativo)?.tamanho;

  return (
    <div data-testid="seletor-grade" style={{ marginBottom: 22 }}>
      {seletor.cores.length > 0 && (
        <>
          <div style={titulo}>
            Cor{corAtiva ? <span style={{ textTransform: "none", fontWeight: 600 }}>: {corAtiva}</span> : null}
          </div>
          <div role="group" aria-label="Cor" style={{ display: "flex", gap: 12, flexWrap: "wrap", marginBottom: 18 }}>
            {seletor.cores.map((c) => {
              const foto = variantes.find((v) => v.sku === c.sku);
              return (
                <Link
                  key={c.cor}
                  href={href(c.sku)}
                  aria-current={c.ativo ? "true" : undefined}
                  data-cor={c.cor}
                  style={{
                    width: 96,
                    textAlign: "center",
                    textDecoration: "none",
                    color: "var(--ink)",
                    border: c.ativo ? "2px solid var(--ink)" : "2px solid var(--ink-faint)",
                    boxShadow: c.ativo ? "0 0 0 3px var(--pink-100)" : "none",
                    borderRadius: 12,
                    padding: 6,
                    background: "#fff",
                  }}
                >
                  <ProductImage
                    category={foto?.category ?? null}
                    name={foto?.name ?? c.cor}
                    fotoUrl={foto?.fotoUrl ?? null}
                    style={{ aspectRatio: "1 / 1", height: "auto" }}
                  />
                  <span style={{ display: "block", marginTop: 4, fontSize: 12, fontWeight: 700 }}>{c.cor}</span>
                </Link>
              );
            })}
          </div>
        </>
      )}

      <div style={titulo}>
        Tamanho{tamanhoAtivo ? <span style={{ textTransform: "none", fontWeight: 600 }}>: {tamanhoAtivo}</span> : null}
      </div>
      <div role="group" aria-label="Tamanho" style={{ display: "flex", gap: 10, flexWrap: "wrap" }}>
        {seletor.tamanhos.map((t) => {
          const base: CSSProperties = {
            minWidth: 52,
            height: 44,
            padding: "0 12px",
            display: "inline-flex",
            alignItems: "center",
            justifyContent: "center",
            borderRadius: 10,
            fontWeight: 700,
            fontSize: 14,
            textDecoration: t.semEstoque ? "line-through" : "none",
            background: t.ativo ? "var(--ink)" : "#fff",
            color: t.ativo ? "#fff" : t.semEstoque ? "var(--ink-soft)" : "var(--ink)",
            border: t.ativo ? "2px solid var(--ink)" : "2px solid var(--ink-faint)",
            opacity: t.semEstoque && !t.ativo ? 0.55 : 1,
          };
          if (!t.sku) {
            // combinacao que nao existe nesta cor: aparece cinza, sem link
            return (
              <span
                key={t.tamanho}
                aria-disabled="true"
                title={`${t.tamanho}: não tem nesta cor`}
                data-tamanho={t.tamanho}
                style={{ ...base, cursor: "not-allowed" }}
              >
                {t.tamanho}
              </span>
            );
          }
          return (
            <Link
              key={t.tamanho}
              href={href(t.sku)}
              aria-current={t.ativo ? "true" : undefined}
              title={t.semEstoque ? `${t.tamanho}: sem estoque (sob consulta)` : t.tamanho}
              data-tamanho={t.tamanho}
              data-sem-estoque={t.semEstoque ? "true" : undefined}
              style={base}
            >
              {t.tamanho}
            </Link>
          );
        })}
      </div>
    </div>
  );
}
