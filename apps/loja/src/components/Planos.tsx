"use client";

import { useEffect, useRef, useState } from "react";
import { brl, planos } from "@/data/catalogo";
import { MARCA } from "@/lib/marca";
import s from "./Planos.module.css";
import { comBase } from "@/lib/base";

type Ciclo = "mensal" | "anual";

// Anual: paga 10 meses e usa 12.
const MESES_PAGOS_NO_ANO = 10;

export default function Planos() {
  const [ciclo, setCiclo] = useState<Ciclo>("mensal");
  const listaRef = useRef<HTMLOListElement>(null);

  // Cada cupom só "imprime" quando a vaga dele aparece na tela. Sem JavaScript, os cupons
  // ficam parados e visíveis. No computador os três aparecem juntos e o atraso do CSS
  // faz sair um de cada vez; no celular cada um imprime quando a pessoa rola até ele.
  useEffect(() => {
    const vagas = Array.from(listaRef.current?.children ?? []) as HTMLElement[];
    if (!("IntersectionObserver" in window)) return;

    for (const vaga of vagas) vaga.dataset.fase = "espera";
    const observador = new IntersectionObserver(
      (entradas) => {
        for (const entrada of entradas) {
          if (!entrada.isIntersecting) continue;
          (entrada.target as HTMLElement).dataset.fase = "imprimir";
          observador.unobserve(entrada.target);
        }
      },
      { rootMargin: "0px 0px -15% 0px" },
    );
    for (const vaga of vagas) observador.observe(vaga);
    return () => observador.disconnect();
  }, []);

  return (
    <section id="planos" className={s.planos} aria-labelledby="titulo-planos">
      <div className="envelope">
        <div className={s.topo}>
          <div>
            <h2 id="titulo-planos" className={s.titulo}>
              Planos de assinatura
            </h2>
            <p className={s.apoio}>
              Todo plano libera os produtos do catálogo marcados com o nome dele, e os dos planos
              abaixo.
            </p>
          </div>

          <div className={s.ciclo} role="radiogroup" aria-label="Forma de pagamento">
            <button
              type="button"
              role="radio"
              aria-checked={ciclo === "mensal"}
              onClick={() => setCiclo("mensal")}
            >
              Mensal
            </button>
            <button
              type="button"
              role="radio"
              aria-checked={ciclo === "anual"}
              onClick={() => setCiclo("anual")}
            >
              Anual, 2 meses grátis
            </button>
          </div>
        </div>

        {/* Boca da impressora: os cupons saem daqui */}
        <div className={s.impressora} aria-hidden="true" />

        <ol ref={listaRef} className={s.cupons}>
          {planos.map((p) => {
            const totalAno = p.mensal * MESES_PAGOS_NO_ANO;
            const porMes = ciclo === "anual" ? Math.round(totalAno / 12) : p.mensal;

            return (
              <li key={p.id} id={`plano-${p.id}`} className={s.cupomVaga} data-plano={p.id}>
                {/* key com o ciclo reimprime o cupom quando a pessoa troca mensal/anual */}
                <article key={ciclo} className={s.cupom} aria-labelledby={`nome-plano-${p.id}`}>
                  <p className={s.cabecalho}>
                    {MARCA.toUpperCase()}
                    <br />
                    CUPOM DE ASSINATURA
                  </p>

                  <h3 id={`nome-plano-${p.id}`} className={s.nomePlano}>
                    {p.nome}
                  </h3>
                  <p className={s.paraQuem}>{p.paraQuem}</p>

                  <ul className={s.linhas}>
                    {p.itens.map((item) => (
                      <li key={item}>
                        <span>{item}</span>
                        <span className={s.pontilhado} aria-hidden="true" />
                        <span className={s.ok}>incl.</span>
                      </li>
                    ))}
                  </ul>

                  <div className={s.total}>
                    <span>Total</span>
                    <span className={s.valor}>
                      {brl.format(porMes)}
                      <small>/mês</small>
                    </span>
                  </div>
                  <p className={s.cobranca}>
                    {ciclo === "anual"
                      ? `Cobrado ${brl.format(totalAno)} por ano`
                      : "Cobrado todo mês. Cancele quando quiser"}
                  </p>

                  <a href={comBase(`/assinar?plano=${p.id}&ciclo=${ciclo}`)} className={s.assinar}>
                    Assinar {p.nome}
                  </a>
                </article>
              </li>
            );
          })}
        </ol>
      </div>
    </section>
  );
}
