SUPER DUPER MACRO 1.9.0 RC4 — EL MAPACHE WARMANE
WoW Wrath of the Lich King 3.3.5a / build 12340 / Interface 30300
Original author: hypehuman. WotLK updates by El Mapache Warmane.

INSTALLATION
Close WoW. Back up WTF and Interface/AddOns/SuperDuperMacro. Replace only
Interface/AddOns/SuperDuperMacro with the contents of this package. Retain the
folder name and your existing SavedVariables. No account or character data is
required. DevTools is optional, separate and NOT required by the public addon.
This is a candidate release, not a game-client-tested stable release.

RC4 CHANGES
- Preserves RC3 macro compiler, queue, icon handling, discard, counters and
  native slot design. The only interpreter addition is an optional observational
  callback for DevTools; no automatic spell casts, input generation or bypasses.
- Locales/Init.lua, one file per language, and Core.lua separate strings from
  Lua logic and XML labels. Locale is selected by GetLocale. enGB -> enUS,
  esMX -> esES. enUS/esES contain the 130 dictionary keys; deDE, frFR, ruRU,
  koKR, zhCN, zhTW, ptBR contain 58 common interface keys. Missing strings fall
  back to enUS. ptBR is optional for compatible/custom clients. No translation
  of player macro contents or slash command names. Notes localized in TOC.
  Technical report fields remain English for consistent parsing. Native client
  compiler errors, addon-supplied text, and transport reasons may remain English.
  Language-specific visual fit still needs real client verification.
- Tools button /sdm tools: Check, Preview, Report, capture toggle, clear errors.
  /sdm preview opens a separate read-only colored preview with line numbers,
  commands/directives/conditions, Lua keywords/strings/numbers/comments and
  colored error/warning line numbers. The editable text remains raw and clean.
  Preview capped at 600 lines, 80 KB overall, 8192 bytes per rendered line;
  large drafts themselves are not truncated. Lexical highlighter, not a full
  Lua parser or a spell/rotation validator. Only the first hard error is marked;
  simple bracket warnings are advisory, including recognized localized commands.
- /sdm check or Save rejects oversize lines, NULs, Lua syntax errors and binary
  Lua chunks; syntax compilation does not execute scripts. Received entries use
  the same validator. Other addons' unknown slash commands are not rejected.
  Syntax check requires loadstring on the client; if absent it reports that
  limitation. Valid macros may exceed 1023 bytes total across multiple lines.
- Automatic local error journal: groups up to 20 errors by version, associated
  SDM source file/line/category and frequency. Records recent technical frames
  (allowlisted SDM paths only), timestamps, latest failed validation, own
  protected-action events where supported. Does not save raw error text, raw
  stack traces, character/realm, personal macro names or contents in the journal.
  Existing error handler is chained; no replacement of BugSack UI, no automatic
  upload. A later addon may replace the handler; status indicates that condition.
  Capture starts at PLAYER_LOGIN and cannot guarantee detection of load-time
  errors, custom script errors without identifiable SDM frames, or all taint.
  A chat notification is throttled. Disable or clear via Tools. Validation
  failures are recorded separately even when automatic runtime capture is off.
  /sdm report shows the local journal and a selectable technical report.
  IMPORTANT: the public SavedVariables file SuperDuperMacro.lua ALSO contains
  your normal SDM macros and character scopes. DO NOT share the whole file with
  others. Copy the report window (Ctrl+A, Ctrl+C) instead, or extract only
  sdm_diagnostics yourself. SavedVariables flush on /reload/logout/normal exit.
- Custom Lua: New > Script, save, then /sdm run ScriptName (case-sensitive).
  Only run trusted scripts; normal WoW API restrictions apply.

COMMANDS
/sdm             Open/close editor
/sdm tools       Tools menu
/sdm preview     Read-only syntax preview of selected draft
/sdm check       Validate selected draft without saving
/sdm report      Copy technical report
/sdm errors      Open tools/error controls
/sdm test        Basic self-test
/sdm run NAME    Run saved Custom Lua by exact name

VALIDATION / LIMITATIONS
Offline harness: 59 passed (Lua 5.3, simulated subset of WoW API), including
DevTools runner (48 pass, 1 skip in mock; 49 outcomes including cleanup),
error-handler chaining, persistence data privacy and observational combat probe.
Syntax: 19 addon Lua source files plus 89 XML script handlers, XML parse and
TOC paths verified. Not real 3.3.5a execution. Actual rendering, GCD/castsequence,
combat restrictions, error hooks with other addons, locale fit and real native
macro APIs require client testing. No assertion of taint-free behavior.
Remaining work: complete translations for additional locales; full editable
syntax color overlay, editor resizing, search, import/export and history not
part of RC4. They should follow successful in-game regression tests.
