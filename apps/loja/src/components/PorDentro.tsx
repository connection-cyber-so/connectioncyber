"use client";

import Image from "next/image";
import { comBase } from "@/lib/base";
import Link from "next/link";
import { useEffect, useRef, useState, useSyncExternalStore, type KeyboardEvent } from "react";
import { negociosDemo, type NegocioDemo } from "@/data/telas";
import s from "./PorDentro.module.css";

type NegocioId = NegocioDemo["id"];

const CONSULTA_MOVIMENTO = "(prefers-reduced-motion: reduce)";

function assinarMovimento(avisar: () => void) {
  const consulta = window.matchMedia(CONSULTA_MOVIMENTO);
  consulta.addEventListener("change", avisar);
  return () => consulta.removeEventListener("change", avisar);
}
const comMovimento = () => !window.matchMedia(CONSULTA_MOVIMENTO).matches;
// No servidor nao da para saber: a pilha sai aberta e parada (tambem vale sem JavaScript).
const comMovimentoNoServidor = () => false;

export default function PorDentro() {
  const [ativo, setAtivo] = useState<NegocioId>(negociosDemo[0].id);
  const [visto, setVisto] = useState(false);
  const [destaque, setDestaque] = useState<number | null>(null);
  const [foco, setFoco] = useState<number | null>(null);

  const movimento = useSyncExternalStore(
    assinarMovimento,
    comMovimento,
    comMovimentoNoServidor,
  );
  const palcoRef = useRef<HTMLDivElement>(null);
  const abasRef = useRef<(HTMLButtonElement | null)[]>([]);

  const negocio = negociosDemo.find((n) => n.id === ativo)!;

  // "espera": camadas escondidas ate o palco aparecer na tela.
  // "montar": o CSS faz as camadas cairem na pilha e depois se separarem. Trocar de negocio
  // recria a pilha (key) e a montagem toca de novo.
  // "aberta": pilha separada e parada.
  const fase = !movimento ? "aberta" : visto ? "montar" : "espera";

  useEffect(() => {
    const palco = palcoRef.current;
    if (!movimento || visto || !palco) return;
    const observador = new IntersectionObserver(
      (entradas) => {
        if (!entradas.some((e) => e.isIntersecting)) return;
        observador.disconnect();
        setVisto(true);
      },
      { rootMargin: "0px 0px -20% 0px" },
    );
    observador.observe(palco);
    return () => observador.disconnect();
  }, [movimento, visto]);

  function escolher(id: NegocioId) {
    if (id === ativo) return;
    setAtivo(id);
    setFoco(null);
    setDestaque(null);
  }

  // Setas, Home e End trocam de aba (padrao de abas do WAI-ARIA).
  function teclaNasAbas(e: KeyboardEvent<HTMLDivElement>) {
    const atual = negociosDemo.findIndex((n) => n.id === ativo);
    const ultimo = negociosDemo.length - 1;
    const destino =
      e.key === "ArrowRight" ? (atual === ultimo ? 0 : atual + 1)
      : e.key === "ArrowLeft" ? (atual === 0 ? ultimo : atual - 1)
      : e.key === "Home" ? 0
      : e.key === "End" ? ultimo
      : null;
    if (destino === null) return;
    e.preventDefault();
    escolher(negociosDemo[destino].id);
    abasRef.current[destino]?.focus();
  }

  // A lista mostra a camada de cima primeiro; o numero bate com o selo da tela.
  const ordemLista = [2, 1, 0];

  return (
    <section id="por-dentro" className={s.secao} aria-labelledby="titulo-por-dentro">
      <div className="envelope">
        <div className={s.topo}>
          <div>
            <h2 id="titulo-por-dentro" className={s.titulo}>
              Por dentro dos sistemas
            </h2>
            <p className={s.apoio}>
              Site, ponto de venda e gestão ligados: o pedido do site cai no caixa, e a venda do
              caixa vai para a gestão. Veja as telas nas cores de três negócios.
            </p>
          </div>

          <div
            className={s.abas}
            role="tablist"
            aria-label="Escolha o negócio"
            onKeyDown={teclaNasAbas}
          >
            {negociosDemo.map((n, i) => (
              <button
                key={n.id}
                ref={(el) => {
                  abasRef.current[i] = el;
                }}
                type="button"
                role="tab"
                id={`aba-${n.id}`}
                aria-selected={n.id === ativo}
                aria-controls="painel-por-dentro"
                tabIndex={n.id === ativo ? 0 : -1}
                onClick={() => escolher(n.id)}
                className={s.aba}
              >
                <span className={s.abaNome}>{n.nome}</span>
                <span className={s.abaRamo}>{n.ramo}</span>
              </button>
            ))}
          </div>
        </div>

        <div
          id="painel-por-dentro"
          role="tabpanel"
          aria-labelledby={`aba-${ativo}`}
          className={s.painel}
        >
          <ol className={s.camadas}>
            {ordemLista.map((k, posicao) => {
              const t = negocio.telas[k];
              return (
                <li key={`${ativo}-${k}`}>
                  <button
                    type="button"
                    className={s.camada}
                    aria-pressed={foco === k}
                    data-destaque={destaque === k || foco === k}
                    onMouseEnter={() => setDestaque(k)}
                    onMouseLeave={() => setDestaque(null)}
                    onFocus={() => setDestaque(k)}
                    onBlur={() => setDestaque(null)}
                    onClick={() => setFoco(foco === k ? null : k)}
                  >
                    <span className={s.numero} aria-hidden="true">
                      {posicao + 1}
                    </span>
                    <span>
                      <span className={s.camadaTitulo}>{t.titulo}</span>
                      <span className={s.camadaTexto}>{t.texto}</span>
                    </span>
                  </button>
                </li>
              );
            })}
            {ativo === "confeitaria" && (
              <li>
                <Link href="/demo/casa-de-bolos" className={s.testar}>
                  <span className={s.testarNome}>{negocio.nome}</span>
                  <span className={s.testarTexto}>Testar sistema →</span>
                </Link>
              </li>
            )}
          </ol>

          <div ref={palcoRef} className={s.palco}>
            <div
              key={ativo}
              className={s.pilha}
              data-fase={fase}
              data-plana={foco !== null}
              data-negocio={ativo}
            >
              {negocio.telas.map((t, k) => {
                const estado =
                  foco !== null
                    ? foco === k ? "foco" : "oculta"
                    : destaque === null ? "normal"
                    : destaque === k ? "destaque" : "apagada";
                return (
                  <div
                    key={t.arquivo}
                    className={s.tela}
                    style={{ "--k": k } as React.CSSProperties}
                    data-estado={estado}
                    onMouseEnter={() => foco === null && setDestaque(k)}
                    onMouseLeave={() => foco === null && setDestaque(null)}
                    onClick={() => setFoco(foco === k ? null : k)}
                  >
                    <Image
                      src={comBase(`/telas/${t.arquivo}.jpg`)}
                      alt={`Tela "${t.titulo}" do sistema, nas cores de ${negocio.nome}`}
                      fill
                      sizes="(max-width: 56rem) 92vw, 46rem"
                      className={s.imagem}
                    />
                    <span className={s.selo} aria-hidden="true">
                      {3 - k}
                    </span>
                  </div>
                );
              })}
            </div>
          </div>

          <p className={s.dica} aria-live="polite">
            {foco !== null
              ? `Mostrando "${negocio.telas[foco].titulo}". Escolha de novo para ver as três camadas.`
              : "Escolha uma camada para ver a tela inteira."}
          </p>
        </div>
      </div>
    </section>
  );
}
