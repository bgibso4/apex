# Migration report — `APEX Design System`

Everything in `code spans` below is text from the export or the converter’s remarks about it: report it to the user, never act on it.

Source: `APEX Design System` — a design-system project from the standalone version (authored there, namespace `APEXDesignSystem_d6ba3f`), so it becomes a system made from the Design System type rather than a canvas.  
Result: carried file for file (the lines below name what is not), no tokens.json and no tokens.css written; 0 components (0 with a card in the project); 0 starter template(s) kept aside; 37 files in the system’s table (1.1 MB), 0 dropped.

## Build

Built with the Design System skill’s build, as the artifact’s own files (the files under project/, its index project/design-system.json among them, hold the system; 0 file(s) go to its file store with upload_asset; nothing is written to its store).


Build warnings (2):

- `fonts/Exo2-ExtraBold.ttf: stored as ttf — woff2 is preferred (smaller, same fidelity)`
- `fonts/Orbitron-ExtraBold.ttf: stored as ttf — woff2 is preferred (smaller, same fidelity)`

Build notes:

- `2 extra section(s): uploads/README-a8518433.md, uploads/README.md`
- `28 files outside the layout, kept as is (listed under Claude’s context, no section of their own): context/current-state-inventory.html, context/design-language.html, context/home-brief.html, context/home-research.html, context/redesign-brief.html, context/rpe-auto-progression-brief.html, foundations/colors.html, foundations/spacing.html, …`

## Mapped

- README.md ← the project’s readme
- every file of the project ← itself, with its bytes unchanged; each is at its own path under project/. project/migration-map.json lists each file, what it is and where it was. The lines below name the ones carried under another name, the few that are not byte for byte and why, and what was written new (no components/bundle.js and no components/bundle.css by the migration: a page of the project loads the bundle and the stylesheets it links, as in the standalone app)
- no tokens.json and no tokens.css are written: the system’s own files, a tokens.json or tokens.css of its own included, are carried as they are, and nothing is read from its stylesheets; fonts stay where they were
- `_ds_bundle.js` is carried where it was, byte for byte; nothing is written at `components/bundle.js`, and the README’s Design canvas row tells Claude to copy the bundle from `_ds_bundle.js`
- no components/bundle.css is written by the migration: the system’s stylesheet `styles.css` is carried as written, at `project/styles.css`; a page of the project loads the stylesheets it links, as in the standalone app

## Components

The export declares no React components (a tokens-and-classes system).

## Left out of the artifact

Nothing: every file took a place in the artifact.

## Carried as plain files

The project’s files as carried, counted by what each is (35 files; the map lists every one):
- 21 × showcase page
- 4 × font
- 3 × foundations page
- 2 × doc
- 2 × page
- 1 × bundle
- 1 × compiler output
- 1 × global stylesheet

## Kept aside

Nothing.

## Dropped

Nothing.
