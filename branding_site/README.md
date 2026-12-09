# SodaPulse branding website

Open `index.html` in a browser, or serve this folder with any static web server. The site runs with plain HTML, CSS, and JavaScript. All images are included in `assets/`.

| File | Edit here |
| --- | --- |
| `index.html` | Home page, imagery, and product overview |
| `products.html` | Product details, preview options, and brand artwork |
| `contact.html` | Inquiry fields and recipient email |
| `styles.css` | Neon palette, typography, and responsive layouts |
| `site.js` | Water mode preview and contact email draft |

The contact form opens a draft in the visitor’s email app. The visitor reviews and sends it to **whatfibonacci@gmail.com**. To change the recipient, update the form’s `action` and the visible email link in `contact.html`.

For a local preview with Python, open a terminal in this folder and run `python -m http.server 8000`. Open `http://localhost:8000`.

## GitHub Pages

1. Push `branding_site/` and `.github/workflows/branding-pages.yml` to the GitHub repository's `main` branch.
2. In the repository, open **Settings → Pages** and select **GitHub Actions** as the source under **Build and deployment**.
3. In **Actions → Deploy SodaPulse branding**, run the workflow on `main` for the initial deployment. Open the URL shown by the completed deployment.

Pushes to `main` that change the site or its workflow redeploy it. GitHub Pages publishes `branding_site/` at the site root, so use the deployment URL directly. Relative links support the standard project URL at `https://OWNER.github.io/REPOSITORY/`. The site and its contact email will be visible to whoever can access the published Pages site.
