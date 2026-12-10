# Quarto runs this after rendering the site from the project root.
site_url <- "https://hanamai111.github.io/ibm-6500-m10-quarto-portfolio/"
sitemap <- file.path("docs", "sitemap.xml")
if (!file.exists(sitemap)) stop("Expected Quarto to generate the public sitemap.")
routes <- list.files("docs", "\\.html$", recursive = TRUE)
routes <- routes[!grepl("^site_libs/|^google[[:xdigit:]]+\\.html$", routes)]

for (route in routes) {
  file <- file.path("docs", route)
  html <- readLines(file, warn = FALSE, encoding = "UTF-8")
  canonical_route <- if (route == "index.html") "" else route
  url <- paste0(site_url, canonical_route)
  tags <- c(paste0('<link rel="canonical" href="', url, '">'),
            paste0('<meta property="og:url" content="', url, '">'))
  prior <- grepl('^<link rel="canonical"|^<meta property="og:url"', html)
  html <- html[!prior]
  if (!any(grepl('<meta name="description"', html, fixed = TRUE))) {
    og_description <- grep('<meta property="og:description"', html, value = TRUE, fixed = TRUE)
    if (length(og_description) == 1L) {
      tags <- c(tags, sub('property="og:description"', 'name="description"', og_description, fixed = TRUE))
    }
  }
  head_end <- match("</head>", trimws(html))
  if (is.na(head_end)) stop("Expected an HTML head in ", file)
  writeLines(append(html, tags, after = head_end - 1L), file, useBytes = TRUE)
}
xml <- readLines(sitemap, warn = FALSE)
writeLines(sub(paste0(site_url, "index.html</loc>"), paste0(site_url, "</loc>"),
               xml, fixed = TRUE), sitemap)
if (!file.exists("docs/.nojekyll")) file.create("docs/.nojekyll")
