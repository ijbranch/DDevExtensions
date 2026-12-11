# DDevExtensions

With full acknowledgement of Andreas Hausladen .  His Homepage: https://www.idefixpack.de/ddev

In addition, to anybody else who has contributed over the years.  By the git histories of Andreas's repository ( https://github.com/ahausladen/DDevExtensions ) and the DelphiPraxis fork this one builds on: TetzkatLipHoka, Bart Coppens, Sven Harazim, Fred Schetterer, Stefan Glienke, cmgeuze, baka0815, kalwados, Hiroyuki Hori, Zane Duffield, Oliver Rick, Michael Koch and Joshua Gardner.

A unit's header names `(C) 2021-2025 DelphiPraxis` only where a contributor to the DelphiPraxis fork changed that unit.  Units written for this fork carry no DelphiPraxis line.

The Remove PixelsPerInch and Remove TextHeight features (v3.2) are based on work from the DelphiPraxis fork: https://github.com/DelphiPraxis/DDevExtensions ( Remove PixelsPerInch by Fred Schetterer, 2021 ).

Code from other projects that is included, and the projects whose ideas features re-implement, are credited under "Third-party code included" and "Ideas credited" below.

This is a Best Efforts by Ian Branch & Claude code.  No guarantees.  Whilst care has been taken in creating these enhancements, they are probably not perfect.  Use at your own risk/discretion.

DDevExtensions adds new features to RAD Studio.

This version has been extensively re-worked for Delphi 10.2 and up.  Any identified issues have been resolved.  New features have been added.

**Version history, newest first.** The authoritative per-release detail is in `CHANGELOG.md`; this is the narrative summary.

Version 3.28.47 fixes an "Invalid pointer operation" when the 64-bit IDE closes with the Dependency Viewer ( or one of five other tool windows ) open.  3.28.46 fixed the text-file reader: bytes lost after a BOM, and a read limit that let one extra 4 KB block through.  3.28.45 added a tick box that puts the code editor's search bar at the top ( Tools > DDevExtensions > Options... > Extended IDE Settings ).  3.27.45 added Window Size Guides: dotted outlines of standard window sizes ( VGA, SVGA, XGA ... ) around the form being designed ( Tools > DDevExtensions > Options... > Form Designer; 1920 x 1080 and 14 other sizes can be ticked there ).

Version 3.26.45 makes Sort Projects in Group say an already-sorted group needs nothing before asking to reload it; 3.26.44 fixed an "Invalid pointer operation" box when the 32-bit IDE closes; 3.26.43 fixed Compile Backup, Compile Progress, Build Statistics, Parallel Build, IDE Path Sorter, Start Parameters and Set Versioninfo; 3.26.42 fixed Component Selector, File Selector, settings saving and project-group sorting; 3.26.41 fixed shared code (hooking, missed bursts of external changes, `$(Platform)` expansion, DFM reading errors); 3.26.40 fixed the Dependency Viewer (include files, cycle depths, CSV exports), the Excel export and File Cleaner; 3.26.39 fixed External Mod Monitor (settings out of range, folders created later, its tray icon) and IDE Path Compactor; 3.26.38 fixed the Dead Code, Code Quality and Code Style analysers and put the caret on the right column; 3.26.37 fixed the Pascal lexer and preprocessor and DFM Link Guard's collection links.

Version 3.26.34 makes the Uses Clause Manager, Decirculariser and TODO Aggregator honour their Enabled option and close safely mid-scan, lets the exports-database build be cancelled, lists custom TODO tags in the category filter and opens a tag at its own line, and fixes CSV escaping in two exports.

Version 3.26.33 makes Unused Unit read an open form from its designer, so a component added but not yet saved counts, and stops a busy clipboard raising an error into the IDE.

Version 3.26.32 stops the Uses Clause Manager moving units where the build breaks or the program quietly changes: a unit used only for an attribute (`[TestFixture]`) stays in the interface, a unit is moved up only when the interface really refers to it, and the exports database must belong to the active project.

Version 3.26.31 stops the Decirculariser offering to remove a uses entry it cannot judge: a helper, resource or old-style-initialisation unit, a unit with an included file or an unreadable form, and an RTL entry such as `System.Types` mistaken for a project unit of the same last name.  A form's links now count, and a removal leaves breakpoints and bookmarks alone.

Version 3.26.30 makes the External Mod Monitor load a file written just after the IDE saved it.

Version 3.26.29 has Parallel Build All expand macros such as `$(BDSCOMMONDIR)` in project output folders, as MSBuild does.

Version 3.26.28 makes the Start Parameter Manager say when the 64-bit IDE ignores its choice, has the Unused Unit Detector read the search path as the compiler does, and stops the Empty Event Handler Detector listing `Execute` handlers and handlers holding a comment.

Version 3.26.27 fixes five path-handling faults: External Mod Monitor dropped changes made during a compile or just after an IDE save, needed a restart to apply a new extension list, and could reload a project over unsaved Project Options; the IDE Path Compactor could empty a package output folder setting, and judged a macro by this IDE's value when the other IDE gives it another.  Version 3.26.26 fixed the Code Quality Analyser and the Code Style Checker against their most common false findings: a `raise` blamed on an earlier assignment, fields and `Result` reported as unprotected creations, prose comments reported as code, one-line `if`s adding up to "deep nesting", properties reported as fields, `string` fields never checked, and every correctly scoped unit name reported.  LongMethod now fires in a unit that declares a class, and the Dead Code Detector finds an include file through the search path instead of cutting its report down to private symbols.  Details: `CHANGELOG.md`.

Version 3.26.25 makes the 32-bit IDE's Ctrl+close kill call the IDE's own `TCustomForm.Close` instead of a copy of it ( Help.md now warns that the kill skips saving the desktop and options ), makes `DDevExtensions.DisabledFeatures=DSUFeatures` stop the package-cache patch too ( and log a routine it cannot find ), and makes DFM Link Guard look up its Messages tab on every warning, so closing the tab no longer loses the next one.  Details: `CHANGELOG.md`.

Version 3.26.24 makes **Set Versioninfo** store a project icon relative to the project folder ( it used the folder above ), and makes CompileInterceptor ( 1.5.2 ) rewind a unit before its fallback read after a failed plug-in, refuse to patch a compiler table whose slots are not code, and report an unsupported IDE outside `DllMain`.

Version 3.26.23 lets the 32-bit and 64-bit IDE save settings side by side without reverting each other ( each save writes only the features it changed and takes the rest from the file ), guards the Component Selector options page when the IDE has no toolbar for it, marks Replace "Use Unit..." as 32-bit IDE only, and stops the 32-bit IDE patching two RTL routines that nothing in Delphi 13 uses.  Details: `CHANGELOG.md`.

Version 3.26.22 fixes three features that failed in the 64-bit IDE ( the File Selector and Use Unit, Set Versioninfo on a project with an icon, and Ctrl+Alt+PgUp ), makes **Set Versioninfo** keep each build configuration's own values ( an Apply writes only its field, Increment adds to each configuration's own numbers ), opens the **IDE Path Sorter** in the stored order, and fixes the Start Parameters file format ( a misspelt attribute ) and Save As.  `Tools/CheckIdeImports` checks, after a RAD Studio update, that both DLLs still find every IDE function they import.  Details: `CHANGELOG.md`.

Version 3.26.18 adds the **DFM Link Guard**.  After every save of a form or data module it compares the `.dfm` with the file before the save, and when the save removed a link to a component of another module ( `DataSource = dmMain.dsCustomers` ) while that module was not loaded and the component still exists, it writes a warning on a "DFM Link Guard" tab of the Messages pane.  The IDE drops such links silently when it saves a form while the other module is not loaded; measured over 3,179 DBiWorkflow DFM commits, 19 links were lost that way and restored by hand later, one form's 11 bindings after a year ( `Tools/DfmNoiseMeasure/Findings-2026-11-28.md` ).  It only warns: it never changes a file.  On by default; Options > DDevExtensions > DFM Link Guard.

Version 3.25.17 rewords the Parallel Build All progress window's title: "up to 8 at a time", since dependencies can hold the number below the limit, and "all 3 projects being processed" for a group no larger than the limit.

Version 3.25.16 adds **Parallel Build All**: with a project group open, the IDE's **Build All Projects** (and **Build All** on the group's right-click menu in the Project Manager) builds the group's projects several at a time, each in its own MSBuild process, instead of one after another.  Packages are built first and in dependency order, projects that share a DCU folder never build together, and a project that fails stops only the projects that depend on it.  On our 24-application group a Release Build All went from 145 seconds to 38 with eight at a time (209 to 53 with EurekaLog post-processing, which the feature runs itself on a Release build of a project that has a `.eof`, where EurekaLog is installed).  It is on by default and switched off in Options > DDevExtensions > Parallel Build All, which gives the IDE's own one-at-a-time build back.  **Version caveat:** tested in the Delphi 13 IDE only (64-bit and 32-bit); in the 10.3 to 12 projects it has never been compiled or run.

Version 3.24.16 is the **2026-11-09 audit release**.  It adds **Remove Unused...** to the IDE Path Compactor, which deletes the variables the Compactor created that nothing refers to any more (it searches every IDE registry setting, the Windows user environment and every open project, and says plainly that closed projects were not searched).  It removes dead code no project compiled: the Project Settings manager, Compiler Enhancements, Step Into Skip, an orphan copy of FocusEditor, and the Project > "Set active build configuration" item, which had no action.  Options that cannot work on the 64-bit IDE are now disabled there with a hint (the Compilation page, the DSU hooks, Local Start Parameters), the Old Palette is not offered there, and the Build Statistics menu item is hidden there.  The analysis tools have Cancel Scan, read open units from the editor buffer (unsaved edits included) and never open a module; the Unused Unit Detector, which never reported anything, now reports and errs on "used"; the Dead Code Detector reports unused methods; and the Uses Clause Manager edits uses clauses entry by entry and refuses shapes it cannot edit safely.  Settings files are saved atomically, an unreadable one is moved to `.corrupt-<date-time>` with one warning, and a file that cannot be opened blocks saving for the session.  The library-path backup history moves to `LibraryPathBackups<ver>.v2.xml`, with a one-time read-only import of the old file.  See `CHANGELOG.md` for the full list of fixes.

Version 3.23.15 adds **Method Separators**: a faint dotted, dashed or solid line in the code editor above each top-level routine, type declaration and unit section, with a colour that follows the editor theme.  The idea comes from [Tulip Method Separators](https://github.com/SamerAssil/Tulip_Method_Separators) by Samer Assil; this is an independent implementation built on DDevExtensions' own Pascal lexer, with its analysis in an RTL-only `MethodSeparatorsCore` covered by 24 unit tests.  Options > DDevExtensions > Method Separators turns it on or off.  Tested on Delphi 13; built into the Delphi 11 and 12 projects too, untested there.

Version 3.22.15 fixes the IDE Path Compactor's **"Expanded after"** summary column, which was reporting a count of surviving entries rather than a character length: the local it measured was declared but never assigned, so every entry contributed 1. It now measures exactly as the "before" column does, less the entries being dropped. The same release extracts the Uses Clause Manager's analysis into an RTL-only `UsesClauseManagerCore` - matching `PathCompactorCore` and `ProjectGroupSorterCore` - and gives that feature its first 26 unit tests. The extraction is behaviour-preserving and the plugin's published interface is unchanged.

Version 3.22.14 removes the **directory-junction** feature from the IDE Path Compactor. A junction was the only measure that shortened the *expanded* path, but it was also the only permanent, machine-wide change the tool made - and it failed silently: when a library it pointed at was later updated into a new folder, the link kept resolving to the old install and everything compiled against stale files with no error. The safeguards built around it all depended on someone remembering why they existed. Macro substitution remains, and has the same exposure but fails visibly, because the variable is right there in the path list.

Version 3.22.13 fixes both the **IDE Path Sorter** and the **IDE Path Compactor** leaving their dialog open when the design-time package is unloaded. Each dialog is modeless and owned by the application, so it outlived the plugin that created it; unloading the package discarded the form's code while its window was still alive. Both now close their dialog before the plugin is freed. The Sorter had carried this since 3.8.0.

Version 3.22.12 fixes the **IDE Path Sorter** marking valid paths as invalid. Any entry whose macro could not be resolved - `$(BDSCatalogRepository)`, or any variable defined in the IDE's own Environment Variables list - was drawn blue as a missing directory, because `IDEUtils.ExpandDirMacros` replaces an unresolvable macro with an empty string rather than leaving it in place. The Sorter now uses the Path Compactor's expander, which leaves such a macro intact so the entry is correctly reported as unverifiable rather than missing.

Version 3.22.11 adds the **IDE Path Compactor** - a companion to the IDE Path Sorter that shortens the IDE's library path strings rather than reordering them. Tools > IDE Path Compactor analyses every selected platform and path type, proposes `$(NAME)` macro substitutions for directory prefixes that repeat across entries, offers directory junctions for over-long third-party prefixes, and reports duplicate, missing and undefined-macro entries. It reports **two** lengths before and after, because two different limits exist: the *stored* length is what triggers the IDE's "path too long" warning and is shortened by macros, while the *expanded* length is what constrains the `dcc32`/`dcc64` command line and is shortened only by a junction. Saving is scored against the stored text each entry actually holds, so an entry already written as `$(BDS)\source\rtl` is left alone instead of being re-expressed - and longer - under a newly invented variable. Accepted variables are written to both the 32-bit and 64-bit IDE macro-override keys, since the library path they resolve is shared between the two IDEs while those variable lists are not. Junction detection refuses the IDE's own installation tree. Nothing is written until Apply, every affected value is backed up first, and rollback uses the IDE Path Sorter's existing backup history. See Help.md for details.

Version 3.21.10 fixes an **editor access violation / dead keyboard in the 64-bit IDE**. When a Key Bindings shortcut fell through unhandled (e.g. plain `Home` mid-line, `Tab` with no block selected), the handler probed for a follow-on binding via the legacy `GetKeyBindingRec`/`GetNextBindingRec` ToolsAPI — which round-trips an x64 binding-list pointer through the 32-bit `TKeyBindingRec.Next` field and AVs inside the IDE's `Kbclient.FillBindingRec` (`Access violation in coreide370.bpl`), wedging all keyboard input until IDE restart. The probe is now Win32-only; on the 64-bit IDE unhandled keys use the built-in Home/Tab fallback directly, so another plugin partially bound to the same key is no longer chained there (the underlying defect is the 64-bit IDE's — reported to Embarcadero).

Version 3.21.9 adds **Sort Projects in Group** — a Tools-menu command that alphabetises the member projects of the currently open project group so they list in name order in the Project Manager. Because the IDE has no API for reordering group members and only reads the order from the `.groupproj` when the group is opened, the command saves the group, rewrites the `.groupproj` with the projects sorted (across the `<ItemGroup>`, the per-project `<Target>` blocks **and** the `Build`/`Clean`/`Make` `CallTarget` lists — the Project Manager order follows the latter), then closes and reopens the group and reselects the previously active project. A `.bak` is written first, a prompt confirms the reload, and it no-ops when the projects are already sorted. See Help.md for details.

Version 3.20.9 **restores the three "Do not store … into the DFM" Form Designer cleaners on the 64-bit IDE.** *Remove Explicit\**, *Remove PixelsPerInch* and *Remove TextHeight* were greyed out on the Win64 host because they installed via the 5-byte `JMP rel32` `CodeRedirect`, which is a deliberate no-op on x64. They are full-replacement hooks (their replacement `DefineProperties` never calls the original), so a new x64-safe primitive — `InstallFullReplaceHook` / `RemoveFullReplaceHook`, using a 14-byte absolute indirect jump — now drives them; the global `CodeRedirect` is left untouched so the chain-back hooks elsewhere stay correctly inactive on Win64. Verified live in the Delphi 13 Win64 IDE (Explicit\* and TextHeight strip on save). Note: *Remove PixelsPerInch* is only observable at non-96 DPI, because Delphi only streams `PixelsPerInch` when the design DPI differs from 96 — see Help.md.

Versions 3.17.7, 3.18.8 and 3.19.9 complete the **UI workflow audit** remediation — a systematic pass over every button and menu action across all feature modules for reliability, correctness and GITLAK coding-standards compliance. v3.17.7 addresses the High-severity findings, v3.18.8 the Medium, and v3.19.9 the Low. Highlights across the sweep:

- Project scans no longer abort on a single unreadable/malformed unit (per-module `try/except` isolation; a skipped-file count is surfaced).
- Editor navigation is hardened everywhere (`OpenModule` wrapped, `EditViewCount > 0` guards, `FileExists` checks, friendly "could not open" messages).
- Close-during-scan use-after-free is vetoed (`FScanning` guard) in every scanner that pumps the message queue.
- Option-page frames validate their `UserData` cast and nil-guard Load/Save.
- All CSV exports are RFC 4180-escaped; the Excel exporter avoids integer-overflow progress and never orphans a hidden Excel process.
- ToolsAPI access is nil/`Supports`-guarded rather than hard-cast (safer Win64 teardown); silently-swallowed exceptions now log via `OutputDebugString`.
- Correctness fixes including array-index magic-number detection, consistent dependency-cycle counts, deterministic priority/numeric sorts, Unicode-safe path handling, and accurate result-line navigation.

Version 3.17.6 **re-lands the Delphi 13.1 Win64 IDE build support on a clean baseline.** The initial v3.16.5 Win64 attempt was reverted because it destabilised the RAD Studio personality; v3.17.6 rebuilds the support incrementally with three root-cause access-violation fixes — IDE-notifier registration, compile-interceptor unregister, and native progress-form teardown — all gated or made symmetric for the 64-bit host. The `%APPDATA%\DDevExtensions\Win64Shutdown.log` diagnostic attributes any teardown exception to the responsible step (silent on clean shutdown). v3.17.6 also begins the **UI workflow audit** remediation, fixing the one Critical and the first High-severity finding (Win64 pointer-truncation AVs from `Integer(...)` tag round-trips, corrected to `NativeInt`).

Version 3.16.5 adds **Delphi 13.1 Win64 IDE build support**. The same source tree now produces `DDevExtensionsD130.dll` for the 32-bit IDE host (`bin\bds.exe`) and `DDevExtensionsD130x64.dll` for the 64-bit RAD Studio personality (`bin64\bds.exe`). The 64-bit Delphi-only IDE personality does not exist — only RAD Studio ships a 64-bit host. The 32-bit IDE build is unchanged. The installer detects both bitness hosts under the shared `Embarcadero\BDS\37.0` registry key and registers each under the correct `Experts` / `Experts x64` subkey. A small set of features rely on x86 inline asm or 5-byte JMP-rel32 hooks that don't port to Win64 and are inactive on the 64-bit host — see Help.md for the list. A diagnostic log at `%APPDATA%\DDevExtensions\Win64Shutdown.log` captures any plug-in teardown exception attributed to the responsible step (silent on clean shutdown).

> **Note:** v3.16.5 was built and tested only in the Delphi 13.1 64-bit RAD Studio personality. Delphi 10.2 – 11 do not ship a 64-bit IDE host and keep the 32-bit build only. **Delphi 12 does have one** — RAD Studio 12.2 added `bin64\bds.exe` as an opt-in preview — and a `DDevExtensionsD120x64.dll` is built for it as of 2026-09-19, but it is **untested**: no Delphi 12 installation was available to compile or run it against. Treat it as provisional and report what you find.

Version 3.15.5 makes the **Section Toggle** and **Move Line/Block** shortcuts fully user-configurable. Previously both features hard-coded their keys — Section Toggle in particular bound itself to **Ctrl+Shift+Up/Down** (Delphi's native "jump between declaration and implementation body") and was on by default, silently shadowing a core IDE shortcut. The Key Bindings options page now exposes four `THotKey` editors so each direction can be reassigned independently. Section Toggle now defaults to **off** with blank keys so the IDE's native Ctrl+Shift+Up/Down navigation is preserved; users can opt in and pick any chord. Move Line/Block defaults preserve the traditional Ctrl+Shift+Alt+Up/Down.

Version 3.14.5 adds **Graphviz DOT export** to the **Dependency Viewer**. The "Export Graph..." button appears when Graphviz is detected on the system (download from https://graphviz.org/download/). After scanning a project, click "Export Graph..." to export a dependency diagram rendered as PNG. Project units are shown as green nodes, external/RTL units as blue, with solid edges for interface dependencies and dashed edges for implementation dependencies. Units involved in circular references are highlighted with red borders.

Version 3.13.5 adds a **project load grace period** to the **External Mod Monitor**. When a project group is loaded, the IDE normalises/rewrites `.dproj` files, which previously triggered spurious "Files Refreshed" notifications. File change events arriving within the configurable grace period (default 3 seconds) after project load are now silently discarded.

Version 3.13.4 also adds **Windows balloon notifications** to the **External Mod Monitor**. When externally modified files are refreshed, a notification shows which files were updated. Configurable via Options (enabled by default).

Version 3.13.4 enhances the **IDE Path Sorter** with **platform category filter checkboxes**. When many platforms are installed, the Platform dropdown can be filtered by category (Windows, Android, iOS, ARM, macOS, Linux). An "All" checkbox shows all platforms at once. Only categories with installed platforms appear. Checkbox selections persist across sessions.

Version 3.12.4 adds the **External Mod Monitor** — real-time detection of externally modified files. The Delphi IDE normally only detects external changes when it regains focus. This feature monitors project directories using the Windows `ReadDirectoryChangesW` API and silently refreshes modified files in the IDE within ~200ms, without any external dependencies. Files with unsaved editor changes are never overwritten, and monitoring is automatically suppressed during compilation. Configurable via Tools > DDevExtensions > Options > External Mod Monitor (enabled by default).

Version 3.10.3 adds an **About dialog** to the DDevExtensions submenu. "About..." appears as the last item in the menu and displays the plugin name, version, copyright information, and contributors. The dialog is built programmatically using native VCL components and closes with OK or Escape.

Version 3.9.3 fixes the **compile progress bar position** at non-100% display scaling. The reference panel lookup was updated from `pnErrors` to `pnHints` to match the Delphi 12+/13 IDE compile progress dialog layout. DPI scaling (`ScaleForPPI`) and dynamic height (`TotalLines.Height div 2`) are restored, so the progress bar now positions and sizes correctly at all DPI settings (100%, 125%, 150%, etc.).

Version 3.9.2 fixes a bug in the **Options dialog** that prevented it from operating correctly.

Version 3.9.1 enhances the **IDE Path Sorter** with path loss detection and diagnostics:

- Moved to Tools menu (below Build Tools...) for easier access
- Path counts displayed in panel labels (e.g., "Original Paths: 73", "Working Panel: 73")
- Deleted entry counter tracks manual deletions and compares against actual difference
- Mismatch warning if deleted count differs from expected (indicates unexpected path loss)
- Visual highlighting of paths in the original panel that are missing from the working panel (pink background, maroon bold text)
- "Show Missing Paths..." context menu option to list all paths missing from the working panel
- Resizable Original Panel width via horizontal splitter between panels
- Form position, size, and panel width preserved between sessions
- Fixed potential issue where duplicate paths could be lost during sorting

Version 3.8.0 adds the **IDE Path Sorter** (formerly Library Path Sorter) - a tool to manage and organize Delphi IDE library paths:

- Sort library paths alphabetically in a working panel
- Support for all path types: Library Path, Browsing Path, Debug DCU Path, HPP Output Directory, Namespace Prefixes, Package DCP/DPL Output, and Translated paths
- Support for all platforms (Win32, Win64, etc.)
- Dual-panel interface: read-only original paths and editable working panel
- Manual reordering via Up/Down/Top/Bottom buttons or drag-and-drop
- Delete entries via right-click context menu
- Duplicate path detection with red highlighting
- Click working panel entry to highlight all matching entries in original panel
- Automatic backup before applying changes
- Backup history with restore and delete capabilities
- Access via Tools → "IDE Path Sorter..." (below Build Tools...)

Version 3.7.0 adds two major enhancements to the Code Style Checker and Compiler Progress features:

**Code Style Checker Anti-Pattern Detection:**
- Empty Finally Blocks - detects `finally` blocks with no statements
- Nested With Statements - detects `with` statements nested more than one level deep
- Deep Nesting - detects control flow (if/for/while/try) exceeding a configurable depth threshold (default: 4)
- Long Methods - detects methods exceeding a configurable line count (default: 100 lines)
- Long Parameter Lists - detects methods with too many parameters (default: 6)

All anti-pattern checks are individually configurable with customizable thresholds.

**Compiler Progress Style Check Integration:**
- New option to automatically run Code Style Checker after successful compilation
- New "Style Issues" tab in Build Statistics dialog showing all style violations from the last compile
- Full sorting, filtering by category (Naming Convention vs Anti-Pattern), navigation, copy, and export functionality

Version 3.6.2 removes dead CodeSite logging code from `RemovePixelsPerInchProperty.pas` (commented-out uses clause and unused conditional block).

Version 3.6.1 fixes a compilation error in Delphi 10.2-10.4 where the Remove PixelsPerInch Property feature would fail to compile because `ReadPixelsPerInch`/`WritePixelsPerInch` methods were introduced in Delphi 11. The feature now works in all supported Delphi versions - in Delphi 10.2-10.4, it reads and discards the PixelsPerInch property from DFM files created in Delphi 11+, allowing cross-version compatibility.

Version 3.6.0 enhances the Dependency Viewer with two new features: Export Circular References (export circular reference analysis to CSV or TXT files for external review) and Layer Violation Detection (define architectural layers with pattern-based unit matching and detect forbidden cross-layer dependencies).

Version 3.6.0 adds two new Code Style Checker rules (Variable Type Prefix Rules and Unit Scope Names) plus the Code Quality Analyser - a unified tool that detects common code quality issues including magic numbers, hardcoded strings, commented-out code, empty except blocks, catch-all exception handlers, missing try/finally patterns, and potential memory leaks. All detectors are configurable with whitelists and thresholds. Cleanup is deliberately conservative: removal of duplicates, missing directories and dead macro references is opt-in and off by default, every intended removal is re-verified immediately before it happens (a share may have reconnected since you pressed Analyse), each one is listed for confirmation, and a macro that resolves only in the *other* IDE bitness is reported as divergent rather than dead so it is never deleted. It also fixes the `OldPalette` search-path entries, which pointed at a directory that has never existed and emitted `H2675` on every build. See Help.md for details.

Version 3.5.2 fixes multiple Code Style Checker bugs: field detection now works correctly, method names and parameters are no longer incorrectly flagged as fields, return types and case labels are no longer flagged as parameters, and line number navigation is now accurate. All feature dialogs are now non-modal and open at screen center.

Version 3.5.1 fixes bugs in the Dead Code Detector, Code Style Checker, and Empty Event Handler Detector. The field detection tools now correctly skip the implicit published section of forms (VCL components) and only check fields after an explicit private/protected keyword. The Empty Event Handler Detector now requires event suffixes at the end of method names and correctly detects case/try statements as non-empty. The DDevExtensions submenu has been reordered by workflow (dependency analysis → code quality → style/consistency).

Version 3.5 enhances the Dependency Viewer with conditional compilation support - reads project defines and evaluates `{$IFDEF}`, `{$IFNDEF}`, `{$IF Defined(...)}` blocks to exclude inactive code from analysis, eliminating false positive circular references in multi-app codebases with shared units.

Version 3.4.1 adds three new features: Interface/Implementation Section Toggle (Ctrl+Shift+Up/Down keyboard shortcut), Empty Event Handler Detector (finds event handlers with empty bodies), and DFM/PAS Consistency Checker (detects mismatches between DFM components and PAS field declarations).

Version 3.4 adds the Smart Uses Clause Manager - automatically analyzes which symbols from each unit are used in the interface vs implementation sections, then recommends or applies changes to move units to their optimal uses clause location.

Version 3.3.1 adds the Unreachable Code Detector - a new tool that finds code that can never execute, such as statements after Exit, Raise, Break, Continue, Halt, or Abort calls.

Version 3.3.0 enhances the Dependency Viewer with reverse dependency view ("Used By" mode), dependency depth indicators, improved circular reference analysis showing interface/implementation links with click-to-highlight and double-click-to-open functionality, and a new Impact Analysis panel that shows direct/transitive dependents with risk scoring when you select a unit.

Version 3.2 adds two Form Designer options to prevent PixelsPerInch and TextHeight properties from being saved to DFM files, eliminating phantom changes caused by different DPI settings and font rendering across developer machines.

Version 3.1 adds code metrics (LOC and Cyclomatic Complexity) to the Build Statistics feature, plus three new code quality tools: TODO/FIXME Aggregator, Code Style Checker, and Dead Code Detector.

Version 3.0 was set to clearly break from the old version 2.88. 

See `CHANGELOG.md` for the authoritative per-release detail.

### Version Number Interpretation

- **First digit** - Major re-write/update
- **Second digit** - Feature change (Add/Modify/Delete)
- **Third digit** - Bug fixes

> **Note:** DDevExtensions supports the 32-bit IDE (`bin\bds.exe`) for Delphi 10.2 – 13. The 64-bit IDE host (`bin64\bds.exe`) is supported and verified in the Delphi 13 RAD Studio personality; a Delphi 12 build (`DDevExtensionsD120x64.dll`) exists for the 12.2+ preview 64-bit IDE but is untested. A subset of features that depend on x86 asm / 5-byte JMP hooks or the IDE notifier are inactive on the 64-bit IDE; Help.md "64-bit IDE Host Notice" lists them.

## Supported Delphi Versions

> **Note (2026-11-09):** the shared code now uses inline variables, which need Delphi 10.3 or later, so the `D_D102` project (Delphi 10.2) can no longer compile it.  Only Delphi 13 is installed on the build machine; the `D_D103` to `D_D120` projects are kept but cannot be built or tested there.

- Delphi 10.2 Tokyo
- Delphi 10.3 Rio
- Delphi 10.4 Sydney
- Delphi 11.0 Alexandria
- Delphi 12.0 Athens (32-bit IDE; 64-bit IDE from 12.2, untested)
- Delphi 13.0 Florence (32-bit and 64-bit IDE)

For older Delphi versions (2009-10.1), see the original repository or DelphiPraxis fork.

## Releases

### Delphi 2009-10.2

Releases are available at https://www.idefixpack.de/ddev


## Compile

Open the appropriate `Code\DDevExtensions\D_Dxxx\DDevExtensions.groupproj` for your Delphi version and build all projects.

Or run `Code\DDevExtensions\build.bat`, which builds CompileInterceptor, the installer and every
supported Delphi version present on the machine. A version whose IDE is not installed is **skipped
with a notice** rather than failing the run, so the script works on a machine carrying a single
Delphi; the run ends with a count of what was built and what was skipped. Packaging needs 7-Zip and
is skipped if it is absent. Each version is built on the PATH the script started with ( its
`rsvars.bat` is applied fresh each time ), so several Delphi versions and a long PATH no longer stop
the run with "The input line is too long" ( fixed 2026-11-28, issue #1 ).

Every project is built for an explicitly named platform, so a `.dproj` left saved on the wrong one
cannot change what the script produces. Delphi 12 and 13 are built twice, because both ship a
64-bit IDE host - `DDevExtensionsD120.dll` / `DDevExtensionsD130.dll` for `bin\bds.exe`, and
`DDevExtensionsD120x64.dll` / `DDevExtensionsD130x64.dll` for `bin64\bds.exe`. RAD Studio 12.2 was
the release that added the 64-bit IDE, as an opt-in preview; on a 12.0 or 12.1 installation there is
no `bin64\bds.exe`, so the installer never offers that row and the extra DLL is simply unused.
Delphi 10.2-11 are 32-bit only. CompileInterceptor
is built for **both** bitnesses (`CompileInterceptorW.dll` and `CompileInterceptorWx64.dll`) because
it is loaded into the IDE process, and it is built **first**, since the `DDevExtensions` projects copy
it into `bin` from a pre-build event. `CompileInterceptor\build.bat` is a separate, obsolete script
hardcoded to Delphi 2009/2010 - it is not used and does not need to be run.

The installer is built for **Win32** on purpose: it reads the IDE's `RootDir` from
`HKLM\Software\Embarcadero\BDS\<n>`, which RAD Studio writes into the 32-bit registry view
(`WOW6432Node`), so a 64-bit build detects fewer IDEs.

The product version lives in `version.bat` as three fields (`majorversion`, `minorversion`,
`releaseversion`). `build.bat` generates `Source\version.inc` and `version.h` from them and compiles
`Version.rc` into `Version.res`, which is what the DLL reports — so **change the version in
`version.bat` and rebuild**, rather than editing the generated files. The script refuses to run if
`releaseversion` is unset.

The project group includes:
1. **CompileInterceptorW** - Compiler interceptor library (built first, Win32 and Win64)
2. **DDevExtensions** - Main extension DLL
3. **DDevExtensionsReg** - Installer application


## Dependencies

**To use it: RAD Studio, and nothing else.** The shipped DLL requires only the `rtl`, `vcl` and
`designide` packages. Everything it needs beyond the RTL and VCL is the IDE's own design-time API -
`ToolsAPI`, `PlatformAPI`, `PaletteAPI`, `StructureViewAPI`, `DesignIntf`, `DesignEditors` - which
ships with Delphi. There is no third-party library to install.

**To build the tests:** DUnitX (with `gllDUnitX\Source\Gll` for the leak-checking runner) and FastMM5.
None of these reach the product DLL.

**To package a release:** `build.bat` uses `brcc32` (ships with Delphi) and 7-Zip. 7-Zip is optional -
its absence skips packaging with a notice rather than failing the build.

### Not dependencies, despite appearances

Three conditional branches reference libraries that are **never compiled**, because the defines
guarding them are not set anywhere in this repository. Searching the source will find these names;
they are dormant, and the product does not need the libraries:

| Reference | Guarded by | In |
|---|---|---|
| `JclSimpleXml`, `JclStreams` (JEDI Code Library) | `{$IFDEF JEDI_XML}` | `Shared/Xml/SimpleXmlDoc.pas` |
| `SimpleRtl.Containers` | `{$IFDEF CMD_COMPILER}` | `Shared/ImportHooking.pas` |
| `Libc` | `{$IFDEF LINUX}` | `Shared/Xml/SimpleXmlDoc.pas` |

### Third-party code included

`Shared/ImportHooking.pas` is derived from **`JclPeImage.pas`** of the JEDI Code Library and is
covered by the **Mozilla Public License 1.1**, as its file header records. Initial developer Petr
Vones; see the header for the full contributor list. The code is vendored, not linked - the JCL
itself is not required to build or run DDevExtensions.

Each unit below keeps its original licence header.  All are vendored, not linked.  The DUnitX suite also uses EurekaLog's `EExtraExceptionInfo` unit; it is not in this repository ( EurekaLog's licence forbids distributing its source ) and is compiled from a licensed EurekaLog installation.

| Unit | Derived from | Original author(s) | Licence |
|---|---|---|---|
| `Shared/ImportHooking.pas` | `JclPeImage.pas`, [JEDI Code Library](https://github.com/project-jedi/jcl) | Petr Vones and the JCL contributors | MPL 1.1 |
| `Code/DDevExtensions/Source/OldPalette/ComponentPanel.pas` | `JvComponentPanel.pas` ( `TJvComponentPanel` ), [JEDI VCL](https://github.com/project-jedi/jvcl) | Andrei Prygounkov; contributor Andreas Hausladen | MPL 1.1 |
| `Shared/IDE/UnitVersionInfo.pas` | `unitVersionInfo.pas`, mrExperts | Miha Remec; contributors Collin Wilson, Primoz Gabrijelcic, Khaled Shagrouni, Eric Pascual, Larry Steeger | MPL 1.1 |
| `Code/DDevExtensions/Source/FormDesignerHelpers/RemovePixelsPerInchProperty.pas` | the [DelphiPraxis fork](https://github.com/DelphiPraxis/DDevExtensions) | Fred Schetterer | as the DelphiPraxis fork |

### Ideas credited

Some features re-implement an idea first published by another project.  No source from these
projects is included; the credit is for the idea.

| Feature | Inspired by | Author | Licence |
|---|---|---|---|
| Method Separators | [Tulip Method Separators](https://github.com/SamerAssil/Tulip_Method_Separators) | Samer Assil | MIT |
| External Mod Monitor | [VSoft.ExternalModDetector](https://github.com/VSoftTechnologies/VSoft.ExternalModDetector) | VSoft Technologies | Apache 2.0 |
| Window Size Guides ( Form Designer ) | XE Plus Pack's Resolution Selector | JED Software ( Jeremy North ) | Proprietary ( idea only ) |
| DFM parser's value scanner ( `gllDelphiDFMParser` ), `Tools/DfmNoiseMeasure` | [delphi-dfm-noise-filter](https://github.com/cesarliws/delphi-dfm-noise-filter) | Cesar Romero | MIT |


## How to install

Simply start the DDevExtensionsReg.exe.

This will copy files to $(APPDATA)\DDevExtensions and it registers the expert DLLs
in the registry.


## How to uninstall

Start the InstallDDevExtensions.exe and press the <Uninstall> button.


## Source Structure

```
DDevExtensions/
├── README.md                      # This file
├── CHANGELOG.md                   # Record of every change
├── CLAUDE.md                      # Instructions for Claude Code sessions
├── LICENSE                        # License file
├── Help.md                        # Help documentation
├── DDevExtensions_Map.html        # Interactive project dependency map (open in browser)
├── enhancements.txt               # Potential future enhancements
├── .gitignore                     # Git ignore rules
│
├── Code/DDevExtensions/           # Main extension project
│   ├── build.bat                  # Build script
│   ├── clean.bat                  # Clean script
│   ├── version.bat                # Version script
│   ├── Version.rc/.res            # Version resource
│   │
│   ├── Bin/                       # Build output
│   │   ├── DDevExtensionsD130.dll    # Extension DLL (Win32 IDE host)
│   │   ├── DDevExtensionsD130x64.dll # Extension DLL (Win64 IDE host, D13.1+)
│   │   ├── DDevExtensionsReg.exe     # Installer
│   │   ├── CompileInterceptorW.dll
│   │   ├── CompileInterceptorWx64.dll
│   │   └── Changes.txt               # Version history
│   │
│   ├── D_D102/                    # Delphi 10.2 Tokyo project
│   ├── D_D103/                    # Delphi 10.3 Rio project
│   ├── D_D104/                    # Delphi 10.4 Sydney project
│   ├── D_D110/                    # Delphi 11.0 Alexandria project
│   ├── D_D120/                    # Delphi 12.0 Athens project
│   ├── D_D130/                    # Delphi 13.0 Florence project
│   │   ├── DDevExtensions.dpr
│   │   ├── DDevExtensions.dproj
│   │   ├── DDevExtensions.groupproj
│   │   └── lib/                   # Compiled DCU files
│   │
│   ├── Doc/                       # Documentation
│   │   ├── Features.docx
│   │   └── StartParameters.txt
│   │
│   ├── Installer/                 # Installer project
│   │   ├── DDevExtensionsReg.dpr
│   │   ├── DDevExtensionsReg.dproj
│   │   └── Main.pas/.dfm
│   │
│   └── Source/                    # Main source code
│       ├── Main.pas               # Main plugin registration
│       ├── RegisterPlugins.pas    # Plugin registration
│       ├── FeatureSwitches.pas    # DDevExtensions.DisabledFeatures parsing (tested)
│       ├── PluginConfig.pas       # Configuration base class
│       ├── PluginConfigCore.pas   # Settings-file load retry, quarantine, atomic save (tested)
│       ├── AppConsts.pas          # Application constants
│       ├── ComponentManager.pas   # Component management
│       ├── CtrlUtils.pas          # Control utilities
│       ├── EditPopupCtrl.pas      # Edit popup control
│       ├── TaskbarIntf.pas        # Windows taskbar interface
│       ├── VirtTreeHandler.pas    # Virtual tree handler
│       ├── Splash.pas/.res        # Splash screen
│       ├── DtmImages.pas/.dfm     # Image data module
│       ├── FrmDDevExtOptions.pas  # Options dialog
│       ├── FrmeBase.pas/.dfm      # Base frame
│       ├── DelphiExtension.inc    # Compiler directives
│       ├── version.inc            # Version include
│       ├── Icon24x24.bmp          # Small icon
│       ├── Icon32x32.bmp          # Large icon
│       │
│       ├── CodeQualityAnalyzer/   # Code Quality Analyser
│       │   ├── CodeQualityAnalyzer.pas
│       │   ├── CodeQualityCore.pas   # RTL-only analysis core (tested)
│       │   ├── FrmCodeQualityAnalyzer.pas/.dfm
│       │   └── FrmeOptionPageCodeQuality.pas/.dfm
│       │
│       ├── CodeStyleChecker/      # Naming convention checker
│       │   ├── CodeStyleChecker.pas
│       │   ├── CodeStyleCore.pas     # RTL-only checks core (tested)
│       │   ├── FrmCodeStyleChecker.pas/.dfm
│       │   ├── FrmTypePrefixEditor.pas/.dfm  # Variable type prefix rule editor
│       │   └── FrmeOptionPageCodeStyle.pas/.dfm
│       │
│       ├── CompileBackup/         # Pre-compile file backup
│       │   └── FrmeOptionPageCompileBackup.pas/.dfm
│       │
│       ├── CompileProgress/       # Compile progress & Build Statistics
│       │   ├── CompileProgress.pas
│       │   ├── CompilerClearOtherStates.pas
│       │   ├── NativeProgressForm.pas
│       │   ├── UnitMetrics.pas    # LOC and complexity calculation
│       │   ├── FrmBuildStatistics.pas/.dfm
│       │   ├── FrmSwitchToModuleProject.pas/.dfm
│       │   └── FrmeOptionPageCompilerProgress.pas/.dfm
│       │
│       ├── ComponentSelector/     # Quick component search
│       │   ├── ComponentSelector.pas
│       │   └── FrmeOptionPageComponentSelector.pas/.dfm
│       │
│       ├── DeadCodeDetector/      # Unused code detection
│       │   ├── DeadCodeCore.pas   # RTL-only analysis core (tested)
│       │   ├── DeadCodeDetector.pas
│       │   ├── FrmDeadCodeDetector.pas/.dfm
│       │   └── FrmeOptionPageDeadCode.pas/.dfm
│       │
│       ├── Decirculariser/        # Circular unit reference ranking and dead-entry removal
│       │   ├── DecirculariserCore.pas  # RTL-only analysis core (tested)
│       │   ├── Decirculariser.pas
│       │   ├── IdeUnitSource.pas  # Reads a unit from its editor buffer or disk, never opens a module
│       │   ├── FrmDecirculariser.pas/.dfm
│       │   └── FrmeOptionPageDecirculariser.pas/.dfm
│       │
│       ├── DependencyViewer/      # Unit dependency visualization
│       │   ├── DependencyViewerCore.pas  # RTL-only scanner, cycles and layer rules (tested)
│       │   ├── DependencyViewer.pas
│       │   ├── FrmDependencyViewer.pas/.dfm
│       │   ├── FrmLayerConfig.pas/.dfm    # Layer configuration dialog
│       │   └── FrmeOptionPageDependencyViewer.pas/.dfm
│       │
│       ├── DSUFeatures/           # Extended IDE settings
│       │   ├── DSUFeatures.pas
│       │   ├── DisableAlphaSortClassCompletion.pas
│       │   ├── StrucViewSearch.pas
│       │   └── FrmeOptionPageDSUFeatures.pas/.dfm
│       │
│       ├── Editor/                # Editor enhancements
│       │   ├── CodeInsightHandling.pas
│       │   ├── DocModuleHandler.pas
│       │   ├── FocusEditor.pas
│       │   └── FrmReloadFiles.pas/.dfm
│       │
│       ├── ExternalModMonitor/    # Real-time external file change detection
│       │   ├── ExternalModMonitor.pas
│       │   └── FrmeOptionPageExternalModMonitor.pas/.dfm
│       │
│       ├── ExcelExport/           # Excel export functionality
│       │   └── FrmExcelExport.pas/.dfm
│       │
│       ├── FileCleaner/           # Auto-remove unnecessary files
│       │   └── FrmeOptionPageFileCleaner.pas/.dfm
│       │
│       ├── FileSelector/          # File selector dialog
│       │   └── FrmFileSelector.pas/.dfm
│       │
│       ├── FormDesignerHelpers/   # Form designer enhancements
│       │   ├── LabelMarginHelper.pas
│       │   ├── RemoveExplicitProperty.pas
│       │   ├── RemovePixelsPerInchProperty.pas
│       │   ├── RemoveTextHeightProperty.pas
│       │   └── FrmeOptionPageFormDesigner.pas/.dfm
│       │
│       ├── IDEMenuHandler/        # IDE menu handling
│       │   └── IDEMenuHandler.pas
│       │
│       ├── Images/                # Image resources
│       │   ├── DDevExtensionsLogo.bmp/.svg
│       │   └── (other icons and images)
│       │
│       ├── Keybindings/           # Enhanced keyboard shortcuts
│       │   └── FrmeOptionPageKeybindings.pas/.dfm
│       │
│       ├── LibraryPathSorter/     # IDE path management
│       │   ├── LibraryPathSorter.pas
│       │   ├── LibraryPathBackups.pas  # Shared backup history, LibraryPathBackups<ver>.v2.xml (tested)
│       │   └── FrmLibraryPathSorter.pas/.dfm
│       │
│       ├── MethodSeparators/      # Editor lines above routines
│       │   ├── MethodSeparatorsCore.pas  # RTL-only scan (tested)
│       │   ├── MethodSeparators.pas
│       │   └── FrmeOptionPageMethodSeparators.pas/.dfm
│       │
│       ├── OldPalette/            # Old-style component palette
│       │   ├── ComponentPanel.pas/.res
│       │   ├── OldPalette.pas/.dfm
│       │   └── FrmeOptionPageOldPalette.pas/.dfm
│       │
│       ├── PathCompactor/         # IDE Path Compactor
│       │   ├── PathCompactorCore.pas  # RTL-only compaction logic (tested)
│       │   ├── PathCompactorEnvVars.pas
│       │   ├── PathCompactor.pas
│       │   └── FrmPathCompactor.pas/.dfm
│       │
│       ├── ParallelBuild/         # Parallel Build All
│       │   ├── ParallelBuildCore.pas    # RTL-only plan, schedule, command lines, output parsing (tested)
│       │   ├── ParallelBuildRunner.pas  # Process capture, co-ordinator thread, MSBuild + ecc32 action (tested)
│       │   ├── ParallelBuild.pas        # Build All hook, progress window, Messages view
│       │   └── FrmeOptionPageParallelBuild.pas/.dfm
│       │
│       ├── ProjectGroupSorter/    # Sort Projects in Group
│       │   ├── ProjectGroupSorterCore.pas  # RTL-only .groupproj sort (tested)
│       │   └── ProjectGroupSorter.pas
│       │
│       ├── ProjectSettings/       # Set Versioninfo dialog (the settings manager was removed in 3.24.16)
│       │   └── FrmProjectSettingsSetVersioninfo.pas/.dfm
│       │
│       ├── StartParameterManager/ # Start parameter management
│       │   ├── StartParameterClasses.pas
│       │   ├── StartParameterCtrl.pas
│       │   └── StartParameterManagerReg.pas
│       │
│       ├── StartParameterTeam/    # Team start parameters
│       │   └── FrmeOptionPageStartParameterTeam.pas/.dfm
│       │
│       ├── TodoAggregator/        # TODO/FIXME comment scanner
│       │   ├── TodoAggregatorCore.pas  # RTL-only tag recognition (tested)
│       │   ├── TodoAggregator.pas
│       │   ├── FrmTodoAggregator.pas/.dfm
│       │   └── FrmeOptionPageTodoAggregator.pas/.dfm
│       │
│       ├── UnitSelector/          # Find Unit / Use Unit dialog
│       │   └── FrmeOptionPageUnitSelector.pas/.dfm
│       │
│       ├── UnreachableCodeDetector/  # Unreachable code detection
│       │   ├── UnreachableCodeCore.pas  # RTL-only scanner (tested)
│       │   ├── UnreachableCodeDetector.pas
│       │   ├── FrmUnreachableCodeDetector.pas/.dfm
│       │   └── FrmeOptionPageUnreachableCode.pas/.dfm
│       │
│       ├── UsesClauseManager/     # Smart uses clause optimization
│       │   ├── UsesClauseManagerCore.pas  # RTL-only analysis core (tested)
│       │   ├── UsesClauseManager.pas
│       │   ├── FrmUsesClauseManager.pas/.dfm
│       │   └── FrmeOptionPageUsesClause.pas/.dfm
│       │
│       ├── EmptyEventHandlerDetector/  # Empty event handler detection
│       │   ├── EmptyEventHandlerDetector.pas
│       │   ├── FrmEmptyEventHandlerDetector.pas/.dfm
│       │   └── FrmeOptionPageEmptyHandler.pas/.dfm
│       │
│       ├── DfmLinkGuard/          # Warns when a save drops a link to another module
│       │   ├── DfmLinkGuardCore.pas  # RTL-only decision (tested)
│       │   ├── DfmLinkGuard.pas
│       │   └── FrmeOptionPageDfmLinkGuard.pas/.dfm
│       │
│       ├── DfmPasConsistency/     # DFM/PAS consistency checking
│       │   ├── DfmPasConsistencyCore.pas  # RTL-only comparison (tested)
│       │   ├── DfmPasConsistency.pas
│       │   ├── FrmDfmPasConsistency.pas/.dfm
│       │   └── FrmeOptionPageDfmPas.pas/.dfm
│       │
│       └── UnusedUnitDetector/    # Unused unit detection
│           ├── UnusedUnitCore.pas # RTL-only analysis core (tested)
│           ├── UnusedUnitDetector.pas
│           ├── FrmUnusedUnitDetector.pas/.dfm
│           └── FrmeOptionPageUnusedUnitDetector.pas/.dfm
│
├── CompileInterceptor/            # Compiler interceptor library
│   ├── build.bat
│   ├── buildAnsi.bat
│   ├── Bin/                       # Build output
│   │   ├── CompileInterceptor.dll
│   │   ├── CompileInterceptorW.dll
│   │   └── CompileInterceptorWx64.dll
│   ├── Example/                   # Example project
│   │   └── ExampleCompileInterceptor.dpr
│   ├── lib/                       # Compiled DCU files
│   └── Source/
│       ├── CompileInterceptorW.dpr/.dproj
│       ├── CompilerHooks.pas
│       ├── FileStreams.pas
│       ├── IdeDllNames.pas
│       ├── InterceptDispatch.pas  # Interceptor registry and dispatch (tested)
│       ├── InterceptImpl.pas
│       ├── InterceptIntf.pas
│       ├── InterceptLoader.pas
│       └── ToolsAPIIntf.pas
│
├── Shared/                        # Shared utilities
│   ├── FileWatcher.pas            # ReadDirectoryChangesW wrapper for file monitoring
│   ├── Hooking.pas
│   ├── ImportHooking.pas
│   │
│   ├── IDE/                       # IDE utilities
│   │   ├── DirMacros.pas          # $(Name) expansion, IDE-free (tested)
│   │   ├── FrmBase.pas/.dfm
│   │   ├── HtHint.pas
│   │   ├── IDEHashLists.pas       # String hash lists (Pascal, Win64-safe; tested)
│   │   ├── IDEHooks.pas
│   │   ├── IDENotifiers.pas
│   │   ├── IDEUtils.pas
│   │   ├── ModuleData.pas
│   │   ├── ProjectData.pas
│   │   ├── ProjectResource.pas
│   │   ├── ToolsAPIHelpers.pas
│   │   ├── UnitVersionInfo.pas
│   │   ├── VersionInfoKeys.pas    # VerInfo_Keys split and join (tested)
│   │   └── Options/
│   │       ├── FrmOptions.pas/.dfm
│   │       └── FrmTreePages.pas/.dfm
│   │
│   ├── PascalParser/              # Pascal lexer/parser
│   │   ├── DelphiDesignerParser.pas
│   │   ├── DelphiExpr.pas
│   │   ├── DelphiLexer.pas
│   │   ├── DelphiParserContainers.pas
│   │   ├── DelphiPreproc.pas
│   │   ├── ProjectSources.pas     # A project's units from editor buffers or disk, for the detectors
│   │   ├── gllDelphiDFMParser.pas # Lossless DFM parser (tested; used by the DFM Link Guard and Tools/DfmNoiseMeasure)
│   │   └── gllDfmCompare.pas      # Compares two DFM texts component by component (tested; same users)
│   │
│   └── Xml/                       # XML utilities
│       ├── SimpleXmlDoc.pas
│       ├── SimpleXmlImport.pas
│       └── SimpleXmlIntf.pas
│
└── Tools/                         # Additional tools
    ├── CheckIdeImports/           # Check-IdeImports.py, run by hand after every RAD Studio update: does each Bin DLL's IDE package import still exist?
    ├── DfmNoiseMeasure/           # Console tool, run by hand: measures the IDE noise in saved .dfm files and checks the links between modules (Check-DfmLinks.ps1; Help.md, Findings-*.md)
    └── LinkMapFile/
        └── ReadMe.md
```

### Key Files

| File | Purpose |
|------|---------|
| `Code/.../Source/Main.pas` | Registers all plugins with the IDE |
| `Code/.../Source/PluginConfig.pas` | Base class for plugin settings (XML storage) |
| `Code/.../Source/RegisterPlugins.pas` | Plugin registration logic |
| `Shared/PascalParser/DelphiLexer.pas` | Tokenizes Pascal source code |
| `Shared/PascalParser/DelphiDesignerParser.pas` | Extracts class/method structure |
| `Code/.../Source/CompileProgress/UnitMetrics.pas` | Calculates LOC and cyclomatic complexity |
| `Shared/IDE/ToolsAPIHelpers.pas` | Tools API helper functions |
| `Shared/IDE/Options/FrmTreePages.pas` | Options dialog framework |

### Adding a New Feature

1. Create a new folder under `Source/`
2. Create the plugin unit (use existing plugins as templates)
3. Create form/options page if needed
4. Register in `Main.pas` via `RegisterLateLoader`
5. Add units to all D_Dxxx project files


## Menu Structure

All DDevExtensions tools are organized under a single submenu in the Tools menu:

```
Tools
  └── DDevExtensions
        ├── Options...
        ├── ─────────────
        ├── Dependency Viewer...
        ├── Code Quality Analyser...
        ├── Unused Unit Detector...
        ├── Dead Code Detector...
        ├── Unreachable Code Detector...
        ├── Empty Event Handler Detector...
        ├── Uses Clause Manager...
        ├── Decirculariser...
        ├── DFM/PAS Consistency...
        ├── Code Style Checker...
        ├── TODO/FIXME Aggregator...
        ├── ─────────────
        └── About...
  ├── IDE Path Sorter...       (new in 3.9.0 - moved from DDevExtensions submenu)
  ├── Sort Projects in Group...  (directly below IDE Path Sorter)
  ├── IDE Path Compactor...
  └── Build Statistics...      (at the end of the Tools menu, when enabled; hidden on the 64-bit IDE)
```

The submenu order is the order `RegisterPlugins.pas` registers the analysis tools; Help.md "DDevExtensions Menu Structure" gives the detail.

![Tools Menu Structure](Code/DDevExtensions/Doc/ToolsMenu.jpg)

This keeps all DDevExtensions functionality in one convenient location, with the IDE Path Sorter positioned as a general IDE tool in the main Tools menu.

## Features

### Editor

**Disable Source Formatter hotkey** (default: off)
Prevents the IDE's source formatter from being triggered accidentally. Useful if you prefer manual formatting or use a different formatting tool.

**Editor tab double click action** (default: zoom)
Configures what happens when you double-click an editor tab. Options include zooming the editor to full screen or super-zoom mode for distraction-free coding.

**Parallel Build All** (default: on; **tested on Delphi 13 only**) - **New in 3.25.16**
Makes the IDE's Build All Projects, and Build All on the group's right-click menu in the Project Manager, build a project group's projects several at a time (eight by default), each in its own MSBuild process.  A progress window lists each project's state and time and stays open at the end.  Packages go first and in dependency order; a failed project stops only its dependents.  Runs EurekaLog (`ecc32`) on a Release build of a project with a `.eof`.  Switch it off in Options > DDevExtensions > Parallel Build All to get the IDE's own build.  **Version caveat:** proven in the Delphi 13 IDE, 64-bit and 32-bit; in Delphi 10.3 to 12 it has never been compiled or run; 10.2 and earlier are not supported.  See "Delphi Version Support" under Parallel Build All in `Help.md`.

**Method Separators** (default: on, Delphi 11+; tested on 13) - **New in 3.23.15**
Draws a faint line above each top-level routine, class / record / interface declaration and `initialization` / `finalization` section, so long units are easier to scan.  Documentation comments directly above a routine stay below its line.  Line style, a custom colour and the kinds of block separated are set in Options > DDevExtensions > Method Separators.  Idea from [Tulip Method Separators](https://github.com/SamerAssil/Tulip_Method_Separators) by Samer Assil.

**Structure View Search** (default: no hotkey)
Adds a search box to the Structure View panel, allowing you to quickly filter and find methods, properties, and other elements in large units. Assign a hotkey for quick access.

**Enhanced Key Bindings** (default: on)
Provides additional keyboard shortcuts and improved cursor navigation:
- Tab key indents selected lines
- Extended Home key behavior (toggle between start of text and start of line)
- Improved Ctrl+Left/Right word navigation
- Alt+Up/Down to move lines or blocks of code
- Ctrl+Click on identifier to find declaration
- **New in 3.4.1** - Ctrl+Shift+Up/Down to toggle between interface and implementation sections

**Replace Open File At Cursor** (default: off)
Replaces the default "Open File At Cursor" behavior with an enhanced version that provides better file resolution and search capabilities.

### Form Designer

**Set TLabel.Margins.Bottom to zero** (default: on)
Automatically sets the bottom margin of TLabel components to zero when created in the form designer. Prevents unwanted spacing issues in form layouts.

**New in 3.26.18 - DFM Link Guard** (default: on)
Compares a form's `.dfm` before and after every save and warns, on the "DFM Link Guard" tab of the Messages pane, when the save removed a link to another module's component ( `DataSource = dmMain.dsCustomers` ) that still exists.  The IDE drops such links when the other module is not loaded at the save.  A link removed while its module is open ( a deliberate edit ), whose component was deleted, or that moved to another property, is not reported.  Warns only; it never changes a file.

**Remove Explicit\* properties** (default: off)
Prevents ExplicitLeft, ExplicitTop, ExplicitWidth, and ExplicitHeight properties from being saved to DFM files. Reduces form file clutter and avoids merge conflicts in version control.

**New in 3.2 - Remove PixelsPerInch property** (default: off)
Prevents the PixelsPerInch property from being saved to DFM files. Eliminates DPI-related phantom changes when developers with different monitor configurations open the same form.

**New in 3.2 - Remove TextHeight property** (default: off)
Prevents the TextHeight property from being saved to DFM files. Eliminates font-rendering related phantom changes across different machines.

### Component Palette

**Component Selector** (default: off, no hotkey)
Provides a searchable popup dialog for quickly finding and selecting components. Faster than scrolling through the component palette, especially when you know the component name.

### Compiler/Build

**Auto-save editor files after successful compile** (default: off)
Automatically saves all modified editor files after a successful compilation. Ensures your source files are always saved when the build succeeds.

**Switch project to current file's project** (default: on)
When compiling a file that belongs to a different project than the active one, prompts you to switch to that project first. Prevents accidentally compiling with wrong project settings.

**Compile Progress improvements**
Adds a progress bar to the compile dialog and shows compilation progress in the Windows taskbar. Provides visual feedback during long compilations.

**Release compiler unit cache before compiling** (default: off)
Clears the compiler's internal unit cache before each build. Can help resolve rare caching issues at the cost of slightly longer compile times. A "High" option releases even more aggressively.

**File Cleaner** (default: on)
Automatically removes unnecessary files after saving, such as .ddp files and empty Model/History folders. Keeps your project directories clean.  Removing empty Model folders defaults to off since 3.24.16, as an empty Model folder is usually deliberate.

**Compile Backup** (default: on)
Creates backup copies of files before compilation. Provides a safety net in case compilation modifies files unexpectedly.

**New in 3.0 - Build Time Statistics** (default: off)
Tracks how long each unit takes to compile and displays the results in a sortable list. Helps identify slow-compiling units and optimize build times. Features include:
- Per-unit compile time tracking in milliseconds
- **New in 3.1** - Lines of Code (LOC) per unit
- **New in 3.1** - Cyclomatic Complexity per unit (measures code complexity based on decision points)
- Sortable columns (unit name, duration, LOC, complexity, file path)
- Summary statistics: total units, total LOC, average complexity
- Double-click to open unit in editor
- Export to CSV for further analysis
- Copy selected entries to clipboard
- **New in 3.7.0** - Style Issues tab: Shows all Code Style Checker violations from the last compile when "Run style check after compile" is enabled
- **New in 3.7.0** - Style Issues features: Category filter (Naming Convention vs Anti-Pattern), sortable columns, double-click navigation, export to CSV, copy to clipboard
Access via Tools → "Build Statistics..." when enabled. Can also auto-show after each compile.  Not available on the 64-bit IDE, where the compile notifier and interceptor it relies on are not registered: the menu item is hidden and the Compilation options page is disabled there with a hint.

### Project Manager

**Show project for active file in Project Manager** (default: on)
Highlights and expands the project node in Project Manager that contains the currently active editor file. Makes it easier to locate files in large project groups.

**Set Project Versioninfo dialog**
Provides a dialog to set version information across multiple projects in a project group simultaneously. Useful for coordinating version numbers across related projects.  Each version part accepts 0 to 65535, and the final values, resets and increments included, are checked before anything is written.  Each Apply writes only its own field, to every build configuration ( every platform, or the active one ) whose value differs; the others keep their own values.  Increment adds to each configuration's own numbers, so a Release build number goes up from Release's value, not the active configuration's.

**Project Start Parameters** (default: off)
Allows you to define and manage multiple sets of command-line parameters for running your application. Quickly switch between different debug configurations.

### IDE

**Disable Package Cache** (default: off)
Disables the IDE's package caching mechanism. Can help resolve issues with packages not being reloaded properly after changes.

**Find Unit/Use Unit replacement dialog** (default: on)
Replaces the standard Find Unit and Use Unit dialogs with an enhanced version featuring better search, filtering, and file preview capabilities.

**Improved reload changed files dialog**
Enhances the dialog that appears when external file changes are detected. Provides better information and more control over how changed files are handled.

**New in 3.12.4 - External Mod Monitor** (default: on)
Monitors project directories in real-time for externally modified files and silently refreshes them in the IDE. Unlike the standard IDE behaviour (which only detects changes on focus), this feature uses the Windows `ReadDirectoryChangesW` API to detect changes immediately. Features include:

- Real-time directory monitoring with no external dependencies
- Silent auto-refresh via `IOTAModule.Refresh` — no dialog interruption
- 200ms debounce to prevent reload storms during batch operations (e.g., git checkout)
- Automatically suppresses monitoring during compilation
- Never overwrites files with unsaved editor changes
- Configurable monitored extensions (default: `.pas`, `.inc`, `.dfm`, `.dproj`, `.dpk`)
- Configurable debounce interval
- Reference-counted directory watches (shared across multiple open projects)
- Can be disabled via Options if Embarcadero fixes the IDE's own detection
- **New in 3.13.4** - Windows balloon notification showing which files were refreshed (configurable)
- **Changed in 3.24.16** - Watches the folder of every unit (each folder once, however many projects share it), not only the project folder; re-syncs with the open projects every 5 seconds; ignores the IDE's own saves; checks every module editor, not only source editors, before refreshing.  On the 64-bit IDE newly opened projects are picked up within a few seconds, and files changed during a compile are not held back until it ends (an option hint says so).

Configure via Tools → DDevExtensions → Options → External Mod Monitor.

**Show all inheritable modules** (default: off)
Shows all available forms and data modules in the inheritance dialog, not just those from the current project. Useful when inheriting from forms in packages.

**Kill all dexplore.exe when closing the IDE** (default: on)
Automatically terminates any running instances of the Document Explorer (dexplore.exe) when the IDE closes. Prevents orphaned help viewer processes.

**New in 3.0 - Dependency Viewer** (default: off)
Shows a visual tree of unit dependencies within your project. Helps developers understand code structure and identify potential issues. Features include:

- Tree view of all project units with their dependencies
- Separate display of interface and implementation uses clauses
- **New in 3.3.0** - "Uses" / "Used By" view modes - toggle between forward dependencies and reverse dependencies ("what units use this unit?")
- **New in 3.3.0** - Dependency depth indicator - shows how deep each unit sits in the dependency chain (e.g., `[0]` = no project dependencies, `[3]` = depends on units at depth 2)
- Circular reference detection with visual indicators
- **New in 3.3.0** - Units in any circular reference marked with `(!)` prefix in the tree (e.g., `(!) [1] ReportsFrm`)
- **New in 3.3.0** - Enhanced circular reference display showing which uses clause causes each link (`-[I]->` for interface, `-[impl]->` for implementation)
- **New in 3.3.0** - Color-coded circular reference count (green=none, orange=10-99, red=100+)
- **New in 3.3.0** - Click a circular reference to mark those specific cycle members with `>>> <<<` in the tree
- **New in 3.3.0** - Double-click a circular reference to open the first unit in the editor
- **New in 3.3.0** - Auto-sizing tree panel based on longest unit name
- **New in 3.5** - Conditional compilation support - reads project defines and evaluates `{$IFDEF}`, `{$IFNDEF}`, `{$IF Defined(...)}` blocks to exclude inactive code from analysis, eliminating false positive circular references
- **New in 3.3.0** - Impact Analysis panel - select any unit to see:
  - Direct dependents count (units that directly use the selected unit)
  - Transitive dependents count (all units affected, including indirect dependencies)
  - Risk level indicator (Safe/Low/Medium/High) with color-coded visual
- **New in 3.6.0** - Export Circular References: Export all detected circular references to CSV or TXT files for external analysis. CSV format includes unit chains with uses clause types; TXT format provides human-readable reports with detailed chain descriptions.
- **New in 3.6.0** - Layer Violation Detection: Define architectural layers (UI, Business, DataAccess, Core) using unit name patterns with wildcards (* and ?). Configure allowed dependencies between layers in a visual matrix. Detect and report violations where units depend on layers they shouldn't access. Features include:
  - Configurable layers via "Layers..." button
  - Pattern-based unit assignment (e.g., `*Frm` matches all form units)
  - Visual dependency matrix with checkbox rules
  - "Check Layers" analyzes project against rules
  - Color-coded violation count (green=none, orange=10-49, red=50+)
  - Double-click violation to navigate to source unit
  - Export violations to CSV or TXT
  - Default configuration for typical Delphi architecture included
- Double-click tree nodes to open unit in editor
- Expand/collapse for navigation

Access via Tools → DDevExtensions → "Dependency Viewer..." when enabled.

**New in 3.0 - Unused Unit Detector** (default: off)
Scans your project for units in uses clauses that aren't actually referenced in code. Helps reduce compile times and clean up unnecessary dependencies. Features include:

- Detects unused units in both interface and implementation sections
- **Rewritten in 3.24.16 to err on "used"** (before that it never reported anything): only units whose source it can find are judged; never a unit with initialization/finalization (or a `begin..end.` block), a class constructor/destructor, `Register`, a class/record helper, an operator, an interface-section include or a linked `{$R}`/`{$L}` file, nor an entry inside `{$IF*}`; a unit is reported only when none of its declarations appears in the code or the form
- Cannot detect a unit needed only so that an inline routine can expand (removing it gives hint H2443); the results and the options page say so
- Shows source file, unused unit name, section, and line number
- Double-click to navigate directly to the uses clause
- Right-click → "Add to Ignore List" to exclude false positives (e.g., component registration units)
- Ignore list also configurable via DDevExtensions Options
- Export results to CSV or copy to clipboard
Access via Tools → DDevExtensions → "Unused Unit Detector..." when enabled.

**New in 3.1 - TODO/FIXME Aggregator** (default: on)
Scans your project for TODO, FIXME, HACK, BUG, NOTE, and other comment markers and displays them in a centralized list. Features include:

- Detects common patterns: TODO, FIXME, HACK, BUG, NOTE, XXX
- Parses optional priority: TODO(high):, FIXME(low):
- Filter by category and priority
- Sortable columns (unit, category, priority, line, text)
- Double-click to navigate to source line
- Export to CSV or copy to clipboard
- Configurable patterns via DDevExtensions Options
Access via Tools → DDevExtensions → "TODO/FIXME Aggregator..." when enabled.

**New in 3.1 - Code Style Checker** (default: on)
Checks your code for Delphi naming convention compliance and common anti-patterns. Features include:

**Naming Convention Rules:**
- Type names should start with T (e.g., TMyClass)
- Interface names should start with I (e.g., IMyInterface)
- Field names should start with F (e.g., FMyField)
- Exception types should start with E (e.g., EMyError)
- Pointer types should start with P (e.g., PMyRecord)
- Parameter names should start with A (optional, off by default)
- **New in 3.6.0** - Variable Type Prefix Rules: Additional check for variable names against custom type-to-prefix mappings (e.g., String=s, Integer=i, Boolean=l). Supports `array of X` syntax. Includes conflict detection when rule patterns overlap.
- **New in 3.6.0** - Unit Scope Names: Flags uses clauses missing scope prefixes (e.g., `SysUtils` should be `System.SysUtils`).

**New in 3.7.0 - Anti-Pattern Detection:**
- Empty Finally Blocks: Detects `finally` blocks with no statements
- Nested With Statements: Detects `with` statements nested more than one level deep
- Deep Nesting: Detects control flow nesting exceeding a configurable depth (default: 4 levels)
- Long Methods: Detects methods exceeding a configurable line count (default: 100 lines)
- Long Parameter Lists: Detects methods with too many parameters (default: 6)

**Results Features:**
- Filter by rule type, category (Naming Convention vs Anti-Pattern), and severity
- Double-click to navigate to source
- Export to CSV or copy to clipboard
- Enable/disable individual rules via DDevExtensions Options
Access via Tools → DDevExtensions → "Code Style Checker..." when enabled.

**New in 3.1 - Dead Code Detector** (default: on)
Detects procedures, functions, and fields that are never referenced in your project. Features include:

- Detects unused procedures and functions, including methods (since 3.24.16)
- Detects unused private and protected fields
- Automatically ignores: virtual/override methods, constructors/destructors, event handlers, published members, message handlers and members carrying an attribute (used through RTTI)
- When a project file cannot be read, reports only private and unit-local symbols, which nothing outside the unit can use
- Filter by element type (Procedure, Function, Field) and scope
- Wildcard ignore patterns (e.g., *Click, Get*)
- Double-click to navigate to source
- Right-click → "Add to Ignore List" for false positives
- Export to CSV or copy to clipboard
Access via Tools → DDevExtensions → "Dead Code Detector..." when enabled.

**New in 3.3.1 - Unreachable Code Detector** (default: on)
Finds code that can never execute because it follows a statement that always exits the current scope. Features include:

- Detects code after Exit, Raise, Break, Continue, Halt, and Abort calls
- Smart detection: ignores conditional terminators (e.g., `if X then Exit;` - the code after is reachable)
- Case statement aware: recognizes terminators inside case branches (e.g., `0: Exit;` followed by `1: ...`)
- Handles variables named after keywords (e.g., `Continue := False;` is recognized as an assignment)
- Properly skips string literals including Delphi 12+ triple-quoted multi-line strings
- Conditional compilation aware: reads the active configuration's project defines plus the compiler's predefined symbols (such as `MSWINDOWS`) and correctly handles `{$IFDEF}`, `{$IFNDEF}`, `{$IF}`, `{$ELSEIF}` and `{$ELSE}` blocks
- Shows the project name being scanned
- Shows the reason why the code is unreachable
- Filter by reason type (After Exit, After Raise, After Break, etc.)
- Double-click to navigate to the unreachable line
- Export to CSV or copy to clipboard

**Known Limitations:**
- Complex `{$IF}` expressions (e.g., with `and`/`or` operators) cannot be fully evaluated and the block is skipped
- Assembly blocks with embedded jumps are not analyzed
- Only scans the implementation section (interface section is skipped)

**Note:** This is a static analysis tool and may not catch all cases. Results should always be manually verified before making code changes.

Access via Tools → DDevExtensions → "Unreachable Code Detector..." when enabled.

**New in 3.4 - Uses Clause Manager** (default: on)
Automatically analyzes which symbols from each unit are used in the interface vs implementation sections, then recommends moving units to their optimal uses clause location. Features include:

- Build exports database from project search paths (shows unit count when complete)
- Analyze current unit's identifier usage in interface and implementation sections
- Recommend optimal uses clause placement for each unit
- Show which identifiers from each unit are used and where
- Apply changes with full undo support (Ctrl+Z)
- **Since 3.24.16, edits entry by entry**: moves are planned against the editor's current text, re-analysed before applying, and written as one undoable edit of the clause bytes only, so `{$IFDEF}` blocks, comments and `in '...'` paths survive; a clause shape it cannot edit safely is refused with the reason
- **Right-click "Move to Recommended Section"** to move selected unit(s) individually
- RTL/VCL priority for ambiguous identifiers (when same identifier is exported by multiple units)
- Export results to CSV or copy to clipboard
- Double-click to navigate to source

**How it works:**
1. Click "Build Database" to scan all units in the project's search path and build an exports database
2. Click "Analyse Unit" to analyse the current file's identifier usage
3. Review the recommendations showing which units should move between uses clauses
4. Click "Apply Changes" to automatically reorganize the uses clauses

**Decision Logic:**
- A unit should be in the **interface** uses clause if ANY of its identifiers appear in the interface section
- A unit should be in the **implementation** uses clause if ALL of its identifiers appear only in the implementation section
- When an identifier is exported by multiple units, RTL/VCL units take priority

**Known Limitations:**
- Ambiguous identifiers may not always be resolved correctly without type information
- Implicit uses (System unit) are not analyzed
- Generic type parameters require full analysis
- First database build is slow (subsequent analyses are fast)

Access via Tools → DDevExtensions → "Uses Clause Manager..." when enabled.

**New in 3.8.0 - IDE Path Sorter** (default: on)
Provides a tool to manage and organize Delphi IDE paths with backup/restore capability. Features include:

- **Dual-panel interface**: Left panel shows original paths (read-only), right panel is editable working area
- **All path types supported**: Library Path, Browsing Path, Debug DCU Path, HPP Output Directory, Namespace Prefixes, Package DCP Output, Package DPL Output, Translated Debug Library Path, Translated Library Path, Translated Resource Path
- **All platforms**: Win32, Win64, and any other platforms configured in the IDE
- **New in 3.13.4** - Platform category filter checkboxes (All, Windows, Android, iOS, ARM, macOS, Linux) with persistent state
- **Sort alphabetically**: One-click alphabetical sorting of paths
- **Manual reordering**: Move entries up/down/top/bottom using buttons or drag-and-drop
- **Delete entries**: Right-click any entry and select "Delete Entry" to remove it
- **Duplicate detection**: Duplicate paths highlighted in red bold text for easy identification
- **Cross-panel highlighting**: Click an entry in working panel to highlight all matching entries in original panel (confirms duplicates existed in original)
- **Automatic backup**: Creates backup before applying changes (configurable)
- **Backup history**: View, restore, or delete previous backups
- **Manual backup**: Create named backups at any time
- **New in 3.9.0** - Path counts displayed in panel labels
- **New in 3.9.0** - Deleted entry counter with mismatch warning
- **New in 3.9.0** - Missing path highlighting (pink background, maroon text)
- **New in 3.9.0** - "Show Missing Paths..." context menu on original panel
- **New in 3.9.0** - Resizable Original Panel via horizontal splitter
- **New in 3.9.0** - Form position, size, and panel width preserved between sessions
- **New in 3.9.1** - Reminder dialog shown when closing after changes applied

**Important Notes:**
- Path order affects unit resolution - the first matching unit found wins
- Always review changes before applying, especially for Library Path
- Backups are stored in `%APPDATA%\DDevExtensions\LibraryPathBackups<DelphiVersion>.v2.xml` (since 3.24.16; the old `LibraryPathBackups<DelphiVersion>.xml` is imported once, read only, and left for older builds), shared with the IDE Path Compactor
- **For the sorted/reworked paths to take effect, you must close and reopen Delphi**

Access via Tools → "IDE Path Sorter..." (below Build Tools...) when enabled.

**New in 3.4.1 - Empty Event Handler Detector** (default: on)
Finds event handlers that have empty bodies (just begin/end with no code). These are typically leftover from double-clicking components in the form designer. Features include:

- Detects common event handler patterns (OnClick, OnChange, OnCreate, etc.)
- Shows class name, method name, and line number
- Double-click to navigate to source
- **Non-modal dialog**: Stays open while you work in the IDE; clears results when closed
- Export to CSV or copy to clipboard

Access via Tools → DDevExtensions → "Empty Event Handler Detector..." when enabled.

**New in 3.4.1 - DFM/PAS Consistency Checker** (default: on)
Detects inconsistencies between DFM files and their corresponding PAS file field declarations. Catches bugs that can occur after renaming or refactoring. Features include:

- **Missing in PAS**: Component exists in DFM but field is not declared in the form class
- **Missing in DFM**: Field declared in PAS but no corresponding component in DFM (orphaned declaration)
- **Type Mismatch**: Component exists in both but types differ (e.g., TButton in DFM, TLabel in PAS)
- Shows PAS Type/Line and DFM Type/Line for precise navigation (line columns centered)
- **Filter by control type**: Focus on Input Controls (TEdit, TComboBox, TButton - likely need attention) or Passive Controls (TLabel, TPanel - usually safe to ignore)
- Double-click navigation: Opens form designer and selects the component (Missing in PAS) or navigates to PAS declaration (Missing in DFM, Type Mismatch)
- **Non-modal dialog**: Stays open while you work in the IDE; clears results when closed
- Export to CSV or copy to clipboard

**Note:** "Missing in DFM" intelligently filters out:
- Non-component types (TStringList, TList, TBitmap, TThread, etc.)
- Method parameters (correctly skips procedure/function parameter declarations)
- State/activity types (TGridDrawState, TCloseAction, etc.)
- Abstract base classes used as variables (TDataSet, TComponent, TControl)

Not all "Missing in PAS" findings indicate problems - passive controls (TLabel, TPanel) often don't need declarations as they're purely visual.

Access via Tools → DDevExtensions → "DFM/PAS Consistency..." when enabled.

### Debugger

**Don't break when starting spawned processes** (default: off)
Prevents the debugger from breaking into newly spawned child processes. Useful when debugging applications that launch other executables.

**Show confirmation dialog for Ctrl+F1 while debugging** (default: on)
Shows a confirmation prompt before opening context-sensitive help (Ctrl+F1) during a debug session. Prevents accidentally interrupting debugging to view help.

---

*Version: 3.25.17 – 13 November 2026*
