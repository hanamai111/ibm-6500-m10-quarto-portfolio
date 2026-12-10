# Han Mai | Digital Marketing & Analytics Portfolio

[Visit the portfolio](https://hanamai111.github.io/ibm-6500-m10-quarto-portfolio/)

This Quarto website continues the original IBM 6500 M10 portfolio. The original coursework pages remain available in the archive. The main navigation groups digital marketing cases, analytics work, the traffic report, the RevealJS briefing and the resume.

## Build and publish

Install Quarto and R. The post-render script adds canonical URLs and preserves the GitHub Pages marker. Run from the repository root:

```sh
Rscript analysis/ecommerce/reproduce.R
quarto render
quarto preview --no-browser
```

The base-R figure uses Quartz on macOS and the Cairo PNG device elsewhere. The repository retains the generated image so a standard Quarto render can also run independently of R. GitHub Pages serves the existing `main /docs` location. Commit the source and output together. Keep `docs/.nojekyll` and the Search Console verification resource in the build.

## Analytics resources

- `analysis/ecommerce/ordered-funnel.sql` is the executed BigQuery GoogleSQL. Run in the US location using the public GA4 ecommerce sample. Export only the aggregate data to `analysis/ecommerce/results.csv`.
- `analysis/ecommerce/validate-totals.sql` independently checks the four stage totals with reverse timestamp matching.
- `analysis/ecommerce/codebook.csv` covers the session key, stage logic, counts and denominators.
- `analysis/ecommerce/reproduce.R` validates the funnel and rebuilds its PNG. It requires no R packages.
- `ecommerce-slides.qmd` and `ecommerce-slides.scss` define the RevealJS deck.
- `analysis/traffic/event-dictionary.csv` and `analysis/traffic/summarize.R` document the portfolio traffic reporting workflow. Use a verified portfolio stream and authorized aggregate input.
- `resume.qmd` and `assets/han-mai-resume.pdf` are the HTML resume source and downloadable, text-selectable PDF.

The historical sample is independent of personal portfolio traffic and client analytics. Project pages identify their evidence and limits. The suggested CCIDM Quarto portfolio template and instructor workshop informed the site organization without replacing the repository's existing theme.
