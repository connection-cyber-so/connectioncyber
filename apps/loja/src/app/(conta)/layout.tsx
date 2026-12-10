import Link from "next/link";
import Logotipo from "@/components/Logotipo";
import { MARCA } from "@/lib/marca";
import s from "./conta.module.css";

export default function LayoutConta({ children }: LayoutProps<"/">) {
  return (
    <>
      <header className={s.topo}>
        <div className={`envelope ${s.topoInterno}`}>
          <Link href="/" className={s.marca} aria-label={`${MARCA}, voltar à loja`}>
            <Logotipo />
          </Link>
        </div>
      </header>
      <main className={`envelope ${s.pagina}`}>{children}</main>
    </>
  );
}
