"use client";

import { useState } from "react";
import { EMPRESA } from "@/lib/empresa";
import {
  categorias,
  nomeDoPlano,
  planoInclui,
  planoQueIncluiTudo,
  planos,
  produtos,
  type Categoria,
  type PlanoId,
  type Produto,
} from "@/data/catalogo";
import s from "./Vitrine.module.css";

type Filtro = Categoria | "todas";

export default function Vitrine() {
  const [filtro, setFiltro] = useState<Filtro>("todas");
  const [foco, setFoco] = useState<PlanoId | null>(null);

  const corredores = categorias.filter((c) => filtro === "todas" || c.id === filtro);
  const incluidos = foco ? produtos.filter((p) => planoInclui(foco, p)).length : 0;

  return (
    <section id="catalogo" className={s.vitrine} aria-labelledby="titulo-catalogo">
      <div className="envelope">
        <h2 id="titulo-catalogo" className={s.titulo}>
          Catálogo
        </h2>

        <div className={s.controles}>
          <div className={s.grupo} role="group" aria-label="Filtrar por tipo">
            <BotaoFiltro ativo={filtro === "todas"} onClick={() => setFiltro("todas")}>
              Tudo <span className={s.qtd}>{produtos.length}</span>
            </BotaoFiltro>
            {categorias.map((c) => (
              <BotaoFiltro key={c.id} ativo={filtro === c.id} onClick={() => setFiltro(c.id)}>
                {c.nome}{" "}
                <span className={s.qtd}>
                  {produtos.filter((p) => p.categoria === c.id).length}
                </span>
              </BotaoFiltro>
            ))}
          </div>

          <div className={s.grupo} role="group" aria-label="Destacar o que um plano inclui">
            <span className={s.grupoRotulo}>O que vem no plano</span>
            {planos.map((p) => (
              <BotaoFiltro
                key={p.id}
                ativo={foco === p.id}
                variante="plano"
                onClick={() => setFoco(foco === p.id ? null : p.id)}
              >
                {p.nome}
              </BotaoFiltro>
            ))}
          </div>
        </div>

        <p className={s.aviso} aria-live="polite">
          {foco
            ? `O plano ${nomeDoPlano(foco)} inclui ${incluidos} de ${produtos.length} produtos. Os outros ficam em cinza.`
            : ""}
        </p>

        {corredores.map((c) => {
          const itens = produtos.filter((p) => p.categoria === c.id);
          return (
            <section
              key={c.id}
              id={`corredor-${c.id}`}
              className={s.corredor}
              aria-labelledby={`titulo-${c.id}`}
            >
              <header className={s.corredorTopo}>
                <h3 id={`titulo-${c.id}`} className={s.corredorNome}>
                  {c.nome}
                </h3>
                <p className={s.corredorDescricao}>{c.descricao}</p>
              </header>

              <ul className={s.prateleira}>
                {itens.map((p) => (
                  <ItemProduto key={p.id} produto={p} foco={foco} />
                ))}
                <PontaDeGondola
                  quantidade={itens.length}
                  nomeCorredor={c.nome}
                  plano={planoQueIncluiTudo(itens)}
                />
              </ul>
            </section>
          );
        })}
      </div>
    </section>
  );
}

/**
 * Preenche o espaco vazio no fim da prateleira. A prateleira tem 4 colunas no
 * desktop e 2 no tablet; --s4 e --s2 dizem quantas colunas sobram em cada caso.
 * Sem sobra (linha completa) ou no celular (1 coluna), o bloco nao aparece.
 */
function PontaDeGondola({
  quantidade,
  nomeCorredor,
  plano,
}: {
  quantidade: number;
  nomeCorredor: string;
  plano: PlanoId;
}) {
  const s4 = (4 - (quantidade % 4)) % 4;
  const s2 = (2 - (quantidade % 2)) % 2;

  return (
    <li
      className={s.ponta}
      data-s4={s4}
      data-s2={s2}
      style={{ "--s4": s4, "--s2": s2 } as React.CSSProperties}
    >
      <p className={s.pontaTexto}>
        {quantidade === 1 ? "Este item" : `Os ${quantidade} itens`} de {nomeCorredor} entram no
        plano <strong>{nomeDoPlano(plano)}</strong>.
      </p>
      <a href={`#plano-${plano}`} className={s.acao}>
        Ver plano {nomeDoPlano(plano)}
      </a>
    </li>
  );
}

function BotaoFiltro({
  ativo,
  onClick,
  children,
  variante,
}: {
  ativo: boolean;
  onClick: () => void;
  children: React.ReactNode;
  variante?: "plano";
}) {
  return (
    <button
      type="button"
      aria-pressed={ativo}
      onClick={onClick}
      className={`${s.filtro} ${variante === "plano" ? s.filtroPlano : ""}`}
    >
      {children}
    </button>
  );
}

function ItemProduto({ produto: p, foco }: { produto: Produto; foco: PlanoId | null }) {
  const incluso = foco ? planoInclui(foco, p) : null;
  const estado = incluso === null ? "" : incluso ? s.incluso : s.fora;

  return (
    <li className={`${s.item} ${estado}`}>
      <article className={s.corpo} aria-labelledby={`nome-${p.id}`}>
        {p.novo && <span className={s.novo}>Novo</span>}
        <h4 id={`nome-${p.id}`} className={s.nome}>
          {p.nome}
        </h4>
        <p className={s.resumo}>{p.resumo}</p>
        <ul className={s.destaques}>
          {p.destaques.map((d) => (
            <li key={d}>{d}</li>
          ))}
        </ul>
        <a href={`#plano-${p.planoMinimo}`} className={s.acao}>
          Ver plano {nomeDoPlano(p.planoMinimo)}
        </a>
      </article>

      {/* Trilho da prateleira com a etiqueta de preco */}
      <div className={s.trilho}>
        <div className={s.etiqueta}>
          {incluso ? (
            <span className={s.etiquetaIncluso}>Incluso no {nomeDoPlano(foco!)}</span>
          ) : (
            <>
              <a href={`#plano-${p.planoMinimo}`} className={s.etiquetaPlano}>
                No plano
                <br />
                <strong>{nomeDoPlano(p.planoMinimo)}</strong>
              </a>
              {/* Fora do plano, cada produto e negociado a parte (Joaquim, 07/12/2026). */}
              <a
                href={`mailto:${EMPRESA.email}?subject=${encodeURIComponent(`Orçamento: ${p.nome}`)}`}
                className={s.etiquetaPreco}
              >
                <span className={s.etiquetaValor}>Sob consulta</span>
                <small>Falar com a gente</small>
              </a>
            </>
          )}
        </div>
      </div>
    </li>
  );
}
