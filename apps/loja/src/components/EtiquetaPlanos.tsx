"use client";

import { useEffect, useState, useSyncExternalStore, type FocusEvent } from "react";
import { planos } from "@/data/catalogo";
import s from "./EtiquetaPlanos.module.css";

const INTERVALO_MS = 4000;
const CONSULTA_MOVIMENTO = "(prefers-reduced-motion: reduce)";

function assinarMovimento(aviso: () => void) {
  const consulta = window.matchMedia(CONSULTA_MOVIMENTO);
  consulta.addEventListener("change", aviso);
  return () => consulta.removeEventListener("change", aviso);
}

/**
 * Etiqueta de gôndola do topo: mostra Essencial, Negócio e Completo em giro.
 * Para no mouse ou no foco, tem botão de pausa e não gira para quem reduziu as animações.
 */
export default function EtiquetaPlanos() {
  const [atual, setAtual] = useState(0);
  const [pausadoPelaPessoa, setPausadoPelaPessoa] = useState(false);
  const [emUso, setEmUso] = useState(false);
  const movimentoReduzido = useSyncExternalStore(
    assinarMovimento,
    () => window.matchMedia(CONSULTA_MOVIMENTO).matches,
    () => true,
  );

  const girando = !pausadoPelaPessoa && !emUso && !movimentoReduzido;

  useEffect(() => {
    if (!girando) return;
    const id = window.setInterval(() => setAtual((i) => (i + 1) % planos.length), INTERVALO_MS);
    return () => window.clearInterval(id);
  }, [girando]);

  function saiuDoFoco(e: FocusEvent<HTMLDivElement>) {
    if (!e.currentTarget.contains(e.relatedTarget)) setEmUso(false);
  }

  return (
    <div
      className={s.etiqueta}
      data-plano={planos[atual].id}
      role="group"
      aria-roledescription="carrossel"
      aria-label="Preços dos planos"
      onMouseEnter={() => setEmUso(true)}
      onMouseLeave={() => setEmUso(false)}
      onFocus={() => setEmUso(true)}
      onBlur={saiuDoFoco}
    >
      {/* Os três cartões ficam empilhados: a etiqueta não muda de altura na troca. */}
      <div className={s.palco} aria-live={girando ? "off" : "polite"}>
        {planos.map((p, i) => (
          <a
            key={p.id}
            href={`#plano-${p.id}`}
            className={s.cartao}
            data-ativo={i === atual}
            inert={i !== atual}
          >
            <span className={s.rotulo}>Plano {p.nome}</span>
            <span className={s.preco}>
              <span className={s.moeda}>R$</span>
              {p.mensal}
              <span className={s.periodo}>/mês</span>
            </span>
            <span className={s.paraQuem}>{p.paraQuem}</span>
            <span className={s.rodape}>Cancele quando quiser, sem multa</span>
          </a>
        ))}
      </div>

      <div className={s.controles}>
        {planos.map((p, i) => (
          <button
            key={p.id}
            type="button"
            className={s.ponto}
            aria-label={`Ver plano ${p.nome}`}
            aria-pressed={i === atual}
            onClick={() => {
              setAtual(i);
              setPausadoPelaPessoa(true);
            }}
          />
        ))}
        {!movimentoReduzido && (
          <button
            type="button"
            className={s.pausa}
            onClick={() => setPausadoPelaPessoa((p) => !p)}
          >
            {pausadoPelaPessoa ? "Girar" : "Pausar"}
          </button>
        )}
      </div>
    </div>
  );
}
