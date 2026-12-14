"use client";

import { useActionState } from "react";
import { cancelarAssinatura, type EstadoCancelar } from "@/actions/assinatura/cancelar";
import { MOTIVOS_CANCELAMENTO } from "@/lib/assinatura/regras";
import s from "./compras.module.css";
import c from "../conta.module.css";

// Cancelar fica atras de um <details>: dois cliques e um motivo, sem janela de confirmacao.
export function FormCancelar({ id, acessoAte }: { id: string; acessoAte: string | null }) {
  const [estado, acao, enviando] = useActionState<EstadoCancelar, FormData>(cancelarAssinatura, {});

  return (
    <details className={s.cancelar}>
      <summary>Cancelar assinatura</summary>
      <form action={acao} className={s.cancelarForm}>
        {estado.erro && (
          <p className={c.alertaErro} role="alert">
            {estado.erro}
          </p>
        )}
        <input type="hidden" name="id" value={id} />
        <fieldset className={s.motivos}>
          <legend className={c.rotulo}>Por que você quer cancelar?</legend>
          {MOTIVOS_CANCELAMENTO.map((m) => (
            <label key={m.id} className={s.opcao}>
              <input type="radio" name="motivo" value={m.id} required /> {m.texto}
            </label>
          ))}
        </fieldset>
        <label className={c.campo}>
          <span className={c.rotulo}>Quer contar mais? (opcional)</span>
          <textarea name="detalhe" maxLength={300} rows={2} className={c.entrada} />
        </label>
        <p className={c.ajuda}>
          {acessoAte
            ? `Nada mais será cobrado. Você continua com acesso até ${acessoAte}.`
            : "Nada mais será cobrado."}
        </p>
        <button type="submit" disabled={enviando} className={s.botaoPerigo}>
          {enviando ? "Cancelando…" : "Confirmar cancelamento"}
        </button>
      </form>
    </details>
  );
}
