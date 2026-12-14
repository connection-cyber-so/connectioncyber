import type { Metadata } from "next";
import { Suspense } from "react";
import s from "../conta.module.css";
import { LinkComProximo } from "../link-com-proximo";
import { FormCadastro } from "./form-cadastro";

export const metadata: Metadata = { title: "Criar conta" };

export default function Cadastro() {
  return (
    <>
      <h1 className={s.titulo}>Criar conta</h1>
      <p className={s.apoio}>
        A conta guarda sua assinatura e seus produtos. Depois de criar, confirme o e-mail.
      </p>
      <Suspense fallback={<p className={s.carregando}>Carregando</p>}>
        <FormCadastro />
        <div className={s.rodape}>
          <p>
            Já tem conta?{" "}
            <LinkComProximo href="/entrar" className={s.link}>
              Entrar
            </LinkComProximo>
          </p>
        </div>
      </Suspense>
    </>
  );
}
