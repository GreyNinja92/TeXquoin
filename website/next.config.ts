import type { NextConfig } from "next";

if (process.env.NODE_ENV === "production" && !process.env.NEXT_PUBLIC_SITE_URL)
  console.warn("\n  NEXT_PUBLIC_SITE_URL is not set: canonical links, the sitemap and share images will point to localhost.\n");

// A static site in out/, which any host can serve.
const config: NextConfig = { output: "export", trailingSlash: true, images: { unoptimized: true }, reactStrictMode: true };
export default config;
