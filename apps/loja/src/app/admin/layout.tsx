import type { Metadata } from "next";
import Link from "next/link";
import Logotipo from "@/components/Logotipo";
import { MARCA } from "@/lib/marca";
import c from "../(conta)/conta.module.css";
import s from "./admin.module.css";

export const metadata: Metadata = {
  title: "Painel do admin",
  robots: { index: false, follow: false },
};

export default function LayoutAdmin({ children }: LayoutProps<"/admin">) {
  return (
    <>
      <header className={c.topo}>
        <div className={`envelope ${c.topoInterno} ${s.topo}`}>
          <Link href="/" className={c.marca} aria-label={`${MARCA}, voltar à loja`}>
            <Logotipo />
          </Link>
          <Link href="/minhas-compras" className={s.linkTopo}>
            Minha conta
          </Link>
        </div>
      </header>
      <main className={`envelope ${s.pagina}`}>{children}</main>
    </>
  );
}
