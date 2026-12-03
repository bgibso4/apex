# Gateways, how the check holds them

Moved word for word from `apex-ios/AGENTS.md` on 2026-12-02. AGENTS.md is the core every session reads first; read this file when its table "Before you touch X, read Y" sends you here.

From the hard rule "Everything outside the app is reached through a gateway" in the core.

  - The check denies by default: `scripts/gateways.txt` lists every module the app's Swift imports, and `make lint` (`scripts/check-gateways.py`) fails on an import of anything it does not list. A module is `free` (the Swift and Apple basics any module may use, our own modules, and SwiftUI and UIKit, which `no_ui_imports_in_mac_modules` holds to `Screens`), or held to the places on its line (a gateway; the test frameworks in tests; `Store` itself, which only the app, the fixtures and the tests import), or listed with `-`: known to be coming, and not importable until its place is named. A framework that reaches outside the app is never `free`. A re-export (`@_exported import`) fails anywhere.
  - What the check cannot see, and review must: a dependency's type handed on through its gateway's own public or `package` API (a gateway's tests reach its internals with `@testable import`); anything a `free` module holds, so a system reached through Foundation (a server through `URLSession`, `UserDefaults`, iCloud's key-value store) has no import to hold; an import written to hide (behind a block comment, in backticks); a folder that is a symbolic link; the tools under `scripts/`, which are not the app; a module wrongly listed as `free`.
