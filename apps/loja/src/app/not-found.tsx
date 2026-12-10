import type { Metadata } from "next";
import Link from "next/link";
import Logotipo from "@/components/Logotipo";
import { MARCA } from "@/lib/marca";
import s from "./(conta)/conta.module.css";

// D17: pagina 404 da loja, em portugues. Vale para endereco inexistente e para o
// notFound() das paginas (ex.: /admin para conta que nao e admin).
export const metadata: Metadata = { title: "Página não encontrada" };

export default function NaoEncontrada() {
  return (
    <>
      <header className={s.topo}>
        <div className={`envelope ${s.topoInterno}`}>
          <Link href="/" className={s.marca} aria-label={`${MARCA}, voltar à loja`}>
            <Logotipo />
          </Link>
        </div>
      </header>
      <main className={`envelope ${s.pagina}`}>
        <h1 className={s.titulo}>Página não encontrada</h1>
        <p className={s.apoio}>
          O endereço pode estar errado ou a página não existe mais. Confira o link ou volte para a
          loja.
        </p>
        <div className={s.rodape}>
          <Link href="/">Ver os planos da loja</Link>
          <Link href="/minhas-compras">Minhas compras</Link>
        </div>
      </main>
    </>
  );
}
