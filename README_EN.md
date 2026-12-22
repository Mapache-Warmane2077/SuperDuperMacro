# Super Duper Macro

[Español](README.md) · **English**　|　[Download v2.0.0](https://github.com/Mapache-Warmane2077/SuperDuperMacro/releases/download/v2.0.0/SuperDuperMacro_2.0.0.zip) · [Release notes](https://github.com/Mapache-Warmane2077/SuperDuperMacro/releases/tag/v2.0.0)

When you run out of room in WoW’s macro editor, you can keep writing in Super Duper Macro. Type `/sdm` to organize macros in folders, share them across characters, or save Lua scripts.

This standalone addon is for **Wrath of the Lich King 3.3.5a** (build 12340, interface 30300).

## Installation

1. Close WoW. If you’re upgrading, back up `WTF` and your existing `SuperDuperMacro` folder. Keep your saved variables.
2. Download [SuperDuperMacro_2.0.0.zip](https://github.com/Mapache-Warmane2077/SuperDuperMacro/releases/download/v2.0.0/SuperDuperMacro_2.0.0.zip) and extract the `SuperDuperMacro` folder into `Interface/AddOns`. Replace the old addon folder if you already have one.
3. Check that the file is at `Interface/AddOns/SuperDuperMacro/SuperDuperMacro.toc`. The folder in the ZIP already has the correct name.
4. Enable the addon on the character selection screen. If you tested a development build, disable `SuperDuperMacro_DevTools`. Log in and type `/sdm`.

## Your first macro

Click **New** and choose **Button Macro** to put a macro on your action bar. Choose **Floating Macro** to call it from another macro. Select an entry and click **Usage** to see the exact command.

Choose **Global** to share it across your characters or **Character-specific** to keep it on the current character.

### Why is Save disabled?

Macros have a limit of **1,023 bytes per line**. A 4,000-byte macro is fine if each line fits. The counter tells you which line is longest and how many bytes you have left on it. Accented letters and other characters can take up more than one byte.

Text wrapping in the editor doesn’t insert a line break. Keep each `/castsequence` on a single line. If you go over the limit, the editor keeps your draft so you can fix it.

### Try a Lua script

Choose **New → Script**, name the entry `Greeting` and enter the following code.

```lua
print("Hello from SDM")
```

Check the syntax with `/sdm check`, save the script, then type `/sdm run Greeting`. Script names are case-sensitive. Checking or saving a script won’t run it. Only run code you trust.

## Commands

| Command | What it does |
| --- | --- |
| `/sdm` | Toggle the editor. |
| `/sdm tools` | Open the tools menu. |
| `/sdm check` | Check the draft without saving. |
| `/sdm preview` | Preview highlighted code with line numbers. |
| `/sdm run Name` | Run a saved script. |
| `/sdm test` | Run a basic self-test. |
| `/sdm report` | Open the local diagnostic report. |
| `/sdm errors` | Manage error capture. |

## Languages and support

The addon follows your client’s language. It supports English, Spanish, German, French, Russian, Korean, Simplified Chinese, Traditional Chinese and Brazilian Portuguese.

When [reporting a problem](https://github.com/Mapache-Warmane2077/SuperDuperMacro/issues), include steps to reproduce it, your client language and whether you use ElvUI or AddOnSkins. You can copy the output of `/sdm report`. **Keep your SavedVariables file private.** It contains your macros and scripts.

## Credits

**hypehuman** created Super Duper Macro. [El Mapache Warmane](https://github.com/Mapache-Warmane2077) maintains this WotLK version. **Astra 6.3** (a nickname for [Codex](https://github.com/codex)) helped with documentation and offline testing.
