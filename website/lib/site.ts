import type { Metadata } from "next";

/** The public address, without a slash at the end. Set NEXT_PUBLIC_SITE_URL when building for the web. */
export const siteURL = (process.env.NEXT_PUBLIC_SITE_URL ?? "http://localhost:3417").replace(/\/+$/, "");

export const version = "0.3.0";
export const github = "https://github.com/GreyNinja92/TeXquoin";
export const releases = `${github}/releases`;
/** The day the words on the site last changed; used in the sitemap and article data. */
export const updated = "2026-12-25";

export const pages = [
  { path: "/", label: "Home" },
  { path: "/mactex-alternative/", label: "TeXquoin and MacTeX" },
  { path: "/install-latex-on-mac/", label: "Install LaTeX on a Mac" },
  { path: "/faq/", label: "FAQ" },
];

export const apps = [
  {
    id: "texgalley", name: "TeXgalley", role: "LaTeX editor", summary: "Write LaTeX and see it typeset", repo: "https://github.com/GreyNinja92/TeXgalley",
    replaces: "TeXShop",
  },
  {
    id: "texibid", name: "TeXibid", role: "Reference manager", summary: "Keep your references in order", repo: "https://github.com/GreyNinja92/TeXibid",
    replaces: "BibDesk",
  },
  {
    id: "texsurd", name: "TeXsurd", role: "Equation editor", summary: "Typeset one equation for any app", repo: "https://github.com/GreyNinja92/TeXsurd",
    replaces: "LaTeXiT",
  },
];

export const sizes = [
  { id: "small", name: "Small", download: "330 MB", disk: "1 GB", gb: 1, line: "The essentials. Add packages as you need them.", has: ["LaTeX, XeLaTeX and LuaLaTeX", "Biber and latexmk", "A few journal classes"] },
  { id: "everyday", name: "Everyday", download: "780 MB", disk: "1.9 GB", gb: 1.9, line: "Papers, theses, slides and journal classes.", has: ["Everything in Small", "Recommended and extra LaTeX packages", "TikZ, Beamer, science and more fonts", "Publishers’ classes"] },
  { id: "everything", name: "Everything", download: "1.9 GB", disk: "5.4 GB", gb: 5.4, line: "Every package in TeX Live.", has: ["Every package in TeX Live", "ConTeXt", "Every language collection"] },
];

export function pageMetadata(path: string, title: string, description: string): Metadata {
  return {
    title: title.includes("TeXquoin") ? { absolute: title } : title,
    description,
    alternates: { canonical: path },
    openGraph: { type: path === "/" ? "website" : "article", url: path, siteName: "TeXquoin", title, description, images: [{ url: "/images/share.png", width: 1200, height: 630, alt: "TeXquoin: LaTeX for the Mac, set up in one go" }] },
    twitter: { card: "summary_large_image", title, description, images: ["/images/share.png"] },
  };
}

/** Structured data for a guide: what it is, and where it sits on the site. */
export function articleData(path: string, title: string, description: string) {
  const url = siteURL + path;
  return [
    { "@context": "https://schema.org", "@type": "TechArticle", headline: title, description, url, mainEntityOfPage: url, image: `${siteURL}/images/share.png`, datePublished: updated, dateModified: updated, inLanguage: "en", author: { "@type": "Organization", name: "TeXquoin", url: siteURL + "/" } },
    { "@context": "https://schema.org", "@type": "BreadcrumbList", itemListElement: [{ "@type": "ListItem", position: 1, name: "TeXquoin", item: siteURL + "/" }, { "@type": "ListItem", position: 2, name: title, item: url }] },
  ];
}
