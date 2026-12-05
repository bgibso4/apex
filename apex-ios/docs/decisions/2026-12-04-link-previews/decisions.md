# Link previews in Resources: how they are fetched (2026-12-04)

**Asked:** pick 2 on the lead's picks page of 2026-12-04, held privately by the lead; options in words, no pictures. Ben had asked for previews on the picks page of 2026-12-03 ("We need to do this link preview thing. This is actually a nice feature": `2026-12-03-picks-page`, pick 10). What a preview looks like was already decided (APEX README, "Link rows" and "Link previews", owner 2026-11-21); only how it is fetched was open, and that is a technology choice, so it was his.

## What the page said (pick 2, as Ben saw it)

- **A · Apple's own link previews.** The phone itself asks the site for its title and picture, once, when you add the link, and keeps them on the phone. It is the same thing Messages uses. No server, nothing new to run. A site that refuses (Instagram sometimes does without a login) falls back to how the row looks today. *Recommended.*
- **B · Through your Cloudflare Worker.** The Worker fetches the page and hands back the title and picture. More control over awkward sites, but it is new code in production, it needs your sign-off each time it changes, and a link then needs the Worker to be up.
- **C · Our own fetch on the phone.** The app downloads the page and reads its title and picture tags itself. No server, but we would be writing and looking after what Apple already ships in A.
- Something else (say what in the note).

## Ben's words (verbatim, from the page's "Copy my answers")

> 2 Link previews: A, Apple's own link previews  [note: We will evaluate what it looks like with apples maybe we have to be but I would like to try a first]

## Decided

**A, as a trial.** Apple's LinkPresentation, on the phone, behind a gateway of our own (`LinkPreviews` in Core; LinkPresentation imported in one folder), so B can replace it without the rest of the app changing if he judges A's results poor on the phone.

## Deferred

- **B, the Worker:** kept open, behind the same gateway.
- **C, our own fetch:** not built.
- **Video length** on a row (README "Link rows": "thumbnail with a play mark and length"): none of the options gives it without a per-site key; left off the row (NEEDS BEN in the build's PR).

## As built (the link previews PR, 2026-12-04)

The demo's Resources, scrolled to its end, is `img/resources-demo.png` (the reference of the state `exercise.resources`). Its rows' lengths (11:42, 1:28) are not drawn. Defaults taken, listed for Ben (NEEDS BEN):

1. No video length on a row.
2. A picture is a file beside the database, not in it: a restore shows the link tile.
3. Edit link with a new address fetches again; its title follows the new page until he types one there.
4. No backfill: a link kept before previews keeps today's row.
5. Instagram often gives only its name and logo: the row then keeps the link tile.
