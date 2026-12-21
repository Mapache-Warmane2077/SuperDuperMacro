SUPER DUPER MACRO 2.0.0 RC6 — EL MAPACHE WARMANE
WoW Wrath of the Lich King 3.3.5a / build 12340 / Interface 30300
Original author: hypehuman. WotLK updates by El Mapache Warmane.

INSTALLATION
Close WoW. Back up WTF and Interface/AddOns/SuperDuperMacro. Replace only
Interface/AddOns/SuperDuperMacro with the contents of this package. Retain the
folder name and your existing SavedVariables. No account or character data is
required. DevTools is optional, separate and NOT required by the public addon.
This candidate still needs testing in the target game client.

RC6 CHANGES
- Show totals separately from the longest line, with its number and remaining
  or excess bytes. A wrapped line still counts as one line. A 4794-byte macro
  with a maximum line of 744 bytes has 279 bytes left on that line.
- Disable Save on a macro line over 1023 bytes and keep the editable draft.
  Checking a Lua syntax error also disables Save until the next edit.
- Resize the filter labels, header and counter for different skins and fonts.
  Improve contrast on the selected row. Verify rendering with your own UI.
- Complete all public dictionaries and localize the diagnostic report labels.
  Keep the existing cooldown renderer, interpreter and saved data format.
- sdm Readme.txt preserves historical credits and the 1.8.3 changelog.

USING SDM
- GetLocale selects one of nine dictionaries with 164 entries each. Supported
  codes are enUS, esES, deDE, frFR, ruRU, koKR, zhCN, zhTW and ptBR (where
  available). enGB uses enUS and esMX uses esES. English is the fallback.
  Macro and script contents, slash commands and diagnostic identifiers stay
  unchanged. The client supplies Lua compiler errors. Optional DevTools uses
  English test messages. TOC notes are localized.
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
- For Custom Lua, choose New > Script. Choose a global or character scope.
  Save a script you trust, then invoke it by its exact case-sensitive name
  with /sdm run ScriptName or sdm_RunScript("ScriptName") in Lua. SDM uses
  the client's RunScript. Checking or saving does not execute the code.
  Scripts have no SDM macro-line byte limit. All WoW API and protected action
  restrictions still apply. There is no debugger or autocomplete.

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
79 public-only offline checks passed on each of Lua 5.1 and 5.3. The simulator
cannot verify rendering, native execution, persistence, coexistence with other
addons, protected actions or the visual GCD in build 12340. Native speakers
should review wording and check fit. DevTools 0.1.2 is available separately.
