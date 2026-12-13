# ava-website — avadigitalagency.com

WordPress site for Ava Digital Agency (web design, SEO, Naperville/Chicago).

## Read first — every time
`docs/AVA_SITE_PLAYBOOK.md` is the single source of truth: templates, the LiteSpeed
object-cache write freeze, the theme-chrome overlay, what's built, SEO strategy,
the QA gate, and the publishing cheat sheet. **Do not touch the site before reading it.**

Then: `docs/BLOG_POST_CHECKLIST.md` for posts, `docs/PAGE_CREATION_GUIDE.md` for pages,
`docs/AI_USECASE_PUBLISH_RUNBOOK.md` for the use-case pipeline.

## Standards
`~/.claude/CLAUDE.md` (seven-part standard) and `~/.claude/TASTE.md` (voice + pre-ship
checklist) both apply. Content here is public and human-facing — TASTE.md is not optional.

## Hard rules
- `h1, h2, h3 { color: white; }` — dark headings on dark backgrounds is the #1 recurring bug
- Every post: hero badge, white H1, emoji H2/H3s, FAQ (3–5 Qs), CTA box `id="cta"`, full footer
- Meta description under 160 chars; template `elementor_canvas`; add the card to `/blog/`
- **This repo is public. No secrets, ever.** A WordPress app password was committed here in
  plaintext and had to be revoked. Credentials come from `.env` or GCP Secret Manager.

## Skills
28 design/animation skills in `.claude/skills/` — check there before hand-rolling UI work.

## Done means
The playbook's QA gate (§7) passed, the page fetched and confirmed live at its real URL,
and the blog index updated. Not "published" until verified.
