import Link from "next/link";
import { Article, JsonLd } from "@/components/parts";
import { faq } from "@/lib/faq";
import { github, pageMetadata } from "@/lib/site";

const title = "Questions about TeXsuite";
export const metadata = pageMetadata("/faq/", "FAQ: installing and using TeXsuite", "Answers about TeXsuite: supported Macs, disk space, keeping MacTeX, adding LaTeX packages, Ghostscript, security and how to remove it.");

const id = (group: string) => group.toLowerCase().replace(/ /g, "-");
const data = { "@context": "https://schema.org", "@type": "FAQPage", mainEntity: faq.flatMap((g) => g.items).map((i) => ({ "@type": "Question", name: i.q, acceptedAnswer: { "@type": "Answer", text: i.a } })) };

export default function Page() {
  return (
    <>
      <JsonLd data={data} />
      <Article title={title} lead="What it installs, what it changes on your Mac, and how it gets along with the TeX you already have." contents={faq.map((g) => [id(g.group), g.group])}>
        {faq.map((g) => (
          <section key={g.group}>
            <h2 id={id(g.group)}>{g.group}</h2>
            {g.items.map((i) => <div key={i.q} style={{ marginTop: 22 }}><h3>{i.q}</h3><p className="soft" style={{ marginTop: 6 }}>{i.a}</p></div>)}
          </section>
        ))}
        <p className="note">Something missing? <a href={`${github}/issues`}>Ask on GitHub</a>, or read the <Link href="/install-latex-on-mac/">guide to installing LaTeX on a Mac</Link>.</p>
      </Article>
    </>
  );
}
