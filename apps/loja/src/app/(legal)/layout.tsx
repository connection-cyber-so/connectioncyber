import Link from "next/link";
import Logotipo from "@/components/Logotipo";
import { MARCA } from "@/lib/marca";
import conta from "../(conta)/conta.module.css";
import s from "./legal.module.css";

// Termos de Uso e Politica de Privacidade (passo 11, decisao L10). Paginas abertas.
export default function LayoutLegal({ children }: LayoutProps<"/">) {
  return (
    <>
      <header className={conta.topo}>
        <div className={`envelope ${conta.topoInterno}`}>
          <Link href="/" className={conta.marca} aria-label={`${MARCA}, voltar à loja`}>
            <Logotipo />
          </Link>
        </div>
      </header>
      <main className={`envelope ${s.pagina}`}>
        <article className={s.texto}>{children}</article>
        <nav className={s.rodape} aria-label="Documentos">
          <Link href="/termos">Termos de Uso</Link>
          <Link href="/privacidade">Política de Privacidade</Link>
          <Link href="/">Voltar à loja</Link>
        </nav>
      </main>
    </>
  );
}
