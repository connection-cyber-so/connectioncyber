import type { Metadata } from "next";
import { Suspense } from "react";
import { exigirLogin } from "@/lib/auth/sessao";
import s from "../conta.module.css";
import { FormNovaSenha } from "./form-nova-senha";

export const metadata: Metadata = { title: "Senha nova" };

export default function NovaSenha() {
  return (
    <>
      <h1 className={s.titulo}>Senha nova</h1>
      <Suspense fallback={<p className={s.carregando}>Carregando</p>}>
        <Conteudo />
      </Suspense>
    </>
  );
}

async function Conteudo() {
  // O link do e-mail abre uma sessao. Sem ela, o proxy ja mandou para /entrar.
  const perfil = await exigirLogin("/nova-senha");
  return (
    <>
      <p className={s.apoio}>
        Conta <strong>{perfil.email}</strong>. Escolha a senha que vai usar para entrar.
      </p>
      <FormNovaSenha />
    </>
  );
}
