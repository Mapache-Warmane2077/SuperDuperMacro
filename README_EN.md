# Super Duper Macro

[Español](README.md) · **English**　|　[Download v2.0.0](https://github.com/Mapache-Warmane2077/SuperDuperMacro/releases/download/v2.0.0/SuperDuperMacro_2.0.0.zip) · [Release notes](https://github.com/Mapache-Warmane2077/SuperDuperMacro/releases/tag/v2.0.0) · [Custom Lua](#custom-lua) · [Changelog](CHANGELOG_EN.md)

When you run out of room in WoW’s macro editor, you can keep writing in Super Duper Macro. Type `/sdm` to organize macros in folders, share them across characters, or save Lua scripts.

This standalone addon is for **Wrath of the Lich King 3.3.5a** (build 12340, interface 30300).

## Installation

1. Download [SuperDuperMacro_2.0.0.zip](https://github.com/Mapache-Warmane2077/SuperDuperMacro/releases/download/v2.0.0/SuperDuperMacro_2.0.0.zip) and extract the `SuperDuperMacro` folder into `Interface/AddOns`. Replace the old addon folder if you already have one.
2. Check that the file is at `Interface/AddOns/SuperDuperMacro/SuperDuperMacro.toc`. The folder in the ZIP already has the correct name.

## Your first macro

Click **New** and choose **Button Macro** to put a macro on your action bar. Choose **Floating Macro** to call it from another macro. Select an entry and click **Usage** to see the exact command.

Choose **Global** to share it across your characters or **Character-specific** to keep it on the current character.

### Why is Save disabled?

Macros have a limit of **1,023 bytes per line**. A 4,000-byte macro is fine if each line fits. The counter tells you which line is longest and how many bytes you have left on it. Accented letters and other characters can take up more than one byte.

Text wrapping in the editor doesn’t insert a line break. Keep each `/castsequence` on a single line. If you go over the limit, the editor keeps your draft so you can fix it.

## Custom Lua

A script can do something once, like check your target, or keep listening for changes in the game. Let’s build an on-screen warning for when your health drops **below 30%**. Turn it on once and the client will notify the script whenever your health changes.

### Create a low-health alert

1. Type `/sdm` and choose **New → Script**.
2. Pick **Global** to make it available to all your characters or **Character-specific** to keep it on the current one.
3. Name it `HealthAlert` and click **Create**.
4. Paste this code into the editor. Leave out the `/run` prefix.

```lua
local threshold = 30
SDM_LowHealthAlert = SDM_LowHealthAlert or CreateFrame("Frame")
local f = SDM_LowHealthAlert

if f.sdmEnabled then
    f:UnregisterEvent("UNIT_HEALTH")
    f.sdmEnabled = false
    UIErrorsFrame:AddMessage("Alert off", 1, 0.8, 0.2, 1)
    return
end

local warned = false
local function checkHealth()
    local hp = UnitHealth("player")
    local maxHP = UnitHealthMax("player")
    local low = hp > 0 and hp * 100 < maxHP * threshold
    if low and not warned then
        UIErrorsFrame:AddMessage("Low health!", 1, 0.1, 0.1, 1)
    end
    warned = low
end

f:SetScript("OnEvent", function(self, event, unit)
    if unit == "player" then checkHealth() end
end)
f:RegisterEvent("UNIT_HEALTH")
f.sdmEnabled = true
UIErrorsFrame:AddMessage("Alert on", 0.2, 1, 0.4, 1)
checkHealth()
```

### Test it and put it on your action bar

Type `/sdm check` to check the syntax and `/sdm preview` to see line numbers. Click **Save**. Checking or saving a script won’t run it.

Type `/sdm run HealthAlert` in chat. You’ll see **Alert on**. If your health is already below the threshold, you’ll get a warning right away. Run the same command again to turn it off. After a `/reload` or a new login, your script is still saved, but you’ll need to turn it back on.

To use a button, create a **Button Macro** called `ToggleAlert`, save the single line below and drag the macro to your action bar.

```text
/sdm run HealthAlert
```

Click **Usage** to see how to call the selected script. From another Lua script, use `sdm_RunScript("HealthAlert")`.

### How it works

The script creates a frame that listens for `UNIT_HEALTH` events and checks only your own health. If you drop from 35% to 28%, you get one warning. Drop to 20% and it stays quiet. Recover to 30% or above and the next drop will trigger another warning.

To raise the threshold to 40%, turn the alert off, change the first line to `local threshold = 40`, save and turn it back on. Try a higher value to test it somewhere safe.

### What else can you build?

- **Raid checklist.** Count potions or reagents in your bags and show what’s missing at the press of a button.
- **Buff reminders.** Warn when a particular buff expires or is about to run out.
- **Custom UI.** Draw a resource bar or change an indicator’s color when a value crosses a threshold.
- **Target lookup.** Save this second example as `MyTarget` and run `/sdm run MyTarget`. Only you see the message in chat.

```lua
local name = UnitName("target")
print(name and ("Current target: " .. name) or "No target")
```

These are ideas for your own scripts. The addon doesn’t enable them by default. The 1,023-byte limit per macro line doesn’t apply to Lua scripts. WoW’s protected action rules still apply. An alert can remind you to heal, but it can’t cast the heal for you.

### Troubleshooting

- **Script not found.** Check the capitalization and make sure the script is available to your current character.
- **Save is disabled.** Fix the reported syntax error and run `/sdm check` again.
- **The script passes the check but fails when run.** The check covers syntax. A missing function or unexpected value can still cause a runtime error.
- **No warning appears.** Check that the alert is on and your UI displays `UIErrorsFrame` messages. If you just edited the script, turn it off and back on to load your changes.

Only run code you trust. The alert was tested with simulated events in Lua 5.1 and 5.3. Its appearance in the game hasn’t been verified.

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
