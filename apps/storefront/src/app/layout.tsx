import type { Metadata } from "next";
import "./globals.css";
import { Header } from "@/components/Header";
import { Footer, FloatingSocial } from "@/components/Footer";
import { WhatsChat } from "@/components/WhatsChat";
import { CartProvider } from "@/components/carrinho/CartProvider";
import { OrcamentoProvider } from "@/components/orcamento/OrcamentoProvider";
import { getBrandingCssVars } from "@/lib/branding";
import { getCurrentTenantId } from "@/lib/tenant";
import { getMarca } from "@/lib/marca";
import { MarcaProvider } from "@/components/marca/MarcaProvider";
import { VLibrasWidget } from "@/components/acessibilidade/VLibrasWidget";
import { SCRIPT_PREFS_A11Y } from "@/lib/acessibilidade";

export const dynamic = "force-dynamic";

// Título e descrição da loja do endereço (M56-G2). As páginas dão só o
// próprio título; o nome da loja entra pelo template.
export async function generateMetadata(): Promise<Metadata> {
  const marca = await getMarca();
  return {
    title: { default: marca.nome, template: `%s — ${marca.nome}` },
    description: marca.slogan || `Loja online ${marca.nome}.`,
  };
}

export default async function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  const brandingCss = await getBrandingCssVars();
  // Empresa do endereço para o cliente do navegador (lib/supabase/client.ts).
  const tenantId = getCurrentTenantId();
  const marca = await getMarca();

  return (
    // suppressHydrationWarning: o script abaixo poe as classes de
    // acessibilidade no <html> antes do React (padrao comum 20/11/2026)
    <html lang="pt-BR" data-tenant={tenantId} suppressHydrationWarning>
      <head>
        <script dangerouslySetInnerHTML={{ __html: SCRIPT_PREFS_A11Y }} />
        {brandingCss ? <style dangerouslySetInnerHTML={{ __html: brandingCss }} /> : null}
      </head>
      <body>
        <MarcaProvider marca={marca}>
        <CartProvider>
          <OrcamentoProvider>
          <Header />
          <FloatingSocial />
          <WhatsChat />
          {children}
          <Footer />
        </OrcamentoProvider>
        </CartProvider>
        </MarcaProvider>
        <VLibrasWidget />
      </body>
    </html>
  );
}
