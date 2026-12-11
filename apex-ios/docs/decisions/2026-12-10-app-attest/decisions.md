# No secret in the app: App Attest for the Worker (2026-12-10)

**Asked:** the native app sends the Worker a shared `X-API-Key` copied into the built app from the Mac's Keychain (`scripts/whoop-worker-key.sh`); anything in a binary can be pulled out, and TestFlight builds are coming. The native app uses the Worker only to swap WHOOP's code or refresh token for tokens.

**Ben, 2026-12-10:** "A sounds proper": Apple's App Attest. The Worker takes the native app's requests only with a valid App Attest assertion; no secret in the app.

**Shown:** `page.html`, the plan. The claude.ai link goes here once the lead has put it on the picks page.

- **Flow:** once per install a Secure Enclave key, attested by Apple against a Worker challenge; the Worker checks the chain to Apple's App Attestation Root CA, the nonce, the key id, the app (`W6S6K84XVM.com.cadre.apex` or `.dev`), the environment from the `aaguid` (APEX Dev development, APEX production, by the `appattest-environment` entitlement), the credential id, counter 0. Then each request carries an assertion (DER signature, converted for WebCrypto) over a single-use five-minute challenge followed by the raw body bytes; the counter must rise. The open challenge route is capped at 100 outstanding.
- **Worker:** `POST /v2/attest/challenge`, `POST /v2/attest/key`, `POST /v2/auth/whoop/{token,refresh}` (the same `oauthRoutes`, behind a new assertion guard); `/v1/*` and its key untouched. Tables `attested_keys` and `attest_challenges` in migration `0001_app_attest.sql`. App Attest code in one file, `src/lib/app-attest.ts`.
- **Production:** migration applied with `wrangler d1 migrations apply --remote`, deployed by hand with Ben's OK (`wrangler versions upload`, then `wrangler versions deploy`), rolled back with `wrangler rollback`; the old app sees no change. At the switch (a later job): `/v1`, the sync routes and `APP_API_KEY` retired.
- **App:** `DeviceAttester` protocol in `Whoop`, DeviceCheck imported only in `SystemDeviceAttester.swift`; the key id in the Keychain beside WHOOP's sign-in; its own Keychain item, which Disconnect leaves; a new key and one retry on `unknown-key` or `DCError.invalidKey` (a restore, or a reinstall); `serverUnavailable` retried later with the same key. The key script, its build phase and `workerKey` removed. Simulator: unsupported, WHOOP unavailable; Mac tests use a stub.
- **Libraries (Ben's pick):** A, recommended: `@peculiar/x509` + `cbor-x` (WebCrypto-based; `cborg` if cbor-x's run-time code is refused on Workers); B: an all-in-one package such as `node-app-attest` (Node crypto, small); C: hand-written (not recommended).
- **Testing:** Worker tests from phone-made fixtures with a fixed clock; staging by `wrangler versions upload` (a public preview address on production's database and secret, no traffic) before `wrangler versions deploy`. Production environment proven only by the first APEX install with it.

**Chosen:** App Attest (Ben, 2026-12-10). **The plan:** pending Ben's OK of the production change and the library pick.

**Designed and deferred:** a separate staging Worker (`[env.staging]`): would need its own database and a copy of WHOOP's secret.
