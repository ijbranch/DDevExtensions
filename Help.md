# DDevExtensions Help Guide

Version 3.26.27 | Comprehensive Feature Reference

---

## Table of Contents

1. [Quick Reference](#quick-reference)
2. [Getting Started](#getting-started)
3. [Recommended Usage Sequence](#recommended-usage-sequence)
4. [Feature Reference (A-Z)](#feature-reference-a-z)
5. [Troubleshooting](#troubleshooting)

---

## Quick Reference

| Feature | Default | Access Method |
|---------|---------|---------------|
| Auto-save After Compile | OFF | Options |
| Build Statistics | OFF | Tools menu (when enabled; not on the 64-bit IDE) |
| Code Quality Analyser | ON | DDevExtensions submenu |
| Code Style Checker | ON | DDevExtensions submenu |
| Compile Backup | ON | Automatic |
| Compile Progress | ON | Automatic |
| Compile Style Check | OFF | Options (auto after compile) |
| Component Selector | OFF | Configurable hotkey |
| Confirm Ctrl+F1 While Debugging | ON | Automatic |
| Dead Code Detector | ON | DDevExtensions submenu |
| Decirculariser | ON | DDevExtensions submenu |
| DFM Link Guard | ON | Automatic (Messages pane, on each form save) |
| DFM/PAS Consistency Checker | ON | DDevExtensions submenu |
| Dependency Viewer | OFF | DDevExtensions submenu |
| Disable Package Cache | OFF | Options |
| Disable Source Formatter Hotkey | OFF | Options |
| Don't Break on Spawned Processes | OFF | Options |
| Editor Tab Double-Click | Zoom | Double-click tab |
| Empty Event Handler Detector | ON | DDevExtensions submenu |
| Enhanced Key Bindings | ON | Automatic |
| External Mod Monitor | ON | Options (automatic monitoring) |
| File Cleaner | ON | Automatic |
| Find Unit Replacement | ON | Ctrl+Shift+A |
| Force Close the IDE | ON ( 32-bit IDE only ) | Hold Ctrl while closing the IDE ( kills it: desktop and options are not saved ) |
| Kill dexplore.exe on Exit | ON | Automatic |
| IDE Path Sorter | ON | Tools menu (below Build Tools...) |
| Sort Projects in Group | ON | Tools menu (below IDE Path Sorter) |
| IDE Path Compactor | ON | Tools menu (below IDE Path Sorter) |
| Method Separators | ON | Automatic (Options to configure) |
| Parallel Build All | ON | Project > Build All Projects (Options to configure).  **Tested on Delphi 13 only** |
| Release Compiler Cache | OFF | Options |
| Remove Explicit* Properties | OFF | Options |
| Remove PixelsPerInch Property | OFF | Options |
| Remove TextHeight Property | OFF | Options |
| Replace Open File At Cursor | OFF | Options |
| Section Toggle (Interface/Implementation) | ON | Ctrl+Shift+Up/Down |
| Show All Inheritable Modules | OFF | Options |
| Show Project for Active File | ON | Automatic |
| Structure View Search | OFF | Configurable hotkey |
| Switch Project for File | ON | Automatic |
| TLabel.Margins.Bottom to Zero | ON | Automatic |
| TODO/FIXME Aggregator | ON | DDevExtensions submenu |
| Unreachable Code Detector | ON | DDevExtensions submenu |
| Unused Unit Detector | OFF | DDevExtensions submenu |
| Uses Clause Manager | ON | DDevExtensions submenu |

---

## Getting Started

### 64-bit IDE Host Notice (Delphi 12.2+ and 13)

DDevExtensions v3.16.5 adds support for the Delphi 13.1 64-bit RAD Studio personality (`bin64\bds.exe`), which is where it was built and tested. **RAD Studio 12.2 also ships a 64-bit IDE host**, as an opt-in preview, and a `DDevExtensionsD120x64.dll` is built for it as of 2026-09-19 — but that build is **untested**, since no Delphi 12 installation was available. Delphi 10.2 – 11, and Delphi 12.0/12.1, have no 64-bit IDE host and continue to use the 32-bit DLL.

The 32-bit IDE host (`bin\bds.exe`) is unchanged and remains the primary target with the full feature set.

**Features inactive on the 64-bit IDE host** (rely on x86 inline asm or 5-byte JMP-rel32 hooks that don't port to Win64):

- Compile Progress hook
- Document Module handler
- Disable Alphasort Class Completion
- Show File Project In Project Manager
- Structure View Search filter
- All compile / file-notification subscribers (the IDE notifier is intentionally not registered on Win64 — a multi-interface dispatch ABI issue causes a deterministic AV in `rtl370.bpl` during "Checking project dependencies..." otherwise): Compile Progress, Compile Backup, Local Start Parameters, and External Mod Monitor's compile tracking
- Compile Interceptor: `CompileInterceptorWx64.dll` is built but never loaded (Compile Progress registers no interceptor on Win64), and its `InitCompileInterceptor` exits before patching the compiler's callback table
- Compile Backup: no backup is written
- Start Parameter Manager: the parameter list is shown on the toolbar, but the selected parameters are not passed to the program being run (they are applied through `TDebugger.Run` / `GetRunParams` redirects, which `RedirectOrgCall` leaves uninstalled on Win64).  Since 3.26.28 the list's tooltip says so; before, nothing told you the choice was ignored
- Find Unit / Use Unit Replacement Dialog: the IDE's own dialogs stay in use (the `TViewDialog` and Use Unit command redirects are not installed); since 3.26.23 its option is shown disabled there and labelled "( 32-bit IDE only )"
- Tab closing the Code Insight list (`CodeInsightHandling`)
- Save tracking of modules opened after start-up: without the IDE notifier, the shared module list ( `ModuleData` ) learns of a module only when something looks it up, so File Cleaner does not clean after saving a module opened later.  DFM Link Guard and External Mod Monitor each look up every open module every few seconds, so with either of them on ( both are on by default ) a module is tracked within a few seconds of opening; with both off, only the modules open when DDevExtensions started are tracked
- Chain-back callers of `RedirectOrgCall` / `CodeRedirect` — hooks whose replacement calls the original function still need a trampoline that does not port to Win64, so they remain inactive.

**Shown as unavailable since 3.24.16.**  Options that cannot work on the 64-bit IDE are disabled there, with the hint "Not available on the 64-bit IDE", rather than left to look as if they work.  Their settings are kept for the 32-bit IDE, which shares the configuration file:

- **Compilation page** (Options > DDevExtensions > Compilation): every option, including Build Statistics, Run style check after compile, Release compiler unit cache, Auto-save after compile and Switch project for file.  The Build Statistics menu item is hidden on the 64-bit IDE.
- **Extended IDE Settings (DSU) hooks**: Editor tab double-click action, Show project for active file, Structure View search hotkey, Replace Open File At Cursor, Show all frames, Don't break on spawned processes, Confirm Ctrl+F1 while debugging and Disable alpha-sort class completion.
- **Old Palette**: not offered on the 64-bit IDE, whose palette re-sync hook cannot run there.  (`RegisterPlugins.pas` registers it only for Delphi 10.2 and earlier, so no Delphi 12 or 13 build offers it on either IDE.)
- **Compile Backup**: its option is disabled, since the IDE notifier that triggers a backup is not registered.
- **Local Start Parameters**: off on the 64-bit IDE, where the run parameters it strips from the `.dproj` are never restored.  (On the 32-bit IDE they are stored per configuration and platform since 3.24.16, together with the single value older builds use, and the `.dproj` is rewritten atomically.  The rewrite keeps the file's previous write time, so the IDE does not offer to reload the project it has just saved; a tool that compares write times, such as a sync or backup program, therefore sees the `.dproj` as unchanged.)
- **External Mod Monitor** still runs, with two limits its option hint names: newly opened projects are picked up within a few seconds (a periodic re-sync, not the IDE notifier), and files changed during a compile are not held back until it ends.

> **Restored on Win64 in v3.20.9:** the three Form Designer DFM-property cleaners — *Remove Explicit\**, *Remove PixelsPerInch* and *Remove TextHeight* — formerly fell under the `CodeRedirect` restriction above and were greyed out on the 64-bit host. They are *full-replacement* hooks (their replacement `DefineProperties` never calls the original), so they now install through an x64-safe primitive (`InstallFullReplaceHook`, a 14-byte absolute indirect jump) and are fully functional on the 64-bit IDE. The global `CodeRedirect` is unchanged, so the genuine chain-back hooks listed above stay inactive.

All other features — Dependency Viewer, Code Quality Analyser, Unused Unit Detector, Dead Code Detector, Unreachable Code Detector, Empty Event Handler Detector, Uses Clause Manager, Decirculariser, DFM/PAS Consistency Checker, Code Style Checker, TODO/FIXME Aggregator, IDE Path Sorter, IDE Path Compactor, Sort Projects in Group, External Mod Monitor (with the limits above), Method Separators, etc. — run on the 64-bit host.  Build Statistics does not (see above).

**Win64 shutdown diagnostic log.** If anything in the plug-in raises an exception while the 64-bit IDE is shutting down, a single attributed line is appended to:

```
%APPDATA%\DDevExtensions\Win64Shutdown.log
```

A clean shutdown leaves the file unchanged. If you ever see new lines appear after exiting the 64-bit IDE, send the line — it identifies the exact step that faulted (e.g. `step TCompileProgress.FormNativeProgress.Free threw EAccessViolation: ...`). Live capture is also possible by running [DebugView](https://learn.microsoft.com/en-us/sysinternals/downloads/debugview) or [DebugView++](https://github.com/CobaltFusion/DebugViewPP) elevated with Capture Win32 + Capture Global Win32 enabled. The 32-bit IDE does not produce this log.

### Accessing DDevExtensions Options

1. Open RAD Studio/Delphi IDE
2. Go to **Tools** > **DDevExtensions** > **Options...**
3. In the Options dialog, look for **DDevExtensions** in the left tree
4. Expand to see all feature categories

### DDevExtensions Menu Structure

All DDevExtensions tools are organized under a single submenu, ordered by recommended workflow.  This is the order the code creates: `Main.IDELoaded` adds Options... and a separator, runs the late loaders in the order `RegisterPlugins.pas` registers them (each analysis tool appends its item to the submenu), then appends a separator and About...:

```
Tools
  ├── DDevExtensions                    (inserted after Debugger Options...; else before the Tools item; else second)
  │     ├── Options...
  │     ├── ─────────────
  │     ├── Dependency Viewer...        (1. Architecture overview)
  │     ├── Code Quality Analyser...    (2. Comprehensive quality check)
  │     ├── Unused Unit Detector...     (3. Remove unused units)
  │     ├── Dead Code Detector...       (4. Remove dead code)
  │     ├── Unreachable Code Detector...(5. Remove unreachable code)
  │     ├── Empty Event Handler Detector... (6. Remove empty handlers)
  │     ├── Uses Clause Manager...      (7. Organize uses clauses)
  │     ├── Decirculariser...           (8.  Break circular references)
  │     ├── DFM/PAS Consistency...      (9.  Check form/code sync)
  │     ├── Code Style Checker...       (10.  Style check)
  │     ├── TODO/FIXME Aggregator...    (11.  Review work items)
  │     ├── ─────────────
  │     └── About...
  │
  ├── (first Tools item whose caption contains "Build")
  ├── IDE Path Sorter...                (IDE path management - separate from DDevExtensions submenu)
  ├── Sort Projects in Group...         (Alphabetise the open project group's members)
  ├── IDE Path Compactor...             (Shorten the IDE library path strings)
  │
  └── Build Statistics...               (appended to the end of the Tools menu; shown only when enabled, never on the 64-bit IDE)
```

The three Tools-menu commands are placed by caption, in registration order: IDE Path Sorter goes directly below the first item whose caption contains "Build", IDE Path Compactor directly below IDE Path Sorter, and Sort Projects in Group (registered last) also directly below IDE Path Sorter, which puts it between the Sorter and the Compactor; it falls back to the first "Build" item only when IDE Path Sorter is disabled.  If the only "Build" item is Build Statistics, all three follow it at the end of the menu.

![Tools Menu Structure](Code/DDevExtensions/Doc/ToolsMenu.jpg)

### Project Documentation

**DDevExtensions_Map.html** - Interactive visual map showing:
- All components and their relationships
- Lines of code per component
- Architecture overview (Core, Analysis Tools, Shared Libraries, etc.)
- Build dependencies and installation process
- Click any component for detailed description

Open `DDevExtensions_Map.html` in a browser to explore the project structure.

### Developer Tools ( not part of the DLL )

The `Tools` folder holds programs that are run by hand; the IDE and the DLL never call them.

| Tool | What it is for | When to run it |
|------|----------------|----------------|
| `Tools\CheckIdeImports` | `Check-IdeImports.py` checks every import the two `Bin` DLLs take from the IDE's own packages against the installed IDE's exports ( `bin` for the 32-bit DLL, `bin64` for the 64-bit one ).  Exit 1: a 32-bit import is missing, so the 32-bit IDE will not load DDevExtensions at all; a missing 64-bit ( `delayed` ) import is only a warning, because it fails when first called | After every RAD Studio update, patch or repair, and after adding an IDE import.  Usage: `python -I Tools\CheckIdeImports\Check-IdeImports.py` |
| `Tools\DfmNoiseMeasure` | Console tool: `identity` proves the DFM parser gives back every `.dfm` under a folder byte for byte; `compare` sorts the changes between saved versions of forms ( from git history, with `Export-DfmHistory.py` ) into IDE noise, lost links and real edits; `links` checks every link between modules has a target and that no link a past save lost is still lost ( one command: `Check-DfmLinks.ps1`, DBiWorkflow by default, `-Root` for any repository ) | To check the links between modules ( worth a run now and then, and after any mass edit of forms ); after changing `gllDelphiDFMParser` or `gllDfmCompare` ( run `identity` over a few real projects ), or to re-measure before changing the DFM cleaners or the DFM Link Guard.  Usage: its `Help.md`; the 2026-11-28 results: `Findings-2026-11-28.md` |
| `Tools\LinkMapFile` | JVCL's `linkmapfile.exe` ( not in the repository ), which embeds the map file in the DLL for upstream's debug info | Run by `Code\DDevExtensions\build.bat` when the exe is present; `build_project` and the IDE do not use it |

### Configuration Files

DDevExtensions stores settings in:
```
%APPDATA%\DDevExtensions\
```

The features' settings share one XML file per IDE version, `DDevExtensions<n>.xml` (for example `DDevExtensions37.xml` for Delphi 13), with one node per feature (`KeyBindings`, `CompileProgress`, ...).  A per-feature file of an older build (e.g. `KeyBindings37.xml`) is migrated into it once and deleted.  Other files kept there: `LibraryPathBackups<n>.v2.xml` (the IDE Path Sorter and Path Compactor backup history), `LayerConfig.txt` (the Dependency Viewer's layers) and `Win64Shutdown.log`.

Since 3.24.16 the settings file is saved by writing a uniquely named temporary file and replacing the original, so a crash cannot truncate it and the 32-bit and 64-bit IDEs cannot collide.  On load it gets brief retries (the other IDE may be saving it).  A file that opens but will not parse is moved aside as `<file>.corrupt-<yyyymmdd-hhnnss>` with one warning, and the defaults are used; a file that cannot be opened at all is left untouched and saving is blocked for the session, so your settings are never overwritten with defaults.  Since 3.26.23 a save writes only the feature nodes this IDE changed since its last save and takes every other node from the file as it is on disk ( read under a named mutex, so the two IDEs save one at a time ): with both IDEs open, a change made in one is no longer reverted by the next save in the other.  A feature node counts as changed only when its content differs from what this IDE last loaded or saved, so pressing OK in the options dialog does not push back a page you only looked at.  Two IDEs changing the SAME feature still give the last save, and an IDE running a build older than 3.26.23 still saves all its settings unmerged.  If the file on disk cannot be read, or is not valid UTF-8, the save writes this IDE's settings whole, as before.

---

## Recommended Usage Sequence

While all features are independent and can be enabled/disabled individually, the following sequence provides a logical workflow for getting the most out of DDevExtensions.

### 1. Foundation Features (Enable First)

Start with these core enhancements that improve everyday IDE interaction:

| Feature | Why First |
|---------|-----------|
| **DSUFeatures** | Extended IDE settings provide the base configuration |
| **Editor Enhancements** | Core editing improvements you'll use constantly |
| **Enhanced Key Bindings** | Keyboard shortcuts for efficient navigation |

### 2. Navigation & Development

Once the foundation is set, enable features that speed up navigation and component work:

| Feature | Purpose |
|---------|---------|
| **UnitSelector** | Find/Use unit dialogs with fuzzy matching |
| **ComponentSelector** | Quick component search in form designer |
| **StrucViewSearch** | Filter Structure View to find methods quickly |
| **Section Toggle** | Jump between interface/implementation sections |

### 3. Build & Project Management

Add features that improve the compile and project workflow:

| Feature | Purpose |
|---------|---------|
| **CompileProgress** | Visual build progress and taskbar integration |
| **Build Statistics** | Track compile times and code metrics |
| **CompileBackup** | Pre-compile backup for safety |
| **FileCleaner** | Automatic cleanup of unnecessary files |
| **StartParameterTeam** | Shared start parameters across team |

### 4. Code Analysis Tools (Use After Codebase Established)

These tools analyze existing code patterns and dependencies. They're most valuable once your project structure is established. The menu is ordered by recommended workflow - work through them top to bottom for a comprehensive code review:

| Step | Feature | Purpose |
|------|---------|---------|
| 1 | **Dependency Viewer** | Start here - understand architecture, find circular references, check layer violations |
| 2 | **Code Quality Analyser** | Comprehensive scan for magic numbers, hardcoded strings, empty excepts, etc. |
| 3 | **Unused Unit Detector** | Remove units that are no longer needed |
| 4 | **Dead Code Detector** | Find procedures, functions, and fields that are never used |
| 5 | **Unreachable Code Detector** | Find code within functions that can never execute |
| 6 | **Empty Event Handler Detector** | Find event handlers that were created but never implemented |
| 7 | **Uses Clause Manager** | After cleanup, organize remaining uses clauses |
| 8 | **Decirculariser** | Rank the circular unit references and break the dangerous ones |
| 9 | **DFM/PAS Consistency** | Verify form files match their code files |
| 10 | **Code Style Checker** | Check naming conventions and style rules |
| 11 | **TODO/FIXME Aggregator** | Review outstanding work items and technical debt |

### Suggested Workflow

**For Code Review / Cleanup:**
1. Run tools 1-6 to identify and remove unnecessary code
2. Run tools 7-8 to organize what remains
3. Run tools 9-10 to polish and document

**For New Projects:** Start with Groups 1-3 enabled for daily development

**Before Release:** Run all analysis tools (1-10) for a comprehensive cleanup pass

**Maintenance:** Periodically run Dependency Viewer to catch architectural drift

### Key Notes

- All features can be disabled via environment variable: `DDevExtensions.DisabledFeatures` (semicolon-separated list).  Since 3.24.16 a name that matches no feature of any DDevExtensions version is logged and shown once per distinct set of names on the machine
- Since 3.24.16 every project scan can be cancelled (a Cancel Scan button, or the scan button while it runs), stops when the IDE closes or the scanned project is no longer active, reads a unit that is open in the editor from its buffer (so unsaved edits count) and any other from disk, and never opens a module, so no form designer is loaded and no "Class not found" prompt can appear
- Each feature stores settings independently in `%APPDATA%\DDevExtensions\`
- No feature depends on another being enabled - use what works for your workflow

---

## Feature Reference (A-Z)

### Auto-save After Compile

**Purpose:** Automatically saves all modified editor files after a successful compilation.

**Default:** OFF

**Location:** Options > DDevExtensions > Compilation

---

### Build Statistics

**Purpose:** Tracks compilation time for each unit, displays code metrics, and optionally shows style violations.

**Default:** OFF

**64-bit IDE:** not available; the menu item is hidden and the options are disabled with a hint (since 3.24.16).

**Location:** Options > DDevExtensions > Compilation

**Access:** Tools > Build Statistics... (added at the end of the Tools menu, not the DDevExtensions submenu)

#### Features

**Build Stats Tab:**
- Per-unit compile time in milliseconds.  It is measured as the time from the compiler opening one `.pas` file to opening the next, so a unit that makes the compiler open other units is charged with their time as well
- Lines of Code (LOC) per unit
- Cyclomatic Complexity per unit
- Sortable columns
- Filter: All / Project / External files
- Export to CSV
- Copy to clipboard
- Double-click to open unit (if source available)

**Style Issues Tab (New in 3.7.0):**
- Shows all Code Style Checker violations from the last compile
- Requires "Run style check after compile" option enabled
- Sortable columns: Unit, Category, Rule, Line, Expected, Actual, Severity
- Filter by Category: All / Naming Convention / Anti-Pattern
- Double-click to open file at violation line
- Export to CSV
- Copy to clipboard
- Right-click context menu for all actions

#### How to Enable

1. Go to Options > DDevExtensions > Compilation
2. Check "Enable Build Statistics"
3. Optionally check "Show after compile" for automatic display
4. **New in 3.7.0**: Check "Run style check after compile" to populate the Style Issues tab

#### Understanding the Metrics

| Column | Description |
|--------|-------------|
| Unit Name | The unit being compiled |
| Duration | Compile time in ms, seconds, or minutes |
| LOC | Lines of Code (non-blank, non-comment) |
| Complexity | Cyclomatic complexity score |
| File Path | Full or relative path to source |

**Cyclomatic Complexity** measures the number of independent paths through code:
- 1-10: Simple, low risk
- 11-20: Moderate complexity
- 21-50: High complexity, consider refactoring
- 50+: Very high risk, should be simplified

#### Style Issues Tab Columns

| Column | Description |
|--------|-------------|
| Unit | Source file containing the violation |
| Category | "NamingConvention" or "AntiPattern" |
| Rule | Which style rule was violated |
| Line | Line number in source |
| Expected | What was expected (e.g., prefix, max depth) |
| Actual | What was found |
| Severity | Warning or Error |

#### Filter Options

**Build Stats Tab:**
- **All**: Shows all units compiled (project + external)
- **Project**: Only units that are part of your project
- **External**: RTL/VCL and third-party units

**Style Issues Tab:**
- **All**: Shows all style violations
- **Naming Convention**: Only naming rule violations (T, I, F, E, P, A prefixes)
- **Anti-Pattern**: Only anti-pattern violations (empty finally, nested with, etc.)

**Note:** Metrics (LOC, Complexity) only display when source code is available. External units without source show "-".

---

### Code Quality Analyser

**Purpose:** A unified tool to detect common code quality issues including magic numbers, hardcoded strings, commented-out code, exception handling problems, and memory leak patterns.

**Default:** ON

**Location:** Options > DDevExtensions > Code Quality Analyser

**Access:** Tools > DDevExtensions > Code Quality Analyser...

**Settings:** the `CodeQualityAnalyzer` node of `%APPDATA%\DDevExtensions\DDevExtensions<n>.xml` (see [Configuration Files](#configuration-files))

#### Issue Categories

| Category | Description | Severity |
|----------|-------------|----------|
| Magic Number | Hardcoded numeric literals that should be constants | Warning |
| Hardcoded String | String literals that should be resource strings or constants | Info |
| Commented Code | Blocks of commented-out code (not documentation) | Info |
| Empty Except | Exception handlers with no code inside | Warning |
| Catch-All Exception | Generic `except` without `on E:` clause | Warning |
| Missing Try/Finally | Object creation not followed by try/finally/Free pattern | Warning |

#### Configuration Options

**Magic Numbers Tab:**
- **Check for magic numbers**: Enable/disable magic number detection
- **Whitelist**: Comma-separated list of allowed numbers (e.g., `0,1,-1,2,10,100,1000`)
- **Allow in array indices**: Skip magic numbers used as array indices (e.g., `arr[0]`, `arr[1]`)

**Strings Tab:**
- **Check for hardcoded strings**: Enable/disable string literal detection
- **Minimum length**: Only flag strings longer than this value (default: 3)
- **Exclude format strings**: Skip strings containing `%s`, `%d`, etc.
- **Exclude SQL keywords**: Skip strings containing SQL keywords like SELECT, INSERT, UPDATE

**Comments Tab:**
- **Check for commented-out code**: Enable/disable commented code detection
- **Detection threshold**: Minimum score to consider a comment as containing code (default: 3)

**Exceptions Tab:**
- **Check for empty except blocks**: Flag `except...end` with no statements
- **Check for catch-all handlers**: Flag `except` without `on E:` clause; a handler that only cleans up and re-raises
  ( `except Log; raise; end` ) is not one

**Memory Tab:**
- **Check for Create without try/finally**: Flag object creation not protected by try/finally
- **Check for potential memory leaks** and **Ignore patterns**: shown disabled; no leak check exists yet

#### Using the Analyzer

1. Open your project in the Delphi IDE
2. Go to **Tools > DDevExtensions > Code Quality Analyser...**
3. Click **Check Project** to scan all Pascal files
4. Results appear in the list with Unit, Line, Category, Severity, and Description
5. Double-click any issue to navigate to the source code location
6. Use the **Category** and **Severity** filters to focus on specific issue types
7. Click **Export CSV...** to save results for review

#### Results List Columns

| Column | Description |
|--------|-------------|
| Unit | Name of the unit containing the issue |
| Line | Line number where the issue was found |
| Category | Type of issue (Magic Number, Hardcoded String, etc.) |
| Severity | Info, Warning, or Error |
| Description | Detailed description of the issue |
| File | Full path to the source file |

#### Tips

- **Start with defaults**: The default whitelist and thresholds work well for most projects
- **Tune the whitelist**: Add project-specific constants to the magic number whitelist
- **Focus on high severity**: Address Warning-level issues before Info-level ones
- **Use filters**: When reviewing a large codebase, filter by category to focus on one issue type at a time
- **Export for team review**: Export results to CSV for code review meetings

#### Interpreting Results

**Important:** Not every finding requires action. The analyzer identifies *potential* issues for your review - use your judgment to decide what to address.

**Severity Levels:**
- **Error** = Critical issue that should be fixed (severe memory leak patterns, dangerous exception handling)
- **Warning** = Likely a real issue that should be addressed (magic numbers, empty except blocks, memory patterns)
- **Info** = Suggestions that may or may not apply to your situation (hardcoded strings, commented code)

**Hardcoded Strings - What's Usually OK:**
- Database field names (`'JobNo'`, `'CustomerID'`, `'DateCreated'`) - these rarely change
- SQL table/column names - tied to database schema
- Debug/logging messages (`'Starting process...'`, `'End of method'`)
- Internal identifiers and keys
- Format strings containing `%s`, `%d` (excluded by default)

**Hardcoded Strings - Consider Changing:**
- User-facing messages and labels - especially if localization is planned
- Error messages shown to users
- Strings duplicated in multiple places (indicates need for a constant)

**Magic Numbers - Usually Worth Fixing:**
- Timeout values (e.g., `180000` → `const TIMEOUT_MS = 180000`)
- Status codes (e.g., `200`, `404` → `HTTP_OK`, `HTTP_NOT_FOUND`)
- Business logic constants (e.g., `60` → `SECONDS_PER_MINUTE`)
- Array sizes and limits (e.g., `100` → `MAX_ITEMS`)

**Magic Numbers - Often OK:**
- Loop counters with 0/1 (whitelisted by default)
- Simple arithmetic with small numbers
- Values in const declarations (analyzer excludes these)

**Memory/Exception Patterns:**
- These findings are more likely to indicate real bugs
- Empty except blocks almost always indicate swallowed errors
- Missing try/finally around Create calls can cause memory leaks
- Review these carefully, even if false positives exist

**Reducing Noise:**
- Adjust the magic number whitelist for your project's common values
- Increase minimum string length if too many short strings are flagged
- Use the Severity filter to focus on Warnings first
- Disable specific check categories that don't apply to your project

---

### Code Style Checker

**Purpose:** Checks code against Delphi naming conventions, custom variable prefix rules, and common anti-patterns.

**Default:** ON

**Location:** Options > DDevExtensions > Code Style Checker

**Access:** Tools > DDevExtensions > Code Style Checker...

**Settings:** the `CodeStyleChecker` node of `%APPDATA%\DDevExtensions\DDevExtensions<n>.xml` (see [Configuration Files](#configuration-files))

#### Standard Naming Convention Rules

| Rule | Convention | Example |
|------|------------|---------|
| Types | Prefix with T | `TMyClass` |
| Interfaces | Prefix with I | `IMyInterface` |
| Fields | Prefix with F | `FMyField` |
| Exceptions | Prefix with E | `EMyError` |
| Pointers | Prefix with P | `PMyRecord` |
| Parameters | Prefix with A | `AValue` (optional) |

#### Anti-Pattern Detection (New in 3.7.0)

The Code Style Checker now detects common structural anti-patterns in your code:

| Anti-Pattern | Description | Default |
|--------------|-------------|---------|
| Empty Finally | `finally` blocks with no statements | Enabled |
| Nested With | `with` statements nested more than 1 level deep | Enabled |
| Deep Nesting | Control flow nesting exceeding threshold | Enabled (4 levels) |
| Long Method | Methods exceeding line count threshold | Enabled (100 lines) |
| Long Parameter List | Methods with too many parameters | Enabled (6 params) |

**Why These Are Anti-Patterns:**

**Empty Finally Blocks:**
```pascal
try
  DoSomething;
finally
  // Empty - no cleanup code!
end;
```
An empty `finally` block suggests forgotten cleanup code or unnecessary try/finally structure.

**Nested With Statements:**
```pascal
with Customer do
  with Orders do      // Nested with - ambiguous scope
    with Items do     // Even deeper - very confusing
      ShowMessage(Name);  // Which Name? Customer? Order? Item?
```
Nested `with` statements make code hard to read and maintain. The identifier scope becomes ambiguous.

**Deep Nesting:**
```pascal
if Condition1 then
  if Condition2 then
    for I := 0 to Count do
      if Condition3 then
        try
          if Condition4 then  // 5 levels deep - hard to follow
```
Deeply nested code is hard to read, test, and maintain. Consider extracting methods or using early exits.

**Long Methods:**
Methods exceeding 100 lines (configurable) are difficult to understand and test. Consider breaking into smaller, focused methods.

**Long Parameter Lists:**
```pascal
procedure ProcessOrder(Customer: TCustomer; Order: TOrder;
  Items: TItems; Discount: Currency; Tax: Currency;
  Shipping: Currency; Notes: string);  // 7 parameters
```
Too many parameters suggest the method is doing too much, or parameters should be grouped into a record/object.

#### Anti-Pattern Configuration Options

| Option | Description | Default |
|--------|-------------|---------|
| Check Anti-Patterns | Master switch for all anti-pattern detection | ON |
| Check Empty Finally | Detect empty finally blocks | ON |
| Check Nested With | Detect nested with statements | ON |
| Check Deep Nesting | Detect excessive control flow nesting | ON |
| Check Long Methods | Detect methods exceeding line threshold | ON |
| Check Long Param Lists | Detect methods with too many parameters | ON |
| Max Nesting Depth | Threshold for deep nesting (1-10) | 4 |
| Max Method Lines | Threshold for long methods | 100 |
| Max Parameters | Threshold for parameter count | 6 |

#### Variable Type Prefix Rules (New in 3.6.0)

This is an **additional** check, separate from the standard Delphi naming rules above. It validates variable names in `var` sections against custom type-to-prefix mappings.

**Important:** These are **optional style suggestions**, not requirements. Your code will compile and run correctly regardless of these warnings. Variable prefix conventions (sometimes called Hungarian notation) are a matter of personal or team preference - many modern style guides do not require them. You can:
- **Ignore** the warnings if you prefer descriptive names without prefixes
- **Disable** this check entirely in Options → Code Style Checker
- **Customize** the prefix rules to match your team's conventions

**How the checkbox affects results:**

| Checkbox State | What Gets Checked |
|----------------|-------------------|
| **Unchecked** | Only standard Delphi rules (T, I, F, E, P, A prefixes) |
| **Checked** | Standard Delphi rules **PLUS** variable type prefix rules |

**Example:** With rules `String=s` and `Boolean=l` configured:

```pascal
var
  CustomerName: String;   // Flagged - should be sCustomerName
  IsActive: Boolean;      // Flagged - should be lIsActive
  MyForm: TMyForm;        // NOT checked (no rule for TMyForm)
```

**Configuration:** Click **"Edit Rules..."** to open the popup editor.

**Format:** One rule per line as `Type=Prefix`

**Example Rules:**
```
String=s
Integer=i
Boolean=l
Real=r
Double=f
Single=f
Variant=v
Char=c
Currency=r
array of String=sa
array of Integer=na
array of Double=na
array of Byte=na
```

**Features:**
- Supports simple types (String, Integer, Boolean, etc.)
- Supports `array of X` syntax (e.g., `array of String=sa`)
- Same prefix can be used for related types (e.g., `f` for both Double and Single)
- Only checks variables whose types have a matching rule defined
- Types without rules are ignored (not flagged)
- Settings persist between IDE sessions
- **Conflict detection**: Warns when rule patterns could clash (see below)

**Note:** The default rules are preset with the developer's preferences as examples. Users should click "Reset to Defaults" or edit to match their own coding standards.

#### Rule Order and Conflict Detection

Type prefix rules use **prefix matching** - a pattern like `TList` will match types like `TList`, `TListBox`, `TListView`, etc. This means **rule order matters**: the first matching rule wins.

**Conflict Warning in Editor:**

When editing rules, the editor displays a warning if a pattern listed before a longer one it starts would take the
longer one's types ( listed after it, it does no harm ):

```
Warning: Rule order matters. "TList -> TListView" - first pattern may match types intended for second.
```

**Solution:** Put more specific rules before general ones:
```
TStringList=sl    ← More specific (check first)
TObjectList=ol
TList=l           ← Less specific (check last)
```

**Conflict Indication in Results:**

When a type matches a less specific rule but a more specific rule also exists, the violation includes a note.

**Example:** If you have these rules:
```
TList=l
TStringList=sl
```

And code like:
```pascal
var
  MyList: TStringList;
```

The listing would show:

| Unit | Rule | Line | Expected | Actual | Severity |
|------|------|------|----------|--------|----------|
| MyUnit | VariablePrefix | 42 | l... (for TList) [Note: also matches TStringList rule] | MyList | Warning |

The key indicator is **`[Note: also matches TStringList rule]`** appended to the Expected column.

This alerts you that:
1. `TStringList` matched the `TList` rule first (because `TList` is a prefix of `TStringList`)
2. There's a more specific `TStringList` rule that was bypassed
3. You should reorder your rules (put `TStringList` before `TList`)

**After reordering rules:**
```
TStringList=sl   ← Check first (more specific)
TList=l          ← Check second (less specific)
```

The listing would then show:

| Unit | Rule | Line | Expected | Actual | Severity |
|------|------|------|----------|--------|----------|
| MyUnit | VariablePrefix | 42 | sl... (for TStringList) | MyList | Warning |

No conflict note - the correct rule matched.

**Note:** Simple types like `Boolean`, `Integer`, `Double`, `String`, `Currency` etc. never conflict because none is a prefix of another. Conflicts only occur with class-type rules where one pattern starts with another (e.g., `TList` and `TStringList`).

**Lowercase prefixes are matched exactly** ( since 3.26.26 ): with `Integer=i`, `iCount` passes and `Item` does not ( it used to, because the comparison ignored case ).  An uppercase prefix ( `F`, `T` ) still accepts either case.  Fields and variables typed `string` are checked too ( since 3.26.26; they were skipped ).

#### Unit Scope Names Rule (New in 3.6.0)

Checks that uses clauses use fully qualified unit names with scope prefixes.

| Unqualified (flagged) | Qualified (correct) |
|-----------------------|---------------------|
| `SysUtils` | `System.SysUtils` |
| `Classes` | `System.Classes` |
| `Forms` | `Vcl.Forms` |
| `Windows` | `Winapi.Windows` |
| `DB` | `Data.DB` |

Covers 97 common RTL, VCL, Winapi, Data, and XML units.

#### Configuration Options

**Naming Convention Rules** (enable/disable individually):
- **Check Types**: T prefix for types
- **Check Interfaces**: I prefix for interfaces
- **Check Fields**: F prefix for fields
- **Check Exceptions**: E prefix for exceptions
- **Check Pointers**: P prefix for pointer types
- **Check Parameters**: A prefix for parameters (off by default)

**Variable Type Prefix Rules:**
- **Check variable prefixes by type**: Master switch for type-based variable prefix checking
- **Edit Rules...**: Opens popup editor for type-to-prefix mappings

**Uses Clause Rules:**
- **Check unit scope names**: Flags uses clauses missing scope prefixes (e.g., System., Vcl.)

#### How to Interpret Results

| Column | Description |
|--------|-------------|
| Unit | Source file name |
| Category | "NamingConvention" or "AntiPattern" |
| Rule | Which rule was violated |
| Line | Line number |
| Expected | What was expected (prefix for naming, threshold for anti-patterns) |
| Actual | The identifier or value that violated the rule |
| Severity | Warning or Error |

#### Category Filter (New in 3.7.0)

The results can be filtered by category:
- **All**: Shows all violations
- **Naming Convention**: Only prefix naming rule violations (T, I, F, E, P, A)
- **Anti-Pattern**: Only anti-pattern violations (EmptyFinally, NestedWith, DeepNesting, LongMethod, LongParamList)

---

### Compile Backup

**Purpose:** Creates backup copies of files before compilation.

**Default:** ON

**Location:** Options > DDevExtensions > Compile Backup

---

### Compile Progress

**Purpose:** Adds a progress bar to the compile dialog, shows compilation progress in the Windows taskbar, and optionally runs code style checking after compilation.

**Default:** ON

**64-bit IDE:** every option on the Compilation page is disabled there with the hint "Not available on the 64-bit IDE" (since 3.24.16).

**Location:** Options > DDevExtensions > Compilation

#### Configuration Options

| Option | Description | Default |
|--------|-------------|---------|
| Enable Build Statistics | Track compile times and code metrics | OFF |
| Show after compile | Auto-show Build Statistics dialog | OFF |
| Run style check after compile | Run Code Style Checker after successful compile | OFF |

#### Style Check After Compile (New in 3.7.0)

When "Run style check after compile" is enabled:

1. After a **successful** compilation, the Code Style Checker automatically runs on all project units
2. Any style violations (naming conventions and anti-patterns) are collected
3. Results are stored and displayed in the **Style Issues** tab of the Build Statistics dialog
4. The style check runs silently - no popup unless you open Build Statistics

**Benefits:**
- Continuous code quality monitoring without manual scans
- Catch style issues as you develop
- Review all issues in one place after each build
- Export violation reports for code review

**Note:** The style check only runs after successful compiles. Failed compilations skip the style check.

---

### Component Selector

**Purpose:** Provides a searchable popup dialog for quickly finding and selecting components.

**Default:** OFF (no hotkey assigned)

**Location:** Options > DDevExtensions > Component Selector

#### How to Use

1. Enable and assign a hotkey (e.g., Ctrl+Shift+C)
2. In the form designer, press the hotkey
3. Type to search for a component
4. Press Enter to select and place the component

---

### Confirm Ctrl+F1 While Debugging

**Purpose:** Shows a confirmation dialog before opening help during debug sessions.

**Default:** ON

**Location:** Options > DDevExtensions > Extended IDE Settings

**Why:** Prevents accidentally interrupting debugging to view help documentation.

---

### Dead Code Detector

**Purpose:** Finds procedures, functions, and fields that are never referenced.

**Default:** ON

**Location:** Options > DDevExtensions > Dead Code Detector

**Access:** Tools > DDevExtensions > Dead Code Detector...

#### What It Detects

- Unused procedures and functions, including methods (reported since 3.24.16)
- Unused private fields
- Unused protected fields

A reference anywhere in the project counts, including other units, descendants elsewhere, properties of interface-section classes, the project file and include files; a method's own implementation header does not.  When a file cannot be read, only private and unit-local symbols are reported, since nothing outside their unit can use them.

#### What It Ignores (Automatically)

- Virtual/override methods (may be called polymorphically)
- Abstract methods
- Constructors and destructors
- Event handlers (OnClick, etc.)
- Published members (used by RTTI)
- Message handlers, and members carrying an attribute (used through RTTI, not by name)
- Interface implementations

#### Configuration Options

- **Enabled**: Master switch
- **Check Procedures**: Detect unused procedures/functions
- **Check Fields**: Detect unused fields
- **Ignore List**: Patterns to skip (supports wildcards)

#### Ignore List Patterns

Use wildcards to ignore common patterns:
```
*Click
*Change
*Execute
Get*
Set*
```

#### How to Interpret Results

| Column | Description |
|--------|-------------|
| Unit | Source file name |
| Type | Procedure, Function, or Field |
| Name | The unused element |
| Scope | private, protected, public, published, unit or interface |
| Line | Line number |

---

### DFM Link Guard (New in 3.26.18)

**Purpose:** Catches the moment the IDE silently drops a link from a form to a component of another module.

**Default:** ON.  **Options:** Tools > DDevExtensions > Options > DFM Link Guard ( one switch ).

#### What it catches

When the IDE saves a form while a data module it links to is not loaded, it writes the form without those links: `DataSource = dmMain.dsCustomers` simply disappears from the `.dfm`.  Nothing is shown, the form still compiles, and the binding is gone the next time the program runs.  On 2025-10-16 DBiPV's main form lost 11 such bindings that way; they were found and put back a year later.

#### How it works

1. Before each save of a module with a `.dfm`, the guard reads the `.dfm` from disk.
2. After the save it reads it again and compares the two, component by component ( `gllDfmCompare` ).
3. A removed property whose value is `Module.Component` is a candidate.  It is reported only when:
   - the component that held it is still in the form ( deleting a grid takes its links with it ),
   - the value appears fewer times in the new file than in the old ( a link moved to another property or component is not lost, but
     a grid that lost it is still reported while another grid keeps the same link ),
   - the linked module is not open in the IDE: the IDE drops a link only to a module that is not loaded, so a link removed while
     its module is open was removed on purpose ( cleared in the Object Inspector, say ), and
   - the linked component still exists: a `.dfm` on disk whose root is that module, among the modules of the open projects, declares it.
4. Each lost link is one line on the **DFM Link Guard** tab of the Messages pane, naming the component, the property and the removed value.  Double-click opens the unit.

#### What to do with a warning

Open the linked module ( or add it to the project ), put the link back in the Object Inspector, and save again; or close the form without saving if the save was accidental.

#### Limits

- It warns; it never changes a file.
- Binary `.dfm` files are skipped.
- A linked module that is in no open project cannot be found, so its lost links are not reported.  This includes a shared data
  module that the project reaches only through the search path or a library: the guard does not search the search path, so a
  link to such a module can still be lost silently.  Add the module to a project of the group to have it checked.
- Two projects of the group with a module of the same name: the component is looked for in both.
- Since 3.26.37 a link inside a collection item ( an `ActionClients` item's `Action = dmActions.actSave` ) is checked too, and
  reported as `ActionClients.Action`; a link moved from one item to another, or deleted with its item, is not a loss.
- A `.dfm` that cannot be read ( locked by a scanner or a sync tool ) is skipped; a failure of the check itself is a line on the
  tab, never an error in the IDE's save.
- On the 64-bit IDE, a module opened less than about three seconds before its first save is not yet watched.

The decision is `Code\DDevExtensions\Source\DfmLinkGuard\DfmLinkGuardCore.pas`, tested in `DDevExtUnitTests\TestDfmLinkGuardCoreDUnitX.pas`.  The measurement it rests on: `Tools\DfmNoiseMeasure\Findings-2026-11-28.md`.

---

### DFM/PAS Consistency Checker (New in 3.4.1)

**Purpose:** Detects inconsistencies between DFM files and their corresponding PAS file field declarations.

**Default:** ON

**Location:** Options > DDevExtensions > DFM/PAS Consistency

**Access:** Tools > DDevExtensions > DFM/PAS Consistency...

#### Why Use This Tool?

When you rename or delete components in the form designer, sometimes the DFM and PAS files can get out of sync:

- A component is deleted from the DFM but the field declaration remains in the PAS (Missing in DFM)
- A component exists in the DFM but no field declaration in PAS (Missing in PAS)
- A field is renamed in the PAS but not updated in the DFM
- A component type is changed but the field type doesn't match (Type Mismatch)

These inconsistencies can cause runtime errors, access violations, or unexpected behavior.

#### What It Detects

| Issue Type | Description |
|------------|-------------|
| Missing in PAS | Component exists in DFM but field is not declared in the form class |
| Missing in DFM | Field declared in PAS but no corresponding component in DFM (orphaned declaration) |
| Type Mismatch | Component exists in both but types differ |

**Note:** "Missing in DFM" detection intelligently filters out false positives:
- Collection types: TStringList, TList, TDictionary, TStack, TQueue
- Graphics objects: TBitmap, TIcon, TPicture, TBrush, TPen, TFont
- Stream types: TStream and descendants
- Thread types: TThread and descendants
- Utility types: TIniFile, TRegistry, JSON types, XML types
- State/activity types: TGridDrawState, TCloseAction, TShiftState, etc.
- Abstract base classes: TDataSet, TField, TComponent, TControl, TWinControl
- Method parameters: Correctly skips procedure/function parameter declarations

#### How to Use

1. Open the tool via Tools > DDevExtensions > DFM/PAS Consistency...
2. Click "Scan Project" to analyze all forms in the project
3. Review the results showing any inconsistencies
4. Double-click an item to navigate:
   - **Missing in PAS**: Opens the form designer and selects the component
   - **Missing in DFM**: Opens the PAS file at the field declaration line
   - **Type Mismatch**: Opens the PAS file at the field declaration line
5. Fix the issues manually in either the DFM or PAS file

#### How to Interpret Results

| Column | Description |
|--------|-------------|
| Unit | The form/data module name |
| Component | Name of the component/field |
| Issue | Type of inconsistency (Missing in PAS, Missing in DFM, Type Mismatch) |
| PAS Type | Field type as declared in the PAS file (empty for Missing in PAS) |
| PAS Line | Line number in the PAS file where the field is declared ("-" if not in PAS) |
| DFM Type | Component type as declared in the DFM file (empty for Missing in DFM) |
| DFM Line | Line number in the DFM file where the component is defined ("-" if not in DFM) |
| File | Path to the DFM file |

**Note:** The PAS Line and DFM Line columns are centered for easier reading.

#### Understanding "Missing in PAS" Results

**Important:** Not all "Missing in PAS" findings indicate a problem. Components can be categorized as:

**Input Controls (Review Required):**
These components typically need PAS declarations because code usually reads/writes their values:
- TEdit, TMemo, TRichEdit, TMaskEdit
- TComboBox, TListBox, TCheckBox, TRadioButton
- TDateTimePicker, TSpinEdit, TTrackBar
- Third-party input controls (TLMDLabeledEdit, TcxTextEdit, etc.)

If an input control is missing from PAS, investigate how the code accesses its value - it may use `FindComponent()`, data binding, or it could be a bug.

**Passive Controls (Usually Safe to Ignore):**
These components often don't need PAS declarations as they're purely visual:
- TLabel, TStaticText - Display static text
- TPanel, TGroupBox, TScrollBox - Layout containers
- TBevel, TShape, TImage, TSplitter - Decorative/structural
- TToolBar, TStatusBar, TMainMenu - UI framework

**Note:** Event handlers still work without PAS declarations. A button's OnClick will fire even without a `Button1: TButton` field - the event is wired in the DFM. However, you cannot reference `Button1.Caption` in code without the declaration.

#### Understanding "Missing in DFM" Results

"Missing in DFM" means a field is declared in the PAS file but there's no corresponding component in the DFM. This typically indicates:

**Orphaned Declarations (Should Fix):**
- A component was deleted from the form but the field declaration wasn't removed
- A component was renamed in the form but the old declaration remains
- Copy/paste errors left stale declarations

**What to Do:**
1. Double-click to navigate to the declaration in the PAS file
2. Verify the component doesn't exist in the form
3. Delete the orphaned field declaration from the class

**Note:** The detector automatically filters out common non-component types (TStringList, TBitmap, TThread, etc.) that are legitimately declared as fields without being DFM components.

#### Filtering Results

Use the **Filter** dropdown to focus on specific component types:
- **All**: Show all inconsistencies
- **Input Controls**: Show only input controls (TEdit, TComboBox, etc.) - items that likely need attention
- **Passive Controls**: Show only passive controls (TLabel, TPanel, etc.) - items usually safe to ignore

#### Example Issues

**Missing in PAS:**
```
Unit: Form1
Component: Button1
Issue: Missing in PAS
PAS Type: (empty)
DFM Type: TButton
```
The DFM contains `object Button1: TButton` but the form class doesn't declare a `Button1` field.

**Missing in DFM:**
```
Unit: Form1
Component: edtUserName1
Issue: Missing in DFM
PAS Type: TRzDBEdit
DFM Type: (empty)
```
The PAS file declares `edtUserName1: TRzDBEdit` but there's no corresponding component in the DFM. This is likely an orphaned declaration from a deleted component.

**Type Mismatch:**
```
Unit: Form1
Component: Panel1
Issue: Type Mismatch
PAS Type: TGroupBox
DFM Type: TPanel
```
The DFM has `object Panel1: TPanel` but the PAS declares `Panel1: TGroupBox`.

#### Comparison Rules (3.24.16)

Only the class named by the DFM's root object is compared, so other classes in the unit, inherited forms and frames, class methods, forward and `class of` declarations and comma-list fields no longer produce false differences.  Binary and UTF-16 DFMs are read, and an open form's unsaved designer changes are used.  Since 3.26.35 a unit-qualified field type ( `Vcl.StdCtrls.TButton` ) is read as its class, a deleted `TListBox`, `TListView` or `TStackPanel` is reported ( they were taken for lists and stacks ), a text value holding `= <` no longer hides the components after it, Copy and Export give both the DFM and the PAS file, the "could not be read" count stays in the summary when the filter changes, and a file whose text cannot be decoded is counted as unreadable instead of ending the scan.

#### Dialog Behavior

- **Non-modal**: The dialog stays open while you work in the IDE, allowing you to double-click items to navigate and fix issues without closing the checker
- **Clears on close**: Results are cleared when the dialog is closed; re-scan when you open it again
- **Singleton**: Clicking the menu item while the dialog is open brings it to front

#### Configuration Options

- **Enabled**: Master switch for the feature

---

### Empty Event Handler Detector (New in 3.4.1)

**Purpose:** Finds event handlers that have empty bodies (just begin/end with no code).

**Default:** ON

**Location:** Options > DDevExtensions > Empty Event Handler

**Access:** Tools > DDevExtensions > Empty Event Handler Detector...

#### Why Use This Tool?

Empty event handlers are often created accidentally when double-clicking components in the form designer. They:

- Clutter your code with unnecessary methods
- Increase the compiled executable size slightly
- Make code harder to read and maintain
- May indicate forgotten implementation

#### What It Detects

Event handlers with empty bodies - methods that only contain:
```pascal
procedure TForm1.Button1Click(Sender: TObject);
begin
  // Nothing here - just begin/end
end;
```

The detector recognizes common event handler naming patterns:
- `*Click` - Button clicks, menu clicks
- `*Change` - Edit changes, combobox changes
- `*Create` - Form/frame creation
- `*Destroy` - Form/frame destruction
- `*Enter`, `*Exit` - Focus events
- `*KeyDown`, `*KeyUp`, `*KeyPress` - Keyboard events
- `*MouseDown`, `*MouseUp`, `*MouseMove` - Mouse events
- And many more...

Since 3.26.28 two kinds of handler are never reported, because deleting them changes the program:

- **`*Execute` handlers** (an action's `OnExecute`).  An action with no `OnExecute` is disabled (`DisableIfNoHandler` is on by default), and with it every menu item and button that uses it, so an empty one is often kept on purpose.
- **Handlers whose body holds a comment or a compiler directive** (`// nothing to do`, `{$I ...}`): the comment says the handler is meant to be there, and an include holds its code.

#### How to Use

1. Open the tool via Tools > DDevExtensions > Empty Event Handler Detector...
2. Click "Scan Project" to analyze all units in the project
3. Review the results showing empty event handlers
4. Double-click an item to navigate to the source
5. Delete the empty methods and their declarations

#### How to Interpret Results

| Column | Description |
|--------|-------------|
| Unit | Source file name |
| Class | The form/frame class containing the method |
| Method | Name of the empty event handler |
| Line | Line number where the method is defined |

#### Deleting Empty Event Handlers

To properly remove an empty event handler:

1. In the form designer, select the component
2. In Object Inspector, find the event property
3. Clear the event name (select and delete)
4. Delete the method body from the source code

Or manually:
1. Delete the method implementation from the implementation section
2. Delete the method declaration from the class definition
3. If the event is still linked in the DFM, clear it via Object Inspector

#### Dialog Behavior

- **Non-modal**: The dialog stays open while you work in the IDE, allowing you to double-click items to navigate and fix issues without closing the detector
- **Clears on close**: Results are cleared when the dialog is closed; re-scan when you open it again
- **Singleton**: Clicking the menu item while the dialog is open brings it to front

#### Configuration Options

- **Enabled**: Master switch for the feature

#### False Positives

Some empty event handlers are intentional:
- Event handlers that deliberately do nothing to prevent default behavior
- Placeholder handlers for future implementation
- Handlers used with visual inheritance

Review each result before deleting.

---

### Dependency Viewer

**Purpose:** Visualizes unit dependencies within your project.

**Default:** OFF

**Location:** Options > DDevExtensions > Dependency Viewer

**Access:** Tools > DDevExtensions > Dependency Viewer...

#### Features

- Tree view of all project units
- Shows interface and implementation uses clauses
- **Uses / Used By view modes** - toggle between forward and reverse dependencies
- **Dependency depth indicator** - shows each unit's position in the dependency chain
- **Impact Analysis panel** - shows direct/transitive dependents and risk level for selected unit
- **Respect conditional compilation** - optionally reads project defines and evaluates `{$IFDEF}`, `{$IFNDEF}`, `{$IF Defined(...)}` blocks to exclude code that wouldn't compile for the current project
- Circular reference detection with enhanced display
- **Export circular references** - save analysis to CSV or TXT for documentation and tracking
- **Export Graph** - export a Graphviz DOT dependency graph rendered as PNG (requires Graphviz)
- **Layer violation detection** - enforce architectural boundaries with configurable layer rules
- Double-click to open unit

#### How to Use

1. Enable in Options
2. Open via Tools > DDevExtensions > Dependency Viewer...
3. Click "Scan Project" to analyze dependencies
4. Use the radio buttons to switch between "Uses" and "Used By" views
5. Toggle "Show Depth" to display dependency depth numbers

#### View Modes

| Mode | Description |
|------|-------------|
| Uses | Shows what units each unit depends on (forward dependencies) |
| Used By | Shows what units depend on each unit (reverse dependencies) |

The "Used By" view answers the question "What would break if I changed this unit?"

#### Understanding Dependency Depth

When "Show Depth" is enabled, each unit displays a depth number:

```
[0] SysUtils        <- No project dependencies (only RTL/VCL)
[0] Classes         <- No project dependencies
[1] MyUtils         <- Depends only on depth-0 units
[2] DataModule      <- Depends on MyUtils (depth 1)
[3] MainForm        <- Depends on DataModule (depth 2)
```

**Use cases for depth:**
- Identify units that pull in long dependency chains
- Find natural architectural layers
- Spot potential circular dependency risks (units at same depth referencing each other)

Only project units are scanned, so RTL and VCL units do not appear; the depth counts project units only.  Every unit of a cycle shows the same depth: one more than the deepest unit the cycle uses outside itself (since 3.26.40).

#### Understanding the Tree Display

Units involved in any circular reference are marked with `(!)`:

```
(!) [1] ReportsFrm      <- In at least one cycle
(!) [3] MainFrm         <- In at least one cycle
[0] CompanyData         <- Not in any cycle
[0] dmImages            <- Not in any cycle
```

When expanded, child nodes show `[interface]` or `[implementation]`:

```
(!) [2] MyUnit
+-- [1] SysUtils [interface]
+-- [1] Classes [interface]
+-- [0] MyOtherUnit [implementation]
```

#### Circular Reference Detection

Circular references are displayed in the right panel with enhanced information:

```
UnitA -[I]-> UnitB -[impl]-> UnitC -[I]-> UnitA
```

| Marker | Meaning |
|--------|---------|
| `-[I]->` | Dependency via interface uses clause |
| `-[impl]->` | Dependency via implementation uses clause |

The "Circular References" label is color-coded by severity:

| Count | Color | Meaning |
|-------|-------|---------|
| 0 | Green | No circular references - healthy codebase |
| 1-9 | Normal | Few cycles - manageable |
| 10-99 | Orange | Moderate cycles - attention needed |
| 100+ | Red | Many cycles - significant architectural issue |

This helps identify how to break the cycle - moving a reference from interface to implementation often resolves circular dependencies.

#### Circular Reference Interaction

- **Initial view**: Units in any cycle show `(!)` prefix automatically
- **Click** a circular reference to mark those specific cycle members with `>>> <<<` markers:
  ```
  >>> [1] ReportsFrm <<<
  ```
- **Double-click** a circular reference to open the first unit in the IDE editor
- Click a different circular reference to update the markers
- Markers clear when you click elsewhere in the list

#### Auto-sizing

The tree panel automatically sizes to fit the longest unit name after scanning. The splitter remains draggable for manual adjustment.

#### Impact Analysis Panel

**Purpose:** Answers the question "What breaks if I change this unit?"

When you click any unit in the tree, the Impact Analysis panel (top-right) shows how risky it would be to modify that unit.

**What the fields mean:**

| Field | What It Tells You |
|-------|-------------------|
| **Unit** | The unit you selected |
| **Direct dependents** | How many units have `uses ThisUnit` in their code |
| **Total affected** | All units that might need retesting if you change this unit |
| **Risk** | How careful you need to be (color-coded) |

**Why is "Total affected" sometimes higher than "Direct dependents"?**

This is the **ripple effect**. If you change UnitA:
- Units that directly use UnitA need retesting (direct dependents)
- But units that use *those* units might also be affected (transitive)

Example: You change `dmData`. Forms that use `dmData` might behave differently. And forms that use *those* forms might also be affected.

**Risk Levels:**

| Level | Color | Count | What To Do |
|-------|-------|-------|------------|
| Safe | Green | 0 | Change freely - nothing uses this unit |
| Low | Light Green | 1-3 | Low risk - minor testing needed |
| Medium | Orange | 4-10 | Be careful - test affected areas |
| High | Red | 11+ | High risk - thorough testing required |

**Example:**

```
Impact Analysis:
  Unit: dmCurrent
  Direct dependents: 37
  Total affected: 38 units    [Red] Risk: High
```

This tells you:
- 37 units have `uses dmCurrent` in their code
- 38 units total could be affected (37 direct + 1 that uses one of those 37)
- **Risk is High** - be very careful modifying this unit, test thoroughly

**Compare to a safe unit:**

```
Impact Analysis:
  Unit: MyHelperUtils
  Direct dependents: 0
  Total affected: 0 units    [Green] Risk: Safe
```

This unit can be changed freely - nothing depends on it.

**When to use Impact Analysis:**

1. **Before modifying a unit** - Check the risk level first
2. **Before refactoring** - Identify which units are safe to change
3. **Architecture review** - Units with very high impact may be too central (tight coupling)
4. **Planning testing** - Know which areas need testing after a change

#### Why Circular References Matter

Circular references can cause:
- **Compilation order issues** - the compiler may fail or produce unexpected results
- **Initialization order problems** - unit initialization sections may run in wrong order
- **Tight coupling** - makes code harder to maintain, test, and refactor
- **Memory/resource issues** - can prevent proper cleanup in finalization sections

#### How to Analyze a Cycle

1. **Click on a circular reference** to see which units are involved
2. **Look at the arrows** to understand the dependency direction:
   ```
   UnitA -[impl]-> UnitB -[I]-> UnitA
   ```
   This means: UnitA uses UnitB in implementation, UnitB uses UnitA in interface

3. **Interface cycles are worse** than implementation cycles:
   - `-[I]->` (interface) = tight coupling, harder to break
   - `-[impl]->` (implementation) = looser coupling, often acceptable

#### Strategies to Fix Circular References

**1. Move uses to implementation section**
```pascal
// Before: UnitA interface uses UnitB
interface
uses UnitB;  // Creates tight coupling

// After: Move to implementation if possible
implementation
uses UnitB;  // Looser coupling, may break the cycle
```

**2. Extract shared types to a common unit**
```
Before:  UnitA <-> UnitB (both need TSharedType)
After:   UnitA -> SharedTypes <- UnitB (no cycle)
```

**3. Use interfaces instead of concrete classes**
```pascal
// Before: UnitA uses UnitB for TConcreteClass
// After: UnitA uses IMyInterface from a separate unit
//        UnitB implements IMyInterface
```

**4. Pass dependencies as parameters**
```pascal
// Before: UnitB uses UnitA to access GlobalObject
// After: Pass the object as a parameter to UnitB's procedures
```

**5. Use events or callbacks**
```pascal
// Before: UnitB directly calls UnitA.DoSomething
// After: UnitB raises an event, UnitA subscribes to it
```

#### Prioritizing Fixes

1. **Start with interface cycles** (`-[I]->`) - these are the most problematic
2. **Focus on units with many cycles** - look for units appearing in multiple circular references
3. **Implementation-only cycles** (`-[impl]->`) are often acceptable and can be left alone
4. **Short cycles** (2 units) are usually easier to fix than long chains

#### Configuration Options

- **Enabled**: Master switch for the feature
- **Respect conditional compilation**: When enabled, the scanner reads the project's conditional defines and evaluates `{$IFDEF}`, `{$IFNDEF}`, `{$IF}`, `{$ELSE}`, `{$ELSEIF}`, and `{$ENDIF}` blocks. Uses clauses inside inactive conditional blocks are excluded from the dependency analysis.

#### Conditional Compilation Support

When "Respect conditional compilation" is enabled (default), the Dependency Viewer:

1. **Reads project defines** from the `.dproj` file (e.g., `DEBUG`, `RELEASE`, `DBiAdmin`)
2. **Evaluates conditional directives** in the uses clauses:
   - `{$IFDEF X}` - includes if X is defined
   - `{$IFNDEF X}` - includes if X is NOT defined
   - `{$IF Defined(X)}` - includes if X is defined
   - `{$IF Defined(X) or Defined(Y)}` - includes if X OR Y is defined
   - `{$IF Defined(X) and Defined(Y)}` - includes if X AND Y are defined
   - `{$ELSE}`, `{$ELSEIF}`, `{$ENDIF}` - handled correctly
   - Since 3.24.16 it also knows the compiler's predefined symbols, follows in-unit `{$DEFINE}` / `{$UNDEF}`, `{$I}` include files and `(*$...*)` directives, binds `NOT` to its own term, includes a unit under an `{$IF}` or `{$ELSEIF}` expression it cannot judge, and counts both branches of `{$IFOPT}`

3. **Excludes inactive code** from dependency analysis

Circular references are reported once per strongly-connected group of units, not once per member (since 3.24.16).

**Example:**
```pascal
uses
  SysUtils,
  {$IFDEF DBiAdmin}
  AdminModule,    // Only included when analyzing DBiAdmin project
  {$ENDIF}
  {$IFDEF DBiWorkflow}
  WorkflowModule, // Only included when analyzing DBiWorkflow project
  {$ENDIF}
  CommonUnit;
```

When analyzing the DBiAdmin project (which defines `DBiAdmin`), only `SysUtils`, `AdminModule`, and `CommonUnit` are included. `WorkflowModule` is excluded because `DBiWorkflow` is not defined.

**Benefits:**
- Eliminates false positive circular references caused by conditional code for other applications
- Shows accurate dependencies for the specific project being analyzed
- Useful for codebases with shared units used across multiple applications

**When to Disable:**
- If you want to see ALL possible dependencies regardless of current project defines
- If the project doesn't use conditional compilation in uses clauses

#### Export Circular References

The Dependency Viewer can export circular reference analysis to external files for documentation, sharing with team members, or tracking progress over time.

**How to Export:**

1. Click "Scan Project" to analyze dependencies
2. Click the "Export..." button next to the circular references list
3. Choose a location and filename
4. Select the format (CSV or TXT)

**CSV Format:**
```csv
Cycle,Unit1,Arrow1,Unit2,Arrow2,Unit3,Arrow3,Unit4
1,UnitA,-[I]->,UnitB,-[impl]->,UnitA,,
2,FormA,-[I]->,FormB,-[I]->,FormC,-[impl]->,FormA
```

- Each row represents one circular reference
- Units and arrows are in separate columns for easy filtering/sorting in Excel
- `-[I]->` indicates interface dependency
- `-[impl]->` indicates implementation dependency

**TXT Format:**
```
Circular References Export
==========================
Generated: 2026-01-06 14:30:00
Project: MyProject.dproj

Total Circular References: 3

1. UnitA -[I]-> UnitB -[impl]-> UnitA
2. FormA -[I]-> FormB -[I]-> FormC -[impl]-> FormA
3. DataModule -[impl]-> ReportsFrm -[I]-> DataModule
```

- Human-readable format with header information
- Useful for documentation and code reviews
- Can be included in technical debt reports

**Use Cases:**
- Track circular reference count over time
- Share analysis with team members who don't have DDevExtensions
- Include in code review documentation
- Create baseline before refactoring efforts

#### Export Graph (Graphviz DOT)

The Dependency Viewer can export a visual dependency graph as a PNG image using Graphviz.

**Prerequisite:** Graphviz must be installed. Download it from: https://graphviz.org/download/

The "Export Graph..." button only appears when `dot.exe` is detected on the system (checked in common install locations and the system PATH).

**How to Export:**

1. Click "Scan Project" to analyse dependencies
2. Click the "Export Graph..." button (bottom of right panel)
3. Choose a location and filename (saved as `.dot` format)
4. A PNG is automatically rendered and opened in your default image viewer

**Graph Visual Conventions:**

| Element | Meaning |
|---------|---------|
| Light green box | Project unit (source file found) |
| Light blue box | A unit read without a source file (rare: only project files are scanned, so RTL units are not drawn; the legend shows it only when one is drawn) |
| Red-bordered box | Unit involved in a circular reference |
| Solid blue edge | Interface uses dependency |
| Dashed green edge | Implementation uses dependency |

A legend subgraph is included in the output explaining these conventions.

**Example Output:**

```
digraph Dependencies {
  rankdir=LR;
  "MainForm" [label="MainForm", fillcolor=lightgreen];
  "DataModule" [label="DataModule", fillcolor=lightgreen];
  "Utils" [label="Utils", fillcolor=lightgreen];
  "MainForm" -> "DataModule" [style=solid, color=blue];
  "DataModule" -> "Utils" [style=dashed, color=forestgreen];
}
```

**Use Cases:**

- Get an at-a-glance architectural overview of your project
- Include dependency diagrams in project documentation
- Identify tightly coupled clusters of units visually
- Share architecture visualisations with team members

*Version: 3.15.5 – 23 April 2026*

#### Layer Violation Detection

Layer violation detection enforces architectural boundaries by checking that units only depend on units in allowed layers.

**What is Layer Architecture?**

Many projects organize code into logical layers:

```
┌─────────────────────────────────────┐
│         Presentation Layer          │  Forms, Frames, UI components
├─────────────────────────────────────┤
│          Business Layer             │  Business logic, rules, calculations
├─────────────────────────────────────┤
│           Data Layer                │  Data modules, database access
├─────────────────────────────────────┤
│          Common/Shared              │  Utilities, constants, types
└─────────────────────────────────────┘
```

**Layer Rules:**
- Presentation can use Business, Data, and Common
- Business can use Data and Common
- Data can use only Common
- Common has no project dependencies

**What is a Layer Violation?**

A layer violation occurs when a unit depends on a unit in a layer it shouldn't access:

```
❌ Data layer unit uses Presentation layer unit
   dmData uses MainForm  <- VIOLATION!

❌ Common layer unit uses Business layer unit
   Utils uses Calculator <- VIOLATION!
```

**Violation Detection Criteria:**

A violation is reported when ALL of these conditions are met:

1. **Source unit matches a layer pattern** - The unit containing the `uses` clause is assigned to a layer
2. **Target unit matches a different layer pattern** - The unit being used is assigned to a different layer
3. **Dependency is not allowed** - The checkbox in the dependency matrix (From row, To column) is unchecked

Units that don't match any layer pattern are ignored (no violations reported for them). Dependencies between units in the same layer are always allowed.

**How to Configure Layers:**

1. Click "Layers..." button to open the Layer Configuration dialog
2. Add layers with descriptive names (e.g., "Presentation", "Business", "Data", "Common")
3. For each layer, define patterns to match unit names:
   - `*Frm` - matches any unit ending in "Frm"
   - `Frm*` - matches any unit starting with "Frm"
   - `dm*` - matches data modules
   - `*Utils` - matches utility units
   - Wildcards: `*` (any characters), `?` (single character)
4. Use the dependency matrix to define allowed dependencies:
   - Check the box where row layer can depend on column layer
   - Unchecked = dependency not allowed (will report violations)

**Example Configuration:**

| Layer | Patterns |
|-------|----------|
| Presentation | `*Frm`, `*Form`, `Frme*` |
| Business | `*Calc`, `*Manager`, `*Service` |
| Data | `dm*`, `*DataModule` |
| Common | `*Utils`, `*Consts`, `*Types` |

**Dependency Matrix:**

| From \ To | Presentation | Business | Data | Common |
|-----------|--------------|----------|------|--------|
| Presentation | - | ✓ | ✓ | ✓ |
| Business | | - | ✓ | ✓ |
| Data | | | - | ✓ |
| Common | | | | - |

**How to Check for Violations:**

1. Configure layers (click "Layers...")
2. Click "Scan Project" to analyze dependencies
3. Click "Check Layers" to detect violations
4. Violations appear in the Layer Violations list:
   ```
   dmData -> MainFrm [interface] - Data cannot use Presentation
   Utils -> Calculator [implementation] - Common cannot use Business
   ```

**Understanding Violation Display:**

```
SourceUnit -> TargetUnit [clause] - FromLayer cannot use ToLayer
```

| Part | Meaning |
|------|---------|
| SourceUnit | The unit with the forbidden dependency |
| TargetUnit | The unit being incorrectly used |
| [interface] | Dependency is in interface uses clause |
| [implementation] | Dependency is in implementation uses clause |
| FromLayer | The layer of the source unit |
| ToLayer | The layer of the target unit |

**Real-World Example:**

A data module `dmCurrent` was modified to include `MainFrm` in its implementation uses clause:

```pascal
implementation
uses
  CompanyData, UsersData, MainFrm,  // <- violation added for testing
  gllFunctions;
```

After clicking "Check Layers", the detector reported:

```
Layer Violations: 1 found
dmCurrent (DataAccess) -> MainFrm (UI) [implementation]
```

**What this tells us:**

| Finding | Explanation |
|---------|-------------|
| `dmCurrent` | The data module containing the problematic `uses` clause |
| `(DataAccess)` | Matched to DataAccess layer via the `dm*` pattern |
| `MainFrm` | The form unit being incorrectly referenced |
| `(UI)` | Matched to UI layer via the `*Frm` pattern |
| `[implementation]` | The dependency is in the implementation section (not interface) |

**Why this is a violation:** According to the default layer rules, DataAccess units can only depend on Core utilities. A data module should never reference a form directly - this creates tight coupling and makes the data module dependent on the UI layer, inverting the proper dependency direction.

**How to fix:** Remove `MainFrm` from `dmCurrent`'s uses clause. If the data module needs to trigger UI actions, use events, callbacks, or an intermediary Business layer service instead.

**Export Violations:**

Click "Export..." next to the violations list to save violations to CSV or TXT format for documentation and tracking.

**Default Configuration:**

Click "Defaults" in the Layer Configuration dialog to load a standard 4-layer architecture:
- Presentation (forms, frames)
- Business (managers, services)
- Data (data modules)
- Common (utilities, constants)

**Configuration Storage:**

Layer configuration is saved to `LayerConfig.txt` in the application data directory (`%APPDATA%\DDevExtensions`) and persists across IDE sessions.  Since 3.24.16 it is written atomically, rule matching is case-insensitive, a fully ticked row is stored as no rule line, rule lines for layers not under `[Layers]` are kept, and Defaults honours Cancel.

**Benefits:**
- Enforce architectural boundaries automatically
- Catch violations early before they become embedded
- Document intended architecture through configuration
- Track architectural debt over time
- Guide new team members on proper dependencies

---

### Disable Package Cache

**Purpose:** Disables the IDE's package caching mechanism.

**Default:** OFF

**Location:** Options > DDevExtensions > Extended IDE Settings

**Use Case:** Resolves issues where packages aren't reloaded after changes.

**Notes:** Takes effect at the next IDE start ( the cache is read at start-up ).  `DDevExtensions.DisabledFeatures=DSUFeatures` turns it off too ( since 3.26.25 ).  If the IDE's package-cache routines are not found ( a RAD Studio update renamed one ), nothing is patched and the reason goes to the debug output.

---

### Disable Source Formatter Hotkey

**Purpose:** Prevents accidental triggering of the IDE's built-in source formatter (Ctrl+D by default).

**Default:** OFF

**Location:** Options > DDevExtensions > Extended IDE Settings

**Note:** Only affects the hotkey. You can still format via the menu.

---

### Don't Break on Spawned Processes

**Purpose:** Prevents the debugger from breaking into child processes started by your application.

**Default:** OFF

**Location:** Options > DDevExtensions > Extended IDE Settings

**Use Case:** When debugging applications that launch other executables.

---

### Editor Tab Double-Click Action

**Purpose:** Configures the behavior when double-clicking an editor tab.

**Default:** Zoom

**Location:** Options > DDevExtensions > Extended IDE Settings

#### Options

| Setting | Behavior |
|---------|----------|
| None | No action |
| Zoom | Maximize editor, hide other panels |
| Super Zoom | Maximum editor space, minimal UI |

**Usage:** Double-click any editor tab to toggle zoom. Double-click again to restore.

---

### Enhanced Key Bindings

**Purpose:** Provides additional keyboard shortcuts and improved cursor navigation for more efficient code editing.

**Default:** ON

**Location:** Options > DDevExtensions > Key Bindings

#### Available Bindings

| Shortcut | Action | Option |
|----------|--------|--------|
| Tab | Indent selected lines | Tab Indent |
| Shift+Tab | Unindent selected lines | Tab Indent |
| Home | Toggle between line start and first non-whitespace | Extended Home |
| Ctrl+Left/Right | Improved word navigation | Extended Ctrl+Left/Right |
| Ctrl+Alt+Shift+Up | Move line/block up | Move Line/Block |
| Ctrl+Alt+Shift+Down | Move line/block down | Move Line/Block |
| Ctrl+Alt+PgUp | Find declaration at cursor | Find Declaration on Caret |
| Ctrl+Shift+Up | Jump to interface section | Section Toggle |
| Ctrl+Shift+Down | Jump to implementation section | Section Toggle |

#### Configuration Options

- **Active**: Master switch for all key bindings
- **Tab Indent**: Enable Tab/Shift+Tab to indent/unindent selected code
- **Indent Single Line**: Also indent when only one line is selected
- **Extended Home**: Toggle between BOL and first non-whitespace
- **Switched Extended Home**: Reverse the Extended Home behavior
- **Extended Ctrl+Left/Right**: Smarter word boundary detection
- **Move Line/Block**: Enable Ctrl+Alt+Shift+Up/Down to move code
- **Find Declaration on Caret**: Enable Ctrl+Alt+PgUp to find declaration
- **Section Toggle**: Enable Ctrl+Shift+Up/Down to jump between interface and implementation sections

#### Usage Tips

1. **Tab Indentation**: Select multiple lines, then press Tab to indent or Shift+Tab to unindent. Works with block selections.

2. **Extended Home**: Press Home once to go to first non-whitespace character. Press again to go to column 1.

3. **Move Line/Block**: Place cursor on a line (or select multiple lines), then use Ctrl+Alt+Shift+Up/Down to move the entire block without cut/paste.

4. **Section Toggle**: Press Ctrl+Shift+Up to jump to the `interface` keyword, or Ctrl+Shift+Down to jump to the `implementation` keyword. Works from anywhere in the unit.

#### 64-bit IDE Note

On the 64-bit IDE, when a bound key falls through unhandled, DDevExtensions applies its built-in Home/Tab fallback directly instead of chaining to another plugin's binding for the same key. The legacy next-binding probe (`GetNextBindingRec`) crashes the 64-bit IDE — its `TKeyBindingRec.Next` field is 32-bit and cannot hold an x64 pointer — so it is used on the 32-bit IDE only (since 3.21.10).

---

### External Mod Monitor

**Purpose:** Monitors project directories in real-time for externally modified files and silently refreshes them in the IDE without requiring an Alt-Tab focus change.

**Default:** ON

**Location:** Options > DDevExtensions > External Mod Monitor

**Credit:** The idea comes from [VSoft.ExternalModDetector](https://github.com/VSoftTechnologies/VSoft.ExternalModDetector) by VSoft Technologies (Apache 2.0 licence).  This is an independent implementation; no VSoft source is included.

#### How It Works

When a project is opened, the monitor begins watching its directory using the Windows `ReadDirectoryChangesW` API on a background thread. When a monitored file is modified externally (e.g., by an AI assistant, version control operation, or another editor), the change is detected and the file is silently refreshed in the IDE via `IOTAModule.Refresh`.

Since 3.24.16 it watches the folder of every unit in the open projects, not only the project folder (each folder once, however many projects share it), through an I/O completion port, so there is no limit of 62 folders.  It re-syncs with the open projects every 5 seconds, which also attaches save tracking to modules opened since; counts saves made by rename or delete-and-recreate; notices `.dfm`-only changes; and ignores the IDE's own saves.  Since 3.26.27 an IDE save is recognised by the file's write time, not by a two-second window, so another program's write straight after a save is still picked up (on a network share, which can report a cached write time, the save is trusted for ten seconds).  Switching the monitor off drops the changes waiting to be refreshed.  On the 64-bit IDE, where the IDE notifier is not registered, newly opened projects are picked up by that re-sync within a few seconds, and files changed during a compile are not held back until it ends.

#### Options

- **Active**: Enable or disable the monitor. Turn off if Embarcadero fixes the IDE's own detection.
- **Debounce interval (ms)**: Time to wait after the last detected change before refreshing (default: 200ms). Prevents reload storms during batch operations like `git checkout`.
- **Monitored extensions**: Semicolon-separated list of file extensions to monitor (default: `.pas;.inc;.dfm;.dpr;.dproj;.dpk`).  Since 3.26.27 a change applies when the options are saved; before, it needed an IDE restart.
- **Show notification on refresh** (New in 3.13.4): When enabled, a Windows balloon notification appears listing the filenames that were refreshed. Shows up to 5 filenames with a summary for additional files. Enabled by default.
- **Load grace period (ms)** (New in 3.13.5): Time to suppress file change events after a project is opened (default: 3000ms). Prevents spurious notifications caused by the IDE normalising `.dproj` files during project group loading. Minimum 500ms.

#### Safety Features

- **Unsaved changes protected**: Files with unsaved editor changes are never silently overwritten.  Since 3.24.16 every module editor is checked (form designer and project included), not only source editors.  Since 3.26.27 a project with unsaved Project Options is not refreshed either: no editor reports those as modified, so a `.dproj` written by a command-line build (a new build number) reloaded the project and lost them.  A refresh held back for unsaved changes is logged (`OutputDebugString`, visible in DebugView).
- **Compile suppression**: During a compile, changes to project files (`.dproj`, `.dpr`, `.dpk`, `.groupproj`), which the build itself may write, are ignored.  Since 3.26.27 changes to other files are held and refreshed when the compile ends; before, they were dropped and the editor kept the old text.  32-bit IDE only (see the 64-bit limits above).
- **Project load grace period**: File change events arriving within the grace period after project load are silently discarded, preventing spurious notifications from IDE-initiated file writes.
- **Reference counting**: Multiple open projects sharing the same directory only create one watch.

#### Typical Use Cases

1. **AI-assisted development**: Claude Code or other AI tools edit source files while the IDE is focused — changes appear immediately.
2. **Git operations**: After `git pull`, `git checkout`, or `git stash pop`, modified files refresh without Alt-Tab.
3. **External editors**: Editing a `.pas` file in Notepad, VS Code, or another tool while the IDE is open.

#### Can Be Disabled Via

- Options checkbox (persisted in configuration XML)
- Environment variable: `DDevExtensions.DisabledFeatures=ExternalModMonitor`

---

### File Cleaner

**Purpose:** Automatically removes unnecessary files after saving.

**Default:** ON

**Location:** Options > DDevExtensions > File Cleaner

#### Files Removed

- `.ddp` files
- Empty `Model` folders (off by default since 3.24.16: an empty Model folder is usually deliberate; modules not yet saved to disk are skipped)
- Empty `__history` folders

A folder that is a junction or symbolic link is never removed (since 3.26.40): removing one removes the link even when its target holds files.

**64-bit IDE:** a module opened after the IDE started is cleaned after its saves only once DFM Link Guard or External Mod Monitor has picked it up ( within a few seconds, when either is on ); see "Features inactive on the 64-bit IDE host".

---

### Find Unit / Use Unit Replacement Dialog

**Purpose:** Replaces standard Find Unit and Use Unit dialogs with enhanced versions.

**Default:** ON

**Access:** File > Use Unit (Ctrl+Shift+A)

**Platform:** 32-bit IDE only.  In the 64-bit IDE the replacement cannot be installed, and since 3.26.23 the option is shown disabled and labelled "( 32-bit IDE only )".

#### Enhancements

- Faster search
- Better filtering
- Preview of unit contents
- Fuzzy matching

---

### Force Close the IDE ( Ctrl + close )

**Purpose:** Ends a 32-bit IDE that is slow or stuck in its shutdown.

**Default:** Always on in the 32-bit IDE; not available in the 64-bit IDE.  No option; `DDevExtensions.DisabledFeatures=DSUFeatures` turns it off.

**How it works:** Hold **Ctrl** while closing the IDE's main window ( the close button, Alt+F4 or File > Exit ).  When the close goes ahead ( every save prompt answered, nothing cancelled ), the IDE process is killed at once.

**Warning:** A kill skips the IDE's own shutdown: the desktop, the IDE options and any other setting saved on exit are NOT saved, and experts and packages are not unloaded.  Holding Ctrl by accident while closing the IDE loses those changes.

Also, when an `OnCloseQuery` or `OnClose` handler raises an exception while the main window closes, the IDE shows the error and asks whether to kill the process.

The close itself is the IDE's own: since 3.26.25 the hook calls the IDE's `TCustomForm.Close` and adds only the two cases above ( it used to replace `Close` for every form with a copy of it ).

---

### Kill dexplore.exe on IDE Exit

**Purpose:** Terminates Document Explorer processes when closing the IDE.  Delphi 2007 to XE7 only: XE8 replaced the Document Explorer, so since 3.26.36 the option is not shown on later IDEs.

**Default:** ON

**Location:** Options > DDevExtensions > Extended IDE Settings

---

### Sort Projects in Group (New in 3.21.9)

**Purpose:** Alphabetises the member projects of the **currently open project group** so they list in name order in the Project Manager.

**Default:** ON

**Location:** Tools > Sort Projects in Group...

#### How it works

The IDE has no API for reordering a project group's members and only reads the order from the `.groupproj` when the group is opened. The command therefore:

1. Saves the active project group.
2. Sorts the text before closing anything, then writes a time-stamped backup (`<name>.groupproj.<yyyymmdd-hhnnss>.bak`; an earlier backup is never overwritten, and if the backup cannot be written nothing is changed) and replaces the `.groupproj` atomically, keeping its BOM — with the projects sorted across **all three** places each project is listed (the `<ItemGroup>`, the per-project `<Target>` blocks, and the `Build`/`Clean`/`Make` `CallTarget` lists; the Project Manager order follows the `<Target>`/`CallTarget` sections, so sorting the `<ItemGroup>` alone has no effect).  Since 3.24.16 whole blocks are moved verbatim and only the names in the `CallTarget` lists are reordered, so `DependsOnTargets` build dependencies, the IDE's sanitised target names, indentation and line breaks are kept.
3. Closes and reopens the group so the IDE reloads the new order (the group is always reopened, even after a failure), then reselects the previously active project.

A confirmation prompt warns that the group will be reloaded and that the build order changes.  The command no-ops (with a message) when the projects are already sorted or the group has fewer than two members. Disable via `DDevExtensions.DisabledFeatures=ProjectGroupSorter`.

---

### Parallel Build All (New in 3.25.16)

**Purpose:** Builds the projects of a project group several at a time when the IDE's **Build All Projects** is used, instead of one after another.

**Location:** Project > Build All Projects, and Build All on a project group's right-click menu in the Project Manager (the IDE's own commands; nothing new in the menus).  Settings: Options > DDevExtensions > Parallel Build All.

**IDE versions:** tested on Delphi 13 only; see **Delphi Version Support** below before using it on another version.

**Measured** (Release, Win64, a group of 24 independent applications, 12 logical CPUs): the one-at-a-time build took 145 seconds; 4, 8 and 12 at a time took 52, 38 and 35.  With EurekaLog post-processing: 209 seconds against 73, 53 and 48.  Eight is the default because more gains little.  A group of three small projects gained under a second.

#### Delphi Version Support

> **Only Delphi 13 has been tested.**  On every other version this feature has never been compiled or run.  If it misbehaves there, switch it off (Options > DDevExtensions > Parallel Build All > Active, or `DDevExtensions.DisabledFeatures=ParallelBuild`) and Build All is the IDE's own again.

| IDE | Status |
|-----|--------|
| Delphi 13, 64-bit IDE | **Tested** live on 2026-11-10: main menu and Project Manager, a 24-project and a 3-project group |
| Delphi 13, 32-bit IDE | **Tested** live on 2026-11-10 |
| Delphi 10.3, 10.4, 11, 12 | The units are in those projects; **never compiled or run** (only Delphi 13 is installed where this was written).  The code needs 10.3 or later and is not known to use anything newer |
| Delphi 10.2 and earlier | **Not supported**: the 10.2 project can no longer compile the shared code |

**EurekaLog below Delphi 13:** the default `ecc32.exe` folder for each IDE (`Studio29` for Delphi 12, `Studio28` for 11, `Studio27` for 10.4, `Studio26` for 10.3) is an assumption, not a checked fact.  If it is wrong the EurekaLog step is skipped with a note in the Messages view; set the path on the options page.

#### How It Works

1. All files are saved, as the IDE does before a build.
2. Each project is built with MSBuild in its own process, with the project's active configuration and platform and the environment of the IDE's `bin\rsvars.bat`.  This is a command-line build of each project, so build events run and the build number auto-increments as they do under MSBuild.
3. Order: a project waits for the projects the group says it depends on; a package waits for the packages of the group that it requires; an application or DLL waits for every package in the group.  Everything else builds as soon as a slot is free.
4. Two projects that write their DCUs to the same folder are never built at the same time.  Projects that set no DCU output folder write each DCU beside its unit's source, which can be a unit they share, so they build one at a time ( since 3.26.22 ).  A project or dependency the group names by an absolute path ( one on another drive ) is honoured like any other ( since 3.26.22 ).
5. A progress window lists every project with its state and time.  Its title gives the number of projects and the most that build at once ( "24 projects, up to 8 at a time" ), or "all 3 projects being processed" when the group is no larger than that limit.  **Cancel** stops the running builds (their MSBuild processes are ended) and starts no more.  The window stays open when the build ends, so the times and the total can be read; **Close** ( or Enter ) dismisses it.
6. Errors, warnings and hints are written to the Messages view in a **Parallel Build** group; double-click one to open the source line.

**A failed project does not stop the build.**  Unlike the IDE, which stops at the first failure, the projects that do not depend on the failed one are still built; those that do are listed as "not built" with the reason.

**Group order is not a dependency.**  The IDE builds a group top to bottom, so an application that needs a file another application or DLL of the group produces (an embedded DLL, a generated resource) works there by position alone.  Here only the rules in step 3 make a project wait: declare such a dependency in the group (Project Manager > right-click the project > Dependencies...).

#### EurekaLog

MSBuild does not run EurekaLog's post-processing, so Parallel Build All runs `ecc32` itself after a project builds, when all of these hold: the option is on, the configuration is `Release`, the project is an application or DLL (not a package), it has a `<Project>.eof` beside its `.dproj`, and it is not a DUnitX test runner.  A stub `.eof` that only names an `ExternalConfig` is followed to the real profile.

- `ecc32.exe` not found (EurekaLog not installed): the project still succeeds, with a note in the Messages view.
- `ecc32` fails: the project is reported **failed** with "do not deploy", because the file was built without EurekaLog.
- `ecc32` succeeds: the `.eldbg` file it leaves beside the output or the project is deleted.
- The built file is not where it was expected: the project is reported **failed**, because it was not post-processed.  The file is looked for as `<project name>.exe` or `.dll` in the project's `DCC_ExeOutput` folder, with `$(Platform)` and `$(Config)` replaced and, since 3.26.29, any other `$(NAME)` the build's environment defines (`$(BDSCOMMONDIR)`, `$(BDS)`, an environment variable) expanded as MSBuild does; the DCU folder used to keep two builds apart is worked out the same way.  An output folder using a macro the environment does not define, an MSBuild property defined elsewhere, or an output named differently from the project, is still not found.  Switch "Run EurekaLog" off for such a group.
- **Cancel** does not interrupt a running `ecc32`, which rewrites the built file in place; it is left to finish.  A cancel that arrives after MSBuild and before `ecc32` leaves the file built but not post-processed, and the project is reported as cancelled.

#### When the IDE's Own Build Runs Instead

Build All Projects falls back to the IDE's one-at-a-time build when: the feature is switched off; fewer than two projects are open; a project is not a Delphi `.dproj` or has never been saved; a program is being debugged (the IDE asks to end it first); a package of the group is loaded in the IDE as a design-time package (its `.bpl` is locked, so the IDE must build it); or the build environment cannot be read (a message says why first).  Nothing is saved before these checks.  Build All used again while a parallel build is running does nothing.

#### Options

| Option | Default | Meaning |
|--------|---------|---------|
| Active | On | Off gives the IDE's own Build All back |
| Projects built at the same time | 0 | 0 = automatic: one per logical CPU, up to 8.  1 to 32 sets it |
| Run EurekaLog ( ecc32 ) | On | The post-processing step described above |
| ecc32.exe | empty | Empty = EurekaLog's own folder for this IDE; the page shows the path in use and whether it exists |

Settings are stored in `%APPDATA%\DDevExtensions\ParallelBuild.xml` and apply to the next Build All.

- Environment variable: `DDevExtensions.DisabledFeatures=ParallelBuild` (the feature is then not loaded at all)

### IDE Path Sorter (New in 3.8.0, Enhanced in 3.9.0/3.9.1/3.13.4, Renamed in 3.11.3)

**Purpose:** Manages and organizes Delphi IDE library paths with sorting, editing, and backup/restore capabilities.

**Default:** ON

**Location:** Tools > IDE Path Sorter... (below Build Tools...)

#### Features

**Dual-Panel Interface:**
- **Left Panel (Original)**: Shows current registry paths in read-only mode, with path count in label
- **Right Panel (Working)**: Editable panel for arranging paths before applying, with path count in label

**Path Type Support:**
- Library Path
- Browsing Path
- Debug DCU Path
- HPP Output Directory
- Namespace Prefixes
- Package DCP Output
- Package DPL Output
- Translated Debug Library Path
- Translated Library Path
- Translated Resource Path

**Platform Support:**
- Win32, Win64, and any other platforms configured in the IDE
- Automatically detects available platforms from registry

**Platform Category Filter (New in 3.13.4):**
- Filter the Platform dropdown by category using checkboxes: All, Windows, Android, iOS, ARM, macOS, Linux
- **All** checkbox: when checked, all category checkboxes are checked and all platforms are shown
- Only categories with installed platforms appear as checkboxes
- Platforms containing "ARM" (WinArm64C, OSXARM64, iOSSimARM64) are grouped under ARM
- Windows appears first after All; remaining categories sorted alphabetically
- Checkbox selections persist across sessions via the registry

**Editing Capabilities:**
- **Sort Alphabetically (A-Z button)**: One-click alphabetical sorting
- **Move Up/Down/Top/Bottom**: Reorder selected entry using buttons
- **Drag and Drop**: Reorder entries by dragging with mouse
- **Delete Entry (right-click menu)**: Right-click any entry and select "Delete Entry" to remove it
- **Copy Original (>> button)**: Reset working panel to original order

**Duplicate Detection:**
- Duplicate paths are highlighted in **red bold text**
- Click any entry in working panel to highlight all matching entries in original panel
- Helps identify and remove redundant paths

**Path Count Display (New in 3.9.0):**
- Both panel labels display the current path count (e.g., "Original Paths: 73", "Working Panel: 73")
- Counts update automatically when paths are loaded, copied, sorted, or deleted
- Makes it immediately visible if counts differ between panels

**Deleted Entry Counter (New in 3.9.0):**
- Tracks number of entries manually deleted via right-click menu
- Compares deleted count against actual difference (Original - Working)
- Normal display: "Deleted: 3" when counts match
- Warning display: "Deleted: 2 (Expected: 5) WARNING!" when counts don't match
- Mismatch indicates paths were lost unexpectedly (e.g., during sorting)
- Counter resets when paths are loaded or copied from original

**Missing Path Detection (New in 3.9.0):**
- Paths in the original panel that are missing from the working panel are highlighted with **pink background and maroon bold text**
- Warning message displayed in status bar when path counts differ between panels
- Right-click on original panel and select **"Show Missing Paths..."** to see a list of all missing paths
- Helps identify when paths are accidentally lost during sorting or editing

**Resizable Panels (New in 3.9.0):**
- Drag the splitter between the Original and Working panels to resize panel widths
- Minimum panel size prevents panels from becoming too small

**Position/Size Persistence (New in 3.9.0):**
- Form position, size, and panel width are saved when closing
- Settings restored when reopening the tool
- Form stays within screen bounds even if monitor configuration changes

**Restart Reminder (New in 3.9.1):**
- When closing the form after applying changes, a reminder dialog is shown
- Reminds user that Delphi must be restarted for the path changes to take effect

**Backup System:**
- **Auto-backup**: Automatically creates backup before applying changes (configurable checkbox)
- **Manual backup**: Create named backups at any time with "Create Backup" button
- **Backup history**: ListView showing all backups with timestamp, path type, platform, and description
- **Restore**: Select a backup and click "Restore Selected" to restore paths
- **Delete backup**: Remove old backups from history

**Backup Storage:**
```
%APPDATA%\DDevExtensions\LibraryPathBackups<DelphiVersion>.v2.xml
```

Since 3.24.16 the history lives in this `.v2.xml` file, shared with the IDE Path Compactor.  The old `LibraryPathBackups<DelphiVersion>.xml` is imported into it once, read only, so an older build running beside this one cannot damage it; old entries keep their timestamp exactly as written.  The history is reloaded under a named mutex on every change and saved atomically, an unreadable file is set aside with a warning, and a "Before compaction" backup is never trimmed.  Apply and Restore refuse to overwrite paths changed since the list was loaded, and Restore backs up the value it replaces first.

#### Usage

1. Open **Tools > IDE Path Sorter...**
2. Select **Path Type** (e.g., Library Path) and **Platform** (e.g., Win32)
3. Original paths appear in the left panel and a copy in the right panel, both in their stored order ( since 3.26.22; the copy was sorted before, so an Apply made only to delete a path also re-sorted the rest )
4. Edit working panel:
   - Use A-Z to sort alphabetically
   - Use >> to copy original order
   - Drag or use buttons to reorder
   - Right-click and select "Delete Entry" to remove unwanted entries
5. Review for duplicates (shown in red)
6. Click **Apply Working Panel to Registry** to save changes
7. Confirm the warning dialog

#### Important Notes

- **Restart required**: For path changes to take effect, you must close and reopen Delphi.  Until then, do not press Save in Tools > Options ( Language > Delphi > Library ): the IDE keeps the old paths in memory and would write them back over the change ( the closing message says so since 3.26.22 )
- **Path order matters**: The first matching unit found wins during compilation
- **RTL/VCL paths**: Delphi's core paths should typically come first
- **Vendor paths**: Third-party component paths usually come after RTL/VCL
- **Project paths**: Custom project paths typically come last
- **Always backup**: Enable auto-backup to protect against mistakes

#### Tips

- Use this tool to clean up accumulated paths from uninstalled components
- Sort paths to make them easier to review and maintain
- Check for duplicates which can slow compilation and cause confusion
- Create a manual backup before major changes with a descriptive name

---

### IDE Path Compactor (New in 3.22.11)

**Purpose:** Shortens the IDE's library path strings, rather than reordering them. Companion to the IDE Path Sorter.

**Default:** ON

**Location:** Tools > IDE Path Compactor... (below IDE Path Sorter...)

#### Two different limits

The tool reports **two** lengths before and after, because two separate limits exist and they are fixed by different means:

| Limit | Measured on | Macros help? |
|---|---|---|
| **Stored length** - the IDE's "path too long" warning | the raw registry string, macros unexpanded | **Yes** |
| **Expanded length** - the `dcc32`/`dcc64` command line | the fully expanded string | **No** |

If you are hitting the compiler command-line limit, macro substitution will not help you - it shortens only the stored string. Both columns are still reported so that limit is visible rather than guessed.

#### What it does

**Macro substitution.** Finds directory prefixes repeated across entries and proposes `$(NAME)` variables for them. Saving is scored against the **stored** text each entry actually holds, so an entry already written as `$(BDS)\source\rtl` is left alone instead of being re-expressed - and made longer - under a new variable. Where a candidate prefix equals an existing macro's value, that macro is reused rather than a duplicate invented.

**Cleanup.** Reports, and optionally removes, three classes of entry.

#### Cleanup is conservative by design

All three removals are **opt-in and unticked by default**:

- **Remove duplicate entries** - compares expanded, normalised paths case-insensitively, within one path set only. Stronger than the Path Sorter's own check, which compares raw text and so cannot see `$(BDS)\source` and the equivalent literal path as the same directory.
- **Remove entries whose directory is missing** - platform-conditional folders are legitimately absent, and a folder on a disconnected share is not dead.  Since 3.26.27 it never removes Package DCP Output, Package DPL Output or HPP Output Directory: each names one folder the compiler creates, so a missing one is normal, and removing it wrote the setting back empty.
- **Remove entries whose macro is undefined (dead)** - the macro resolves nowhere at all.

Two safeguards apply to every removal:

1. **Re-verification immediately before writing.** The analysis may be minutes old by the time you press Apply. A share can reconnect or an installer finish in between, so every entry marked for removal is re-tested - the file system re-probed, the macro re-resolved - and any that now passes is kept. You are told how many were rescued.
2. **An explicit list before deletion.** Every entry to be removed is shown with its reason, and nothing is deleted until you confirm.

#### Divergent macros are never removed

RAD Studio keeps **two** independent user-variable lists - `Environment Variables` for the 32-bit IDE and `Environment Variables x64` for the 64-bit one - while the `Library\<Platform>` keys those macros resolve are shared between both IDEs.

A macro that this IDE cannot resolve but the other one can is therefore **not dead**: the entry still works in the other IDE. Such entries are reported as **divergent** and are never removed. The correct repair is to define the variable in both lists, which is what Apply does for every variable the Compactor creates.

Since 3.26.27 a macro is also divergent when both lists define it with **different values** (or only this IDE's list defines it), and so are `$(ProgramFiles)`, `$(CommonProgramFiles)` and the `PROCESSOR_ARCHITECTURE` variables, which Windows sets differently for a 32-bit and a 64-bit process, and any variable whose value uses one of these.  An entry using any of them is left exactly as it is: never removed, never counted as a duplicate and never rewritten, because this IDE's value says nothing about where it points in the other IDE.  Before, `$(X)\Lib` and a literal path to the same folder here counted as duplicates, and removing one could break the other IDE.

#### Backup and rollback

Every affected value is backed up before anything is written, into the **same history file the IDE Path Sorter uses** (`LibraryPathBackups<DelphiVersion>.v2.xml` since 3.24.16) - so one Restore list covers both tools.  "Before compaction" backups are never trimmed from it.  Nothing is written until Apply.

Apply is refused while the IDE's own Tools > Options dialog is open: that page holds its own in-memory copy of the library path and would write it back over your changes when committed.

An IDE restart is required after Apply. The running IDE captured its environment block at launch and will not see new variables until it restarts.

**Apply is all-or-nothing (since 3.24.16).** Every new value is built first; Apply is refused if any value changed since the analysis (checked again immediately before the first write); only the path sets it changes are backed up, and it stops if a backup fails; each write is verified by reading it back, and everything is undone on a failure.  An unticked proposed variable is not used in any rewritten entry.  Only macros that resolve the same in both IDEs and every session are reused, the other IDE's variable names count as taken, an existing Windows user variable is never overwritten, and relative entries are left alone.

#### Remove Unused... (New in 3.24.16)

Removes the variables the Compactor created that nothing refers to any more.  It searches every IDE registry setting, the Windows user environment and every open project's options, `.dproj` and option sets, and says plainly that closed projects were not searched.  A variable is deleted only from the places the Compactor wrote it.

### Method Separators (New in 3.23.15)

**Purpose:** Draws a faint horizontal line in the code editor above each top-level routine, so long units are easier to scan.

**Default:** ON

**Location:** Options > DDevExtensions > Method Separators

**Credit:** The idea comes from [Tulip Method Separators](https://github.com/SamerAssil/Tulip_Method_Separators) by Samer Assil (MIT licence).  This is an independent implementation built on DDevExtensions' own Pascal lexer; no Tulip source is included.

#### How It Works

The line is drawn across the top edge of the first line of each block.  When comments, compiler directives or attributes sit directly above a routine (no blank line between), the separator moves up above them, so a DocInsight block stays with the routine it documents.  A comment trailing code on the line above is not counted.

Separated by default, in the implementation section only:

- Procedures, functions, constructors, destructors and operators, including `class` methods.  Nested routines and anonymous methods are not separated.
- Class, record, object and interface declarations that have a body.  Forward declarations (`TFoo = class;`), short declarations (`EOops = class( Exception );`) and `class of` types are not.
- `initialization`, `finalization`, and a program's main `begin` block.

Alternative headers for one routine under `{$IFDEF}` / `{$ELSE}` count as one routine.  Only `.pas`, `.dpr` and `.dpk` files are marked; include files are not.

The editor buffer is read at most once per paint cycle and at most four times a second, and is rescanned only when its text has changed.  Typing, pasting and undo all update the lines within about a third of a second.

#### Options

- **Active**: Shows or hides the separators.  Takes effect immediately; no IDE restart.
- **Separate class, record and interface declarations**: Default on.
- **Separate initialization, finalization and main program block**: Default on.
- **Also separate declarations in the interface section**: Default off.  When on, types and standalone routine declarations in the interface section are separated; the methods declared inside a class are not.
- **Line style**: Dotted (default), dashed or solid.
- **Custom colour**: By default the colour is derived from the editor background: darker on a light theme, lighter on a dark one.  A custom colour too close to the background to be seen is replaced by the automatic colour.

#### Can Be Disabled Via

- Options checkbox (persisted in configuration XML)
- Environment variable: `DDevExtensions.DisabledFeatures=MethodSeparators`

#### Requirements

Delphi 11 or later: the code-editor paint API (`ToolsAPI.Editor`) first shipped in Delphi 11, so the Delphi 10.x projects cannot have it.  Tested on Delphi 13 (`D_D130`); listed in `D_D110` and `D_D120` too, which cannot be built on the build machine and are untested.  Drawn through the IDE's code-editor paint notifier (`INTACodeEditorEvents`), in the 32-bit and 64-bit IDE alike.

---

### Release Compiler Unit Cache

**Purpose:** Clears the compiler's internal unit cache before each build.

**Default:** OFF

**Location:** Options > DDevExtensions > Compilation

#### Options

- **Standard**: Releases basic cache
- **High**: More aggressive cache release

**Use Case:** Helps resolve rare caching issues where the compiler uses stale unit information.

---

### Remove Explicit* Properties

**Purpose:** Prevents ExplicitLeft, ExplicitTop, ExplicitWidth, and ExplicitHeight properties from being saved to DFM files.

**Default:** OFF

**Location:** Options > DDevExtensions > Form Designer

#### Benefits

- Reduces DFM file size
- Eliminates meaningless changes in version control
- Cleaner form files

#### Caution

These properties are used by the IDE for anchor calculations. Only enable if you understand the implications.

---

### Remove PixelsPerInch Property (New in 3.2)

**Purpose:** Prevents the PixelsPerInch property from being saved to DFM files.

**Credit:** Based on Fred Schetterer's work in the [DelphiPraxis fork](https://github.com/DelphiPraxis/DDevExtensions) (2021).

**Default:** OFF

**Location:** Options > DDevExtensions > Form Designer

#### Benefits

- Eliminates DPI-related phantom changes in version control
- Developers with different monitor DPI settings won't cause unwanted DFM modifications
- Forms opened on 4K monitors won't conflict with forms saved on standard monitors

#### How It Works

When enabled, the PixelsPerInch property is read from existing DFM files (for backward compatibility) but never written when saving. The IDE recalculates scaling at runtime based on the current display settings.

> **Note — only observable at non-96 DPI.** Delphi only writes `PixelsPerInch` to a DFM when the design-time DPI differs from 96 (the standard 100% scaling baseline). The RTL streams it conditionally: `PixelsPerInch <> USER_DEFAULT_SCREEN_DPI` (96) — see `System.Classes.TDataModule.DefineProperties` (and the equivalent in `TCustomForm`). Consequently, when you design at **100% scaling (96 DPI)** the IDE never emits `PixelsPerInch` in the first place, so this option has **no visible effect** there — there is nothing to strip. The feature only does observable work (and only matters for version control) when forms/data modules are designed on a **scaled / high-DPI display** (e.g. 125% → 120 DPI, 150% → 144 DPI). This is also why a fresh form or data module saved at 96 DPI shows no `PixelsPerInch` line regardless of this setting.

#### Delphi Version Compatibility (Fixed in 3.6.1)

This feature works in all supported Delphi versions:

| Delphi Version | Behavior |
|----------------|----------|
| **11.0+ (Alexandria)** | Full support - reads, applies, and strips PixelsPerInch using native RTL methods |
| **10.2-10.4 (Tokyo, Rio, Sydney)** | Compatibility mode - reads and discards PixelsPerInch from DFM files, never writes it |

**Cross-version team benefit:** If team members use different Delphi versions, enabling this feature ensures:
- Delphi 11+ users can open DFMs without PixelsPerInch causing issues
- Delphi 10.2-10.4 users can open DFMs that were created in Delphi 11+ (which contain PixelsPerInch) without "Unknown property" errors
- All saved DFMs will have PixelsPerInch stripped, maintaining consistency

#### When to Enable

- Teams with developers using different DPI/monitor configurations
- Projects experiencing frequent PixelsPerInch merge conflicts
- When using High DPI scaling features (Delphi 10.3+)
- **Teams with mixed Delphi versions (10.2-10.4 and 11+)**

---

### Remove TextHeight Property (New in 3.2)

**Purpose:** Prevents the TextHeight property from being saved to DFM files.

**Credit:** Based on work in the [DelphiPraxis fork](https://github.com/DelphiPraxis/DDevExtensions).

**Default:** OFF

**Location:** Options > DDevExtensions > Form Designer

#### Benefits

- Eliminates font-rendering related phantom changes
- Different machines with different font configurations won't cause unwanted DFM modifications
- Cleaner version control diffs

#### How It Works

When enabled, the TextHeight property is read from existing DFM files but never written when saving. TextHeight is purely informational and is recalculated at runtime based on the form's font.

#### When to Enable

- Teams experiencing frequent TextHeight changes in version control
- When DFM files show modifications after simply opening a form
- Projects where TextHeight changes cause merge conflicts

---

### Window Size Guides (New in 3.27)

**Purpose:** Draws dotted outlines of standard window sizes ( VGA 640 x 480, SVGA 800 x 600, XGA 1024 x 768 ... ) on the design surface around the form or frame being designed, each captioned with its size, so you can see at a glance whether a window fits a given screen.

**Credit:** The idea is XE Plus Pack's Resolution Selector ( JED Software ), re-implemented; no source from it is included.

**Default:** ON, showing VGA, SVGA, XGA and WXGA.

**Location:** Tools > DDevExtensions > Options... > Form Designer ( "Show window size guides around the designed form", and the list of sizes to show ).

#### How It Works

- `Source/FormDesignerHelpers/DesignerSizeGuides.pas` registers an `IDesignNotification`.  When a designer opens, or its selection or contents change, it places ONE unnamed, disabled `TGraphicControl` on the IDE's design surface, behind the designed window, starting at that window's outer top-left corner.  The control paints each chosen guide's right and bottom edges ( `psDot`, `clGray` ) and a `W x H` caption below its corner.
- The control belongs to the IDE's design surface, never to the designed form, so it cannot be streamed into a DFM.  It answers every hit test with "not here" ( `CM_HITTEST` ) and is disabled, so it is never the control under the mouse: clicks, rubber-band selection, drops and hints all reach the surface.
- As in the original, a guide shows where it reaches beyond the designed window; inside the window it is covered by the window itself.  The surface scrolls to show the largest chosen guide.
- A frame is measured by the IDE's window around it ( class `TWinControlForm` ); a data module gets no guides.
- The control is freed when its designer closes, when the option is switched off, and when DDevExtensions unloads ( its class lives in the DLL ).  Each control keeps its window's handle and is dropped as soon as that window has gone, since the IDE can report designer activity after a designer has closed.  Switching the guides on while a form is open shows them at the designer's next activity ( a click on the form ).
- Settings: `FormDesigner.xml`, properties `SizeGuides` and `SizeGuideNames` ( names separated by semicolons, from the list in `DesignerSizeGuides.cSizeGuides` ).

---

### Replace Open File At Cursor

**Purpose:** Enhances the "Open File At Cursor" feature with better file resolution and namespace support.

**Default:** OFF

**Location:** Options > DDevExtensions > Extended IDE Settings

#### Improvements

- Searches project paths, library paths, and browsing paths
- Supports XE2+ unit namespaces (e.g., `System.SysUtils`)
- Searches across all projects in the project group
- Falls back to standard file dialog if not found
- Relative search-path entries are taken from the project's folder by name; since 3.26.36 the IDE's current directory is neither changed nor searched first

---

### Show All Inheritable Modules

**Purpose:** Shows forms and data modules from all loaded packages in inheritance dialogs.

**Default:** OFF

**Location:** Options > DDevExtensions > Extended IDE Settings

---

### Show Project for Active File

**Purpose:** Highlights and expands the project containing the currently active file in Project Manager.

**Default:** ON

**Location:** Options > DDevExtensions > Extended IDE Settings

---

### Search Bar at the Top (New in 3.28)

**Purpose:** Shows the code editor's search bar ( Ctrl+F ) at the top of the editor instead of the bottom.

**Default:** OFF ( the IDE's own default, bottom ).

**Location:** Tools > DDevExtensions > Options... > Extended IDE Settings ( "Search bar at the top of the editor" ).  Takes effect after the IDE restarts.

#### How It Works

- The IDE has its own undocumented setting for this: the REG_SZ value `TopSearchBar` = `1` under its `Globals` key ( `HKCU\Software\Embarcadero\BDS\37.0\Globals` ).  It reads the value at start-up and aligns `TEditWindow.SearchPanel` to the top every time the bar is shown.  The check box only writes the value or deletes it ( `TDSUFeaturesConfig.SetTopSearchBar`, through `SetRegValue` ); no IDE code is hooked, so it works in the 32-bit and 64-bit IDEs alike.
- The value is read back from the registry when the options load, so a value set outside DDevExtensions shows as ticked.
- Moving the panel from an expert does not work: the IDE resets its `Align` to the bottom every time the bar opens.  Do not load another expert that moves the panel ( such as XE Plus Pack's Find Bar Position ) beside this setting.
- Undocumented: check it after a RAD Studio update.

---

### Structure View Search

**Purpose:** Adds a search/filter box to the Structure View panel for quickly finding methods, properties, and other elements.

**Default:** OFF (no hotkey assigned)

**Location:** Options > DDevExtensions > Extended IDE Settings

#### How to Use

1. Assign a hotkey in Options (e.g., Ctrl+Shift+S)
2. With Structure View visible, press the hotkey
3. Type to filter the structure tree ( the filter matches a name or its type; an item whose name matches is the one preselected )
4. Press Enter to navigate to the selected item

---

### Switch Project for File

**Purpose:** When compiling a file that belongs to a different project, prompts to switch to that project.

**Default:** ON

**Location:** Options > DDevExtensions > Compilation

---

### TLabel.Margins.Bottom to Zero

**Purpose:** Automatically sets the bottom margin of TLabel components to zero when created in the form designer.

**Default:** ON

**Location:** Options > DDevExtensions > Form Designer

**Why:** Prevents unexpected spacing issues in form layouts when using alignment features.

---

### TODO/FIXME Aggregator

**Purpose:** Scans your project for TODO, FIXME, and other comment markers.

**Default:** ON

**Location:** Options > DDevExtensions > TODO/FIXME Aggregator

**Access:** Tools > DDevExtensions > TODO/FIXME Aggregator...

#### Detected Patterns

| Pattern | Typical Use |
|---------|-------------|
| TODO | Task to be completed |
| FIXME | Known bug to fix |
| HACK | Temporary workaround |
| BUG | Documented bug |
| NOTE | Important information |
| XXX | Attention needed |

#### Priority Syntax

Add priority in parentheses:
```pascal
// TODO(high): Implement error handling
// FIXME(low): Cosmetic issue
// HACK(medium): Temporary workaround
```

#### Features

- Filter by category: the list holds the configured patterns, custom ones included (since 3.26.34)
- A tag on a later line of a `{ }` or `(* *)` comment is listed, and opened, at its own line (since 3.26.34)
- Filter by priority (High, Medium, Low)
- Sortable columns
- Double-click to navigate to source
- Export to CSV

#### Configuration Options

- **Enabled**: Master switch
- **Patterns**: Comma-separated list of patterns to detect

Default patterns: `TODO,FIXME,HACK,BUG,NOTE,XXX`

**When a tag counts (since 3.24.16):** it is a whole word written in capitals, or it opens the comment after any decoration or date (`// @todo`, `/// todo`, `//- todo`, `// 2026-11 fixme`), or it is followed by `:` or `(`.  Prose such as "a bug in" is not reported, and the earliest tag in a comment wins.

#### How to Interpret Results

| Column | Description |
|--------|-------------|
| Unit | Source file name |
| Category | TODO, FIXME, HACK, etc. |
| Priority | High, Medium, Low, or (none) |
| Line | Line number in source |
| Text | The comment text |

---

### Unreachable Code Detector

**Purpose:** Finds code that can never execute because it follows a statement that always exits the current scope.

**Default:** ON

**Location:** Options > DDevExtensions > Unreachable Code

**Access:** Tools > DDevExtensions > Unreachable Code Detector...

#### Features

- Scans all Pascal units in the active project
- Displays the project name being analyzed
- Smart detection that ignores conditional terminators
- Filter results by reason type
- Double-click to navigate to source
- Export to CSV: the rows shown, in the order shown (since 3.26.34)

#### What It Detects

Code that appears after these **unconditional** control flow statements:

| Statement | Description |
|-----------|-------------|
| Exit | Returns from the current procedure/function |
| Raise | Throws an exception |
| Break | Exits the current loop |
| Continue | Skips to next loop iteration |
| Halt | Terminates the program |
| Abort | Raises a silent exception |

#### Examples of Unreachable Code

```pascal
procedure Example1;
begin
  Exit;
  ShowMessage('Never shown');  // Unreachable - after Exit
end;

procedure Example2;
begin
  raise Exception.Create('Error');
  CleanupResources;  // Unreachable - after Raise
end;

procedure Example3;
var
  I: Integer;
begin
  for I := 1 to 10 do
  begin
    Break;
    DoSomething;  // Unreachable - after Break
  end;
end;
```

A terminator that follows `then`, `else`, `do` or a case label's `:` is conditional and is NOT reported: after `if I = 5 then Break;` the next statement still runs whenever `I <> 5`, however it is indented.

#### Smart Conditional Detection

The detector is smart enough to recognize **conditional terminators** and will NOT flag code after them as unreachable:

```pascal
// These are CONDITIONAL - the code after IS reachable:
if X > 10 then Exit;           // Exit only if X > 10
ShowMessage('Still runs');     // This is reachable - NOT flagged

if Error then raise Exception.Create('Oops');
DoCleanup;                     // This is reachable - NOT flagged

for I := 1 to 10 do
begin
  if Found then Break;         // Break only if Found
  ProcessItem(I);              // This is reachable - NOT flagged
end;
```

The detector only flags code after **unconditional** terminators:

```pascal
// These are UNCONDITIONAL - the code after is NOT reachable:
Exit;
ShowMessage('Never runs');     // FLAGGED - truly unreachable

raise Exception.Create('Error');
DoCleanup;                     // FLAGGED - truly unreachable
```

#### How to Interpret Results

| Column | Description |
|--------|-------------|
| Unit | Source file name |
| Line | Line number of the unreachable code |
| Reason | Why the code is unreachable (After Exit, After Raise, etc.) |
| Code | The unreachable statement |

#### Configuration Options

- **Enabled**: Master switch
- **Check After Exit**: Detect code after Exit statements
- **Check After Raise**: Detect code after Raise statements
- **Check After Break**: Detect code after Break statements
- **Check After Continue**: Detect code after Continue statements
- **Check After Halt**: Detect code after Halt calls
- **Check After Abort**: Detect code after Abort calls

#### Common Causes

1. **Forgotten code** - Old code left behind after refactoring
2. **Missing begin/end** - Incorrect block structure makes code appear to follow a control statement
3. **Debug code** - Temporary Exit/Break added during debugging and not removed
4. **Copy/paste errors** - Code duplicated incorrectly

#### Smart Detection Features

The detector includes several smart features to minimize false positives:

1. **Conditional terminators**: Code after `if X then Exit;` is correctly recognized as reachable
2. **Case statement branches**: Terminators inside case branches (e.g., `0: Exit;`) don't flag subsequent case labels as unreachable
3. **Variables named after keywords**: Assignments like `Continue := False;` are recognized as variable assignments, not control flow
4. **Parameter declarations**: `var Continue: Boolean` in procedure parameters is recognized as a parameter name
5. **String literals**: Keywords inside strings (including Delphi 12+ triple-quoted multi-line strings) are properly skipped
6. **Comments**: Keywords inside comments are ignored
7. **Interface section**: Only the implementation section is scanned (no executable code in interface)
8. **Conditional compilation**: Reads project defines and correctly evaluates `{$IFDEF}`, `{$IFNDEF}`, and simple `{$IF Defined(X)}` blocks

#### Conditional Compilation Handling

The detector reads the project's conditional defines and intelligently handles conditional compilation:

| Directive | Behavior |
|-----------|----------|
| `{$IFDEF X}` | If X is defined in project, scan the block; otherwise skip to `{$ELSE}` or `{$ENDIF}` |
| `{$IFNDEF X}` | If X is NOT defined, scan the block; otherwise skip |
| `{$IF Defined(X)}` | Evaluates simple conditions; scans if true, skips if false |
| `{$IF NOT Defined(X)}` | Evaluates negated conditions correctly |
| `{$ELSEIF}` | Evaluated like `{$IF}`, and taken only when no earlier branch was (since 3.24.16) |
| `{$ELSE}` | Switches between scanning and skipping appropriately |
| `{$ENDIF}` | Ends the conditional block |

**Example:** If your project defines `DBiUsers`, then code inside `{$IFDEF DBiUsers}` will be scanned, while code inside `{$IFNDEF DBiUsers}` will be skipped.

Since 3.24.16 the defines are the active configuration's, and the compiler's predefined symbols for the target platform (such as `MSWINDOWS`) are included, so `{$IFNDEF MSWINDOWS}` blocks are skipped.  Code that follows a terminator across a conditional directive (`{$IFDEF}`, `{$ELSE}`, `{$ENDIF}`) is treated as belonging to another configuration and is not reported, and a unit that cannot be read is skipped rather than ending the scan.

#### Known Limitations

The detector has the following limitations:

| Limitation | Description |
|------------|-------------|
| **Complex `{$IF}` expressions** | Expressions with `and`/`or` operators (e.g., `{$IF Defined(A) or Defined(B)}`) cannot be fully evaluated; the block is skipped to avoid false positives. |
| **Assembly blocks** | Inline assembly with JMP or other branch instructions is not analyzed. |
| **Complex conditionals** | Only simple `if X then Terminator;` patterns are detected. Multi-statement conditionals may not be recognized. |

#### False Positives

If you encounter false positives:

1. **Complex `{$IF}` expressions**: Code in blocks with complex boolean expressions is skipped rather than potentially flagging incorrectly
2. **Intentional unreachable code**: Sometimes unreachable code is left for defensive programming or future use
3. **Complex control flow**: Nested conditions or unusual patterns may confuse the detector

These are typically few in number and can be noted and ignored.

#### Important Note

This is a static analysis tool and is not perfect. It may not catch all cases of unreachable code, and in rare situations may report false positives. **Always manually verify results before making code changes.** Use it as a guide to identify potential issues, not as an authoritative source.

---

### Unused Unit Detector

**Purpose:** Finds units in uses clauses that aren't actually referenced in code.

**Default:** ON

**Location:** Options > DDevExtensions > Unused Unit Detector

**Access:** Tools > DDevExtensions > Unused Unit Detector...

#### Features

- Scans interface and implementation uses clauses
- Shows file, unit name, section, and line number
- Double-click to navigate to the uses clause
- Right-click to add to ignore list
- Export to CSV

#### How It Decides (since 3.24.16)

Before 3.24.16 the detector never reported anything (it always found each unit's own name in the uses clause).  It was rewritten to err on "used", because a false "unused" leads you to delete an entry the program needs.  A uses entry is reported only when ALL of these hold:

- the used unit's source can be found;
- it has no `initialization` / `finalization` section (or `begin..end.` block), class constructor or destructor, `Register` procedure, class or record helper, operator overload, interface-section include file or linked `{$R}` / `{$L}` file;
- the entry is not inside a `{$IF*}` block;
- not one name the unit's interface declares appears in the using unit's code (outside its uses clauses, comments and strings) or in its form.

The used unit's source is looked for in the project's own units, its folder and its search path.  Since 3.26.28 search-path entries have their `$(...)` macros expanded and a relative entry (`..\Shared`) is taken relative to the project's folder, as the compiler does (an entry whose macro is not defined is skipped); before, macro entries were skipped and relative ones were resolved against the IDE's current folder, so a unit could be missed or, worse, a different unit of the same name read in its place.

**Inline expansion limit:** a unit can be needed only so that an inline routine from another unit can expand there; nothing names it, so it cannot be detected and may be listed.  Removing it then gives hint H2443 (inline function not expanded): rebuild after removing a unit, and put it back if that hint appears.  The results and the options page show this note.

#### Configuration Options

- **Enabled**: Master switch
- **Ignore List**: Units to skip (one per line)

Common units to ignore:
```
System
SysUtils
Classes
Windows
```

#### How to Interpret Results

| Column | Description |
|--------|-------------|
| Source File | The file containing the unused unit |
| Unused Unit | Name of the potentially unused unit |
| Section | Interface or Implementation |
| Line | Line number of the uses clause |

#### False Positives

Some units may appear unused but are required:
- Component registration units
- Units that register classes for streaming
- Units included for side effects (initialization sections)

Use "Add to Ignore List" for these cases.

---

### Uses Clause Manager (New in 3.4)

**Purpose:** Automatically analyzes which symbols from each unit are used in the interface vs implementation sections, then recommends moving units to their optimal uses clause location.

**Default:** ON

**Location:** Options > DDevExtensions > Uses Clause Manager

**Access:** Tools > DDevExtensions > Uses Clause Manager...

#### Why Use This Tool?

Proper uses clause organization provides several benefits:

1. **Faster compilation** - Units in the implementation section don't need to be compiled when only the interface changes
2. **Better encapsulation** - Reduces coupling by only exposing necessary dependencies in the interface
3. **Cleaner architecture** - Makes unit dependencies clearer and easier to understand
4. **Smaller interface sections** - Interface section stays focused on the public API

#### How It Works

The Uses Clause Manager works in three steps:

**Step 1: Build Exports Database**
- Scans all units in the project's search paths
- Parses each unit's interface section to extract exported identifiers
- Builds a database mapping identifiers to their source units
- An open unit is read from its editor, so unsaved interface edits count
- The database belongs to the project it was built for: Analyse and Apply refuse, and say so, when another project is active (build it again), and a build that fails leaves no half-built database behind

**Step 2: Analyze Current Unit**
- Parses the current unit with the Delphi lexer
- Tracks all identifiers used in the interface section
- Tracks all identifiers used in the implementation section
- Matches identifiers to their source units using the exports database

**Step 3: Generate Recommendations**
- For each unit in the uses clauses:
  - If ANY identifier from that unit appears in the interface section → recommend **interface**
  - If ALL identifiers appear only in implementation → recommend **implementation**
- An attribute counts as its class: `[TestFixture]` is a use of the unit exporting `TestFixtureAttribute`
- A unit of the implementation clause is moved **up** only on stronger evidence, because moving it can make a circular unit reference or rebind a name: the interface must *refer* to one of its identifiers (a name the interface itself declares, such as its own `procedure Log`, does not count), and no unit of the interface clause may export that identifier too
- `Unit.Name` counts as a use of the unit only when `Unit` is a unit of the uses clauses (`Self.Count` and `TAlign.alClient` are not)
- Shows clear reasoning for each recommendation

#### Using the Tool

1. **Open a Pascal unit** in the editor
2. **Open Uses Clause Manager** via Tools menu
3. **Click "Build Database"** (first time only)
   - Shows progress as it scans units; the button reads **Cancel** meanwhile, and a cancelled build leaves no database (since 3.26.34)
   - Shows summary when complete (e.g., "Database built: 450 units scanned")
   - Database is cached for subsequent analyses
4. **Click "Analyse Unit"**
   - Analyzes the current file
   - Populates the list with recommendations
5. **Review recommendations**
   - Select a unit to see which identifiers are used where
   - Units marked for change have different current/recommended sections
6. **Apply changes** using one of two methods:
   - **"Apply Changes" button** - applies all recommendations at once
   - **Right-click → "Move to Recommended Section"** - moves only selected unit(s), after asking (since 3.26.34)
   - Both methods support undo (Ctrl+Z)

**How changes are written (since 3.24.16):** moves are planned entry by entry against the editor's current text, re-analysed before applying and checked again after the confirmation.  Only the uses-clause text is rewritten, in one undoable edit with the buffer's own line breaks, so `{$IFDEF}` blocks, comments and `in '...'` paths survive, and an entry's own-line `//` comment moves with it.  A missing clause is created (but not after an include directive that may hold one).  A clause shape that cannot be edited safely is refused with the reason, and a write that fails part-way says so and points to Undo.

**Build Database (since 3.24.16):** relative and `$(...)` search-path entries are resolved (macros expanded, relative entries against the project folder), the project folder itself is scanned, and when two directories hold a unit of the same name the first one found wins.

#### Understanding the Results

| Column | Description |
|--------|-------------|
| Unit | Name of the used unit |
| Current | Where the unit is currently (interface/implementation) |
| Recommended | Where the unit should be |
| Reason | Why the recommendation was made |

#### Reason Messages and Suggested Actions

| Reason | Current | Recommended | Action |
|--------|---------|-------------|--------|
| **OK - used in both sections** | interface | interface | No action needed. Unit is correctly placed. |
| **OK - used in interface section** | interface | interface | No action needed. Unit is correctly placed. |
| **OK - only used in implementation** | implementation | implementation | No action needed. Unit is correctly placed. |
| **Only used in implementation section** | interface | implementation | **Move to implementation.** Right-click → Move to Recommended Section. |
| **Identifiers used in interface section** | implementation | interface | **Move to interface.** This unit provides types/constants used in class declarations or function signatures. |
| **No direct usage detected - review manually** | interface | implementation | **Review carefully.** The unit may be unused, or it may be used implicitly (e.g., component registration, initialization side effects). Check before removing. |

**Color Guide:**
- Rows where Current = Recommended need no action
- Rows where Current ≠ Recommended should be reviewed and potentially moved

#### Details Panel

When you select a unit in the list, the details panel shows:

```
Unit: SysUtils

Identifiers used in INTERFACE section:
  TStringList, TNotifyEvent

Identifiers used in IMPLEMENTATION section:
  Format, IntToStr, FileExists

Recommendation: Keep in interface (types used in interface)
```

This helps you understand why each recommendation is made.

#### Decision Logic

The tool uses the following logic:

| Scenario | Recommendation |
|----------|---------------|
| Any identifier in interface | Keep in interface uses |
| All identifiers in implementation only | Move to implementation uses |
| No identifiers found | Left where it is, reason "review manually" (it may be unused, or used in a way a name search cannot see) |

#### Handling Ambiguous Identifiers

When the same identifier is exported by multiple units (e.g., `Format` from both `SysUtils` and a custom unit), the tool uses priority:

1. **RTL/VCL units take priority** - System, SysUtils, Classes, etc.
2. **Closer units second** - Units in the same directory
3. **Others last** - Third-party and distant units

This matches how Delphi resolves identifiers at compile time.

#### RTL/VCL Priority List

These units are automatically prioritized for ambiguous identifiers:

```
System, SysUtils, Classes, Types, TypInfo,
Windows, Messages,
Vcl.Forms, Vcl.Controls, Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.Graphics,
Vcl.Dialogs, Vcl.Menus, Vcl.ComCtrls, Vcl.Grids,
Data.DB,
Generics.Collections, Generics.Defaults
```

#### Export and Copy

- **Export**: Save results to CSV for documentation or further analysis
- **Copy to Clipboard**: Copy selected items in tab-separated format

#### Configuration Options

- **Enabled**: Master switch for the feature

#### Known Limitations

| Limitation | Description |
|------------|-------------|
| **Ambiguous identifiers** | Same identifier exported by multiple units may not resolve correctly without type information |
| **Implicit uses** | System unit is implicitly used and not analyzed |
| **Generic types** | `TList<T>` and similar generic instantiations require full type analysis |
| **First scan is slow** | Building the exports database requires parsing many files (subsequent analyses are fast) |
| **Cross-project** | Only analyzes the current project's search path |

#### Tips for Best Results

1. **Build database after opening project** - Ensures all search paths are included
2. **Rebuild database when search paths change** - Click Build Database again
3. **Review before applying** - Check that recommendations make sense for your code
4. **Use undo if needed** - Ctrl+Z reverts the changes immediately
5. **Re-analyze after applying** - Verify the new state

#### Common Scenarios

**Scenario 1: Form with data module**
```
Before:
  interface uses DataModule;  // Only used in implementation

After:
  implementation uses DataModule;  // Moved - cleaner interface
```

**Scenario 2: Type used in interface**
```
Before:
  implementation uses MyTypes;  // TMyRecord used in interface

After:
  interface uses MyTypes;  // Moved - required for compilation
```

**Scenario 3: Mixed usage**
```
Unit SysUtils:
  - TStringList used in interface (type declaration)
  - Format used in implementation (code)

Recommendation: Keep in interface (interface usage takes priority)
```

---

### Decirculariser (2026-10-19)

**Purpose:** Finds the groups of units in the active project that depend on each other, ranks them by how dangerous they are, and says what it would take to break each link - down to the identifiers that hold it in place.

**Default:** ON

**Location:** Options > DDevExtensions > Decirculariser

**Access:** Tools > DDevExtensions > Decirculariser...

#### Why groups, and why the small ones first

- **Groups, not cycles.** A group of mutually dependent units contains a huge number of distinct cycles, so listing them is useless.  The group is the honest answer to "these units are stuck together".
- **FRAGILE groups are listed first.** A cycle through `implementation` sections is legal Delphi and costs nothing.  The danger is a group held together by exactly ONE implementation-section use while the other direction is already an interface use: the day someone needs that type in the interface section, the build stops with `E2004 Circular unit reference`, with no warning beforehand.  A two-unit FRAGILE pair therefore outranks a large benign tangle.

#### The window

- **Top list:** one row per group - its risk (`FRAGILE`, `benign`, or `UNCOMPILABLE` when only part of a project was read), the number of units, the interface and implementation edges inside it, and its members.
- **Bottom list:** the implementation-section edges of the selected group, cheapest to break first, each with its verdict:

| Verdict | Meaning | Fix |
|---------|---------|-----|
| dead uses entry | Nothing of the target unit is referenced | `auto`, or `by hand (start-up code)` - see below |
| cannot tell | Only identifiers that several units declare are referenced (inherited form members, most often) | Remove the entry and let the compiler decide |
| extractable | A few identifiers cross the edge, named in the details | Move them to a shared leaf unit |
| collaboration | Many identifiers cross it | A design decision: an interface, an event or a registry |

- **Details:** the full advice for the selected edge and the identifiers that cross it.
- Double-click an edge (or right-click > **Open File**) to go to its uses entry. **Copy report** puts a plain-text report on the clipboard.

#### Remove dead entries

Only rows marked `auto` can be removed: a dead uses entry to a unit with **no start-up code**. A unit with an `initialization` or `finalization` section, or a class constructor or destructor, is `by hand (start-up code)` instead: the entry may be what links that code in or what decides the order it runs in, and removing it still compiles, so nothing would tell you.

A dead entry is also `by hand (see advice)`, never `auto`, when a search for names cannot see what the entry is for (the Unused Unit Detector's rule, shared since 3.26.31):

- the target declares a class or record helper or an operator overload (called by member name, never by the unit's names), includes a file, links a resource or object file (`{$R}`, `{$L}`), or ends in an old-style `begin ... end.` block;
- the unit holding the entry includes a file after `interface` (its code is out of sight), or has a form that could not be read.

A form's words count as references, as in the Unused Unit Detector: a data module linked to a form in the Object Inspector (`DataSource = DM.dsOrders`) is used even when the form's code never names it.  A dotted entry resolves on its full name only: `System.Types` is the RTL's unit, never a project unit called `Types`.

Select one or more `auto` rows and click **Remove dead entries...**. Before changing anything the project is analysed again from the current editor buffers, and only entries that are still dead are removed.  The editor is changed only where the uses clause changed, so breakpoints, bookmarks and folding elsewhere in the unit are kept.  Each removal deletes just that entry (its comma, any `in '...'` part, and its line when the line is left empty), and the only entry of a clause takes the whole `uses` clause with it.  An entry is refused, and reported, when the clause holds a compiler directive or a comment lies inside the text to be deleted.

The changed units are left **modified in the editor and not saved**: compile to confirm, then save, or undo with Ctrl+Z.

#### Configuration Options

- **Enabled**: Master switch
- **Extractable threshold**: at or below this many crossing identifiers an edge is `extractable` rather than `collaboration` (default 3)

#### Limits

- Only the project's own `.pas` units are analysed; the RTL, the VCL and units outside the project are not things you can restructure here.
- A unit-scope name is not applied: an entry `Rules` that the compiler resolves to a project unit `App.Rules` makes no edge, so such a cycle is not found (nothing is wrongly offered for removal).

---

## Troubleshooting

### Features Not Appearing

1. Ensure DDevExtensions is properly installed
2. Check if the feature is enabled in Options
3. Restart the IDE after changing settings

### DDevExtensions Menu Items Missing

Features accessed via the Tools > DDevExtensions submenu must be enabled in Options first:
- Build Statistics (on the Tools menu itself rather than the submenu; never on the 64-bit IDE)
- Code Style Checker
- Dead Code Detector
- DFM/PAS Consistency Checker
- Dependency Viewer
- Empty Event Handler Detector
- TODO/FIXME Aggregator
- Unreachable Code Detector
- Unused Unit Detector
- Uses Clause Manager

### Hotkeys Not Working

1. Check that the feature is enabled
2. Verify the hotkey isn't conflicting with another binding
3. Some hotkeys only work in specific contexts (editor, form designer)

### Analysis Tools Show No Results

1. Ensure a project is open and active
2. Click the "Scan" or "Analyze" button
3. Check filter settings aren't hiding results

### Build Statistics Shows "-" for Metrics

This indicates the source file wasn't found. Causes:
- External/RTL units without source
- Incorrect library paths
- Source files moved or deleted

### Performance Issues

If the IDE becomes slow:
1. Disable features you don't use
2. For large projects, disable auto-show for Build Statistics
3. Use filters in analysis tools to limit scope

---

*DDevExtensions - Enhancing RAD Studio since Delphi 2007*

*Original author: Andreas Hausladen*
*Third-party code and credited ideas: see "Third-party code included" and "Ideas credited" in README.md*
*Website: https://www.idefixpack.de/ddev*
