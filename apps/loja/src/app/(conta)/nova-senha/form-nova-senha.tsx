"use client";

import { useActionState } from "react";
import { trocarSenha, type EstadoTroca } from "@/actions/auth/trocar-senha";
import { CampoSenha } from "@/components/CampoSenha";
import s from "../conta.module.css";

export function FormNovaSenha() {
  const [estado, acao, enviando] = useActionState<EstadoTroca, FormData>(trocarSenha, {});

  return (
    <form action={acao} className={s.form} noValidate>
      {estado.erro && (
        <p className={s.alertaErro} role="alert">
          {estado.erro}
        </p>
      )}

      <div className={s.campo}>
        <label htmlFor="senha" className={s.rotulo}>
          Senha nova
        </label>
        <CampoSenha
          id="senha"
          name="senha"
          autoComplete="new-password"
          minLength={8}
          required
          className={s.entrada}
          aria-invalid={!!estado.campo}
          aria-describedby="ajuda-senha"
        />
        <p id="ajuda-senha" className={s.ajuda}>
          Pelo menos 8 caracteres.
        </p>
      </div>

      <div className={s.campo}>
        <label htmlFor="repetir" className={s.rotulo}>
          Repita a senha nova
        </label>
        <CampoSenha
          id="repetir"
          name="repetir"
          autoComplete="new-password"
          required
          className={s.entrada}
          aria-invalid={!!estado.campo}
          aria-describedby={estado.campo ? "erro-senha" : undefined}
        />
        {estado.campo && (
          <p id="erro-senha" className={s.erroCampo}>
            {estado.campo}
          </p>
        )}
      </div>

      <button type="submit" disabled={enviando} className={s.botao}>
        {enviando ? "Salvando…" : "Salvar senha nova"}
      </button>
    </form>
  );
}
