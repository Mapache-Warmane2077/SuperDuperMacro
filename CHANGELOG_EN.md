# Super Duper Macro · Changelog

[Español](CHANGELOG.md) · **English** · [Addon guide](README_EN.md) · [Download 2.0.0](https://github.com/Mapache-Warmane2077/SuperDuperMacro/releases/download/v2.0.0/SuperDuperMacro_2.0.0.zip)

## 2.0.0 · December 22, 2026

**Wrath of the Lich King 3.3.5a** · Build 12340 · Interface 30300

Upgrading from 1.9? You can keep your macros and folders. Version 2.0 uses the same saved data format. Back up `WTF` before upgrading, then replace your `SuperDuperMacro` folder with the one in the ZIP.

### Compare builds

This is the first stable release in this repository. RC4, RC5 and RC6 were test builds. We reconstructed the addon history from the original files and verified all four milestones against their ZIPs. Each change links to its code.

| Comparison | Commits | Files | Lines added | Lines removed |
| --- | ---: | ---: | ---: | ---: |
| [1.9.0 RC4 → 2.0.0](https://github.com/Mapache-Warmane2077/SuperDuperMacro/compare/a82e5f2e65b99edac96759635e92dd14c003c99f...aad55fda5a0a434d035a16fb85c482a8b54eab80) | 16 | 17 | +1193 | −193 |
| [1.9.0 RC4 → 1.9.0 RC5](https://github.com/Mapache-Warmane2077/SuperDuperMacro/compare/a82e5f2e65b99edac96759635e92dd14c003c99f...4de1bdfd407643cadcebf4145e4d35e592dbdff0) | 9 | 15 | +376 | −103 |
| [1.9.0 RC5 → 2.0.0 RC6](https://github.com/Mapache-Warmane2077/SuperDuperMacro/compare/4de1bdfd407643cadcebf4145e4d35e592dbdff0...26ebd08ebcac6346f50cc6099b8f831f6dcbb21e) | 6 | 16 | +850 | −122 |
| [2.0.0 RC6 → 2.0.0](https://github.com/Mapache-Warmane2077/SuperDuperMacro/compare/26ebd08ebcac6346f50cc6099b8f831f6dcbb21e...aad55fda5a0a434d035a16fb85c482a8b54eab80) | 1 | 4 | +11 | −12 |

Each row compares two endpoints. Lines can change more than once, so the individual counts do not add up to the overall totals.

### 2.0.0 · Stable release

- **Package the stable 2.0.0 release.** Removed RC6 from self-tests, addon information and reports. The manifest identifies the stable release and the bundled instructions were updated. All 19 addon files match the published ZIP. [`aad55fd`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/aad55fda5a0a434d035a16fb85c482a8b54eab80)

**What to install.** The ZIP works on its own. Scripts such as the [low-health alert](README_EN.md#custom-lua) are examples you can add yourself. Installing the addon does not run them.

### 2.0.0 RC6 · Editor, languages and upgrades

- **Separate total size from the per-line limit.** A 4,794-byte macro with a longest line of 744 bytes still has 279 bytes left on that line. At 1,024 bytes on one macro line, **Save** is disabled and the draft is retained. A Lua syntax error also disables saving until the next edit without recompiling on every keystroke. [`ee3cd4b`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/ee3cd4bd5d4ac692cd7e1ee33eb8e415e5f87eda)
- **Improve filters, font sizing and contrast.** The character filter now accounts for label width and the dropdown arrow to address clipping seen with ElvUI. The header and counter adapt to the font, and a darker background improves selection contrast. [`328d9af`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/328d9afee8134d5bd7693cf3d7827b3e38548367)
- **Fill 420 translation gaps.** Added 60 missing strings in each of seven languages. Slash commands and player-written macros are unchanged. [`b2d59e4`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/b2d59e402ad37bc25eefbbe3b87a8f51e66dcea5)
- **Localize the counter and diagnostic report.** The counter and report gained 28 strings per language. All nine dictionaries have 164 entries each. The esMX client uses esES and enGB uses enUS. Technical codes stay consistent. [`b409a85`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/b409a851227500088ebb4cc0aa1148703ec0341f)
- **Prepare the 2.0.0 RC6 candidate.** Version identifiers changed while saved variable names stayed the same. Migration tests preserved folders, scripts, button names and character scope. [`c87eca8`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/c87eca83180d6834b5468a065491aebcd931d823)
- **Clarify Custom Lua and editor limits.** The guide explains how to run a script by name and documents the preview cap of 600 lines or 80,000 bytes. The cap only affects the preview. It does not truncate your draft. [`26ebd08`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/26ebd08ebcac6346f50cc6099b8f831f6dcbb21e)

### 1.9.0 RC5 · Bug fixes and recovery

- **Recover folders and protect native macros.** Valid folders survive a missing root index. Missing or duplicate IDs are replaced with available ones. SDM checks the contents after writing and before deleting. Matching headers alone no longer cause a copy to be deleted at login. Review the recovered layout if your data was damaged. [`6e3b883`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/6e3b883f84cbda9b2c7d2014390279846d159480)
- **Fix post-combat status messages.** A queued change could report success after a failed write. SDM now checks the result and continues processing the queue. A saved edit can still be pending if slots are full or macros conflict. [`1ac5e88`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/1ac5e886e0488ccedeb34ac31b1aeaa53313abe5)
- **Fix item icons and cooldowns.** In `/castsequence`, an item with an associated spell could show the wrong icon. The item now takes priority. Bag and slot values returned as text are converted to numbers, including backpack 0. [`5d3d229`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/5d3d229b73340bfe18353856b3c43b360948fd6f)
- **Filter unrelated errors and prevent recursive error reporting.** The error handler could mistake itself for the source of another addon’s error. It now checks the first identifiable source and prevents the previous handler from recording the same error again. [`9d58c01`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/9d58c0199f6e727b5157cae05619ba5e9273d5a7)
- **Improve title spacing, highlighting and editor messages.** The layout reserves space based on title height. The preview recognizes more comments and directive conditions without changing the source. The validator locates null characters across different line endings. [`506f8a5`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/506f8a5a292e11eb5e6e62179fc75e810fb1c431)
- **Translate transfer errors and expand language coverage.** Transfer rejection messages are available in Spanish. Each of the seven partially translated languages gained 18 strings. [`9d1c377`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/9d1c377406c9cb41cfa21ad9e1998b713889bd9a)
- **Keep interrupted test macros inactive.** Temporary entries are marked before insertion. If a test is interrupted, logging back in leaves these entries inactive until recovery. [`94c1d88`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/94c1d8874fa20c1e7b84727c7f58638153dc6e17)
- **Identify the 1.9.0 RC5 candidate.** Package metadata, version information and diagnostics distinguish this build from RC4. [`2b15830`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/2b158308ca7ea55b2210972604e2cfb9c3e57e5c)
- **Document installation and recovery for RC5.** Updated upgrade instructions, backup guidance and testing limits. The original author’s historical notes were retained. [`4de1bdf`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/4de1bdfd407643cadcebf4145e4d35e592dbdff0)

### 1.9.0 RC4 · Starting point

- **Start from Super Duper Macro 1.9.0 RC4.** This build already included folders, button and floating macros, named scripts, previews and local diagnostics. English and Spanish had 130 strings each. Seven other languages had 58 each. [`a82e5f2`](https://github.com/Mapache-Warmane2077/SuperDuperMacro/commit/a82e5f2e65b99edac96759635e92dd14c003c99f)

### Test tools and diagnostics

These improvements were made during development. DevTools is separate from the player ZIP.

- **Recovery.** DevTools records ownership before creating temporary entries. Cleanup verifies identity, contents and slot. It keeps ambiguous entries and supports recovery of interrupted tests from earlier builds.
- **Combat.** The trace observes activity without adding operations to the queue. It records interruptions and distinguishes a cooldown restoration from a duplicate write. Counts continue per button after the first 1,000 event details. Incomplete evidence is marked inconclusive.
- **Reports.** The offline reader distinguishes versions, groups and languages. It parses data without executing the file. Error logging filters unrelated paths and errors. Manual observations stay separate.
- **Validation.** Tests load files in manifest order and compile the XML handlers. They cover UTF-8 boundaries, saving and discarding, translations, upgrades and the contents of freshly extracted ZIPs.

### What we tested

- **Stable 2.0.0.** The public package passed 79 checks in Lua 5.1 and another 79 in Lua 5.3 with a simulated WoW API. We checked 15 Lua files and 89 XML handlers. The public download matched the original package byte for byte.
- **2.0.0 RC6.** The combined DevTools suite passed 97 checks per interpreter. The integrated test skipped two measurements that require real in-game fonts and coordinates.
- **1.9.0 RC5.** In WoW, 49 of 49 checks passed with the default UI and another 49 of 49 with ElvUI and AddOnSkins. Those results apply to RC5. The stable version’s layout still needs an in-game check.

When reporting an issue, copy the text from `/sdm report`. Keep your SavedVariables file private. It contains your macros and scripts.

[Original changelog through 1.8.3](SuperDuperMacro/sdm%20Readme.txt) · [2.0.0 release notes](https://github.com/Mapache-Warmane2077/SuperDuperMacro/releases/tag/v2.0.0) · [2.0.0 source](https://github.com/Mapache-Warmane2077/SuperDuperMacro/tree/v2.0.0/SuperDuperMacro)

**hypehuman** created the original addon. [El Mapache Warmane](https://github.com/Mapache-Warmane2077) maintains the WotLK version.
