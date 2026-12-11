# DDevExtensions Unit Tests

DUnitX test suites for the DDevExtensions cores - the units deliberately kept free of ToolsAPI,
VCL and the IDE so they can be tested outside it.

| Test unit | Unit under test | Tests |
|-----------|-----------------|-------|
| `TestDfmParserDUnitX.pas` | `gllDelphiDFMParser` - lossless DFM parse/serialise | 42 |
| `TestDfmCompareDUnitX.pas` | `gllDfmCompare` - DFM change classification, byte round trip, BOM-free reading, inner assignments | 8 |
| `TestDfmLinkGuardCoreDUnitX.pas` | `DfmLinkGuardCore` - which links to another module a save lost | 12 |
| `TestDfmLinkCheckDUnitX.pas` | `DfmLinkCheck` ( `Tools\DfmNoiseMeasure` ) - links without a target, and lost links today | 10 |
| `TestPathCompactorDUnitX.pas` | `PathCompactorCore` - library-path macro compaction, search-path resolution | 38 |
| `TestProjectGroupSorterDUnitX.pas` | `ProjectGroupSorterCore` - `.groupproj` sorting, already-sorted check | 18 |
| `TestLibraryPathBackupsDUnitX.pas` | `LibraryPathBackups` - shared backup history, legacy import, quarantine | 6 |
| `TestUsesClauseManagerCoreDUnitX.pas` | `UsesClauseManagerCore` - uses-clause placement and entry-by-entry rewrite | 61 |
| `TestDecirculariserCoreDUnitX.pas` | `DecirculariserCore` - circular reference analysis, start-up code, must-keep units, form links, `RemoveUsesEntry`, `UsesEditBetween` | 58 |
| `TestMethodSeparatorsCoreDUnitX.pas` | `MethodSeparatorsCore` - method separator scan and colours | 25 |
| `TestDelphiLexerDUnitX.pas` | `DelphiLexer` - token kinds, line/column contract | 16 |
| `TestDelphiParserContainersDUnitX.pas` | `DelphiParserContainers` - hashtable, lists, dictionary | 5 |
| `TestDelphiExprDUnitX.pas` | `DelphiExpr` - `$IF` expression nodes and parser | 6 |
| `TestDelphiPreprocDUnitX.pas` | `DelphiPreproc` - conditional branch selection | 11 |
| `TestDelphiDesignerParserDUnitX.pas` | `DelphiDesignerParser` - `ParseError` reporting, package clauses at end of input, absolute includes | 6 |
| `TestDeadCodeCoreDUnitX.pas` | `DeadCodeCore` - Dead Code Detector analysis, include files found through the search path, declaration shapes | 17 |
| `TestCodeQualityCoreDUnitX.pas` | `CodeQualityCore` - Code Quality Analyser: missing try/finally, commented-out code, catch-all, magic numbers | 11 |
| `TestCodeStyleCoreDUnitX.pas` | `CodeStyleCore` - Code Style Checker: nesting, long methods, field and variable prefixes, unit scope names, parameter-list length, file order, rule conflicts | 20 |
| `TestUnreachableCodeCoreDUnitX.pas` | `UnreachableCodeCore` - Unreachable Code Detector scan | 14 |
| `TestUnusedUnitCoreDUnitX.pas` | `UnusedUnitCore` - Unused Unit Detector analysis, form words | 17 |
| `TestEmptyEventHandlerCoreDUnitX.pas` | `EmptyEventHandlerCore` - Empty Event Handler Detector analysis | 4 |
| `TestUnitMetricsDUnitX.pas` | `UnitMetrics` - LOC and cyclomatic complexity | 4 |
| `TestExcelExportDUnitX.pas` | `FrmExcelExport.ExcelCellText` / `ExcelSheetName` - formula escaping, sheet names, text columns | 14 |
| `TestVirtTreeHandlerDUnitX.pas` | `VirtTreeHandler` - Win64 property-accessor decoding | 5 (4 on Win32) |
| `TestInterceptDispatchDUnitX.pas` | `InterceptDispatch` - CompileInterceptor registry and dispatch | 14 |
| `TestPluginConfigCoreDUnitX.pas` | `PluginConfigCore` - settings load retry, damaged-file classification, temporary names, the per-node merge of the settings file shared by both IDEs and which nodes really changed | 24 |
| `TestFeatureSwitchesDUnitX.pas` | `FeatureSwitches` - `DDevExtensions.DisabledFeatures` parsing | 6 |
| `TestIDEHashListsDUnitX.pas` | `IDEHashLists` - string hash lists (Win64 hashing), pool reuse after `Clear` | 6 |
| `TestVersionInfoKeysDUnitX.pas` | `VersionInfoKeys` - `VerInfo_Keys` split and join, the project-relative icon path | 8 |
| `TestSimpleXmlDocDUnitX.pas` | `SimpleXmlDoc` - load and save, an empty document, options | 6 |
| `TestFileWatcherDUnitX.pas` | `FileWatcher` - more than 62 folders, rename saves, buffer overflow | 4 |
| `TestHookingDUnitX.pas` | `Hooking` - prologue lengths, `CodeRestore`, full-replace hooks, patch bytes, pattern search, main-thread guard | 9 |
| `TestDirMacrosDUnitX.pas` | `DirMacros` - `$(Name)` expansion; `FrmBase.IsSkippableDfmReadError` | 5 |
| `TestTodoAggregatorCoreDUnitX.pas` | `TodoAggregatorCore` - TODO/FIXME tag recognition | 9 |
| `TestDfmPasConsistencyCoreDUnitX.pas` | `DfmPasConsistencyCore` - DFM/PAS comparison | 12 |
| `TestDependencyViewerCoreDUnitX.pas` | `DependencyViewerCore` - conditionals, cycles, depths, layer rules | 15 |
| `TestImportHookingDUnitX.pas` | `ImportHooking` - import redirection and restoration | 3 |
| `TestParallelBuildCoreDUnitX.pas` | `ParallelBuildCore` - `.dproj` resolution, build plan and schedule, command lines, EurekaLog rules, loaded-package names | 45 |
| `TestParallelBuildRunnerDUnitX.pas` | `ParallelBuildRunner` - real processes, co-ordinator, cancel | 29 |
| `TestStartParameterClassesDUnitX.pas` | `StartParameterClasses` - `.params` file macros round-trip, resolved values stay current, renames | 9 |
| | **Total** | **632 on Win64 ( 2026-12-11 )** |

Some of these units are not RTL-only cores (`VirtTreeHandler`, `FrmExcelExport`, `Hooking`, `ImportHooking`, `FileWatcher`):
the fixtures test them in-process without the IDE.

The hand-rolled console runner `DDevExtUnitTests.dpr` was retired on 2026-10-21; its checks live on in the
DUnitX fixtures above.  All 389 pass (Win64 run of 2026-11-09); `TestDelphiParserContainersDUnitX.TestHashtableCaseSensitive`, red
when first converted, exposed the missing `COMPILERx_UP` defines, since resolved (see `../UnitTestCoverage-Plan.md`).

The rest of this document describes the DFM parser suite specifically.

## Test Application

**Headless (Release):** `DDevExtUnitTestsDUnitX.exe` - console output, an NUnit XML report
(`bin\DDevExtUnitTestsDUnitX-results.xml`, or the file `--xmlfile:` names) and the estate exit code:
0 green, failures + errors capped at 249, 250 when no test ran, 251 when the runner itself failed
(an unknown option included); confirmed leaks count as failures.  This is what CI should call, and what `test_run`
runs as target `DDevExtUnitTestsDUnitX`.  `--run:Unit.TFixture[.Test]` runs one fixture or test.  Debug and Release
both build it.
**Leak checks (2026-11-19):** FastMM5 is the first unit and `GllDUnitX.SuiteRunner` runs the suite twice, a warm-up
pass and a measured pass that checks every test for leaked memory; a flagged test is re-run, and only a leak that
repeats counts.  A fixture must clear in `TearDown` what its `Setup` sets.  No EurekaLog in the runner (its dialog
would block an unattended run): the `.dpr` undoes the `.dproj`'s `EUREKALOG` define.  The TestInsight runner is gone:
TestInsight is no longer in the IDE, and its host exits 0 when no server listens.
**VCL GUI:** build with `GUI_TEST_RUNNER` defined for the DUnitX GUI runner.
**Project:** `DDevExtUnitTestsDUnitX.dpr`
**Test Units:** every `Test*DUnitX.pas` in the table above

## Running Tests

### VCL GUI (Recommended)

Build with `GUI_TEST_RUNNER` defined (opt-in; without it the exe is the console runner below), then
**double-click** `DDevExtUnitTestsDUnitX.exe` to launch the VCL GUI test runner.

Or from RAD Studio IDE:
1. Open `DDevExtUnitTestsDUnitX.dpr`
2. Press **F9** to compile and run
3. Click **Run All** in the GUI

### Console Mode

```bash
bin/DDevExtUnitTestsDUnitX.exe --exitbehavior:Continue
```
Runs the Release build headless: console output, `DDevExtUnitTestsDUnitX-results.xml` beside the
exe, non-zero exit code on red.  One fixture:
`bin/DDevExtUnitTestsDUnitX.exe --run:TestDelphiExprDUnitX.TTestDelphiExpr`.

## DFM Parser Coverage - 42 Tests (All Passing ✅)

### Basic Parsing (4 tests)
- ✓ Simple properties
- ✓ Nested components
- ✓ Inherited keyword
- ✓ Inline keyword

### Round-Trip Verification (2 tests)
- ✓ Simple round-trip (parse → serialize = identical)
- ✓ Nested round-trip

### Property Manipulation (3 tests)
- ✓ Property modification
- ✓ Property deletion
- ✓ Property addition
- ✓ Modify, delete and add all reach the serialised text

### Advanced Value Types (5 tests)
- ✓ Binary data (hex blobs in `{ }`)
- ✓ Collection properties (`< item ... end >`)
- ✓ Multi-line strings (parenthesized lists)
- ✓ Set properties (`[item1, item2]`)
- ✓ Parenthesized lists (`( 'string' 'string' )`)

### Edge Cases (7 tests)
- ✓ Empty DFM files
- ✓ Components with no properties
- ✓ Components with no children
- ✓ Escaped quotes (`''`)
- ✓ Hex color values (`$00FF00FF`)
- ✓ Empty sets (`[]`)
- ✓ Negative numbers

### File Round-Trips (12 tests)

One test per file below, plus a sweep that round-trips every `.dfm` in `TestData`.

**Synthetic Test Files (6):**
- `Simple.dfm` - Basic form with properties
- `Nested.dfm` - Nested components
- `Binary.dfm` - TImage with PNG binary data
- `Collections.dfm` - TListView columns, TActionList actions
- `MultiLineStrings.dfm` - TMemo, TComboBox with multi-line strings
- `Complex.dfm` - PageControl, GroupBox, StringGrid (real-world complexity)

**Real-World Production Files from DBiWorkflow (5):**
- `RealWorld_BackupDialog.dfm` (35 KB) - Multi-line string concatenation with `+`
- `RealWorld_DataModule.dfm` (12 KB) - SVG icon collection with embedded XML
- `RealWorld_LoginDialog.dfm` (7 KB) - PageControl, TabSheets, GroupBoxes
- `RealWorld_PrintForm.dfm` (3 KB) - Print/report components
- `RealWorld_StatusViewer.dfm` (10 KB) - 371 lines, complex layout

## Real-World Test Files

To populate the real-world test files:

```bash
COPY-REAL-WORLD-TESTS.bat
```

This copies 5 production DFM files from `E:\DBiWorkflow Development` to `TestData\`.

## Parser Features Validated

✅ **Lossless Round-Trip**: Parse(text) → Serialize() = identical text (byte-for-byte)
✅ **Line Ending Preservation**: CRLF vs LF detection and preservation
✅ **Whitespace Preservation**: Exact indentation maintained
✅ **Binary Data**: Multi-line hex data in `{ }` with depth tracking
✅ **Collections**: Multi-line collection items in `< >` with depth tracking
✅ **Parenthesized Lists**: String lists in `( )` with depth tracking
✅ **String Concatenation**: Multi-line strings with `+` operator
✅ **Empty Property Values**: Properties where value starts on next line
✅ **Set Properties**: Enum sets in `[ ]`
✅ **Object Keywords**: `object`, `inherited`, `inline`
✅ **Nested Components**: Arbitrary depth component hierarchy

## Parser Implementation

**Location:** `D:\DDevExtensions\DDevExtensions\Shared\PascalParser\gllDelphiDFMParser.pas`

**Key Classes:**
- `TDfmDocument` - Root document (line ending, header/trailer)
- `TDfmComponent` - Component (name, type, properties, children)
- `TDfmProperty` - Property (name, raw value, indent, value kind, `SpaceAfterEquals` for a bare `Name =`)
- `TDfmComponent.OrderIndex` - an inherited component's `[n]`, kept apart from `TypeName`
- `TDelphiDfmParser` - Static parser (`Parse()` and `Serialize()`)

**Design Philosophy:**
- **Raw value storage** - Values stored as exact character sequences
- **No interpretation** - Parser never interprets values
- **Exact fidelity** - Round-trip produces byte-for-byte identical output for IDE-written text ( 324 of 324 real
  DFMs, 2026-11-28, `Tools/DfmNoiseMeasure identity` ); hand-made spacing around `=`, blank lines and a missing
  final line break are normalised
- **Brackets count only outside strings** - where a multi-line value ends is decided by `( [ < {` outside quoted
  text, so `Caption = 'Save (F2)'` is one property ( fixed 2026-11-28 )

## Test Results

**✅ All 42 DFM-parser tests passing** (633 tests across the whole suite on Win64, all passing, 2026-12-11):
- Synthetic test cases covering all DFM features
- Real-world production DFM files from DBiWorkflow (5 files, 67 KB total)

## Next Steps

This parser is production-ready for integration into the **Component Replacer** feature, and is used by the
**DFM Link Guard** ( 3.26.18 ) through `gllDfmCompare`.

---

*Part of DDevExtensions - Delphi IDE Enhancement Suite*
