"use client";

import Link from "next/link";
import { useActionState } from "react";
import { useSearchParams } from "next/navigation";
import { cadastrar, type CampoCadastro, type EstadoCadastro } from "@/actions/auth/cadastrar";
import { CampoSenha } from "@/components/CampoSenha";
import s from "../conta.module.css";

export function FormCadastro() {
  const [estado, acao, enviando] = useActionState<EstadoCadastro, FormData>(cadastrar, {});
  const proximo = useSearchParams().get("proximo") ?? "";

  if (estado.ok) {
    return (
      <div className={`${s.alertaOk} ${s.form}`} role="status">
        <p>
          <strong>Conta criada. Falta confirmar o e-mail.</strong>
        </p>
        <p>
          Enviamos um link para <strong>{estado.email}</strong>. Abra a mensagem e clique no link.
          Se não chegar em 5 minutos, olhe a caixa de spam.
        </p>
      </div>
    );
  }

  const erro = (campo: CampoCadastro) => estado.campos?.[campo];

  return (
    <form action={acao} className={s.form} noValidate>
      <input type="hidden" name="proximo" value={proximo} />
      {estado.erro && (
        <p className={s.alertaErro} role="alert">
          {estado.erro}
        </p>
      )}

      <div className={s.campo}>
        <label htmlFor="nome" className={s.rotulo}>
          Nome completo
        </label>
        <input
          id="nome"
          name="nome"
          autoComplete="name"
          required
          defaultValue={estado.valores?.nome}
          className={s.entrada}
          aria-invalid={!!erro("nome")}
          aria-describedby={erro("nome") ? "erro-nome" : undefined}
        />
        {erro("nome") && (
          <p id="erro-nome" className={s.erroCampo}>
            {erro("nome")}
          </p>
        )}
      </div>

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
          defaultValue={estado.valores?.email}
          className={s.entrada}
          aria-invalid={!!erro("email")}
          aria-describedby={erro("email") ? "erro-email" : undefined}
        />
        {erro("email") && (
          <p id="erro-email" className={s.erroCampo}>
            {erro("email")}
          </p>
        )}
      </div>

      <div className={s.campo}>
        <label htmlFor="senha" className={s.rotulo}>
          Senha
        </label>
        <CampoSenha
          id="senha"
          name="senha"
          autoComplete="new-password"
          minLength={8}
          required
          className={s.entrada}
          aria-invalid={!!erro("senha")}
          aria-describedby="ajuda-senha"
        />
        <p id="ajuda-senha" className={erro("senha") ? s.erroCampo : s.ajuda}>
          {erro("senha") ?? "Pelo menos 8 caracteres."}
        </p>
      </div>

      <button type="submit" disabled={enviando} className={s.botao}>
        {enviando ? "Criando conta…" : "Criar conta"}
      </button>
      <p className={s.ajuda}>
        Ao criar a conta, você concorda com os{" "}
        <Link href="/termos" target="_blank" className={s.link}>
          Termos de Uso
        </Link>{" "}
        e a{" "}
        <Link href="/privacidade" target="_blank" className={s.link}>
          Política de Privacidade
        </Link>
        .
      </p>
    </form>
  );
}
