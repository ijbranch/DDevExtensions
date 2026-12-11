# Changelog

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

> The change record of the `DDevExtUnitTestsDUnitX` test suite (`DDevExtUnitTests`).  Kept beside the suite since
> 2026-10-25 (Ian: "every test suite should have its own change log"); test-only entries recorded before that in the
> repository's `CHANGELOG.md` were moved here the same day.  Product changes, including those that change a product
> unit together with its tests, stay in the repository's `CHANGELOG.md`.

## [In-Service]

### Added

- (2026-12-11) **Shared-code Low tests (3.26.41)** — `TestHookingDUnitX.pas`, `TestIDEHashListsDUnitX.pas`, `TestSimpleXmlDocDUnitX.pas`, `TestFileWatcherDUnitX.pas`, `TestDirMacrosDUnitX.pas` ( new ), `TestPathCompactorDUnitX.pas` ( a comment ), `DDevExtUnitTestsDUnitX.dpr`, `DDevExtUnitTestsDUnitX.dproj`.  `TestFsCallLength`, `TestFindMethodPtrStartsInsideRegion` ( three pages: executable, inaccessible, executable ), `TestCreateOrgCallMethodPtrRefusesWorkerThread`, `TestStringStringHashClearReusesPool`, `TestEmptyDocumentHasNoRoot`, `TestOptionsRoundTrip`, `TestReportsOverflow` ( suspends the watcher's worker while 200 long-named files change, so Windows' buffer overflows; it also proves the watch survives ), and the `TTestDirMacros` fixture ( macro expansion, and which DFM reading errors are skipped, given as TReader wraps them; the review found the first version passed bare reasons only ).  `TestFindMethodPtrStartsInsideRegion` also puts the pattern's first byte at the first page's end, so a match tried there would read the inaccessible page.  The suite links `DirMacros`, `FrmBase` and `HtHint`.  Each fix's mutation is KILLED; a branch for an overflow reported as `ERROR_NOTIFY_ENUM_DIR` SURVIVED and was removed as unproven.  629 tests.
- (2026-12-11) **`TestInnerAssignmentsAnyLineEnd`** — `TestDfmCompareDUnitX.pas`.  Proves `InnerAssignments` splits a multi-line value on CR LF, LF and a lone CR alike; the 3.26.37 split change had survived mutation because the parser joins a CR-only file with CR LF, so no guard test could reach it (604 tests).
- (2026-12-10) **`TestClassAndUnitVarsAreNotLocals`, and three cases added for the second follow-up review** — `DDevExtUnitTests/TestCodeQualityCoreDUnitX.pas`, `DDevExtUnitTests/TestCodeStyleCoreDUnitX.pas`, `DDevExtUnitTests/TestDeadCodeCoreDUnitX.pas`.  New: a `class var`, a `private var` and a unit-level `var` ( after an `external` heading ) are not locals.  `TestProseEndWithSemicolonIsNotCommentedCode` gains "Reads to the end.  Then call Foo;"; `TestLongMethodAfterIfdefBeginsAndNestedRoutine` checks the main block's name after a class's methods, a procedural type, an external and a forward heading; `TestIncludeFileResolvedThroughSearchDirs` gains a name with no extension and `{$I *}`.  Each red before its fix or mutation-proved.  551 tests.
- (2026-12-10) **Six tests for the follow-up review items, and two strengthened** — `DDevExtUnitTests/TestCodeQualityCoreDUnitX.pas`, `DDevExtUnitTests/TestCodeStyleCoreDUnitX.pas`, `DDevExtUnitTests/TestDeadCodeCoreDUnitX.pas`.  New: `TestLocalWithFieldLikeNameIsReported`, `TestProseEndWithSemicolonIsNotCommentedCode`, `TestElseIfChainIsOneLevel`, `TestLongMethodAfterIfdefBeginsAndNestedRoutine`, `TestViolationsAreInFileOrder`, `TestSectionStartsWithNothingOpen`, each red before its fix ( the last proved by mutation ); `TestIncludeFileResolvedThroughSearchDirs` gains `{$I *.inc}`.  `TestProseCommentsAreNotCommentedCode` gains prose with a `;` and a `/// <code>` line ( kills reverting the `///` skip and the whole-word match ), and `TestOwnerHeldCreationsAreNotMissingTryFinally` uses `Self.Items` ( kills dropping the qualified-target branch ).  549 tests.
- (2026-12-10) **`TestCodeQualityCoreDUnitX` ( 5 tests ) and `TestCodeStyleCoreDUnitX` ( 14 tests ), and `TestIncludeFileResolvedThroughSearchDirs`** — `DDevExtUnitTests/TestCodeQualityCoreDUnitX.pas`, `DDevExtUnitTests/TestCodeStyleCoreDUnitX.pas`, `DDevExtUnitTests/TestDeadCodeCoreDUnitX.pas`, `DDevExtUnitTests/DDevExtUnitTestsDUnitX.dpr`, `DDevExtUnitTests/DDevExtUnitTestsDUnitX.dproj`.  The fixtures of the new `CodeQualityCore` and `CodeStyleCore` ( 3.26.26 ), each fix red first on its own assertion; the controls that pass by nature ( an unprotected local still reported, code in comments still reported ) and the side fixes ( an enumeration, an indexed property ) are mutation-proved.  The suite is 543 tests.  `TestEachParameterListIsCountedOnItsOwn` was added after the review: red first, its `out`, repeated-heading and method-body guards mutation-proved; `TestParameterListsOfHeadingsOnly` ( anonymous method, generic constraint, class operator ) after the second, red first.  `TestClassAndUnitVarsAreNotLocals` gained a class with a method before a unit var: the third review claimed the method heading left the var read as a local; the case passed at once ( the class body is a block, so the heading pushes no mark ), and removing the `BlockCount = 0` guard was KILLED by it.
- (2026-12-10) **`TestIsFeatureSwitchedOffMatchesTheSwitchParsing`, red first** — `DDevExtUnitTests/TestFeatureSwitchesDUnitX.pas`.  Proves `FeatureSwitches.IsFeatureSwitchedOff` ( new in 3.26.25, used by the DSU package-cache patch in its `initialization` ) parses the switch as `TFeatureSwitches` does: other case, space separator and a quoted name are switched off; a near-miss name and an empty value are not.  It failed on its first assertion against a stub that returned False, then passed.  Suite: 523 tests.
- (2026-12-10) **`TestVersionInfoKeysDUnitX.pas`: three tests of the project-relative icon path, two red first** — `DDevExtUnitTests/TestVersionInfoKeysDUnitX.pas`.  `TestIconBesideProjectIsBareName` and `TestIconPathResolvesBackToFile` prove `ProjectRelativePath` stores an icon relative to the project folder, so resolving it there gives the file back; against the old expression they failed with `proj\icon.ico`.  `TestIconOnAnotherDriveOrCaseIsHandled` pins the boundaries: another drive and a UNC share are stored whole, and a case difference still gives the bare name.  The fix is recorded in the repository `CHANGELOG.md` (3.26.24).  522 tests.
- (2026-12-10) **`TestStartParameterClassesDUnitX.pas`: eight tests of the Start Parameters `.params` reader and writer** — `DDevExtUnitTests/TestStartParameterClassesDUnitX.pas`, `DDevExtUnitTests/DDevExtUnitTestsDUnitX.dpr`, `DDevExtUnitTests/DDevExtUnitTestsDUnitX.dproj`.  `StartParameterClasses` joins the suite.  Six tests prove a file macro round-trips through `FromFile` ( a new one, a changed file name, one turned into a value, a file an older build wrote with the misspelt `FormFile`, one where an older build left both and its newer `FormFile` must win, and one where it left a stale `FormFile` beside text, which must stay a value ), two that a parameter's resolved value follows its macro's file and its own value.  All eight were red before the 3.26.22 fixes ( the last two against the first fix, which read `FromFile` first and took any `FormFile` as a file macro ).
- (2026-12-10) **`TestParallelBuildCoreDUnitX.pas`: absolute group paths and the shared beside-sources DCU key** — `DDevExtUnitTests/TestParallelBuildCoreDUnitX.pas`.  `TestPlanHonoursAbsoluteGroupPaths` proves a dependency on a project on another drive is kept; `TestDcuLockKeyBesideSourcesIsShared` replaces `TestDcuLockKeyDefaultsToProjectFolder`, which asserted the old per-folder key.  Both were red before the 3.26.22 fixes.
- (2026-12-10) **4 tests for the 3.26.20 fixes, each red first** — `TestDeadCodeCoreDUnitX.pas`, `TestDelphiDesignerParserDUnitX.pas`.  `TestDefaultSectionMethodUsedFromOtherUnitIsNotReported` and `TestMembersAfterBodylessClassKeepTheirClassName` ( three bodyless shapes ) for the Dead Code Detector; `TestPackageWithoutRequiresOrContainsDoesNotHang` parses on a worker thread with a 5-second limit, so a regression fails instead of hanging the run; `TestPackageWithoutRequiresKeepsContains` proves a `contains`-only package keeps its units.  The product fixes are recorded in the repository's `CHANGELOG.md`.
- (2026-11-28) **`TestDfmLinkCheckDUnitX`: 9 tests of `DfmLinkCheck`, the decisions of `DfmNoiseMeasure links`** — `TestDfmLinkCheckDUnitX.pas`, `DDevExtUnitTestsDUnitX.dpr`, `DDevExtUnitTestsDUnitX.dproj`, `README.md`, `STATUS.md`, `TESTS-SUMMARY.md`.  The module index ( own repository first, then every one ), links without a target and their kind, dotted values that are not links, a link to the form's own root ( checked within the form ), a text with no object header, and the five states today of a lost link ( "value elsewhere" only for exactly that value on another property ).  Red first on their own assertions; the own-repository rule, the local-name rule, the own-root check, the dotted-pair shape and the value-elsewhere state are mutation-proved.  Three of the tests came from the review.  Suite 484 to 493.
- (2026-11-28) **13 tests for the DFM parser fixes and the DFM noise measurement core** — `TestDfmParserDUnitX.pas`, `TestDfmNoiseMeasureCoreDUnitX.pas`, `DDevExtUnitTestsDUnitX.dpr`, `DDevExtUnitTestsDUnitX.dproj`.  Suite 460 to 473.  `TTestDelphiDfmParser` gains 7: brackets inside strings, a `)` inside a quoted list item, an unbalanced `<` in a collection item's string, `+` continuation only outside strings, the `[n]` order index, a value on the line after a bare `Name =`, and a stray closing bracket on a malformed line ( from the adversarial review ); all but the `+` test ( which pins behaviour the fix had to keep ) were red on their own assertions before the fix.  New fixture `TTestDfmNoiseMeasureCore` ( 6 ): no changes for identical texts, known noise found with its dotted path, an other-module link told from a same-form link and an image link, one change per reorder, `[n]` and component changes, and the byte-exact round trip.  The new tests compare strings case-sensitively ( `False` ).  Mutation-proved ( all KILLED ): the scanner's string skip, the `+` continuation, the bare `Name =` serialisation and the module-reference check.
- (2026-11-10) **Parallel Build All fixtures** — `TestParallelBuildCoreDUnitX.pas`, `TestParallelBuildRunnerDUnitX.pas`, `DDevExtUnitTestsDUnitX.dpr`, `DDevExtUnitTestsDUnitX.dproj`.  71 tests (suite 389 to 460).  `TTestParallelBuildCore` (42) covers `.dproj` property resolution, DCU keys, the plan's three dependency rules, the schedule (worker limit, shared DCU folder, failure skip, circle, cancel), the exact MSBuild and `ecc32` command lines, environment parsing, compiler and MSBuild output classification and the EurekaLog rules, with hand-typed expected values.  `TTestParallelBuildRunner` (29) runs real processes: `RunCaptured` at each failure layer (program missing gives `Started` False and error 2, a non-zero exit code, a cancel that ends `cmd` and its `ping` child), `CaptureEnvironment` (missing file, failing file, no `FrameworkDir`, a path with a space), the co-ordinator with stand-in build functions (two really running together, never more than the worker count, events on one thread, a raising build function, cancel, free while running) and `MSBuildAction` with command files standing in for MSBuild and `ecc32`.  `TestParseGroupProjects` found a product bug before first use: a self-closing `<Projects .../>` element raised "Index out of bounds (2)", because `TRegEx` drops a trailing group that took no part; fixed in `ParallelBuildCore.ParseGroupProjects`.  Mutation-proved (all KILLED): the worker-limit comparison, the shared-DCU-folder check, the package exclusion in `ShouldRunEurekaLog`, the failed-`ecc32` result, the cancelled flag in `RunCaptured` and the cancel check before `ecc32`.
- (2026-11-09) **4 tests for the preprocessor, expression and lexer fixes**, red before the fixes - `TestDelphiPreprocDUnitX.pas`, `TestDelphiExprDUnitX.pas`, `TestDelphiLexerDUnitX.pas`
- (2026-11-09) **51 tests for the parser and the detector cores**, red before the fixes (mutation-proved for the follow-up's 18) - `TestDeadCodeCoreDUnitX.pas`, `TestUnreachableCodeCoreDUnitX.pas`, `TestUnusedUnitCoreDUnitX.pas`, `TestDelphiDesignerParserDUnitX.pas`, `TestDelphiLexerDUnitX.pas`, `TestDelphiPreprocDUnitX.pas`, `DDevExtUnitTestsDUnitX.dpr`
- (2026-11-09) **Import-hooking fixture**: hooks this executable's own `GetTickCount` import and proves redirection, restoration by `Unhook` and by freeing the list, and failure reporting; red on Win64 before the fix - `TestImportHookingDUnitX.pas`, `DDevExtUnitTestsDUnitX.dpr`, `DDevExtUnitTestsDUnitX.dproj`
- (2026-11-09) **29 tests for the TODO, DFM/PAS and Dependency Viewer cores**, each defect test proven red against the old logic (by running before the fix for the first 21, by mutation for the 8 follow-up tests) - `TestTodoAggregatorCoreDUnitX.pas`, `TestDfmPasConsistencyCoreDUnitX.pas`, `TestDependencyViewerCoreDUnitX.pas`, `DDevExtUnitTestsDUnitX.dpr`
- (2026-11-09) **23 tests for the shared libraries**, all but the patch-bytes guard shown red before their fix: hash tables (Win64 hashing), version-info keys, SimpleXmlDoc load/save, FileWatcher (more than 62 folders, rename saves, no fixed start-up sleeps) and Hooking (ModRM/SIB lengths, `CodeRestore` guard, full-replace install/remove/double install and exact patch bytes) - `TestIDEHashListsDUnitX.pas`, `TestVersionInfoKeysDUnitX.pas`, `TestSimpleXmlDocDUnitX.pas`, `TestFileWatcherDUnitX.pas`, `TestHookingDUnitX.pas`, `DDevExtUnitTestsDUnitX.dpr`
- (2026-11-09) **35 tests (34 on Win32) for the core fixes**, each seen failing against the old behaviour (or a stub mimicking it) first: interceptor registry and dispatch including a non-native exception, settings load retry and locked/damaged classification, unique temporary names, feature switches of other IDE versions and space/quote parsing, Win64 property-accessor decoding - `TestVirtTreeHandlerDUnitX.pas`, `TestInterceptDispatchDUnitX.pas`, `TestPluginConfigCoreDUnitX.pas`, `TestFeatureSwitchesDUnitX.pas`, `DDevExtUnitTestsDUnitX.dpr`
- (2026-11-09) **`TestLibraryPathBackupsDUnitX`**: two writers sharing one file, pinned backups not trimmed, ISO timestamps, legacy-file ids with raw timestamps that survive a save (locale-independent), corrupt-file quarantine, and an older build's file imported read-only - `TestLibraryPathBackupsDUnitX.pas`, `DDevExtUnitTestsDUnitX.dpr`
- (2026-11-09) **Group-sorter tests** for `DependsOnTargets`, sanitised target names, tabs, custom targets, unterminated targets and line-break style - `TestProjectGroupSorterDUnitX.pas`
- (2026-11-09) **Compactor tests** for unticked variables, divergent names, restricted reuse, relative entries and RemoveMissing - `TestPathCompactorDUnitX.pas`
- (2026-11-09) **23 Uses Clause Manager tests** (IFDEF/comment/in-path preservation, own-line `//` comments, stale placements, clause creation and include refusal, UTF-8 offsets, LF buffers, dotted names, wrapping, program refusal, export precision incl. enumeration values, section tracking, provider check, directory resolution) **and one Method Separators test** (header without a body) - `TestUsesClauseManagerCoreDUnitX.pas`, `TestMethodSeparatorsCoreDUnitX.pas`
- (2026-11-09) **`TestExcelExportDUnitX`**: 12 cases proving `ExcelCellText` prefixes text Excel would evaluate (`= + - @`, including "-1+2"), leaves names, paths, numbers and empty text unchanged, and keeps signed numbers ("-5", "-0.3", "+1") numeric - `TestExcelExportDUnitX.pas`, `DDevExtUnitTestsDUnitX.dpr`
- (2026-10-25) **This change log** — `CHANGELOG.md`.  The suite's own record, per the estate rule that every test
  suite has one; test-only history moved in from `..\CHANGELOG.md` ( 9 entries ).

### Changed
- (2026-12-11) **The 26 weak tests strengthened** ( `review-tests.md`, clean-sheet review 2026-12-10 ) — `TestDfmParserDUnitX.pas`, `TestPathCompactorDUnitX.pas`, `TestProjectGroupSorterDUnitX.pas`, `TestSimpleXmlDocDUnitX.pas`, `TestHookingDUnitX.pas`, `TestDelphiLexerDUnitX.pas`.  Each could pass with the behaviour it names broken:
  - the eleven DFM file round trips passed when their TestData file was missing ( `Assert.Pass` ): a missing file now fails, naming it;
  - six DFM value tests checked only a delimiter or a word: each now compares the whole `RawValue` with the source text;
  - PathCompactor: the reserved-name test passed when nothing was proposed ( it now needs a variable ), the round-trip test held for an analysis that rewrote nothing ( it now needs a saving ), and the self-referential macro test pins exactly eight substitutions;
  - ProjectGroupSorter: `Pos( A ) < Pos( B )` passed with A missing; a new `AssertBefore` needs both, once each, in order, and two tests compare the whole sorted file;
  - SimpleXml: the malformed-file and read-only tests took any exception; they now need `EDOMParseError` and `EInOutError`, the documented classes;
  - Hooking: a restore without a redirect is now probed for writes to the target, not only for its count;
  - the Lexer encoding test now pins the read length, which exposed a product defect ( the repository `CHANGELOG.md`, 3.28.46 ).
  Mutations KILLED: the first-block count, the cut-off UTF-8 tail, the macro depth's start, both exception classes.  633 tests ( with the product fix's `TestFileReaderBomFirstBlock`, in the repository `CHANGELOG.md` ).
- (2026-12-08) **Appearance: back to the Aqua Light Slate style** — `DDevExtUnitTestsDUnitX.dproj`, `DDevExtUnitTestsDUnitX.dpr`.  `DDevExtUnitTestsDUnitX` runs in the `Aqua Light Slate` VCL style again, in place of `Windows Modern MountainMist` ( Ian, 2026-12-08: every project, library, package and fork returns to Aqua Light Slate ).  The `.dproj` embeds the style and the `.dpr` selects it; the docs name it.

- (2026-11-28) **`TestDfmNoiseMeasureCoreDUnitX` renamed `TestDfmCompareDUnitX`** ( fixture `TTestDfmCompare` ), following the unit it tests, now `Shared/PascalParser/gllDfmCompare.pas`; the 11 DFM Link Guard tests ( `TestDfmLinkGuardCoreDUnitX.pas` ) are recorded with the feature in the repository's `CHANGELOG.md`; suite 473 to 484 — `TestDfmCompareDUnitX.pas`, `DDevExtUnitTestsDUnitX.dpr`, `DDevExtUnitTestsDUnitX.dproj`, `README.md`, `STATUS.md`, `TESTS-SUMMARY.md`
- (2026-11-19) **The console runner checks every test for leaks under FastMM5, without EurekaLog; the TestInsight runner is gone** (Ian) — `DDevExtUnitTestsDUnitX.dpr`, `DDevExtUnitTestsDUnitX.dproj`, `TestFileWatcherDUnitX.pas`, `TestLibraryPathBackupsDUnitX.pas`, `TestParallelBuildRunnerDUnitX.pas`, `TestPluginConfigCoreDUnitX.pas`, `TestSimpleXmlDocDUnitX.pas`, `README.md`, `TestInsightSettings.ini` (deleted).  The runner is `GllDUnitX.SuiteRunner.RunGllSuite` (a warm-up pass, a measured pass with a FastMM5 leak monitor on every test, a re-run of each flagged test), as in GITLAKLib and the DBiWorkflow suites, with `UseRTTI` still off through `ConfigureRunner`; `D:\gllDUnitX\Source\Gll` joins the unit search path.  The `.dpr` undoes the `.dproj`'s `EUREKALOG` define, as GITLAKLibTests does: EurekaLog was compiled into the runner, where its dialog for any exception blocks an unattended run.  **Why the TestInsight runner went:** the Debug configuration defined `TESTINSIGHT`, so a Debug build ran only the TestInsight host, which exits 0 when no TestInsight server listens (a fake green), and TestInsight was removed from the IDE deliberately; Debug and Release now both build the console runner, and the opt-in `GUI_TEST_RUNNER` stays.  The first run flagged five fixtures that kept string fields past `TearDown` (temporary paths, `FComSpec`, the watched file's expected and reported names); each `TearDown` now clears them.  460 of 460 pass with no leak.
- (2026-11-11) **Appearance: the Windows Modern MountainMist style** — `DDevExtUnitTestsDUnitX.dproj`, `DDevExtUnitTestsDUnitX.dpr`.  The runner `DDevExtUnitTestsDUnitX` embeds and activates the `Windows Modern MountainMist` VCL style in place of `Aqua Light Slate` ( Ian, 2026-11-11: every `.exe` project uses it ).
- (2026-11-09) **The suite's copy of EurekaLog's `EExtraExceptionInfo.pas` names its units in full** (kept in the suite so it needs no EurekaLog source path), and the suite's DCUs now go to `lib\$(Platform)\$(Config)` instead of next to the sources, where 67 stray DCUs had collected - `EExtraExceptionInfo.pas`, `DDevExtUnitTestsDUnitX.dproj`
- (2026-11-09) **Suite documentation updated**: 30 fixtures, 389 tests on Win64 (388 on Win32, one test is Win64-only), corrected paths, the GUI runner is opt-in (`GUI_TEST_RUNNER`), and the characterisation test is now `TestDuplicateUnitNameFirstOneWins` - `README.md`, `STATUS.md`, `TESTS-SUMMARY.md`, `DUNITX-SETUP.md`
- (2026-11-09) **A doc line over 162 characters wrapped** - `TestPluginConfigCoreDUnitX.pas`
- (2026-11-09) **GExperts formatter pass over every test unit** (layout only, proved by an identical token stream before and after) - `TestDeadCodeCoreDUnitX.pas`, `TestDecirculariserCoreDUnitX.pas`, `TestDelphiDesignerParserDUnitX.pas`, `TestDelphiExprDUnitX.pas`, `TestDelphiLexerDUnitX.pas`, `TestDelphiParserContainersDUnitX.pas`, `TestDelphiPreprocDUnitX.pas`, `TestDependencyViewerCoreDUnitX.pas`, and the other test units
- (2026-11-09) **The characterisation test `TestDuplicateUnitNameCurrentlyRaises` became `TestDuplicateUnitNameFirstOneWins`**, pinning the fixed behaviour - `TestUsesClauseManagerCoreDUnitX.pas`

### Removed

- (2026-12-03) **The EurekaLog unit `EExtraExceptionInfo.pas` is no longer in the repository.**  EurekaLog's licence forbids distributing its source, and this repository is public; the suite now compiles the unit from EurekaLog's installed `Source\Extras` folder ( a newer release than the copy ), and `.gitignore` refuses the file.  Older commits still hold the copy. - `EExtraExceptionInfo.pas`, `.gitignore`

## [3.23.15] - 2026-10-21

### Added

- (2026-10-21) **24 unit tests for the separator scan, colour rules and paint throttle.** -
  `DDevExtUnitTests/TestMethodSeparatorsCoreDUnitX.pas` (new), `DDevExtUnitTests/DDevExtUnitTestsDUnitX.dpr`
  Mutation-proved: disabling the comment climb, the generic `record`-constraint check, the `{$ELSE}`
  alternative-header merge and the throttle's boundary each turned exactly the test written for it red.
- (2026-10-19) **22 tests, 138 in the suite; mutation-proved.** - `DDevExtUnitTests/TestDecirculariserCoreDUnitX.pas`,
  `DDevExtUnitTests/README.md`
  Start-up-code detection, `CanAutoRemove`, 13 `RemoveUsesEntry` cases asserting the exact resulting text,
  dotted names and 1-based lines.  Six mutants, one per safety rule (start-up code ignored, the
  `TA = class` / `constructor` false positive, the emptied line left behind, 0-based lines, last-part-only
  name resolution, a swallowed comment), each failed at least one test; the source was restored
  byte-for-byte.

### Changed

- (2026-10-21) **The hand-rolled console suite is now five DUnitX fixtures, and its runner is gone.**  Every check
  in `TestDelphiLexer`, `TestDelphiParserContainers`, `TestDelphiExpr`, `TestDelphiPreproc` and
  `TestUnitMetrics` is a DUnitX assertion that can fail (9, 5, 5, 4 and 4 tests), each fixture
  mutation-proved against its product unit.  `TestDfmParser`'s two checks the DUnitX DFM fixture
  lacked became `TestPropertyEditsReachSerialisedOutput` and `TestFileRoundTrip_EveryTestDataFile`.
  The suite is 191 tests.  - `DDevExtUnitTests/TestDelphiLexerDUnitX.pas`,
  `TestDelphiParserContainersDUnitX.pas`, `TestDelphiExprDUnitX.pas`, `TestDelphiPreprocDUnitX.pas`,
  `TestUnitMetricsDUnitX.pas`, `TestDfmParserDUnitX.pas`, `DDevExtUnitTestsDUnitX.dpr`
- (2026-10-21) **The DFM file round-trip tests passed from `bin` without running.**  They opened a bare relative
  `TestData\` path and `Assert.Pass`ed when it was missing, and the runner is built into `bin`, where it
  is missing.  `TestDataDir` now falls back to `..\DDevExtUnitTests\TestData` beside the exe; a
  serialiser mutation now fails all 12 file tests.  - `DDevExtUnitTests/TestDfmParserDUnitX.pas`

## [3.22.15] - 2026-09-17

### Added

- (2026-09-17) **The DUnitX suite can now run headless, and does.** `DDevExtUnitTestsDUnitX.dpr` hardcoded
  `{$DEFINE TESTINSIGHT}` on line 1 and otherwise built a VCL GUI runner, so there was no way to run
  the tests without the IDE and no exit code for a build server to read. The define is now taken from
  the `.dproj` per configuration, and the `.dpr` selects between three runners:

  | Define | Runner |
  |---|---|
  | `TESTINSIGHT` (Debug config) | TestInsight host - use this while writing tests |
  | `GUI_TEST_RUNNER` | the DUnitX VCL GUI runner, opt-in |
  | neither (Release) | console runner, NUnit XML report, meaningful exit code |

  `TESTINSIGHT` had actually been defined **three** times over - in the `.dpr` and in both the Debug
  and Release `DCC_Define` lists - which is why removing it from one place had no effect. Release now
  carries `RELEASE` only, and `{$MESSAGE FATAL}` catches an attempt to define two runners at once.

  First full headless run: **94 tests found, 94 passed, exit code 0** - DFM parser 32, PathCompactor
  25, ProjectGroupSorter 11, UsesClauseManagerCore 26.

  — `DDevExtUnitTests/DDevExtUnitTestsDUnitX.dpr`, `DDevExtUnitTests/DDevExtUnitTestsDUnitX.dproj`
- (2026-09-17) **`Assert.IgnoreCaseDefault := False` in the runner mainline.** Our `gllDUnitX` fork defaults a
  two-argument string comparison to ignore case, and nothing at the call site reveals it - so a test
  whose subject *is* the casing cannot fail. Checked rather than assumed before adopting it: all 94
  tests still pass with it set, so the weak default was costing this suite nothing today. It is set
  now so that a future test cannot inherit it.

  — `DDevExtUnitTests/DDevExtUnitTestsDUnitX.dpr`
- (2026-09-17) **26 DUnitX tests for `UsesClauseManagerCore`** - the first tests this feature has ever had. They
  cover the exports database (export kinds, interface-only scope, case-insensitive lookup, the reverse
  lookup, RTL/VCL priority tie-breaking, `Clear`), the usage analyser (both uses clauses, interface vs
  implementation identifiers, qualified references) and the refactorer (all four placement outcomes,
  and that the rewritten source really does relocate the unit).

  Mutation-proved rather than assumed: inverting the "only used in implementation" recommendation in
  the core turns exactly two tests red, each on its own assertion.

  — `DDevExtUnitTests/TestUsesClauseManagerCoreDUnitX.pas` (new),
  `DDevExtUnitTests/DDevExtUnitTestsDUnitX.dpr`

## [3.22.11] - 2026-08-31

### Added

- (2026-08-31) **DUnitX fixture `TTestPathCompactor` (25 tests) covering the compactor core.** Includes the regression
  test for the stored-space scoring defect, the platform/config-token naming guard, the core-level refusal
  of `lptNamespacePrefixes`, and two invariants asserted on every fixture: stored length never increases,
  and analyse-rewrite-expand reproduces the original expanded path set minus intentional drops. Wired into
  `DDevExtUnitTestsDUnitX.dpr`; 18/18 green via a standalone `dcc64` console runner. -
  `DDevExtUnitTests/TestPathCompactorDUnitX.pas`, `DDevExtUnitTests/DDevExtUnitTestsDUnitX.dpr`

## [3.21.10] - 2026-07-13

### Added

- (2026-06-30) **DUnitX fixture `TTestProjectGroupSorter` (11 tests) covering the project-group sorter.** Verifies that an unsorted group becomes exactly the canonical sorted form across all three sections, that sorting is idempotent (drives the no-op path), case-insensitive (including the real-world "Scrap / SCtoXX / Store" ordering that bit the manual edit), that per-project `<Dependencies>` and the header/`ProjectExtensions`/`Import` boilerplate survive verbatim, that a group with no `<Target>` section reorders the `<ItemGroup>` without inventing targets, plus CRLF endings, single-project no-op and `LeafName`. Wired into `DDevExtUnitTestsDUnitX.dpr`; links clean in the suite and runtime-verified green (9 logic checks via a standalone `dcc64` console harness, exit 0). — `DDevExtUnitTests/TestProjectGroupSorterDUnitX.pas`, `DDevExtUnitTests/DDevExtUnitTestsDUnitX.dpr`
