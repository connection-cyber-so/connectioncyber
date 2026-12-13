import type { NextConfig } from "next";
import { BASE } from "./src/lib/base";

const nextConfig: NextConfig = {
  // A loja e uma "zona" de connectioncyber.com.br: o site principal repassa /loja para ca.
  basePath: BASE,
  cacheComponents: true,
  partialPrefetching: true,
  experimental: {
    // O site (www) repassa /loja para loja.connectioncyber.com.br. Sem isto o Next
    // recusa os Server Actions: origin (www) diferente de x-forwarded-host (loja).
    serverActions: {
      allowedOrigins: ["www.connectioncyber.com.br", "connectioncyber.com.br"],
    },
  },
};

export default nextConfig;
