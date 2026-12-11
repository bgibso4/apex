# The WHOOP key: four options, D recommended (2026-12-10)

**Asked:** the native app sends the Worker a shared `X-API-Key` copied into the built app from the Mac's Keychain (`scripts/whoop-worker-key.sh`), and in CI from the `WHOOP_WORKER_KEY` secret; anything in a binary can be pulled out, and TestFlight builds are coming. The native app uses the Worker only to swap WHOOP's code or refresh token for tokens (`workers/health-api/src/routes/oauth.ts`).

**Ben, 2026-12-10:** "A sounds proper": Apple's App Attest. The plan was written (this folder was `2026-12-10-app-attest`).

**Then:** the lead explained App Attest in pictures and set out a simpler option D beside it. **Ben, 2026-12-10, later:** "those should be the same doc". The lead, from Ben: the page covers all the options, B and C too, in one comparison at the top, D recommended; full plans for D and App Attest only.

**Shown:** `page.html`, one page. The claude.ai link goes here once the lead has put it on the picks page.

- **The comparison** (what it is, what Ben does or notices, what it costs, what it protects against, what it leaves open):
  - **D, recommended: your WHOOP login is the pass.** New `POST /v2/auth/whoop/{token,refresh}`, the same `oauthRoutes` behind a new `publicWhoopGuard` instead of the key; `/v1` untouched. Leaves open: a stranger's own WHOOP login through Ben's WHOOP registration (their data, never his).
  - **A, App Attest.** The 10 December plan, kept whole below D. Closes D's gap; costs libraries, tables, a migration, four jobs, WHOOP on the simulator.
  - **B, Sign in with Apple.** The Worker checks Apple's identity token and that the Apple ID is Ben's, then hands out its own session. Closes D's gap too; adds a sign-in step, locks WHOOP in APEX to Ben alone. A paragraph only.
  - **C, keep the key and rotate it.** Costs least, protects least: the key is still in every build until the next change; rotating needs a second key on the Worker so the old app does not break. A paragraph only.
- **D's plan:** the guard refuses a `redirect_uri` other than `apex://oauth/callback` on `/token` (400) and applies a request limit, 10 a minute per caller address (`CF-Connecting-IP`), 429 without asking WHOOP. The limit behind one Worker-owned file, `src/lib/request-limit.ts`. **Pick for Ben:** 1, Cloudflare's rate limiting binding (`[[ratelimits]]`, recommended; new to this Worker; per Cloudflare location, so a brake on one caller, not an exact count) or 2, a counter table in D1 (a write per request, a migration). Deployed by hand (`wrangler versions upload`, checks on the preview address, `wrangler versions deploy`), rolled back with `wrangler rollback`; the app's change waits on a live Worker. App: `/v2`, `workerKey`, its guard and header gone (`.unavailable` kept: a screen change of its own), the key script, its bats test and build phase, TestFlight's `WHOOP_WORKER_KEY_PATH` (with `archive.bats`), the workflow's key steps and the `WHOOP_WORKER_KEY` secret removed. Tests: vitest with WHOOP stubbed and a stand-in limit; the app's Mac tests (no header, `/v2`, 429 is "try later").
- **App Attest's plan:** as written on 2026-12-10 (its summary: `apex-ios/docs/decisions/2026-12-10-app-attest/decisions.md` at commit ea07de23); its library pick stays, for that option only, renumbered 1/2/3 (A/B/C on 10 December) so it never reads as an option letter.

**Chosen:** App Attest (Ben, 2026-12-10), reopened. **Waiting on Ben:** D, A, B or C; with D, the request limit's pick; with any, his OK of the production change, and whether the shared key is changed once the native app stops sending it (it still opens `/v1`, including reading his synced records, and every build made so far carries it) or the risk is kept until the switch.

**Designed and deferred:** a separate staging Worker (`[env.staging]`): would need its own database and a copy of WHOOP's secret. B and C have no full plan unless picked.
