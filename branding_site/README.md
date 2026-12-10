# SodaPulse branding website

Open `index.html` in a browser, or serve this folder with any static web server. The site runs with plain HTML, CSS, and JavaScript. All images are included in `assets/`.

| File | Edit here |
| --- | --- |
| `index.html` | Home page, imagery, and product overview |
| `products.html` | Product details, pour preview, and splash screen |
| `contact.html` | Inquiry fields and recipient email |
| `styles.css` | Neon palette, typography, and responsive layouts |
| `site.js` | Water mode preview and contact email draft |

The homepage includes the Products, Customer Stories, Technical Specs, Company, and Contact sections. Keep the equivalent standalone page in sync when changing one of these sections. The standalone URLs remain available for existing links.

The contact page uses the placeholder `contact@sodapulse.example`. The form enables email drafts when its `mailto:` address is changed to a real inbox. See the [project instructions](../PROJECT_INSTRUCTIONS.md) for launch and maintenance steps.

For a local preview with Python, open a terminal in this folder and run `python -m http.server 8000`. Open `http://localhost:8000`.

## Cloudflare Workers

Run these commands from the repository root, where `wrangler.jsonc` is located. Wrangler serves the files in `branding_site/` directly.

```powershell
npx wrangler deploy --dry-run
npx wrangler login
npx wrangler deploy
```

Open the `workers.dev` URL from the deployment output and check Home, Products, Contact, and the product preview controls. Set a monitored inbox in `contact.html` before sharing the site for customer inquiries.

[Cloudflare Workers Static Assets](https://developers.cloudflare.com/workers/static-assets/)

### Automatic Cloudflare deployments

Pushes to `main` that change the branding site, Wrangler configuration, or deployment workflow run **Deploy SodaPulse to Cloudflare**. The workflow authenticates using GitHub Actions secrets.

1. In Cloudflare, create an API token using the **Edit Cloudflare Workers** template. Scope it to the account that hosts `sodapulse-branding`.
2. In GitHub, go to **Settings -> Secrets and variables -> Actions**. Add repository secrets named `CLOUDFLARE_API_TOKEN` and `CLOUDFLARE_ACCOUNT_ID`.
3. In GitHub, open **Actions -> Deploy SodaPulse to Cloudflare -> Run workflow**, select `main`, and check the deployment URL in the Wrangler step.

## GitHub Pages

1. Push `branding_site/` and `.github/workflows/branding-pages.yml` to the GitHub repository's `main` branch.
2. In the repository, open **Settings → Pages** and select **GitHub Actions** as the source under **Build and deployment**.
3. In **Actions → Deploy SodaPulse branding**, run the workflow on `main` for the initial deployment. Open the URL shown by the completed deployment.

Pushes to `main` that change the site or its workflow redeploy it. GitHub Pages publishes `branding_site/` at the site root, so use the deployment URL directly. Relative links support the standard project URL at `https://OWNER.github.io/REPOSITORY/`. The site and its contact email will be visible to whoever can access the published Pages site.
