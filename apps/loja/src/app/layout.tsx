import type { Metadata } from "next";
import { Archivo, IBM_Plex_Mono } from "next/font/google";
import { MARCA } from "@/lib/marca";
import "./globals.css";

// Archivo variavel com eixo de largura: condensado para titulos e precos.
const archivo = Archivo({
  variable: "--font-archivo",
  subsets: ["latin"],
  axes: ["wdth"],
});

// Usada apenas no texto dos cupons de plano.
const plexMono = IBM_Plex_Mono({
  variable: "--font-cupom",
  subsets: ["latin"],
  weight: ["400", "600"],
});

export const metadata: Metadata = {
  title: {
    default: `${MARCA} | Sistemas, apps e cursos para o seu negócio`,
    template: `%s | ${MARCA}`,
  },
  description:
    "Assine e use sistemas, apps, cursos e materiais para pequenos negócios. Cancele quando quiser, sem multa.",
};

export default function RootLayout({ children }: LayoutProps<"/">) {
  return (
    // suppressHydrationWarning: extensoes do navegador (ex.: BRy Web, assinador de
    // certificado digital) injetam atributos no <html> antes do React carregar.
    // Vale so para os atributos desta tag, nao para os filhos.
    <html
      lang="pt-BR"
      className={`${archivo.variable} ${plexMono.variable}`}
      suppressHydrationWarning
    >
      <body>{children}</body>
    </html>
  );
}
