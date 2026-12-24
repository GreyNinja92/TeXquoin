import type { MetadataRoute } from "next";
import { pages, siteURL, updated } from "@/lib/site";

export const dynamic = "force-static";
export default function sitemap(): MetadataRoute.Sitemap {
  return pages.map((p) => ({ url: siteURL + p.path, lastModified: updated }));
}
