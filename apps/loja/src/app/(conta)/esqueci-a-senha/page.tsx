import type { Metadata } from "next";
import Link from "next/link";
import { Suspense } from "react";
import s from "../conta.module.css";
import { FormEsqueci } from "./form-esqueci";

export const metadata: Metadata = { title: "Esqueci a senha" };

export default function EsqueciASenha() {
  return (
    <>
      <h1 className={s.titulo}>Esqueci a senha</h1>
      <p className={s.apoio}>Informe o e-mail do cadastro. Enviamos um link para criar uma senha nova.</p>
      <Suspense fallback={<p className={s.carregando}>Carregando</p>}>
        <FormEsqueci />
      </Suspense>
      <div className={s.rodape}>
        <Link href="/entrar">Voltar para entrar</Link>
      </div>
    </>
  );
}
