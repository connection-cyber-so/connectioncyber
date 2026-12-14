import type { Metadata } from "next";
import Link from "next/link";
import { Suspense } from "react";
import s from "../conta.module.css";
import { LinkComProximo } from "../link-com-proximo";
import { FormEntrar } from "./form-entrar";

export const metadata: Metadata = { title: "Entrar" };

export default function Entrar() {
  return (
    <>
      <h1 className={s.titulo}>Entrar</h1>
      <p className={s.apoio}>Use o e-mail e a senha do seu cadastro.</p>
      <Suspense fallback={<p className={s.carregando}>Carregando</p>}>
        <FormEntrar />
        <div className={s.rodape}>
          <Link href="/esqueci-a-senha">Esqueci a senha</Link>
          <p>
            Ainda não tem conta?{" "}
            <LinkComProximo href="/cadastro" className={s.link}>
              Criar conta
            </LinkComProximo>
          </p>
        </div>
      </Suspense>
    </>
  );
}
