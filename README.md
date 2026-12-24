# Nagi Studios – GTA V LSPDFR Mod Manager

**Single-player (SP) Story Mode ONLY. Never use this manager or its mods in GTA Online.**

## About

A free, unofficial, beginner-friendly Windows BAT/PowerShell utility that makes GTA V Enhanced modding easier. It guides players through a clean full backup, setup, finding mods and installing compatible packages one at a time. No third-party mods are bundled.

## Download and get involved

- **[Download the actual Windows manager from GitHub Releases](https://github.com/NagiStudios/Mod-Manager-for-GTA-5-Enhanced/releases/tag/v0.2.0-preview)** (choose the BAT under Assets) and review its source before running.
- **[Try the v0.2.0 Interactive Demo](https://nagistudios.github.io/Mod-Manager-for-GTA-5-Enhanced/demo.html)** after GitHub Pages deployment, or [view/download the demo HTML](demo.html) to open it locally.
- [Check the SHA-256 checksum](SHA256.txt).
- **Star this repository** to support Nagi Studios and watch it for updates.
- **[Join the Nagi Studios main Discord / support server](https://discord.gg/GkzMtmUj7g)** for questions, bug reports, mod help and suggestions.
- Open the **Issues** tab to ask for help, report bugs or suggest features. Do not include private information in screenshots or logs.
- Visit the GitHub Pages website via the repository About panel for setup guides and community support.

## v0.2.0 Interactive Demo

Explore the manager in a browser before committing to an installation. Choose a launcher, use the 17-option menu, simulate setup and restoration, search guides, and open community support. No GTA files are accessed, no actual game backup is created and no mods are installed. The demo is independent of the BAT.
 
[Main menu preview](preview.png) · [Interactive mod finder preview](demo-preview.png)

![Illustrative preview of the command-line manager](preview.png)

![Illustrative interactive demo preview](demo-preview.png)

Images are illustrative previews, not live Windows screenshots.

## Supported platforms

| Platform | Status |
|---|---|
| Rockstar Games Launcher | Detection implemented |
| Steam | Detection implemented |
| Epic Games Launcher | Detection implemented |
| GTA V Enhanced | Current edition |
| GTA V Legacy | Planned, coming soon |

Launcher detection and installation require full Windows testing. A legitimate game installation and required account authentication are necessary. No Legacy install is supported by the current build.

## Main features

- Automatic installation folder detection, with manual fallback.
- Full, SHA-256-verified game backup and restoration.
- Guided core LSPDFR setup and compatible add-on installation.
- **Find a Mod:** search by name or category, open original author searches, or guide installation of your own downloaded package.
- Guidance for requirements, dependencies and manual installation types.
- Optional mod categories for personalizing your single-player experience.
- Community support, help and feature requests.

## Beginner setup

1. Start with a clean, legitimately owned, working GTA V Enhanced installation on Windows. Verify it in your store launcher and ensure no old mod files remain. Back up your game saves separately if needed.
2. Download the BAT and place it outside the GTA game folder. Review its source.
3. Close GTA, RAGE Plugin Hook, Rockstar Launcher and your selected store launcher, including tray icons.
4. Run the BAT, choose your launcher and confirm the detected Enhanced path. If it fails, use your launcher's local files or installation folder view to locate it.
5. Select **S – Easy Setup**. Make a full verified clean backup; allow room for a second complete game copy. Then follow the official core download prompts.
6. Test the core setup in Story Mode using option 6.
7. Select **F – Find a Mod**, enter a name or category, and choose a matching guide. For any mod that is not listed, search original mod websites in your browser.
8. Download the official compatible package and check its requirements. Choose **Add my own downloaded mod** to get a guided setup for its package type.
9. Test one mod at a time. Keep your clean backup untouched.

If the manager stops on an error, do not proceed until the problem is resolved.

## What the mod finder does

Searches a built-in guide index after you enter a query. It can also open web searches for mods that do not have a built-in guide. You choose the mod, check the author instructions and exact Enhanced build, then confirm the package and appropriate installation type. The manager can copy eligible root-copy and script packages, while more complex packages may require separate tools or manual instructions.

It does not automatically download every mod, verify arbitrary compatibility, convert Legacy files, or install from untrusted sources. No mod is installed just because it appears in a search result.

## Manager navigation

| Option | Function |
|---|---|
| S | Easy setup |
| F | Find a mod / add your own mod |
| H | Open the Nagi Studios Discord support menu |
| 1–2 | Verified backup and core setup |
| 3–5 | Additional packages, catalogues and advanced setup |
| 6–8 | Launch Story Mode, restore and verify |
| 9–13 | Optional categories and customization |
| 0 | Exit |

## Future development

Possible updates include a graphical interface, improved search and installation guidance, compatibility and dependency checks, easier management of installed packages, multiple profiles, improved backups, crash diagnostics, and community support tools.

A separate GTA V Legacy edition is planned. No release date has been confirmed. All roadmap items depend on feasibility, testing and permissions. No particular future mods are announced or guaranteed.

## Support

Join the **[Nagi Studios main Discord server](https://discord.gg/GkzMtmUj7g)**, use option **H** in the manager, or open GitHub Issues to ask for setup help, suggest a feature or report a bug. Include the mod name and original author link (if relevant), exact game build, launcher, package version, manager menu number and error. Say whether your clean backup and core setup work. Remove private information from logs. Never share game files or third-party mod packages.

## Restore and safety

Option 7 restores your clean backup and retains the previous installation, which requires additional free disk space. Option 8 verifies the restored files. Before attempting GTA Online, re-enable BattlEye through Rockstar Launcher, verify and update through your selected store launcher. The manager cannot guarantee Online eligibility.

## Development status

Early preview; not fully tested on a real Windows GTA V installation. Some optional packages are experimental or require manual work. Always review compatibility, author instructions and the script before use. The manager is unofficial and no third-party mods are included.

## Credits

**Made by Nagi Studios.** Not affiliated with Rockstar Games, Take-Two, LCPDFR, Steam, Epic Games or any third-party mod developer. Third-party assets belong to their respective owners. No license has been selected for redistribution or modification of the manager.

**Single-player (SP) only.**
