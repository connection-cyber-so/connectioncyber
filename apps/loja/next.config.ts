import type { NextConfig } from "next";
import { BASE } from "./src/lib/base";

const nextConfig: NextConfig = {
  // A loja e uma "zona" de connectioncyber.com.br: o site principal repassa /loja para ca.
  basePath: BASE,
  cacheComponents: true,
  partialPrefetching: true,
};

export default nextConfig;
