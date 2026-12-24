# Nagi Studios | GTA V Enhanced LSPDFR Manager

**SINGLE-PLAYER (SP) / STORY MODE ONLY. Never use this manager or its mods in GTA Online.**

A community-made Windows BAT/PowerShell utility for GTA V Enhanced on Rockstar Games Launcher. It helps players who are new to LSPDFR work through setup one mod at a time, with a verified backup and guided installation. This is an unofficial, untested preview, not a guarantee of compatibility.

## Download

- [Download the manager](GTA_Enhanced_LSPDFR_Manager.bat)
- [View the SHA-256 checksum](SHA256.txt)
- [Open the website and mod finder](index.html) (on GitHub Pages, use the published website link in the repository's About panel).

Only the manager is included. GTA V, LSPDFR, RAGE Plugin Hook and third-party mods are not bundled. Download each mod from its original author. There is no automatic installer for every mod.

## Quick start

1. Use a legitimately owned, clean, working GTA V **Enhanced** installation on a Windows PC. Verify it in Rockstar Launcher and make sure no old mod files remain. Save your game progress separately if needed.
2. Download the BAT and place it outside the GTA game directory (e.g. your Downloads folder). Inspect the source before running it.
3. Close GTA V, RAGE Plugin Hook and Rockstar Launcher, including its tray icon.
4. Run the BAT. Confirm the detected game location, or paste the correct folder if detection fails.
5. Choose **S — Easy Setup** to make a full clean backup and install the official compatible Enhanced LSPDFR package. Follow the author download prompts. Have ample disk space for at least another complete game copy; restoration needs additional space.
6. Test in **Story Mode** before adding one optional mod at a time. If permissions are denied, review the script and use administrator mode only if you trust it and need it.

If the manager stops on an error, don't proceed or launch the game until you've understood the problem. Do not modify the clean backup.

## Main menu

| Option | What it helps with |
|---|---|
| S | Easy setup, backup and guided LSPDFR installation |
| 1–2 | Verified complete backup, LSPDFR + RAGE Plugin Hook |
| 3–5 | Mod catalogue, supported root-copy add-ons, experimental Reborn |
| 6–8 | Modded Story Mode, restore original files, verify clean installation |
| 9 | DLS, Gen9 vehicle packs, BCSO, LSPD and SAHP |
| 10 | Graphics, maps, reflections and world enhancements |
| 11 | FiveM-style **single-player** roleplay, callouts and scripts |
| 12 | Christmas snow, rain, fog and weather controller |
| 13 | Photography, free camera and custom scenes |

**Compatibility matters.** Classic ELS and Thero's ELS State Wide pack are Legacy references, not plug-and-play Enhanced mods. Reborn is experimental and unverified here. EUP, SUP, vehicles, archive mods and graphics overhauls can require conversion, manual installation or other tools. The manager does not automatically convert or validate every third-party mod. Always check GTA build support, dependencies and each mod's instructions.

## Need help installing a mod?

Use the website's **Find a mod** section for menu steps, or ask in this repository's **Issues** tab (or Discussions if enabled). Include:
- Mod name and official link, exact GTA V Enhanced build, launcher and mod version.
- What you tried, manager menu number, and exact error or desired result.
- Whether you completed the clean backup, and whether LSPDFR works without the mod.

Remove private paths, account details and other sensitive information from logs. Do not upload game files or paid mods. Support is community-based; replies are not guaranteed.

## Restore / GTA Online

Use option 7 to restore the backed-up installation (the previous installation is retained; more disk space is required). Use option 8 to check that files match the backup. Re-enable BattlEye in Rockstar Launcher, verify integrity, and update GTA before attempting GTA Online. No manager can guarantee Online eligibility or anti-cheat settings.

## Credits

Made by **Nagi Studios**. Unofficial and not affiliated with Rockstar Games, Take-Two, LCPDFR or any mod author. Third-party mods belong to their respective authors; their terms apply. No game files or third-party mod binaries are redistributed in this project.

Official starting points: [LSPDFR](https://www.lcpdfr.com/), [Script Hook V](https://www.dev-c.com/gtav/scripthookv/), [GTA5-Mods](https://www.gta5-mods.com/).

## Status

Preview; the script has not been tested on Windows with a real installation. Review it and test on a clean backed-up system before relying on it. No license has been selected yet; contact the project maintainer about reuse or redistribution of the manager.
