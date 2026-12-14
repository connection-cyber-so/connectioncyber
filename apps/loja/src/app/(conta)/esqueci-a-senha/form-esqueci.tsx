"use client";

import { useActionState } from "react";
import { useSearchParams } from "next/navigation";
import { pedirNovaSenha, type EstadoPedido } from "@/actions/auth/pedir-nova-senha";
import s from "../conta.module.css";

export function FormEsqueci() {
  const [estado, acao, enviando] = useActionState<EstadoPedido, FormData>(pedirNovaSenha, {});
  const expirado = useSearchParams().get("expirado") === "1";

  if (estado.ok) {
    return (
      <div className={`${s.alertaOk} ${s.form}`} role="status">
        <p>
          <strong>Pedido recebido.</strong>
        </p>
        <p>
          Se existir uma conta com <strong>{estado.email}</strong>, enviamos um link para criar uma
          senha nova. O link vale por 1 hora. Abra no mesmo navegador em que fez o pedido.
        </p>
      </div>
    );
  }

  return (
    <form action={acao} className={s.form}>
      {expirado && !estado.erro && (
        <p className={s.alertaErro} role="alert">
          O link venceu ou foi aberto em outro navegador. Peça um novo abaixo.
        </p>
      )}
      {estado.erro && (
        <p className={s.alertaErro} role="alert">
          {estado.erro}
        </p>
      )}

      <div className={s.campo}>
        <label htmlFor="email" className={s.rotulo}>
          E-mail do cadastro
        </label>
        <input
          id="email"
          name="email"
          type="email"
          autoComplete="email"
          required
          defaultValue={estado.email}
          className={s.entrada}
        />
      </div>

      <button type="submit" disabled={enviando} className={s.botao}>
        {enviando ? "Enviando…" : "Enviar link"}
      </button>
    </form>
  );
}
