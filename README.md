# harrisq.github.io

Source for [harrisq.github.io](https://harrisq.github.io/), the personal site of Harris Quach, built with [Quarto](https://quarto.org) and published to GitHub Pages by the workflow in `.github/workflows/` on every push to `main`.

## Posting

**Short news item** (paper, talk, award, new role): add a block to the top of `news.yml`.

```yaml
- date: 2026-12-16
  headline: New paper
  text: on something interesting
  venue: Journal Name          # optional, shown in italics
  link: https://doi.org/...    # optional, URL or site path
  label: Read the paper        # optional link text
```

It appears on the home page (latest 6) and on the Updates page (all). This can be done entirely in GitHub's web editor.

**Longer post**: add a `.qmd` file to `updates/posts/` with `title`, `date`, `author`, `description` and `categories` in its header. Add `draft: true` to keep it off the site while writing.

## Layout

| Path | What it is |
|---|---|
| `index.qmd` | Home page |
| `news.yml`, `_templates/news.ejs` | News feed data and its one-line listing template |
| `updates/` | News archive and posts |
| `research/`, `software/`, `extended_posts/`, `talks/` | Section pages |
| `_website.yml`, `_format.yml`, `_variables.scss`, `styles.css` | Site navigation, format and styling |

## Preview locally

```bash
quarto preview
```
