const { securityHeaders } = require('../../config/security-headers');

/** @type {import('next').NextConfig} */
const nextConfig = {
  reactStrictMode: true,
  poweredByHeader: false,
  // i18n nativo do Next.js removido de propósito: a troca de idioma do site
  // usa LanguageContext (estado React, sem prefixo de URL) — ter os dois ao
  // mesmo tempo duplicava páginas (/pt-BR/*, /en-US/*) que nada linkava e
  // era o principal suspeito por trás de um NOT_FOUND na raiz "/" na Vercel.
  images: {
    remotePatterns: [
      { protocol: 'https', hostname: '**.supabase.co' },
    ],
  },
  // A loja (apps/loja, basePath /loja) e outra "zona" de connectioncyber.com.br:
  // o site so repassa /loja para ela. Os cabecalhos de seguranca da loja sao os dela,
  // por isso /loja fica fora da CSP do site (a CSP do site bloquearia o Mercado Pago).
  async headers() {
    return [{ source: '/:path((?!loja(?:/|$)).*)', headers: securityHeaders }];
  },
  async rewrites() {
    const loja = (process.env.LOJA_URL || '').trim().replace(/\/+$/, '');
    if (!loja) return [];
    return [
      { source: '/loja', destination: `${loja}/loja` },
      { source: '/loja/:path+', destination: `${loja}/loja/:path+` },
    ];
  },
};

module.exports = nextConfig;
