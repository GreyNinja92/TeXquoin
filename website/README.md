# TeXsuite website

A static Next.js site: home, MacTeX comparison, install guide and FAQ.

Live at https://texsuite.amplify.app.

```bash
npm install
npm run dev        # http://localhost:3417
npm run check      # types
NEXT_PUBLIC_SITE_URL=https://texsuite.amplify.app npm run build   # writes out/
```

It's hosted on AWS Amplify, set up in `amplify.jsonc`. A push to GitHub doesn't deploy it. From this
folder:

```bash
aws amplifygen3 deploy                 # a preview address
aws amplifygen3 deploy -e production   # the live site
```

Canonical links, the sitemap, structured data and share images all use `NEXT_PUBLIC_SITE_URL`, which
is set in Amplify for both. If the address changes, change it there and deploy again.

- `lib/site.ts` has the version, links, sizes and the date the words last changed.
- `lib/faq.ts` has the questions, used by the page and its structured data.
- `scripts/images.mjs` remakes the pictures from the apps' own screenshots.

To help Google find the site, add it to [Google Search Console](https://search.google.com/search-console)
and submit `sitemap.xml`. Recheck the MacTeX facts each spring, when a new version comes out.
