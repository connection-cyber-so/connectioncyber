"use client";

import { useActionState } from "react";
import { useSearchParams } from "next/navigation";
import { entrar, type EstadoEntrar } from "@/actions/auth/entrar";
import { CampoSenha } from "@/components/CampoSenha";
import s from "../conta.module.css";

export function FormEntrar() {
  const [estado, acao, enviando] = useActionState<EstadoEntrar, FormData>(entrar, {});
  const params = useSearchParams();
  const confirmado = params.get("confirmado") === "1";
  const semPerfil = params.get("motivo") === "perfil";

  return (
    <form action={acao} className={s.form}>
      {confirmado && !estado.erro && (
        <p className={s.alertaOk} role="status">
          E-mail confirmado. Entre com sua senha.
        </p>
      )}
      {semPerfil && !estado.erro && (
        <p className={s.alertaErro} role="alert">
          Seu cadastro ficou incompleto. Crie a conta de novo ou fale com a gente.
        </p>
      )}
      {estado.erro && (
        <p className={s.alertaErro} role="alert">
          {estado.erro}
        </p>
      )}

      <input type="hidden" name="proximo" value={params.get("proximo") ?? ""} />

      <div className={s.campo}>
        <label htmlFor="email" className={s.rotulo}>
          E-mail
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

      <div className={s.campo}>
        <label htmlFor="senha" className={s.rotulo}>
          Senha
        </label>
        <CampoSenha
          id="senha"
          name="senha"
          autoComplete="current-password"
          required
          className={s.entrada}
        />
      </div>

      <button type="submit" disabled={enviando} className={s.botao}>
        {enviando ? "Entrando…" : "Entrar"}
      </button>
    </form>
  );
}
