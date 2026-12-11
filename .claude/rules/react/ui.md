---
paths:
  - "frontend/src/**/*.tsx"
  - "frontend/src/**/*.css"
  - "frontend/index.html"
  - "frontend/public/**"
---

# UI rules: accessibility, responsiveness, visual consistency, SEO

Paths are relative to `frontend/`. Checklists, the internal vs public
distinction and when to use the design/SEO add-ons:
`.claude/docs/ui-guidelines.md`.

## Know which kind of screen you are building

- **Internal UI** (authenticated dashboards, back-office, admin): optimize
  for task speed, density, keyboard use and clear states. No SEO work; such
  screens are not indexed.
- **Public pages** (marketing, landing, documentation, public content):
  the same accessibility rules plus metadata, performance budgets and,
  where the task asks, SEO.
- If the task doesn't make it clear which one it is, ask.

## Accessibility (WCAG 2.2 AA, both kinds)

- Semantic HTML first: `button` for actions, `a href` for navigation,
  headings in order, lists, tables with headers, `main`/`nav`/`header`
  landmarks. ARIA only to fill gaps native elements can't.
- Everything works with the keyboard, in a logical order, with a visible
  focus indicator (keep the existing `:focus-visible` styles). Dialogs trap
  and restore focus; `Esc` closes them.
- Every control and icon-only button has an accessible name; images have
  `alt` (empty for decorative ones); form fields have labels and their
  errors are announced (`aria-describedby`, `aria-invalid`).
- Text contrast at least 4.5:1 (3:1 for large text and UI boundaries) in
  both light and dark schemes. Color is never the only signal.
- Async updates that matter (saved, failed, results loaded) are announced
  with a live region or by moving focus. Respect `prefers-reduced-motion`.

## Responsiveness

- Mobile-first CSS with layout primitives (flexbox, grid) and relative units;
  no fixed widths that overflow at 320 px.
- Check 320, 768 and 1280 px widths at least; at 200% zoom nothing is cut or
  overlaps. Tables that can't fit scroll inside their container.
- Touch targets at least 24×24 CSS px (44×44 preferred for primary actions).

## Visual consistency

- Use the design tokens in `src/index.css` (`--text`, `--bg`, `--accent`,
  `--border`, `--sans`, `--mono`, ...) instead of new hard-coded colors,
  fonts or spacing; add a token when a value is reused. Every new color
  needs a dark-scheme value.
- Reuse existing components and patterns for the same job (buttons, forms,
  tables, empty states) instead of restyling locally.
- Extending or fixing a screen keeps the current visual system. A visual
  redesign, a new identity, new fonts or a CSS framework need approval.

## Public pages and SEO (only when applicable)

- `index.html` keeps `lang`, `charset`, `viewport` and a meaningful
  `<title>`; public routes add a unique title and `meta description`, and
  Open Graph tags when they are meant to be shared.
- Indexing decisions (`robots` meta, `robots.txt`, sitemap, canonical URLs)
  and content strategy need approval. Internal screens never get them.
- A client-rendered SPA is a weak fit for SEO-critical content; if a task
  depends on search ranking, say so instead of adding workarounds
  (pre-rendering or SSR are architecture decisions).
