import Link from "next/link";
import Vitrine from "@/components/Vitrine";
import Planos from "@/components/Planos";
import Duvidas from "@/components/Duvidas";
import PorDentro from "@/components/PorDentro";
import EtiquetaPlanos from "@/components/EtiquetaPlanos";
import Logotipo from "@/components/Logotipo";
import { brl, categorias, planos, produtos } from "@/data/catalogo";
import { EMPRESA } from "@/lib/empresa";
import { MARCA } from "@/lib/marca";
import s from "./page.module.css";

export default function Home() {
  const menorPreco = Math.min(...planos.map((p) => p.mensal));

  return (
    <>
      <header className={s.topo}>
        <div className={`envelope ${s.topoInterno}`}>
          <a href="#" className={s.marca} aria-label={`${MARCA}, início`}>
            <Logotipo />
          </a>
          <nav aria-label="Seções">
            <ul className={s.menu}>
              <li>
                <a href="#por-dentro">Por dentro</a>
              </li>
              <li>
                <a href="#catalogo">Catálogo</a>
              </li>
              <li>
                <a href="#planos">Planos</a>
              </li>
              <li>
                <a href="#duvidas">Dúvidas</a>
              </li>
            </ul>
          </nav>
          <Link href="/entrar" className={s.topoEntrar}>
            Entrar
          </Link>
          <a href="#planos" className={s.topoAcao}>
            Assinar
          </a>
        </div>
      </header>

      <main>
        <section className={`envelope ${s.hero}`} aria-labelledby="titulo-hero">
          <div className={s.heroTexto}>
            <h1 id="titulo-hero" className={s.titulo}>
              Os sistemas, apps e cursos do seu negócio, numa assinatura só.
            </h1>
            <p className={s.apoio}>
              Assine um plano e use tudo o que ele inclui, enquanto quiser. Cancele quando quiser,
              sem multa.
            </p>
            <ul className={s.indice} aria-label="Corredores do catálogo">
              {categorias.map((c) => {
                const qtd = produtos.filter((p) => p.categoria === c.id).length;
                return (
                  <li key={c.id}>
                    <a href={`#corredor-${c.id}`}>
                      <span>{c.nome}</span>
                      <span className={s.indiceQtd}>{qtd}</span>
                    </a>
                  </li>
                );
              })}
            </ul>
          </div>

          <EtiquetaPlanos />
        </section>

        <PorDentro />
        <Vitrine />
        <Planos />
        <Duvidas />
      </main>

      <footer className={s.rodape}>
        <div className="envelope">
          <div className={s.rodapeGrade}>
            <div className={s.rodapeMarca}>
              <p className={s.marcaRodape}>
                <Logotipo />
              </p>
              <p className={s.rodapeFrase}>
                Sistemas, apps e cursos para pequenos negócios. Planos a partir de{" "}
                {brl.format(menorPreco)} por mês.
              </p>
            </div>

            <nav aria-labelledby="rodape-catalogo">
              <p id="rodape-catalogo" className={s.rodapeTitulo}>
                Catálogo
              </p>
              <ul className={s.rodapeLinks}>
                {categorias.map((c) => (
                  <li key={c.id}>
                    <a href={`#corredor-${c.id}`}>{c.nome}</a>
                  </li>
                ))}
              </ul>
            </nav>

            <nav aria-labelledby="rodape-assinatura">
              <p id="rodape-assinatura" className={s.rodapeTitulo}>
                Assinatura
              </p>
              <ul className={s.rodapeLinks}>
                {planos.map((p) => (
                  <li key={p.id}>
                    <a href={`#plano-${p.id}`}>Plano {p.nome}</a>
                  </li>
                ))}
                <li>
                  <a href="#duvidas">Dúvidas</a>
                </li>
              </ul>
            </nav>

            <nav aria-labelledby="rodape-legal">
              <p id="rodape-legal" className={s.rodapeTitulo}>
                Regras e contato
              </p>
              <ul className={s.rodapeLinks}>
                <li>
                  <Link href="/termos">Termos de Uso</Link>
                </li>
                <li>
                  <Link href="/privacidade">Política de Privacidade</Link>
                </li>
                <li>
                  <a href={`mailto:${EMPRESA.email}`}>{EMPRESA.email}</a>
                </li>
              </ul>
            </nav>
          </div>

          <div className={s.rodapeBase}>
            <p>
              © {MARCA} - Assessoria e Treinamento Tecnológico - CNPJ {EMPRESA.cnpj}.
            </p>
          </div>
        </div>
      </footer>
    </>
  );
}
