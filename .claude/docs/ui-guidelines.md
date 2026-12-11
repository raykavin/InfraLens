# UI guidelines

Reference for `.claude/rules/react/ui.md`. Read the section you need.

## Internal UI vs public pages

| | Internal UI (dashboards, back-office, admin) | Public pages (landing, marketing, docs, public content) |
| --- | --- | --- |
| Audience | Signed-in users doing repeated tasks | Anonymous visitors, search engines, link previews |
| Optimize for | Task speed, density, scanning, keyboard use, predictable layout | First impression, clarity of the message, load time |
| Navigation | Persistent (sidebar/top bar), deep links to records | Few entry points, clear calls to action |
| Data | Tables, filters, bulk actions, pagination via `POST /search` | Mostly static or cached content |
| States | Loading, empty, error, permission denied, stale data | Loading only where content is fetched |
| Accessibility | WCAG 2.2 AA | WCAG 2.2 AA |
| Performance | Fast interactions; first load less critical | Core Web Vitals: LCP ≤ 2.5 s, INP ≤ 200 ms, CLS ≤ 0.1 |
| SEO | None: authenticated, not indexed | Titles, descriptions, Open Graph, structured data when asked |
| Visual style | The product's existing system, consistent across screens | Brand-led, still built from the same tokens |

A project can have both (a public site plus an authenticated app). Keep
them in separate route groups or entry points so SEO and marketing changes
never leak into the app, and vice versa.

## Accessibility checklist

- [ ] Page has one `h1`; headings don't skip levels; landmarks
      (`header`, `nav`, `main`, `footer`) are present.
- [ ] Every interactive element is reachable and usable with Tab,
      Shift+Tab, Enter/Space and Esc; focus is visible and never trapped
      outside dialogs.
- [ ] Buttons and links have names (visible text or `aria-label` for icon
      buttons); links describe their target ("View invoice 123", not
      "click here").
- [ ] Inputs have labels; required fields are marked in text, not only by
      color; errors are tied to fields with `aria-describedby` and announced.
- [ ] Images: meaningful `alt`, or `alt=""` when decorative.
- [ ] Contrast meets AA in light and dark schemes.
- [ ] Loading, success and failure of async actions are announced
      (`role="status"` / `role="alert"`) or move focus.
- [ ] Motion respects `prefers-reduced-motion`; nothing flashes more than
      three times per second.
- [ ] Data tables use `<th scope>`; sortable columns expose
      `aria-sort`.

Check with the keyboard and the browser's accessibility tree (agent-browser
`snapshot` shows it). Automated scanners (axe) are a dev-dependency
decision.

## Responsive checklist

- [ ] Works at 320, 768 and 1280 px and at 200% zoom.
- [ ] No horizontal page scroll; wide tables scroll inside their container.
- [ ] Layout with flexbox/grid and `min()`/`clamp()`; no fixed pixel widths
      for containers.
- [ ] Touch targets ≥ 24×24 px (44×44 for primary actions).
- [ ] Text wraps; long words and IDs don't overflow (`overflow-wrap:
      anywhere` where needed).

## Visual consistency

- Tokens in `src/index.css` are the source for color, typography and
  surfaces, with light and dark values. New values become tokens when
  reused.
- One spacing scale, one border-radius scale, one type scale; pick from what
  exists before adding a step.
- Same job, same component: one button style per intent (primary,
  secondary, danger), one way to show errors, one empty-state pattern.
- Extending a screen follows the existing look. Redesigns, new fonts, icon
  sets or a CSS framework are decisions that need approval.

## Public pages: metadata and SEO

Only when the page is public and meant to be found or shared:

- Unique `<title>` (about 50–60 characters) and `meta name="description"`
  per page; `lang` on `<html>`.
- Open Graph (`og:title`, `og:description`, `og:image`, `og:url`) for pages
  that are shared.
- Semantic structure and real links (`<a href>`), so crawlers and
  assistive technology read the same content.
- `public/manifest.json` and the favicon reflect the product name once it
  is known (the template ships placeholders).
- Indexing (`robots`, `robots.txt`, sitemap, canonical URLs), structured
  data and content strategy are decisions for the product owner: propose,
  don't apply.
- This app renders on the client. Content that must rank needs
  pre-rendering or server rendering, which is an architecture decision.

## When to use the design and SEO add-ons

The add-ons are installed per developer (`init.sh`); none of them is
required. Use them when the task calls for them:

| Situation | Add-on | Notes |
| --- | --- | --- |
| Review a screen against interface best practices | `web-design-guidelines` | Reads the files you name and reports `file:line` findings; bundled rules, no network |
| Design a new screen or carry out an approved redesign | `ui-design` or `anti-ui-slop` | Both start from the product's existing UI and tokens; `anti-ui-slop` adds a design contract and a finish gate. Not for routine feature work |
| Implement a supplied mockup or screenshot 1:1 | `image-to-ui` | Renders and compares; pair with agent-browser for screenshots |
| Find real-world UI references for a specific design question | `ui-radar` | Queries uizze.com; send product-agnostic queries only |
| Produce a poster, illustration or other static visual asset | `canvas-design` | Outputs PNG/PDF files; it does not build app UI |
| Audit technical or on-page SEO of public pages | `seo-audit` | Public pages only |
| Improve how public content is cited by AI assistants | `ai-seo` | Public pages only; content changes need approval |
| Check the result in a real browser | `agent-browser` | Screenshots, accessibility snapshot, interactions |

Whatever an add-on suggests, `AGENTS.md`, the rules in `.claude/rules/`
and the existing design system win. Installing an add-on never authorizes a
redesign, indexing change or content strategy on its own.
