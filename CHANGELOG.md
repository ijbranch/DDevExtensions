# Changelog

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

This file is the sole source and record of all project changes for DDevExtensions.

## [In-Service]

### Added

- (2026-12-11) **Search bar at the top of the code editor** (3.28.45) — `Code/DDevExtensions/Source/DSUFeatures/FrmeOptionPageDSUFeatures.pas`, `Code/DDevExtensions/Source/DSUFeatures/FrmeOptionPageDSUFeatures.dfm`, `Help.md`, `README.md`.  Ian asked to move the Ctrl+F search bar from the bottom of the code editor to the top, in both IDEs.  The IDE has its own undocumented setting, `Globals\TopSearchBar` = `1`, found in `coreide370.bpl` ( bin and bin64 ); it is read at start-up, and with it the IDE aligns the search panel to the top on every show ( proved in the 64-bit IDE: `alTop` at the first Ctrl+F and after Esc and Ctrl+F again ).  Moving the panel from outside does not stick: the IDE resets it to the bottom on every show.  So Tools > DDevExtensions > Options... > Extended IDE Settings gains a check box, "Search bar at the top of the editor (requires IDE restart)", which writes or deletes that value ( `TopSearchBar`, through the page's `SetRegValue` ) and reads it back from the registry.  No IDE code is hooked, so it works in both IDEs.  **Live** ( 2026-12-11 ): the box shows the registry state in both IDEs, enabled and unclipped; unticking and OK deleted the value, ticking and OK wrote "1"; with it set, both IDEs opened the search bar at the top.
- (2026-12-11) **Window Size Guides on the form designer** (3.27.45) — `Code/DDevExtensions/Source/FormDesignerHelpers/DesignerSizeGuides.pas`, `Code/DDevExtensions/Source/FormDesignerHelpers/FrmeOptionPageFormDesigner.pas`, `Code/DDevExtensions/Source/FormDesignerHelpers/FrmeOptionPageFormDesigner.dfm`, `DDevExtensions.dpr`, `DDevExtensions.dproj`, `Help.md`, `README.md`.  Ian, 2026-12-11: "I would like to see that feature in DDevExtensions too", meaning XE Plus Pack's Resolution Selector, which draws dotted outlines of standard window sizes on the design surface.  Re-implemented, not copied.  One unnamed, disabled graphic control per designer sits on the IDE's design surface behind the designed window.  It paints each chosen guide's right and bottom edges, dotted, with a "W x H" caption.  It belongs to the IDE's surface, so it can never be streamed into a DFM, unlike a component added to the form.  It answers every hit test with "not here" and is disabled, so clicks, rubber-band selection, drops and hints reach the surface.  It is freed when its designer closes, when the option is switched off and at unload.  Tools > DDevExtensions > Options... > Form Designer has a switch (on by default) and a checked list of 15 sizes (VGA, SVGA, XGA and WXGA by default), stored as `SizeGuides` and `SizeGuideNames` in `FormDesigner.xml`.  The new unit is listed in every `D_D1xx` project.  Review ( fresh subagent, adversarial ): fixed, an overlay could outlive its form when the IDE reports designer activity after `DesignerClosed`, and a later option change would then use the freed form ( each overlay now keeps its window handle, and overlays whose window has gone are freed before any use ); fixed, a form without a VCL parent took `GetParent`, which returns a top-level window's owner, so guides could land on the IDE's main window ( now `GetAncestor( GA_PARENT )`, for child windows only ); fixed, the overlay could still become the control under the mouse for hints ( `CM_HITTEST` answers 0 ); declined, the overlay widens the design surface's scroll range to the largest chosen guide, which is what lets a guide beyond the visible area be scrolled to; Ian's decision, the guides stay on by default after upgrading.  **Live:** seen working by Ian in the 64-bit IDE, with FHD ticked, before the review fixes; the fixed build ( 3.28.45 ) checked live 2026-12-11 in both IDEs: VGA, SVGA, XGA and WXGA drawn and captioned from the form's corner, FHD in the scroll range just past the visible area, the guides back after Close All and reopen, and both IDEs closed cleanly ( no box, no crash event, 64-bit shutdown log unchanged ).
- (2026-12-10) **`Tools/CheckIdeImports/Check-IdeImports.py`: does each DLL still load into the installed IDE?** (3.26.22) — `Tools/CheckIdeImports/Check-IdeImports.py`, `CLAUDE.md`.  The Win32 DLL binds its 1,814 IDE-package imports statically ( `delayed` there breaks the hooks, 3.16.4 ), and the compiler never checks an `external ... name`, so a RAD Studio update that renamed one of them would stop the 32-bit IDE loading DDevExtensions at all.  The script compares both `Bin` DLLs' imports with the installed packages' exports; run it after every RAD Studio update ( `CLAUDE.md` ).  First run: every Win32 import resolves ( so review finding #9 is not live today ), and 17 Win64 delayed imports name symbols the 64-bit IDE lacks, three of them reachable ( fixed below ).  **Why:** making the Win32 imports `delayed` or resolving them at run time would change every hook, for a risk this check catches before Ian starts the IDE.
- (2026-11-28) **Repeatable check of the links between modules: `Tools/DfmNoiseMeasure` 1.1.0 `links` and `Check-DfmLinks.ps1`** — `Help.md`, `README.md`, `CLAUDE.md`, `UnitTestCoverage-Plan.md`.  The docs name the new command and script ( detail in `Tools/DfmNoiseMeasure/CHANGELOG.md` and its `Help.md` ); the suite is 493 tests.  Build tooling and tests only: the DLL version does not move.
- (2026-11-28) **DFM Link Guard (3.26.18)** — `Code/DDevExtensions/Source/DfmLinkGuard/DfmLinkGuardCore.pas`, `Code/DDevExtensions/Source/DfmLinkGuard/DfmLinkGuard.pas`, `Code/DDevExtensions/Source/DfmLinkGuard/FrmeOptionPageDfmLinkGuard.pas`, `Code/DDevExtensions/Source/DfmLinkGuard/FrmeOptionPageDfmLinkGuard.dfm`, `Code/DDevExtensions/Source/RegisterPlugins.pas`, `Code/DDevExtensions/Source/FeatureSwitches.pas`, `Code/DDevExtensions/Source/DelphiExtension.inc`, `Code/DDevExtensions/D_D1xx/DDevExtensions.dpr`, `Code/DDevExtensions/D_D1xx/DDevExtensions.dproj`, `DDevExtUnitTests/TestDfmLinkGuardCoreDUnitX.pas`, `DDevExtUnitTests/DDevExtUnitTestsDUnitX.dpr`, `DDevExtUnitTests/DDevExtUnitTestsDUnitX.dproj`, `README.md`, `Help.md` ( a Developer Tools section lists `Tools` ), `DDevExtensions_Map.html`, `CLAUDE.md`, `UnitTestCoverage-Plan.md`.  After every save of a module with a `.dfm`, the guard compares the file with its state before the save and writes a warning on a "DFM Link Guard" tab of the Messages pane for each link to another module's component ( `DataSource = dmMain.dsCustomers` ) the save removed, when the component that held it is still in the form, the value appears fewer times in the new file than in the old ( moved is not lost ), the linked module is not open in the IDE ( the IDE drops a link only to a module that is not loaded, so one removed while it is open was removed on purpose ), and the linked component still exists ( a `.dfm` with that root, among the open projects' modules, declares it ).  It warns only and never changes a file; binary DFMs are skipped; on by default ( Options > DDevExtensions > DFM Link Guard; feature name `DfmLinkGuard` added to `AllFeatureNames` ).  **Why:** the IDE drops such a link silently when it saves a form while the other module is not loaded.  Measured first ( `Tools/DfmNoiseMeasure/Findings-2026-11-28.md` ): in 3,179 DBiWorkflow DFM commits 26 such links were removed, 7 with their target deleted and 19 lost and restored by hand later, DBiPV's main form's 11 bindings after a year; Ian, 2026-11-28: "Build it".  The decision is RTL-only and tested ( 11 tests, red first, six conditions mutation-proved ).  An independent review found 12 issues: fixed 10 ( exceptions that could reach the IDE's save from BeforeSave, AfterSave's message, the scan timer and one unreadable file; a deliberate removal reported as lost; a loss hidden by another component keeping the same link; Save As leaving the save unchecked and its snapshot behind; repeated parsing; a UTF-8 BOM; case-blind and missing tests ), declined 2 as documented limits ( links inside collection items; two modules of the same name ).  The IDE side is untested until it is deployed and a form is saved with its data module closed.  The units are in the 10.2 to 12 projects too, not compiled there.  Version 3.25.17 to 3.26.18 ( Ian's choice ) in every project file ( `version.bat`, `version.h`, `version.inc`, `Version.res`, every `DDevExtensions.dproj`, `DDevExtensionsReg.dproj` ).
- (2026-11-10) **Parallel Build All (3.25.16)** — `Code/DDevExtensions/Source/ParallelBuild/ParallelBuildCore.pas`, `Code/DDevExtensions/Source/ParallelBuild/ParallelBuildRunner.pas`, `Code/DDevExtensions/Source/ParallelBuild/ParallelBuild.pas`, `Code/DDevExtensions/Source/ParallelBuild/FrmeOptionPageParallelBuild.pas`, `Code/DDevExtensions/Source/ParallelBuild/FrmeOptionPageParallelBuild.dfm`, `Code/DDevExtensions/Source/RegisterPlugins.pas`, `Code/DDevExtensions/Source/FeatureSwitches.pas`, `Code/DDevExtensions/Source/DelphiExtension.inc`, `Code/DDevExtensions/D_D103/DDevExtensions.dpr`, `Code/DDevExtensions/D_D104/DDevExtensions.dpr`, `Code/DDevExtensions/D_D110/DDevExtensions.dpr`, `Code/DDevExtensions/D_D120/DDevExtensions.dpr`, `Code/DDevExtensions/D_D130/DDevExtensions.dpr`, `Code/DDevExtensions/D_D130/DDevExtensions.dproj`, `DDevExtUnitTests/TestParallelBuildCoreDUnitX.pas`, `DDevExtUnitTests/TestParallelBuildRunnerDUnitX.pas`, `DDevExtUnitTests/DDevExtUnitTestsDUnitX.dpr`, `DDevExtUnitTests/DDevExtUnitTestsDUnitX.dproj`, `README.md`, `Help.md`, `DDevExtensions_Map.html`, `Code/DDevExtensions/version.bat`, `Code/DDevExtensions/version.h`, `Code/DDevExtensions/Source/version.inc`, `Code/DDevExtensions/Version.res`.  With a project group open, the IDE's Build All Projects now builds the group's projects several at a time (one per logical CPU, up to eight, or the number set), each in its own MSBuild process: the plug-in takes over the `ProjectBuildAllCommand` action's handler, and replaces the Build All item of a project group's Project Manager context menu with its own (found by its position `pmmpBuildAll`, through `IOTAProjectMenuItemCreatorNotifier`; that menu does not use the action, and the IDE passes `IsMultiSelect` True for a single selected group node, so it is not tested: both seen in the live runs of 2026-11-10), and hands back to the IDE's own handler when it is switched off (Options > DDevExtensions > Parallel Build All, on by default), fewer than two projects are open, a project is not a Delphi `.dproj` or was never saved, a program is being debugged, a package of the group is loaded in the IDE, or the build environment cannot be read; nothing is saved before those checks, and a second Build All while one is running does nothing.  A project waits for the group's declared dependencies, a package for the group's packages it requires, and every application or DLL for every package; projects sharing a DCU folder never build together; a failed project stops only its dependents (the IDE stops at the first failure).  **Why:** measured before building it (2026-11-10, Release Win64, our 24-application group): 144.6 s one at a time against 52.1 / 37.8 / 35.2 s at 4 / 8 / 12 at a time, and 208.5 s against 73.2 / 52.6 / 48.3 s with EurekaLog; a three-project group gained under a second.  MSBuild does not post-process for EurekaLog, so the feature runs `ecc32` itself on a Release build of an application or DLL that has a `.eof` and is not a DUnitX runner, follows a stub's `ExternalConfig`, deletes the `.eldbg` afterwards, reports a failed injection as a failed project, and only notes it when `ecc32.exe` is absent (other users need not have EurekaLog); this is a deliberate RTL-only port of the rules in GITLAKMCP's `build_project`, so a change there must be mirrored here.  The engine (`ParallelBuildCore`, `ParallelBuildRunner`) uses the RTL and Windows only, no `gll*` library.  Run live in the Delphi 13 IDE on 2026-11-10, 64-bit (main menu and Project Manager, 24-project and 3-project groups) and 32-bit (Ian: "32-bit IDE works too"); the progress window stays open at the end so the times can be read; the units are in the 10.3 to 12 projects too, untested there (their `.dproj` files were given the references the same day, see Changed).  Feature name `ParallelBuild` added to `AllFeatureNames`.  Version 3.24.16 to 3.25.16 in every project file.
- (2026-11-09) **Remove Unused... in the IDE Path Compactor** removes the variables it created that nothing refers to any more.  It searches every IDE registry setting, the Windows user environment and every open project's options, `.dproj` and option sets, says plainly that closed projects were not searched, and deletes a variable only from the places it wrote it - `FrmPathCompactor.pas`, `FrmPathCompactor.dfm`, `PathCompactor.pas`, `PathCompactorEnvVars.pas`

### Changed

- (2026-12-10) **Help.md lists the 64-bit IDE's missing save tracking, and the `AlterFile` buffer's lifetime is documented** (3.26.24) — `Help.md`, `CompileInterceptor/Source/InterceptIntf.pas`, `README.md` ( version history ), and the version in every project file ( `version.bat`, `version.h`, `version.inc`, `Version.res`, every `DDevExtensions.dproj`, `DDevExtensionsReg.dproj` ).  Without the IDE notifier on Win64, the shared module list learns of a module only when DFM Link Guard or External Mod Monitor looks it up ( every few seconds ), so File Cleaner does not clean after saving a module opened later when both are off; the Win64 list and the File Cleaner section now say so ( no Win64 notifier redesign, review finding #4 ).  `ICompileInterceptor.AlterFile` now states that `Content` and `Filename` are valid only during the call, so a returned stream must copy them.
- (2026-12-10) **The 32-bit IDE no longer patches `RegisterComponents` and `FinalizePackage` for nothing** (3.26.23) — `Code/DDevExtensions/Source/DelphiExtension.inc`, `Code/DDevExtensions/Source/Main.pas`.  The component registry they fed is read only by the Old Palette, compiled for 10.2 and older; the Component Selector reads the IDE palette itself.  `NEED_COMPONENTMANAGER` is now defined only for those builds, so Delphi 13 starts without two live patches of RTL entry points ( on Win64 they were already no-ops ).
- (2026-12-10) **The Delphi 10.2 project lists the Parallel Build All units** (3.26.22) — `Code/DDevExtensions/D_D102/DDevExtensions.dpr`, `Code/DDevExtensions/D_D102/DDevExtensions.dproj`.  `INCLUDE_PARALLELBUILD` is on for every IDE version and the unit has a fallback for older IDEs, but `D_D102` alone did not name its four units, so it could not have found them.  Copied from `D_D103`.  The other differences from `D_D130` are deliberate: Method Separators is off below Delphi 11, and Old Palette is Delphi 10.2 only.  Not compiled: only Delphi 13 is installed here.
- (2026-12-03) **README and CLAUDE.md: the EurekaLog unit is used from the installation, not kept here** ( licence; see `DDevExtUnitTests/CHANGELOG.md` ); its README row becomes a note. - `README.md`, `CLAUDE.md`
- (2026-12-03) **Unit headers no longer credit DelphiPraxis for code it never touched.**  The `(C) 2021-2025 DelphiPraxis` line was added to 57 source headers ( 56 units and `CompileInterceptorW.dpr` ) in this repository's first commit; the DelphiPraxis fork itself has no such header.  Checked against the git histories of Andreas Hausladen's repository and the DelphiPraxis fork, the line is removed from 38 units: 27 written for this fork ( Path Compactor, Decirculariser, Dependency Viewer, Uses Clause Manager, Unused Unit Detector, IDE Path Sorter, Sort Projects in Group, Build Statistics ) and 11 that are identical in both upstreams with no fork contributor in their history.  It stays on the 19 files a fork contributor changed ( 18 units and `CompileInterceptorW.dpr` ); the About dialog keeps its DelphiPraxis line, as that credits the plug-in as a whole.  `README.md` now names the contributors from both histories.  Comments only, no version change. `GuideLinesHelper.pas` also gains the UTF-8 BOM Pascal source requires. - `ComponentManager.pas`, `Decirculariser.pas`, `DecirculariserCore.pas`, `DependencyViewer.pas`, `DependencyViewerCore.pas`, `DtmImages.pas`, `FrmBuildStatistics.pas`, `FrmDecirculariser.pas`, `FrmDependencyViewer.pas`, `FrmExcelExport.pas`, `FrmLayerConfig.pas`, `FrmLibraryPathSorter.pas`, `FrmPathCompactor.pas`, `FrmUnusedUnitDetector.pas`, `FrmUsesClauseManager.pas`, `FrmeOptionPageCompileBackup.pas`, `FrmeOptionPageDecirculariser.pas`, `FrmeOptionPageDependencyViewer.pas`, `FrmeOptionPageFileCleaner.pas`, `FrmeOptionPageUnusedUnitDetector.pas`, `FrmeOptionPageUsesClause.pas`, `GuideLinesHelper.pas`, `IDEMenuHandler.pas`, `IdeUnitSource.pas`, `LibraryPathBackups.pas`, `LibraryPathSorter.pas`, `Source/Main.pas`, `ModuleData.pas`, `PathCompactor.pas`, `PathCompactorCore.pas`, `PathCompactorEnvVars.pas`, `ProjectGroupSorter.pas`, `ProjectGroupSorterCore.pas`, `RemoveExplicitProperty.pas`, `SimpleXmlImport.pas`, `UnusedUnitDetector.pas`, `UsesClauseManager.pas`, `UsesClauseManagerCore.pas`, `README.md`, `CLAUDE.md`
- (2026-12-03) **Attributions completed in `README.md`.**  "Third-party code included" now lists every vendored unit with its origin, authors and licence: `ComponentPanel.pas` ( JEDI VCL's `TJvComponentPanel`, Andrei Prygounkov, MPL 1.1 ) and `UnitVersionInfo.pas` ( Miha Remec's mrExperts, MPL 1.1 ) were not credited, nor was the EurekaLog unit copied into the test suite; Fred Schetterer is now named as the author of the DelphiPraxis fork's Remove PixelsPerInch work.  `Help.md` gains Credit lines on External Mod Monitor, Remove PixelsPerInch and Remove TextHeight, and points to the README sections.  Docs only, no version change. - `README.md`, `Help.md`
- (2026-11-28) **The DFM comparison moved from the measuring tool to `Shared`**: `Tools/DfmNoiseMeasure/DfmNoiseMeasure.Core.pas` is now `Shared/PascalParser/gllDfmCompare.pas` ( unit renamed; a text with no object header now raises `EDfmCompareError` instead of comparing as empty ), so the DLL and the tool use one implementation and the DLL does not depend on a tool folder — `Shared/PascalParser/gllDfmCompare.pas`, `Tools/DfmNoiseMeasure/DfmNoiseMeasure.dpr`, `Tools/DfmNoiseMeasure/DfmNoiseMeasure.dproj`, `Tools/DfmNoiseMeasure/Help.md`
- (2026-11-13) **Version 3.25.17**: the Parallel Build All caption fix ( see Fixed ) - `Code/DDevExtensions/version.bat`, `Code/DDevExtensions/version.h`, `Code/DDevExtensions/Source/version.inc`, `Code/DDevExtensions/Version.res`, `Code/DDevExtensions/D_D1xx/DDevExtensions.dproj`, `Code/DDevExtensions/Installer/DDevExtensionsReg.dproj`, `README.md`, `Help.md` ( which now describes the title ), `DDevExtensions_Map.html`
- (2026-11-10) **Older project files list every unit their `.dpr` names** — `Code/DDevExtensions/D_D102/DDevExtensions.dproj`, `Code/DDevExtensions/D_D103/DDevExtensions.dproj`, `Code/DDevExtensions/D_D104/DDevExtensions.dproj`, `Code/DDevExtensions/D_D110/DDevExtensions.dproj`, `Code/DDevExtensions/D_D120/DDevExtensions.dproj`.  The `.dproj` files for Delphi 10.2 to 12 had fallen behind their `.dpr` files: 25 to 29 units each had no `DCCReference` (Parallel Build All, Sort Projects in Group, the Path Compactor and others added since those projects were last opened in their IDE).  Each now has a reference for every unit its `.dpr` names (136, 137, 137, 140 and 140), copied from the Delphi 13 project's entries, which use the same relative paths; nothing was removed.  D_D102's `.dpr` does not name the Parallel Build All units, so its `.dproj` does not either.  Not compiled: only Delphi 13 is installed here; the files were checked to be well-formed XML with CRLF line ends.  **Why:** Ian, 2026-11-10: "Add the unit references to all the older .dproj files".
- (2026-11-09) **Documentation corrected from the code**: the Unreachable Code example (a terminator after `then` is conditional and not reported), CompileInterceptor's description (it patches the compiler's callback table in the IDE process; only Compile Progress registers, on Win32), line counts re-measured, the real submenu and Tools-menu order, the DUnitX location (`D:\gllDUnitX`), the 64-bit-inactive feature list (Compile Backup, Start Parameter Manager, the Find/Use Unit replacement and the Code Insight Tab handling added), Old Palette registered only for Delphi 10.2 and older, and the suite needing EurekaLog - `Help.md`, `README.md`, `CLAUDE.md`, `DDevExtensions_Map.html`, `DDevExtUnitTests\DUNITX-SETUP.md`
- (2026-11-09) **The parser's calls to its own `Error` and `ReplaceText` methods are written `Self.Error` / `Self.ReplaceText`**, so they cannot be mistaken for, or silently rebound to, an RTL routine of the same name (no behaviour change) - `DelphiExpr.pas`, `DelphiPreproc.pas`, `DelphiLexer.pas`
- (2026-11-09) **Documentation brought in line with 3.24.16**: the version history, source tree, menu structure and feature descriptions (Remove Unused, the Win64-unavailable options, detector rules, Uses Clause Manager edits, backup history v2 file, settings-file safety, `DisabledFeatures` warnings); also corrected long-standing errors the code disproves - Build Statistics is on the Tools menu itself, settings live in one `DDevExtensions<n>.xml` per IDE version, layer rules are in `LayerConfig.txt`, the options page is "Compilation", and Old Palette is compiled into every IDE version's DLL - `README.md`, `Help.md`, `CLAUDE.md`, `UnitTestCoverage-Plan.md`, `DDevExtensions_Map.html`
- (2026-11-09) **Lines over 162 characters that the formatter could not wrap are wrapped by hand** (a long message constant is now two concatenated literals, the same compile-time value); left as they are: two mangled `delphicoreide` export names in the Delphi 2009/2010-only branches of `CompilerClearOtherStates.pas`, which no compiler here sees, so a split could not be verified - `Installer\Main.pas`, `DisableAlphaSortClassCompletion.pas`, `DecirculariserCore.pas`, `DocModuleHandler.pas`, `FrmeOptionPageKeybindings.pas`, `CompileInterceptor\Source\CompilerHooks.pas`, `Shared\Hooking.pas`
- (2026-11-09) **GExperts formatter pass over every unit of ours** (177 units: the estate settings - spaced parentheses, `:=`/`var` alignment at column 20, wrapping at 163), run through `D:\Tools\Format-GExperts.ps1` with the standalone engine rebuilt to match the IDE's; layout only, proved by an identical token stream before and after (apart from one hex literal's letter case and one `//` comment the formatter braced); the last seven DocInsight gaps closed in `Main.pas`.  `EExtraExceptionInfo.pas` (copied from EurekaLog), the test data and `Backup_MenuStructure` are left as they were - `Main.pas`, `UnitMetrics.pas`, `DisableAlphaSortClassCompletion.pas`, `FrmeOptionPageDfmPas.pas`, `LabelMarginHelper.pas`, `FrmeOptionPageTodoAggregator.pas`, `SimpleXmlImport.pas`, `HtHint.pas`, `UnitVersionInfo.pas`, and every other unit under `Code`, `Shared` and `CompileInterceptor`
- (2026-11-09) **British English in the user interface and comments, typos fixed, IDE template comments removed**: "Code Quality Analyser", "Analyse Project", "Analyse Unit", "Analysing", "analyses", "organise" in captions and messages; "occurred" in the DSU shutdown confirmation and "conditional" in a preprocessor error message; 31 comment spellings and 15 comment typos; 43 empty `{ Private-Deklarationen }`-style comments removed.  Persisted names (the `CodeQualityAnalyzer` settings file, XML root and feature switch), identifiers and upstream licence text are unchanged - `CodeQualityAnalyzer.pas`, `FrmCodeQualityAnalyzer.dfm`, `FrmeOptionPageCodeQuality.dfm`, `FrmDeadCodeDetector.dfm`, `FrmUsesClauseManager.pas`, `FrmUsesClauseManager.dfm`, `FrmeOptionPageUsesClause.dfm`, `DSUFeatures.pas`, `DelphiPreproc.pas`, `TaskbarIntf.pas`, `Help.md`, `README.md`, and the other units with template comments
- (2026-11-09) **Our forms' buttons are `TBitBtn`, the GITLAK standard control** (92 buttons in 23 forms and the About box's runtime button; `TBitBtn` descends from `TButton`, so every stored property, event and `ModalResult` is unchanged).  Left as `TButton` on purpose: the IDE's own progress-form Cancel button that `NativeProgressForm` finds, the message box button `CtrlUtils` casts, and the test data - `Main.dfm`, `FrmCodeQualityAnalyzer.dfm`, `FrmCodeStyleChecker.dfm`, `FrmTypePrefixEditor.dfm`, `FrmeOptionPageCodeStyle.dfm`, `FrmBuildStatistics.dfm`, `FrmSwitchToModuleProject.dfm`, `FrmDeadCodeDetector.dfm`, `FrmDecirculariser.dfm`, `FrmDependencyViewer.dfm`, `FrmLayerConfig.dfm`, `FrmDfmPasConsistency.dfm`, `FrmReloadFiles.dfm`, `FrmEmptyEventHandlerDetector.dfm`, `FrmFileSelector.dfm`, `FrmLibraryPathSorter.dfm`, `FrmPathCompactor.dfm`, `FrmProjectSettingsSetVersioninfo.dfm`, `FrmTodoAggregator.dfm`, `FrmUnreachableCodeDetector.dfm`, `FrmUnusedUnitDetector.dfm`, `FrmUsesClauseManager.dfm`, `FrmTreePages.dfm`, `Main.pas`, and the matching `.pas` units
- (2026-11-09) **Every uses clause of ours names its units in full** (`Winapi.Windows`, `System.SysUtils`, `Vcl.Forms`, `System.Win.Registry`, `Xml.XMLIntf` ...; 267 names in 55 files, with the matching unit-qualified references in code), proved by building every project with `/p:DCC_Namespace=`; `EExtraExceptionInfo.pas` (copied from EurekaLog) is left as shipped - `Shared\Xml\SimpleXmlDoc.pas`, `Shared\IDE\ToolsAPIHelpers.pas`, `Shared\IDE\IDEUtils.pas`, `Shared\IDE\Options\FrmOptions.pas`, `Shared\IDE\Options\FrmTreePages.pas`, `Shared\PascalParser\DelphiLexer.pas`, `CompileInterceptor\Source\CompilerHooks.pas`, `CompileInterceptorW.dpr`, `Installer\Main.pas`, `D_D1xx\DDevExtensions.dpr`, `DDevExtensionsReg.dpr`, `ExampleCompileInterceptor.dpr`, `TestAntiPatterns.pas`, and the other units of `Shared` and `CompileInterceptor`
- (2026-11-09) **Disabled compiler directives use the estate form `//{$X}`** instead of `{.$X}`, which a formatter can turn into an ordinary comment and so silently switch on - `Keybindings\FrmeOptionPageKeybindings.pas`, `Main.pas`, `Shared\IDE\IDEHooks.pas`, `Shared\IDE\IDEUtils.pas`, `Shared\ImportHooking.pas`, `Shared\PascalParser\DelphiExpr.pas`
- (2026-11-09) **Version 3.24.16**: the 2026-11-09 audit fixes and the new Remove Unused command - `version.bat`, `version.h`, `version.inc`, `Version.res`, `D_D1xx\DDevExtensions.dproj`, `DDevExtensionsReg.dproj`
- (2026-11-09) **Full DocInsight coverage of the Pascal parser and the four detectors** (708 gaps to 0; 71 brace or `//` comments converted, stale and wrong comments corrected) - `DelphiDesignerParser.pas`, `DelphiLexer.pas`, `DelphiPreproc.pas`, `DelphiExpr.pas`, `DelphiParserContainers.pas`, `gllDelphiDFMParser.pas`, `FrmeOptionPageEmptyHandler.pas`
- (2026-11-09) **Dead Code, Unreachable Code and Unused Unit menu items honour their "Enabled" option** - `DeadCodeDetector.pas`, `UnreachableCodeDetector.pas`, `UnusedUnitDetector.pas`
- (2026-11-09) **Full DocInsight coverage of the DLL core, CompileInterceptor, the installer and every feature folder outside the parser** (about 1,500 gaps to 0), with some 40 existing comments corrected where they described the wrong behaviour (File Selector key and mouse handlers, the list-view sort direction, the ToolsAPI interface versions, `GetVirtualFile`, `BuildDivergentNames` and others) - `AppConsts.pas`, `TaskbarIntf.pas`, `CtrlUtils.pas`, `EditPopupCtrl.pas`, `ToolsAPIIntf.pas`, `InterceptIntf.pas`, `FrmFileSelector.pas`, `DocModuleHandler.pas`, `FrmReloadFiles.pas`, `ComponentPanel.pas`, `NativeProgressForm.pas`, `StartParameterClasses.pas`, `PathCompactorCore.pas`, `FrmLibraryPathSorter.pas`, `FrmeOptionPageComponentSelector.pas`, `DtmImages.pas`, `CodeInsightHandling.pas`, `FrmDDevExtOptions.pas`, `StartParameterManagerReg.pas`, `FrmeOptionPageUsesClause.pas`, `IdeDllNames.pas`, and the other units of those folders
- (2026-11-09) **Every unit the projects compile is now listed in their `.dproj`** (the new units were in the `.dpr` files only, which MSBuild accepts but the IDE's project manager does not show) - `DDevExtensions.dproj`, `CompileInterceptorW.dproj`, `DDevExtUnitTestsDUnitX.dproj`
- (2026-11-09) **Full DocInsight coverage of the analysis tools** (Code Quality, Code Style, Decirculariser, Dependency Viewer, DFM/PAS, TODO: 186 gaps to 0), and two stale comments corrected - `FrmDependencyViewer.pas`, `TodoAggregatorCore.pas`, `FrmLayerConfig.pas`, `FrmTodoAggregator.pas`, `FrmCodeStyleChecker.pas`, `FrmCodeQualityAnalyzer.pas`
- (2026-11-09) **Full DocInsight coverage of the shared libraries** (731 gaps to 0): every interface declaration documented, and wrong comments corrected (read-only stream writes raise `Exception`, not `EAbort`; a missing XML attribute reads as an empty string, not Null; `CreateNode` is unimplemented) - `Shared\FileStreams.pas`, `Shared\ImportHooking.pas`, `Shared\IDE\IDEHooks.pas`, `Shared\IDE\HtHint.pas`, `Shared\IDE\Options\FrmTreePages.pas`, `Shared\IDE\Options\FrmOptions.pas`, `Shared\Xml\SimpleXmlIntf.pas`, and the other `Shared` units
- (2026-11-09) **Editor text is read with geometric buffer growth** (20 MB: 31.3 ms to 20.6 ms) - `Shared\IDE\ToolsAPIHelpers.pas`
- (2026-11-09) **Options that cannot work on the 64-bit IDE are now disabled there with a hint** (Compilation page, the DSU hooks, Old Palette), and the Build Statistics menu item is hidden on Win64 - `FrmeOptionPageCompilerProgress.pas`, `FrmeOptionPageDSUFeatures.pas`, `FrmeOptionPageOldPalette.pas`, `CompileProgress.pas`
- (2026-11-09) **File Cleaner's "remove empty Model folders" now defaults to off** (an empty Model folder is usually deliberate) and skips modules not yet saved to disk, which made the removal act on the IDE's current folder - `FrmeOptionPageFileCleaner.pas`
- (2026-10-29) **`## [In-Service]` replaces `## [Unreleased]`.** - `CHANGELOG.md`, `DDevExtUnitTests/CHANGELOG.md`, `CLAUDE.md`
  A DDevExtensions build is in service as soon as it is built and deployed (Ian, 2026-10-29: "As soon as
  they are generated they go into service"), as for GITLAKLib, GITLAKDB and the `gll*` forks: there is no
  unreleased backlog.  The new `CLAUDE.md` records it, with the version, build and deploy steps.
- (2026-10-21) **The DUnitX runner follows the estate command-line and exit-code contract.** -
  `DDevExtUnitTests/DDevExtUnitTestsDUnitX.dpr`, `DDevExtUnitTests/README.md`,
  `DDevExtUnitTests/DUNITX-SETUP.md`, `.gitignore`
  It never called `TDUnitX.CheckCommandLine`, so it ignored the result-XML path `test_run` passes,
  wrote no report where the tool looks, and could not run one fixture with `--run:`.  It now parses
  the command line first ( an unknown option exits 251 ), writes
  `DDevExtUnitTestsDUnitX-results.xml` beside the exe when no file is named, and exits 0 green,
  failures + errors capped at 249, 250 when no test ran, 251 when the runner raised ( was 1 and 2 ).
  The suite is registered with `test_run` as `DDevExtUnitTestsDUnitX` ( GITLAKMCP `settings.ini`,
  Target73 ), so `verify_change` runs it.  `DUNITX-SETUP.md` no longer shows `-console`, which was
  never an option and now fails the run.
- (2026-10-21) **This file follows Keep a Changelog.** - `CHANGELOG.md`
  It used its own dated sections, which `verify_change` fails on every commit.  Each versioned section
  is now `## [X.Y.Z] - date`; an unversioned one joins the release above it, the one it shipped in, and
  the newest, still unreleased, opens `## [Unreleased]`.  Variant headings ( "Fixed - correctness",
  "Unit tests: ..." ) merge into the six standard categories; Known issues, notes and documentation
  blocks become labelled paragraphs, as they record no change.  Sections with no categories become one
  entry each, filed by their title.  A script moved the text and proved every old content line is still
  present, the same number of times; nothing was reworded.
- (2026-10-21) **Method Separators is listed in the Delphi 11 and 12 projects, untested.** -
  `Source/DelphiExtension.inc`, `D_D110/DDevExtensions.dpr`, `D_D110/DDevExtensions.dproj`,
  `D_D120/DDevExtensions.dpr`, `D_D120/DDevExtensions.dproj`, `README.md`, `Help.md`
  Ian, 2026-10-21: keep the older projects and give them the feature, though no machine here can build
  them.  The guard now switches it off below Delphi 11 ( `CompilerVersion < 35.0` ), where the
  code-editor paint API ( `ToolsAPI.Editor`, `INTACodeEditorEvents` ) does not exist, so `D_D102` to
  `D_D104` cannot have it.  The notifier implements only the base `INTACodeEditorEvents` interface,
  which Embarcadero extends with numbered descendants rather than changing, so it should compile
  unchanged there.  The two `.dproj` files also gain the Decirculariser references their `.dpr` files
  already had, so its units show in the Project Manager.

### Removed

- (2026-12-11) **CompileInterceptor ( 1.5.3 ): code no build reaches** — `CompileInterceptor/Source/CompilerHooks.pas`, `CompileInterceptor/Source/FileStreams.pas`, `CompileInterceptor/Source/InterceptImpl.pas`.  The Delphi 5-2010 lookups of the compiler's callback table and the version-specific project casts ( `DelphiVer` is 25 or more on every IDE we build for ); the commented-out C++ compiler callbacks, their record and `CppInitialize` import, the debug-log scaffold and `StrIsAscii`; `OptUseWriteCache`, which only the C++ path read; and from `FileStreams` everything but `TOrgStream` ( `TBufferPool`, `TBufferedWriteStream`, `TInjectStream`, `TFileCache`, `ReadAllFileUcs2`/`Ucs4`, 885 lines, holding the heap overflow in the whole-file readers and the `TInjectStream.Seek` end-origin bug the review found ).  Two `<summary>` blocks above `var` now sit on the variable they describe.
- (2026-12-11) **`Source/FormDesignerHelpers/GuideLinesHelper.pas`** (3.26.42) — an empty placeholder for Delphi 2006/2007 that no project listed.
- (2026-12-11) **Dead shared code** (3.26.41) — `Shared/FileStreams.pas` ( an orphan diverged copy of CompileInterceptor's, compiled by no project; its `VirtualFree( ..., MEM_FREE )` calls always failed ), `Shared/Hooking.pas` `ReplaceDllImport` with the truncating `PeMapImgNtHeaders` only it used, and `HookWinApiProc` / `UnhookWinApiProc` / `TWinApiHookInfo`, `Shared/ImportHooking.pas` `CreateImportLibraryList` ( it also leaked its hash table ), `Shared/IDE/IDEUtils.pas` `GetMethodImplFromDelphiInterface`, `GetQueryInterfaceImplFromDelphiInterface` and `FindObjectField`, `Shared/IDE/Options/FrmOptions.pas` `RegisterPagesEx` / `UnregisterPagesEx` and `TOptionPagesProc`.  None had a caller.
- (2026-11-28) **`Shared/FileStreams.pas` from the Delphi 10.2 to 12 projects** — `Code/DDevExtensions/D_D102/DDevExtensions.dpr`, `D_D103`, `D_D104`, `D_D110`, `D_D120` ( `.dpr` and `.dproj` each ).  No unit uses it: it was taken out of the Delphi 13 project as dead code on 2026-11-09 ( `ffcf2c5` ), but the older projects still linked it, so their DLLs carried an unused unit.  The file itself stays ( CompileInterceptor has its own copy ).  Untested: only Delphi 13 is installed here.
- (2026-11-09) **`Backup_MenuStructure`**, an unbuilt backup copy of old versions of ten units that no project referenced - `Backup_MenuStructure\CodeStyleChecker.pas`, `Backup_MenuStructure\DeadCodeDetector.pas`, `Backup_MenuStructure\DependencyViewer.pas`, `Backup_MenuStructure\DfmPasConsistency.pas`, `Backup_MenuStructure\EmptyEventHandlerDetector.pas`, `Backup_MenuStructure\Main.pas`, `Backup_MenuStructure\TodoAggregator.pas`, `Backup_MenuStructure\UnreachableCodeDetector.pas`, `Backup_MenuStructure\UnusedUnitDetector.pas`, `Backup_MenuStructure\UsesClauseManager.pas`
- (2026-11-09) **Dead code no project compiled**: the Project Settings manager (about 2,300 lines that had still received fixes), Compiler Enhancements (which no longer compiled against the interceptor interface), the experimental Step Into Skip, and an orphan copy of FocusEditor whose fix had never reached the compiled unit; `Shared\FileStreams.pas` is no longer linked into the D13 DLL, which never used it (the older IDE projects and CompileInterceptorW keep their copies) - `ProjectSettings.pas`, `ProjectSettingsData.pas`, `FrmProjectSettingManageSettings.pas`, `FrmProjectSettingManageSettings.dfm`, `FrmProjectSettingsEditOptions.pas`, `FrmProjectSettingsEditOptions.dfm`, `FrmeOptionPageCompilerEnhancements.pas`, `FrmeOptionPageCompilerEnhancements.dfm`, `DbgStepIntoSkip.pas`, `Source\FocusEditor\FocusEditor.pas`, `DDevExtensions.dpr`, `DDevExtensions.dproj`
- (2026-11-09) **Dead `ExtractFormClassName`**, which an earlier entry said was removed - `DfmPasConsistencyCore.pas`
- (2026-11-09) **The Project > "Set active build configuration" item, which had no action**, and its per-idle Project-menu scan - `IDEMenuHandler.pas`
- (2026-11-09) **The Win64 IDE notifier in CompileInterceptorW**, whose CompileProject dispatch is inactive on Win64 - `CompilerHooks.pas`
- (2026-11-09) **Dead splash code** (`TSplashScreen`, `SetSplashProgress`, no callers) - `Splash.pas`

### Fixed

- (2026-12-11) **"Invalid pointer operation" from the Dependency Viewer when the 64-bit IDE closed with its window open** (3.28.47) — `Source/DependencyViewer/FrmDependencyViewer.pas`, `Source/CodeStyleChecker/FrmCodeStyleChecker.pas`, `Source/Decirculariser/FrmDecirculariser.pas`, `Source/TodoAggregator/FrmTodoAggregator.pas`, `Source/LibraryPathSorter/FrmLibraryPathSorter.pas`, `Source/PathCompactor/FrmPathCompactor.pas`, `README.md`.  The 64-bit shutdown log showed `LateLoader[12] unload threw EInvalidPointer` three times on 2026-12-11; index 12 is the Dependency Viewer.  Its window is owned by the IDE's `Application`, which frees it first when the IDE closes with the window open; its `FormDestroy` did not clear the singleton, so `CloseInstance` then freed the same window again.  Proved live: closing the IDE with the window open logged the fault, closing the window first did not.  The other tool windows already clear the singleton in `FormDestroy` ( "freed by its owner rather than through Close / CloseInstance" ); the same line is now in the five that lacked it ( Code Style Checker, Decirculariser, TODO Aggregator, IDE Path Sorter, IDE Path Compactor ).  **Not changed:** a suspected search-path defect ( `Values[ 'UnitDir' ]` thought empty ) was disproved live the same day: for a real project it returns the search path, set for the base or for Win64 alone, and the Dependency Viewer followed `{$I}` through it; the earlier wrong result came from a hand-written test project the IDE did not load as configurations.
- (2026-12-11) **The text-file reader lost bytes after a BOM, and a read limit let one extra block through** (3.28.46) — `Shared/PascalParser/DelphiLexer.pas`, `Shared/IDE/ToolsAPIHelpers.pas`, `DDevExtUnitTests/TestDelphiLexerDUnitX.pas`.  `LoadTextFileToUtf8String( File, Limit )` read up to the limit plus one buffer: the reader reads its first block with the BOM in its constructor, before the limit can be set, and did not count that block.  Asked for 8192 bytes of an 8293-byte file it returned all 8293, and asked for 100 it returned 4196.  The first block now counts, and setting a limit below what is already buffered drops the rest.  Found by strengthening a weak test ( the suite's `DDevExtUnitTests/CHANGELOG.md` ); red first ( Expected 8192 but got 8293 ), and both halves mutation-proved ( KILLED ).  `GetUnitNameFromFile`, which reads a unit's name from its first bytes, asked for 4096 and really read 8192; it now asks for 8192, so a long header comment before `unit` still fits.  The review of that fix found the reader's older defect beneath it: `ReadBOM` took the BOM's length off the first block's byte count, while `FillBuffer`, the line reader and the read limit took that count as the end of the data.  A UTF-8 file of BOM + "ab" read as empty, reading by line lost the last three bytes of the first block, and a limit below twice the BOM's length over-read.  The count now always means the end of the data ( `ReadBOM` moves only the start ), and `Eof` refills a used-up buffer before answering ( a BOM alone is not yet the end ).  New test `TestFileReaderBomFirstBlock`, red first ( "Expected [ab] but got []" ); putting the old count back and loosening the limit's floor are both KILLED; `Eof`'s `FBufStart >= FBufCount` against `FBufCount = 0` SURVIVES as an equivalent mutant ( the refill just before it makes them agree ).  Review ( fresh subagent, adversarial ): fixed, the floor and the BOM count ( above ); fixed, a helper inserted between another function and its doc comment; declined, a second, larger limit after a smaller one would skip the dropped bytes ( no caller sets it twice; documented ); declined, the Hooking probe adds little ( kept: it guards a future change ).
- (2026-12-11) **Sort Projects in Group asked to save, close and reopen a group that was already sorted** (3.26.45) — `Source/ProjectGroupSorter/ProjectGroupSorter.pas`, `Source/ProjectGroupSorter/ProjectGroupSorterCore.pas`, `DDevExtUnitTests/TestProjectGroupSorterDUnitX.pas`, `README.md`, the unit-test docs.  The "already in alphabetical order" test ran only on the saved file, after the confirmation; the command now checks the group's own project order first ( `ProjectsInSortedOrder`, the sort's own key ) and says so without the reload prompt.  The file check stays for the rest.  **Found** by the 64-bit live test of 2026-12-11.  **Tests:** 632 ( 1 new; mutations dropping the case-folding, the extension stripping or the folder stripping all KILLED ).  Review ( fresh subagent ): the first test could not tell case apart, did not pin the extension and claimed an agreement it did not check; now one `ProjectSortKey` serves the sort and the check, and the test asserts each part of the key and that the sort leaves a group the check calls sorted unchanged.  Declined: hand-edited, out-of-order target blocks in a group whose projects are sorted now get "already sorted", but `Group.Save` rewrote them from the IDE's order before the old file check too.
- (2026-12-11) **"Invalid pointer operation" from DDevExtensions when the 32-bit IDE closed** (3.26.44) — `Source/Main.pas`, `README.md`.  `UninstallHooks` freed the Tools > DDevExtensions submenu after something else had already freed it.  Proved from a dump taken at the box ( `C:\ProgramData\GITLAK\IdeTrap\bds32-ddevext-unload-2026-12-11.dmp` ): the exception is `System.Error( reInvalidPtr )` in `TObject.FreeInstance`, at the end of the submenu's own `TMenuItem.Destroy`, under `FreeAndNil( DDevExtensionsMenu )`; the block's heap header carries the free flag.  The same fault was in the 64-bit shutdown log of 2026-12-10 ( `LateLoader[22] unload threw EInvalidPointer` ), where it is swallowed.  A free notification ( `TMenuFreeWatcher` ) now clears the global when the submenu is destroyed by anyone else, so it is never freed twice.  **Not found:** what freed it first; five open-use-close cycles of the 32-bit IDE ( a bare session, a project open, compile and close-all of two projects, Tools > Options saved ) all closed cleanly, so the trigger is still to be caught.  Review ( fresh subagent ): `IDELoaded`'s run-once test was the submenu global, which the watcher can now clear, so it has its own flag ( `IDELoadedDone` ); declined: the features' child items would still be freed twice if the IDE freed the submenu while they lived, but on the 32-bit IDE every unloader's exception shows a box and none did, so the submenu went after they ran, and this change makes that path no worse.
- (2026-12-11) **CompileInterceptor ( 1.5.4 ): with 1.5.3 every compile in the 32-bit IDE failed with "Close error"** — `CompileInterceptor/Source/CompilerHooks.pas`, `CompileInterceptor/Source/CompileInterceptorW.dproj`.  The compiler reads its file-close result from EAX, which the Close hook, declared as a procedure, only passes on because nothing runs after the original's call.  1.5.3 built a warning text inline in that hook, so the string clean-up in its epilogue overwrote EAX and every `.dcu` and `.exe` failed with F2043 / E2043 "Close error"; closing the failed compile dialog then raised an access violation in the IDE's `TProgressForm.ToggleVisibilityForLineCount`.  The warning now lives in `ReportCloseFault`, and the hook carries a comment on why it must hold no managed value.  **Found** by the live test in the 32-bit IDE; the command-line compiler, which loads no interceptor, built the same sources.  **Proved** live: the same project compiled with 1.5.4 installed, the one change between the two.  The other callbacks are functions with a declared result and are unaffected.
- (2026-12-11) **Build-area Lows of the 2026-12-10 review** (3.26.43) — `Source/CompileBackup/FrmeOptionPageCompileBackup.pas`, `Source/StartParameterManager/StartParameterClasses.pas`, `Source/LibraryPathSorter/FrmLibraryPathSorter.pas`, `Source/ParallelBuild/ParallelBuild.pas`, `Source/ParallelBuild/ParallelBuildCore.pas`, `Source/CompileProgress/CompileProgress.pas`, `Source/CompileProgress/FrmBuildStatistics.pas`, `Source/StartParameterTeam/FrmeOptionPageStartParameterTeam.pas`, `Source/ProjectSettings/FrmProjectSettingsSetVersioninfo.pas`, `Source/ProjectSettings/FrmProjectSettingsSetVersioninfo.dfm`, `DDevExtUnitTests/TestParallelBuildCoreDUnitX.pas`, `DDevExtUnitTests/TestStartParameterClassesDUnitX.pas`, `Help.md`, `README.md`, the unit-test docs.  Compile Backup ( #12 ): a module's backup list is merged at each compile, not replaced, so a backup from an earlier compile ( a `.dfm.cbk` ) is still deleted on close or save; the unused `Utf8BOM` is gone.  Start Parameters ( #13 ): `TStartParamMacro.SetName` compares the new name ( it compared the value, so a rename to a macro whose value equals its old name was skipped ).  IDE Path Sorter ( #19 ): Apply asks once, without the OK-only "About to write" box after the confirmation.  Parallel Build ( #15 ): a loaded package counts as a project's only by its exact name or the name with a LIBSUFFIX the project's `.dproj` declares, `$(Auto)` standing for digits ( a prefix match took project Foo for a loaded FooBar370 and sent the whole group to the IDE's serial build ); the test is `ParallelBuildCore.IsProjectPackageName` with `DprojLibSuffixes`.  Compile Progress ( #16 ): the progress bar is hidden and the time shown also when the compile raises; a build over a day keeps its days in the time; the never-installed Win64 group-compile hook and the unused `FPasFilesLock` are gone.  Build Statistics ( #17 ): unit metrics are cached per file and its write time, so a filter change no longer re-reads and re-parses every unit on the main thread; `Help.md` says the per-unit time is the gap between `.pas` opens.  Local Start Parameters ( #20 ): the kept write time of a rewritten `.dproj` and its cost to time-based tools are documented.  Set Versioninfo ( #21 ): the increment options are updated from their own clicks, not changed and re-clicked on every idle tick; deselecting a project keeps the fields ( they were reset to 1.0.0.0, which Apply to all then wrote ).  Declined ( #18 ): the backup history's 10-second lock wait ( only reached when the other IDE hangs holding a lock it keeps for milliseconds ) and its growth ( one pinned entry per manual Path Compactor run, the only way back from it ); #17's per-project `SaveAll` and statistics refresh in a group build ( `SaveAll` saves only modified modules ); #14 ( `ItemAtPos( ..., False )` already gives `Count` below the last row, so that drop already reached the end; a drop outside the client area, the only -1 case, now goes to the end too, and the list is single-select ).  Review ( fresh subagent ): 3 findings and a note, all fixed: a digits-only suffix rule missed the estate's `.Delphi13` and `240rsdelphiwin6413` packages ( now the declared suffixes ); the #14 comment named the wrong cause; a metrics result from a momentarily locked file was cached as empty; the cache is freed before `inherited Destroy`.  **Tests:** 631 ( 2 new, both mutation KILLED ).  **Not live-tested:** Compile Backup deletion, Path Sorter drag and Apply, Parallel Build with a loaded package, Compile Progress on a failing compile, Build Statistics filtering, Set Versioninfo increment page.
- (2026-12-11) **CompileInterceptor ( 1.5.3 ): an interceptor's stream that raised unwound through the compiler** — `CompileInterceptor/Source/CompilerHooks.pas`, `CompileInterceptor/Source/InterceptImpl.pas`, `CompileInterceptor/Source/CompileInterceptorW.dproj`.  The compiler's Read, Seek, Write, FileStatus and Close callbacks called a plug-in's virtual stream with no guard, so an exception there ( a foreign module's class included ) crossed the compiler's frames inside delphicoreide; each now reports it as a compiler warning naming the file and the call, and returns the failure value ( -1 ), and Close still closes the compiler's own handle.  The exported `GetFileContent` lets nothing cross back to the calling module ( logged, nil returned ).  A virtual file of 0 or 1 bytes is a file ( FileStatus reported it missing: the test was `> 1` ).  `BeforeCompile` takes the project file name through the interface `Supports` returned, not a hard cast of whatever was passed.  Review findings shared #1, #2 and three of #23.  Declined from #23: making `IUnicodeString` stdcall ( a plug-in ABI change ), the services use-after-free when shutdown overlaps a compile ( it needs x86 cdb on an IDE close, as shared #5 did ), and the example plug-in that registers nothing ( a Delphi 7-era template no project builds ).  Review ( fresh subagent ): 2 findings, both fixed: the stream `GetFileContent` read leaked if its wrapper's constructor raised, and a comment claimed an older IDE could not load the DLL ( it can, and then patches nothing ).  **Not live-tested:** a raising plug-in stream ( no plug-in of ours supplies streams ); loading and compiling in the 32-bit IDE is for Ian.
- (2026-12-11) **Core Lows of the 2026-12-10 review: settings, Component Selector, File Selector, menus, keys, project-group sort** (3.26.42) — `Source/PluginConfig.pas`, `Source/ComponentSelector/ComponentSelector.pas`, `Source/FileSelector/FrmFileSelector.pas`, `Source/FileSelector/FrmFileSelector.dfm`, `Source/UsesClauseManager/UsesClauseManagerCore.pas`, `Source/FormDesignerHelpers/RemoveExplicitProperty.pas`, `Source/FormDesignerHelpers/LabelMarginHelper.pas`, `Source/IDEMenuHandler/IDEMenuHandler.pas`, `Source/Keybindings/FrmeOptionPageKeybindings.pas`, `Source/ProjectGroupSorter/ProjectGroupSorter.pas`, `Installer/Main.pas`, `DDevExtUnitTests/TestUsesClauseManagerCoreDUnitX.pas`.  Settings: a save the file system refuses at the end of a batch update ( the other IDE holding the file, a full disk ) is logged and retried on the next change; it raised out of finally blocks, which at start-up skipped the rest of the menu build.  Component Selector: its options page is unregistered when it is destroyed ( the dialog's page list kept a method of the freed object ); the alternate-row colour is capped at 255 per channel ( a near-white list wrapped to near black ); the search glyph is loaded once instead of at every unfocused paint.  File Selector: the saved sort column and direction are applied when it opens ( loaded, never used ); a saved filter column outside the list keeps the default ( it selected nothing and the filter matched no file ); a relative search or browsing path is resolved against the project's folder instead of by changing the IDE's process-wide current directory during the scan ( a blank entry is skipped; it scanned the current drive's root ); releasing Shift puts "Add to implementation uses" back as it was ( it was always ticked afterwards ), also when focus leaves the list or the filter edit with Shift still down; the write-only path cache and the unused `TInfo.FormCaption` are gone.  `TUnitExportsDatabase.ResolveDirectory` ( Uses Clause Manager and File Selector ) puts a root-relative entry ( `\Lib` ) on the project's drive, not the IDE's current one.  Remove Explicit* properties: the copied `TControl.DefineProperties` says why it omits the D13 VCL's `SkipInheritedExplicit` ( reached only outside the designer, where it can never apply ).  The File Selector menu item stays available with no project open ( it works then, listing the library path ) and costs one `GetActiveProject` per idle tick instead of two.  Ctrl+Alt+PgUp's Find Declaration puts back the action list's `Tag` it borrows.  Project group sort: a failed save of the group stops the sort ( the older file on disk would have been sorted, losing newer members ), and a part-written temporary file is deleted.  The installer asks for the AppData folder with its own window handle, not the global form variable.  `LabelMarginHelper` documents why turning the option off leaves existing labels with its margins class.  Declined: deleting OldPalette ( a feature: Ian's call ).  **Tests:** `TestResolveDirectory` asserts the root-relative case ( mutation KILLED ); every other changed unit needs the IDE, so the suite cannot link it.  Review ( fresh subagent ): 5 findings, 3 fixed ( MSXML's save failure is an `EOleException`, not one of the classes caught; Shift state left set on focus loss; blank and root-relative path entries ), 2 declined: the saved form-name sort running before form names exist ( they come from the IDE's module list, not the background thread ), and the `SkipInheritedExplicit` port, which was dead code and is replaced by the note.  **Not live-tested:** Component Selector colours and options page, File Selector sort, filter column, Shift and relative paths, project group sort, Ctrl+Alt+PgUp, the installer.
- (2026-12-11) **Shared-code Lows of the 2026-12-10 review: hooking, hash lists, XML, file watcher, IDE helpers** (3.26.41) — `Shared/Hooking.pas`, `Shared/IDE/IDEHashLists.pas`, `Shared/Xml/SimpleXmlDoc.pas`, `Shared/FileWatcher.pas`, `Shared/IDE/IDEUtils.pas`, `Shared/IDE/DirMacros.pas`, `Shared/IDE/IDEHooks.pas`, `Shared/IDE/FrmBase.pas`, `Shared/IDE/HtHint.pas`, `Code/DDevExtensions/Source/FrmeBase.pas`, `Source/ExternalModMonitor/ExternalModMonitor.pas`, `Source/FileSelector/FrmFileSelector.pas`, `Source/OldPalette/OldPalette.pas`, `Source/Keybindings/FrmeOptionPageKeybindings.pas`, `Source/DSUFeatures/FrmeOptionPageDSUFeatures.pas`, `Source/UnusedUnitDetector/UnusedUnitDetector.pas`, `Source/PathCompactor/PathCompactorCore.pas`, `Source/PathCompactor/PathCompactorEnvVars.pas`, the six `D_D1xx` project files, `README.md`, `PathCompactor-IntegrationBrief.md`.  Hooking: `call dword ptr fs:[disp32]` is measured as 7 bytes ( it was 6, so a trampoline split it ); `FindMethodPtr` started inside a region scans only what is left of it and no further than a match can fit ( it used the whole region's size from the start address, read into the next, inaccessible page and found nothing ); `CreateOrgCallMethodPtr` raises when called off the main thread ( its trampoline block is shared and unlocked ).  `TStringStringHash.Clear` rewinds its preallocated pool like its integer twin ( the pool was never reused and kept its old keys alive ).  SimpleXmlDoc: `Root` and `DocumentElement` of a document with no element answer nil ( an access violation before ), and `Options` reads back what was set ( always empty before ).  File watcher: a burst of changes that overflows Windows' buffer is reported as a change to the whole folder, and External Mod Monitor then refreshes every open module file there ( unforced, so only files whose time moved reload ); the changes were dropped before; a stop request left in the completion port no longer stops the next worker at once.  `ExpandDirMacros` takes `$(Platform)` and `$(Config)` from the project before the environment ( a machine-wide `PLATFORM` variable decided the folders searched ) and leaves an unknown macro as written ( `$(Unknown)\Source` became `\Source` ); the scanner is the new IDE-free `DirMacros` unit.  `DelphiInterfaceToObject` no longer takes a C++ object's interface pointer for a `TObject` on Win32, and its four callers that used the result unchecked now check for nil.  A failed load of the compiler DLL no longer makes the IDE's own version pass for the compiler's.  The form and frame base classes skip only a DFM property this IDE's VCL lacks or a value it cannot take, and log it; any other reading error now raises, so a broken form reaches EurekaLog instead of opening half loaded.  `IDEUtils.GetFileSize` is renamed `GetFileSizeByName` ( it hid `Winapi.Windows.GetFileSize` from every unit using IDEUtils ) and returns the full 64-bit size ( File Selector showed the low 32 bits ).  `HtHint` names `System.UITypes` ( three H2443 hints in the test build ).  Declined: making `CodeRedirect` check the bytes it overwrites ( callers pass no expected bytes, and a code pointer does not say how long its routine is ).  Not taken here: the CompileInterceptor items of the same report ( #23 ), which need the 32-bit IDE live.  Review ( fresh subagent ): 4 findings, all fixed: the DFM filter now reads the reason inside TReader's wrapped 'Error reading X.Y: reason' message ( it matched only the bare reason, so it skipped nothing ); `MaxOffset` again limits only where a match starts; an overflow completed while the watches are rebuilt is reported too; comments describing the old `ExpandDirMacros` are corrected and Unused Unit Detector skips any search folder still holding a `$(`.  Declined within them: a wildcard-ended pattern at a region's very end and a match spanning two executable regions ( neither occurs in the patterns we search ), and a test of the PLATFORM/CONFIG precedence ( it lives in IDEUtils, which needs the IDE ).  **Not live-tested:** External Mod Monitor after an overflow, the narrowed DFM error handling in an older IDE.
- (2026-12-11) **Paths Lows of the 2026-12-10 review: Dependency Viewer, Excel export, File Cleaner** (3.26.40) — `Source/DependencyViewer/DependencyViewer.pas`, `Source/DependencyViewer/DependencyViewerCore.pas`, `Source/DependencyViewer/FrmDependencyViewer.pas`, `Source/Decirculariser/IdeUnitSource.pas`, `Source/DeadCodeDetector/DeadCodeDetector.pas`, `Source/ExcelExport/FrmExcelExport.pas`, `Source/FileCleaner/FrmeOptionPageFileCleaner.pas`, `DDevExtUnitTests/TestDependencyViewerCoreDUnitX.pas`, `DDevExtUnitTests/TestExcelExportDUnitX.pas`.  Dependency Viewer: include files are looked for on the project's search path and the IDE library path with macros expanded and relative entries resolved against the project's folder ( they were resolved against the IDE's current folder, without macros, so `{$I}` files were missed and define-driven branches judged wrongly ); the routine is now shared with the Dead Code Detector ( `ProjectIncludeDirs`, moved to `IdeUnitSource` ), and a folder is listed once; every member of a cycle now has the same depth ( it depended on which member the walk met first ); a second file with the same unit name no longer lists each dependency twice; an unreadable `LayerConfig.txt` no longer stops the viewer from opening ( it starts with the default layers and says so ); the two CSV export buttons are disabled during a scan or a render; the circular-reference CSV no longer gives step 1 a uses type ( it starts the chain ), and layer and unit names starting `=`, `+`, `-` or `@` are written so a spreadsheet does not read them as formulas; the DOT legend shows the light-blue node only when one is drawn; a leftover marker-stripping loop is gone.  Excel export: a column holding anything but plain decimal numbers is formatted as text before the values go in ( checked against Excel 16: `1/2`, `1E5` and `00123` were converted ), while a column of numbers stays numeric, the sheet name is made one Excel accepts, a column width is capped at Excel's 255, and the unused save-to-file path is removed ( with alerts on, an overwrite prompt in an invisible Excel would have hung the IDE ).  File Cleaner: a project save now cleans too ( `.dproj`, a project module's file name, was never in its list ); an empty `__history`, `Model` or `Modell` that is a junction or link is left alone ( removing one removes the link even when its target holds files ); the C++ and CLX extensions and the always-defined `COMPILER9_UP` / `COMPILER10_UP` blocks are gone.  Declined: the recursion depth of the depth and impact walks and the sorted inserts of the impact view ( they need a uses chain thousands of units long; nothing measured shows a cost ), and RTL units in the DOT graph ( only project files are scanned, by design ).  Four tests ( 617 in all ).  An independent review found 4 more: the whole sheet was formatted as text, numbers included ( now per column ); the layer warning did not say that OK in the Layers dialog replaces the unreadable file; project saves were never cleaned ( older than this version ); all fixed.  Declined: include files now also looked for on the library path cost one probe per folder for each missing include ( the compiler looks there too ).
- (2026-12-11) **Paths Lows of the 2026-12-10 review: External Mod Monitor and IDE Path Compactor** (3.26.39) — `Source/ExternalModMonitor/ExternalModMonitor.pas`, `Source/PathCompactor/PathCompactorCore.pas`, `Source/PathCompactor/FrmPathCompactor.pas`, `DDevExtUnitTests/TestPathCompactorDUnitX.pas`.  External Mod Monitor: a debounce under 50 ms in the settings file ( 0 stopped refreshing for good: a timer with interval 0 never fires ) now becomes the default 200, and a negative load grace becomes 0 ( it wrapped to a grace without end ); a unit folder missing when the project opened, and created later, is now watched from the next scan; on a network, removable or optical drive a missing folder waits 5 minutes before it is probed again, and when the share or drive root does not answer either, the whole root waits, in one list shared by every project, so a dead share costs two probes every 5 minutes however many folders and projects use it; the per-project folder list is sorted, so a scan no longer costs units x folders; IDE save stamps whose change never arrived are dropped instead of kept for the session, and none are kept while monitoring is off; the tray balloon has its own hidden window, so it cannot collide with another plug-in's icon on the application window.  ( Turning monitoring off already stopped a pending refresh: review L2 needed no change. )  IDE Path Compactor: UNC entries ( `\\server\share\...` ) lost their leading `\\` when split into segments, so none was ever compacted and junk `server\share` candidates were counted ( a bare `\\server` or a `\\?\` prefix is not proposed ); a set with nothing removed or rewritten is now written back exactly as stored, so one that differed only in spaces or empty entries is neither rewritten nor backed up; "Remove Unused" reads each project file once, inside the guard that skips an unreadable file ( a file locked between two reads raised out of the scan ); the path-type list reads its values as `NativeInt`.  Declined: a quoted entry containing `;` ( the IDE stores paths unquoted, and `;` is its separator ).  Two tests ( 613 in all ).  An independent review found 4 more, all fixed: the folder retry was kept per project and per folder, so a dead share was probed once per folder and project every 5 minutes, all in one scan; removable and optical drives were treated as local; save stamps collected while monitoring was off; a bare server could be proposed as a variable.  Declined: a local junction that points to a share is still taken as local.
- (2026-12-11) **Analyser Lows of the 2026-12-10 review: Dead Code, Code Quality, Code Style, TODO navigation** (3.26.38) — `Code/DDevExtensions/Source/DeadCodeDetector/DeadCodeCore.pas`, `Code/DDevExtensions/Source/DeadCodeDetector/FrmDeadCodeDetector.pas`, `Code/DDevExtensions/Source/CodeQualityAnalyzer/CodeQualityCore.pas`, `Code/DDevExtensions/Source/CodeQualityAnalyzer/FrmCodeQualityAnalyzer.pas`, `Code/DDevExtensions/Source/CodeStyleChecker/CodeStyleCore.pas`, `Code/DDevExtensions/Source/CodeStyleChecker/CodeStyleChecker.pas`, `Code/DDevExtensions/Source/CodeStyleChecker/FrmCodeStyleChecker.pas`, `Code/DDevExtensions/Source/CodeStyleChecker/FrmTypePrefixEditor.pas`, `Code/DDevExtensions/Source/TodoAggregator/TodoAggregatorCore.pas`, `Code/DDevExtensions/Source/TodoAggregator/FrmTodoAggregator.pas`, `Code/DDevExtensions/Source/Decirculariser/IdeUnitSource.pas`, `DDevExtUnitTests/TestDeadCodeCoreDUnitX.pas`, `DDevExtUnitTests/TestCodeQualityCoreDUnitX.pas`, `DDevExtUnitTests/TestCodeStyleCoreDUnitX.pas`, `DDevExtUnitTests/TestTodoAggregatorCoreDUnitX.pas`, `Help.md`, `README.md`.  Dead Code: in `FA, FB: Integer` only `FB` was collected; the parameter of a method-pointer field (`FOnX: procedure( Sender: TObject ) of object`) was collected as a field `Sender`; a routine declared `forward` was reported twice; and a member named by a directive word that is not reserved (`Add`, `Remove`, `Read`, `Index`, `Helper`) was never collected, so never reported, while its uses were not counted either (now both are) (#9).  The Dead Code window had no `interface` scope entry, added a name to the ignore list twice, and opened a result only from disk without moving the caret; it now uses the shared opener (#8).  Code Quality: a handler that only cleans up and re-raises (`except Log; raise; end`) was a catch-all; a negative whitelist entry (`-7`) never matched, the lexer giving `-` and `7`; a `try` cleared every pending `Create`, so in `A := TA.Create; B := TB.Create; try` A was never reported; the filter offered `Memory Leak`, which nothing detects (#10).  An empty unit was counted as "could not be read", and both the Quality and the Style scan swallowed every exception: they now skip only a unit that cannot be read (`EStreamError`, `EOSError`, `EEncodingError`), leaving a fault in the analyser to EurekaLog (#11).  Closing the IDE or unloading the plug-in during a Quality or Style scan freed the window under the scan; it now cancels the scan and the scan releases the window, as the Dead Code window already did (#6).  The type-prefix rule editor warned of a conflict also when the longer pattern came first, which is harmless (the check is now `TypePatternConflicts` in `CodeStyleCore`) (#14).  Opening a Style result or a TODO put the caret at the lexer's column, which counts UTF-8 bytes with a tab as 1; `OpenFileAtLine` now converts it to the editor's column (`ConvertPos`), and a TODO on a later line of a block comment gives the same kind of column (#2).  #7 (unit-scope hits under the category filter) was already fixed in 3.26.26; a test now pins its category.  Seven tests and two strengthened (611 in all); all 10 mutations of the fixes killed.  An independent review found 7 more, all fixed and mutation-proved: a conditional re-raise (`if X then raise;`) hid a swallowing handler; a `try` after `if X then A := TA.Create else A := TB.Create` left one branch pending, and an owned component (`Create( Self )`, `Owner`, `AOwner`, `Application`) was reported; a directive word in a declaration (a property's `read`, `default`, `message`) counted as a use of a member of that name, so it now counts only where an expression or statement stands; an inline record field (`FR: record ... end;`) ended its class early (older than this version); a forward routine matched any later header of its name, skipping a different overload; an include directive before a field's `;` swallowed the next field; and a minus after `^` or a comment was taken as a negative literal.  Not testable outside the IDE, for a live check: #2's caret on a line with tabs or accents, #6, and #8's open and ignore.

- (2026-12-11) **Parser Lows of the 2026-12-10 review: lexer, preprocessor, DFM parser, links in collections** (3.26.37) — `Shared/PascalParser/DelphiLexer.pas`, `Shared/PascalParser/DelphiPreproc.pas`, `Shared/PascalParser/DelphiDesignerParser.pas`, `Shared/PascalParser/gllDelphiDFMParser.pas`, `Shared/PascalParser/gllDfmCompare.pas`, `Code/DDevExtensions/Source/DfmLinkGuard/DfmLinkGuardCore.pas`, `Tools/DfmNoiseMeasure/DfmLinkCheck.pas`, `DDevExtUnitTests/TestDelphiLexerDUnitX.pas`, `DDevExtUnitTests/TestDelphiPreprocDUnitX.pas`, `DDevExtUnitTests/TestDelphiDesignerParserDUnitX.pas`, `DDevExtUnitTests/TestDfmParserDUnitX.pas`, `DDevExtUnitTests/TestDfmLinkGuardCoreDUnitX.pas`, `DDevExtUnitTests/TestDfmLinkCheckDUnitX.pas`, `Help.md`, `README.md`.  A lone CR did not end a line: a CR-only file put every token on line 0, and after a `//` comment ending in a CR the next line lost its first character; CR, LF and CR LF now end a line alike in white space and both comment styles (#1).  A `$IFDEF` with no symbol took its branch and `$IFNDEF` skipped it, the opposite of the comment's "undefined" (#3).  A directive left open at the end of the text lost its last character (`{$DEFINE ABC` defined `AB`) (#4).  An include named by an absolute path (or a one-character name) was never loaded, and `{$I+}` / `{$I-}` were recorded as include files `+` / `-` (#5).  An `end` line with trailing blanks was not seen, so every later object nested one level too deep (#13).  DFM Link Guard missed a link lost inside a collection item (an action bar's `Action = dmActions.actSave`), because the compare sees a collection as one value: each lost `Name = Module.Component` line is now reported as `Collection.Name` on its component, an item link that only moved to another item is not, and `DfmNoiseMeasure links` reads such a loss as restored or moved by the items (#12).  Seven tests (603 in all); all 14 mutations of the fixes killed.  An independent review found 5 more: deleting a collection item ( a grid column bound to a data module ) was reported as a lost link, so a line now counts only while the collection keeps as many items, and a collection removed whole is the user's edit; `{$I-,R-}` was still taken for an include; `InnerAssignments` (public) split only on LF, so a caller passing a value with lone CR line ends would see no collection links (the parser joins a CR-only file with CR LF, so the guard itself was not affected; test added afterwards in the suite); and `DfmNoiseMeasure links` split `TableView.Columns.DataSource` at the first dot, so such a link never read as restored (every split is now tried); 4 fixed, 1 declined (a root-relative include in a unit never saved takes the current drive: it has no folder yet; now commented).  Declined from #12: a link removed with its whole component stays out, by design (the component's removal is the change).

- (2026-12-11) **Editor Lows of the 2026-12-10 review** (3.26.36) — `Code/DDevExtensions/Source/DSUFeatures/StrucViewSearch.pas`, `Code/DDevExtensions/Source/DSUFeatures/FrmeOptionPageDSUFeatures.pas`, `Code/DDevExtensions/Source/DSUFeatures/DSUFeatures.pas`, `Code/DDevExtensions/Source/PathCompactor/PathCompactorCore.pas`, `Code/DDevExtensions/Source/DfmLinkGuard/DfmLinkGuard.pas`, `Shared/PascalParser/gllDfmCompare.pas`, `DDevExtUnitTests/TestPathCompactorDUnitX.pas`, `DDevExtUnitTests/TestDfmCompareDUnitX.pas`, `Help.md`, `README.md`.  Structure View Search preselected an item whose type matched the filter over one whose name did, because the match used the whole caption and the ranking only the name; now only a name match ranks (a type match is still listed), and the alternate row shade is clamped, so a channel below 10 no longer wraps to near-white on a dark theme (#14).  Replace Open File At Cursor set the process's current directory to resolve relative search-path entries, under every other thread of the IDE; the entries are now made absolute by name (`AbsoluteDirList`) and searched without the current directory (`FindFileInDirs`), and a project with no active configuration no longer raises (#15).  A failure to undo the editor zoom no longer stops the IDE's desktop switch: it goes to the debug output (#16).  The Kill dexplore.exe box did nothing since XE8 and is removed from the page on those IDEs, the boxes below it moving up; the never-installed `TMethodPropertyEx` and its commented hook are deleted (#17).  `ReadDfmFile` (BOM-stripping reader) moves to `gllDfmCompare`, shared with `Tools/DfmNoiseMeasure` (#21).  Three tests (596 in all), mutation-proved.  An independent review found 4 more: a root-relative search entry or name (`\inc`) took the IDE's current drive instead of the project's, and such a name went to the IDE without its drive (both now anchored by `AnchoredPath`, and `FindFileInDirs` takes the base folder); a `/`-rooted entry was joined to the project folder (`/` now counts); and the new helper's name clashed with a different rule in `ParallelBuildCore` (renamed `IsRootedSearchName`); 3 fixed, 1 declined (duplicates are removed before entries are made absolute, as before: extra file checks, never a different result).  Declined: #18 (the DFM Link Guard per-file reads already catch every exception they can raise: the DFM parser never raises and the Latin-1 decode cannot fail) and #19 (the 3-second module scan costs a few thousand string compares; stopping it would leave a module closed and reopened between scans unwatched).

- (2026-12-11) **Editor and DFM/PAS Consistency Lows of the 2026-12-10 review** (3.26.35) — `Code/DDevExtensions/Source/Editor/FrmReloadFiles.pas`, `DfmPasConsistency/DfmPasConsistencyCore.pas`, `DfmPasConsistency/FrmDfmPasConsistency.pas`, `Help.md`, `DDevExtUnitTests/TestDfmPasConsistencyCoreDUnitX.pas`.  Reload Files' diff: when the wait for the diff tool could not be registered the process handle was closed twice, which can close an unrelated handle another thread was given (editor #7); the temporary file handle was an `HFILE`, 32 bits, so on Win64 a failed `CreateFile` was never seen (#8); a form was written as the designer's binary resource and diffed against the text .dfm, so the diff was unreadable, and a unit never saved raised an OS error into the IDE; the form is now converted to text and an unsaved unit is refused with a message (#9); a diff tool still open when the plug-in unloaded left its thread-pool wait pointing into unloaded code; the unload now unregisters every pending wait, waiting for a callback in progress, and releases its handle and file (#10).  DFM/PAS Consistency: the non-component filter matched type names by substring, so a deleted `TListBox`, `TListView` or `TStackPanel` was never reported missing; it now matches whole names, or prefixes and suffixes no component class has, and no longer treats `TXMLDocument` (a component) as a non-component (#11); a unit-qualified field type was read as its first part (`Vcl`), a false type mismatch (#12); a string value holding `= <` opened a collection and hid the components after it (#13); Copy and Export named only the DFM file, a filter change dropped the "could not be read" count from the summary, and an encoding or I/O error ended the scan and lost its results (#22).  Three tests added (593 in all); the filter, qualified-type and collection-open changes are mutation-proved, and a stricter collection-close test was dropped because no test could see a difference.  The diff-tool changes run only in the IDE (Win32; the feature is inert on Win64).  An independent review found 5 issues, all fixed: a diff tool exiting at once could run the wait callback, and free the item, before `RegisterWaitForSingleObject` stored its handle (the lock is now held across the registration); a callback freeing its item outside the lock was not waited for by the unload (it now frees inside the lock); `EInvalidImage` from a rejected form-resource header escaped both the diff and the scan (both now catch `EFilerError`); the summary kept the previous scan's project and unreadable count after a cancel (cleared at scan start); and a suffix rule `STREAM` hid a deleted Indy `TIdIOHandlerStream` (stream classes are now named, plus the `TStream...` prefix).
- (2026-12-11) **The uses-area Lows of the 2026-12-10 review** (3.26.34) — `Code/DDevExtensions/Source/UsesClauseManager/UsesClauseManager.pas`, `UsesClauseManager/FrmUsesClauseManager.pas`, `Decirculariser/Decirculariser.pas`, `Decirculariser/FrmDecirculariser.pas`, `Decirculariser/DecirculariserCore.pas`, `TodoAggregator/TodoAggregator.pas`, `TodoAggregator/FrmTodoAggregator.pas`, `TodoAggregator/TodoAggregatorCore.pas`, `UnusedUnitDetector/UnusedUnitCore.pas`, `UnreachableCodeDetector/FrmUnreachableCodeDetector.pas`, `Help.md`, `DDevExtUnitTests/TestUnusedUnitCoreDUnitX.pas`, `DDevExtUnitTests/TestDecirculariserCoreDUnitX.pas`, `DDevExtUnitTests/TestTodoAggregatorCoreDUnitX.pas`.  The Uses Clause Manager, Decirculariser and TODO Aggregator opened from their menu items when switched off; they now say they are disabled, as the other tools do (L1).  Their `CloseInstance` freed the form while a scan or database build was still on the stack; it now stops the work and the form releases itself when the work unwinds, as Unused Unit does (L2).  Unused Unit reported a unit used only for an enumeration value spelled like a directive word (`ReadOnly`, `Stored`, `Virtual`...), because the lexer makes those directive tokens (L3).  Building the exports database could not be cancelled: its button now reads Cancel during the build, and a cancelled build leaves no database (L4).  The Decirculariser's removal left a comment that closed the entry's line (`A, // about A`) to describe the next entry; it now refuses such an entry, as the Uses Clause Manager does, and also sees a comment after the clause's semicolon (L5).  The TODO category filter listed six fixed tags, so a custom pattern was visible only under (All); it now lists the configured patterns.  A tag on a later line of a block comment was reported, and opened, at the comment's first line; it is now reported at its own line and column (L6).  The Uses Clause Manager's CSV export did not escape double quotes, nor did the Unreachable export in the unit, reason and file fields; the Unreachable export also ignored the active filter and now writes the rows shown, in the order shown (L8).  Move to Recommended Section on the selected units now asks first, as Apply does (L9).  Help.md said the Unused Unit Detector is off by default (it is on), and a Decirculariser comment said the exports scanner records class members (it does not) (L10).  Not changed: an unqualified `Abort` that is an inherited method of the class (L7, plausible only) is still reported, because the scanner cannot see another unit's class; the report can be ignored.  Four tests added (590 in all), each mutation-proved.  An independent review of the change found 6 issues: fixed 4.  (1) The plug-in, with its exports database, was freed as soon as the form deferred its close, while the build or analysis still ran on the database; the form now takes the database (`DetachExportsDB`) and the work holds its own reference.  (2) The Uses Clause Manager released the form only when the work ended normally; it now releases it in `finally`.  (5) Counting every directive word as a reference let `public`, `stdcall`, `override` and the like, written in nearly every unit, make a unit declaring an enumeration value of that name look used; those words now count only as enumeration values.  (6) A trailing comment behind another comment (`A, { x } // about A`) was not refused.  Noted, not changed: (3) a deferred release still needs the plug-in loaded while the work unwinds, which an unload cannot wait for (now stated at each `CloseInstance`, as in Unused Unit); (4) a confirmation dialog runs with no busy flag set, but `CloseInstance` runs only when the expert unloads, which the IDE does not do while one of its modal dialogs is open.
- (2026-12-11) **Unused Unit judged an open unit against its form as last saved; clipboard and navigation code was copied per tool** (3.26.33) — `Code/DDevExtensions/Source/Decirculariser/IdeUnitSource.pas`, `Decirculariser/Decirculariser.pas`, `UnusedUnitDetector/UnusedUnitDetector.pas`, `UnusedUnitDetector/FrmUnusedUnitDetector.pas`, `UsesClauseManager/FrmUsesClauseManager.pas`, `EmptyEventHandlerDetector/FrmEmptyEventHandlerDetector.pas`, `UnreachableCodeDetector/FrmUnreachableCodeDetector.pas`, `DeadCodeDetector/FrmDeadCodeDetector.pas`, `CompileProgress/FrmBuildStatistics.pas`, `StartParameterManager/StartParameterCtrl.pas`.  From the 2026-12-10 review (uses M8).  Unused Unit read a unit from its editor buffer but its form from the .dfm on disk, so a component added in the designer and not yet saved did not count as a use of its unit, which could then be listed as unused; it now reads the form as the Decirculariser does, from the open designer when one is loaded (`ReadUnitFormText`, shared by both).  Seven copy commands wrote to the clipboard directly, so a clipboard held by another program raised `EClipboardException` into the IDE; all now go through `CopyTextToClipboard`, which reports it.  Four hand-written open-at-line routines (Unused Unit, Uses Clause Manager, Empty Event Handler, Unreachable Code) took the module's first source editor without checking its file name, and two gave no message for a missing or unopenable file; they now call the shared `OpenFileAtLine`.  An independent review of the change then made `OpenFileAtLine` open a unit that is open in the IDE without requiring its file (a new unit never saved), compare file names as full paths, and centre the target line again; `ReadUnitFormText` reads only the form, never the unit's .pas from disk; and Unused Unit skips a unit whose form file cannot be read (`EInOutError`) instead of ending the scan.  Not changed, from the same finding: the two unit readers (`ReadModuleSource`, `ReadUnitSource`) were said to decode differently, but both read a file without a BOM as UTF-8 when the whole file is valid UTF-8 and as ANSI otherwise, so they agree; the three interface-export scanners and the per-form CSV export and sorting copies are left as they are (no fault found in them; merging is a larger change for no measured gain).
- (2026-12-11) **Uses Clause Manager moved units where the build broke or the program silently changed** (3.26.32) — `Code/DDevExtensions/Source/UsesClauseManager/UsesClauseManagerCore.pas`, `UsesClauseManager.pas`, `FrmUsesClauseManager.pas`, `DDevExtUnitTests/TestUsesClauseManagerCoreDUnitX.pas`, `DDevExtUnitTests/TestUnusedUnitCoreDUnitX.pas`, `Help.md`.  From the 2026-12-10 review (uses H3, M1, M2).  An attribute (`[TestFixture]`) was never matched to its class (`TestFixtureAttribute`), so a DUnitX test unit's framework unit was moved to the implementation: the compiler only warns (W1074), drops the attributes, and the suite registers no tests and runs green.  An implementation-clause unit was moved up on any interface identifier, including names the interface declares itself (`procedure Log` against a unit exporting `Log`) and names an interface-clause unit already provides, which could make a circular unit reference or silently rebind a type; and any `X.Y` recorded `X` as a unit qualifier (`Self.Count`, `TAlign.alClient`), hiding a real unqualified use.  The exports database was built once and reused for any project, from disk, and a failed build left a partial database that passed the check.  Now an attribute counts as its class; a unit moves up only on the interface's references (`InterfaceReferences`, never a declared name) to identifiers no interface-clause unit exports; only a used unit is a qualifier (`InterfaceQualifiers`, `ImplementationQualifiers`); the database records the project it was built for (`BuiltFor`, cleared by `Clear`, set only after a finished build), reads open units from their editor buffers (`OnReadSource`), and Analyse and Apply refuse when it belongs to another project.  An independent review of the fix then found attributed declarations (`[TestFixture] TFoo = class`), enumeration members and names split by an `{$IFDEF}` taken as references, a method resolution clause's interface (`procedure IFoo.Bar = MyBar`) taken as a declaration, any plain name (`Count`) crediting an attribute class (`CountAttribute`), a member chain ending in a unit's name (`Form.Controls.Count`) taken as that unit, the project file read after the build had pumped messages, a skipped unit not logged, and Analyse checking only the active project when the unit belongs to another in a project group; all fixed (`InterfaceAttributes`, `ImplementationAttributes`).  Help's decision table said a unit with no identifiers found moves to the implementation; it stays and asks for review.  11 tests added (586); one long test line wrapped for the 160-character limit.
- (2026-12-11) **Decirculariser offered to remove uses entries it could not judge** (3.26.31) — `Code/DDevExtensions/Source/Decirculariser/DecirculariserCore.pas`, `Decirculariser.pas`, `FrmDecirculariser.pas`, `Code/DDevExtensions/Source/UnusedUnitDetector/UnusedUnitCore.pas`, `DDevExtUnitTests/TestDecirculariserCoreDUnitX.pas`, `DDevExtUnitTests/TestUnusedUnitCoreDUnitX.pas`, `Help.md`.  From the 2026-12-10 review (uses H1, H2, M3, M4, M5).  An entry was marked `auto` (removable by the tool) when no name of its target was seen, although: the target was a helper (called by member name), linked a resource, had an old-style `begin ... end.` block or an interface include, so removal broke the build or silently lost registrations and resources; the using unit's code was in an included file, or its form linked the target from the Object Inspector (`DataSource = DM.dsOrders`), which was never read; or a dotted RTL entry (`System.Types`) was resolved on its last name to a project unit `Types`, judged against the wrong exports and removed although used.  Now the Unused Unit Detector's must-keep rule is shared (`UnitMustBeKept`, `IncludesFileAfterInterface`), a unit's form is read with it (`ReadFormUnit`) and its words count, an unreadable form or an include after `interface` makes the unit's entries `by hand`, and a reference resolves on its exact name only (also in `RemoveUsesEntry`).  Removal now writes only the changed span of the uses clause (`UsesEditBetween`, never splitting a UTF-8 character) instead of rewriting the buffer, so breakpoints, bookmarks and folding survive.  The list says `by hand (start-up code)` only for start-up code, `by hand (see advice)` otherwise.  The unit text is always the editor buffer when the unit is open (`ReadFormUnit` gives only the form: with the unit open as code and its designer not loaded, its `.pas` half was the disk copy, so an unsaved line naming the target was missed while the removal edited the buffer).  Form words are collected by one shared routine, `CollectFormWords`, which also keeps letters beyond ASCII: the Unused Unit Detector split `DMÜbersicht` into pieces that named nothing, so a unit used only by its form could be reported unused.  15 tests added (575).
- (2026-12-11) **External Mod Monitor did not load an outside write made just after an IDE save** (3.26.30) — `Code/DDevExtensions/Source/ExternalModMonitor/ExternalModMonitor.pas`.  Found by the 3.26.28 live test:  a file written 70 ms after the IDE saved it was not loaded until a later write.  3.26.27 had stopped the monitor taking such a write for the save, but the reload used `Module.Refresh( False )`, which lets the IDE judge "changed" by its own record of the file's time, and that record had already moved past the outside write.  The reload of such a write ( one the save stamp saw move after an IDE save ) is now forced ( `Refresh( True )`, `FForcedReloads` ); every other change stays unforced, so a notification for a file that did not change ( a touch, an antivirus or backup tool ) reloads nothing and keeps the undo history.  Both run only for a module with no unsaved changes, checked first.  Not covered by a unit test:  the unit runs only inside the IDE; proved by the live test repeated.
- (2026-12-11) **Parallel Build All left macros in a project's exe and DCU output folders unexpanded** (3.26.29) — `Code/DDevExtensions/Source/ParallelBuild/ParallelBuildCore.pas`, `Code/DDevExtensions/Source/ParallelBuild/ParallelBuildRunner.pas`, `Code/DDevExtensions/Source/ParallelBuild/ParallelBuild.pas`, `DDevExtUnitTests/TestParallelBuildCoreDUnitX.pas`, `Help.md`.  `ResolveDprojProperty` replaced only `$(Platform)` and `$(Config)`, so a Release application with a `.eof` whose `DCC_ExeOutput` used `$(BDSCOMMONDIR)` or an environment variable reported "EurekaLog: FAILED, the built file was not found" after a good build, and two projects whose DCU folders used such a macro were not seen as sharing one.  Any other `$(NAME)` is now expanded from the build environment captured from `rsvars.bat` ( `ExpandEnvironmentMacros`; the environment is now captured before the plan is made ); in one pass, so a value is never expanded again, and a variable defined empty expands to nothing; a macro it does not define is left as written.  Proved by `TestProjectOutputFileExpandsEnvironmentMacros`, which fails with the expansion mutated away.  Measured first:  of 8,867 `.dproj` files on D: and E:, 34 use such a macro in an exe or DCU output folder and none is a EurekaLog application, so this guards a future case.  Full MSBuild evaluation ( imported option sets, other conditions ) was declined by Ian 2026-12-11 in favour of this.  Review 2026-12-10, build finding 10.
- (2026-12-11) **Empty Event Handler Detector listed handlers whose deletion changes the program** (3.26.28) — `Code/DDevExtensions/Source/EmptyEventHandlerDetector/EmptyEventHandlerCore.pas` ( new ), `Code/DDevExtensions/Source/EmptyEventHandlerDetector/EmptyEventHandlerDetector.pas`, `Code/DDevExtensions/D_D130/DDevExtensions.dpr`, `Code/DDevExtensions/D_D130/DDevExtensions.dproj`, `DDevExtUnitTests/TestEmptyEventHandlerCoreDUnitX.pas` ( new ), `DDevExtUnitTests/DDevExtUnitTestsDUnitX.dpr`, `DDevExtUnitTests/DDevExtUnitTestsDUnitX.dproj`, `Help.md`.  An empty `*Execute` handler was reported, and Help.md tells the user to delete what is reported; but an action with no `OnExecute` is disabled ( `DisableIfNoHandler` ), and with it every menu item and button using it.  A body holding only a comment or a directive ( `{$I ...}` ) was reported as empty too.  Neither is reported now.  The analysis moved to `EmptyEventHandlerCore` ( `TEmptyHandlerAnalyzer`; `TEmptyHandlerInfo` is aliased in the plug-in unit ) so the suite can link it; `TestEmptyEventHandlerCoreDUnitX` ( 4 tests ) pins both rules and that an empty `Click` handler is still reported.  Review 2026-12-10, uses M6.
- (2026-12-11) **Unused Unit Detector resolved search-path entries against the IDE's current folder** (3.26.28) — `Code/DDevExtensions/Source/UnusedUnitDetector/UnusedUnitDetector.pas`, `Help.md`.  A relative `UnitDir` entry ( `..\Shared` ) went through `ExpandFileName`, so it was resolved against whatever folder the IDE was in, and an entry with a `$(...)` macro was skipped.  A used unit could then be missed or, worse, a different unit of the same name read in its place, giving a false "unused".  Entries are now split and unquoted ( `SplitPaths` ), go through `ExpandDirMacros` and are resolved against the project folder ( `TUnitExportsDatabase.ResolveDirectory` ); an entry whose macro cannot be resolved is skipped, as before, rather than searched as a drive-rooted folder.  Not covered by a unit test:  the path is built from the IDE's project options.  Review 2026-12-10, uses M7.
- (2026-12-11) **Start Parameter Manager gave no sign that the 64-bit IDE ignores the chosen parameters** (3.26.28) — `Code/DDevExtensions/Source/StartParameterManager/StartParameterManagerReg.pas`, `Code/DDevExtensions/Source/StartParameterManager/StartParameterCtrl.pas`, `Help.md`.  On the 64-bit IDE `RedirectOrgCall` installs no hook, so Run never reads the selection, yet the toolbar list looked and behaved as on the 32-bit IDE.  When the run hook is not installed, the list's tooltip now says that this IDE does not apply the choice ( `TStartParameterControl.UnavailableNote` ); the hook pointers are cleared when the manager is destroyed, so a re-created manager cannot mistake a stale one for an installed hook.  Review 2026-12-10, High #12.
- (2026-12-11) **External Mod Monitor reloaded a project over its unsaved Project Options** (3.26.27) — `Code/DDevExtensions/Source/ExternalModMonitor/ExternalModMonitor.pas`, `Help.md`.  The only guard against overwriting unsaved work was each editor's `Modified`, and no editor reports unsaved Project Options, so a `.dproj` written outside the IDE ( a command-line build bumping the build number ) reloaded the project and lost them.  A project whose `ProjectOptions.ModifiedState` is set is now not refreshed, and an error reading it counts as modified.  A refresh skipped for unsaved changes is now logged ( `OutputDebugString`, visible in DebugView ) instead of passing in silence.  Review 2026-12-10, High #5 ( verified narrower:  Medium, needs the IDE to prove ).  Not covered by a unit test:  the unit runs only inside the IDE.
- (2026-12-11) **IDE Path Compactor judged a macro with this IDE's value when the other IDE gives it another** (3.26.27) — `Code/DDevExtensions/Source/PathCompactor/PathCompactorCore.pas`, `Code/DDevExtensions/Source/PathCompactor/FrmPathCompactor.pas`, `DDevExtUnitTests/TestPathCompactorDUnitX.pas`, `Help.md`.  The two IDEs share the library path but keep separate variable lists, and a 32-bit and a 64-bit process see different `ProgramFiles`.  An entry such as `$(INDY10)\Lib` ( `INDY10` differs between the two lists on this machine ) was expanded with this IDE's value, so it could count as a duplicate of a literal path that is another folder in the other IDE, and removing or rewriting it broke that IDE.  Only macros defined in the other list alone were treated as divergent; now so are those both lists define differently, those only this list defines, the WOW64 process variables, and any variable whose value uses one of these, and an entry using one is left exactly as it is.  Proved by `TestDefinedButDivergentMacroIsLeftAlone`, which fails with the check mutated away.  Review 2026-12-10, High #4 ( verified narrower:  Medium ).
- (2026-12-11) **External Mod Monitor dropped changes made during a compile, or just after the IDE saved the same file** (3.26.27) — `Code/DDevExtensions/Source/ExternalModMonitor/ExternalModMonitor.pas`, `Help.md`.  A change that arrived during a compile was ignored, and the changes already queued were cleared when it ended; a change within two seconds of an IDE save of the same file was taken for that save.  Nothing looked again, so a file written by git, a formatter or an agent while the IDE stayed in front kept its old text in the editor, and a later save there overwrote the new one.  Source-file changes are now held during a compile and refreshed when it ends ( project files, which the build may write, are still ignored then ); an IDE save is recognised by the file's write time as the save left it, trusted for ten seconds because a network share can report a cached time, so a later write by anything else counts however soon it comes.  Switching the monitor off now also drops the changes waiting to be refreshed.  Review 2026-12-10, paths M3 ( verified narrower:  compile holding applies to the 32-bit IDE only, where the compile notifier is registered ).  Not covered by a unit test:  the unit runs only inside the IDE.
- (2026-12-11) **External Mod Monitor needed an IDE restart to apply a changed extension list** (3.26.27) — `Code/DDevExtensions/Source/ExternalModMonitor/ExternalModMonitor.pas`, `Help.md`.  The options page saved the new list, but the parsed set was built only when the plug-in started, so removing `.dproj` did not stop project reloads, nor did adding `.rc` start them.  `MonitoredExtensions` now has a setter that rebuilds the set.  Help.md's default list also gains the `.dpr` the code always had.  Review 2026-12-10, paths M1.
- (2026-12-11) **IDE Path Compactor: cleanup could empty a package output folder setting** (3.26.27) — `Code/DDevExtensions/Source/PathCompactor/PathCompactorCore.pas`, `DDevExtUnitTests/TestPathCompactorDUnitX.pas`, `Help.md`.  Package DCP Output, Package DPL Output and HPP Output Directory each name one folder the compiler creates, so a folder not created yet is normal; with that type ticked and its value not opaque ( a literal path, or `$(Platform)` baked ), "Remove missing" marked it missing and wrote the value back empty, and "Remove undefined macros" did the same to a dead macro there.  Nothing is removed from those three types any more ( `TLibraryPathTypeHelper.IsOutputFolder` ), and a folder not created yet is no longer counted as missing.  Proved by `TestRemoveMissingKeepsMissingOutputFolder` ( three cases ), red before the fix and failing with the check mutated away.  Review 2026-12-10, paths M2.  **Declined, M4** ( new `$(VAR)`s not resolved by command-line MSBuild ):  refuted, `CodeGear.Common.Targets` imports the IDE-written `environment.proj`, which carries the IDE's own variables.
- (2026-12-10) **Dead Code Detector: `{$I *.inc}` is the unit's own include file** (3.26.26) — `Code/DDevExtensions/Source/DeadCodeDetector/DeadCodeCore.pas`.  The `*` was looked up literally, so the include was never found; a leading `*` now stands for the including file's name, as the compiler reads it, and a name with no extension is a `.pas` file ( `{$I *}` included; proved with `dcc64`: `{$I foo}` with only `foo` on disk is F1026 'foo.pas' ).  `sub\*.inc` stays unexpanded: the compiler does not find it either.
- (2026-12-10) **Code Quality Analyser: a local named like a field is checked again, and prose with "end" is not code** (3.26.26) — `Code/DDevExtensions/Source/CodeQualityAnalyzer/CodeQualityCore.pas`.  The owner-held rule skipped every `F`-name, so a local `FS := TFileStream.Create` with no try/finally went unreported; an `F`-name declared in the open routine's var section or as an inline var in its body is now tracked like any local.  Only those declare locals: a `class var`, a class's `private var` and a unit-level `var` ( also after an `external` or `forward` heading ) are fields and globals, so a singleton's `FInstance := TFoo.Create` is not reported.  The word `end` scored whenever a `;` appeared anywhere in the comment ( "the end case; see X" ); it now counts only as code has it: `end;`, `end else`, and `end.` only where the comment ends ( "Reads to the end.  Then call Foo;" is prose ).
- (2026-12-10) **Code Style Checker: else-if chains, stray $IFDEF blocks, routine names and file order** (3.26.26) — `Code/DDevExtensions/Source/CodeStyleChecker/CodeStyleCore.pas`.  `else` kept its `if` open, so each `else if` of a chain added a nesting level ( RTL: DeepNesting 1,230 to 640 ).  A `begin` in both branches of an `$IFDEF` left a block open for the rest of the unit, so LongMethod never fired again ( RTL: 71 to 150 ); open code is now forgotten at each named routine heading and at `implementation`, `initialization` and `finalization`.  Each open body keeps its own routine name ( an outer routine whose nested routine closed first was reported with no name ); a program's main block is reported as "main block" and a unit's headless second `$IFDEF` body as "unnamed body".  A method declared in a type body, a procedural type, and an `external` or `forward` heading name no body, so the main block is no longer reported under one of their names.  The naming and statement passes now come back merged into file order ( line, then column ), by a stable insertion sort; an index sort with `TArray.Sort` measured no faster over the RTL ( 3,912 / 3,924 ms against 3,822 / 3,825 ms ) and was not kept.
- (2026-12-10) **Code Style Checker: LongParamList never reset its count, and missed every method** (3.26.26) — `Code/DDevExtensions/Source/CodeStyleChecker/CodeStyleCore.pas`.  The count ran on across the unit ( figures like "491 parameters" ): the list's closing bracket had already lowered the depth when the check ran, so the end-of-list branch never fired, and a class method's `(` was taken by another look-ahead, so its list was never seen as started.  It counted colons, so `A, B: Integer` was one.  Now a pass of its own counts the parameter NAMES of each routine heading ( not `out`, `var`, `const` or an attribute ), skips a method body ( qualified name ), a procedural type and an implementation heading that repeats an interface one, and so reports each long declaration once, stand-alone routines included, as Help.md always described it.  Red first on its own assertion; the `out`, repeat and method-body guards mutation-proved.  The second review found the heading reader still took an anonymous method's first call as a heading ( `procedure begin Log( A, ..., G )` reported "7 parameters" ), stopped at a generic constraint's colon ( `Foo<T: class>` never counted ) and skipped `class operator`; it now stops at a reserved word, reads past `< >` and includes operators ( red first: `TestParameterListsOfHeadingsOnly` ).
- (2026-12-10) **Code Quality Analyser and Code Style Checker: the parser Mediums of the 2026-12-10 review** (3.26.26) — `Code/DDevExtensions/Source/CodeQualityAnalyzer/CodeQualityCore.pas` ( new ), `Code/DDevExtensions/Source/CodeQualityAnalyzer/CodeQualityAnalyzer.pas`, `Code/DDevExtensions/Source/CodeQualityAnalyzer/FrmCodeQualityAnalyzer.pas`, `Code/DDevExtensions/Source/CodeStyleChecker/CodeStyleCore.pas` ( new ), `Code/DDevExtensions/Source/CodeStyleChecker/CodeStyleChecker.pas`, every `DDevExtensions.dpr` / `.dproj`, `DDevExtUnitTests/TestCodeQualityCoreDUnitX.pas`, `DDevExtUnitTests/TestCodeStyleCoreDUnitX.pas`, `Help.md`.  The analysis of both tools moved, unchanged first, into RTL-only cores so the suite can test it; then, each red first:  Proved live on 2026-12-10 in the 64-bit IDE on a test project: the Code Quality Analyser reported a local `FS: TFileStream` created without try/finally ( line 38 ), the Code Style Checker and the Dead Code Detector scanned the unit, and the Dead Code Detector resolved `{$I *.inc}` ( no skipped include, the included constant not reported unused ); no crash event.
  - **Missing try/finally** blamed a `raise EFoo.Create` on the last variable assigned anywhere before it, and reported every field ( `FList := TList.Create` in a constructor, `Self.FList := ...` ) and every factory's `Result := TFoo.Create`.  The assignment now ends with its statement, and fields, qualified targets and `Result` are not tracked.  On Embarcadero's RTL source: 2,194 findings before, 214 after.
  - **Commented-out code** matched `begin` inside "beginning" and `function` / `procedure` in prose, each scoring the default threshold alone, and judged every DocInsight `///` line.  Keywords now match whole words and score only with `;` or `:=` in the comment, and `///` lines are skipped ( RTL: 2,196 before, 1,195 after ).
  - **DeepNesting / NestedWith** rose on every `if` / `for` / `while` / `with` and fell only on `end`, so five one-line `if`s anywhere made every later `if` "deep" and `with A do Foo;` made the next `with` "nested".  **LongMethod** never fired in a unit that declares a class or record: every `end` lowered its begin/end count.  All three now run on a stack of the open blocks and statements, a statement closed by its `;`, `end`, `else`, `until`, `except` or `finally` ( RTL: DeepNesting 12,661 before, 1,230 after; LongMethod 2 before, 71 after ).
  - **Field and variable prefixes**: a `property` in a protected section was reported as a field without F; a field or variable typed `string` was never checked ( the lexer reads `string` as a keyword, which also left the default `String=s` rule dead ); a lowercase prefix matched either case ( `Item: Integer` passed `i` ); names the lexer reads as directive words ( `Name`, `Index`, `Default`, ... ) were never checked; the field after a parameterless method declaration was skipped; an enumeration ended the type checks for the declarations after it; and an exception class `EFoo = class( Exception )` was told to start with T.  All fixed.  **Declined:** making a type pattern match exactly: prefix matching is the documented design ( Help.md "Rule Order and Conflict Detection", with the "also matches" note ), and users' rule lists rely on it.
  - **Unit scope names**: in `System.SysUtils` the part after the dot was looked up again, so every correctly scoped unit was reported ( RTL: 905 before, 1 after ).  The whole dotted name is now looked up, so `Generics.Collections` is reported too; the table's `Web.HTTPApp`, `REST.Client` and `REST.Types` entries, which could never match, became `HTTPApp`.
- (2026-12-10) **Dead Code Detector: an include file is found through the search path** (3.26.26) — `Code/DDevExtensions/Source/DeadCodeDetector/DeadCodeCore.pas`, `Code/DDevExtensions/Source/DeadCodeDetector/DeadCodeDetector.pas`, `DDevExtUnitTests/TestDeadCodeCoreDUnitX.pas`.  `{$I jedi.inc}` was looked for only beside its unit, and every miss counted as an unreadable file, which cut the whole report down to private and unit-local symbols while the summary blamed "files could not be read".  `ResolveIncludeFile` now looks beside the unit, then in the project's folder, its search path and the IDE library path for its platform; only an include found nowhere still counts.
- (2026-12-10) **The Ctrl+close kill no longer replaces every form's `Close` in the 32-bit IDE** (3.26.25) — `Code/DDevExtensions/Source/DSUFeatures/DSUFeatures.pas`, `Help.md`.  `HookedTCustomFormClose` was installed with `CodeRedirect`, which never chains back, so it carried a copy of D13's `TCustomForm.Close` body for every form in the IDE; a VCL fix to `Close` in a 13.x update would have been silently overridden.  It is now installed with `RedirectOrgCall` ( the Win32 chain-back seven other hooks use; every opcode of D13's Win32 `Close` prologue, `push ebx; push esi; push ecx; mov ebx,eax`, is in its decoder ), calls the IDE's own `Close`, and keeps only the main-form cases: Ctrl held and the close went ahead ( `Application.Terminated` after `ProcessMessages` takes the `WM_QUIT` that `Terminate` posts ) kills the process, and an exception from `OnCloseQuery` / `OnClose` offers to.  A prologue the decoder cannot move is logged and leaves `Close` unhooked instead of failing the plug-in's start.  **Why:** review 2026-12-10, Medium 5.  Help.md now documents the Ctrl kill ( it skips saving the desktop and options ), new section "Force Close the IDE".  Proved live on 2026-12-10 in the 32-bit IDE: a modal dialog closed by WM_CLOSE ( the X button's path ) and the main window closed by WM_CLOSE both went through the chained `Close`, and the IDE shut down normally with no crash event.
- (2026-12-10) **`DisabledFeatures=DSUFeatures` did not stop the package-cache patch, and a missing symbol was ignored** (3.26.25) — `Code/DDevExtensions/Source/DSUFeatures/DSUFeatures.pas`, `Code/DDevExtensions/Source/FeatureSwitches.pas`, `Code/DDevExtensions/Source/RegisterPlugins.pas`, `DDevExtUnitTests/TestFeatureSwitchesDUnitX.pas`, `Help.md`.  `PreInit` runs in the unit's `initialization`, before `RegisterIDEPlugins` reads the switch, and wrote `RET` over four `delphicoreide` routines whenever `DDevExDisablePackageCache` was set, so the switch meant for isolating faults did not isolate it.  It stays early ( the cache is read at start-up ) but now asks the same switch through the new `FeatureSwitches.IsFeatureSwitchedOff` ( and `CDisabledFeaturesVariable`, now used by `RegisterPlugins` too ).  It resolves all four routines before patching any, so a RAD Studio update that renames one leaves the cache wholly on, and names the missing symbol ( or a failed write ) in the debug output; before, `InjectCode` returned False on a nil address and nobody looked.  **Why:** review 2026-12-10, Medium 6.
- (2026-12-10) **DFM Link Guard kept its Messages tab for the whole session** (3.26.25) — `Code/DDevExtensions/Source/DfmLinkGuard/DfmLinkGuard.pas`, `Help.md`.  `FGroup` was fetched once; after the user closed the "DFM Link Guard" tab ( or the IDE removed the group ) the next warning went to a dead group, at best a swallowed exception with the warning lost.  The group is now looked up by name on every message and created when missing, and the field is gone.  Help.md's Limits now say plainly that a linked module reached only through the search path or a library is not checked ( there is no search-path scan ).  **Why:** review 2026-12-10, Medium 3 and 4.
- (2026-12-10) **Set Versioninfo stored a project's icon relative to the wrong folder** (3.26.24) — `Shared/IDE/ProjectResource.pas`, `Shared/IDE/VersionInfoKeys.pas`, `DDevExtUnitTests/TestVersionInfoKeysDUnitX.pas`.  `SaveToProjectResource` passed the project folder to `ExtractRelativePath` without a trailing delimiter, and that routine takes the folder of its first argument, so the path came back relative to the project folder's parent: `C:\proj\icon.ico` for `C:\proj\a.dproj` was stored as `proj\icon.ico`, which the IDE and `LoadFromProjectResource` resolve to `C:\proj\proj\icon.ico`.  The computation is now `ProjectRelativePath` ( ToolsAPI-free, beside the `VerInfo_Keys` helpers ), tested red first ( two tests, `proj\icon.ico` reproduced ), with a third pinning another drive, a UNC share and a case difference.  A wrong value an older build already wrote is not repaired: it is corrected the next time the icon is set in Set Versioninfo.
- (2026-12-10) **CompileInterceptor ( 1.5.2 ): a failed `AlterFile` could make the compiler read the unit from its end** (3.26.24) — `CompileInterceptor/Source/CompilerHooks.pas`, `CompileInterceptor/Source/CompileInterceptorW.dproj`.  When an interceptor plug-in or the dispatch raised after `TCachedOrgStream` had read the whole file, `OpenCompilerFile`'s fallback wrapped the same handle in a `TOrgStream` without rewinding it, so the unit compiled empty or truncated.  The handle is now sought back to 0 through the compiler's own `Seek` callback first.  Not testable outside the IDE.
- (2026-12-10) **CompileInterceptor ( 1.5.2 ): no message box inside `DllMain`, and no patch of a table that is plainly not the compiler's** (3.26.24) — `CompileInterceptor/Source/IdeDllNames.pas`, `CompileInterceptor/Source/CompilerHooks.pas`.  `IdeDllNames`' initialization, which runs under the loader lock, showed "No compatible Delphi version loaded" there; it now records the reason in `IdeVersionError`, and `InitCompileInterceptor` shows it when the expert first asks for the services and patches nothing.  Before patching, every one of the twelve compiler callback slots it replaces must now point into committed executable memory ( `OrgSlotsAreCode` ); otherwise the table is left alone, its original slots are forgotten ( zeroed, as when no table is found, so a plug-in's `GetFileContent` cannot call through a data address; `ReadFileContent` now answers nil without a table ), and a warning says compile interception is off.  The `TPascalComInOut` layout is still assumed, not read: a future IDE version is already refused by `LastSupportedIDEVersion` ( 370 ), and this check catches only an update that shifted the table's fields onto data.  Proved live on 2026-12-10 in the 32-bit IDE: CompileInterceptor 1.5.2 loaded with no warning ( the twelve slots passed the check ), a project compiled through the patched table, and the IDE closed cleanly.
- (2026-12-10) **The 32-bit and 64-bit IDE reverted each other's settings** (3.26.23) — `Code/DDevExtensions/Source/PluginConfigCore.pas`, `Code/DDevExtensions/Source/PluginConfig.pas`, `Code/DDevExtensions/Source/FileSelector/FrmFileSelector.pas`, `Code/DDevExtensions/Source/ProjectSettings/FrmProjectSettingsSetVersioninfo.pas`, `DDevExtUnitTests/TestPluginConfigCoreDUnitX.pas`.  Both share `DDevExtensions37.xml`, and each save wrote that IDE's whole in-memory document, so with both open a change made in one ( a Key Bindings option, say ) was undone by the next save in the other ( a Form Designer option ).  `TConfiguration.Modified` now names the feature node it changed, and `Save` re-reads the file under a named mutex and writes the changed nodes from this IDE and every other node from disk ( `MergeSettingsXml`, a text-level merge per child of the root, so each node keeps its bytes ).  A node counts as changed only when its text differs from the document this IDE last loaded or saved ( `ChangedSettingsNodes` ): an options page's OK marks every page it showed, and without that check the OK would replace the other IDE's newer copy of a page left untouched.  Whitespace between tags is ignored in that comparison: the XML backend writes a node an options page rebuilt with spaces where the loaded file had tabs ( found in the live test, where merely viewing a page reverted the other IDE's change to it ).  A disk file that cannot be read or split, or is not valid UTF-8 ( an `EEncodingError`, which is no `EStreamError` and would otherwise have stopped every save ), or a merge the loader rejects, writes ours whole as before; the atomic replace and the blocked-save rule are unchanged.  The mutex name is a SHA-2 hash of the path, so it holds no backslash and stays short however long the AppData path is.  Limits: the merge is per feature node, so two IDEs changing different options of the same feature still keep only the last; and an IDE running an older build saves its whole document unmerged.  Thirteen tests ( 519 in the suite ): eight red before their code existed, the rest proved by mutation ( unreadable-disk guard, backend round trip, whole-name and case-blind matching ).  Proved live on 2026-12-10: with the 32-bit and 64-bit IDE open together, each changed a different feature through its options dialog and both changes were in the file; a node changed on disk while an IDE ran survived that IDE's OK, whether its page had been viewed or not.
- (2026-12-10) **DDevExtensions Options > Component Selector could raise an access violation** (3.26.23) — `Code/DDevExtensions/Source/ComponentSelector/ComponentSelector.pas`, `Code/DDevExtensions/Source/ComponentSelector/FrmeOptionPageComponentSelector.pas`.  The page was registered even when the IDE main form has no `ControlBar1`, where the toolbar and edit it reads are never created; it is now registered only with the toolbar.  The toolbar is owned by the IDE main form and frees the edit parented to it, so the selector now takes a free notification and forgets both: a main form torn down before the feature unloads no longer has `Destroy` save the toolbar settings through freed objects, and the page does nothing once they are gone.
- (2026-12-10) **Replace "Use Unit..." looked on in the 64-bit IDE but did nothing** (3.26.23) — `Code/DDevExtensions/Source/UnitSelector/FrmeOptionPageUnitSelector.pas`.  `CodeRedirect` is a deliberate no-op on Win64, so the IDE's own dialog always opened.  The 64-bit IDE now shows the shared setting disabled and labelled "32-bit IDE only", and the comment that blamed an unresolved symbol says why.
- (2026-12-10) **In the 64-bit IDE the File Selector ( and Use Unit, which opens it ) failed to open, Set Versioninfo failed on selecting a project with an icon, and Ctrl+Alt+PgUp ( Find Declaration ) read garbage** (3.26.22) — `Shared/IDE/ToolsAPIHelpers.pas`, `Shared/IDE/ProjectResource.pas`, `Code/DDevExtensions/Source/Keybindings/FrmeOptionPageKeybindings.pas`.  Each called an IDE symbol the 64-bit `coreide370.bpl` does not export, through a `delayed` import that fails when it is first used: `PlatformManager` in `GetPlatformEnvOptionPaths`, `ExpandRootMacro` in `TIconResource.LoadFromProjectResource`, and `EditorActionLists` in `TKeybindings.FindDeclaration`, which read the delay-load stub's code as a data module.  On Win64 the paths now come from `IOTAEnvironmentOptions`, the icon path is expanded by `ExpandDirMacros`, and the Find Declaration action is looked up by name in `Screen.DataModules`.  Found by `Check-IdeImports.py` and a trace of all 17 missing Win64 imports ( the other 14 are reached only through hooks that are no-ops on Win64 ).  Proved live in the 64-bit IDE ( 2026-12-10 ): the File Selector opened with 124 library and browsing folders, Set Versioninfo opened on a project with an icon, and Ctrl+Alt+PgUp on `TStringList` opened `System.Classes.pas`; the 32-bit IDE still opens both dialogs and starts and closes cleanly.
- (2026-12-10) **Saving a project under a new name took its start parameters away from the original** (3.26.22) — `Code/DDevExtensions/Source/StartParameterManager/StartParameterCtrl.pas`.  `TProjectParameters.ModuleRenamed` moved the `.params` and `.params.local` files to the new name, so after Save As the original project had none, and the list still named the old file, so a later reload watched a file that was gone; `MoveFile` also failed without a word when the target existed.  It now copies both files ( never over an existing file ), reloads the list from the new `.params` and rebuilds the combo, whose items pointed at the objects the reload frees.  Proved live in the 64-bit IDE ( 2026-12-10 ): Save Project As kept the original's `.params` and `.params.local`, copied both to the new name, and the next pick on the toolbar was saved to the new project's `.params.local` only.
- (2026-12-10) **Set Version Info wrote the active configuration's whole version over every other configuration** (3.26.22) — `Shared/IDE/ProjectResource.pas`, `Code/DDevExtensions/Source/ProjectSettings/FrmProjectSettingsSetVersioninfo.pas`.  Every Apply button ( even Company name ) wrote all four version numbers and all ten keys, read from the active configuration, into every configuration that includes version information, so a Release configuration lost its own description or build number.  `SetProjectVersion` now takes the parts to write ( `TProjectVersionFields` ): each Apply writes only its own field, Apply File Version only Major, Minor and Release, Apply Build only the build number, and the `FileVersion` key is rebuilt from each configuration's own numbers.  An Apply no longer skips a project whose ACTIVE configuration already holds the value ( another configuration may not; `SetProjectVersion` writes only the configurations that differ ), and Increment ( new `IncrementProjectVersion`, also behind `IncrementBuildVersion` ) adds to each configuration's own numbers, worked out for every configuration before any is written, so one that inherits a number is not incremented twice, and leaves the project unchanged when any configuration would pass 65535; both were found by the 3.26.22 review.  Proved live in the 64-bit IDE ( 2026-12-10, a project whose Debug and Release had their own description and build ): Apply Company name reached both and each kept its own description; Increment Build took Release 7 to 8 and Debug 3 to 4, each FileVersion key in step; applying the active configuration's own description still reached Release.
- (2026-12-10) **Parallel Build All could build two projects at once that write the same DCU** (3.26.22) — `Code/DDevExtensions/Source/ParallelBuild/ParallelBuildCore.pas`, `Help.md`.  A project with no DCU output folder was locked on its own folder, but the compiler then writes each DCU beside its unit's source, so two such projects in different folders that compile one shared unit ran together and wrote the same `.dcu` ( F2039 or a torn DCU ).  `DcuLockKey` now gives every such project one shared key, `DCU_BESIDE_SOURCES_KEY`, so they build one at a time.  Proved by `TestDcuLockKeyBesideSourcesIsShared`, red first ( it replaces `TestDcuLockKeyDefaultsToProjectFolder`, which asserted the old key ).
- (2026-12-10) **Parallel Build All ignored a group's dependency on a project on another drive** (3.26.22) — `Code/DDevExtensions/Source/ParallelBuild/ParallelBuildCore.pas`, `Help.md`.  `BuildPlan` joined every member and dependency path to the group folder, so an absolute one ( `D:\Lib\X.dproj` in a group on `E:` ) became `E:\Grp\D:\Lib\X.dproj`, matched nothing, and the declared dependency was dropped without a word: the dependent project could build first, against a stale output.  Both are now resolved with `ResolveProjectFolder`, which takes a rooted path as it stands.  Proved by `TestPlanHonoursAbsoluteGroupPaths`, red first.
- (2026-12-10) **A start parameter kept the value it was first resolved to: yesterday's `$(Day)`, an old password file, a changed value** (3.26.22) — `Code/DDevExtensions/Source/StartParameterManager/StartParameterClasses.pas`.  `TStartParam.GetResolvedValue` cached its first result and nothing ever reset it, so an IDE left open overnight passed yesterday's date, and a macro's changed file was not read again until the `.params` file itself changed.  It now resolves on every read ( the hint, Copy and Run; file macros are small text files ).  Proved by `TestResolvedValueFollowsMacroFile` and `TestResolvedValueFollowsNewValue`, red first.
- (2026-12-10) **A file macro saved by the plug-in was written as `FormFile`, which nothing reads** (3.26.22) — `Code/DDevExtensions/Source/StartParameterManager/StartParameterClasses.pas`.  `TStartParamMacro.SaveToXml` wrote and cleared a misspelt `FormFile` attribute while `LoadFromXml` reads `FromFile`: every save added a junk `FormFile` to file macros in the team-shared `.params`, a changed file name was lost at the next load, a macro turned into a value reloaded as the file macro, and a file macro created through the API loaded back as a broken value macro.  It now writes `FromFile`.  Backward compatible: a file an older build wrote still reads ( `FormFile` is read, and dropped at the next save; when a node has both, `FormFile` wins, because only an older build leaves both and it wrote the newer name there; a `FormFile` beside text is ignored, because an older build saved a file macro with no text and left the stale attribute on a macro it turned into a value ); an older build reading a file written now sees the `FromFile` it always expected.  Proved by six tests in the new `TestStartParameterClassesDUnitX.pas`, red first.
- (2026-12-10) **The IDE Path Sorter opened its working panel sorted, so an Apply made to delete one path re-sorted the whole path** (3.26.22) — `Code/DDevExtensions/Source/LibraryPathSorter/FrmLibraryPathSorter.pas`, `Help.md`.  `LoadWorkingPaths` started every path type except namespace prefixes in alphabetical order, and the Apply dialog did not say the order had changed, though the order decides which unit or DCU is found first.  The working panel now starts in the stored order for every path type; A-Z sorts it on request.  Proved live in the 64-bit IDE ( 2026-12-10 ): the working panel opened identical to the stored Library path, unsorted.  Deleting the last Win32 library path and applying left the other 80 in their stored order in the registry ( the path was then restored from a registry export ).
- (2026-12-10) **After the IDE Path Sorter applied a change, saving Tools > Options before the restart undid it, without a warning** (3.26.22) — `Code/DDevExtensions/Source/LibraryPathSorter/FrmLibraryPathSorter.pas`, `Help.md`.  The paths are written to the registry while the IDE keeps its own copy in memory, and the closing message said only "restart Delphi".  It now also says not to press Save in Tools > Options before the restart.  A warning only: writing through `IOTAEnvironmentOptions` as well was not tried, because only a live IDE can show what it does to each platform's paths.
- (2026-12-10) **Opening a project at IDE start-up could fail with an access violation in `rtl370.bpl`, and abort the project load** (3.26.21) — `Code/DDevExtensions/Source/StartParameterManager/StartParameterCtrl.pas`, `Code/DDevExtensions/version.bat`, `Code/DDevExtensions/version.h`, `Code/DDevExtensions/Source/version.inc`, `Code/DDevExtensions/Version.res`, `Code/DDevExtensions/D_D1xx/DDevExtensions.dproj`, `Code/DDevExtensions/Installer/DDevExtensionsReg.dproj`.  The start-parameter control is created without an owner, and the IDE inserts it into its main form only later; `UpdateStartParameters` and `DrawItem` called `Owner.FindComponent( 'cbPlatforms' )` regardless, so a project opened from the command line or the desktop at start-up read through a nil `Owner` ( "Read of address 0000000000000020" in the 64-bit IDE, 0x10 in the 32-bit one ).  Both now skip the lookup while there is no owner.  Proved with a diagnostic build that logged `Owner = nil` at that call, then by the same start-up with the fix.  Upstream code, found while live-testing 3.26.20.
- (2026-12-10) **Picking a start parameter that had been renamed or removed in the `.params` file since the list was built selected `<Default Start Parameters>` and deleted the `.params.local`** (3.26.21) — `Code/DDevExtensions/Source/StartParameterManager/StartParameterCtrl.pas`.  `Change` took the name from the list, then reloaded the file; when the name was gone, saving it cleared the selection, and a `.params.local` holding nothing else was deleted.  A keyboard pick on the closed list does this, since only opening the list rebuilds it.  The previous selection is now kept and the list refreshed.  Reproduced live in both IDEs and traced with a diagnostic build before the fix; it needs the IDE to show, so no unit test.
- (2026-12-10) **The Component Selector lost its hotkey at every IDE start when Simple search was on or Sort by palette off** (3.26.20) — `Code/DDevExtensions/Source/ComponentSelector/ComponentSelector.pas`, `Code/DDevExtensions/version.bat`, `Code/DDevExtensions/version.h`, `Code/DDevExtensions/Source/version.inc`, `Code/DDevExtensions/Version.res`, `Code/DDevExtensions/D_D1xx/DDevExtensions.dproj`, `Code/DDevExtensions/Installer/DDevExtensionsReg.dproj`.  `TComponentSelector.Create` connected `OnOptionsChanged` before `LoadToolbarConfig`, so setting a check box from the registry fired its `OnClick` and `SaveToolbarConfig` wrote the defaults ( hotkey 0, Sort by palette on ) over the values still to be read.  The handler is now connected after the load.  Found by the 2026-12-10 clean-sheet review and confirmed against `TCustomCheckBox.SetState`; it needs the IDE to show, so no unit test: proved live in the 64-bit IDE with Simple search on, Sort by palette off and a hotkey set, all three kept through start-up and close.
- (2026-12-10) **Opening the start-parameter list or its menu after the `.params` file changed on disk left the list pointing at freed parameters** (3.26.20) — `Code/DDevExtensions/Source/StartParameterManager/StartParameterCtrl.pas`.  `DropDown` and `DoPopup` called a bare `Reload`, which frees every `TStartParam` when the file changed, but kept `Items.Objects[]`; picking an item, the hint and Ctrl+C then read freed objects ( an access violation in the IDE after a git pull ).  Both now call `UpdateStartParameters`, which reloads and rebuilds the list, as `Change` already did.  It needs the IDE to show, so no unit test: proved live in the 64-bit IDE, where after each change to the `.params` file the drop-down and the menu showed the new parameter names, picking one saved it, and nothing faulted.
- (2026-12-10) **The File Selector hung the IDE on a buffer that parsed as a package with no `requires` or no `contains` clause** (3.26.20) — `Shared/PascalParser/DelphiDesignerParser.pas`, `DDevExtUnitTests/TestDelphiDesignerParserDUnitX.pas`.  `TDesignerParser.ParseHead` searched for those clauses with `while Look.Kind <> ... do Next`, but at end of input `Next` returns False and `Look` stays on the last token, so the loop never ended.  It now stops when `Next` does, and the search for `requires` also stops at `contains` ( `requires` is optional, and the review of this fix found that searching past `contains` lost the contained units ).  Tests red first ( the parse was still running after 5 seconds; a `contains`-only package read no units ).
- (2026-12-10) **The Dead Code Detector reported a method declared before any visibility keyword as never used when only another unit called it, and named the members of a class that follows a class without a body after the wrong class** (3.26.20) — `Code/DDevExtensions/Source/DeadCodeDetector/DeadCodeCore.pas`, `DDevExtUnitTests/TestDeadCodeCoreDUnitX.pas`.  The default section, which is public, was scoped private, so only a call in its own unit counted; and after `EFoo = class( Exception );`, `TFwd = class;` or `TFwdClass = class of TObject;` the class state stayed on until the next `end`, so the next class's name was never taken ( `EFoo.Unused` for `TThing.Unused` ).  The review also claimed that state made interface routines dead; a test proved it does not ( their declaration and implementation header mark each other used ), so that claim was dropped.  Tests red first.
- (2026-12-01) **A preprocessor error leaked the directive token it was raised on, with its text and file-name strings** (3.26.19) — `Shared/PascalParser/DelphiPreproc.pas`, `DDevExtUnitTests/TestDelphiDesignerParserDUnitX.pas`, `Code/DDevExtensions/version.bat`, `Code/DDevExtensions/version.h`, `Code/DDevExtensions/Source/version.inc`, `Code/DDevExtensions/Version.res`, every `Code/DDevExtensions/D_D1xx/DDevExtensions.dproj`, `Code/DDevExtensions/Installer/DDevExtensionsReg.dproj`, `DDevExtensions_Map.html`.  `TDelphiPreprocessor.GetToken` adds a token to `FTokens` ( which owns it ) only once it is returned; a directive or comment token whose handler raised ( a stray `{$ENDIF}` raises `EDelphiPreprocessor` ) was owned by nothing and never freed.  `GetToken` now frees that token and re-raises, and frees the previous token with `FreeAndNil`, so a raise from the lexer cannot free it a second time.  Every parse of a unit with a preprocessor error ( Use Unit, the detectors ) leaked about 186 bytes.  Red first: gllDUnitX's leak check failed `TestPreprocessorErrorSetsParseError` with "186 bytes were leaked" ( a `TToken`, the string `'{$ENDIF}'` and the file name the token held ); green after, suite 493 of 493 with no leak message.
- (2026-11-28) **`build.bat` stopped at the Delphi 12 row with "The input line is too long"** ( GitHub issue #1 ) — `Code/DDevExtensions/build.bat`.  Every `rsvars.bat` call puts ~200 characters of Delphi folders on the front of PATH, and the script called it once per row without putting PATH back, so with a long PATH the 6th call ( the first Delphi 12 row, after CompileInterceptor twice, the installer and Delphi 13 twice ) passed cmd's 8,191-character line limit.  New `:UseDelphi` restores the PATH the script started with before each call, which also stops an earlier Delphi's `bin` folder staying on PATH for a later row.  Proof: with PATH at 7,318 characters the old script failed with the issue's exact message on the Delphi 13 64-bit row; the fixed one built all five Delphi 13 targets and reached every older row.  Build tooling only: the DLL version does not move.
- (2026-11-28) **DFM parser: brackets inside strings no longer swallow the next properties; a bare `Name =` round-trips; `[n]` split from the class name** — `Shared/PascalParser/gllDelphiDFMParser.pas`.  A `(`, `{` or `<` inside a quoted value ( `Caption = 'Save (F2)'` ) was taken as the start of a list, binary block or collection, so the following properties were swallowed into its value; a `)` inside a quoted list item closed the list early and the next item line was DROPPED from the output.  Text round-tripped in every other case, so the round-trip tests could not see the wrong tree.  A new value scanner ( the idea of `TValueScanner` in Cesar Romero's MIT-licensed delphi-dfm-noise-filter ) counts brackets only outside strings; the value kind comes from the value's first character.  A value starting on the line after a bare `Name =` was written back as `Name = ` with a trailing space ( 18 of 246 DBiWorkflow forms ): new `TDfmProperty.SpaceAfterEquals`.  New `TDfmComponent.OrderIndex` holds an inherited component's `[n]`, which `TypeName` no longer carries; an unnamed `object TClass` header now serialises without `: `.  A malformed value of only a closing bracket ( `Foo = )` ) no longer swallows the rest of the file ( adversarial review ).  The byte-exact contract is now stated for IDE-written text: hand-made spacing around `=`, blank lines and a missing final line break are normalised.  The parser is not linked into the DDevExtensions DLL ( its users are the test suite and `Tools/DfmNoiseMeasure` ), so the DLL version does not move.  Proof: 324 of 324 text DFMs from DBiWorkflow, GITLAKLib, GITLAKDB and GITLAKMCP round-trip byte-exact ( `DfmNoiseMeasure identity` ).
- (2026-11-13) Parallel Build All's progress window said "8 at a time", which reads as a fixed count; it now says "up to 8 at a time", since dependencies and shared DCU folders can hold the number running below the limit; a group no larger than the limit ( a 3-project group read "3 projects, 8 at a time" ) now reads "all 3 projects being processed" - `Code/DDevExtensions/Source/ParallelBuild/ParallelBuild.pas`
- (2026-11-09) **Sort Projects in Group was placed above IDE Path Sorter instead of below it**: it looked for the caption "Path Sorter", which never matches "IDE Path &Sorter..." because of the accelerator `&`, so it always fell back to the first "Build" item.  The caption is now compared without its accelerator, and "Build" is only the fallback - `ProjectGroupSorter.pas`
- (2026-11-09) **`Shared\FileStreams.pas` had the same Win64 allocator defect as CompileInterceptor's copy** (`PInteger(Result)^ := Integer(Self)` stores half the class pointer and leaves fields unzeroed); it now uses `InitInstance` / `CleanupInstance`, and an H2443 inline hint is cleared.  The D13 DLL no longer links the unit; the older IDE projects do - `Shared\FileStreams.pas`
- (2026-11-09) **The preprocessor and lexer mis-read four constructs**: after a taken `{$IF}` the `{$ELSEIF}` branch was kept, and after a false `{$IF}` a false `{$ELSEIF}` was taken unevaluated; `{$IFOPT}` dropped one branch by accident (it now keeps both, as option states are not tracked); `$IF` comparisons of an integer with a float read the float as 0 (`1 < 2.5` was False); and `NextTokenNoComment` never stopped at an include directive (reversed arguments and a missing `$`) - `DelphiPreproc.pas`, `DelphiExpr.pas`, `DelphiLexer.pas`
- (2026-11-09) **Unreachable Code reported reachable code** after `else Exit;`, `then // comment` with the Exit on the next line, `on E: X do Exit;`, a terminating case branch followed by a list/range/qualified label, a terminator next to `{$IFDEF}`/`{$ENDIF}`/`{$ELSE}`, calls such as `Printer.Abort`, and calls to a unit's own `Abort`/`Halt`; `{$IFNDEF MSWINDOWS}` blocks were scanned because no predefined symbols were seeded and the project defines were not the active configuration's.  `''''` was taken for a multi-line string, `{$IFEND}` nested inside an inactive block skipped the rest of the unit, `{$ELSEIF}` branches were scanned unevaluated, and a locked unit aborted the scan - `UnreachableCodeCore.pas` (new), `UnreachableCodeDetector.pas`, `FrmUnreachableCodeDetector.pas`, `DelphiPreproc.pas`
- (2026-11-09) **Dead Code reported used code as dead, and never reported unused methods**: interface routines called only from other units, protected members used by descendants elsewhere, fields used only by properties of interface-section classes, routines called only from the project file or an include file, method parameters and properties as "fields"; a method's own implementation header counted as a use.  Message handlers and attributed (RTTI) members are no longer reported, and when a file cannot be read only private and unit-local symbols are; lines were one too low, a new ignore pattern did not apply until the form was reopened, a header without directives swallowed the next declaration, and the reference scan is now dictionary-based (138 units: 1,996 ms to 89 ms) - `DeadCodeCore.pas` (new), `DeadCodeDetector.pas`, `FrmDeadCodeDetector.pas`
- (2026-11-09) **Unused Unit Detector never reported anything** (it always found each unit's own name in the uses clause).  Rewritten to err on "used": only resolvable units are judged, never one with initialization/finalization (or a `begin..end.` block), a class constructor/destructor, `Register`, a class/record helper, an operator, an interface include or a linked `{$R}`/`{$L}` file, nor an entry inside `{$IF*}`; a unit is reported only when none of its declarations appears in the code or the form.  The results and options page explain that a unit needed only for inline expansion cannot be detected (H2443) - `UnusedUnitCore.pas` (new), `UnusedUnitDetector.pas`, `FrmUnusedUnitDetector.pas`, `FrmeOptionPageUnusedUnitDetector.pas`
- (2026-11-09) **Empty Event Handler scan opened every project unit** (and its form designer) to read it, and an `asm` block's `end` ended the method early - `FrmEmptyEventHandlerDetector.pas`, `EmptyEventHandlerDetector.pas`, `ProjectSources.pas` (new)
- (2026-11-09) **Detector forms outlived their plug-in on unload** (Dead Code, Unreachable, Empty Event Handler); scans could not be cancelled and ignored IDE shutdown; Unused Unit's `CloseInstance` freed the form under a running scan; Unreachable opened a new window per menu click.  An unload reached through a scan's own message pump remains unsafe and is documented - `FrmDeadCodeDetector.pas`, `FrmUnreachableCodeDetector.pas`, `FrmEmptyEventHandlerDetector.pas`, `FrmUnusedUnitDetector.pas`, `DeadCodeDetector.pas`, `UnreachableCodeDetector.pas`, `EmptyEventHandlerDetector.pas`
- (2026-11-09) **The detectors read files from disk, missing unsaved editor changes** - `ProjectSources.pas`, `DeadCodeDetector.pas`, `UnreachableCodeDetector.pas`, `UnusedUnitDetector.pas`
- (2026-11-09) **`{$IF}..{$ENDIF}` raised "$IFEND expected"**, silently truncating the File Selector's uses parse, and a locked include file raised out of the parse; both now set `ParseError`, which the File Selector checks before offering Use Unit, and unexpected exceptions pass through - `DelphiPreproc.pas`, `DelphiDesignerParser.pas`, `FrmFileSelector.pas`
- (2026-11-09) **The lexer split Delphi 12 multi-line strings, `&`-escaped identifiers, binary literals and digit separators**, and could read past the text on malformed UTF-8 - `DelphiLexer.pas`
- (2026-11-09) **The text reader mis-read UTF-16 (over-read), UCS-4 (zeroed) and BOM-less UTF-8 (as ANSI, and per block, so a character cut at a block end switched the file to ANSI), and `CompareFileName` called every pair of names equal** - `DelphiLexer.pas`, `DelphiPreproc.pas`
- (2026-11-09) **CompileInterceptorW's file-cache objects stored only half of their class pointer on Win64 and were never zero-filled** (`PInteger(Result)^ := Integer(Self)` in a custom `NewInstance`); they are now set up with `InitInstance` and cleaned up with `CleanupInstance` - `CompileInterceptor\Source\FileStreams.pas`
- (2026-11-09) **The start-parameter macros `$(LastMonthName)` and `$(LastMonthShortName)` gave next month's name** (`IncMonth` without a negative count) - `StartParameterClasses.pas`
- (2026-11-09) **DSU Features' package-load hook (main-form caption and cursor while a package loads) did nothing in the 64-bit IDE, and on both IDEs was never undone when DDevExtensions unloaded**, leaving coreide's `LoadPackage` import pointing into the unloaded DLL.  Import tables are now walked with pointer-width slots and the real current-process handle, the Win9x x86-assembler path is gone, `ReplaceImport` reports failure, and the hook is recorded with `HookImport` so freeing the list restores it; an unused global hook list is removed from `Main` - `Shared\ImportHooking.pas`, `DSUFeatures.pas`, `Main.pas`, `DDevExtensions.dpr`, `DDevExtensions.dproj`
- (2026-11-09) **Closing the IDE or unloading DDevExtensions with Code Quality, Code Style, Dependency Viewer, DFM/PAS or TODO open left the window running freed code**; each plug-in now closes its form before it is freed, as the Decirculariser, Path Sorter and Path Compactor already did - `CodeQualityAnalyzer.pas`, `FrmCodeQualityAnalyzer.pas`, `CodeStyleChecker.pas`, `FrmCodeStyleChecker.pas`, `DependencyViewer.pas`, `FrmDependencyViewer.pas`, `DfmPasConsistency.pas`, `FrmDfmPasConsistency.pas`, `TodoAggregator.pas`, `FrmTodoAggregator.pas`
- (2026-11-09) **Dependency Viewer: clicking, expanding or repainting the tree during a rescan read freed units (AV)**; the views are cleared before the scanner frees its units, and switching the view mode no longer rescans - `FrmDependencyViewer.pas`
- (2026-11-09) **Code Quality and DFM/PAS scans opened every module of the project, loading every form designer and risking the "Class not found - Ignore" prompt that drops components on save.**  Every scanner now reads an open unit from its buffer and any other from disk, and never opens a module; TODO and Code Style now see unsaved edits too - `IdeUnitSource.pas` (new), `FrmCodeQualityAnalyzer.pas`, `FrmDfmPasConsistency.pas`, `CodeStyleChecker.pas`, `TodoAggregator.pas`, `DependencyViewer.pas`, `Decirculariser.pas`
- (2026-11-09) **DFM/PAS reported false differences for inherited forms, frames, class methods, forward and `class of` declarations, other classes in the unit, comma-list fields, binary and UTF-16 DFMs, and unsaved designer changes**; only the class named by the DFM's root object is compared - `DfmPasConsistencyCore.pas` (new), `FrmDfmPasConsistency.pas`, `IdeUnitSource.pas`
- (2026-11-09) **No scan could be cancelled, closing the IDE mid-scan hung it, and closing or switching the project mid-scan left the scan walking a changed module list**; each scanner has Cancel Scan, takes the project's file list before it starts, and stops when the IDE closes or the scanned project is no longer active - `FrmCodeQualityAnalyzer.pas`, `FrmCodeStyleChecker.pas`, `FrmDecirculariser.pas`, `FrmDependencyViewer.pas`, `FrmDfmPasConsistency.pas`, `FrmTodoAggregator.pas`, `IdeUnitSource.pas`, `CodeStyleChecker.pas`, `TodoAggregator.pas`, `DependencyViewer.pas`, `Decirculariser.pas`, `FrmCodeStyleChecker.dfm`, `FrmDecirculariser.dfm`, `FrmDependencyViewer.dfm`, `FrmDfmPasConsistency.dfm`, `FrmTodoAggregator.dfm`, `FrmeOptionPageDependencyViewer.pas`
- (2026-11-09) **Exports lost non-ANSI text, and the Code Quality export overwrote files without asking** - export handlers of the six analysis forms, `FrmCodeQualityAnalyzer.dfm`
- (2026-11-09) **Dependency Viewer graph export froze the IDE for up to 30 s, left `dot.exe` running on timeout, overwrote the PNG without asking, and broke on units named Graph, Node or Edge** - `FrmDependencyViewer.pas`
- (2026-11-09) **Dependency Viewer: wrong dependencies under conditionals, and each cycle reported once per member**; it now knows the compiler's predefined symbols, in-unit `$DEFINE`/`$UNDEF`, `$I` files and `(*$...*)`, `NOT` binds to its own term, expressions it cannot judge are included in `$IF` and `$ELSEIF` alike, both branches of `$IFOPT` count, and cycles are reported once per strongly-connected group - `DependencyViewerCore.pas` (new), `DecirculariserCore.pas`
- (2026-11-09) **Layers dialog: OK on an untouched dialog turned "no rules" into "allow none" and dropped rule lines for layers not under [Layers]; Defaults ignored Cancel; arrow keys toggled rules; rules were case-sensitive and not written atomically**; a fully ticked row is stored as no rule line and other rule lines are kept - `FrmLayerConfig.pas`, `FrmLayerConfig.dfm`, `DependencyViewerCore.pas`
- (2026-11-09) **Type Prefix editor deleted disabled rules on OK, and Reset Defaults ignored Cancel** - `FrmTypePrefixEditor.pas`, `FrmTypePrefixEditor.dfm`, `CodeStyleChecker.pas`
- (2026-11-09) **TODO Aggregator reported prose ("a bug in") as items and missed a tag after a longer word**; a tag now counts when it is a whole word in capitals, opens the comment after any decoration or date (`// @todo`, `/// todo`, `//- todo`, `// 2026-11 fixme`), or is followed by `:` or `(`; the earliest tag in the comment wins - `TodoAggregatorCore.pas` (new)
- (2026-11-09) **Decirculariser: a read-only unit aborted a multi-file removal, and two units with the same name could edit the wrong file** - `Decirculariser.pas`, `FrmDecirculariser.pas`
- (2026-11-09) **Option pages accepted 0 or negative thresholds** - `FrmeOptionPageCodeStyle.pas`, `FrmeOptionPageCodeQuality.pas`
- (2026-11-09) **File Selector crashed or lost entries in the 64-bit IDE**: the string hash was x86 assembler that read the wrong registers on Win64; it is Pascal now, in the new unit `IDEHashLists`, which also fixes `TCustomBucketList.Assign` (it copied nothing) and full-width cache-node checks - `Shared\IDE\IDEHashLists.pas` (new), `Shared\IDE\IDEUtils.pas`
- (2026-11-09) **An apostrophe or quote in a version-info value corrupted the project's `VerInfo_Keys`**: every key after it merged into one, blank keys were deleted, and "Last Compile" was appended again on every compile; keys are now split on `;` only and empty values are kept - `Shared\IDE\VersionInfoKeys.pas` (new), `Shared\IDE\ProjectResource.pas`
- (2026-11-09) **Loading a malformed settings XML rewrote the file on disk** (a single-line document lost its content); the declaration repair is now in memory only, and saving writes a uniquely named temporary file and replaces the target, so a crash cannot truncate it and the two IDEs cannot collide - `Shared\Xml\SimpleXmlDoc.pas`
- (2026-11-09) **External Mod Monitor saw nothing past 62 watched folders, and missed saves made by rename or delete-and-recreate**: the watcher uses an I/O completion port and stops promptly, waits for every cancelled read's completion before freeing a watch, reports changes already read when the watch list is rebuilt, and counts added and renamed-into-place files as changes - `Shared\FileWatcher.pas`
- (2026-11-09) **Module and project notifiers could raise "Invalid pointer operation" when the plug-in unloaded, and write to freed memory when a module closed**: the lists no longer own the ref-counted notifiers, each notifier detaches once while holding a reference, and entries that outlive their list lose their link to it - `Shared\IDE\ModuleData.pas`, `Shared\IDE\ProjectData.pas`
- (2026-11-09) **One failing compile or file subscriber aborted the IDE's notification, or hid the others**: every subscriber is now called, the first exception is re-raised afterwards (so EurekaLog and the IDE still see it) and later ones are logged; broadcasts stay valid when a handler frees a subscriber - `Shared\IDE\IDENotifiers.pas`, `Shared\IDE\ModuleData.pas`, `Shared\IDE\ProjectData.pas`
- (2026-11-09) **Code hooks were patched with non-atomic writes and mis-measured some prologues** (ModRM with SIB): patches up to 8 bytes are now one locked compare-exchange, and longer ones (the 14-byte Win64 jump, padded jumps and calls) park entering threads on a self-loop while the rest is written.  Also fixed: `CodeRestore` without a redirect broke the next redirect; a repeated full-replace install made removal leave the jump in place; `HookWinApiProc` reported success on Win64 without hooking; `FindMethodPtr` scanned an unchecked region after a failed query - `Shared\Hooking.pas`
- (2026-11-09) **The Options dialog saved a page whose load had failed** (overwriting stored settings with defaults), and one failing page stopped the rest from saving - `Shared\IDE\Options\FrmTreePages.pas`
- (2026-11-09) **`UnregisterPagesEx` removed the wrong page provider, and a provider with no routine raised an AV** - `Shared\IDE\Options\FrmOptions.pas`
- (2026-11-09) **Dialog construction silenced resource errors IDE-wide** by patching `TReader`'s VMT; now only the dialog's own stream is affected - `Shared\IDE\FrmBase.pas`
- (2026-11-09) **A corrupt project icon caused an AV, and loading the project icon changed the IDE's current directory** - `Shared\IDE\ProjectResource.pas`
- (2026-11-09) **Win64: `DelphiInterfaceToObject`, `Caller` and `FindObjectField` returned nil or truncated pointers; `ReadGlobalRegOption` raised on multi-byte binary values; `RegWriteString` failed silently when the key could not be opened**: it still never raises but now logs the registry's own error text, and the new `TryRegWriteString` returns whether the write succeeded - `Shared\IDE\IDEUtils.pas`
- (2026-11-09) **Form-type detection read the `.cpp` instead of the `.h`, dropped non-ANSI characters and hid every error; `FindMenuItem` raised an AV with no main form** - `Shared\IDE\ToolsAPIHelpers.pas`
- (2026-11-09) **An invalid version resource was reported valid on the second query** - `Shared\IDE\UnitVersionInfo.pas`
- (2026-11-09) **`NewXmlDocument( Version )` ignored its argument** - `Shared\Xml\SimpleXmlDoc.pas`
- (2026-11-09) **A raising compile interceptor was removed from only one of three parallel lists**: later events went to the wrong interceptor, and unregistering at shutdown raised and then called a nil exception handler (AV).  An exception raised by DDevExtensions' own RTL is also a foreign class to CompileInterceptorW and slipped past every `on E: Exception` into the compiler callback.  Registrations are now single records, removed whole and logged; every handler catches any raised object; the stdcall entry points let no exception out - `InterceptDispatch.pas` (new), `InterceptImpl.pas`, `CompilerHooks.pas`, `CompileInterceptorW.dpr`
- (2026-11-09) **An unreadable settings file was silently replaced with defaults on the next save, losing every feature's options**, and a crash mid-save could truncate it.  Saves now write a uniquely named temporary file and replace atomically.  On load the file gets brief retries (the other-bitness IDE may be saving it); a file that opens but will not parse is moved to `.corrupt-<date-time>` with one warning, and a file that cannot be opened is left untouched with saving blocked for the session - `PluginConfig.pas`, `PluginConfigCore.pas` (new), `D_D1xx\DDevExtensions.dpr`
- (2026-11-09) **A settings node without a `Value` attribute raised out of the feature's constructor**, so that feature failed at every IDE start; such values are now treated as absent and bad ones are logged and skipped - `PluginConfig.pas`
- (2026-11-09) **The compiler's callback table was never restored when the interceptor shut down**, so a later compiler callback hit freed state, and a late request re-initialised and re-patched it.  Each patched callback is now put back only if it is still ours, every hook checks the services, and nothing initialises after shutdown (late callers get a do-nothing stand-in) - `CompilerHooks.pas`, `InterceptLoader.pas`
- (2026-11-09) **Interceptor dispatch defects**: an altered compiler message came back as its file name; a second file-altering interceptor overran its buffer; the virtual-out-file and file-name-date options were never cached; dispatch was unsynchronised with register and unregister - `InterceptDispatch.pas`
- (2026-11-09) **Building the unit search path removed the character before a trailing `;`**; path work now runs only when an interceptor asks for it - `CompilerHooks.pas`, `InterceptDispatch.pas`
- (2026-11-09) **The interceptor's write-buffer pool freed blocks with `MEM_FREE`**, so every free failed and leaked - `CompileInterceptor\Source\FileStreams.pas`
- (2026-11-09) **Unloading the interceptor zeroed the handle before `FreeLibrary`** - `InterceptLoader.pas`
- (2026-11-09) **Uninstalling one IDE deleted the CompileInterceptor DLL other installed IDEs still need**, left the registry entry when the folder was missing, and on a locked file left an entry pointing at a deleted DLL and skipped the remaining rows.  Uninstall now unregisters first, keeps the shared DLL while needed and reports per-row failures - `Installer\Main.pas`
- (2026-11-09) **An empty AppData path installed to the drive root, and a missing 32-bit interceptor DLL was skipped silently** - `Installer\Main.pas`
- (2026-11-09) **Win64: IDE tree property accessors were decoded with Win32 masks**, so a setter could jump to a garbage address; field accessors were misread and `FocusedNode` raised - `VirtTreeHandler.pas`
- (2026-11-09) **Option frames patched the RTL's shared `TReader` VMT for the whole IDE while loading**, silencing DFM errors elsewhere; the handler is now per reader and logs what it skips - `FrmeBase.pas`
- (2026-11-09) **An exception while adding the Tools > DDevExtensions menu, inside a timer callback, silently stopped every feature from starting**; start-up exceptions are now reported, and Win64 shutdown logs its final error - `Main.pas`, `DDevExtensions.dpr`
- (2026-11-09) **The fallback settings folder was the IDE's unwritable bin folder**; it is now `%LOCALAPPDATA%`, then `%TEMP%` - `Main.pas`
- (2026-11-09) **`DDevExtensions.DisabledFeatures` ignored typos silently**; names matching no feature of any DDevExtensions version are now logged and shown once per distinct set per machine, and the original `;`/space/quote parsing is kept - `RegisterPlugins.pas`, `FeatureSwitches.pas` (new), `D_D1xx\DDevExtensions.dpr`
- (2026-11-09) **Option pages stayed registered after their configuration was freed** - `PluginConfig.pas`
- (2026-11-09) **The component registry leaked palette lists and itself** - `ComponentManager.pas`
- (2026-11-09) **The taskbar list was hard-cast without `QueryInterface`, and the splash timer used 32-bit types for pointer-width values** - `TaskbarIntf.pas`, `Splash.pas`
- (2026-11-09) **Unticking a proposed variable in the IDE Path Compactor still wrote paths that used it**, leaving those entries undefined after restart; the rewrite is now redone without the unticked variable - `PathCompactorCore.pas`, `FrmPathCompactor.pas`
- (2026-11-09) **The Path Compactor could break the library path in the other IDE**: it reused a variable defined in only one IDE's list, or only in the launching process's environment, and could take a new name only the other IDE's list held, overwriting that IDE's value.  It now reuses only macros that resolve the same in both IDEs and every session, and treats the other list's names as taken - `PathCompactorCore.pas`, `PathCompactorEnvVars.pas`, `FrmPathCompactor.pas`
- (2026-11-09) **The compaction backups (its only undo) could be erased by the IDE Path Sorter** saving its stale copy of the shared history.  The history is now reloaded under a named mutex on every change, saved atomically, set aside with a warning if unreadable, and never trims a "Before compaction" backup.  It lives in a new `LibraryPathBackups<ver>.v2.xml`, into which the old file is imported once, read only, so an older build running beside this one cannot damage it; old entries keep their timestamp exactly as written instead of being re-parsed in today's locale - `LibraryPathBackups.pas` (new), `LibraryPathSorter.pas`, `FrmLibraryPathSorter.pas`, `FrmPathCompactor.pas`, `D_D1xx\DDevExtensions.dpr`
- (2026-11-09) **Compactor Apply wrote after a failed backup, over values changed since the analysis, and half-applied on error**; it now builds every value first, refuses on any change (checked again immediately before the first write), backs up and pins only the sets it changes, aborts if a backup fails, verifies each write by read-back and undoes everything on failure - `FrmPathCompactor.pas`, `LibraryPathSorter.pas`
- (2026-11-09) **The Path Sorter's Apply overwrote changes made since the list was loaded, and Restore kept no copy of the value it replaced**; both now check, and Restore backs up first - `FrmLibraryPathSorter.pas`
- (2026-11-09) **The Compactor's "write to Windows environment" option could overwrite an existing user variable**; an existing value is never replaced - `PathCompactorEnvVars.pas`
- (2026-11-09) **Relative library-path entries were resolved against the IDE's current folder**, so they could be dropped or rewritten; they are now left alone - `PathCompactorCore.pas`
- (2026-11-09) **Sort Projects in Group deleted `DependsOnTargets` build dependencies**, renamed IDE-sanitised targets and re-indented the file; blocks are now moved verbatim and only the CallTarget lists are reordered - `ProjectGroupSorterCore.pas`
- (2026-11-09) **Sort Projects in Group could leave no group open or a truncated `.groupproj`**; it now sorts before closing the group, requires a time-stamped `.bak` (an earlier backup is never overwritten), replaces the file atomically, keeps the BOM and always reopens the group; the prompt warns that the build order changes, and its message no longer shows a garbled dash - `ProjectGroupSorter.pas`
- (2026-11-09) **Local Start Parameters lost per-configuration and per-platform run parameters**, and could wipe them on the 64-bit IDE, where they are never restored.  They are now stored per level, together with the single value older builds use, so a rollback or an older build still works and its edits win; the feature is disabled on the 64-bit IDE, and the `.dproj` is rewritten atomically with failures shown in the Messages view - `FrmeOptionPageStartParameterTeam.pas`
- (2026-11-09) **Set Versioninfo lowered version parts above 32767, and its increments could wrap past 65535**; the final values, resets included, are now checked before anything is written - `FrmProjectSettingsSetVersioninfo.pas`, `FrmProjectSettingsSetVersioninfo.dfm`
- (2026-11-09) **Choosing a start-parameter set raised an error whenever the `.params` file was read-only**; it is now a single warning.  Also fixed typos in the generated `.params` template and the node name used when saving the `.params` XML - `StartParameterCtrl.pas`, `StartParameterClasses.pas`
- (2026-11-09) **The Path Sorter leaked its caches when unloaded, and pre-sorted Namespace Prefixes as if they were directories** - `FrmLibraryPathSorter.pas`, `FrmLibraryPathSorter.dfm`
- (2026-11-09) **Uses Clause Manager Apply / Move rewrote whole uses clauses, dropping `{$IFDEF}` blocks, comments and `in '...'` paths, deleting units added after Analyze and losing a unit moved into an interface that had no uses clause.**  Moves are now planned entry by entry against the editor's current text, re-analysed before applying and checked again after the confirmation; only the clause bytes are rewritten, in one undoable edit and the buffer's own line breaks; a missing clause is created (not after an include directive that may hold one); an entry's own-line `//` comment goes with it; shapes that cannot be edited safely are refused with a reason, and a write that fails part-way says so and points to Undo - `UsesClauseManagerCore.pas`, `FrmUsesClauseManager.pas`, `UsesClauseManager.pas`
- (2026-11-09) **Uses Clause Manager recommended moving units between sections on false evidence**: field types, member names and parameters counted as exports while enumeration values did not (an interface using only `[fsBold]` lost `Vcl.Graphics`, E2003), and an `IFoo = interface` type in the implementation section switched the analysis back to the interface.  Only declared names and enumeration values are recorded now, the section keyword is recognised only once, and both clauses use the same provider check, which honours qualified references - `UsesClauseManagerCore.pas`
- (2026-11-09) **Build Database raised `EListError` into the IDE on a repeated search-path directory or two units of one name, missed relative and `$(...)` entries, and skipped the project folder**; the first unit found wins, repeats are skipped, macros are expanded and relative entries resolve against the project folder - `UsesClauseManagerCore.pas`, `UsesClauseManager.pas`
- (2026-11-09) **The Uses Clause Manager window was left open when the expert unloaded** - `FrmUsesClauseManager.pas`, `UsesClauseManager.pas`
- (2026-11-09) **Move Line/Block miscounted rows at a lone LF and could read past the end of the buffer; an exception in any key binding could escape into the IDE's keystroke handling (wedging the 64-bit IDE); in the 64-bit IDE, Tab typed a hard tab even with "Use tab character" off, and every Tab in a read-only file raised.**  Faults are now shown once per session and then logged; Tab inserts spaces to the next tab stop (the tab width when on one) - `FrmeOptionPageKeybindings.pas`
- (2026-11-09) **Section toggle could jump to a comment line starting with "interface" / "implementation", and a shortcut shared by two key-binding features silently disabled one** - `FrmeOptionPageKeybindings.pas`
- (2026-11-09) **Method Separators had no exception guard in the paint callbacks, re-lexed the whole unit inside the paint on every typing burst (77 ms on 45k lines), left separators stale in a second edit window, and hid every method below a routine header typed without a body** - `MethodSeparators.pas`, `MethodSeparatorsCore.pas`
- (2026-11-09) **Component Selector leaked one item per palette component on every refresh** - `ComponentSelector.pas`
- (2026-11-09) **File Selector could list a Browsing Path unit in place of the project's own unit of the same name, and its background thread walked the list while a column click re-sorted it** - `FrmFileSelector.pas`
- (2026-11-09) **A File Selector failure opened the IDE's Use Unit dialog as well; FocusEditor had no guard against an unpatched hook; Reload Files used a 32-bit cast for a list object** - `FrmeOptionPageUnitSelector.pas`, `Editor\FocusEditor.pas`, `FrmReloadFiles.pas`
- (2026-11-09) **Old Palette could use freed palette items** after a Tool Palette category was reordered (buttons kept pointers to freed items; a click could AV), and on the 64-bit IDE, where its palette re-sync hook cannot run, it is now not offered - `OldPalette.pas`, `FrmeOptionPageOldPalette.pas`
- (2026-11-09) **Structure-view search hotkey raised an access violation on the 64-bit IDE**, where the search box is never created; the action is no longer registered without a search box - `StrucViewSearch.pas`
- (2026-11-09) **An open Build Statistics window survived the plug-in unloading** (left owned by the IDE with its code unloaded); it is now closed before its data is freed, and the window clears its own singleton reference however it is destroyed - `FrmBuildStatistics.pas`, `CompileProgress.pas`
- (2026-11-09) **External Mod Monitor could discard unsaved form-designer or project changes**: only source editors were checked before refreshing a module; every module editor is now checked - `ExternalModMonitor.pas`
- (2026-11-09) **External Mod Monitor missed units outside the project folder, projects opened later on the 64-bit IDE and `.dfm`-only changes, leaked folder watches, and reported the IDE's own saves as refreshes**; it now watches every unit's folder (each folder once, however many projects share it), re-syncs with the open projects every 5 s (also attaching save tracking to modules opened since), remembers folders found missing instead of probing them again, keys projects by their full file name, and ignores the IDE's own saves - `ExternalModMonitor.pas`, `FrmeOptionPageExternalModMonitor.pas`
- (2026-11-09) **"Do not store PixelsPerInch" broke data modules whose DFM has Left/Top** ("Property Left does not exist"): the replacement skipped `TComponent.DefineProperties` - `RemovePixelsPerInchProperty.pas`
- (2026-11-09) **Compile Backup could attach one unit's backup to another, leave stray `.cbk` files, and lose the last good backup when a write failed**; backups are now written to a temporary file and then moved into place - `FrmeOptionPageCompileBackup.pas`
- (2026-11-09) **Several hooks were never removed when DDevExtensions unloaded** (Open File At Cursor, Show All Frames, Don't Break on Spawned Processes, Ctrl+F1 confirmation, alpha-sort class completion, editor-tab double-click, project-manager file text); they are now restored on unload - `FrmeOptionPageDSUFeatures.pas`
- (2026-11-09) **Possible access violations**: switching to the Debug desktop when the editor tab control is missing, a compile notification without a project, and option pages handed the wrong settings object - `FrmeOptionPageDSUFeatures.pas`, `CompileProgress.pas`, `FrmeOptionPageFormDesigner.pas`, `FrmeOptionPageCompilerProgress.pas`
- (2026-11-09) **Excel export was very slow and evaluated text such as "=Foo" as formulas**; all cells now go to Excel in one call, text Excel would read as a formula is prefixed (signed numbers such as "-5" stay numeric), and the export no longer runs inside a paint handler - `FrmExcelExport.pas`, `FrmExcelExport.dfm`
- (2026-11-09) **Build Statistics CSV export broke on embedded quotes and lost non-ASCII paths**; fields are escaped and the file is written as UTF-8 - `FrmBuildStatistics.pas`
- (2026-11-09) **The Structure view caption was cut at its first '.'** by the background-parsing indicator; only the indicator's own dots are removed, and the timer no longer runs on the 64-bit IDE - `FrmeOptionPageDSUFeatures.pas`
- (2026-11-09) **Any Shift+key combination (e.g. Shift+Tab) toggled "temporary switch"** in the switch-project dialog; only pressing Shift itself does now (a Shift already held when the dialog opens is ignored) - `FrmSwitchToModuleProject.pas`
- (2026-11-09) **Background compilation recorded no build statistics**, and the release of other projects' compiler state was switched off for a whole session if a platform compiler was not yet loaded; the statistics are now also read under their lock - `CompileProgress.pas`, `CompilerClearOtherStates.pas`
- (2026-11-09) **A failed DFM-cleaner patch was reported as active** and not logged; re-verify warnings added for future compilers - `RemoveExplicitProperty.pas`, `RemoveTextHeightProperty.pas`, `RemovePixelsPerInchProperty.pas`
- (2026-11-09) **Win64 pointer truncation** in byte-signature scans (`Cardinal(Proc)`), and coreide's ProgressForm variable read through a delayed import (which yields the loader stub, not the variable) - `FrmeOptionPageDSUFeatures.pas`, `CompileProgress.pas`, `NativeProgressForm.pas`
- (2026-11-09) **The Old Palette band rewrote its configuration file on every move**; it is saved once when the band closes - `OldPalette.pas`
- (2026-11-09) **The styled-MDI close step was missing** from the Ctrl+close hook's copy of `TCustomForm.Close` - `DSUFeatures.pas`
- (2026-10-21) **The 64-bit Debug build failed in `Hooking.pas`.** - `Shared/Hooking.pas`
  In `GetStartCodeSize.Failed`, the `end;` closing `if IsDebuggerPresent then begin` sat inside the
  Win32-only `{$ELSE}` branch, so Win64 Debug saw an unclosed block and failed with 30 errors from
  line 1041 on.  Release builds compile out the whole `{$IFDEF DEBUG}` block, which is why the
  installed plug-in was never affected.  The `end;` now follows `{$ENDIF CPUX64}`.
- (2026-10-21) **A German message showed "wÃ¯Â¿Â½hrend" for "während".** -
  `Source/DSUFeatures/DSUFeatures.pas`, `Shared/PascalParser/DelphiExpr.pas`
  The DocInsight pass of `c44e26c` decoded these ANSI files as UTF-8 and wrote U+FFFD in place of
  each byte it could not read.  `DSUFeatures.pas` had no BOM, so the compiler then read the UTF-8
  bytes as ANSI.  The `ä` (cp1252 `E4`) is restored and the file gains its UTF-8 BOM.
  In `DelphiExpr.pas` the lost character was a fourth, empty alternative in two grammar comments
  ( `[ "+" | "-" | "not" | ? ]` ); the brackets already say "optional", and the parser accepts only
  the three, so the alternative is dropped.
- (2026-10-21) **The Shared units the plug-in compiles were building their Delphi 5 branches.** -
  `Shared/PascalParser/DelphiLexer.pas`, `Shared/PascalParser/DelphiParserContainers.pas`,
  `Shared/PascalParser/DelphiDesignerParser.pas`, `Shared/PascalParser/DelphiExpr.pas`, `Shared/FileStreams.pas`,
  `Shared/IDE/ProjectData.pas`, `Shared/IDE/ProjectResource.pas`, `Shared/PascalParser/DelphiParser.inc` (removed)
  They test `COMPILER6_UP` / `COMPILER10_UP` / `COMPILER12_UP` / `COMPILER14_UP`, which only
  `DelphiExtension.inc` defines, and they do not include it: two included `DelphiParser.inc`, which
  was empty, and five included nothing.  Found by the DUnitX conversion
  ( `TestHashtableCaseSensitive` ).  What it cost, and what changes now:
  - `THashtable.Create( True, ... )` tripped a "no CaseSensitive in Delphi 5" assertion.  It is now
    honoured.  Its one product caller ( `DelphiPreproc` ) passes False, so nothing it does changes.
  - `TTextFileReader` read a **UTF-16 or UCS-4 file as empty**: the decoder for those BOMs was compiled
    out.  UTF-8 files never went that way, which is why no feature looked broken.  They decode now, and
    the UTF-8 branch it enables uses `UTF8ToString`, not the inherited `Utf8ToAnsi`, which would have
    dropped every character outside the ANSI code page.
  - `TDesignerParser` ( File Selector ) defined `VER130`, so it read every unit as Delphi 5 for
    `{$IFDEF VERxxx}`.  It now defines `VER370` and `CONDITIONALEXPRESSION`, through its `Parser`
    parameter rather than the field the parameter always equals.
  - `FileStreams` overrode the deprecated `Longint` `Seek`, `ProjectData` marked the project modified
    through `ProjectOptions.ModifiedState`, and the lexer and expression parser were never inlined.
    Each now takes its modern branch.

  **How:** the conditionals were resolved by a script with a small Pascal scanner ( so a `'{$ENDIF'`
  inside a string is not a directive ), each symbol taken as defined, which every Delphi 6+ compiler
  agrees on.  In the same pass a lone `{$IF CompilerVersion >= N}` with N up to 37 was resolved too;
  that removed `ProjectResource`'s whole pre-XE2 half, which no supported compiler builds.  **Not
  enabled, deliberately:** that half's `COMPILER9_UP` / `COMPILER14_UP` code links by name to
  `@Ideservices@TOTAProjectResource@...`, an export the 32-bit Delphi 13 IDE has and the 64-bit one
  does not.  `IDEUtils.pas` defines its own symbols correctly and is unchanged.  Suite: 191 of 191 pass;
  both DLLs build clean.

## [3.23.15] - 2026-10-21

A faint line in the code editor above each top-level routine, type declaration and unit section.  The
idea comes from **Tulip Method Separators by Samer Assil** (MIT licence,
https://github.com/SamerAssil/Tulip_Method_Separators); this is an independent implementation, and no
Tulip source is included.  The credit is recorded in each unit header, on the options page, in
`README.md` and in `Help.md`.

**The Decirculariser in the IDE** (2026-10-19)

The analysis core of 2026-09-17 gets its IDE plugin, as agreed then: a findings window that ranks the
project's circular unit references by risk, and a fix for the one case a tool may make by itself.
Everything else stays advice.  Building it turned up two defects in the core, both fixed and pinned by
tests.

**Delphi 12 64-bit IDE host support (untested)** (2026-09-19)

Ian queried the claim that Delphi 12 has no 64-bit IDE, and he was right: **RAD Studio 12.2 shipped a
64-bit IDE host (`bin64\bds.exe`) as an opt-in preview**, continued in 12.3, before Delphi 13 made it
the real thing. The repository asserted the opposite in three places, and the build script and
installer were built around that assumption.

**This support is wired up blind and is UNTESTED.** No Delphi 12 installation exists on the build
machine, so `D_D120` cannot be compiled, the DLL cannot be loaded, and the installer row cannot be
exercised. Everything below is a faithful mirror of the verified Delphi 13 arrangement, nothing more.
The Win64 feature restrictions in `Help.md` apply there too, probably more so in a preview IDE.

**`build.bat` builds every platform, and builds CompileInterceptor** (2026-09-19)

Reported by Stephane Wierzbicki: on a fresh Delphi 13.2 installation `Code\DDevExtensions\build.bat`
produced only `DDevExtensionsD130x64.dll` and a 64-bit `DDevExtensionsReg.exe`. Nothing 32-bit was
built, and neither bitness of CompileInterceptor was built at all, so each project had to be compiled
by hand and the 64-bit DLL renamed. Three separate causes, all fixed.

### Added

- (2026-10-21) **Method Separators.** - `Source/MethodSeparators/MethodSeparatorsCore.pas`,
  `Source/MethodSeparators/MethodSeparators.pas`, `Source/MethodSeparators/FrmeOptionPageMethodSeparators.pas`,
  `Source/MethodSeparators/FrmeOptionPageMethodSeparators.dfm`, `Source/RegisterPlugins.pas`,
  `Source/DelphiExtension.inc`, `D_D130/DDevExtensions.dpr`, `D_D130/DDevExtensions.dproj`
  Separates procedures, functions, constructors, destructors and operators ( class methods included,
  nested routines and anonymous methods not ), class / record / object / interface declarations that
  have a body, and `initialization`, `finalization` and a program's main block - by default in the
  implementation section only.  The line sits above any comment, directive or attribute lines stacked
  directly on the block, so a DocInsight block stays with its routine.  Options page: **Active** check box,
  the three kinds of block, line style ( dotted, dashed, solid ) and a custom colour; the automatic colour
  is derived from the editor background ( darker on a light theme, lighter on a dark one ), and a custom
  colour too close to the background is replaced by it.  New `INCLUDE_METHODSEPARATORS` define, limited to
  Delphi 13+ because only the `D_D130` project lists the units; `MethodSeparators` in
  `DDevExtensions.DisabledFeatures` turns it off.

  **Why the design is shaped this way:** the analysis is an RTL + `DelphiLexer` unit with no ToolsAPI, so
  every rule is a unit test; the IDE half only reads buffers, caches and paints.  The notifier implements
  `INTACodeEditorEvents` alone with no overloaded methods - the overloaded multi-interface notifier
  behind the Win64 `TIDENotifier` crash ( v3.17.6 ) is the shape deliberately avoided - and is registered
  on both IDEs, unregistered symmetrically, and detached before removal so a late IDE call cannot reach
  a freed configuration.  A buffer is read at most once per paint cycle and per 250 ms, and rescanned
  only when its text changed; a check that comes too soon is deferred to a repaint 300 ms later rather
  than dropped, so the last keystroke of a burst is never left with stale separators.

- (2026-10-19) **Tools > DDevExtensions > Decirculariser...** -
  `Source/Decirculariser/Decirculariser.pas`, `Source/Decirculariser/FrmDecirculariser.pas`,
  `Source/Decirculariser/FrmDecirculariser.dfm`, `Source/Decirculariser/FrmeOptionPageDecirculariser.pas`,
  `Source/Decirculariser/FrmeOptionPageDecirculariser.dfm`, `Source/RegisterPlugins.pas`,
  `Source/DelphiExtension.inc`, `D_D102`...`D_D130/DDevExtensions.dpr`, `D_D130/DDevExtensions.dproj`
  Scans the active project (an open unit is read from its editor buffer, so unsaved changes count) and
  lists the entangled groups, most dangerous first; for the selected group, its implementation-section
  edges, cheapest to break first, with the verdict, the crossing identifiers and the advice.  Double-click
  goes to the uses entry; **Copy report** copies the plain-text report.  Options page: Enabled, and the
  extractable threshold (default 3).  New `INCLUDE_DECIRCULARISER` define; `Decirculariser` in
  `DDevExtensions.DisabledFeatures` turns it off.

- (2026-10-19) **Remove dead entries - the only automatic fix.** - `Source/Decirculariser/DecirculariserCore.pas`,
  `Source/Decirculariser/Decirculariser.pas`, `Source/Decirculariser/FrmDecirculariser.pas`
  Offered only for a dead uses entry to a unit with no start-up code (`CanAutoRemove`).  Before anything
  changes, the project is analysed again from the current editor buffers and only entries still dead are
  removed, so a stale list cannot delete a live entry.  The edit is one undoable write per unit, nothing
  is saved, and the user compiles, then saves or undoes.
  **Why the start-up-code rule:** "nothing crosses" does not make an entry safe to delete when the target
  has an `initialization` or `finalization` section or a class constructor or destructor.  The entry can
  be what links that code in or what decides the order it runs in, and removing it still compiles, so no
  compiler would report the change.  New `TDcBreakCandidate.TargetHasStartupCode` / `CanAutoRemove` and
  `HasStartupCode`.

- (2026-10-19) **`RemoveUsesEntry` - deletes one uses entry and changes nothing else.** -
  `Source/Decirculariser/DecirculariserCore.pas`
  Pure text in, text out, on the same `DelphiLexer` the analysis uses.  The entry goes with its comma,
  any `in '...'` part and its line when that is left empty; the only entry takes the whole clause.  It
  refuses, with the source unchanged and a reason, when the clause holds a compiler directive (which
  entries it governs cannot be decided here), when a comment lies inside the text to delete, or when the
  entry is missing or ambiguous.  The Uses Clause Manager's `GenerateRefactoredSource` was not reused: it
  rebuilds the whole clause, reformatting it.

- (2026-09-19) **`DDevExtensionsD120x64.dll` for the Delphi 12.2+ 64-bit IDE host.** -
  `Code\DDevExtensions\D_D120\DDevExtensions.dpr`, `Code\DDevExtensions\D_D120\DDevExtensions.dproj`,
  `Code\DDevExtensions\build.bat`
  `{$LIBSUFFIX 'D120'}` becomes the `{$IFDEF WIN64}` pair that yields `D120x64`; the project activates
  `Win64` (`TargetedPlatforms` 1 -> 3) and gains the `Base_Win64` activator and settings groups it never
  had, with the x64 interceptor pre-build copy and `$(BDS)\Bin64\bds.exe` as the debug host; and
  `build.bat` builds `D_D120` twice, Win32 then Win64.

- (2026-09-19) **`ekDelphi120x64` installer target.** - `Code\DDevExtensions\Installer\Main.pas`
  `RAD Studio 12.2+ (64-bit IDE)`, under the shared `Embarcadero\BDS\23.0` key but registering into
  `Experts x64`, deploying `CompileInterceptorWx64.dll`. The existing `D120` row is relabelled
  `(32-bit IDE)` to match. **Detection is by `HostExeRelPath` existing**, so on a 12.0 or 12.1
  installation - which has no `bin64\bds.exe` - the row simply never appears, and the extra DLL is
  unused rather than wrong.

### Changed

- (2026-10-21) **Version 3.23.15.** - `Source/version.inc`, `version.h`, `version.bat`, `Version.res`,
  `D_D102`...`D_D130/DDevExtensions.dproj`, `Installer/DDevExtensionsReg.dproj`, `README.md`

- (2026-10-21) **`DDevExtensions_Map.html` lists Method Separators and the Decirculariser.** -
  `DDevExtensions_Map.html`
  A summary row and a component entry for each, with line counts, and the totals recounted the way the
  page's own instructions say ( 164 Pascal files, 97,049 lines ).

- (2026-10-21) **Ideas credited in `README.md`.** - `README.md`
  A new "Ideas credited" table beside "Third-party code included" names the projects whose idea a feature
  re-implements: Tulip Method Separators ( Samer Assil, MIT ) and VSoft.ExternalModDetector ( VSoft
  Technologies, Apache 2.0 ), whose credit had been only in `ExternalModMonitor.pas`'s header.

- (2026-10-21) **Removed the legacy console runner.**  `DDevExtUnitTests.dpr`, `.dproj`, `.dproj.local`, `.res` and
  the six `Test*.pas` units it ran, once each check was confirmed ported.  -
  `DDevExtUnitTests/DDevExtUnitTests.dpr`, `DDevExtUnitTests.dproj`, `TestDfmParser.pas`,
  `TestDelphiLexer.pas`, `TestDelphiParserContainers.pas`, `TestDelphiExpr.pas`, `TestDelphiPreproc.pas`,
  `TestUnitMetrics.pas`, `README.md`, `STATUS.md`, `TESTS-SUMMARY.md`, `UnitTestCoverage-Plan.md`

- (2026-10-21) **Known, not changed: `TestHashtableCaseSensitive` is red.**  The Shared parser units test
  `COMPILER6_UP` / `COMPILER10_UP` / `COMPILER12_UP`, but `Shared/PascalParser/DelphiParser.inc` is empty
  and no project defines them for those units, so `THashtable.Create( True, ... )` trips its Delphi 5
  assertion and ignores `CaseSensitive`, and `DelphiLexer`'s UTF-8/UTF-16/UCS-4 BOM decoding is
  compiled out, in the plug-in too.  The retired console project defined the symbols itself, which
  is why it was green.  The fix goes in its own commit after this release, for review before it is
  pushed ( Ian, 2026-10-21 ), because enabling those branches changes behaviour in every feature that
  uses the lexer.  - `Shared/PascalParser/DelphiParserContainers.pas`,
  `Shared/PascalParser/DelphiLexer.pas`, `Shared/PascalParser/DelphiParser.inc`

- (2026-09-19) **`build.bat` no longer mentions the pre-10.2 project folders.** -
  `Code\DDevExtensions\build.bat`
  Delphi 10.2 is the oldest version this repository supports, so the `del` sweep over `D_2009`,
  `D_2010`, `D_XE`-`D_XE8`, `D_D10` and `D_D101` - folders that live upstream and are not here - is
  gone, along with the duplicate second pass over the folders that are. Those 24 lines printed
  `The system cannot find the path specified.` on every run.

**Verified end to end** on Delphi 13 (37.0) from a cleaned tree: 5 built, 5 skipped for versions not
installed, 0 warnings, 0 errors, no stray output. `bin` holds `CompileInterceptorW.dll` (x86),
`CompileInterceptorWx64.dll` (x64), `DDevExtensionsD130.dll` (x86), `DDevExtensionsD130x64.dll` (x64)
and `DDevExtensionsReg.exe` (x86), each confirmed by its PE machine word.

### Fixed

- (2026-10-21) **Alternative routine headers under `{$IFDEF}` / `{$ELSE}` swallowed the routine after them.** -
  `Source/MethodSeparators/MethodSeparatorsCore.pas`
  Found while writing the edge-case tests, before release: the second header was taken for a nested
  routine of the first, so the scan consumed the next top-level routine as its body and that routine lost
  its separator.  Headers separated by `{$ELSE}` / `{$ELSEIF}` are now skipped as one.

- (2026-10-19) **Dotted unit names were never edge targets, so their cycles were missed.** -
  `Source/Decirculariser/DecirculariserCore.pas`
  `AddEdge` resolved every dotted reference on its last part, so `uses App.Beta` looked for a unit
  `Beta`, not the analysed unit `App.Beta`, and a project of `App.Xxx` units looked acyclic.  It now
  tries the full name first and the last part only when the set has no such unit (a unit-scope prefix,
  `Vcl.Forms` for `Forms`).

- (2026-10-19) **Every line number was one too low.** - `Source/Decirculariser/DecirculariserCore.pas`
  The lexer counts lines from 0 and `TDcEdge.LineNumber` passed that straight through, so the report sent
  its reader to the line above the uses entry.  Now 1-based, as the editor shows it.

- (2026-09-19) **Win32/Win64 DCU collision in `D_D120`.** -
  `Code\DDevExtensions\D_D120\DDevExtensions.dproj`
  Same defect fixed in `D_D130` earlier today, and it had to be fixed before the project could ever be
  built for two platforms: `DCC_DcuOutput` was `lib` in the shared `Base` group. Now `lib\$(Platform)`.

- (2026-09-19) **Three stale claims that Delphi 10.2-12 have no 64-bit IDE host.** - `README.md`,
  `Help.md`
  `README.md` said it twice (the v3.16.5 note and the supported-IDE note) and `Help.md` once, in the
  *64-bit IDE Host Notice* heading and body. All three now say 10.2-11 and 12.0/12.1 have no 64-bit
  host, that 12.2+ does, and that the Delphi 12 x64 build is untested. The supported-versions list and
  the Compile section are updated to match.

- (2026-09-19) **No msbuild call passed `/p:Platform`, so every project built its `.dproj` default - `Win64` for
  `D_D130`.** - `Code\DDevExtensions\build.bat`
  **Why:** with `Platform` unset msbuild falls back to the project's own
  `<Platform Condition="'$(Platform)'==''">` line, and `D_D130` was last saved with Win64 selected.
  Nothing in the script said which platform it wanted, so the answer was whatever the IDE happened to
  leave behind - and for the five pre-13 folders, which default to `Win32`, the same script silently
  did the right thing. That is why it looked like a Win64-only bug rather than a missing switch.
  Every build now names its platform. Delphi 13 is built twice, Win32 then Win64, because it is the
  only version with a **production** 64-bit IDE host; `D_D102`-`D_D110` declare `Win64=False` and
  carry no x64 `$LIBSUFFIX`, so Win32 is all there is for them. (Delphi 12 was added below - it has
  a preview 64-bit IDE, which this entry originally got wrong.)

- (2026-09-19) **CompileInterceptor was never built by `build.bat`.** - `Code\DDevExtensions\build.bat`
  Its own `CompileInterceptor\build.bat` is hardcoded to `RAD Studio\9.0` and `CodeGear\6.0` - Delphi
  2010 and 2009 - so it cannot run on a current machine, and the main script never called it. Both
  bitnesses are now built first, with the newest installed Delphi, and copied into `bin`. It has to
  come first: the `DDevExtensions` projects copy the interceptor DLL into `bin` from a `PreBuildEvent`,
  which on a fresh clone fails outright because `CompileInterceptor\Bin` ships no `CompileInterceptorW.dll`.
  One build serves every Delphi version - it resolves the IDE DLLs by name at run time - but it does
  need one per bitness, because it is loaded into the IDE's own process.

- (2026-09-19) **Win32 and Win64 DCUs were written to the same folder, so building both platforms could not work.**
  — `Code\DDevExtensions\D_D130\DDevExtensions.dproj`,
  `CompileInterceptor\Source\CompileInterceptorW.dproj`
  `DCC_DcuOutput` was `lib` (and `..\lib`) in the `Base` group, which both platforms share, so the
  second platform's build would meet the first platform's DCUs and stop with
  `F2048 Bad unit format ... Expected version: 37.0, Windows Unicode(x64) Found version: ... (x86)`.
  This was latent for as long as only one platform was ever built. Now `lib\$(Platform)` and
  `..\lib\$(Platform)`.

- (2026-09-19) **The 64-bit IDE build never copied `CompileInterceptorWx64.dll` into `bin`.** -
  `Code\DDevExtensions\D_D130\DDevExtensions.dproj`
  Only `Base_Win32` carried the `PreBuildEvent`, so the x64 interceptor reached `bin` by hand or not
  at all. `Base_Win64` now has the matching copy. It uses `$(MSBuildProjectDirectory)` rather than the
  IDE's `$(PROJECTDIR)`/`$(OUTPUTDIR)` macros, which evaluate to empty that early in a Win64
  command-line build - the copy then runs as `copy /Y "\..\..\..\...dll" ""` and fails the build
  with `MSB3073`.

- (2026-09-19) **The installer is built Win32, not Win64.** - `Code\DDevExtensions\build.bat`
  **Why:** `TFormMain.GetRootDir` reads the IDE's `RootDir` from
  `HKLM\Software\Embarcadero\BDS\<n>`, which RAD Studio writes into the **32-bit** registry view
  (`WOW6432Node`) - verified on this machine, where the 64-bit view of that key is empty. A 64-bit
  installer sees nothing there and has to fall back to the per-user `HKCU` copy, so it detects fewer
  IDEs than a 32-bit one does.

- (2026-09-19) **`::` comments inside a parenthesised `( ... )` block.** - `Code\DDevExtensions\build.bat`
  cmd reads a `::` label inside a block as a drive specifier, which printed
  `The system cannot find the drive specified.` in the middle of an otherwise successful run. Block
  comments now live outside the block.

- (2026-09-19) **`clean.bat` could not find `build.bat`.** - `Code\DDevExtensions\clean.bat`
  It called `build.bat` by bare name. With `NoDefaultCurrentDirectoryInExePath=1` set - common on
  hardened and CI machines - cmd refuses to resolve a batch file from the current directory, the same
  trap `build.bat` already guards against for `version.bat`. Now `"%~dp0build.bat"`. The clean path
  also exits through `:Leave`, so it restores the caller's working directory instead of leaving it in
  the project folder.

**Known, not changed:**

- (2026-10-21) **The Win64 Debug build of the DLL does not compile** (found 2026-10-19, not caused by this work) -
  `Shared/Hooking.pas`.  Under `DEBUG` with `CPUX64`, the `end;` closing `if IsDebuggerPresent then begin`
  sits inside the `{$ELSE}` branch, so the 64-bit Debug build loses it and fails with `E2070` and 30
  knock-on errors.  Release, which `build.bat` ships, is unaffected; shared upstream code, so raised
  rather than changed.

## [3.22.15] - 2026-09-17

### Added

- (2026-09-17) **`DecirculariserCore` - circular unit reference analysis that says what to DO about them.**
  A new RTL-only core (`Source/Decirculariser/DecirculariserCore.pas`, 21 tests) that builds the
  unit graph for a set of sources, finds the entangled groups with an iterative Tarjan, and ranks
  what it would take to break each one. Three judgements are the point of it:

  - **Groups, not cycles.** A group of n mutually dependent units contains a factorial number of
    distinct cycles, so enumerating them does not terminate usefully. The strongly-connected
    component is the honest unit of "these are stuck together".
  - **The dangerous cycles are the SMALL ones.** Delphi permits a cycle through `implementation`
    sections - that is what the two-part unit is *for* - and it costs nothing at compile time. What
    bites is a group held together by exactly ONE implementation edge, because the other direction
    is already an interface use: the day somebody needs that type in the interface they get `E2004`
    and a hard stop, with no prior warning. Those are reported **FRAGILE** and sorted to the top,
    above far larger benign meshes.
  - **An edge is judged by the identifiers that actually cross it.** Nothing crossing means a dead
    uses entry. Two identifiers means an extract-to-a-leaf-unit job, and it names them. Forty means
    genuine collaboration, and the tool says so instead of pretending to automate a design decision.

  It deliberately does **not** rewrite source. There is no IDE plugin yet either - this is the
  analysis, tested, with the plugin to follow.

  **Validated against a known answer.** Pointed at `DBiServer` it independently found exactly the
  two fragile pairs that a completely separate compiler-derived dependency graph had identified -
  same pairs, same directions - and went further by naming the identifiers: `dbserver ->
  servervalidation` carries only `ParseParamValue` and `ValidateServerConfiguration`, and
  `serverdlg -> main` only `BooleanToStr` and `StrToBoolean`. Both are small, real extractions.
  Pointed at the legacy `DBiManager` it reported the same 47-unit group that graph had, correctly
  classified benign (96 implementation edges, 3 interface).

  — `Source/Decirculariser/DecirculariserCore.pas` (new),
  `DDevExtUnitTests/TestDecirculariserCoreDUnitX.pas` (new), `D_D102`...`D_D130/DDevExtensions.dpr`

- (2026-09-17) **An "I cannot tell" verdict, rather than confident bad advice.** Building the above exposed that
  the exports scanner records class MEMBER names as unit exports, so every VCL form "exports"
  `FormCreate` and forty unrelated forms appear to depend on the main form because of it. An
  identifier that several units in the set declare is now excluded from edge attribution and
  **counted**, and an edge left with no unique identifier but some ambiguous ones is reported as
  `dcvAmbiguous` - *"remove the entry and let the compiler decide"* - instead of being declared
  dead. Advising a deletion on that evidence would have been advising a guess.

  This measurably changed an answer: `serverdlg -> main` went from "6 identifiers, genuine
  collaboration" to "2 identifiers, extractable". Four of the six were class-member noise, and the
  old reading was simply wrong.

  — `Source/Decirculariser/DecirculariserCore.pas`

- (2026-09-17) **README gains a Dependencies section.** It had none, which for a released plugin left an obvious
  question unanswered. Measured across 267 real uses clauses rather than assumed: **the shipped DLL
  needs RAD Studio and nothing else** - `rtl`, `vcl`, `designide`, and the IDE's own design-time API.
  DUnitX, FastMM5, TestInsight and EurekaLog are test-only and reach no product binary; 7-Zip is for
  packaging and is optional.

  It also records the three references that **look** like third-party dependencies and are not,
  because the defines guarding them are never set anywhere in the repository:
  `JclSimpleXml`/`JclStreams` behind `JEDI_XML`, `SimpleRtl.Containers` behind `CMD_COMPILER`, and
  `Libc` behind `LINUX`. Anyone searching the source will find those names, so the README now says
  plainly that they are dormant.

  And it records the one piece of third-party code that genuinely is included:
  `Shared/ImportHooking.pas` is derived from the JEDI Code Library's `JclPeImage.pas` and carries the
  **Mozilla Public License 1.1** in its header. It is vendored rather than linked - the JCL is not
  needed to build or run this - but for a public repository that attribution belongs somewhere more
  visible than a file header.

  — `README.md`

### Changed

- (2026-09-17) **Extracted a testable core out of the Uses Clause Manager.** `TUnitExportsDatabase`,
  `TIdentifierUsageAnalyzer` and `TUsesClauseRefactorer` now live in a new `UsesClauseManagerCore`
  unit that depends on the RTL and `DelphiLexer` only - no ToolsAPI, no VCL, no IDE - in the same
  shape as `PathCompactorCore` and `ProjectGroupSorterCore`.

  **No functional change.** Every line of the three classes' logic moved verbatim; a diff of the 991
  moved lines shows edits in exactly two routines, both mechanical:

  - `BuildFromSearchPath( IOTAProject )` was the only ToolsAPI dependency in the analysis code. Its
    filesystem half became `BuildFromDirectories( TStrings )` on the core class, and its IDE half is
    now a class helper back in `UsesClauseManager`, so the existing call site is unchanged.
  - `ScanUnit` was split: it still loads the file exactly as before, then delegates the parse to a new
    `ScanSource( UnitName, UnitPath, Source )`. That is the seam the tests use - it needs no file on disk.

  `UsesClauseManager` re-exports every moved type (and the enum values as constants), so the unit's
  published interface is unchanged and no consumer needed an edit.

  One call had to be qualified: `FindClose( SR )` now reads `System.SysUtils.FindClose( SR )`. Moving
  `Winapi.Windows` into the core's implementation section changed the resolution order, and
  `Winapi.Windows.FindClose` takes a `THandle` - the compiler caught it as `E2010`. The qualified call
  is what the original resolved to anyway.

  — `Source/UsesClauseManager/UsesClauseManagerCore.pas` (new),
  `Source/UsesClauseManager/UsesClauseManager.pas`, `D_D102`...`D_D130/DDevExtensions.dpr`

- (2026-09-17) **Version stamped 3.22.15 across all four sources.** `Source/version.inc` and `version.h` carry the
  product version; `version.bat` had been left at `minorversion=9` since v3.9 and is live - `build.bat`
  calls it and names the release folder `Release\%majorversion%.%minorversion%` - so a release built
  from it would have been labelled **3.9**. Corrected to 22. Note it holds only two fields, so it
  cannot express the third; it now reads 3.22 for a 3.22.15 product.

  — `Source/version.inc`, `version.h`, `version.bat`

- (2026-09-17) **`build.bat`'s version pipeline repaired - it would have silently regressed the version.**
  `version.bat` carried only `majorversion` and `minorversion`, and `build.bat` *generates*
  `Source\version.inc` and `version.h` from them. So running it would have written
  `VersionNumber = '3.22'` and `VER_PRODUCTVERSION 3,22,0,0` over the three-field values, compiled
  that into `Version.res`, and shipped a DLL reporting **3.22** - with nothing to warn anyone. Three
  further faults in the same dozen lines:

  - `del version.h` deleted a **tracked** file, leaving the tree dirty after every build. Removed.
  - `cgrc Version.rc -foVersion.res` fails on RAD Studio 12+ with *"Error: .res is not an executable
    image"*, so the resource was never rebuilt. Now `brcc32` first (present in every Delphi bin
    folder, same syntax for decades) falling back to `cgrc`, and a hard stop if both fail rather
    than carrying on with a stale resource.
  - The release folder and archive were named from two fields, so 3.22.11 through 3.22.15 would all
    have landed in `Release\3.22\DDevExtensions322.7z`, each overwriting the last.

  `version.bat` now carries `releaseversion`, every consumer uses all three fields, and a guard
  refuses to build at all if `releaseversion` is unset. The three `echo` lines were changed to the
  redirect-first form (`>file echo text`), which avoids both the trailing space that `echo text >file`
  leaves in the output and the batch trap where a digit immediately before `>` is read as a stream
  handle.

  **Verified by replaying the version block in a scratch directory: `version.inc`, `version.h` and
  `Version.res` all regenerate byte-identical to the committed files, and the guard exits non-zero
  on a two-field `version.bat` before writing anything.**

  — `version.bat`, `build.bat`

- (2026-09-17) **`build.bat` now runs end to end, and was proved to by running it.** It had not been exercised in
  full for a long time and could not complete on any machine that did not carry sixteen Delphi
  installations:

  - It built **sixteen** IDE versions, **ten of which have no project folder in this repository** -
    `D_2009`, `D_D10`, `D_D101` and the XE-era folders. Per README.md those live upstream. Those
    blocks are removed; the six supported versions (10.2 through 13.0) remain.
  - A missing IDE was a hard failure. Each version now goes through a `:BuildOne` subroutine that
    **skips with a notice** when the IDE is not installed or the project folder is absent. Only a
    genuine compile failure stops the run.
  - `BuildInstallerWith` was hardcoded to Studio 21.0 (Delphi 10.4). It now picks the newest
    installed IDE.
  - Packaging assumed 7-Zip at a fixed path; it is now guarded and skipped with a notice.
  - **`call version.bat` failed outright wherever `NoDefaultCurrentDirectoryInExePath=1` is set** -
    common on hardened and CI machines - because cmd then refuses to resolve a batch file from the
    current directory. It reports *"'version.bat' is not recognized"* while the file sits right
    there, which is a thoroughly misleading error. Now called by explicit `%~dp0` path.
  - A run ends with a summary of what was built and what was skipped.

  **Measured on a machine carrying only Delphi 13:** exit code 0, installer and Delphi 13.0 built
  clean, five versions skipped, packaging skipped. `bin\Version.txt` reads `3.22.15`, the built DLL
  reports 3.22.15, and - the point of the exercise - `version.inc`, `version.h` and `Version.res`
  came back **unmodified in git**, so a full run no longer rewrites the version or dirties the tree.

  — `build.bat`, `.gitignore`

- (2026-09-17) **`DDevExtensions_Map.html` refreshed** - it was a 2026-01-06 snapshot. Four components were absent
  from it entirely: the **IDE Path Compactor** (3,034 lines), the **IDE Path Sorter** (2,495),
  **Sort Projects in Group** (478) and the **External Mod Monitor** (726). All four are now in both
  the component table and the `projectData` object, every component's line count was re-measured by
  the procedure documented in the file's own header, and the totals moved from 62,338 lines / 131
  Pascal files to **91,941 / 156**.

  — `DDevExtensions_Map.html`

### Fixed

- (2026-09-17) **The exports scanner read a `const` or `var` PARAMETER as a section keyword.** In
  `TUnitExportsDatabase.ScanSource` the section-keyword handling ran *before* the brace-depth
  check, so the `var` in `function Parse( var AValue: string ): Boolean` put the scanner into a
  var section - and the return type, `Boolean`, was recorded as an exported identifier of the
  unit. Every routine with a `const` or `var` parameter contributed a bogus export.

  Brace depth is now tracked first and everything inside parentheses is skipped, section keywords
  included. This improves the Uses Clause Manager's placement analysis as well, since it was
  matching against those phantom exports too.

  Found by pointing the new Decirculariser at `DBiServer` and seeing `Boolean` reported as an
  identifier crossing a uses edge. Pinned by `TestParameterModifiersDoNotLeakIntoSectionState`.

  — `Source/UsesClauseManager/UsesClauseManagerCore.pas`,
  `DDevExtUnitTests/TestUsesClauseManagerCoreDUnitX.pas`

- (2026-09-17) **The Path Compactor's "Expanded after" column was showing a count, not a length.**
  `TFormPathCompactor.ExpandedLengthAfter` declared a local `Expanded: string` and never assigned
  it, so `Inc( Result, Length( Expanded ) + 1 )` added 1 per surviving entry - the column reported
  *(entries kept) - 1* beside a "before" column holding a real character count. It now measures
  exactly as `ExpandedLengthBefore` does, less the dropped entries, which finally makes the
  v3.22.14 note about the two columns matching true in the code as well as in prose.

  **Why it survived:** the routine lives in the form, and only `PathCompactorCore` beside it has
  tests. The compiler had been reporting it all along as `H2164 Variable 'J' is declared but never
  used` - the unused loop variable left behind when whatever filled `Expanded` was removed.

  — `Source/PathCompactor/FrmPathCompactor.pas`

- (2026-09-17) Removed a dead `Error` local from `TFormPathCompactor.btnApplyClick` (the second `H2164`).
  Checked first that it was not a dropped failure: `WriteVariable` and `WritePaths` are both plain
  procedures with no error out-parameter, so nothing was being swallowed. The project now builds
  with zero hints and zero warnings.

  — `Source/PathCompactor/FrmPathCompactor.pas`

**Known issues:**

- (2026-09-17) **`TUnitExportsDatabase` raises on two units with the same name.** The exports dictionary is
  populated with `TDictionary.Add` and has no duplicate guard, so two search-path directories each
  holding (say) a `Utils.pas` raise `EListError`, and the partly-built export list leaks with it. The
  behaviour is pinned by `TestDuplicateUnitNameCurrentlyRaises` as a characterisation test so that
  changing it is a deliberate act. Not fixed here - this change set is behaviour-preserving by intent.

- (2026-09-17) **`BuildFromSearchPath` discards the project directory.** It adds `ExtractFileDir( Project.FileName )`
  to the path list and then assigns `DelimitedText`, which replaces the whole list. So whenever the
  project has options, the project's own directory is never scanned. Behaviour preserved and commented
  at the site; fixing it is now a testable decision rather than a guess.

## [3.22.14] - 2026-08-31

### Changed

- (2026-08-31) Version bumped 3.22.13 -> 3.22.14 across all indicators, with `Version.res` regenerated.

### Removed

- (2026-08-31) **The directory-junction feature is gone entirely** - `PathCompactorJunctions.pas`, the Junction
  opportunities tab, the creation and health-check machinery, and the `CreatedJunctions` setting.

  **Why.** It was the one genuinely useful thing macros cannot do: a junction is the only measure that
  shortens the **expanded** path, the one that constrains the compiler command line. But it was also the
  only permanent, machine-global change the tool made, and its failure mode is silent. When a library it
  points at is later updated into a **new** folder - `EurekaLog 7` becoming `EurekaLog 8`, or
  `IPWorks 2024` becoming `IPWorks 2025` - the link keeps resolving to the **old** install, every path
  through it still resolves, and the project compiles against stale files with no error of any kind. The
  installer meanwhile adds its own literal entries for the new location, because it knows nothing of the
  link.

  The safeguards built for it were real - a two-way exclusion of the IDE's own tree, collapsing of nested
  offers, an opt-in switch defaulting off, a warning when offers went unselected - but every one of them
  depends on somebody remembering why they are there, months later, while updating an unrelated library.
  A safeguard that must be remembered is not a safeguard. Removed rather than defaulted off.

  Macro substitution has the same staleness exposure but fails **visibly**: `$(EUREKALOG_7)` is right
  there in the path list and can be checked. A junction gives you nothing to look at.

  — `Source/PathCompactor/PathCompactorJunctions.pas` (deleted),
  `Source/PathCompactor/FrmPathCompactor.pas`, `Source/PathCompactor/FrmPathCompactor.dfm`,
  `Source/PathCompactor/PathCompactor.pas`, `D_D102`...`D_D130/DDevExtensions.dpr`,
  `DDevExtUnitTests/DDevExtUnitTestsDUnitX.dpr`, `DDevExtUnitTests/TestPathCompactorDUnitX.pas`

- (2026-08-31) The **Expanded before / after** columns remain in the summary grid. They now always match, which is the
  honest reading: macro substitution never shortens the expanded path. Keeping them still answers the
  question the grid exists to answer - whether the expanded length is anywhere near its limit.

**Known:**

- (2026-08-31) **The three junctions created on the development machine were removed and their 31 path entries rewritten
  to macros** - `$(EUREKALOG_7)`, `$(IPWORKS_2024)` and `$(TESTINSIGHT)`, each defined in **both** IDE
  variable lists. Same saving, but the dependency is now visible in the path list rather than hidden in a
  reparse point. The target directories were never touched: deleting a junction removes only a name.

## [3.22.13] - 2026-08-31

### Changed

- (2026-08-31) **Widening now skips structural folder names.** Breaking a name collision by folding in the parent gave
  `PACKAGES_D13` for `...\tms.vcl.uipack\packages\d13` - a name identifying no library at all, and no more
  useful than the `D13_2` it replaced. `packages`, `lib`, `src`, `bin`, `build`, `out`, `dcu`, `obj` and
  their variants are now stepped over, reaching a segment that actually names something:
  `TMS_VCL_UIPACK_D13`, and `SHARED3_RAD13` where it previously produced `LIB_RAD13`. -
  `Source/PathCompactor/PathCompactorCore.pas`

- (2026-08-31) **Apply now warns before writing generically-named variables to the Windows environment.** Ticking "Also
  define as Windows user environment variables" with names like `SRC`, `COMMON`, `CODE` or `DATA` on the
  list is a quiet hazard: those are harmless inside the IDE's own variable list but every process on the
  machine inherits the Windows ones, and a collision with a build script or installer is hard to trace
  back here. The prompt names the offenders and their values, and declining unticks the option rather than
  cancelling the whole Apply. **Why:** this happened in practice - 12 such variables were written and had
  to be removed by hand. - `Source/PathCompactor/PathCompactorCore.pas`,
  `Source/PathCompactor/FrmPathCompactor.pas`

- (2026-08-31) **Build numbers aligned across all seven projects.** They had drifted to 575 / 598 / 806 because
  `VerInfo_AutoIncVersion` increments only the configuration actually built, and for years only some
  configurations were. All now carry the Win64 number, 598. -
  `D_D102`...`D_D130/DDevExtensions.dproj`, `Installer/DDevExtensionsReg.dproj`

- (2026-08-31) Version bumped 3.22.12 -> 3.22.13 across all indicators, with `Version.res` regenerated.

### Fixed

- (2026-08-31) **Unloading the design-time package left the Path Sorter and Path Compactor dialogs standing, with
  their code unloaded from under them.** `InitPlugin( Unload )` freed the plugin object but never closed
  the dialog. Both are modeless, shown with `Show` and owned by `Application`, so they outlive the plugin
  that created them; unloading the package then discards the form's code while its window is still alive,
  and the next message it receives runs freed memory. The Sorter has carried this since 3.8.0 - the
  Compactor merely inherited the pattern. Both `InitPlugin` routines now call a new
  `TForm...CloseInstance` before freeing the plugin, which clears the singleton first so `FormClose`
  cannot race it. **Why it mattered more for the Sorter:** its form reaches back through
  `LibraryPathSorterPlugin.PathHandler`, which is about to be nil. -
  `Source/LibraryPathSorter/LibraryPathSorter.pas`, `Source/LibraryPathSorter/FrmLibraryPathSorter.pas`,
  `Source/PathCompactor/PathCompactor.pas`, `Source/PathCompactor/FrmPathCompactor.pas`

  This closes the last unverified item from the Path Compactor design brief (§13.5, design-time package
  unload/reload cleanliness). The audit it prompted found the defect in the *existing* Sorter as well.

**Known:**

- (2026-08-31) **A Win32 build of `D_D130` fails until `CompileInterceptorW` has been built for Win32, and the failure
  is misleading.** The pre-build event copies `CompileInterceptor\Bin\CompileInterceptorW.dll`, which is a
  **gitignored build artefact** - so a fresh clone, or any tree where it has not been produced, fails with
  `The system cannot find the file specified` and **zero compiler diagnostics**. That reads as a broken
  project rather than a missing file. Build `CompileInterceptorW` for Win32 first.

  **Correction:** an earlier revision of this entry claimed a Win64 build *deletes* the Win32 DLL. That was
  written from a coincidence and does not reproduce - building `D_D130` for Win64, and building
  `CompileInterceptorW` for Win64, were both tested directly and left the Win32 DLL untouched. The two
  platforms do not collide: `{$LIBSUFFIX 'x64'}` in the `.dpr` gives the Win64 build its own
  `CompileInterceptorWx64.dll`.

## [3.22.12] - 2026-08-31

### Changed

- (2026-08-31) **`BdsRootDir`, `BuildMacroTable` and `BuildReservedNames` moved from `PathCompactor` to
  `PathCompactorEnvVars`.** **Why:** the Path Sorter needs the same IDE macro table the Compactor uses, and
  it should not have to depend on the Compactor's plugin unit to get it. `PathCompactorEnvVars` already
  owns everything to do with reading the IDE's macro-override keys, so it is where they belong.
  — `Source/PathCompactor/PathCompactor.pas`, `Source/PathCompactor/PathCompactorEnvVars.pas`

- (2026-08-31) Version bumped 3.22.11 -> 3.22.12 across all indicators, with `Version.res` regenerated from
  `Version.rc` so the shipped DLL reports the new version. - `Source/version.inc`,
  `version.h`, `Version.res`, `D_D102`...`D_D130/DDevExtensions.dproj`,
  `Installer/DDevExtensionsReg.dproj`

### Fixed

- (2026-08-31) **The IDE Path Sorter drew every entry with an unresolvable macro as invalid (blue).** A
  `$(BDSCatalogRepository)\Lib` entry was reported as a missing directory even though the directory was
  perfectly present. **Why:** `IDEUtils.ExpandDirMacros` substitutes an **empty string** for any macro it
  cannot resolve rather than leaving the macro in place, so that entry reached `DirectoryExists` as
  `\Lib`, which fails. The `IsPathValid` branch that exists precisely for this case - "unexpanded macro
  remains, cannot verify, treat as valid" - tested for a surviving `$(` and could therefore never be
  reached. Compounding it, `ExpandDirMacros` reads neither of the IDE's `Environment Variables` keys, so
  **every** user-defined macro met the same fate: on the development machine that included `$(DUNITX)`,
  `$(DELPHIMOCKS)` and `$(GOOGLEMAPSDIR)`.

  The Sorter now expands with `PathCompactorCore.ExpandLibraryMacros` against a proper macro table - this
  IDE's user overrides, the IDE built-ins, then the process environment - which leaves an unresolvable
  macro intact and so makes the "cannot verify" branch reachable and correct. `IDEUtils.ExpandDirMacros`
  itself is deliberately **not** modified: it is shared by several other features and changing its
  substitution behaviour is a wider, riskier change than this bug warrants. -
  `Source/LibraryPathSorter/FrmLibraryPathSorter.pas`

  **Confirmed in the live IDE (2026-08-31):** the Sorter now shows no entries marked invalid. That matches
  the prediction from running both expanders side by side against the live registry - one spuriously blue
  entry under the old behaviour, none under the new. Worth recording honestly, though, that the check was
  less discriminating than intended: by the time it was made the underlying data had also been repaired -
  the 79 missing directories removed, the six divergent variables copied into the x64 list, and
  `$(LangDir)` reclassified as a build-time macro - so the condition the fix addresses can no longer arise
  on that machine. It confirms the absence of false positives rather than exercising the fix directly.

**Known:**

- (2026-08-31) The Compactor's first junction-creating Apply ran on the development machine and behaved as designed:
  three junctions created (`C:\EUREKALO`, `C:\IPWORKS2`, `C:\TESTINSI`), all recorded in the plugin config
  for later health checks, and **no Embarcadero tree offered or created** - the two-way exclusion held
  through a real elevated Apply. Cumulative saving across the session's passes: 29,109 -> 20,862 stored
  characters on the restored baseline.

## [3.22.11] - 2026-08-31

### Added

- (2026-08-31) **New Tools > IDE Path Compactor dialog that shortens the IDE's library path strings.** Analyses every
  selected platform x path-type, proposes `$(NAME)` macro substitutions for repeated directory prefixes,
  offers directory junctions for over-long third-party prefixes, and reports duplicate, dead and
  undefined-macro entries. Reports stored *and* expanded lengths before/after, because only the expanded
  length constrains the compiler command line while only the stored length triggers the IDE's "path too
  long" warning - macros shorten the first, junctions the second. Backup and rollback reuse the existing
  `TLibraryPathBackupManager` history, so one Restore list covers the Sorter and the Compactor alike.
  Nothing is written until Apply. - `Source/PathCompactor/PathCompactorCore.pas`,
  `Source/PathCompactor/PathCompactor.pas`, `Source/PathCompactor/PathCompactorEnvVars.pas`,
  `Source/PathCompactor/PathCompactorJunctions.pas`, `Source/PathCompactor/FrmPathCompactor.pas`,
  `Source/PathCompactor/FrmPathCompactor.dfm`, `Source/RegisterPlugins.pas`,
  `Source/DelphiExtension.inc`, `D_D102`...`D_D130/DDevExtensions.dpr`

- (2026-08-31) **Saving is scored in STORED space, not expanded space.** Candidates must be generated from expanded
  ancestors so a prefix can be matched across entries written in different forms, but the gain is measured
  against the raw registry text each entry actually holds. **Why:** measured on the development machine,
  `C:\Program Files (x86)\Embarcadero\Studio\37.0` is an ancestor of 104 of 363 entries and an
  expanded-space score ranks it first at about 3,640 characters saved - yet all 104 are already stored as
  `$(BDS)\...`, so accepting it would rewrite `$(BDS)\source\rtl` (24 stored characters) into
  `$(STUDIO37)\source\rtl` (29), lengthening every one while reporting a four-figure win. Where a
  candidate equals an existing macro's value the existing name is reused rather than a redundant one
  invented. - `Source/PathCompactor/PathCompactorCore.pas`

- (2026-08-31) **Variables are written to BOTH IDE macro-override keys.** RAD Studio reads `Environment Variables` in the
  32-bit IDE and `Environment Variables x64` in the 64-bit IDE, but the `Library\<Platform>` keys those
  macros resolve are shared between them and are not split. **Why:** defining a variable in one list only
  makes every shared path entry using it resolve in one IDE and break silently in the other.
  `GetBaseRegistryKey` returns the same value in both, so the naive `BaseRegistryKey + '\Environment
  Variables'` names the 32-bit list even from the 64-bit IDE. Divergences already present are reported, not
  silently inherited. - `Source/PathCompactor/PathCompactorEnvVars.pas`

- (2026-08-31) **Cleanup can now remove dead macro references, and every intended removal is re-verified before it
  happens.** Three removals are offered, each opt-in and unticked by default: duplicate entries, entries
  whose directory is missing, and entries whose macro resolves nowhere. Immediately before writing, the
  Compactor re-tests every entry it is about to delete - re-probing the file system and re-resolving the
  macro - and keeps any that now passes, reporting how many were rescued. **Why:** an analysis may be
  minutes old by the time Apply runs; a disconnected share can reconnect or an installer finish in between,
  and nothing should be deleted on the strength of a stale probe. It then lists every entry it is about to
  remove, with the reason, and asks for confirmation. -
  `Source/PathCompactor/PathCompactorCore.pas`, `Source/PathCompactor/FrmPathCompactor.pas`,
  `Source/PathCompactor/FrmPathCompactor.dfm`

- (2026-08-31) **A macro that this IDE cannot resolve but the other IDE bitness can is reported as *divergent*, never as
  dead, and is never removed.** **Why:** the two IDE variable lists have diverged on the development
  machine, so `$(DUNITX)`, `$(DELPHIMOCKS)` and `$(GOOGLEMAPSDIR)` resolve in the 32-bit IDE but not the
  64-bit one. Treating those as dead and deleting them from the shared library path would silently break
  the IDE where they still work; the correct repair is to define the variable in both lists. The dialog
  counts the two classes separately. - `Source/PathCompactor/PathCompactorCore.pas`,
  `Source/PathCompactor/FrmPathCompactor.pas`

- (2026-07-28) `.gitattributes` — pin CRLF checkout for all text file types, independent of each clone's `core.autocrlf`; binaries marked explicitly, Pascal linguist hints included. — `.gitattributes`

### Changed

- (2026-08-31) **`TLibraryPathType` and its record helper moved to the RTL-only `PathCompactorCore`,** with
  `LibraryPathSorter` aliasing both. **Why:** the compactor's testable core must not pull in ToolsAPI, and a
  second helper declared for the same type would not merge with the first - it would silently shadow it.
  Note that a type alias re-exports neither the enumeration's members nor the helper, so
  `FrmLibraryPathSorter` now uses `PathCompactorCore` directly. -
  `Source/LibraryPathSorter/LibraryPathSorter.pas`, `Source/LibraryPathSorter/FrmLibraryPathSorter.pas`

- (2026-08-31) **Junction detection refuses the IDE's own installation tree, the Windows directory and the Program Files
  roots.** **Why:** the brief assumed the prime target would be the GetIt `CatalogRepository`, but measured
  on the development machine that prefix appears zero times, and the highest-scoring junction candidate is
  `...\Embarcadero\Studio\37.0` itself at 104 uses. Junctioning it would relocate RAD Studio behind the
  back of GetIt, the installer and every repair operation. Third-party trees under Program Files are still
  offered. - `Source/PathCompactor/PathCompactorJunctions.pas`

- (2026-08-31) **Duplicate removal is opt-in; duplicate detection is always on.** **Why:** a survey of the whole Library
  key - 13 platforms, 96 populated path sets, 917 entries - found zero duplicates by either a raw or an
  expanded-and-normalised test, so defaulting a destructive mutation on would take a risk against a problem
  that does not occur. Detection is nearly free once the analysis exists and is strictly stronger than the
  Sorter's own raw `SameText` check, which cannot see `$(BDS)\source` and the equivalent literal as one
  directory. - `Source/PathCompactor/PathCompactorCore.pas`

- (2026-08-31) **`$(LangDir)` is treated as a build-time macro, like `$(Config)`.** **Why:** it resolves per translation
  language and appears only in the three Translated* path types; without this, 30 entries on the development
  machine would be reported as dead macro references. -
  `Source/PathCompactor/PathCompactorCore.pas`

- (2026-08-31) Version bumped 3.21.10 -> 3.22.11 across all indicators: `Source/version.inc`, `version.h`, all six
  `D_Dxxx/DDevExtensions.dproj` and `Installer/DDevExtensionsReg.dproj` (`VerInfo_MinorVer` 21->22,
  `VerInfo_Release` 10->11, `FileVersion` -> `3.22.11.*`, `ProductVersion` -> 3.22), **and
  `Version.res` regenerated from `Version.rc`**. **Why:** the DLL takes its version resource from
  `{$R ..\Version.res}`, a committed binary built from `version.h` - editing `version.h` alone
  leaves the shipped DLL still reporting the previous version, which is what it did until the resource was
  rebuilt (`brcc32 Version.rc -foVersion.res`; `cgrc` cannot be used from `bin` because its `resinator.exe`
  helper lives in `bin64`). Verified: the built DLL now reports 3.22.11. -
  `Source/version.inc`, `version.h`, `Version.res`, `D_D102`...`D_D130/DDevExtensions.dproj`,
  `Installer/DDevExtensionsReg.dproj`

- (2026-08-31) **Build numbers now auto-increment.** `VerInfo_AutoIncVersion` was absent from every project, so the
  build number only ever moved when someone edited it by hand - which is why D_D102-D_D120 and the
  installer had all been sitting at build 575 while D_D130 had reached 795: the number recorded who had
  been edited, not what had been built. **Note the property name** - it is `VerInfo_AutoIncVersion`, not
  `VerInfo_AutoIncBuild`; MSBuild's `AutoIncBuildNumber` target (in `CodeGear.Common.Targets`, wired into
  `BuildDependsOn`) tests only the former, so the plausible-looking wrong name is silently inert. Verified
  incrementing on successive command-line Win64 builds. Two side effects worth knowing: the task rewrites
  the `.dproj` on every successful build (re-indenting it, so expect whitespace churn in diffs), and it
  creates a per-configuration version block the first time a configuration is built. -
  `D_D102`...`D_D130/DDevExtensions.dproj`, `Installer/DDevExtensionsReg.dproj`

### Fixed

- (2026-08-31) **`OldPalette` resource/object/include search-path entries had never resolved.** All six IDE projects
  carried the bare relative path `OldPalette` in `DCC_ResourcePath`, `DCC_ObjPath` and `DCC_IncludePath`,
  which resolves against the `.dproj`'s own folder - `D_Dxxx\OldPalette` - and no such directory has
  ever existed; the real one is `..\Source\OldPalette`. Every build emitted
  `H2675 Directory not found: OldPalette`. Corrected in all six projects (6 entries each). -
  `D_D102`...`D_D130/DDevExtensions.dproj`

- (2026-08-31) **Collision widening folded in version segments, reproducing the problem it was meant to solve.**
  Version-like segments were skipped when deriving a base name but not when widening to break a
  clash, so a second candidate ending in `source` took the parent `37.0` and became
  `$(V37_0_SOURCE)` - no more meaningful than the `_2` suffix it replaced, and carrying the same
  `V` prefix the sanitiser adds when a name would otherwise start with a digit. Widening now reaches
  past version and token segments to one that names something: `$(STUDIO_37_0_SOURCE)`. Found by
  driving the running IDE. - `Source/PathCompactor/PathCompactorCore.pas`

- (2026-08-31) **The junction exclusion tested only one direction, and offered the IDE's own installation tree.**
  `IsJunctionCandidate` refused anything *under* `$(BDS)` but nothing *above* it, so
  `...\Embarcadero\Studio` - the parent of `...\Studio\37.0` - sailed through, and on the development
  machine it was the **top-ranked candidate at 458 uses**. Accepting it would have junctioned every
  installed version of RAD Studio at once and rewritten 458 entries to point through the link.
  `...\Embarcadero` escaped too, and only by accident: at 34 characters it fell below the 40-character
  floor. The exclusion now tests both directions, for the IDE root and for the Windows directory.
  **Why it went unnoticed:** the guard was written and verified against the case it was designed for
  - a directory *inside* the IDE tree - and the symmetric case was never considered. Covered by a
  mutation-checked test. Never fired in practice; no junction was ever created. (2026-08-31) -
  `Source/PathCompactor/PathCompactorJunctions.pas`

- (2026-08-31) **Junction offers were nested, cryptically named and not editable.** The parent `EurekaLog 7` was
  offered alongside its `Source`, `Lib` and `Packages` children, inviting four links where one will
  do; link paths were two letters taken from the leaf, so `Source` and `Studio` both proposed
  `C:\SO` / `C:\ST` - a keystroke apart, and two sources sharing an initial pair would have collided
  on the same link. Overlapping offers are now collapsed to whichever saves more, link names use a
  longer stem made unique against the other offers and against existing directories, and the Link
  column can be edited by double-clicking it, as the brief always specified. -
  `Source/PathCompactor/FrmPathCompactor.pas`, `Source/PathCompactor/FrmPathCompactor.dfm`

- (2026-08-31) **Apply now warns when junction opportunities exist but none is selected.** The junction list lives
  on its own tab, so it is easy to apply without ever looking at it - which is exactly what happened
  in practice. The prompt names how many offers there are and roughly how many expanded characters
  they would save, and switching to that tab is one click from declining. **Why it matters:** a
  junction is the only measure that shortens the expanded path, the one that constrains the compiler
  command line; macro substitution cannot help there at all. -
  `Source/PathCompactor/FrmPathCompactor.pas`

- (2026-08-31) **A bare version folder became a meaningless variable name, and identical path tails collided into
  `_2`.** `...\Delphi 13 Florence\37.0` yielded `$(V37_0)` - the sanitiser prefixing `V` because the name
  could not start with a digit - and a second library ending in the same `...\Florence\37.0` tail took
  `$(V37_0_2)`, which says nothing about which library it is. Version-like segments (digits and separators
  only) now trigger the same widening as platform and config tokens, and a name collision is resolved by
  folding in another parent segment before any numeric suffix is considered. Measured on the development
  machine, the next pass now proposes `$(TMS_VCL_UIPACK)`, `$(RBUILDER_LIB)` and `$(EUREKALOG_7_SOURCE)`
  where it previously offered `$(LIB)`, `$(LIB_2)` and `$(SOURCE_3)`. Widened names may run to 28
  characters rather than 16, since a meaningful long name beats a short meaningless one. -
  `Source/PathCompactor/PathCompactorCore.pas`

- (2026-08-31) **The dialog left pre-Apply figures on screen after a successful Apply.** The grid still showed the
  before/after of a change that had already been made, while Apply greyed itself out - which reads as a
  fault rather than a completed action. Apply now re-runs the analysis against the registry as it then
  stands, and says so. - `Source/PathCompactor/FrmPathCompactor.pas`

- (2026-08-31) **Entries queued for removal were still voting for macro variables.** `Analyse` ran hygiene *after*
  candidate generation and selection, so an entry about to be deleted still counted toward a prefix's
  occurrence tally and its saving. **Why it matters:** a variable could be defined whose every user then
  disappeared - leaving an orphan in both IDE variable lists - and the reported saving counted characters
  that were never going to be written. Hygiene now runs before candidate generation, and dropped entries
  are excluded from the tally, from match records, from incremental scoring and from rewriting. Covered by
  a test that fails if the ordering is put back. -
  `Source/PathCompactor/PathCompactorCore.pas`

- (2026-08-31) **The most-used prefix was being given the suffixed variable name.** Names were assigned while candidates
  were generated, in dictionary order, so on the development machine the 499-use prefix became
  `$(SOURCE_4)` while a 50-use one took `$(SOURCE)`. Names are now assigned at acceptance, in descending
  order of value. Fixing that exposed a second defect: `UniqueVariableName` compared each candidate against
  *every* candidate's provisional name - including its own - so every accepted variable picked up a
  needless `_2`. It now compares only against already-accepted variables. -
  `Source/PathCompactor/PathCompactorCore.pas`

- (2026-08-31) **The dialog's hint label rendered as mojibake** (`Sorter's backup history a<euro>" this tool...`). The
  `.dfm` carried a raw UTF-8 em-dash, and DFMs have no BOM, so it was read as ANSI. Escaped as `#8212`;
  the file is now pure ASCII. **Why it matters generally:** text DFMs in this repo must stay ASCII-safe -
  non-ASCII belongs in `#nnnn` escapes. - `Source/PathCompactor/FrmPathCompactor.dfm`

- (2026-08-31) **`H2077 Value assigned to 'Failed' never used`** in the Compactor's Apply handler - the junction-failure
  counter was incremented but never read, each failure already reporting itself in its own dialog. Removed.
  — `Source/PathCompactor/FrmPathCompactor.pas`

**Known:**

- (2026-08-31) `IDEUtils.ExpandDirMacros` reads neither IDE `Environment Variables` override key and lacks
  `BDSCATALOGREPOSITORY`/`BDSCOMMONDIR`/`BDSUSERDIR`; worse, it *deletes* a macro it cannot resolve instead
  of leaving it intact. The compactor therefore carries its own expander. Consequence for the existing
  Sorter: a `$(BDSCatalogRepository)` entry expands to a bare `\...` remainder, fails `DirectoryExists` and
  is wrongly flagged **invalid** - the `IsPathValid` "unexpanded macro, treat as valid" branch is
  unreachable for it. Tracked separately.

- (2026-08-31) **Resolved on first live use:** the IDE does **not** rewrite the Library key on shutdown.
  A compaction was applied, the IDE closed and reopened, and the rewritten paths and both variable lists
  survived intact; project builds succeeded against them. No deferred applier is needed. First live run
  over 25 path sets: 31,428 -> 22,413 stored characters (28.7%), 952 -> 873 entries (the 79 removed being
  exactly the missing-directory references), 12 variables created in both IDE lists, none orphaned, none
  modified, and nothing written to the Windows user environment.

- (2026-08-31) ~~Whether the IDE rewrites the Library key on shutdown is still unestablished.~~ Answered above. The
  Compactor writes directly, as the Sorter already does, and still refuses to Apply while the IDE's own
  Options dialog is open - that page holds its own copy of the path and would commit it over any change.

- (2026-08-31) ~~The two IDE user-variable lists have already diverged on the development machine.~~
  **Repaired 2026-08-31.** Six variables existed only in the 32-bit list - `DUNITX`, `DELPHIMOCKS`,
  `GOOGLEMAPSDIR`, `DEMOSDIR`, `IB_PROTOCOL` and `InterBase` - and four shared library-path entries used
  three of them, so those entries were dead in the 64-bit IDE. They were copied across by hand and the
  Compactor now reports 0 divergent macros.

  **Why it happens, since it will happen again.** RAD Studio writes an environment-variable edit to the
  list belonging to the bitness of the IDE you are running: Tools > Options > Environment Variables in
  `bin\bds.exe` writes `Environment Variables`, and the same dialog in `bin64\bds.exe` writes
  `Environment Variables x64`. Nothing synchronises the two, while the `Library\<Platform>` keys they
  resolve are shared. Corroboration that the x64 list was populated independently rather than copied:
  `IBREDISTDIR` holds *different text* in each - a literal path in one, a `$(PUBLIC)`-based one in the
  other - which a copy could not produce. **Add IDE variables from the 64-bit IDE, or add them to both.**
  This is the same asymmetry that makes §8.1's two-list write mandatory.

  The Compactor still only *reports* divergence and does not repair it: defining a variable in the other
  list changes how that IDE resolves every path using it, which should be a deliberate act.

## [3.21.10] - 2026-07-13

### Changed

- (2026-07-13) Version bumped 3.21.9 → 3.21.10 across ALL indicators, including the lagging ones: `Source/version.inc`, `version.h` (was stale at 3.19.9), all six `D_Dxxx/DDevExtensions.dproj` and `Installer/DDevExtensionsReg.dproj` (D_D102–D_D120 and the installer were stale at 3.19.9 — `VerInfo_MinorVer` 19→21, `FileVersion` → `3.21.10.*`, `ProductVersion` → 3.21; build numbers preserved).

- (2026-06-30) **Extracted the pure `.groupproj` rewrite logic into a new RTL-only unit `ProjectGroupSorterCore` (`SortGroupProjectText`, `LeafName`).** Behaviour-preserving split so the transform is unit-testable by a standalone executable without pulling in ToolsAPI/VCL. `ProjectGroupSorter` now `uses ProjectGroupSorterCore` and keeps only the menu item and IDE orchestration; the core is registered in all six D_D1xx DPRs. Also cleared a dcc64 H2077 hint (removed a dead `TargetIndent` default). Builds clean Win32 + Win64 (D130). — `Source/ProjectGroupSorter/ProjectGroupSorterCore.pas`, `Source/ProjectGroupSorter/ProjectGroupSorter.pas`, `D_D102/`…`D_D130/DDevExtensions.dpr`

### Fixed

- (2026-07-13) **Keybindings crashed the 64-bit IDE while editing (`Access violation in coreide370.bpl` at `Kbclient.TKeyboardServices.FillBindingRec`, read of a sign-extended 32-bit address) and left the keyboard unresponsive.** `DoKeyBinding`'s unhandled-key path probed for a follow-on binding via `Context.GetKeyBindingRec` + `KeyboardServices.GetNextBindingRec`, but that legacy ToolsAPI round-trips an x64 binding-list pointer through the 32-bit `TKeyBindingRec.Next: Integer` field — in the 64-bit IDE the truncated/sign-extended pointer AVs inside `Kbclient.FillBindingRec`, and the exception unwinding out of `ProcessKeyStroke` wedged all subsequent keystroke processing until IDE restart. Common keys hit the path constantly (plain `Home` mid-line, `Tab` with no block selected). The probe is now gated `{$IFNDEF CPUX64}` (matching the existing Move-Line/Block Win64 gate): on Win64 unhandled keys always use the built-in HOME/TAB fallback instead of `krNextProc`, so another plugin partially bound to the same key is no longer chained on Win64 — a deliberate trade against IDE crashes. Underlying `Kbclient` defect is the 64-bit IDE's — reported to Embarcadero. — `Source/Keybindings/FrmeOptionPageKeybindings.pas`

## [3.21.9] - 2026-06-30

### Added

- (2026-06-30) **New "Sort Projects in Group" Tools-menu command (`ProjectGroupSorter`).** Alphabetises the member projects of the **currently open project group** so they list in name order in the Project Manager. It saves the group, rewrites the `.groupproj` on disk with the projects sorted, then closes and reopens the group so the IDE reloads the new order; the previously active project is reselected and a `.bak` of the group file is written first. A confirmation prompt warns that the group will be reloaded, and it no-ops with a message when the projects are already sorted or the group has fewer than two members. — `Source/ProjectGroupSorter/ProjectGroupSorter.pas`, `Source/RegisterPlugins.pas`, `Source/DelphiExtension.inc`, `D_D102/`…`D_D130/DDevExtensions.dpr`, `Source/version.inc`, `D_D130/DDevExtensions.dproj`
  - **Why this approach:** ToolsAPI offers no way to reorder a project group's members — `IOTAProjectGroup` exposes only `RemoveProject` plus the interactive add dialogs — and the IDE reads the member order from the `.groupproj` only when the group is opened. Rewriting the file and forcing a reopen is therefore the only mechanism.
  - **Why all three sections are sorted:** a `.groupproj` lists every project three times — in the `<ItemGroup>`, as a trio of per-project `<Target>` elements, and in each of the `Build`/`Clean`/`Make` `CallTarget` lists. The Project Manager tree order follows the `<Target>`/`CallTarget` sections, so sorting only the `<ItemGroup>` has **no visible effect**; `SortGroupProjectText` sorts all three consistently while preserving the header, `ProjectExtensions`, `Import` and any per-project dependency content verbatim.
  - Modelled on `LibraryPathSorter` (Tools-menu item, no new IDE notifier), keeping it clear of the Win64 ToolsAPI teardown fragility. Registration is gated by `INCLUDE_PROJECTGROUPSORTER` and the `DDevExtensions.DisabledFeatures` env var (`ProjectGroupSorter`).

### Fixed

- (2026-06-24) **Removed the dead `PrevTokenKind` local from `TDeadCodeAnalyzer.ScanForReferences`** (H2077, ×2). It was assigned but never read in that method — the genuine `PrevTokenKind` reads belong to a different method (`ExtractSymbols`) that has its own local of the same name. Pure dead code; no behaviour change. — `Source/DeadCodeDetector/DeadCodeDetector.pas`
- (2026-06-24) **Gated `TCompileProgress.FCompileInterceptorId` behind `{$IFNDEF CPUX64}`** (H2219, private symbol declared but never used). The field is only assigned (`Create`) and read (`Destroy`) inside `{$IFNDEF CPUX64}` blocks — on Win64 the compile interceptor is deliberately a no-op, so the field was unreferenced there. The declaration now matches its usage, with the Win32-only rationale noted in its doc comment. — `Source/CompileProgress/CompileProgress.pas`

Builds clean Win64 (D_D130, Release) with no diagnostics.

## [3.20.9] - 2026-06-02

### Added

- (2026-06-02) **New x64-safe full-replacement hook primitive `InstallFullReplaceHook` / `RemoveFullReplaceHook` (record `TFullReplaceHook`).** On Win32 it delegates to the classic `CodeRedirect`; on Win64 it overwrites the target's first 14 bytes with an absolute indirect jump (`FF 25 00000000` + 8-byte target). **Why:** the general `CodeRedirect` is a deliberate no-op on Win64 (5-byte `JMP rel32` has ±2 GB reach and corrupts x64 prologue/unwind info). The new primitive is safe *only* for hooks whose replacement never chains back into the original — control transfers with `JMP` not `CALL`, so the patched function never appears on a call stack and its unwind metadata is irrelevant, and no prologue is relocated or re-run. The global `CodeRedirect` is left untouched so the ~15 chain-back hooks elsewhere stay neutered on Win64. — `Shared/Hooking.pas`

### Changed

- (2026-06-01) **`.gitignore` now ignores build output `*.res`, with negation exceptions** for the three hand-built static-asset resources that have no regenerable source and are referenced by explicit `{$R name.res}` directives — keeping them tracked so a fresh clone still builds: `Version.res` (from the tracked `Version.rc`), `Splash.res` (splash image), `ComponentPanel.res` (old-palette bitmaps). `*.exe`, `*.dll`, `*.bpl`, `*.dcu` ignore rules were already present. — `.gitignore`

### Removed

- (2026-06-01) **Auto-generated project `.res` files are no longer version-controlled.** Untracked (kept on disk) the six IDE-regenerated resources that the compiler rewrites on every build: `DDevExtensions.res` (D_D130), `DDevExtensionsReg.res`, `ExampleCompileInterceptor.res`, `CompileInterceptorW.res`, `DDevExtUnitTests.res`, `DDevExtUnitTestsDUnitX.res`. **Why:** binary `.res` cannot be diff/merged, so each rebuild produced spurious changes that caused sync conflicts for contributors (reported by Achim Kalwa). They regenerate locally on build, so nothing is lost. — `D_D130/DDevExtensions.res`, `Installer/DDevExtensionsReg.res`, `Example/ExampleCompileInterceptor.res`, `Source/CompileInterceptorW.res`, `DDevExtUnitTests.res`, `DDevExtUnitTestsDUnitX.res`

### Fixed

- (2026-06-02) **The three "Do not store … into the DFM" options now work on the 64-bit IDE.** *Do not store the Explicit\* properties*, *…the PixelsPerInch property* and *…the TextHeight property* were greyed out under Options → Form Designer on the Win64 IDE because their `CodeRedirect` install was inert there (reported by a user who upgraded specifically for these). All three are full-replacement hooks (their replacement `DefineProperties` never calls the original), so they were switched to `InstallFullReplaceHook`/`RemoveFullReplaceHook` and the controls re-enabled on x64. Verified live on the Win64 D13 IDE: Explicit\* and TextHeight strip on save; PixelsPerInch shares the identical hook path. Builds clean Win32 + Win64 (D_D130, Release). — `Source/FormDesignerHelpers/RemoveExplicitProperty.pas`, `Source/FormDesignerHelpers/RemovePixelsPerInchProperty.pas`, `Source/FormDesignerHelpers/RemoveTextHeightProperty.pas`, `Source/FormDesignerHelpers/FrmeOptionPageFormDesigner.pas`, `Shared/Hooking.pas`, `Source/version.inc`

**Documentation:**

- (2026-06-02) **Documented that *Remove PixelsPerInch* is only observable at non-96 DPI.** Delphi streams `PixelsPerInch` only when the design DPI differs from 96 (`PixelsPerInch <> USER_DEFAULT_SCREEN_DPI` in `TDataModule`/`TCustomForm.DefineProperties`), so at 100% scaling the IDE never emits it and the option has no visible effect — it only does work on a scaled/high-DPI design display. **Why:** prevents the false "the option is broken" conclusion when no `PixelsPerInch` line appears at 96 DPI. — `Help.md`

## [3.19.9] - 2026-05-30

Addresses the 96 Low-severity findings from the UI workflow audit across the
feature modules. Builds clean on Win32 and Win64 (D_D130, Release). Same
priorities throughout: integrity (no wrong results / corrupt state), reliability
(no unhandled exceptions, use-after-free or silent failures), performance
(scanning stays single-pass). Substantive items were fixed; cosmetic items, or
ones already resolved by earlier refactors, or where a fix would be a large
speculative rewrite, are recorded as documented notes at the end.

### Changed

- (2026-05-30) **Renamed the test project `DfmParserTests` → `DDevExtUnitTests`** (folder, both `.dpr`/`.dproj` variants — the plain console runner and the DUnitX suite — `.res`/`.ini`/`.eof`, program declarations and all internal project references). The product-level name reflects that this is the umbrella unit-test suite; individual test units keep their feature names (`TestDfmParser`, `TestDfmParserDUnitX`), so future analyzer tests slot in as `TestCodeQuality`, etc. Untracked the rebuilt `.exe` artifacts and added a scoped `.gitignore` (`*.exe`). Both projects build clean (Win64, Release) and the suite still passes 31/31. **Why:** the DFM-specific name would mislead once analyzer coverage is added (see `UnitTestCoverage-Plan.md`). — `DDevExtUnitTests/` (was `DfmParserTests/`), `.claude/settings.local.json`
- (2026-05-30) **Added `DelphiLexer` unit tests** (`TestDelphiLexer.pas`, 9 cases / 24 assertions) covering token classification (keywords vs identifiers, int/float/hex/string literals, multi-char operators, brackets, comments, directives) and the `Line` 0-based / `Column` 1-based contract. Guards two v3.19.9 behaviours: bracket tokenisation behind the magic-number bracket-depth fix, and the analyzer navigation line/column base. The lexer underpins every analyzer and the DFM parser, so this is the highest-leverage coverage. Suite now passes 55 (31 DFM + 24 lexer). Build artifacts (`.exe`/`.dll`/`.dcu`…) are no longer tracked — repo `.gitignore` enforces it. The coverage roadmap was expanded and renamed `AnalyzerTestCoverage-Plan.md` → `UnitTestCoverage-Plan.md`. — `DDevExtUnitTests/TestDelphiLexer.pas`, `DDevExtUnitTests/DDevExtUnitTests.dpr`, `UnitTestCoverage-Plan.md`, `.gitignore`
- (2026-05-30) **Completed Tier 1 unit-test coverage** — added `TestDelphiExpr.pas` (6 cases / 21 assertions: literal/binary nodes, int↔float coercion, unary minus, float div-by-zero error path, relational/boolean operators, end-to-end `TExpressionParser.Parse` precedence), `TestDelphiParserContainers.pas` (5 cases / 24 assertions: THashtable case-sensitivity + ownership-aware removal, TIntegerList, TStringDictionary, TStringCollection) and `TestDelphiPreproc.pas` (4 cases / 10 assertions: `$IFDEF`/`$IFNDEF`/`$ELSE`/nested blocks, in-source `$DEFINE`/`$UNDEF`, `Define`/`Undefine` state). The test project now declares the same Delphi-10.2+ `COMPILERx_UP` symbols as the main projects (Base-config `DCC_Define`) so the Shared units compile their modern paths. Suite passes 110 assertions (31 DFM + 24 lexer + 24 containers + 21 expr + 10 preproc) on Win32 and Win64. — `DDevExtUnitTests/TestDelphiExpr.pas`, `DDevExtUnitTests/TestDelphiParserContainers.pas`, `DDevExtUnitTests/TestDelphiPreproc.pas`, `DDevExtUnitTests/DDevExtUnitTests.dpr`, `DDevExtUnitTests/DDevExtUnitTests.dproj`, `UnitTestCoverage-Plan.md`
- (2026-05-30) **Added Tier 2 `UnitMetrics` tests** (`TestUnitMetrics.pas`, 4 cases) covering base/branch (`if`/`while`/`for`)/case-label cyclomatic complexity and LOC with comment-line exclusion (via a temp-file fixture, since the public API takes a file name). Suite now passes 114 assertions. The other Tier 2 candidates (`ProjectSettingsData`, `CtrlUtils`, `UsesClauseManager`, `DependencyViewer`) were attempted and found to need core extraction to be console-testable — `ProjectSettingsData` `uses ToolsAPI` directly and `CtrlUtils.TListViewSort.Compare` needs a windowed `TListView` — so they were folded into the Tier 3 extraction roadmap (no production change; trial seams were reverted). — `DDevExtUnitTests/TestUnitMetrics.pas`, `DDevExtUnitTests/DDevExtUnitTests.dpr`, `DDevExtUnitTests/DDevExtUnitTests.dproj`, `UnitTestCoverage-Plan.md`

### Fixed

- (2026-05-30) **Option-page frames no longer trust the framework blindly.** `SetUserData` now validates the cast (`is` test, nil on mismatch) and `LoadData`/`SaveData` early-exit when the config is not assigned, in Compile Backup, Compiler Enhancements and File Cleaner — a wrong/nil `UserData` can no longer AV or raise `EInvalidCast` during page setup. — `FrmeOptionPageCompileBackup.pas`, `FrmeOptionPageCompilerEnhancements.pas`, `FrmeOptionPageFileCleaner.pas`
- (2026-05-30) **`AfterCompile` style-check wrapped in try/except** so a checker/parse failure can no longer escape into the IDE's post-compile notifier pipeline. — `CompileProgress.pas`
- (2026-05-30) **Native progress label** no longer dereferences a nil `FProgressBar` when `SetMaxFiles` left it unset (`FMaxFiles <= 0`). — `NativeProgressForm.pas`
- (2026-05-30) **Debugger step-into-skip** validates the dcc32 module handle and both exports, uses `GetModuleHandle` instead of leaking a `LoadLibrary` handle, and only installs the `FindSourceLine` redirect once the byte-signature match and dependency thunks resolved (otherwise the hook could call nil). — `DbgStepIntoSkip.pas`
- (2026-05-30) **Dependency Viewer close-during-scan** guarded with an `FScanning` re-entrancy/close veto (`ScannerProgress` pumps the message queue). — `FrmDependencyViewer.pas`
- (2026-05-30) **Keybindings `SetActive`** uses `Supports(BorlandIDEServices, IOTAKeyboardServices)` instead of a hard `as` cast, so the destructor-time disable cannot raise `EIntfCastError` during (Win64) shutdown. — `FrmeOptionPageKeybindings.pas`
- (2026-05-30) **IDE Path Sorter** singleton creates into a local and only assigns the global after a successful constructor (a `FormCreate` exception no longer leaves a dangling non-nil instance), and `Create Backup` uses `InputQuery` so Cancel no longer creates a backup. — `FrmLibraryPathSorter.pas`
- (2026-05-30) **Project Settings**: `Set Versioninfo` enable test guards `GetActiveProject <> nil` before `GetPersonality`; the settings submenu guards `Items[Count-1]`; the Versioninfo dialog wraps `LoadFromIconFile` in try/except and replaces an `Assert`-only control lookup with a release-safe runtime guard. — `ProjectSettings.pas`, `FrmProjectSettingsSetVersioninfo.pas`
- (2026-05-30) **Unused Unit Detector** unload closes any open detector form (new `CloseInstance`) and frees the plugin under an `Assigned` guard, so a stale form cannot reference freed plugin state. — `UnusedUnitDetector.pas`, `FrmUnusedUnitDetector.pas`
- (2026-05-30) **External Mod Monitor**: toggling `Active` in the options page now syncs the live watch set (`ApplyActiveState` — clears watches + tray icon on disable, scans open projects on enable) instead of only flipping the flag; the project-group branch now watches each member project; `ProcessNotifications` validates every `FILE_NOTIFY_INFORMATION` record stays within the 4 KB buffer before `Move` (truncated final record can no longer read out of bounds). — `ExternalModMonitor.pas`, `FrmeOptionPageExternalModMonitor.pas`, `FileWatcher.pas`
- (2026-05-30) **TODO Aggregator** clipboard copy wrapped in try/except (transient clipboard lock no longer surfaces a raw `EClipboardException`). — `FrmTodoAggregator.pas`
- (2026-05-30) **`Application.MainForm` nil-guarded** before `FindComponent('mnuFormatSource')` in the DSU source-formatter-hotkey setter. — `FrmeOptionPageDSUFeatures.pas`
- (2026-05-30) **Core**: `TPluginConfig` legacy-migration and `ComponentSelector` registry load/save no longer swallow exceptions silently (logged via `OutputDebugString`; the registry paths never re-raise out of `Destroy`); `InitAppDataDirectory` checks `ForceDirectories` and falls back beside the executable; `DeletePackageComponents` asserts list-count parity after `Pack`. — `PluginConfig.pas`, `ComponentSelector.pas`, `Main.pas`, `ComponentManager.pas`
- (2026-05-30) **`StartParameterUpdate`** guards the dead `FActionCustomize` dereference so re-wiring the (currently commented-out) action cannot AV. — `StartParameterManagerReg.pas`

- (2026-05-30) **Code Quality Analyzer**: the `AllowMagicInArrayIndex` exemption now tracks bracket-nesting depth, so any literal inside `[ ... ]` (e.g. `A[ I + 5 ]`) is treated as an array index, not just the token directly after `[`. The unimplemented memory-leak check defaults off and its option-page controls are disabled so it cannot advertise a check that does nothing. Line/Column base documented. — `CodeQualityAnalyzer.pas`, `FrmeOptionPageCodeQuality.pas`
- (2026-05-30) **Code Style navigation** clamps the caret column to a minimum of 1 (`Max(1, Column)`) so synthetic `Column 0` violations still position sensibly. — `FrmCodeStyleChecker.pas`
- (2026-05-30) **Component Selector** best-fit selection uses the **absolute** length difference, so it no longer always biases toward the shortest entry. — `ComponentSelector.pas`
- (2026-05-30) **Dependency Viewer** reports a consistent cycle "unit count" (distinct units = `Length(Steps) - 1`) across the listbox, CSV and TXT exports, and the `dot.exe` PATH search skips empty entries and strips surrounding quotes. — `FrmDependencyViewer.pas`
- (2026-05-30) **Empty Event Handler Detector** records the declaration line from the `procedure`/`function` keyword token, so navigation lands on the declaration's first line even when the name wraps. — `EmptyEventHandlerDetector.pas`
- (2026-05-30) **Unreachable Code** preview ellipsis is now driven by a real truncation flag (50-char cap hit with more non-EOL content) rather than the post-trim length. — `UnreachableCodeDetector.pas`
- (2026-05-30) **TODO Aggregator** priority sort maps High/Normal/Low to integer ranks (unknown values rank last) and compares numerically; the `Column` field doc corrected to 1-based. — `FrmTodoAggregator.pas`, `TodoAggregator.pas`
- (2026-05-30) **Old Palette** only calls `LoadComponentBitmap` when `GetClass(Item.Name) <> nil`, otherwise goes straight to the default-image path. — `OldPalette.pas`
- (2026-05-30) **File Cleaner** uses Unicode-safe `LowerCase` for the saved-file extension instead of the legacy `AnsiLowerCase` round-trip; the destructor stops processing (`Active := False`) before freeing the notifier (`FreeAndNil`). — `FrmeOptionPageFileCleaner.pas`
- (2026-05-30) **File Selector** default filter-field index uses an intention-revealing constant instead of an unrelated image-list constant; stray double semicolon removed. — `FrmFileSelector.pas`
- (2026-05-30) **Uses Clause Manager** Apply/Move verify the active editor's `FileName` still equals the analysed file before rewriting, and `ScanUnit` logs (rather than silently swallows) a file-load failure. — `FrmUsesClauseManager.pas`, `UsesClauseManager.pas`
- (2026-05-30) **Focus Editor** (Editor variant) keeps scanning the remaining `TEditWindow` forms when an edit window has no focusable `Editor` child, only stopping after a successful `SetFocus`. — `Editor\FocusEditor.pas`
- (2026-05-30) **Excel export** progress uses `Int64(i) * 100` to avoid integer overflow on very large lists. — `FrmExcelExport.pas`
- (2026-05-30) **CSV exports** now RFC 4180-escape embedded double-quotes (Code Quality, Dead Code, DFM/PAS Consistency, Empty Event Handler, Unused Unit). — `FrmCodeQualityAnalyzer.pas`, `FrmDeadCodeDetector.pas`, `FrmDfmPasConsistency.pas`, `FrmEmptyEventHandlerDetector.pas`, `FrmUnusedUnitDetector.pas`

- (2026-05-30) **Silently-failing hooks now log** when an install fails: Focus Editor (LoadDesktop symbol unresolved), Form Designer `ReplaceVmtField`, and the DSU structure-view `SetFocus` empty `except`. — `FocusEditor\FocusEditor.pas`, `LabelMarginHelper.pas`, `StrucViewSearch.pas`
- (2026-05-30) **Reload-hook exception** passes the actual exception object (and logs) instead of `nil` to the application handler. — `FrmReloadFiles.pas`
- (2026-05-30) **IDE menu handler** re-resolves the Project menu each `ActionUpdate` tick rather than trusting a cached `TMenuItem` that the IDE may have freed during a personality switch. — `IDEMenuHandler.pas`
- (2026-05-30) **Options URL label** shows a message when the link cannot be opened instead of silently greying itself out. — `Shared\IDE\Options\FrmOptions.pas`
- (2026-05-30) **Stray debug `Write;`** removed from the Project-Settings `CopyTo` option loop; `UpdateExceptWarnings` uses an inline `for var iI` loop counter per GITLAK. — `ProjectSettingsData.pas`, `FrmeOptionPageCompilerEnhancements.pas`
- (2026-05-30) **IDE Path Sorter** dead `Item.Data` tag removed (Restore/Delete resolve by index). — `FrmLibraryPathSorter.pas`

- (2026-05-30) **Extension DLL version resource corrected to 3.19.9.** `DDevExtensionsD130.dll` / `…x64.dll` had reported FileVersion/ProductVersion `2.87` because the `.dpr` links a pre-compiled `{$R ..\Version.res}` that Delphi does not regenerate from `Version.rc` during a normal `.dproj` build — so every prior `version.h`/`.dproj` bump bypassed the DLL's own version resource (the user-facing splash was always correct, sourced from `version.inc`). Recompiled `Version.res` with `brcc32` (`Version.rc` `#include`s `version.h` = 3.19.9) and rebuilt; the DLLs now report FileVersion 3.19.9. **Note for future releases:** `brcc32 Version.rc` must be part of the version-bump routine, otherwise the DLL resource silently lags. — `Code/DDevExtensions/Version.res`, `Code/DDevExtensions/version.h`, `Code/DDevExtensions/Version.rc`

**Documented (no code change):**

The following Low findings were left as-is with a rationale rather than changed,
because the behaviour is acceptable, already mitigated, or a fix would be a large
speculative rewrite: Code Style / Empty-Event-Handler / DFM-Consistency popup
`OnPopup` enable-state and export-honours-selection (minor UX); UnitMetrics `+100`
over-allocation and `SetAskCompileFromDiffProject` field-only setter
(Compile Progress); Component Selector `with`-over-`TListBox` and packed-record
registry persistence; DFM/PAS sort-column magic indices, dead `ExtractFormClassName`
and substring collection-depth heuristic; Editor `btnDiff` index-vs-module race
(modal, low likelihood); Focus Editor / Old Palette hardcoded IDE child names;
File Cleaner DFM `Visible=False` legacy compiler gate; IDE-menu dead build-config
stub; Keybindings `Ctrl+Left/Right` ASCII-identifier assumption; Library Path
Sorter `'Build'` caption-substring menu insertion; Old Palette / Uses Clause
Manager `NativeInt` tag round-trips (correct on Win64) and the unused highlight
marker; Unit Selector `IsDelphiNetPersonality` dead branch; Unreachable Code
`Pos('implementation')` whole-word edge and per-config/implicit project defines;
Start Parameter Manager `TProjectParameters` dual lifetime; Start-Parameter-Team
`DoModuleRenamed` dead hook; and the intentional Win64 `UninstallHooks` swallow
(attribution tracked by its existing TODO). The Start-Parameter-Team `StrLComp`
length bug and the Form-Designer master-checkbox gating noted in the audit were
already resolved by earlier refactors.

## [3.18.8] - 2026-05-30

Addresses the 145 Medium-severity findings from the UI workflow audit across 32
feature modules. Builds clean on Win32 and Win64 (D_D130, Release). Priorities
throughout: integrity (no wrong results / corrupt state), reliability (no
unhandled exceptions, use-after-free or silent failures), performance (scanning
remains single-pass). A small number of findings were deliberately scoped to a
documented note rather than a code change (see end) where a fix would have been a
large speculative rewrite or the issue was already mitigated by existing gating.

### Changed

- (2026-05-30) Version bumped 3.17.7 → 3.18.8 (`MinorVer` 17→18, `Release` 7→8, `FileVersion` `3.18.8.x`, `ProductVersion` 3.18) across `version.inc`, `version.h`, all six `D_Dxxx/DDevExtensions.dproj` and `Installer/DDevExtensionsReg.dproj`.
- (2026-05-30) **Fully-qualified all RTL/VCL unit-scope names in uses clauses** across every `.pas` under `Code/DDevExtensions/Source` (93 files, 921 entries): `Windows`→`Winapi.Windows`, `Classes`→`System.Classes`, `Forms`→`Vcl.Forms`, `Registry`→`System.Win.Registry`, `XMLDoc`→`Xml.XMLDoc`, etc. Project, IDE/ToolsAPI and third-party (JVCL) units are left unprefixed. Short unit qualifiers used in code were then reviewed: redundant ones were dropped to bare names (`LoadBitmap`, `FinalizePackage`), while genuine disambiguations were kept fully qualified (`Vcl.ComCtrls.dsGradient`/`Vcl.ExtCtrls.dsGradient`, `Vcl.ComCtrls.TListView`, `Winapi.Windows.SetFocus`/`FindClose`, `System.AnsiStrings.StrLIComp`, `System.TypInfo.GetPropInfo`). Builds clean on Win32 and Win64. — all Source units
- (2026-05-30) DocInsight XML documentation updated for the members changed in this work: the new `FScanning` / `FBusy` fields are documented, and `TKeybindings.ToggleSection` (new `GoToImplementation` param) and `TKeybindings.FindDeclaration` (now a `Boolean` function) have updated `<param>`/`<returns>`. — `FrmCodeStyleChecker.pas`, `FrmDeadCodeDetector.pas`, `FrmTodoAggregator.pas`, `FrmUnreachableCodeDetector.pas`, `FrmUnusedUnitDetector.pas`, `FrmUsesClauseManager.pas`, `FrmeOptionPageKeybindings.pas`

### Fixed

- (2026-05-30) **Project scans no longer abort on one bad file.** The per-module loops in the Code Quality, Code Style, Empty-Event-Handler, Dead Code, DFM/PAS Consistency, Dependency Viewer and Unused Unit scanners now isolate each module in try/except (and the engines guard `LoadFromFile`), so a single locked/unreadable/malformed unit is skipped instead of aborting the whole project scan. Code Quality also surfaces a skipped-file count. — `CodeQualityAnalyzer.pas`, `FrmCodeQualityAnalyzer.pas`, `CodeStyleChecker.pas`, `FrmEmptyEventHandlerDetector.pas`, `DeadCodeDetector.pas`, `DfmPasConsistency`/`FrmDfmPasConsistency.pas`, `DependencyViewer.pas`, `UnusedUnitDetector.pas`
- (2026-05-30) **`EditViews[0]` / `OpenModule` navigation hardened.** Open-file/double-click handlers across Code Quality, Code Style, Dead Code, Unreachable Code and Build Statistics now check `FileExists`, wrap `OpenModule` in try/except, guard `EditViewCount > 0`, and report "could not open" / "no source editor" instead of doing nothing or AV-ing. — `FrmCodeQualityAnalyzer.pas`, `FrmCodeStyleChecker.pas`, `FrmDeadCodeDetector.pas`, `FrmUnreachableCodeDetector.pas`, `FrmBuildStatistics.pas`
- (2026-05-30) **Close-during-scan use-after-free** guarded in Dead Code and Unreachable Code (re-entrancy/`FScanning` veto), matching the v3.17.7 fix to the other scanners. — `FrmDeadCodeDetector.pas`, `FrmUnreachableCodeDetector.pas`
- (2026-05-30) **CSV/file exports guarded.** Export handlers (Code Style, Unreachable Code, Dependency Viewer circular/violations) wrap `SaveToFile` in try/except; Code Style now escapes CSV fields (RFC 4180). — `FrmCodeStyleChecker.pas`, `FrmUnreachableCodeDetector.pas`, `FrmDependencyViewer.pas`
- (2026-05-30) **Excel export rewritten** to wrap all OLE automation in try/except, address cells by numeric `Cells[r,c]` (fixes >26-column corruption), and never orphan a hidden Excel process on failure. — `FrmExcelExport.pas`
- (2026-05-30) **Unguarded file IO surfaced** with friendly messages instead of raw exceptions: Compiler-Backup save, Start Parameter `.params` create/open, Start-Parameter-Team `.dproj` rewrite, IDE Path Sorter registry write (with resync), File Cleaner deletions (isolated from the IDE save pipeline). — `FrmeOptionPageCompileBackup.pas`, `StartParameterCtrl.pas`, `FrmeOptionPageStartParameterTeam.pas`, `FrmLibraryPathSorter.pas`, `FrmeOptionPageFileCleaner.pas`
- (2026-05-30) **ToolsAPI / nil dereferences guarded** per the GITLAK nil-check rule: Splash services, Component Selector construction/hotkey/click, Old Palette (`MainForm`/`GetComponentPalette`), DSU structure-view action and project-tree `OnGetText`, Editor reload, Reload "Show in Explorer", Project Settings `ProjectDestroying`/`ActionExecute`, Start Parameter `GetActiveParams`/`DoPopup`, Start-Parameter-Team `FileNotification`, External Mod Monitor config casts and per-editor inspection, Keybindings `EditPosition`. — multiple units
- (2026-05-30) **Win64 teardown safety:** Build-Statistics, Dead Code and IDE-menu-handler menu items are detached from their parent before being freed (avoids double-free during IDE teardown); Compile-Active project-restore moved into a `finally`; Start-Parameter-Team destructor disables before freeing notifiers. — `CompileProgress.pas`, `DeadCodeDetector.pas`, `IDEMenuHandler.pas`, `FrmeOptionPageStartParameterTeam.pas`
- (2026-05-30) **Silently-swallowed exceptions now logged** (`OutputDebugString`) rather than discarded: Component Manager registration, Compile-Backup write, DSU background-parsing probe, Reload `CanReloadFile`, Project-Settings option capture, TODO/External-Mod-Monitor file handling, IDE-Path-Sorter owner-draw, Start-Parameter `WMSetFocus` bare except removed. — multiple units

- (2026-05-30) **Code Quality Analyzer**: `const` parameter modifiers no longer mistaken for a const section (paren-depth tracking); hardcoded-string detection decodes `''`/skips `#nn` tokens; nil-Plugin guard; the nested-`except` mis-analysis was already resolved by the v3.17.7 block-stack rewrite. — `CodeQualityAnalyzer.pas`
- (2026-05-30) **Dead Code Detector**: reference matching now scopes unit/private/protected symbols to their own file (the previous identical if/else branches marked any same-named identifier as a use, masking dead code). — `DeadCodeDetector.pas`
- (2026-05-30) **Empty Event Handler Detector**: requires a `Sender` parameter (cuts false positives on methods merely ending in a common word) and counts statements at any nesting depth (no longer reports handlers whose work is in a nested block). — `EmptyEventHandlerDetector.pas`
- (2026-05-30) **Uses Clause Manager**: priority match compares unqualified leaf names (dotted vs bare), and Apply never auto-moves units the analyser could not classify. — `UsesClauseManager.pas`, `FrmUsesClauseManager.pas`
- (2026-05-30) **CtrlUtils list sort**: ragged rows (items with fewer subitems) treat a missing subitem as empty rather than returning "equal" and corrupting the order. — `CtrlUtils.pas`
- (2026-05-30) **Keybindings**: the Section-Toggle Up/Down shortcuts now go to interface / implementation respectively (were identical); target row clamped to the buffer. — `FrmeOptionPageKeybindings.pas`
- (2026-05-30) **Dependency Viewer**: cycle highlighting no longer mutates node captions (relies on custom draw), per-layer pattern lists freed on dialog close, layer-name input trimmed and `=`/`,` rejected (protects the config round-trip), and the shared export dialog title is reset. — `FrmDependencyViewer.pas`, `FrmLayerConfig.pas`
- (2026-05-30) **DFM/PAS Consistency**: replaced a dangling-`PChar`-in-`Item.Data` with a hidden subitem, restored the summary on returning to the "All" filter, and guard empty filename / unknown line on navigate. — `FrmDfmPasConsistency.pas`, `DfmPasConsistency.pas`
- (2026-05-30) **Unreachable Code / Old Palette / Compile-Progress** logic tidy-ups (sort-safe selection clear, dead editor-context branch removed, `Boolean(Variant)` replaced with a value comparison, switch-project combo ordering). — `FrmDeadCodeDetector.pas`, `OldPalette.pas`, `CompileProgress.pas`, `FrmSwitchToModuleProject.pas`
- (2026-05-30) **IDE Path Sorter** Apply verification compares actual path content element-by-element (was semicolon-count only). — `FrmLibraryPathSorter.pas`

- (2026-05-30) Win64-inert features now disable their controls or are explicitly gated with a comment: Compile Backup option page, DSU editor-double-click zoom signature, IDE-internal parser-thread offset, Focus Editor hook. — `FrmeOptionPageCompileBackup.pas`, `FrmeOptionPageDSUFeatures.pas`, `FocusEditor.pas`
- (2026-05-30) The experimental, unreferenced `DbgStepIntoSkip` debugger unit gated `{$IFNDEF CPUX64}` and documented as unsupported/inactive. — `DbgStepIntoSkip.pas`
- (2026-05-30) A bare English sentence inside an active-able `{$IF CompilerVersion > 37}` block (a compile time-bomb on the next compiler) replaced with `{$MESSAGE WARN}`; German placeholder exception text replaced with English. — `RemovePixelsPerInchProperty.pas`, `FrmProjectSettingsSetVersioninfo.pas`
- (2026-05-30) `with TForm.Create do try..finally Free` rewritten to a named local; `Utf8Encode(...)`→`PAnsiChar` temporary captured in a named local for Win64 safety; Code-Style rule edits and Form-Designer dependent-checkbox states persisted/synchronised correctly. — `FrmSwitchToModuleProject.pas`, `FrmFileSelector.pas`, `FrmeOptionPageCodeStyle.pas`, `FrmeOptionPageFormDesigner.pas`
- (2026-05-30) File Selector: `FParser` leak freed in the destructor; single-remaining-unit uses-clause removal no longer indexes out of bounds. — `FrmFileSelector.pas`

**Notes (findings scoped to documentation rather than a code change):**

- (2026-05-30) VirtTreeHandler `@NotSupported` accessors on Win64: already unreachable because the tree handler is creation-gated `{$IFNDEF CPUX64}`.
- (2026-05-30) External Mod Monitor: option changes still take effect on next IDE restart, and auto-refresh during a compile is unguarded on Win64 (the IDE notifier is gated off there) — both documented.
- (2026-05-30) IDE Path Sorter restore-by-list-index and construction double-load, Reload-Files window-proc restore, Project-Settings default-preset auto-assign, and the TODO multi-keyword-per-comment limit: left as-is (correct for current usage) and noted.

## [3.17.7] - 2026-05-30

Resolves the 18 confirmed High-severity findings from the UI workflow audit (the
two Project Settings pointer-truncation issues shipped in v3.17.6). All changes
build clean on both Win32 and Win64 (D_D130, Release). Priorities throughout:
integrity (no corrupt state or wrong results), reliability (no unhandled
exceptions or use-after-free), and performance (single-pass scanning preserved).

### Changed

- (2026-05-30) Version bumped 3.17.6 → 3.17.7 (`Release` 6→7, `FileVersion` `3.17.7.x`; `MinorVer`/`ProductVersion` unchanged). — `Code/DDevExtensions/Source/version.inc`, `Code/DDevExtensions/version.h`, `Code/DDevExtensions/D_D102/DDevExtensions.dproj`, `Code/DDevExtensions/D_D103/DDevExtensions.dproj`, `Code/DDevExtensions/D_D104/DDevExtensions.dproj`, `Code/DDevExtensions/D_D110/DDevExtensions.dproj`, `Code/DDevExtensions/D_D120/DDevExtensions.dproj`, `Code/DDevExtensions/D_D130/DDevExtensions.dproj`, `Code/DDevExtensions/Installer/DDevExtensionsReg.dproj`
- (2026-05-30) Added the missing `<VerInfo_Release>` element (=7) to the older project files and the Installer, which previously carried the release digit only in the `FileVersion` string. Their discrete `MajorVer`/`MinorVer`/`Release` fields now match `D_D130`. **Why:** version-info consistency across all personalities; these projects target Delphi 10.2–12 and are not built in the current Delphi 13 environment. — `Code/DDevExtensions/D_D102/DDevExtensions.dproj`, `Code/DDevExtensions/D_D103/DDevExtensions.dproj`, `Code/DDevExtensions/D_D104/DDevExtensions.dproj`, `Code/DDevExtensions/D_D110/DDevExtensions.dproj`, `Code/DDevExtensions/D_D120/DDevExtensions.dproj`, `Code/DDevExtensions/Installer/DDevExtensionsReg.dproj`

### Fixed

- (2026-05-30) **Code Quality Analyzer try/finally detector silently disarmed; non-try `end`s corrupted state.** A single `TryDepth` counter plus an `InExceptBlock` flag drove every `end`. `try/finally` never decremented the counter (so after the first one the missing-try/finally check stopped working and treated all later `Create`s as protected), and any `end` from a record/class/case/begin was mis-counted as a try-end, drifting the except state. Replaced with a structural block stack that matches each `end` to the construct it closes, tracks per-try except/finally sections, and resets at `implementation`. — `Code/DDevExtensions/Source/CodeQualityAnalyzer/CodeQualityAnalyzer.pas`
- (2026-05-30) **Code Style Checker reported a flood of bogus UnitScopePrefix violations.** The unit-scope lookahead consumed the terminating semicolon of a uses clause, which was never re-tested, so `InUsesClause` never cleared and every later identifier was checked as if still in the uses list. Re-apply the termination test to the peeked token. — `Code/DDevExtensions/Source/CodeStyleChecker/CodeStyleChecker.pas`
- (2026-05-30) **Compiler Enhancements promoted exactly the wrong warnings to errors.** The ExceptWarnings membership test was inverted (`IndexOf <> -1`), so only the codes the user listed to keep as warnings were promoted, and a special-case made an empty list promote everything. Now promotes every warning except those listed. — `Code/DDevExtensions/Source/CompilerEnhancements/FrmeOptionPageCompilerEnhancements.pas`
- (2026-05-30) **Editor "Select modified / unmodified files" menu items were labelled with each other's caption.** Swapped the two resource-string assignments in `FormCreate`. — `Code/DDevExtensions/Source/Editor/FrmReloadFiles.pas`
- (2026-05-30) **Unused Unit Detector: every unit reported the line of the `uses` keyword, and used units could be reported as unused.** Track each unit token's own start position for its line number, and scan every occurrence of a known identifier (not just the first) when deciding whether a unit is referenced. — `Code/DDevExtensions/Source/UnusedUnitDetector/UnusedUnitDetector.pas`
- (2026-05-30) **Unreachable Code Detector opened the wrong source location after sorting.** Double-click resolved the row by re-walking the items in scan order, but column sort (`AlphaSort`) reorders the rows. Resolve through the original index stored in the item's `Data` instead. — `Code/DDevExtensions/Source/UnreachableCodeDetector/FrmUnreachableCodeDetector.pas`
- (2026-05-30) **Uses Clause Manager recorded reserved words as identifiers.** `Token.Kind >= tkIdent` swept in every keyword (begin, class, if, ...), polluting the interface-vs-implementation placement analysis. Changed all six predicates to `Token.Kind = tkIdent`. — `Code/DDevExtensions/Source/UsesClauseManager/UsesClauseManager.pas`

- (2026-05-30) **Use-after-free when closing Code Style Checker, TODO Aggregator or Unused Unit Detector during a scan.** Each scan pumps the message queue, so the user could close the form while the scanner was still on the stack, freeing the form and its worker. Added an `FScanning` guard that vetoes the close (`Action := caNone`) while a scan is running. — `Code/DDevExtensions/Source/CodeStyleChecker/FrmCodeStyleChecker.pas`, `Code/DDevExtensions/Source/TodoAggregator/FrmTodoAggregator.pas`, `Code/DDevExtensions/Source/UnusedUnitDetector/FrmUnusedUnitDetector.pas`
- (2026-05-30) **Enabling Compiler Enhancements with a missing interceptor DLL threw a raw exception into the options dialog and left `FActive` inconsistent.** Wrapped (un)registration in try/except, roll `FActive` back on failure, and show a friendly message. — `Code/DDevExtensions/Source/CompilerEnhancements/FrmeOptionPageCompilerEnhancements.pas`
- (2026-05-30) **DSU Features: `FPrjMgrTree.Invalidate` dereferenced a nil tree** when the project manager form was not found (common at IDE-load when the setter first runs). Guarded with a nil check. — `Code/DDevExtensions/Source/DSUFeatures/FrmeOptionPageDSUFeatures.pas`
- (2026-05-30) **DSU Features: package-load hook blanked or AV'd the main-form caption** in its `finally` when `MainForm` was nil/hidden during early startup. Only restore the caption when it was actually changed. — `Code/DDevExtensions/Source/DSUFeatures/DSUFeatures.pas`
- (2026-05-30) **IDE Path Sorter: a failed backup save raised instead of returning False,** so the "Failed to create backup. Continue anyway?" path was unreachable. `CreateBackup` now traps the save failure, returns False, and reloads from disk to stay consistent. — `Code/DDevExtensions/Source/LibraryPathSorter/LibraryPathSorter.pas`

- (2026-05-30) **Keybindings Move-Line/Block corrupted memory on Win64.** It hand-cast `IOTAEditWriter` to a replica record with fixed 32-bit field offsets and poked IDE-internal structures. Gated the struct manipulation behind `{$IFNDEF CPUX64}`; the block move now uses only the documented `IOTAEditWriter` API on Win64 (undo grouping / persistent-block restoration degraded but safe). — `Code/DDevExtensions/Source/Keybindings/FrmeOptionPageKeybindings.pas`
- (2026-05-30) **Form Designer DFM cleaners were inert on Win64 but presented as active.** RemoveExplicit/PixelsPerInch/TextHeight install via `CodeRedirect`, a no-op on Win64. The three check boxes are now disabled with a "Not available on the 64-bit IDE" hint, and the hook installs are gated so the intent is explicit. LabelMargin (ReplaceVmtField) still works and stays enabled. — `Code/DDevExtensions/Source/FormDesignerHelpers/FrmeOptionPageFormDesigner.pas`

## [3.17.6] - 2026-05-30

### Changed

- (2026-05-30) Version bumped 3.16.5 → 3.17.6 across all version-info locations: `MinorVer` 16→17, `Release` 5→6, `FileVersion` `3.16.5.x`→`3.17.6.x`, `ProductVersion` 3.16→3.17 (build numbers preserved; stale legacy `2.5.0.584` blocks left untouched). — `Code/DDevExtensions/Source/version.inc`, `Code/DDevExtensions/version.h`, `Code/DDevExtensions/D_D102/DDevExtensions.dproj`, `Code/DDevExtensions/D_D103/DDevExtensions.dproj`, `Code/DDevExtensions/D_D104/DDevExtensions.dproj`, `Code/DDevExtensions/D_D110/DDevExtensions.dproj`, `Code/DDevExtensions/D_D120/DDevExtensions.dproj`, `Code/DDevExtensions/D_D130/DDevExtensions.dproj`, `Code/DDevExtensions/Installer/DDevExtensionsReg.dproj`

### Fixed

- (2026-05-30) **Project Settings preset menu corrupted/AV on Win64 (64-bit pointer truncation).** The dynamic **Project → Project Settings** preset submenu stored each `TProjectSetting` object pointer into `TMenuItem.Tag` via `Integer(...)`, which truncates a 64-bit address to 32 bits on the Win64 IDE host. Clicking a preset then reconstructed a corrupted pointer in `DoAssignSettingClick`, dereferenced by `Options.CopyTo` / `FGlobalSettings.IndexOf` → access violation or garbage settings applied to the active project. Changed the store-side casts to `NativeInt(...)` (`TMenuItem.Tag` is `NativeInt`); the read-side casts already read the full 64-bit `Tag`. — `Code/DDevExtensions/Source/ProjectSettings/ProjectSettings.pas`
- (2026-05-30) **Manage Configurations in-place rename corrupted/AV on Win64 (same root cause).** `DoExecute` stored the `TProjectSettingList` working lists into `lvwLocal.Tag` / `lvwGlobal.Tag` via `Integer(...)`; on Win64 the truncated pointer never matched `FSettings`, so `lvwGlobalEdited` (F2 rename) chose the wrong `Local:`/`Global:` prefix and ran the duplicate-name check (`List.FindByName`) against a bad pointer. Changed both store-side casts to `NativeInt(...)`. — `Code/DDevExtensions/Source/ProjectSettings/FrmProjectSettingManageSettings.pas`

## [3.16.5] - 2026-05-13

### Added

- (2026-05-13) **Delphi 13.1 Win64 IDE Build Support**

  **Note:** Built and tested only in the Delphi 13.1 64-bit RAD Studio personality (`bin64\bds.exe`). Earlier Delphi releases do not ship a 64-bit IDE host. The 32-bit IDE build is unchanged and remains the primary target.

  **Problem:** Delphi 13.1 introduced a 64-bit RAD Studio IDE host (`bin64\bds.exe`), but DDevExtensions was a 32-bit-only DLL. Building the same source for Win64 surfaced two classes of problems: x86 asm and 32-bit-specific hooking primitives that don't compile on Win64, and a deterministic AV at `rtl370.bpl + 0x19AC54` during "Checking project dependencies..." whenever the plug-in's multi-interface IDE notifier was registered with the 64-bit IDE.

  **Root cause of the rtl370 AV:** `TIDENotifier` exposes `IOTAIDENotifier`, `IOTAIDENotifier50` and `IOTAIDENotifier80` with overloaded `BeforeCompile` / `AfterCompile` signatures. The Win64 ABI mishandles dispatch through this multi-interface vtable layout once registered via `(BorlandIDEServices as IOTAServices).AddNotifier`. The AV is deterministic, reads `$FFFFFFFFFFFFFFFF`, and reproduces regardless of whether any handlers are attached.

  **Central fix:** Gated `AddNotifier` / `RemoveNotifier` inside `TIDENotifier.Create` and `TIDENotifier.Destroy` with `{$IFNDEF CPUX64}`. The notifier object is still constructed on Win64 so call-sites holding typed fields don't get nil derefs; it simply never receives compile / file callbacks. This single change neutralises every TIDENotifier descendant for Win64 in one place.

  **Changes Made:**
  1. `Shared/IDE/IDENotifiers.pas`: Gated the `AddNotifier` / `RemoveNotifier` calls in `TIDENotifier.Create` and `TIDENotifier.Destroy` with `{$IFNDEF CPUX64}`. Constructor/destructor are still entered; only the IDE-side registration is skipped. DocInsight remarks explain the AV bisection and offset for future maintainers.
  2. `Code/DDevExtensions/D_D130/DDevExtensions.dpr`: Added `{$IFDEF WIN64} {$LIBSUFFIX 'D130x64'} {$ELSE} {$LIBSUFFIX 'D130'} {$ENDIF}` so the same `.dpr` produces `DDevExtensionsD130.dll` for Win32 and `DDevExtensionsD130x64.dll` for Win64. Wrapped the `DoneWizard` exception-path `MessageBox` call in `{$IFNDEF CPUX64}` so a dependent-BPL teardown AV (e.g. ElevateDB's `edbrun240rsdelphiwin6413.bpl`) bubbling up to our outer try/except doesn't surface as a misleading "DDevExtensions - EAccessViolation" dialog at Win64 IDE shutdown — the IDE is exiting anyway and its native JIT handler still gets to show its own dialog if it wants to.
  3. `Code/DDevExtensions/D_D130/DDevExtensions.dproj`: Added a `Cfg_1_Win64` PropertyGroup so the project builds for the Win64 platform. Debug-info settings were intentionally NOT added — earlier experiments enabling `DCC_DebugInformation`, `DCC_LocalDebugSymbols`, `DCC_SymbolReferenceInfo`, `DCC_MapFile`, `DCC_GenerateStackFrames` in the Win64 config triggered a catastrophic startup dialog cascade and were reverted.
  4. **`{$IFDEF WIN64} delayed {$ENDIF}` on ~40 BPL imports** across 14 files. Win64 IDE BPLs export a different subset of debugger / project-process symbols than Win32 (e.g. `@Debug@TProcess@stopOnFirstAddr`, `@Debug@TDebugger@Run`), so static binding crashes the DLL with "Entry Point Not Found" before any of our code runs. The `delayed` modifier on Win64 only — not on Win32 — was the lesson learned from v3.16.4: carpet-bombing `delayed` on every platform breaks the Win32 RAD Studio personality. Files touched include the editor, structure pane, compile interceptor, debugger integration and project-manager helpers.
  5. `Shared/Hooking.pas`: Split `RedirectOrgCall` into separate `{$IFDEF CPUX64}` / `{$IFDEF CPUX86}` function bodies so Win64 returns `nil` silently instead of raising "not supported in x64 mode, yet" during InitWizard. `CodeRedirect` similarly gated as a Win64 no-op. 5-byte JMP-rel32 hook installation is not portable to x64 and the features that need it are stubbed out on Win64 anyway.
  6. `Code/DDevExtensions/Source/CompileProgress/CompileProgress.pas`: `HookedProjectGroupCompileActive` split into a CPUX86 asm version and a Pascal Win64 fallback.
  7. `Code/DDevExtensions/Source/Editor/DocModuleHandler.pas`: Entire implementation gated CPUX86; Win64 receives empty stubs for all interface methods.
  8. `Code/DDevExtensions/Source/DSUFeatures/DisableAlphaSortClassCompletion.pas`: Entire implementation gated CPUX86; Win64 no-op stub.
  9. `Code/DDevExtensions/Source/DSUFeatures/FrmeOptionPageDSUFeatures.pas`: `SetShowFileProjectInPrjMgr` body gated `{$IFNDEF CPUX64}`.
  10. `Code/DDevExtensions/Source/DSUFeatures/StrucViewSearch.pas`: `TIDEVirtualTreeHandler` creation gated `{$IFNDEF CPUX64}` together with its `LTree` var.
  11. `Code/DDevExtensions/Source/VirtTreeHandler.pas`: `InitMethods` no longer raises on TreeImport failure on Win64; "FTextGetter." Not Supported errors no longer fire when loading a project in the Win64 IDE.
  12. `CompileInterceptor/Source/CompilerHooks.pas`: `InitCompileInterceptor` early-exits on Win64 before the pointer-arithmetic `SetPascalComInOut` patch.
  13. `CompileInterceptor/Source/InterceptLoader.pas`: Bitness-aware DLL name — loads `CompileInterceptorWx64.dll` on Win64, `CompileInterceptorW.dll` on Win32.
  14. `Code/DDevExtensions/Installer/Main.pas`: Added `ekDelphi130x64` enum, extended `TEnvData` with `ExpertsSubKey` (`'Experts'` vs `'Experts x64'`), `HostExeRelPath` (`bin\bds.exe` vs `bin64\bds.exe`) and `CompInterceptorDll` (per-bitness DLL name). Detection logic locates both 32-bit and 64-bit IDE hosts under the shared `Embarcadero\BDS\37.0` registry root. Full DocInsight XML documentation applied (unit had zero coverage previously).
  15. `Shared/ImportHooking.pas`, `Shared/PascalParser/DelphiParserContainers.pas`, `Code/DDevExtensions/Source/FileSelector/FrmFileSelector.pas`: `Items[Index: Integer]` accessors widened to `NativeInt` to silence W1075 on Win64.
  16. `Code/DDevExtensions/Source/CompileProgress/CompilerClearOtherStates.pas`: `MemCounters` var wrapped `{$IFNDEF CPUX64}`.
  17. Version bumped: `Source/version.inc`, `version.h`, all six `D_Dxxx/DDevExtensions.dproj` files, and `Installer/DDevExtensionsReg.dproj` → 3.16.5.

  **Win64 shutdown stability (cascade of "Delphi 13 (64-bit)" AV dialogs):**

  After the build-time AV was fixed, the 64-bit IDE produced a cascade of identical "Delphi 13 (64-bit)" Access Violation dialogs at shutdown — one per per-feature unloader, plus a "Runtime error 231" finaliser failure. Bisection via the diagnostic log (item 18 below) identified two root causes in the `CompileProgress` teardown chain:

  - **`TCompileProgress.Create` registered the compile-interceptor service inside `{$IFNDEF CPUX64}` but `TCompileProgress.Destroy` called `UnregisterInterceptor` unconditionally.** On Win64 `FCompileInterceptorId` was therefore the default `0`, and `GetCompileInterceptorServices.UnregisterInterceptor(0)` walked a non-existent registration slot → deterministic AV in `rtl370.bpl + 0x1C1DFE` reading `$FFFFFFFFFFFFFFFF`. Gated symmetrically with the register call so both ends are Win64-skipped.
  - **`TNativeProgressForm.Destroy` called three property setters (`StatusOverwrite := ''`, `FilesCompiled := 0`, `MaxFiles := 0`) that all route through `GetForm` → `ProgressFormP^`, a dereferenced Pascal pointer to coreide_bpl's `@Comprgrs@ProgressForm` global.** On Win64 shutdown coreide_bpl is being torn down so the dereferenced TForm pointer is dead, and `Form.FindComponent` AVs at the same `rtl370.bpl + 0x1C1DFE` offset. The setters only existed to tidy the IDE's progress UI; on shutdown there is no UI to tidy. Skipped on Win64.

  Per-step `try/except` wrappers were also added around the remaining cleanup operations in both destructors as defensive belt-and-braces (any future BPL-teardown race in Win64 shutdown will be caught, logged and swallowed individually rather than aborting the whole destructor).

  **Changes Made (continued):**

  18. `Code/DDevExtensions/Source/Main.pas`: Added a Win64-only diagnostic infrastructure: `WriteWin64ShutdownLine` writes to `%APPDATA%\DDevExtensions\Win64Shutdown.log` and emits via `OutputDebugString`; public helpers `LogWin64UnloadFailure(LoaderKind, Index, E)` and `LogWin64UnloadStep(StepName, E)` let `UninstallHooks` and individual feature destructors attribute teardown failures. `UninstallHooks`' `LateLoader` / `ExpertLoader` unload loops swap `Application.HandleException(Application)` for `LogWin64UnloadFailure` on Win64 so failures log silently instead of spawning one IDE-owned AV dialog per loop iteration. Every operation in the diagnostic path is itself wrapped in `try/except` because we are already on the exception path during process teardown.
  19. `Code/DDevExtensions/Source/CompileProgress/CompileProgress.pas`: `TCompileProgress.Destroy` gates `UnregisterInterceptor` on `{$IFNDEF CPUX64}` to match the register call in `Create`. On Win64 the destructor body is replaced by per-step `try/except` blocks that log via `LogWin64UnloadStep` so any future teardown fault is attributed precisely without aborting the rest of the destructor.
  20. `Code/DDevExtensions/Source/CompileProgress/NativeProgressForm.pas`: `TNativeProgressForm.Destroy` skips the three `GetForm`-routing setters on Win64 (`StatusOverwrite`, `FilesCompiled`, `MaxFiles`) and wraps the remaining steps in per-step `try/except` with `LogWin64UnloadStep` diagnostics. `Main` added to the implementation `uses` clause on Win64 for the logger.

  **Features inactive on the Win64 IDE host:** Compile Progress hook, Document Module handler, Disable Alphasort Class Completion, Show File Project In Project Manager, Structure View Search filter, all compile / file-notification subscribers (since `TIDENotifier` no longer registers), Compile Interceptor's input-handle redirect, and any callers that depended on `RedirectOrgCall` / `CodeRedirect`. The 32-bit IDE keeps the full feature set unchanged.

  **Diagnostic log:** On Win64 only, any uncaught exception during plug-in teardown is appended as a single line to `%APPDATA%\DDevExtensions\Win64Shutdown.log` (and emitted via `OutputDebugString` for live capture in DebugView / DebugView++). A clean shutdown leaves the log unchanged. Format: `<timestamp>  DDevExtensions[Win64]: <kind>[<idx>] unload threw <ExceptionClass>: <Message>` or `<timestamp>  DDevExtensions[Win64]: step <StepName> threw <ExceptionClass>: <Message>`.

  **Files Modified:** `Shared/IDE/IDENotifiers.pas`, `Shared/Hooking.pas`, `Shared/ImportHooking.pas`, `Shared/PascalParser/DelphiParserContainers.pas`, `Code/DDevExtensions/D_D130/DDevExtensions.dpr`, `Code/DDevExtensions/D_D130/DDevExtensions.dproj`, `Code/DDevExtensions/Source/Main.pas`, `Code/DDevExtensions/Source/CompileProgress/CompileProgress.pas`, `Code/DDevExtensions/Source/CompileProgress/NativeProgressForm.pas`, `Code/DDevExtensions/Source/CompileProgress/CompilerClearOtherStates.pas`, `Code/DDevExtensions/Source/Editor/DocModuleHandler.pas`, `Code/DDevExtensions/Source/DSUFeatures/DisableAlphaSortClassCompletion.pas`, `Code/DDevExtensions/Source/DSUFeatures/FrmeOptionPageDSUFeatures.pas`, `Code/DDevExtensions/Source/DSUFeatures/StrucViewSearch.pas`, `Code/DDevExtensions/Source/VirtTreeHandler.pas`, `Code/DDevExtensions/Source/FileSelector/FrmFileSelector.pas`, `CompileInterceptor/Source/CompilerHooks.pas`, `CompileInterceptor/Source/InterceptLoader.pas`, `Code/DDevExtensions/Installer/Main.pas`, `Code/DDevExtensions/Source/version.inc`, `Code/DDevExtensions/version.h`, all six `Code/DDevExtensions/D_Dxxx/DDevExtensions.dproj`, `Code/DDevExtensions/Installer/DDevExtensionsReg.dproj`, ~14 additional source files for `delayed` BPL imports, `README.md`, `Help.md`

## [3.15.5] - 2026-04-23

### Changed

- (2026-04-23) **Key Bindings: User-Configurable Section Toggle and Move Line/Block Shortcuts**

  **Problem:** The "Interface/Implementation Section Toggle" feature (added in v3.4.1) bound itself to **Ctrl+Shift+Up / Ctrl+Shift+Down** with the default state set to on. Those chords are Delphi's long-standing native shortcut for jumping between a routine's declaration and its implementation body, so installing DDevExtensions silently shadowed a core IDE shortcut. A user reported muscle-memory breakage after installing v3.14.5. "Move line/block up/down" similarly hard-coded Ctrl+Shift+Alt+Up/Down, which collides with GExperts.

  **Changes Made:**
  1. `Source/Keybindings/FrmeOptionPageKeybindings.pas`: Added four `TShortCut` published properties on `TKeybindings` — `SectionToggleUpKey`, `SectionToggleDownKey`, `MoveLineBlockUpKey`, `MoveLineBlockDownKey` — persisted via the existing XML config layer. `BindKeyboard` now registers the user's chosen shortcuts (skipping `scNone`) instead of hard-coded `ShortCut(VK_UP, ...)` constants. `DoKeyBinding` compares `KeyCode` against the property values rather than literals.
  2. `Init` defaults changed: `SectionToggle` defaults to **False** (was True); `SectionToggleUpKey`/`DownKey` default to `scNone`. `MoveLineBlockUpKey`/`DownKey` default to the traditional Ctrl+Shift+Alt+Up/Down so existing muscle memory is preserved for the line-mover.
  3. `Source/Keybindings/FrmeOptionPageKeybindings.dfm`: Added four `THotKey` editors with labels under the corresponding toggle checkboxes. Neutralised the checkbox captions ("Section toggle on Ctrl+Shift+Up/Down" → "Toggle interface/implementation section"; "Shift+Ctrl+Alt+Up/Down move line/block" → "Move line/block up/down") since the keys are now customisable. Frame grew from 290 to 395 high.
  4. Added `chkMoveLineBlockClick` and `chkSectionToggleClick` handlers so the hotkey editors enable/disable in step with their parent checkbox. `cbxActiveClick` also cascades to those rows.
  5. Added `ComCtrls` to the uses clause for `THotKey`.
  6. Version bumped: `Source/version.inc`, `version.h`, all six `D_Dxxx/DDevExtensions.dproj` files, and `Installer/DDevExtensionsReg.dproj` → 3.15.5 (`VerInfo_MinorVer` 14 → 15, `FileVersion=3.15.5.*`, `ProductVersion=3.15`).

  **Migration impact:**
  - **New installs:** SectionToggle off by default → no collision with native Ctrl+Shift+Up/Down.
  - **Existing installs that had the default SectionToggle=True in XML:** feature stays enabled, but the new `SectionToggleUpKey/DownKey` properties absent from old XML fall back to `Init`'s `scNone`, so no bindings are registered and the native IDE shortcut is restored. Users re-assign in Options if they still want the feature.
  - **MoveLineBlock users:** no behaviour change — defaults preserve Ctrl+Shift+Alt+Up/Down.

  **Files Modified:** `Code/DDevExtensions/Source/Keybindings/FrmeOptionPageKeybindings.pas`, `Code/DDevExtensions/Source/Keybindings/FrmeOptionPageKeybindings.dfm`, `Code/DDevExtensions/Source/version.inc`, `Code/DDevExtensions/version.h`, `Code/DDevExtensions/D_D102/DDevExtensions.dproj`, `Code/DDevExtensions/D_D103/DDevExtensions.dproj`, `Code/DDevExtensions/D_D104/DDevExtensions.dproj`, `Code/DDevExtensions/D_D110/DDevExtensions.dproj`, `Code/DDevExtensions/D_D120/DDevExtensions.dproj`, `Code/DDevExtensions/D_D130/DDevExtensions.dproj`, `Code/DDevExtensions/Installer/DDevExtensionsReg.dproj`, `README.md`, `Help.md`

- (2026-03-27) **Build Config: Map File and EXE Output Standardisation**

  **Changes Made:** Added `DCC_ExeOutput=..\bin` and `DCC_MapFile=3` to DfmParserTests.dproj (had neither). Added `DCC_ExeOutput=..\bin` to DfmParserTestsDUnitX.dproj (had MapFile but no output path). All 10 .dproj files now consistently have both settings.

  **Files Modified:** `DfmParserTests/DfmParserTests.dproj`, `DfmParserTests/DfmParserTestsDUnitX.dproj`

## [3.14.5] - 2026-03-25

### Added

- (2026-03-25) **Dependency Viewer: Graphviz DOT Export**

  **Problem:** The Dependency Viewer provided interactive tree-based exploration and CSV/TXT exports for circular references and layer violations, but had no way to produce a visual graph diagram showing the full dependency structure at a glance.

  **Changes Made:**
  1. `FrmDependencyViewer.pas`: Added `btnExportGraphClick` handler, `ExportToDOT` method (generates Graphviz DOT format with colour-coded nodes and edges), and `FindGraphvizDot` helper (searches PATH and common install locations for dot.exe).
  2. `FrmDependencyViewer.dfm`: Added `btnExportGraph` button (anchored bottom-left in right panel) and `SaveDialogGraph` component for DOT file save.

  **Features:**
  - "Export Graph..." button only visible when Graphviz `dot.exe` is detected (common install paths and system PATH)
  - Project units shown as light green nodes, external/RTL units as light blue
  - Interface uses rendered as solid blue edges, implementation uses as dashed green edges
  - Units involved in circular references highlighted with red border
  - Auto-invokes Graphviz `dot.exe` to render PNG, then opens the image
  - Includes a legend subgraph explaining the visual conventions

  **Prerequisite:** Graphviz must be installed — download from https://graphviz.org/download/

  **Result:** Users can now export a complete visual dependency graph from the Dependency Viewer as a PNG image.

  **Files Modified:** Source/DependencyViewer/FrmDependencyViewer.pas, Source/DependencyViewer/FrmDependencyViewer.dfm

## [3.13.5] - 2026-03-25

### Changed

- (2026-03-25) **External Mod Monitor: Project Load Grace Period**

  **Problem:** When a project group is loaded in RAD Studio, the IDE normalises/rewrites .dproj files. The External Mod Monitor detected these IDE-initiated writes and showed spurious "Files Refreshed" balloon notifications.

  **Changes Made:**
  1. `ExternalModMonitor.pas`: Added `FProjectLoadGraceMs` (default 3000ms) and `FGraceUntilTick` fields. `StartWatchingProject` bumps the grace deadline on every project open. `HandleFileChanged` and `HandleDebounceTimer` discard events arriving within the grace period.
  2. `FrmeOptionPageExternalModMonitor.pas`: Added load/save/enable logic for the new "Load grace period (ms):" setting (minimum 500ms).
  3. `FrmeOptionPageExternalModMonitor.dfm`: Added label and edit for the grace period; shifted extensions and notification controls down.

  **Result:** File change events arriving within the configurable grace period after project load are silently discarded, eliminating spurious notifications during project group loading.

  **Files Modified:** Source/ExternalModMonitor/ExternalModMonitor.pas, Source/ExternalModMonitor/FrmeOptionPageExternalModMonitor.pas, Source/ExternalModMonitor/FrmeOptionPageExternalModMonitor.dfm

## [3.13.4] - 2026-03-24

### Added

- (2026-03-24) **External Mod Monitor: Windows Balloon Notifications**

  **Problem:** When the External Mod Monitor silently refreshed externally modified files, there was no visual feedback to the user about which files had been updated.

  **Changes Made:**
  1. `Source/ExternalModMonitor/ExternalModMonitor.pas`:
     - Added `ShowNotifications` published property (default: True)
     - Added `ShowBalloonNotification()` — uses `Shell_NotifyIcon` with `NIF_INFO` to display a Windows balloon tip listing refreshed filenames (max 5, then "... and N more")
     - Added `HandleNotifyCleanup()` — timer-based cleanup removes the tray icon after 8 seconds
     - Updated `HandleDebounceTimer()` to track successfully refreshed files and trigger notification
     - Added `ShellAPI` and `Forms` to uses clauses
  2. `Source/ExternalModMonitor/FrmeOptionPageExternalModMonitor.pas`: Added load/save/enable logic for the new checkbox
  3. `Source/ExternalModMonitor/FrmeOptionPageExternalModMonitor.dfm`: Added "Show notification on refresh" checkbox

  **Result:** A Windows balloon notification now appears listing each refreshed filename when external changes are detected and applied. Configurable via the Options page.

  **Files Modified:** Source/ExternalModMonitor/ExternalModMonitor.pas, Source/ExternalModMonitor/FrmeOptionPageExternalModMonitor.pas, Source/ExternalModMonitor/FrmeOptionPageExternalModMonitor.dfm

- (2026-03-24) **IDE Path Sorter: Platform Category Filter Checkboxes**

  **Problem:** When many platforms are installed (Win32, Win64, Android, iOS, macOS, ARM, Linux, etc.), the Platform dropdown in the IDE Path Sorter shows all of them in a flat list, making it harder to find the desired platform.

  **Changes Made:**
  1. `Source/LibraryPathSorter/FrmLibraryPathSorter.dfm`: Added `pnlPlatformFilter` panel and `lblPlatformFilter` label to `pnlTop`; increased panel height from 70 to 95; moved caution label down to accommodate filter row
  2. `Source/LibraryPathSorter/FrmLibraryPathSorter.pas`:
     - Added `FAllPlatforms`, `FPlatformCategories`, `FPlatformCheckboxes` fields
     - Added `CategorizePlatform()` — maps platform names to categories (Windows, Android, iOS, macOS, ARM, Linux, Other) by prefix/content matching
     - Added `BuildPlatformCategories()` — groups installed platforms into categories
     - Added `CreatePlatformCheckboxes()` — dynamically creates checkboxes for each category that has installed platforms; loads saved checked state from registry
     - Added `FilterPlatformDropdown()` — rebuilds the Platform dropdown showing only platforms from checked categories; falls back to all platforms if none checked
     - Added `PlatformCheckboxClick()` — triggers dropdown filtering on checkbox change
     - Updated `SaveFormSettings()` to persist checkbox states as `PlatformFilter_<Category>` registry values
     - Updated `FormCreate()` / `FormClose()` to initialise/free new objects

  **Result:** Only categories with installed platforms appear as checkboxes. Unchecking a category hides its platforms from the dropdown. Checkbox states persist across sessions via the registry. Safety fallback shows all platforms if no checkboxes are checked.

  **Files Modified:** Source/LibraryPathSorter/FrmLibraryPathSorter.pas, Source/LibraryPathSorter/FrmLibraryPathSorter.dfm

## [3.12.4] - 2026-03-23

### Added

- (2026-03-23) **Add External Mod Monitor (real-time file change detection)**

  **Problem:** The Delphi IDE only detects external file modifications when it regains focus (Alt-Tab away and back). When using external tools (AI assistants, version control, other editors) that modify project files while the IDE is active, changes go undetected. The VSoft.ExternalModDetector plugin solves this but requires an external FileSystemMonitor dependency, which is undesirable for a public repository.

  **Changes Made:**
  1. `Shared/FileWatcher.pas`: New unit — self-contained `ReadDirectoryChangesW` wrapper using overlapped I/O. Background thread with reference-counted directory watches, main-thread notification via `TThread.Queue`. Zero external dependencies.
  2. `Source/ExternalModMonitor/ExternalModMonitor.pas`: New feature plugin — `TExternalModMonitorConfig` (inherits `TPluginConfig`). Uses `TIDENotifier` for project open/close events and compile suppression. Debounced (200ms) silent auto-refresh via `IOTAModule.Refresh(False)`. Skips files with unsaved editor changes.
  3. `Source/ExternalModMonitor/FrmeOptionPageExternalModMonitor.pas` + `.dfm`: New options page — Active checkbox, debounce interval (ms), monitored extensions field.
  4. `Source/DelphiExtension.inc`: Added `{$DEFINE INCLUDE_EXTERNALMODMONITOR}`
  5. `Source/RegisterPlugins.pas`: Added uses clause and `RegisterLateLoader` call for `ExternalModMonitor.InitPlugin`
  6. All version-specific `.dpr` files (D_D102–D_D130): Added `FileWatcher`, `ExternalModMonitor`, `FrmeOptionPageExternalModMonitor` to uses clause
  7. All version-specific `.dproj` files (D_D102–D_D130) + Installer: Added three `DCCReference` entries for the new units; updated `VerInfo_MinorVer`, `FileVersion`, and `ProductVersion` to 3.12.3

  **Result:** Project directories are monitored in real-time. Externally modified files are silently refreshed within ~200ms. Monitoring is suppressed during compilation. Files with unsaved editor changes are never overwritten. Feature is enabled by default and can be toggled via Tools > DDevExtensions > Options > External Mod Monitor.

  **Files Created:** Shared/FileWatcher.pas, Source/ExternalModMonitor/ExternalModMonitor.pas, Source/ExternalModMonitor/FrmeOptionPageExternalModMonitor.pas, Source/ExternalModMonitor/FrmeOptionPageExternalModMonitor.dfm
  **Files Modified:** Source/DelphiExtension.inc, Source/RegisterPlugins.pas, Source/version.inc, D_D102–D_D130/DDevExtensions.dpr, D_D102–D_D130/DDevExtensions.dproj, Installer/DDevExtensionsReg.dproj

### Fixed

- (2026-03-23) **Fix External Mod Monitor not detecting .dpr file changes**

  **Problem:** The External Mod Monitor did not refresh `.dpr` files when modified externally. The `.dpr` extension was missing from the default `MonitoredExtensions` list, so file changes were detected by the watcher but silently discarded by the extension filter. Additionally, `FileWatcher.pas` stored directory keys as `UpperCase(...)`, which mangled the path case flowing through to `IOTAModuleServices.FindModule` — an unnecessary risk even though Windows paths are case-insensitive.

  **Changes Made:**
  1. `Source/ExternalModMonitor/ExternalModMonitor.pas` line 143: Added `.dpr` to default `MonitoredExtensions` (`.pas;.inc;.dfm;.dpr;.dproj;.dpk`)
  2. `Shared/FileWatcher.pas` constructor: Changed dictionary to use `TIStringComparer.Ordinal` for case-insensitive key matching
  3. `Shared/FileWatcher.pas` AddWatch/RemoveWatch: Removed `UpperCase()` calls — directory paths now preserve their original case

  **Result:** `.dpr` files are now monitored and auto-refreshed like other project files. Directory paths passed to `FindOpenModule` retain their original case, eliminating any risk of OTA lookup mismatches.

  **Files Modified:** Source/ExternalModMonitor/ExternalModMonitor.pas, Shared/FileWatcher.pas, Source/version.inc, all .dproj files (D_D102–D_D130 + Installer)

- (2026-03-15) **Fix IDE Path Sorter cosmetic issues, persist panel sizes, add multi-select**

  **Problem:** The `>>` and `A-Z` buttons were children of `pnlMain` at fixed absolute positions (Left=444), causing them to overlap `lstWorking` content. The "Auto-backup before apply" checkbox text was truncated at Width=150. The main path panel and backup panel heights were not persisted between sessions. The working panel only supported single item selection.

  **Changes Made:**
  1. `FrmLibraryPathSorter.dfm`: Moved `btnCopyToWorking` and `btnSortAlpha` from `pnlMain` into `pnlWorkingButtons` panel, positioned below the existing navigation buttons (Top=130 and Top=164)
  2. `FrmLibraryPathSorter.dfm`: Changed `btnSortAlpha` from `TButton` to `TSpeedButton` for visual consistency with other panel buttons
  3. `FrmLibraryPathSorter.dfm`: Widened `chkAutoBackup` from Width=150 to Width=170 to prevent text truncation
  4. `FrmLibraryPathSorter.pas` line 58: Changed `btnSortAlpha: TButton` to `btnSortAlpha: TSpeedButton`
  5. `FrmLibraryPathSorter.pas` `LoadFormSettings`: Added restore of `MainHeight` and `BackupsHeight` from registry
  6. `FrmLibraryPathSorter.pas` `SaveFormSettings`: Added save of `pnlMain.Height` and `pnlBackups.Height` to registry
  7. `FrmLibraryPathSorter.pas` `FormCreate`: Enabled `MultiSelect` on `lstWorking` for Ctrl-Click/Shift-Click selection
  8. `FrmLibraryPathSorter.pas` `mnuDeleteEntryClick`: Updated to delete all selected items with count-aware confirmation message
  9. `FrmLibraryPathSorter.pas` `lstWorkingClick`: Updated to highlight matching original panel entries for all selected working items
  10. `FrmLibraryPathSorter.pas` `UpdateButtonStates`: Delete menu enabled state now uses `SelCount > 0`
  11. `FrmLibraryPathSorter.pas` `lstWorkingMouseDown`: Skip drag initiation when Ctrl/Shift held so multi-select is not overridden; removed explicit `ItemIndex` assignment that was clearing selections

  **Result:** Buttons now sit neatly in the left button strip below the navigation buttons, checkbox text displays fully, all internal panel sizes are persisted between sessions, and users can Ctrl-Click/Shift-Click to select multiple working panel entries for bulk deletion.

  **Files Modified:** FrmLibraryPathSorter.dfm, FrmLibraryPathSorter.pas

## [3.11.3] - 2026-03-15

### Changed

- (2026-03-15) **Rename Library Path Sorter to IDE Path Sorter**

  **Context:** The tool was named "Library Path Sorter" but it handles all IDE path types (Library Path, Browsing Path, Debug DCU Path, etc.), not just library paths. The dropdown also showed "Search Path" which is the registry key name, not the user-facing Delphi terminology ("Library Path").

  **Changes Made:**
  1. `LibraryPathSorter.pas` line 526: Menu caption `'Library Path &Sorter...'` → `'IDE Path &Sorter...'`
  2. `FrmLibraryPathSorter.dfm` line 2: Form caption `'Library Path Sorter'` → `'IDE Path Sorter'`
  3. `LibraryPathSorter.pas` line 130: Display name `'Search Path'` → `'Library Path'` (matches Delphi's terminology)
  4. `version.inc`: Bumped `VersionNumber` from `'3.10.3'` to `'3.11.3'`
  5. All `.dproj` files (D_D102–D_D130, Installer): Updated `VerInfo_MinorVer`, `FileVersion`, and `ProductVersion` to 3.11.3

  **Result:** Tool name now accurately reflects its broader scope, and path type names match Delphi's UI terminology.

  **Files Modified:** LibraryPathSorter.pas, FrmLibraryPathSorter.dfm, version.inc, version.h, all .dproj files, Changes.txt

## [3.10.3] - 2026-02-21

### Added

- (2026-02-21) **Add About Dialog + Version Bump**

  **Context:** No About dialog existed in the DDevExtensions submenu. Version bumped from 3.9.3 to 3.10.3 to reflect the new feature.

  **Changes Made:**
  1. `Source\Main.pas`: Added `ShowAboutDialog` procedure — builds a programmatic modal dialog using native VCL components (`TForm`, `TLabel`, `TButton`) showing plugin name, version, copyright lines, and an OK button
  2. `Source\Main.pas` line 52: Added `MenuItemAbout: TMenuItem` unit-level variable
  3. `Source\Main.pas` `IDELoaded`: After all LateLoader callbacks complete, appends a separator and `&About...` menu item to the bottom of the DDevExtensions submenu
  4. `Source\version.inc`: Bumped `VersionNumber` from `'3.9.3'` to `'3.10.3'` — single source of truth; About dialog, `sPluginName`, and `sPluginVersion` all update automatically at compile time
  5. All `.dproj` files (D_D102–D_D130, Installer): Updated `VerInfo_MajorVer`, `VerInfo_MinorVer`, `VerInfo_Release`, `FileVersion`, and `ProductVersion` fields to `3.10.3`

  **Result:** "About..." appears as the last item in the DDevExtensions submenu. Clicking it displays a centred dialog with version and copyright information. Closes on OK or Escape.

  **Files Modified:** Source\Main.pas, Source\version.inc, D_D102\DDevExtensions.dproj, D_D103\DDevExtensions.dproj, D_D104\DDevExtensions.dproj, D_D110\DDevExtensions.dproj, D_D120\DDevExtensions.dproj, D_D130\DDevExtensions.dproj, Installer\DDevExtensionsReg.dproj

## [3.9.3] - 2026-02-21

### Added

- (2026-02-14) **Library Path Sorter - Invalid Path Highlighting**

  **Context:** Library Path Sorter already highlighted duplicates (red) and missing paths (pink), but provided no filesystem validation. Users needed to identify paths that don't exist on disk to clean up invalid library path entries.

  **Changes Made:**
  1. FrmLibraryPathSorter.pas: Added filesystem validation with caching for performance
  2. Added `FPathValidityCache: TDictionary<string, Boolean>` for caching validation results
  3. Implemented `ExpandPathMacros()` - expands `$(PLATFORM)` using combo box selection, delegates to `IDEUtils.ExpandDirMacros` for other macros
  4. Implemented `IsPathValid()` - validates paths with caching, handles empty paths and unexpanded macros, uses `DirectoryExists`
  5. Implemented `InvalidatePathCache()` - clears cache on platform/path type changes
  6. Cache invalidated when switching platforms, path types, or loading paths (macro expansion context changes)
  7. Updated `lstWorkingDrawItem` - invalid paths shown in **bold blue**, takes priority over red duplicates
  8. Updated `lstCurrentDrawItem` - invalid paths shown in **bold blue**, takes priority over maroon missing, pink background preserved for missing paths
  9. Panel labels updated:
     - Original: "Pink = not in Working, Blue = invalid"
     - Working: "Red = duplicate, Blue = invalid"

  **Colour Precedence:**
  - Working panel: Invalid (blue) > Duplicate (red) > Normal
  - Original panel: Invalid (blue) text > Missing (maroon) text, pink background preserved for missing paths
  - Invalid paths always bold regardless of other conditions

  **Result:** Users can now identify non-existent paths on disk at a glance. Invalid paths shown in bold blue on both panels. Validation respects macro expansion and caches results for performance.

  **Files Modified:** FrmLibraryPathSorter.pas (line 18: added Generics.Collections; lines 97-101: added private members; lines 613-680: added validation methods; lines 146, 185: cache init/free; lines 237, 488, 492: cache invalidation; lines 541-591: updated lstWorkingDrawItem; lines 639-695: updated lstCurrentDrawItem; lines 617-620: updated labels)

- (2026-02-08) **DFM Parser Unit Development**

  **Context:** Development of new DFM parser functionality to enhance form file analysis capabilities.

  **Changes Made:**
  - Created new DFMParser unit with comprehensive testing
  - Parser successfully tested via DfmParserTests project
  - Not yet integrated into main DDevExtensions codebase (pending)

  **Result:** Working DFM parser unit ready for future integration into form analysis features.

  **Files Modified:** DfmParserTests project files

### Changed

- (2026-02-14) **Project Configuration - Win32-Only Platform**

  **Context:** DDevExtensions hooks into the Delphi IDE which is 32-bit only. Win64 platform support was incorrectly configured, causing build errors with x86 assembly code incompatible with x64.

  **Changes Made:**
  1. Set `<TargetedPlatforms>1</TargetedPlatforms>` (Win32-only) in all project files:
     - DDevExtensions.dproj (all 6 Delphi versions: D102, D103, D104, D110, D120, D130)
     - CompileInterceptorW.dproj
     - DDevExtensionsReg.dproj
  2. Removed Win64 as a build target - IDE extensions must match IDE architecture (32-bit)
  3. Projects now correctly show Win32-only in platform selector

  **Result:** Projects properly configured as 32-bit-only IDE extensions. Win64 build errors eliminated. Cannot accidentally attempt x64 builds.

  **Files Modified:**
  - All DDevExtensions.dproj files (6 Delphi versions)
  - CompileInterceptor/Source/CompileInterceptorW.dproj
  - Code/DDevExtensions/Installer/DDevExtensionsReg.dproj

### Fixed

- (2026-02-21) **Fix Compile Progress Bar Position at Non-100% DPI Scaling**

  **Context:** User feedback (ertank, 2026-02-10) reported that the compilation progress bar position was broken at non-100% display scaling. Root cause: `SetMaxFiles` in `NativeProgressForm.pas` used `pnErrors` as the reference panel, but Delphi 12+ changed the compile progress dialog layout — the correct reference panel is `pnHints`. Additionally, DPI scaling (`ScaleForPPI`) and dynamic height (`TotalLines.Height div 2`) from v2.91 were missing.

  **Changes Made:**
  1. `Source\CompileProgress\NativeProgressForm.pas` line 493: Changed component lookup from `'pnErrors'` to `'pnHints'` to match Delphi 12+/13 IDE layout
  2. `Source\CompileProgress\NativeProgressForm.pas` line 499: Added `FProgressBar.ScaleForPPI(Form.CurrentPPI)` for High DPI support; changed fixed height `7` to `TotalLines.Height div 2` for dynamic scaling

  **Result:** Progress bar now positions and scales correctly at all DPI settings (100%, 125%, 150%, etc.) on Delphi 13. Build 728.

  **Files Modified:** Source\CompileProgress\NativeProgressForm.pas

## [3.9.2] - 2026-01-27

### Fixed

- (2026-01-27) **Fix for Options Dialog**

  **Problem:** Options dialog had unspecified issues preventing proper operation.

  **Changes Made:**
  - Fixed critical bug in Options dialog
  - Exact nature of fix not detailed in source records

  **Result:** Options dialog now functions correctly.

  **Files Modified:** FrmDDevExtOptions.pas (likely)

## [3.9.1] - 2026-01-14

### Fixed

- (2026-01-14) **Library Path Sorter Critical Path Loss Fix**

  **Problem:** Library Path Sorter had a critical bug where paths could be lost during sorting operations. TStringList.Sort with CaseSensitive=False could lose paths under certain conditions.

  **Changes Made:**
  1. FrmLibraryPathSorter.pas: Rewrote SortPaths to use array-based QuickSort instead of TStringList.Sort
  2. Added explicit path count validation before and after every sort operation
  3. Sort Alphabetically button now restores from backup if paths are lost
  4. LoadWorkingPaths falls back to unsorted copy if sort loses paths
  5. Apply button shows CRITICAL WARNING if path count mismatch detected
  6. Exception raised if sort produces incorrect path count (fail-safe)
  7. Delete now requires confirmation to prevent accidental deletions
  8. Path comparison now trims whitespace (fixes false "missing" detection)
  9. Enhanced "Show Missing Paths" with close-match analysis
  10. Diagnostic now shows count of unmatched paths
  11. Panel labels explain colour coding (Pink = not in Working, Red = duplicate)

  **Additional Fixes:**
  - Paths appeared invalid (greyed out) in Delphi after saving - removed all path quoting logic to match Delphi's native registry format (semicolon-separated values without quotes)
  - Added reminder to restart Delphi shown when closing after changes applied

  **Result:** Path loss bug eliminated, safer sorting operations, better user feedback and diagnostics.

  **Files Modified:** FrmLibraryPathSorter.pas

## [3.9.0] - 2026-01-14

### Added

- (2026-01-14) **Library Path Sorter Enhanced Diagnostics**

  **Problem:** Users needed better visibility into path changes and potential losses during Library Path Sorter operations.

  **Changes Made:**
  1. Moved Library Path Sorter to Tools menu (below Build Statistics) for easier access
  2. Path counts displayed in panel labels (e.g., "Original Paths: 73", "Working Panel: 73")
  3. Deleted entry counter tracks manual deletions and compares against actual difference
  4. Mismatch warning displayed if deleted count differs from expected difference
  5. Visual highlighting of paths missing from working panel (pink background, maroon bold text)
  6. "Show Missing Paths..." context menu option on original panel
  7. Resizable Original Panel width via horizontal splitter between panels
  8. Form position, size, and panel width preserved between sessions
  9. Fixed potential issue where duplicate paths could be lost during sorting

  **Result:** Enhanced diagnostics help users understand and verify path changes before applying them.

  **Files Modified:** FrmLibraryPathSorter.pas, LibraryPathSorter.pas

## [3.8.0] - 2026-01-13

### Added

- (2026-01-13) **Library Path Sorter Feature Added**

  **Problem:** Delphi's library path management in Options dialog is cumbersome - difficult to see full paths, no sorting capability, no duplicate detection, no backup/restore, and manual reordering is tedious.

  **Changes Made:**
  1. Created new Library Path Sorter tool with dual-panel interface
  2. Left panel shows read-only original paths, right panel is editable working area
  3. Support for all path types: Search Path, Browsing Path, Debug DCU Path, HPP Output Directory, Namespace Prefixes, Package DCP/DPL Output, Translated paths
  4. Support for all platforms (Win32, Win64, etc.)
  5. Sort paths alphabetically with one click
  6. Manual reordering via Up/Down/Top/Bottom buttons or drag-and-drop
  7. Delete entries via right-click context menu
  8. Duplicate path detection with red bold highlighting
  9. Cross-panel highlighting: click working entry to highlight matches in original
  10. Automatic backup before applying changes (configurable)
  11. Backup history with restore and delete capabilities
  12. Access via Tools > DDevExtensions > Library Path Sorter...

  **Result:** Powerful new tool for managing IDE library paths with safety features and backup capability.

  **Files Modified:**
  - Created: FrmLibraryPathSorter.pas/.dfm, LibraryPathSorter.pas
  - Modified: Main.pas, RegisterPlugins.pas

## [3.7.0] - 2026-01-10

### Added

- (2026-01-10) **Anti-Pattern Detection & Compiler Integration**

  **Problem:** Code Style Checker only detected naming convention violations. No detection of common anti-patterns like deep nesting, long methods, or empty finally blocks. Style issues only visible when manually running the checker.

  **Changes Made:**

  **Code Style Checker Anti-Pattern Detection:**
  1. Empty Finally Blocks - detects `finally` blocks with no statements
  2. Nested With Statements - detects `with` statements nested more than one level deep
  3. Deep Nesting - detects control flow (if/for/while/try) exceeding configurable depth threshold (default: 4)
  4. Long Methods - detects methods exceeding configurable line count (default: 100 lines)
  5. Long Parameter Lists - detects methods with too many parameters (default: 6)
  6. All anti-pattern checks individually configurable with customisable thresholds

  **Compiler Progress Style Check Integration:**
  7. New option to automatically run Code Style Checker after successful compilation
  8. New "Style Issues" tab in Build Statistics dialog showing all style violations from last compile
  9. Full sorting, filtering by category (Naming Convention vs Anti-Pattern), navigation, copy, and export functionality

  **Result:** Comprehensive code quality analysis with automatic post-compile checking and integrated reporting.

  **Files Modified:**
  - CodeStyleChecker.pas, FrmCodeStyleChecker.pas/.dfm
  - CompileProgress.pas, FrmBuildStatistics.pas/.dfm
  - FrmeOptionPageCodeStyle.pas/.dfm

## [3.6.2] - 2026-01-09

### Removed

- (2026-01-09) **Dead Code Cleanup**

  **Problem:** RemovePixelsPerInchProperty.pas contained commented-out CodeSite logging code that was no longer needed.

  **Changes Made:**
  - Removed dead CodeSite logging code from RemovePixelsPerInchProperty.pas
  - Removed commented-out uses clause entry
  - Removed unused conditional compilation block

  **Result:** Cleaner codebase with unnecessary code removed.

  **Files Modified:** RemovePixelsPerInchProperty.pas

## [3.6.1] - 2026-01-08

### Fixed

- (2026-01-08) **Delphi 10.2-10.4 Compilation Fix**

  **Problem:** Remove PixelsPerInch Property feature failed to compile in Delphi 10.2-10.4 because `ReadPixelsPerInch`/`WritePixelsPerInch` methods were introduced in Delphi 11.

  **Changes Made:**
  1. Added conditional compilation directives to RemovePixelsPerInchProperty.pas
  2. Delphi 11+: Use native ReadPixelsPerInch/WritePixelsPerInch methods
  3. Delphi 10.2-10.4: Implement custom property read/discard logic
  4. Feature now reads and discards PixelsPerInch property from DFM files created in Delphi 11+

  **Result:** Feature works in all supported Delphi versions (10.2-13), enabling cross-version DFM compatibility.

  **Files Modified:** RemovePixelsPerInchProperty.pas

## [3.6.0] - 2026-01-07

### Added

- (2026-01-07) **Code Quality Analyzer & Dependency Viewer Enhancements**

  **Problem:** Code Style Checker lacked variable type prefix rules and unit scope name checking. No unified tool for detecting common code quality issues. Dependency Viewer lacked export capability for circular references and architectural layer enforcement.

  **Changes Made:**

  **Code Style Checker Enhancements:**
  1. Variable Type Prefix Rules - custom type-to-prefix mappings (e.g., String=s, Integer=i, Boolean=l)
  2. Supports `array of X` syntax in type definitions
  3. Conflict detection when rule patterns overlap
  4. Unit Scope Names - flags uses clauses missing scope prefixes (e.g., `SysUtils` should be `System.SysUtils`)

  **New Code Quality Analyzer:**
  5. Unified tool detecting: magic numbers, hardcoded strings, commented-out code, empty except blocks, catch-all exception handlers, missing try/finally patterns, potential memory leaks
  6. All detectors configurable with whitelists and thresholds
  7. Full sorting, filtering, navigation, export capabilities

  **Dependency Viewer Enhancements:**
  8. Export Circular References - export circular reference analysis to CSV or TXT files
  9. Layer Violation Detection - define architectural layers with pattern-based unit matching
  10. Visual dependency matrix with checkbox rules
  11. Detect forbidden cross-layer dependencies
  12. Default configuration for typical Delphi architecture included

  **Result:** Comprehensive code quality and architectural analysis tools.

  **Files Modified:**
  - CodeStyleChecker.pas, FrmCodeStyleChecker.pas/.dfm, FrmTypePrefixEditor.pas/.dfm
  - Created: Code Quality Analyzer units (exact names not in source records)
  - DependencyViewer.pas, FrmDependencyViewer.pas/.dfm, FrmLayerConfig.pas/.dfm

## [3.5.2] - 2026-01-06

### Fixed

- (2026-01-06) **Code Style Checker Bug Fixes**

  **Problem:** Code Style Checker had multiple bugs: field detection not working due to look-ahead consuming tokens, method names/parameters incorrectly flagged as fields, return types/case labels incorrectly flagged as parameters, function names without parameters flagged as parameters, false positives for built-in types in default parameter values, and line number navigation off by one.

  **Changes Made:**
  1. Fixed: Field detection not working (look-ahead consuming tokens)
  2. Fixed: Method names incorrectly flagged as fields (e.g., DoLogin)
  3. Fixed: Method parameters incorrectly flagged as fields
  4. Fixed: Return types incorrectly flagged as parameters (e.g., SmallInt, TSMTPEncryption)
  5. Fixed: Case labels incorrectly flagged as parameters
  6. Fixed: Function names without parameters flagged as parameters
  7. Fixed: False positives for built-in types like Boolean in default parameter values
  8. Fixed: Line number navigation off by one (0-based to 1-based conversion)
  9. Changed: All feature dialogs are now non-modal and open at screen centre

  **Result:** Code Style Checker now accurately detects naming violations without false positives. Improved user experience with non-modal dialogs.

  **Files Modified:** CodeStyleChecker.pas, FrmCodeStyleChecker.pas, and all feature form units

## [3.5.1] - 2026-01-05

### Fixed

- (2026-01-05) **Dead Code & Event Handler Detector Fixes**

  **Problem:** Dead Code Detector had field name parsing bug (showing ":" or "ClassName.:" instead of proper field names). Both Dead Code Detector and Code Style Checker incorrectly flagged VCL components. Empty Event Handler Detector had false positives for non-event methods.

  **Changes Made:**
  1. Fixed: Dead Code Detector - field name was being read from colon token instead of identifier token
  2. Fixed: Dead Code Detector and Code Style Checker - both now correctly skip VCL components in implicit published section of forms, only check fields after explicit private/protected keyword
  3. Fixed: Empty Event Handler Detector - event patterns now require suffix at END of name (e.g., "Button1Click" not "GetActionText")
  4. Fixed: Empty Event Handler Detector - removed overly broad "action" pattern (action handlers end with Execute/Update)
  5. Fixed: Empty Event Handler Detector - methods containing case/try statements now correctly detected as non-empty
  6. Changed: DDevExtensions submenu items reordered by workflow (dependency/uses analysis → code quality → style/consistency)

  **Result:** Accurate detection with fewer false positives. Improved menu organisation.

  **Files Modified:**
  - DeadCodeDetector.pas, FrmDeadCodeDetector.pas
  - CodeStyleChecker.pas
  - EmptyEventHandlerDetector.pas, FrmEmptyEventHandlerDetector.pas
  - Main.pas (menu reordering)

## [3.5] - 2026-01-05

### Added

- (2026-01-05) **Dependency Viewer Conditional Compilation Support**

  **Problem:** Dependency Viewer produced false positive circular references in multi-app codebases where units used conditional compilation to include/exclude dependencies based on project defines.

  **Changes Made:**
  1. DependencyViewer.pas: Added support for reading project defines from .dproj file
  2. Implemented evaluation of {$IFDEF}, {$IFNDEF}, {$IF Defined(...)}, {$ELSE}, {$ELSEIF}, {$ENDIF} blocks
  3. Support for compound expressions: Defined(X) or Defined(Y), Defined(X) and Defined(Y)
  4. Excludes inactive code from dependency analysis
  5. New "Respect conditional compilation" option (enabled by default)

  **Result:** Eliminates false positive circular references in projects using conditional compilation. More accurate dependency analysis.

  **Files Modified:** DependencyViewer.pas, FrmDependencyViewer.pas/.dfm, FrmeOptionPageDependencyViewer.pas/.dfm

## [3.4.1] - 2026-01-05

### Added

- (2026-01-05) **Three New Code Quality Features**

  **Problem:** Developers needed quick interface/implementation navigation, detection of empty event handlers, and verification of DFM/PAS consistency.

  **Changes Made:**

  **Interface/Implementation Section Toggle:**
  1. New Ctrl+Shift+Up/Down keyboard shortcut
  2. Instantly jumps between interface and implementation sections
  3. Integrated with existing enhanced keybindings

  **Empty Event Handler Detector:**
  4. Finds event handlers with empty bodies (just begin/end with no code)
  5. Detects common event handler patterns (OnClick, OnChange, OnCreate, etc.)
  6. Shows class name, method name, and line number
  7. Double-click to navigate to source
  8. Non-modal dialog with export/copy capabilities

  **DFM/PAS Consistency Checker:**
  9. Detects mismatches between DFM components and PAS field declarations
  10. Missing in PAS: Component exists in DFM but no field declared
  11. Missing in DFM: Field declared in PAS but no component (orphaned declaration)
  12. Type Mismatch: Component exists in both but types differ
  13. Filter by control type (Input vs Passive controls)
  14. Double-click navigation to form designer or PAS declaration
  15. Intelligent filtering excludes non-component types and state/activity types

  **Result:** Enhanced developer productivity with quick navigation and automated consistency checking.

  **Files Modified:**
  - Keybindings units (exact name not in source records)
  - Created: EmptyEventHandlerDetector.pas, FrmEmptyEventHandlerDetector.pas/.dfm, FrmeOptionPageEmptyHandler.pas/.dfm
  - Created: DfmPasConsistency.pas, FrmDfmPasConsistency.pas/.dfm, FrmeOptionPageDfmPas.pas/.dfm
  - Main.pas, RegisterPlugins.pas

## [3.2.1] - 2026-01-04

### Fixed

- (2026-01-04) **TextHeight Option Bugfix**

  **Problem:** RemoveTextHeightProperty feature had unspecified bug preventing proper operation.

  **Changes Made:**
  - Fixed bug in TextHeight removal logic
  - Exact nature of fix not detailed in source records

  **Result:** TextHeight property removal now works correctly.

  **Files Modified:** RemoveTextHeightProperty.pas (likely)

## [3.4] - 2026-01-03

### Added

- (2026-01-03) **Smart Uses Clause Manager**

  **Problem:** Developers manually manage uses clause organisation, often placing units in interface when they're only used in implementation, increasing compilation dependencies unnecessarily.

  **Changes Made:**
  1. Created new Uses Clause Manager tool
  2. Build exports database from project search paths
  3. Analyse current unit's identifier usage in interface vs implementation sections
  4. Recommend optimal uses clause placement for each unit
  5. Show which identifiers from each unit are used and where
  6. Apply changes with full undo support (Ctrl+Z)
  7. Right-click "Move to Recommended Section" to move selected unit(s) individually
  8. RTL/VCL priority for ambiguous identifiers (same identifier exported by multiple units)
  9. Export results to CSV or copy to clipboard
  10. Double-click to navigate to source

  **Decision Logic:**
  - Unit should be in interface uses clause if ANY identifiers appear in interface section
  - Unit should be in implementation uses clause if ALL identifiers appear only in implementation section

  **Result:** Automated uses clause optimisation reduces compilation dependencies and improves build times.

  **Files Modified:**
  - Created: UsesClauseManager.pas, FrmUsesClauseManager.pas/.dfm, FrmeOptionPageUsesClause.pas/.dfm
  - Main.pas, RegisterPlugins.pas

## [3.3.1] - 2026-01-03

### Added

- (2026-01-03) **Unreachable Code Detector**

  **Problem:** No tool to detect code that can never execute due to preceding Exit, Raise, Break, Continue, Halt, or Abort statements.

  **Changes Made:**
  1. Created new Unreachable Code Detector tool
  2. Detects code after Exit, Raise, Break, Continue, Halt, and Abort calls
  3. Smart detection: ignores conditional terminators (e.g., `if X then Exit;` - code after is reachable)
  4. Case statement aware: recognises terminators inside case branches
  5. Handles variables named after keywords (e.g., `Continue := False;` recognised as assignment)
  6. Properly skips string literals including Delphi 12+ triple-quoted multi-line strings
  7. Conditional compilation aware: reads project defines and handles {$IFDEF}, {$IFNDEF}, {$IF}, {$ELSE} blocks
  8. Shows project name being scanned and reason why code is unreachable
  9. Filter by reason type (After Exit, After Raise, After Break, etc.)
  10. Only scans implementation section (interface section skipped)

  **Known Limitations:**
  - Complex {$IF} expressions (with and/or operators) cannot be fully evaluated
  - Assembly blocks with embedded jumps not analysed

  **Result:** Static analysis tool helps identify dead code paths. Results require manual verification.

  **Files Modified:**
  - Created: UnreachableCodeDetector.pas, FrmUnreachableCodeDetector.pas/.dfm, FrmeOptionPageUnreachableCode.pas/.dfm
  - Main.pas, RegisterPlugins.pas

## [3.3.0] - 2026-01-03

### Added

- (2026-01-03) **Dependency Viewer Major Enhancement**

  **Problem:** Dependency Viewer showed only forward dependencies ("uses"). No way to see reverse dependencies ("used by"), understand dependency depth, or assess impact of changes. Circular reference display lacked detail about which uses clause caused each link.

  **Changes Made:**
  1. Added "Uses" / "Used By" view modes toggle
  2. Dependency depth indicator shows position in dependency chain (e.g., [0] = no project dependencies, [3] = depends on units at depth 2)
  3. Units in any circular reference marked with (!) prefix (e.g., `(!) [1] ReportsFrm`)
  4. Enhanced circular reference display shows which uses clause causes each link (-[I]-> for interface, -[impl]-> for implementation)
  5. Colour-coded circular reference count (green=none, orange=10-99, red=100+)
  6. Click a circular reference to mark those specific cycle members with `>>> <<<` in tree
  7. Double-click a circular reference to open first unit in editor
  8. Auto-sizing tree panel based on longest unit name
  9. Impact Analysis panel - select any unit to see:
     - Direct dependents count (units that directly use the selected unit)
     - Transitive dependents count (all units affected, including indirect dependencies)
     - Risk level indicator (Safe/Low/Medium/High) with colour-coded visual

  **Result:** Comprehensive dependency analysis with reverse view, impact assessment, and detailed circular reference information.

  **Files Modified:** DependencyViewer.pas, FrmDependencyViewer.pas/.dfm

## [3.2] - 2026-01-03

### Fixed

- (2026-01-03) **Form Designer DPI/Font Phantom Changes Prevention**

  **Problem:** Different DPI settings and font rendering across developer machines caused phantom changes to PixelsPerInch and TextHeight properties in DFM files, creating unnecessary version control noise and merge conflicts.

  **Changes Made:**
  1. Added "Remove PixelsPerInch property" option (default: off)
  2. Prevents PixelsPerInch property from being saved to DFM files
  3. Added "Remove TextHeight property" option (default: off)
  4. Prevents TextHeight property from being saved to DFM files
  5. Both features based on work from DelphiPraxis fork (acknowledged in README.md)

  **Result:** Eliminates phantom DFM changes caused by different DPI settings and font rendering. Cleaner version control history.

  **Files Modified:**
  - Created: RemovePixelsPerInchProperty.pas, RemoveTextHeightProperty.pas
  - FrmeOptionPageFormDesigner.pas/.dfm
  - Main.pas

## [3.1] - 2026-01-03

### Added

- (2026-01-03) **Five New Code Quality Tools**

  **Problem:** No built-in tools for tracking TODO comments, enforcing naming conventions, detecting unused code, or analysing code metrics during builds.

  **Changes Made:**

  **Build Statistics Enhancement:**
  1. Added code metrics to Build Statistics: Lines of Code (LOC) and Cyclomatic Complexity per unit
  2. Summary statistics show total units, total LOC, average complexity
  3. UnitMetrics.pas created to calculate LOC and complexity based on decision points

  **TODO/FIXME Aggregator:**
  4. Scans project for TODO, FIXME, HACK, BUG, NOTE, XXX comment markers
  5. Parses optional priority: TODO(high):, FIXME(low):
  6. Filter by category and priority
  7. Sortable columns, double-click navigation, export to CSV

  **Code Style Checker:**
  8. Checks Delphi naming convention compliance
  9. Rules: Type names start with T, Interfaces with I, Fields with F, Exceptions with E, Pointers with P, optional Parameters with A
  10. Filter by rule type and severity
  11. Enable/disable individual rules via options

  **Dead Code Detector:**
  12. Detects procedures, functions, and fields never referenced in project
  13. Automatically ignores: virtual/override methods, constructors/destructors, event handlers, published members
  14. Wildcard ignore patterns (e.g., *Click, Get*)
  15. Right-click "Add to Ignore List" for false positives

  **All New Tools:**
  16. Access via Tools → DDevExtensions submenu
  17. All feature sortable columns, double-click navigation, export to CSV, copy to clipboard capabilities

  **Result:** Comprehensive code quality toolset for maintaining large Delphi codebases.

  **Files Modified:**
  - CompileProgress/UnitMetrics.pas (created)
  - CompileProgress/FrmBuildStatistics.pas/.dfm (enhanced)
  - Created: TodoAggregator/, CodeStyleChecker/, DeadCodeDetector/ directories with full implementations
  - Main.pas, RegisterPlugins.pas

## [3.0] - 2026-01-02

### Added

- (2026-01-02) **Public Release (Ian Branch)**

  **Context:** Complete rewrite and modernisation of DDevExtensions for Delphi 10.2+. Version 3.0 marks the first public release of the Ian Branch, clearly breaking from Andreas Hausladen's version 2.88.

  **Changes Made:**
  1. Extensive rework for Delphi 10.2 through Delphi 12.0 (later extended to 13.0)
  2. All identified issues from version 2.88 resolved
  3. Codebase modernised with improved structure and documentation
  4. Repository prepared for public release on GitHub
  5. README.md created with comprehensive documentation
  6. Help.md created with detailed feature descriptions
  7. Acknowledgement of Andreas Hausladen and all contributors
  8. Added DDevExtensions_Map.html - interactive project dependency map

  **Result:** Modern, stable DDevExtensions for current Delphi versions with full documentation and public availability.

  **Files Modified:** Extensive changes across entire codebase

## [2.88] - pre-2026

### Added

- **Delphi 11.0 Alexandria Support** (pre-2026)

  **Changes Made:**
  - Added: Support for Delphi 11.0 Alexandria

  **Files Modified:** Project files for all Delphi versions, version detection logic

## [2.87] - pre-2026

### Added

- **Delphi 10.4 Sydney Support** (pre-2026)

  **Changes Made:**
  - Added: Support for Delphi 10.4 Sydney

  **Files Modified:** Project files for all Delphi versions, version detection logic

## [2.86] - pre-2026

### Changed

- **FindUnit Dialog Performance** (pre-2026)

  **Changes Made:**
  - Improved: The FindUnit/UnitSelector Dialog filter is significantly faster (workaround for TListView performance issue)

  **Files Modified:** UnitSelector dialog units

## [2.85] - pre-2026

### Added

- **Delphi 10.3 Rio Support** (pre-2026)

  **Changes Made:**
  - Added: Support for Delphi 10.3 Rio
  - Added: Use Unit dialog option "Every unit on a single line"
  - Improved: UnitSelector Dialog in Delphi 2009 opens much faster
  - Fixed: Structure-View search dropdown had a max height of 2 items

  **Files Modified:** Project files, UnitSelector units, StrucViewSearch.pas

## [2.84] - pre-2026

### Added

- **Delphi 10.2 & 10.1 Support** (pre-2026)

  **Changes Made:**
  - Added: TAB key works like ENTER in the CodeInsight window
  - Added: Support for Delphi 10.1 Berlin
  - Added: Support for Delphi 10.2 Tokyo

  **Files Modified:** Project files, CodeInsight handling units

## [2.83] - pre-2026

### Added

- **Delphi 10 Seattle Support** (pre-2026)

  **Changes Made:**
  - Added: Support for Delphi 10 Seattle

  **Files Modified:** Project files for all Delphi versions

## [2.82] - pre-2026

### Fixed

- **Class Completion & XE6 Fix** (pre-2026)

  **Changes Made:**
  - Added: Disable Alpha-Sort Class Completion (Default off)
  - Fixed: XE6 broke "Switch to module project" dialog

  **Files Modified:** DisableAlphaSortClassCompletion.pas, FrmSwitchToModuleProject.pas

## [2.81] - pre-2026

### Added

- **XE6 Support** (pre-2026)

  **Changes Made:**
  - Added: XE6 support
  - Fixed: Reload files dialog caused access violation in XE5. All "smart" logic removed.

  **Files Modified:** Project files, FrmReloadFiles.pas

## [2.8] - pre-2026

### Added

- **XE5 Support** (pre-2026)

  **Changes Made:**
  - Added: XE5 support
  - Fixed: Shift+Ctrl+Alt+Up/Down didn't work
  - Fixed: Fonts used in DDevExtensions dialogs were a mixture of MS Sans Serif and Tahoma on a per Control base

  **Files Modified:** Project files, keybinding handlers, all form files

## [2.7] - pre-2026

### Added

- **Major Feature Release** (pre-2026)

  **Changes Made:**
  - Added: Start Parameters ComboBox context menu to create and edit *.params files
  - Added: Reload file dialog replacement with diff-tool binding (one dialog for all modified files)
  - Added: Option to release compiler unit cache for all other projects when compiling
  - Added: Compile progress shown in Taskbar (Win 7+) with error and warning state
  - Added: Shift+Ctrl+Alt+Up/Down moves current line or block up/down
  - Added: Ctrl+Alt+PgUp invokes "Find Declaration"
  - Added: XE4 support
  - Improved: "Set VersionInfo" dialog
  - Improved: More greedy filename pattern matching for "Use Unit" dialog replacement
  - Fixed: Use Unit replacement dialog didn't show units in paths with $(Platform)
  - Fixed: Code Parser couldn't handle non-ASCII identifiers
  - Fixed: All DDevExtensions versions 2009+ were debug builds instead of release builds (D2007: "Configuration=Release" vs. D2009+: "Config=Release")
  - Fixed: "Open file at cursor" replacement path list didn't use XE2+'s current project's platform library and browsing paths

  **Files Modified:** Extensive changes across StartParameterManager/, Editor/, CompileProgress/, FrmReloadFiles.pas, ProjectSettings/, keybinding units, PascalParser/

## [2.6] - pre-2026

### Added

- **Start Parameters Feature** (pre-2026)

  **Changes Made:**
  - Added: Start Parameters
  - Added: Kill all Dexplore.exe when closing the IDE (default: active)
  - Added: Ctrl+F1 asks before invoking context help if debugger is active (default: active)
  - Added: UnitSelector/FileSelector saves last used directory filter
  - Fixed: Replace "Open File At Cursor" opened correct file but with relative path that doesn't match current path
  - Fixed: UnitSelector/FileSelector didn't load column widths correctly
  - Fixed: UnitSelector/FileSelector preferred source files from reversed search path
  - Fixed: Option "Allow single line indention" was ignored
  - Improved: FileSelector performance
  - Removed: "Last compile time" version info (doesn't work anymore starting with XE2)

  **Files Modified:**
  - Created: StartParameterManager/ directory
  - Editor/, UnitSelector/, FileSelector/, DSUFeatures/

## [2.5] - pre-2026

### Added

- **XE2 Support** (pre-2026)

  **Changes Made:**
  - Added: Delphi XE2 support
  - Added: Option to disable Debugger breaking in when spawned process is started
  - Improved: ComponentSelector, OldPalette slowed down IDE start. Now if IDE Fix Pack is installed, they do not slow down IDE start anymore
  - Fixed: LastCompile time format was not saved into DDevExtensions's config file

  **Files Modified:** Project files, ComponentSelector/, OldPalette/, Debugger/

## [2.4] - pre-2026

### Added

- **Project Group Features** (pre-2026)

  **Changes Made:**
  - Added: "Package Add Unit" dialog replaced by "File Open" dialog (2007/2009)
  - Added: Inheritable modules from packages in project group can be used in active project (Option: Show all inheritable modules)
  - Added: Keybinding for Shift-F3 to reverse editor's search direction (2007/2009)
  - Added: Replacement for "Open File At Cursor" algorithm allowing to open files from other projects in project group
  - Improved: "Use/Search Unit" dialog now shows files from other projects in group as source file if they compile into directory in active project's search path
  - Fixed: Compile ProgressBar only worked in Delphi 2010 and XE
  - Fixed: StructureView search hotkey threw "Cannot focus invisible control" if structure view wasn't visible

  **Files Modified:** Editor/, UnitSelector/, CompileProgress/, DSUFeatures/

## [2.3] - pre-2026

### Fixed

- **Use Unit Fixes** (pre-2026)

  **Changes Made:**
  - Fixed: Use Unit didn't work if file in editor had a dot in the name
  - Fixed: Compile progress didn't work if you used projects dependencies

  **Files Modified:** UnitSelector/, CompileProgress/

## [2.2.1] - pre-2026

### Fixed

- **Critical Use Units Fix** (pre-2026)

  **Changes Made:**
  - Fixed: "Use Units" dialog deleted chars from source file under certain circumstances if shift-key was used

  **Files Modified:** UnitSelector/

## [2.2] - pre-2026

### Added

- **Use Units Enhancement** (pre-2026)

  **Changes Made:**
  - Added: "Use Units" dialog can move units from implementation to interface
  - Improved: "Use/Search Units" dialog now underlines implementation-uses units in addition to bold weight
  - Improved: "Use/Search Units" dialog is now significantly faster
  - Fixed: Using SetVersionInfo after switching Build Configuration overwrote some project options (IDE bug)
  - Fixed: Uses-parser could not handle unit names with dots like "Generics.Collections"
  - Fixed: ComponentSelector dropdown had problems with multiple monitor setup with negative coordinates
  - Fixed: StructureView Search didn't find sub components like TField

  **Files Modified:** UnitSelector/, ProjectSettings/, ComponentSelector/, DSUFeatures/

## [2.1] - pre-2026

### Added

- **Delphi XE Support** (pre-2026)

  **Changes Made:**
  - Added: Embarcadero RAD Studio XE support
  - Added: Set VersionInfo dialog can now change the main icon
  - Fixed: Team Start parameters used ANSI instead of UTF8 encoding for dproj/cproj files
  - Fixed: Access Violation when there is no active project even if there are projects (IDE bug?)
  - Fixed: EListError in FileSelector

  **Files Modified:** Project files, ProjectSettings/, StartParameterTeam/, FileSelector/

## [2.0] - pre-2026

### Added

- **Delphi 2010 Support** (pre-2026)

  **Changes Made:**
  - Added: Embarcadero RAD Studio 2010 support
  - Added: Editor tab double click action (zoom, super-zoom)
  - Added: Source Formatter hotkey (Ctrl+D) can be disabled
  - Added: TAB key indention in single line didn't overwrite selection anymore
  - Added: Shows "Switch Active Project" dialog if current editor file is not part of project that should be compiled
  - Added: Structure View Search
  - Added: Selected file in project manager shows project to which it belongs
  - Added: Option for "Increment Build Number only when building the project"
  - Added: Find Unit/Use Unit dialog has additional "selected list" for multi selection
  - Improved: "Source code changed. Rebuild?" disabler is rewritten
  - Removed: UnitSelector removed (superseded by RAD Studio 2010), "Find Unit" and "Use Unit" dialog still available

  **Files Modified:** Project files, Editor/, DSUFeatures/, CompileProgress/, ProjectSettings/, UnitSelector/

## [1.93] - pre-2026

### Added

- **Compile Time Version Info** (pre-2026)

  **Changes Made:**
  - Changed: Start Parameter Team renamed to Local Start Parameters
  - Changed: Renamed "Compiler Progress" option node to "Compilation"
  - Fixed: Local Start Parameters weren't removed from project file
  - Added: Background parser indication in caption of Structure View window
  - Added: "Last Compile" time can be put into Version Info (format is configurable)
  - Added: Macros for VersionInfo LegalCopyright field: $(CurrentYear), $(StartYear), $(Years)

  **Files Modified:** StartParameterTeam/, CompileProgress/, ProjectSettings/, DSUFeatures/

## [1.92] - pre-2026

### Fixed

- **Find Unit Fixes** (pre-2026)

  **Changes Made:**
  - Fixed: Find Unit didn't work correctly for relative search/browsing paths
  - Fixed: Use Unit dialog inserted selected unit at wrong position if there are multi-byte chars in editor

  **Files Modified:** UnitSelector/

## [1.91] - pre-2026

### Added

- **Version Info Enhancement** (pre-2026)

  **Changes Made:**
  - Fixed: "Use unit" dialog: "Generics.Collections" was added to uses list as "Collections"
  - Fixed: ProjectSettings feature is now removed completely
  - Added: "Set Versioninfo" allows to change CompanyName and LegalCopyright
  - Added: ComponentSelector is back but disabled by default

  **Files Modified:** UnitSelector/, ProjectSettings/, ComponentSelector/

## [1.9] - pre-2026

### Added

- **Delphi 2009 Support** (pre-2026)

  **Changes Made:**
  - Added: Support for Delphi 2009
  - Added: Compiler-Dialog: AutoSave after successful compile (default: off)
  - Added: OldPalette: AlphaSort option for palette popup menu
  - Added: OldPalette supports "Small Fonts" for tab font
  - Added: "Close all and terminate" by keeping CTRL key pressed while closing IDE (from DelphiSpeedUp)
  - Added: Disable package cache option (from DelphiSpeedUp)
  - Added: Shows waiting cursor while loading designtime package (from DelphiSpeedUp)
  - Added: Option to enable IDE's "User can cancel kibitzing" feature (CodeCompletion and HelpInsight can be aborted by ESC/mouse move)
  - Added: "Add to implementation" checkbox in "Use Unit" Dialog can be switched by pressing SHIFT-key
  - Re-enabled: Editor Focus bugfix (bug still exists)
  - Removed: Delphi 5-2007 support
  - Removed: ComponentSelector (superseded by Delphi's ToolPalette search edit)
  - Removed: CompilerEnhancements (superseded by new project warning options)
  - Removed: FormDesigner Alt key disables guide lines (superseded by Delphi 2009's implementation)

  **Files Modified:** Project files, CompileProgress/, OldPalette/, DSUFeatures/, UnitSelector/, Editor/
  **Removed:** CompilerEnhancements/ directory, Delphi 5-2007 project files

## [1.6] - pre-2026

### Added

- **Smart TABs & Fixes** (pre-2026)

  **Changes Made:**
  - Fixed: Smart TABs did not work
  - Fixed: Unit Selection dialog now preselects opened file again
  - Fixed: DDevExtensions failed to load correctly if some IDE packages were disabled (DelphiSettingManager)
  - Fixed: If Team-Parameter feature was active, saving a ProjectGroups caused access violation
  - Added: Extended Ctrl+Left/Right (VisualStudio compatible)

  **Files Modified:** Keybindings/, UnitSelector/, StartParameterTeam/

## [1.5] - pre-2026

### Changed

- **Extended Use Unit Dialog** (pre-2026)

  **Changes Made:**
  - Fixed: Keybinding options were not saved
  - Fixed: TAB Key sometimes stopped working
  - Added: Extended "Use Unit..." dialog
  - Added: "Find Unit-File..." dialog in search menu (Delphi and Delphi.NET only)
  - Added: Explicit* property remover (Delphi 2006 and newer)
  - Added: Start Parameter Team: Start parameters are not saved to dof/dproj project file
  - Added: Single line tab-indention is now optional and disabled by default

  **Files Modified:** Keybindings/, UnitSelector/, FormDesignerHelpers/ (RemoveExplicitProperty.pas created), StartParameterTeam/ (created)

## [1.4] - pre-2026

### Added

- **RAD Studio 2007 Support** (pre-2026)

  **Changes Made:**
  - Added: Pressing ALT-key while moving controls around now disables VCL designer guide lines alignment (BDS 2006 or higher)
  - Added: KeyBindings: TAB and Shift-TAB indent selected block. HOME jumps to first non-whitespace in line if current position is first column
  - Added: TLabel.Margins.Bottom now defaults to zero allowing easier label placement
  - Added: Compile progress dialog shows how long compilation took
  - Added: RAD Studio 2007 support
  - Changed: OldPalette is now a toolbar with multiline TabControl. Also builds component palette much faster
  - Changed: ComponentSelector shows also registered components if Code-Editor is active (Delphi 5-7 only)
  - Removed: Second TabBar is not available anymore
  - Removed: UCS4 support for Delphi compiler
  - Fixed: "(search component)" text was painted with opaque background
  - Fixed: Renaming project file caused exception
  - Fixed: Build-"Apply to all" button in version information editor overwrote build number with release number
  - Fixed: Set Versioninfo's "Days between" button hadn't worked in evening
  - Fixed: TLabel.Margins.Bottom was always written to DFM

  **Files Modified:** Project files (added 2007), FormDesignerHelpers/ (LabelMarginHelper.pas), Keybindings/, CompileProgress/, OldPalette/, ComponentSelector/

## [1.3] - pre-2026

### Added

- **ComponentSelector & FileCleaner** (pre-2026)

  **Changes Made:**

  **Feature: Project Configurations**
  - Fixed: In BDS C++ personality it was not possible to use "Set VersionInfo" dialog
  - Fixed: Empty .dex files for projects are deleted when project is saved
  - Fixed: Changing version info could cause access violations under Delphi/BCB 5, 6 and 7

  **Feature: ComponentSelector**
  - Added: When code editor is active, component list is replaced by "File/New" items and inheritable modules (also for Delphi/BCB 5, 6 and 7)
  - Added: RETURN key now emulates double click on palette item

  **Feature: FileCleaner**
  - Fixed: Empty __history and Model directories were not always deleted

  **Feature: UnitSelector**
  - Fixed: Rewritten with much faster and cleaner code
  - Added: Current unit/form is selected by default

  **Feature: UCS4 support for Delphi source files**
  - Added: New feature enables Delphi.Win32 IDE compiler to compile UCS4 files (moved from bcc32pch to DDevExtensions); default: off

  **Feature: OldPalette (Delphi 2005/BDS 2006 only)**
  - Added: This new feature brings old component palette back to BDS IDE

  **Files Modified:** ProjectSettings/, ComponentSelector/, FileCleaner/, UnitSelector/, OldPalette/ (created)

## [1.2] - pre-2026

### Added

- **UnitSelector, CompileBackup, FileCleaner** (pre-2026)

  **Changes Made:**

  **General:**
  - Added: "Tools/DDevExtensions Options..." menu item

  **Feature: UnitSelector**
  - Added: New feature UnitSelector replaces three dialogs "Use Units", "View Units" and "View Forms" by more advanced one that also has Excel export button

  **Feature: CompileBackup**
  - Added: New feature CompileBackup makes backup of all unsaved files when you compile a project. Backuped files are automatically deleted when you save files. When debugger crashes and kills IDE, you still have unsaved files. They have extra file extension .cbk

  **Feature: FileCleaner**
  - Added: New feature FileCleaner deletes .ddp files and empty __history and Model directories

  **Feature: Project Configurations**
  - Fixed: Delphi keeps second copy of version info and overwrites modified when "auto increment version number" is active
  - Fixed: Removed debug code (console window)
  - Added: "Build" number can be applied to all projects
  - Added: "Days between" calculator that returns number of days since project file was created or user defined date
  - Added: Increment Versioninfo page
  - Added: "Set Versioninfo..." menu item, former way through "Manage configurations" is still available

  **Feature: ComponentSelector**
  - Added: Optional Hotkey
  - Added: Height of popup list is now adjusted depending on number of listed components

  **Files Modified:**
  - Created: UnitSelector/, CompileBackup/, FileCleaner/
  - Modified: Main.pas, ProjectSettings/, ComponentSelector/

## [1.1] - pre-2026

### Added

- **Project Configurations & CompilerProgress** (pre-2026)

  **Changes Made:**

  **General:**
  - Added: Fixes the ALT+F12 form/text view bug
  - Added: Fixes editor focus bug after desktop state change (Sets focus back to editor)

  **Feature: ComponentSelector**
  - Added: "Simple search" mode (AnsiStartsText)
  - Added: Sort by palette name (default)
  - Added: Prevention for multiple RegisterComponents() calls for one component
  - Added: Delphi 2005 and BDS 2006 support for all personalities
  - Added: Improved auto selection

  **Feature: Project Configurations (Delphi, BCB and BDS Delphi/Delphi.NET personality)**
  - Added: New feature Project Configurations manages different project configurations for project or set of projects. Also allows you to set version information for multiple projects

  **Feature: CompilerProgress**
  - Added: New feature CompileProgress shows progressbar during compilation of project and introduces "auto close after successful compile" checkbox for Delphi/BCB 5, 6 and 7

  **Files Modified:**
  - Created: ProjectSettings/, CompileProgress/
  - Modified: Main.pas, ComponentSelector/, Editor/

## [1.0] - pre-2026

### Added

- **Initial Release (Andreas Hausladen)** (pre-2026)

  **Context:** Split from DelphiSpeedUp 1.92 to create separate DDevExtensions package.

  **Changes Made:**
  - Split DelphiSpeedUp 1.92 into DelphiSpeedUp 1.95 and DDevExtensions 1.0
  - Initial ComponentSelector feature for quick component search

  **Result:** First release of DDevExtensions as standalone IDE extension package.

  **Files Modified:** Initial project structure created

---

*This changelog consolidates information from Changes.txt (v1.0-3.9.1), README.md (detailed version descriptions), and git commit history. All versions from the project's inception through current development are documented above.*
