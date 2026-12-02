# APEX Dev's icon (2026-12-01)

**Asked:** how APEX Dev, the Debug build that installs beside APEX (`AGENTS.md`, "Two apps"), is told apart on the home screen. The brief: a small, tasteful "DEV" marking, within the design system's colours.

**Shown:** `page.html`: three markings on APEX's icon (the old app's, `apex-rn/assets/icon.png`), each beside the plain icon, large and at the home screen's size, and the pick on the simulator's home screen.

- A · "DEV" in `accent`, under the mark.
- B · a pill in `accent` under the mark, "DEV" in `on-accent`. Built first, as the default. It reads at the home screen's size; A's word does not.
- C · a band in `accent` across the icon's foot; it takes a fifth of the icon. **Ben's pick, built.**

**Decided by:** the worker that built APEX Dev (`devapp`), as a default: B. Then **Ben, 2026-12-01: "For the icon use option C please."** C is built in B's place (`App/Assets.xcassets/AppIconDev.appiconset`); its mark is drawn at 82% and raised into the room over the band, which on the real icon would otherwise meet the mark's feet. Recorded in `design/README.md`, "The app icon".

**Also his:** APEX's own icon. The native app had none until now; it takes the old app's as it is.
