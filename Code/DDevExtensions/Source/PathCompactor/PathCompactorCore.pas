{******************************************************************************}
{*                                                                            *}
{* DDevExtensions                                                             *}
{*                                                                            *}
{* (C) 2006-2024 Andreas Hausladen                                            *}
{* (C) 2026 Ian Branch, Claude code                                           *}
{*                                                                            *}
{******************************************************************************}

unit PathCompactorCore;

/// <summary>
/// Pure analysis core for the IDE Path Compactor: expands and normalises the
/// entries of the IDE's per-platform library path values, proposes
/// <c>$(NAME)</c> macro substitutions for repeated directory prefixes, and
/// reports duplicate, missing and undefined-macro entries.
/// </summary>
/// <remarks>
/// RTL-only by design — no ToolsAPI, no VCL and no registry access — so the
/// interesting logic is unit-testable by a standalone console executable, in
/// the same way as <c>ProjectGroupSorterCore</c>. The caller supplies the macro
/// table (see <see cref="TPathCompactorAnalysis.SetMacros"/>), which is what
/// keeps this unit free of the IDE.
///
/// The single most important rule in here is that saving is measured in
/// <b>stored</b> space, never expanded space. Candidates must be generated from
/// expanded ancestors so that a prefix can be matched across entries written in
/// different forms, but an entry already stored as <c>$(BDS)\...</c> has a
/// stored prefix only a few characters long, and re-expressing it under a new
/// variable would make it longer. Scoring in expanded space silently inverts
/// the feature.
/// </remarks>

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections;

type
  /// <summary>Identifies which Library-key value name a path operation targets.</summary>
  TLibraryPathType = (
    /// <summary>"Search Path" registry value (the Library Path).</summary>
    lptSearchPath,
    /// <summary>"Browsing Path" registry value.</summary>
    lptBrowsingPath,
    /// <summary>"Debug DCU Path" registry value.</summary>
    lptDebugDCUPath,
    /// <summary>"HPP Output Directory" registry value.</summary>
    lptHPPOutputDirectory,
    /// <summary>"Namespace Prefixes" registry value.</summary>
    lptNamespacePrefixes,
    /// <summary>"Package DCP Output" registry value.</summary>
    lptPackageDCPOutput,
    /// <summary>"Package DPL Output" registry value.</summary>
    lptPackageDPLOutput,
    /// <summary>"Translated Debug Library Path" registry value.</summary>
    lptTranslatedDebugLibraryPath,
    /// <summary>"Translated Library Path" registry value.</summary>
    lptTranslatedLibraryPath,
    /// <summary>"Translated Resource Path" registry value.</summary>
    lptTranslatedResourcePath
    );

  /// <summary>Helper that exposes the registry value name and display name of a path-type value.</summary>
  TLibraryPathTypeHelper = record helper for TLibraryPathType
    /// <summary>Returns the registry value name corresponding to the path type.</summary>
    /// <returns>The registry value name, such as "Search Path".</returns>
    function ToRegistryValueName: string;
    /// <summary>Returns a user-facing display name for the path type.</summary>
    /// <returns>The display name, such as "Library Path".</returns>
    function ToDisplayName: string;
    /// <summary>Tells whether the value names one folder the compiler writes to, not a list it reads.</summary>
    /// <returns>True for Package DCP Output, Package DPL Output and HPP Output Directory.</returns>
    /// <remarks>Such a folder may not exist until the first build creates it, so it is never "missing".</remarks>
    function IsOutputFolder: Boolean;
  end;

  /// <summary>Raised when the compactor is asked to do something it must refuse.</summary>
  EPathCompactorError = class( Exception );

  /// <summary>Links one path entry to a candidate prefix it matches.</summary>
  TEntryMatch = record
    /// <summary>Index into the analysis's candidate array.</summary>
    CandidateIndex: Integer;
    /// <summary>Length of the RAW text in this entry that the candidate prefix replaces.</summary>
    StoredPrefixLen: Integer;
    /// <summary>Length of the candidate's expanded prefix (used for longest-prefix-wins).</summary>
    ExpandedPrefixLen: Integer;
  end;

  /// <summary>One entry from a semicolon-separated path value, with its analysis state.</summary>
  TPathEntry = record
    /// <summary>Exactly as stored in the registry, macros intact.</summary>
    Raw: string;
    /// <summary>Fully expanded and normalised: absolute, no trailing separator.</summary>
    Expanded: string;
    /// <summary>Contains a build-time macro; never rewritten, never deduplicated.</summary>
    Opaque: Boolean;
    /// <summary>Directory present on disc. False also when existence cannot be determined.</summary>
    Exists: Boolean;
    /// <summary>An earlier entry in the same set expands to the same path.</summary>
    Duplicate: Boolean;
    /// <summary>References a macro that resolves nowhere at all — not deferred, simply dead.</summary>
    UndefinedMacro: Boolean;
    /// <summary>
    /// References a macro that does not resolve the same in both IDE bitnesses ( one list
    /// only, or different values ).  Reported and left as it is: the entry is live in the
    /// other IDE, so the fix is to define the variable the same in both lists.
    /// </summary>
    DivergentMacro: Boolean;
    /// <summary>Proposed replacement for Raw; empty means unchanged.</summary>
    NewRaw: string;
    /// <summary>Proposed for removal (duplicate or missing).</summary>
    Drop: Boolean;
    /// <summary>Candidate prefixes this entry matches, with their stored-space cost.</summary>
    Matches: TArray<TEntryMatch>;
  end;

  /// <summary>A candidate directory prefix that could be replaced by a $(NAME) macro.</summary>
  TVarCandidate = record
    /// <summary>Variable name without the surrounding <c>$(</c> and <c>)</c>.</summary>
    Name: string;
    /// <summary>Expanded prefix, no trailing separator.</summary>
    Prefix: string;
    /// <summary>Number of entries whose expanded path starts with Prefix at a segment boundary.</summary>
    Occurrences: Integer;
    /// <summary>Characters removed from STORED length across the whole scope if accepted.</summary>
    NetSaving: Integer;
    /// <summary>Selected for use by <see cref="TPathCompactorAnalysis.Analyse"/>.</summary>
    Accepted: Boolean;
    /// <summary>An IDE variable or built-in of this name already holds exactly this value.</summary>
    PreExisting: Boolean;
    /// <summary>
    /// An accepted variable the user has kept ticked. Only enabled variables are used in
    /// the rewritten entries; see <see cref="TPathCompactorAnalysis.SetVariableEnabled"/>.
    /// </summary>
    Enabled: Boolean;
  end;

  /// <summary>One platform/path-type registry value and its parsed entries.</summary>
  TPathSet = class( TObject )
  private
    /// <summary>Platform name the value belongs to (e.g. "Win64").</summary>
    FPlatformName: string;
    /// <summary>Path type the value belongs to.</summary>
    FPathType: TLibraryPathType;
    /// <summary>The value exactly as read from the registry.</summary>
    FOriginal: string;
    /// <summary>Parsed entries, in registry order.</summary>
    FEntries: TArray<TPathEntry>;
  public
    /// <summary>Creates the set and splits AValue on semicolons, discarding empty entries.</summary>
    /// <param name="APlatformName">The platform the value belongs to.</param>
    /// <param name="APathType">The path type of the value.</param>
    /// <param name="AValue">The semicolon-separated value as read from the registry.</param>
    constructor Create( const APlatformName: string; APathType: TLibraryPathType;
      const AValue: string );

    /// <summary>Rebuilds the semicolon-separated value from the entries, honouring NewRaw and Drop.</summary>
    /// <remarks>Joins with a plain <c>;</c> and never quotes — Delphi's native format uses no quotes.</remarks>
    /// <returns>The rebuilt semicolon-separated value.</returns>
    /// <exception cref="EPathCompactorError">The number of entries produced differs from KeptCount, so a path would be lost.</exception>
    function BuildResult: string;
    /// <summary>Number of entries that survive into <see cref="BuildResult"/>.</summary>
    /// <returns>The number of entries not marked for removal.</returns>
    function KeptCount: Integer;
    /// <summary>Stored length of the value as it currently stands in the registry.</summary>
    /// <returns>The length of the original value in characters.</returns>
    function OriginalLength: Integer;
    /// <summary>Stored length of the value <see cref="BuildResult"/> would produce.</summary>
    /// <returns>The length of the rebuilt value in characters.</returns>
    function ResultLength: Integer;

    /// <summary>Platform name the value belongs to.</summary>
    property PlatformName: string read FPlatformName;
    /// <summary>Path type the value belongs to.</summary>
    property PathType: TLibraryPathType read FPathType;
    /// <summary>The value exactly as read from the registry.</summary>
    property Original: string read FOriginal;
    /// <summary>Parsed entries, in registry order.</summary>
    property Entries: TArray<TPathEntry> read FEntries write FEntries;
  end;

  /// <summary>
  /// Analyses a collection of path sets, proposes macro variables and rewrites
  /// the entries. Nothing here touches the registry — the caller reads the
  /// values in, and writes <see cref="TPathSet.BuildResult"/> back out.
  /// </summary>
  TPathCompactorAnalysis = class( TObject )
  private
    /// <summary>Owned path sets in the analysis scope.</summary>
    FSets: TObjectList<TPathSet>;
    /// <summary>Macro table (Name=Value), highest precedence first. Never modified.</summary>
    FMacros: TStringList;
    /// <summary>Names that must never be redefined (IDE built-ins and process environment).</summary>
    FReservedNames: TStringList;
    /// <summary>Candidate prefixes discovered by <see cref="GenerateCandidates"/>.</summary>
    FCandidates: TArray<TVarCandidate>;
    /// <summary>Indices into FCandidates, in acceptance order.</summary>
    FAccepted: TArray<Integer>;
    /// <summary>Maximum number of variables to propose.</summary>
    FMaxVariables: Integer;
    /// <summary>Minimum occurrences before a prefix is considered at all.</summary>
    FMinOccurrences: Integer;
    /// <summary>Minimum stored-space saving before a candidate is accepted.</summary>
    FMinNetSaving: Integer;
    /// <summary>When False, <c>$(Platform)</c> entries are treated as opaque.</summary>
    FBakePlatformMacro: Boolean;
    /// <summary>When True, duplicate entries are marked for removal.</summary>
    FRemoveDuplicates: Boolean;
    /// <summary>When True, entries whose directory is absent are marked for removal.</summary>
    FRemoveMissing: Boolean;
    /// <summary>When True, entries referencing a macro that resolves nowhere are marked for removal.</summary>
    FRemoveUndefinedMacros: Boolean;
    /// <summary>Macro names this IDE cannot resolve but the other IDE bitness can.</summary>
    FDivergentNames: TStringList;
    /// <summary>When False, existence is not probed (used by tests, which have no disc layout).</summary>
    FCheckExistence: Boolean;
    /// <summary>Macro names that may be reused as an existing variable; see SetReusableNames.</summary>
    FReusableNames: TStringList;
    /// <summary>True once SetReusableNames has been called: only the listed names are then reused.</summary>
    FRestrictReuse: Boolean;

    /// <summary>Expands, normalises and classifies every entry in every set.</summary>
    procedure ExpandEntries;
    /// <summary>Flags entries whose expanded path repeats earlier in the SAME set.</summary>
    procedure DetectDuplicates;
    /// <summary>Tallies ancestor prefixes across the scope and builds the candidate array.</summary>
    procedure GenerateCandidates;
    /// <summary>Greedily accepts candidates by incremental stored-space saving.</summary>
    procedure SelectVariables;
    /// <summary>Applies the accepted variables, longest expanded prefix first.</summary>
    procedure RewriteEntries;
    /// <summary>Marks entries for removal according to the RemoveDuplicates/RemoveMissing flags.</summary>
    procedure ApplyHygiene;
    /// <summary>Tells whether a raw entry references any macro named by <c>SetDivergentNames</c>.</summary>
    /// <param name="ARaw">The entry as stored.</param>
    /// <returns>True when one of its <c>$(NAME)</c> references is a divergent name.</returns>
    function UsesDivergentMacro( const ARaw: string ): Boolean;

    /// <summary>Stored length of AEntry's raw text once AAcceptedSet has been applied.</summary>
    /// <param name="AEntry">The entry to measure.</param>
    /// <param name="AAcceptedSet">Indices of the candidates taken as accepted.</param>
    /// <returns>
    /// The entry's stored length with its longest matching accepted prefix replaced by $(NAME); its raw length when it is opaque or matches none.
    /// </returns>
    function StoredLengthUnder( const AEntry: TPathEntry;
      const AAcceptedSet: TArray<Integer> ): Integer;
    /// <summary>Total stored-space characters saved across the scope by additionally accepting ACandidate.</summary>
    /// <param name="ACandidateIndex">Index into the candidate array.</param>
    /// <returns>The characters saved; 0 when the candidate is already accepted.</returns>
    function IncrementalSaving( ACandidateIndex: Integer ): Integer;
    /// <summary>Returns the length of the raw prefix of AEntry.Raw that expands to APrefix, or 0.</summary>
    /// <param name="AEntry">The entry whose raw text is examined.</param>
    /// <param name="APrefix">The expanded, normalised prefix.</param>
    /// <returns>The length of the shortest raw segment prefix that expands to APrefix, or 0 when none does.</returns>
    function StoredPrefixLengthFor( const AEntry: TPathEntry; const APrefix: string ): Integer;
    /// <summary>Chooses a unique, legal variable name for APrefix.</summary>
    /// <returns>A legal variable name not used in either IDE list, the environment or this analysis.</returns>
    /// <param name="APrefix">The expanded path prefix the variable will stand for.</param>
    function UniqueVariableName( const APrefix: string ): string;
    /// <summary>Returns the name of an existing macro whose value equals APrefix, or an empty string.</summary>
    /// <returns>The macro's name, or an empty string when none matches.</returns>
    /// <param name="APrefix">The expanded path prefix to find a macro for.</param>
    function ExistingMacroFor( const APrefix: string ): string;
  public
    /// <summary>Creates an empty analysis with the documented defaults.</summary>
    constructor Create;
    /// <summary>Frees the owned path sets and string lists.</summary>
    destructor Destroy; override;

    /// <summary>Replaces the macro table. The supplied list is copied, never retained or modified.</summary>
    /// <param name="AMacros">The Name=Value macro table, highest precedence first.</param>
    procedure SetMacros( AMacros: TStrings );
    /// <summary>Replaces the reserved-name list (IDE built-ins plus the process environment).</summary>
    /// <param name="ANames">The names that must never be redefined.</param>
    procedure SetReservedNames( ANames: TStrings );
    /// <summary>
    /// Supplies the macro names that do not resolve the same in both IDE bitnesses ( defined
    /// in one list only, or in both with different values ). An entry using one of these is
    /// flagged <c>DivergentMacro</c> and made opaque: never removed, never counted as a
    /// duplicate and never rewritten, because this IDE's value says nothing about the other's.
    /// </summary>
    /// <param name="ANames">The macro names that resolve differently, or only, in one IDE bitness.</param>
    procedure SetDivergentNames( ANames: TStrings );
    /// <summary>
    /// Restricts which existing macros may be reused for a prefix. Without this call any
    /// macro in the table is reused. The dialog passes only names that resolve
    /// identically in BOTH IDE bitnesses and in every future session: the IDE built-ins,
    /// variables defined with the same value in both IDE lists, and persisted Windows
    /// variables. A variable only one IDE list defines, or one present only in this
    /// process's environment, would leave the rewritten entries dead elsewhere.
    /// </summary>
    /// <param name="ANames">The reusable names; copied, never retained.</param>
    procedure SetReusableNames( ANames: TStrings );
    /// <summary>
    /// Includes or excludes one accepted variable from the rewrite, and re-runs the
    /// rewrite so <see cref="TPathSet.BuildResult"/> never refers to a variable that
    /// will not be defined.
    /// </summary>
    /// <param name="AIndex">Index into <see cref="AcceptedVariables"/>.</param>
    /// <param name="AEnabled">True to use the variable, False to leave its entries as they were.</param>
    /// <exception cref="EPathCompactorError">AIndex is out of range.</exception>
    procedure SetVariableEnabled( AIndex: Integer; AEnabled: Boolean );
    /// <summary>Adds one platform/path-type value to the analysis scope.</summary>
    /// <exception cref="EPathCompactorError">
    /// Raised for <c>lptNamespacePrefixes</c>, which is a list of unit-scope
    /// prefixes rather than directories; compacting it would corrupt it.
    /// </exception>
    /// <param name="APlatformName">The platform the value belongs to.</param>
    /// <param name="APathType">The path type of the value.</param>
    /// <param name="AValue">The semicolon-separated value as read from the registry.</param>
    procedure AddPathSet( const APlatformName: string; APathType: TLibraryPathType;
      const AValue: string );

    /// <summary>Runs the full analysis: expand, detect, generate, select, rewrite, hygiene.</summary>
    procedure Analyse;

    /// <summary>Returns the accepted candidates, in acceptance order.</summary>
    /// <returns>Copies of the accepted candidates.</returns>
    function AcceptedVariables: TArray<TVarCandidate>;
    /// <summary>Total stored characters across every set before rewriting.</summary>
    /// <returns>The sum of every set's original length.</returns>
    function TotalStoredBefore: Integer;
    /// <summary>Total stored characters across every set after rewriting.</summary>
    /// <returns>The sum of every set's rebuilt length.</returns>
    function TotalStoredAfter: Integer;
    /// <summary>Number of entries flagged as duplicates across the whole scope.</summary>
    /// <returns>The number of duplicate entries.</returns>
    function DuplicateCount: Integer;
    /// <summary>Number of entries whose directory is absent across the whole scope.</summary>
    /// <returns>The number of entries whose directory is absent.</returns>
    function MissingCount: Integer;
    /// <summary>Number of entries referencing a macro that resolves nowhere.</summary>
    /// <returns>The number of entries with an undefined macro.</returns>
    function UndefinedMacroCount: Integer;
    /// <summary>Number of entries whose macro resolves only in the other IDE bitness.</summary>
    /// <returns>The number of entries with a divergent macro.</returns>
    function DivergentMacroCount: Integer;
    /// <summary>Number of entries currently marked for removal.</summary>
    /// <returns>The number of entries marked for removal.</returns>
    function DropCount: Integer;
    /// <summary>Returns a description of every entry currently marked for removal.</summary>
    /// <returns>One line per entry marked for removal.</returns>
    function DropSummary: TArray<string>;

    /// <summary>
    /// Re-tests every entry marked for removal and clears the mark on any that
    /// now passes. Call immediately before writing: a directory can appear
    /// between Analyse and Apply — a share reconnects, an install finishes —
    /// and nothing should be deleted on the strength of a stale probe.
    /// </summary>
    /// <returns>The number of entries rescued (previously marked, now kept).</returns>
    function RevalidateDrops: Integer;

    /// <summary>Owned path sets in the analysis scope.</summary>
    property Sets: TObjectList<TPathSet> read FSets;
    /// <summary>Every candidate considered, whether accepted or not.</summary>
    property Candidates: TArray<TVarCandidate> read FCandidates;

    /// <summary>Maximum number of variables to propose. Default 12.</summary>
    property MaxVariables: Integer read FMaxVariables write FMaxVariables;
    /// <summary>Minimum occurrences before a prefix is considered. Default 2.</summary>
    property MinOccurrences: Integer read FMinOccurrences write FMinOccurrences;
    /// <summary>Minimum stored-space saving before acceptance. Default 40.</summary>
    property MinNetSaving: Integer read FMinNetSaving write FMinNetSaving;
    /// <summary>When False (the default), <c>$(Platform)</c> entries are opaque.</summary>
    property BakePlatformMacro: Boolean read FBakePlatformMacro write FBakePlatformMacro;
    /// <summary>Remove duplicate entries. Default False — detection is always on, removal is opt-in.</summary>
    property RemoveDuplicates: Boolean read FRemoveDuplicates write FRemoveDuplicates;
    /// <summary>Remove entries whose directory is absent. Default False.</summary>
    property RemoveMissing: Boolean read FRemoveMissing write FRemoveMissing;
    /// <summary>
    /// Remove entries referencing a macro that resolves nowhere. Default False.
    /// Never removes a <c>DivergentMacro</c> entry, which is live in the other IDE.
    /// </summary>
    property RemoveUndefinedMacros: Boolean read FRemoveUndefinedMacros
      write FRemoveUndefinedMacros;
    /// <summary>Probe the file system for entry existence. Default True; tests set False.</summary>
    property CheckExistence: Boolean read FCheckExistence write FCheckExistence;
  end;

/// <summary>
/// Expands <c>$(NAME)</c> macros in APath using AMacros (Name=Value,
/// case-insensitive). An unknown macro is left intact and terminates the pass
/// ( <c>IDEUtils.ExpandDirMacros</c> has kept an unknown macro too since 3.26.41 ).
/// Cycles are broken by AMaxDepth.
/// </summary>
/// <param name="APath">The text to expand.</param>
/// <param name="AMacros">Name=Value macro table; nil leaves APath unchanged.</param>
/// <param name="AMaxDepth">The most substitutions to make.</param>
/// <returns>APath with the known macros expanded.</returns>
function ExpandLibraryMacros( const APath: string; AMacros: TStrings;
  AMaxDepth: Integer = 16 ): string;

/// <summary>Returns APath absolute, with <c>..</c> resolved and any trailing separator removed.</summary>
/// <remarks>A bare drive root such as <c>D:\</c> keeps its separator.</remarks>
/// <param name="APath">The expanded path.</param>
/// <returns>The normalised path.</returns>
function NormalisePath( const APath: string ): string;

/// <summary>True when APath equals APrefix or continues it at a directory-separator boundary.</summary>
/// <param name="APath">The path to test.</param>
/// <param name="APrefix">The directory prefix.</param>
/// <returns>True when APath starts with APrefix at a segment boundary.</returns>
function StartsWithSegment( const APath, APrefix: string ): Boolean;

/// <summary>True when ASegment is a platform name or a build configuration name.</summary>
/// <param name="ASegment">One path segment.</param>
/// <returns>True for a platform or configuration name.</returns>
function IsPlatformOrConfigToken( const ASegment: string ): Boolean;

/// <summary>
/// True when ASegment is a structural folder name that says nothing about
/// <i>which</i> library a path belongs to — <c>packages</c>, <c>lib</c>,
/// <c>src</c> and the like. Skipped when folding a parent in to break a name
/// collision, so <c>...\tms.vcl.uipack\packages\d13</c> widens to
/// <c>TMS_VCL_UIPACK_D13</c> rather than the useless <c>PACKAGES_D13</c>.
/// </summary>
/// <param name="ASegment">One path segment.</param>
/// <returns>True for a structural folder name.</returns>
function IsNoiseSegment( const ASegment: string ): Boolean;

/// <summary>
/// True when AName is a common word that would be a poor choice for a
/// machine-wide environment variable — <c>SRC</c>, <c>COMMON</c>, <c>CODE</c>
/// and similar. Such a name is harmless inside the IDE's own variable list but
/// collides readily once every process on the machine inherits it.
/// </summary>
/// <param name="AName">A candidate variable name.</param>
/// <returns>True for a common word.</returns>
function IsGenericVariableName( const AName: string ): Boolean;

/// <summary>
/// True when ASegment is nothing but digits and separators — a version folder
/// such as <c>37.0</c>, <c>13</c> or <c>8.0.2</c>. Such a segment names nothing
/// on its own and must not become a variable name.
/// </summary>
/// <param name="ASegment">One path segment.</param>
/// <returns>True when the segment is only digits and separators.</returns>
function IsVersionLikeSegment( const ASegment: string ): Boolean;

/// <summary>
/// Derives a candidate variable name from APrefix's trailing segment, widening
/// to earlier segments while the trailing one is a platform token, a config
/// token or a bare version number — so <c>...\Dcp\Win32</c> yields
/// <c>DCP_WIN32</c> rather than <c>WIN32</c>, and <c>...\Florence\37.0</c>
/// does not yield <c>V37_0</c>.
/// </summary>
/// <param name="AExtraSegments">
/// Additional parent segments to fold in beyond the automatic widening. Used to
/// resolve a collision with a meaningful name rather than a <c>_2</c> suffix.
/// </param>
/// <param name="AMaxLength">Longest name to emit; widened names are allowed to run longer.</param>
/// <param name="APrefix">The expanded directory prefix.</param>
/// <returns>An upper-case variable name; PATH when APrefix has no segments.</returns>
function DeriveVariableName( const APrefix: string; AExtraSegments: Integer = 0;
  AMaxLength: Integer = 0 ): string;

/// <summary>Splits a semicolon-separated path value, trimming entries and discarding empty ones.</summary>
/// <param name="AList">Receives the entries.</param>
/// <param name="AValue">The semicolon-separated value.</param>
procedure SplitPathValue( AList: TStrings; const AValue: string );

/// <summary>
/// Returns the name of the first <c>$(NAME)</c> still present in APath, or an
/// empty string when none remains.
/// </summary>
/// <param name="APath">The text to search.</param>
/// <returns>The macro name without $( and ), or an empty string.</returns>
function FirstMacroName( const APath: string ): string;

/// <summary>
/// Makes each entry of a semicolon-separated folder list absolute against BaseDir by name, never by setting the
/// process's current directory, which every thread of the IDE shares.  Absolute entries are kept and empty ones
/// dropped.
/// </summary>
/// <param name="DirList">The folders, separated by semicolons.</param>
/// <param name="BaseDir">
/// The folder a relative entry is taken from, and whose drive a root-relative <c>\x</c> takes; empty to take the
/// current directory.
/// </param>
/// <returns>The absolute folders, separated by semicolons.</returns>
function AbsoluteDirList( const DirList, BaseDir: string ): string;

/// <summary>
/// Looks for a file in each folder of a list, in order.  Unlike <c>FileSearch</c> it never looks in the current
/// directory first: put that folder in the list where it belongs.
/// </summary>
/// <param name="FileName">
/// The file name, which may carry a relative folder.  A rooted name is only checked, a root-relative <c>\x</c> on
/// BaseDir's drive.
/// </param>
/// <param name="DirList">Absolute folders, separated by semicolons.</param>
/// <param name="BaseDir">The folder whose drive a root-relative name takes; empty for the current drive.</param>
/// <returns>The full name of the first match, or an empty string when there is none.</returns>
function FindFileInDirs( const FileName, DirList, BaseDir: string ): string;

implementation

uses
  System.IOUtils, System.StrUtils;

const
  /// <summary>Registry value names, indexed by TLibraryPathType.</summary>
  PathTypeRegistryNames: array[ TLibraryPathType ] of string = (
    'Search Path',
    'Browsing Path',
    'Debug DCU Path',
    'HPP Output Directory',
    'Namespace Prefixes',
    'Package DCP Output',
    'Package DPL Output',
    'Translated Debug Library Path',
    'Translated Library Path',
    'Translated Resource Path'
    );

  /// <summary>User-facing display names, indexed by TLibraryPathType.</summary>
  PathTypeDisplayNames: array[ TLibraryPathType ] of string = (
    'Library Path',
    'Browsing Path',
    'Debug DCU Path',
    'HPP Output Directory',
    'Namespace Prefixes',
    'Package DCP Output',
    'Package DPL Output',
    'Translated Debug Library Path',
    'Translated Library Path',
    'Translated Resource Path'
    );

  /// <summary>Platform names that must never become a variable name on their own.</summary>
  PlatformTokens    : array[ 0..12 ] of string = (
    'Win32', 'Win64', 'Win64x', 'WinArm64EC', 'Android32', 'Android64',
    'iOSDevice32', 'iOSDevice64', 'iOSSimARM64', 'iOSSimulator',
    'Linux64', 'OSX64', 'OSXARM64'
    );

  /// <summary>Build configuration names that must never become a variable name on their own.</summary>
  ConfigTokens      : array[ 0..1 ] of string = ( 'Debug', 'Release' );

  /// <summary>Structural folder names that identify no particular library.</summary>
  NoiseSegments     : array[ 0..13 ] of string = (
    'packages', 'package', 'lib', 'libs', 'bin', 'src', 'source', 'sources',
    'build', 'out', 'output', 'dcu', 'obj', 'units'
    );

  /// <summary>Names too common to be safe as machine-wide environment variables.</summary>
  GenericNames      : array[ 0..21 ] of string = (
    'SRC', 'SOURCE', 'SOURCES', 'LIB', 'LIBS', 'BIN', 'DATA', 'COMMON', 'CODE',
    'DOC', 'DOCS', 'INCLUDE', 'TEMP', 'TMP', 'HOME', 'ROOT', 'DEV', 'TEST',
    'TESTS', 'BUILD', 'OUT', 'OUTPUT'
    );

  /// <summary>Shortest prefix worth replacing with a macro.</summary>
  MinPrefixLength   = 8;

  /// <summary>Longest generated variable name.</summary>
  MaxVariableNameLength = 16;

  /// <summary>Longest name allowed once segments have been folded in to break a collision.</summary>
  MaxWidenedNameLength = 28;

  /// <summary>How many parent segments may be folded in before falling back to a numeric suffix.</summary>
  MaxWidenSteps     = 3;

  { TLibraryPathTypeHelper }

function TLibraryPathTypeHelper.ToRegistryValueName: string;
begin
  Result            := PathTypeRegistryNames[ Self ];
end;

function TLibraryPathTypeHelper.ToDisplayName: string;
begin
  Result            := PathTypeDisplayNames[ Self ];
end;

function TLibraryPathTypeHelper.IsOutputFolder: Boolean;
begin
  Result            := Self in [ lptHPPOutputDirectory, lptPackageDCPOutput, lptPackageDPLOutput ];
end;

{ Unit-level helpers }

function ExpandLibraryMacros( const APath: string; AMacros: TStrings;
  AMaxDepth: Integer ): string;
var
  Depth, Start, Stop, Index: Integer;
  MacroName         : string;
begin
  Result            := APath;
  if AMacros = nil then
    Exit;

  for Depth := 1 to AMaxDepth do
  begin
    Start           := Pos( '$(', Result );
    if Start = 0 then
      Exit;

    Stop            := Pos( ')', Result, Start + 2 );
    if Stop = 0 then
      Exit;

    MacroName       := Copy( Result, Start + 2, Stop - Start - 2 );
    Index           := AMacros.IndexOfName( MacroName );
    if Index < 0 then
      Exit; // Unknown macro: leave it intact and stop, so the caller can see it.

    Result          := Copy( Result, 1, Start - 1 ) + AMacros.ValueFromIndex[ Index ] +
      Copy( Result, Stop + 1, MaxInt );
  end;
end;

function NormalisePath( const APath: string ): string;
begin
  Result            := Trim( APath );
  if Result = '' then
    Exit;

  // A path still carrying a macro cannot be made absolute; leave it alone.
  if Pos( '$(', Result ) > 0 then
    Exit;

  try
    Result          := TPath.GetFullPath( Result );
  except
    // Malformed paths are left as they were rather than aborting the analysis.
  end;

  // Strip a trailing separator, but never from a bare drive root such as "D:\".
  if ( Length( Result ) > 3 ) and ( Result[ Length( Result ) ] = PathDelim ) then
    SetLength( Result, Length( Result ) - 1 );
end;

function StartsWithSegment( const APath, APrefix: string ): Boolean;
begin
  Result            := False;
  if ( APrefix = '' ) or ( Length( APath ) < Length( APrefix ) ) then
    Exit;

  if not SameText( Copy( APath, 1, Length( APrefix ) ), APrefix ) then
    Exit;

  Result            := ( Length( APath ) = Length( APrefix ) ) or
    ( APath[ Length( APrefix ) + 1 ] = PathDelim );
end;

function IsPlatformOrConfigToken( const ASegment: string ): Boolean;
var
  I                 : Integer;
begin
  Result            := True;
  for I := Low( PlatformTokens ) to High( PlatformTokens ) do
    if SameText( ASegment, PlatformTokens[ I ] ) then
      Exit;
  for I := Low( ConfigTokens ) to High( ConfigTokens ) do
    if SameText( ASegment, ConfigTokens[ I ] ) then
      Exit;
  Result            := False;
end;

function IsVersionLikeSegment( const ASegment: string ): Boolean;
var
  I                 : Integer;
  HasDigit          : Boolean;
begin
  Result            := False;
  HasDigit          := False;
  if ASegment = '' then
    Exit;

  for I := 1 to Length( ASegment ) do
  begin
    if CharInSet( ASegment[ I ], [ '0'..'9' ] ) then
      HasDigit      := True
    else if not CharInSet( ASegment[ I ], [ '.', '-', '_', ' ' ] ) then
      Exit;
  end;

  Result            := HasDigit;
end;

function IsNoiseSegment( const ASegment: string ): Boolean;
var
  I                 : Integer;
begin
  Result            := True;
  for I := Low( NoiseSegments ) to High( NoiseSegments ) do
    if SameText( ASegment, NoiseSegments[ I ] ) then
      Exit;
  Result            := False;
end;

function IsGenericVariableName( const AName: string ): Boolean;
var
  I                 : Integer;
begin
  Result            := True;
  for I := Low( GenericNames ) to High( GenericNames ) do
    if SameText( AName, GenericNames[ I ] ) then
      Exit;
  Result            := False;
end;

function DeriveVariableName( const APrefix: string; AExtraSegments: Integer;
  AMaxLength: Integer ): string;
var
  Segments          : TArray<string>;
  Chosen            : TArray<Integer>;
  Last, First, Next, I, J, Limit: Integer;
  Raw               : string;
  Ch                : Char;
begin
  Segments          := APrefix.Split( [ PathDelim ] );

  Last              := High( Segments );
  while ( Last > 0 ) and ( Segments[ Last ] = '' ) do
    Dec( Last );
  if Last < 0 then
    Exit( 'PATH' );

  // Widen while the trailing segment names nothing on its own: a platform or
  // config token ("...\Dcp\Win32" -> DCP_WIN32, not WIN32) or a bare version
  // folder ("...\Florence\37.0" -> FLORENCE_37_0, not V37_0).
  First             := Last;
  while ( First > 0 ) and
    ( IsPlatformOrConfigToken( Segments[ First ] ) or
    IsVersionLikeSegment( Segments[ First ] ) ) do
    Dec( First );

  // Everything from First to Last is part of the base name: the trailing
  // segment plus any token/version segments the loop above reached past.
  SetLength( Chosen, 0 );
  for I := First to Last do
  begin
    SetLength( Chosen, Length( Chosen ) + 1 );
    Chosen[ High( Chosen ) ] := I;
  end;

  // Fold in further parents on request, to break a collision with a name that
  // actually distinguishes the two paths instead of a bare _2 - skipping any
  // parent that names nothing. "37.0" folded in to break a clash on "source"
  // gives V37_0_SOURCE, no better than the suffix it replaced; "packages"
  // folded in gives PACKAGES_D13, which identifies no library at all. Reach
  // past both to a segment that actually names something.
  Next              := First;
  for I := 1 to AExtraSegments do
  begin
    if Next <= 1 then
      Break;
    Dec( Next );
    while ( Next > 1 ) and
      ( IsPlatformOrConfigToken( Segments[ Next ] ) or
      IsVersionLikeSegment( Segments[ Next ] ) or
      IsNoiseSegment( Segments[ Next ] ) ) do
      Dec( Next );

    // Prepend it, keeping path order.
    SetLength( Chosen, Length( Chosen ) + 1 );
    for J := High( Chosen ) downto 1 do
      Chosen[ J ]   := Chosen[ J - 1 ];
    Chosen[ 0 ]     := Next;
  end;

  Raw               := '';
  for J := Low( Chosen ) to High( Chosen ) do
  begin
    if Raw <> '' then
      Raw           := Raw + '_';
    Raw             := Raw + Segments[ Chosen[ J ] ];
  end;

  Result            := '';
  for J := 1 to Length( Raw ) do
  begin
    Ch              := Raw[ J ];
    if CharInSet( Ch, [ 'A'..'Z', 'a'..'z', '0'..'9' ] ) then
      Result        := Result + UpCase( Ch )
    else
      Result        := Result + '_';
  end;

  // A name must start with a letter to be a legal macro identifier.
  if ( Result = '' ) or not CharInSet( Result[ 1 ], [ 'A'..'Z' ] ) then
    Result          := 'V' + Result;

  Limit             := AMaxLength;
  if Limit <= 0 then
    if AExtraSegments > 0 then
      Limit         := MaxWidenedNameLength
    else
      Limit         := MaxVariableNameLength;

  if Length( Result ) > Limit then
    SetLength( Result, Limit );

  // Never end on a separator left behind by truncation.
  while ( Result <> '' ) and ( Result[ Length( Result ) ] = '_' ) do
    SetLength( Result, Length( Result ) - 1 );
end;

procedure SplitPathValue( AList: TStrings; const AValue: string );
var
  Parts             : TArray<string>;
  I                 : Integer;
  Item              : string;
begin
  AList.Clear;
  Parts             := AValue.Split( [ ';' ] );
  for I := Low( Parts ) to High( Parts ) do
  begin
    // The IDE stores paths unquoted, but tolerate quotes on the read side.
    Item            := Trim( Parts[ I ] ).DeQuotedString( '"' );
    Item            := Trim( Item );
    if Item <> '' then
      AList.Add( Item );
  end;
end;

function FirstMacroName( const APath: string ): string;
var
  Start, Stop       : Integer;
begin
  Result            := '';
  Start             := Pos( '$(', APath );
  if Start = 0 then
    Exit;
  Stop              := Pos( ')', APath, Start + 2 );
  if Stop = 0 then
    Exit;
  Result            := Copy( APath, Start + 2, Stop - Start - 2 );
end;

/// <summary>True for a drive-absolute (<c>C:\x</c>) or UNC (<c>\\server\share</c>) path.</summary>
/// <param name="APath">An expanded path.</param>
/// <returns>False for a relative or root-relative (<c>\x</c>) path.</returns>
function IsAbsolutePath( const APath: string ): Boolean;
begin
  var Path          := Trim( APath );
  Result            := ( ( Length( Path ) >= 3 ) and CharInSet( Path[ 1 ], [ 'A'..'Z', 'a'..'z' ] ) and ( Path[ 2 ] = ':' ) and
    CharInSet( Path[ 3 ], [ '\', '/' ] ) ) or StartsText( '\\', Path );
end;

{ TPathSet }

constructor TPathSet.Create( const APlatformName: string; APathType: TLibraryPathType;
  const AValue: string );
var
  List              : TStringList;
  I                 : Integer;
begin
  inherited Create;
  FPlatformName     := APlatformName;
  FPathType         := APathType;
  FOriginal         := AValue;

  List              := TStringList.Create;
  try
    SplitPathValue( List, AValue );
    SetLength( FEntries, List.Count );
    for I := 0 to List.Count - 1 do
      FEntries[ I ].Raw := List[ I ];
  finally
    List.Free;
  end;
end;

function TPathSet.BuildResult: string;
var
  I, Expected       : Integer;
  Item              : string;
  Count             : Integer;
begin
  Result            := '';
  Count             := 0;
  var Changed       := False;
  for I := Low( FEntries ) to High( FEntries ) do
  begin
    if FEntries[ I ].Drop or ( ( FEntries[ I ].NewRaw <> '' ) and ( FEntries[ I ].NewRaw <> FEntries[ I ].Raw ) ) then
      Changed       := True;
    if FEntries[ I ].Drop then
      Continue;

    if FEntries[ I ].NewRaw <> '' then
      Item          := FEntries[ I ].NewRaw
    else
      Item          := FEntries[ I ].Raw;

    if Result = '' then
      Result        := Item
    else
      Result        := Result + ';' + Item;
    Inc( Count );
  end;

  // Losing a library path silently is the worst failure this feature has, so
  // verify the count the way TLibraryPathHandler.SortPaths does.
  Expected          := KeptCount;
  if Count <> Expected then
    raise EPathCompactorError.CreateFmt(
      'Path count mismatch while rebuilding %s / %s: expected %d, produced %d',
      [ FPlatformName, FPathType.ToDisplayName, Expected, Count ] );

  // Nothing dropped or rewritten: the stored value is kept as it is, so a set that differs only in the
  // splitter's tidying ( spaces, empty entries ) is neither rewritten nor backed up.
  if not Changed then
    Result          := FOriginal;
end;

function TPathSet.KeptCount: Integer;
var
  I                 : Integer;
begin
  Result            := 0;
  for I := Low( FEntries ) to High( FEntries ) do
    if not FEntries[ I ].Drop then
      Inc( Result );
end;

function TPathSet.OriginalLength: Integer;
begin
  Result            := Length( FOriginal );
end;

function TPathSet.ResultLength: Integer;
begin
  Result            := Length( BuildResult );
end;

{ TPathCompactorAnalysis }

constructor TPathCompactorAnalysis.Create;
begin
  inherited Create;
  FSets             := TObjectList<TPathSet>.Create( True );

  FMacros           := TStringList.Create;
  FMacros.CaseSensitive := False;
  FMacros.NameValueSeparator := '=';

  FReservedNames    := TStringList.Create;
  FReservedNames.CaseSensitive := False;
  FReservedNames.Duplicates := dupIgnore;
  FReservedNames.Sorted := True;

  FDivergentNames   := TStringList.Create;
  FDivergentNames.CaseSensitive := False;
  FDivergentNames.Duplicates := dupIgnore;
  FDivergentNames.Sorted := True;

  FReusableNames    := TStringList.Create;
  FReusableNames.CaseSensitive := False;
  FReusableNames.Duplicates := dupIgnore;
  FReusableNames.Sorted := True;
  FRestrictReuse    := False;

  FMaxVariables     := 12;
  FMinOccurrences   := 2;
  FMinNetSaving     := 40;
  FBakePlatformMacro := False;
  FRemoveDuplicates := False;
  FRemoveMissing    := False;
  FRemoveUndefinedMacros := False;
  FCheckExistence   := True;
end;

destructor TPathCompactorAnalysis.Destroy;
begin
  FReusableNames.Free;
  FDivergentNames.Free;
  FReservedNames.Free;
  FMacros.Free;
  FSets.Free;
  inherited Destroy;
end;

procedure TPathCompactorAnalysis.SetMacros( AMacros: TStrings );
begin
  FMacros.Clear;
  if AMacros <> nil then
    FMacros.Assign( AMacros );
  FMacros.CaseSensitive := False;
  FMacros.NameValueSeparator := '=';
end;

procedure TPathCompactorAnalysis.SetReservedNames( ANames: TStrings );
var
  I                 : Integer;
begin
  FReservedNames.Clear;
  if ANames = nil then
    Exit;
  for I := 0 to ANames.Count - 1 do
    if Trim( ANames[ I ] ) <> '' then
      FReservedNames.Add( Trim( ANames[ I ] ) );
end;

procedure TPathCompactorAnalysis.SetDivergentNames( ANames: TStrings );
var
  I                 : Integer;
begin
  FDivergentNames.Clear;
  if ANames = nil then
    Exit;
  for I := 0 to ANames.Count - 1 do
    if Trim( ANames[ I ] ) <> '' then
      FDivergentNames.Add( Trim( ANames[ I ] ) );
end;

procedure TPathCompactorAnalysis.SetReusableNames( ANames: TStrings );
begin
  FReusableNames.Clear;
  FRestrictReuse    := True;
  if ( ANames = nil ) then
    Exit;
  for var I := 0 to ANames.Count - 1 do
    if ( Trim( ANames[ I ] ) <> '' ) then
      FReusableNames.Add( Trim( ANames[ I ] ) );
end;

procedure TPathCompactorAnalysis.SetVariableEnabled( AIndex: Integer; AEnabled: Boolean );
begin
  if ( AIndex < Low( FAccepted ) ) or ( AIndex > High( FAccepted ) ) then
    raise EPathCompactorError.CreateFmt( 'No accepted variable has index %d.', [ AIndex ] );
  FCandidates[ FAccepted[ AIndex ] ].Enabled := AEnabled;
  RewriteEntries;
end;

procedure TPathCompactorAnalysis.AddPathSet( const APlatformName: string;
  APathType: TLibraryPathType; const AValue: string );
begin
  // Enforced here rather than only in the dialog: the dialog is not the only
  // caller, and a stale or hand-edited configuration must not reach the
  // compactor with a value that is a unit-scope prefix list, not directories.
  if APathType = lptNamespacePrefixes then
    raise EPathCompactorError.Create(
      'Namespace Prefixes is a list of unit-scope prefixes, not directories, ' +
      'and must never be compacted.' );

  FSets.Add( TPathSet.Create( APlatformName, APathType, AValue ) );
end;

function TPathCompactorAnalysis.UsesDivergentMacro( const ARaw: string ): Boolean;
var
  Start, Stop       : Integer;
begin
  Result            := False;
  Start             := Pos( '$(', ARaw );
  while Start > 0 do
  begin
    Stop            := Pos( ')', ARaw, Start + 2 );
    if Stop = 0 then
      Exit;
    if FDivergentNames.IndexOf( Copy( ARaw, Start + 2, Stop - Start - 2 ) ) >= 0 then
      Exit( True );
    Start           := Pos( '$(', ARaw, Stop + 1 );
  end;
end;

procedure TPathCompactorAnalysis.ExpandEntries;
var
  SetIndex, I       : Integer;
  PathSet           : TPathSet;
  Entries           : TArray<TPathEntry>;
  Expanded          : string;
begin
  for SetIndex := 0 to FSets.Count - 1 do
  begin
    PathSet         := FSets[ SetIndex ];
    Entries         := PathSet.Entries;

    for I := Low( Entries ) to High( Entries ) do
    begin
      // $(Config) and $(LangDir) are always deferred to build time; $(Platform)
      // is too unless the caller has explicitly asked for it to be baked.
      // $(LangDir) is resolved per translation language and appears only in the
      // three Translated* path types — it is genuinely deferred, not undefined,
      // and must not be reported as a dead macro reference.
      Entries[ I ].Opaque :=
        ContainsText( Entries[ I ].Raw, '$(Config)' ) or
        ContainsText( Entries[ I ].Raw, '$(LangDir)' ) or
        ( not FBakePlatformMacro and ContainsText( Entries[ I ].Raw, '$(Platform)' ) );

      // A macro the other IDE bitness defines differently ( or only it defines ) cannot be
      // judged with this IDE's value: two entries that are duplicates here may be different
      // folders there, and a rewrite would bake this IDE's folder into both.  Such an entry
      // is left exactly as it is ( review 2026-12-10, High #4 ).
      if not Entries[ I ].Opaque and UsesDivergentMacro( Entries[ I ].Raw ) then
      begin
        Entries[ I ].Opaque := True;
        Entries[ I ].UndefinedMacro := False;
        Entries[ I ].DivergentMacro := True;
        Entries[ I ].Expanded := Trim( Entries[ I ].Raw );
        Entries[ I ].Exists := False;
        Continue;
      end;

      Expanded      := ExpandLibraryMacros( Entries[ I ].Raw, FMacros );

      // A relative entry resolves against the directory of whatever is being built,
      // not against anything known here. Resolving it against this process's current
      // directory would make it look missing, a duplicate of an unrelated entry, or a
      // candidate for rewriting into an absolute path - so it is left exactly as it is.
      if ( Pos( '$(', Expanded ) = 0 ) and not IsAbsolutePath( Expanded ) then
      begin
        Entries[ I ].Opaque := True;
        Entries[ I ].UndefinedMacro := False;
        Entries[ I ].DivergentMacro := False;
        Entries[ I ].Expanded := Trim( Expanded );
        Entries[ I ].Exists := False;
        Continue;
      end;

      // A macro that resolves nowhere is not "deferred", it simply does not
      // exist — but it still cannot be rewritten, so it is opaque as well. The
      // build-time macros handled above are already opaque and are deliberately
      // never counted here, or every Translated* entry would be a false report.
      Entries[ I ].UndefinedMacro := False;
      Entries[ I ].DivergentMacro := False;

      if ( Pos( '$(', Expanded ) > 0 ) and not Entries[ I ].Opaque then
      begin
        // Distinguish dead from merely divergent: a macro the OTHER IDE bitness
        // defines still resolves there, so the entry is live and must never be
        // removed — the fix for it is to define the variable in both lists.
        if FDivergentNames.IndexOf( FirstMacroName( Expanded ) ) >= 0 then
          Entries[ I ].DivergentMacro := True
        else
          Entries[ I ].UndefinedMacro := True;
        Entries[ I ].Opaque := True;
      end;

      Entries[ I ].Expanded := NormalisePath( Expanded );

      Entries[ I ].Exists := False;
      if FCheckExistence and not Entries[ I ].UndefinedMacro and
        ( Entries[ I ].Expanded <> '' ) then
        Entries[ I ].Exists := TDirectory.Exists( Entries[ I ].Expanded );
    end;

    PathSet.Entries := Entries;
  end;
end;

procedure TPathCompactorAnalysis.DetectDuplicates;
var
  SetIndex, I       : Integer;
  PathSet           : TPathSet;
  Entries           : TArray<TPathEntry>;
  Seen              : TStringList;
begin
  for SetIndex := 0 to FSets.Count - 1 do
  begin
    PathSet         := FSets[ SetIndex ];
    Entries         := PathSet.Entries;

    Seen            := TStringList.Create;
    try
      Seen.CaseSensitive := False;
      Seen.Duplicates := dupIgnore;
      Seen.Sorted   := True;

      for I := Low( Entries ) to High( Entries ) do
      begin
        Entries[ I ].Duplicate := False;
        // Opaque entries are never deduplicated — two $(Config) entries may
        // resolve to different directories at build time.
        if Entries[ I ].Opaque or ( Entries[ I ].Expanded = '' ) then
          Continue;

        if Seen.IndexOf( Entries[ I ].Expanded ) >= 0 then
          Entries[ I ].Duplicate := True
        else
          Seen.Add( Entries[ I ].Expanded );
      end;
    finally
      Seen.Free;
    end;

    PathSet.Entries := Entries;
  end;
end;

function TPathCompactorAnalysis.StoredPrefixLengthFor( const AEntry: TPathEntry;
  const APrefix: string ): Integer;
var
  Segments          : TArray<string>;
  I                 : Integer;
  Trial             : string;
begin
  Result            := 0;
  if APrefix = '' then
    Exit;

  // Find the shortest RAW prefix of the entry that expands to APrefix. For an
  // entry stored as "$(BDS)\source" that is 6 characters, not 46 — which is
  // exactly why saving must be scored here and not in expanded space.
  // Joined by position, so the empty segments that open a UNC path ( \\server\share ) keep their separators.
  Segments          := AEntry.Raw.Split( [ PathDelim ] );
  Trial             := '';
  for I := Low( Segments ) to High( Segments ) do
  begin
    if I = Low( Segments ) then
      Trial         := Segments[ I ]
    else
      Trial         := Trial + PathDelim + Segments[ I ];

    if SameText( NormalisePath( ExpandLibraryMacros( Trial, FMacros ) ), APrefix ) then
      Exit( Length( Trial ) );
  end;
end;

procedure TPathCompactorAnalysis.GenerateCandidates;
var
  Tally             : TDictionary<string, Integer>;
  Canonical         : TDictionary<string, string>;
  SetIndex, I, J, K : Integer;
  PathSet           : TPathSet;
  Entries           : TArray<TPathEntry>;
  Segments          : TArray<string>;
  Prefix            : string;
  Pair              : TPair<string, Integer>;
  Candidate         : TVarCandidate;
  Matches           : TArray<TEntryMatch>;
  StoredLen         : Integer;
  ExistingName      : string;
begin
  SetLength( FCandidates, 0 );
  SetLength( FAccepted, 0 );

  Tally             := TDictionary<string, Integer>.Create;
  Canonical         := TDictionary<string, string>.Create;
  try
    // Ancestors only: a prefix equal to the entry itself saves nothing worth a
    // variable, and walking segments gives boundary alignment for free.
    for SetIndex := 0 to FSets.Count - 1 do
    begin
      Entries       := FSets[ SetIndex ].Entries;
      for I := Low( Entries ) to High( Entries ) do
      begin
        // A dropped entry is not going to be written, so it neither votes for a
        // candidate nor contributes to its saving.
        if Entries[ I ].Opaque or Entries[ I ].Drop or ( Entries[ I ].Expanded = '' ) then
          Continue;

        // Joined by position, so a UNC path keeps its leading \\ ( "", "", server, share, ... ).
        Segments    := Entries[ I ].Expanded.Split( [ PathDelim ] );
        Prefix      := '';
        for J := Low( Segments ) to High( Segments ) - 1 do
        begin
          if J = Low( Segments ) then
            Prefix  := Segments[ J ]
          else
            Prefix  := Prefix + PathDelim + Segments[ J ];

          if Length( Prefix ) < MinPrefixLength then
            Continue;
          // A bare drive root is never worth a variable, nor is a bare server ( \\server ) or a device or
          // long-path prefix ( \\?\C:, \\.\C: ): a UNC prefix starts at \\server\share.
          if ( Length( Prefix ) <= 3 ) or ( Pos( PathDelim, Prefix ) = 0 ) then
            Continue;
          if Prefix.StartsWith( '\\' ) and ( ( J - Low( Segments ) < 3 ) or
            ( ( Prefix.StartsWith( '\\?\' ) or Prefix.StartsWith( '\\.\' ) ) and ( J - Low( Segments ) < 4 ) ) ) then
            Continue;

          // Tally case-insensitively, but remember the first casing seen so the
          // proposed variable value reads the way the user wrote it.
          if Tally.ContainsKey( Prefix.ToLower ) then
            Tally[ Prefix.ToLower ] := Tally[ Prefix.ToLower ] + 1
          else
          begin
            Tally.Add( Prefix.ToLower, 1 );
            Canonical.Add( Prefix.ToLower, Prefix );
          end;
        end;
      end;
    end;

    // Promote the tally into candidates, keeping the original casing by
    // re-deriving it from the first entry that matches.
    for Pair in Tally do
    begin
      if Pair.Value < FMinOccurrences then
        Continue;

      Candidate     := Default( TVarCandidate );
      if not Canonical.TryGetValue( Pair.Key, Candidate.Prefix ) then
        Candidate.Prefix := Pair.Key;
      Candidate.Occurrences := Pair.Value;
      Candidate.Accepted := False;

      // Reuse an existing macro of the same value where one exists, rather than
      // defining a redundant new variable; this is where the real wins are.
      ExistingName  := ExistingMacroFor( Candidate.Prefix );
      if ExistingName <> '' then
      begin
        Candidate.Name := ExistingName;
        Candidate.PreExisting := True;
      end
      else
      begin
        // Provisional name only. The final, collision-free name is assigned at
        // acceptance time (see SelectVariables) so that the highest-value
        // candidate gets the clean name rather than whichever one happened to
        // be generated first — otherwise the 499-use prefix ends up as
        // $(SOURCE_4) while a 50-use one takes $(SOURCE).
        Candidate.Name := DeriveVariableName( Candidate.Prefix );
        Candidate.PreExisting := False;
      end;

      SetLength( FCandidates, Length( FCandidates ) + 1 );
      FCandidates[ High( FCandidates ) ] := Candidate;
    end;
  finally
    Canonical.Free;
    Tally.Free;
  end;

  // Record, per entry, which candidates it matches and what each would cost in
  // stored space. Doing it once keeps the selection loop cheap.
  for SetIndex := 0 to FSets.Count - 1 do
  begin
    PathSet         := FSets[ SetIndex ];
    Entries         := PathSet.Entries;

    for I := Low( Entries ) to High( Entries ) do
    begin
      SetLength( Matches, 0 );
      if not Entries[ I ].Opaque and not Entries[ I ].Drop and ( Entries[ I ].Expanded <> '' ) then
        for K := Low( FCandidates ) to High( FCandidates ) do
          if StartsWithSegment( Entries[ I ].Expanded, FCandidates[ K ].Prefix ) then
          begin
            StoredLen := StoredPrefixLengthFor( Entries[ I ], FCandidates[ K ].Prefix );
            if StoredLen <= 0 then
              Continue;

            SetLength( Matches, Length( Matches ) + 1 );
            Matches[ High( Matches ) ].CandidateIndex := K;
            Matches[ High( Matches ) ].StoredPrefixLen := StoredLen;
            Matches[ High( Matches ) ].ExpandedPrefixLen := Length( FCandidates[ K ].Prefix );
          end;
      Entries[ I ].Matches := Matches;
    end;

    PathSet.Entries := Entries;
  end;
end;

function TPathCompactorAnalysis.StoredLengthUnder( const AEntry: TPathEntry;
  const AAcceptedSet: TArray<Integer> ): Integer;
var
  I, J, BestMatch   : Integer;
begin
  Result            := Length( AEntry.Raw );
  if AEntry.Opaque then
    Exit;

  // Longest accepted expanded prefix wins, so $(GITLAKTHIRD) is not pre-empted
  // by $(GITLAK).
  BestMatch         := -1;
  for I := Low( AEntry.Matches ) to High( AEntry.Matches ) do
    for J := Low( AAcceptedSet ) to High( AAcceptedSet ) do
      if AEntry.Matches[ I ].CandidateIndex = AAcceptedSet[ J ] then
      begin
        if ( BestMatch < 0 ) or
          ( AEntry.Matches[ I ].ExpandedPrefixLen >
          AEntry.Matches[ BestMatch ].ExpandedPrefixLen ) then
          BestMatch := I;
        Break;
      end;

  if BestMatch < 0 then
    Exit;

  Result            := Length( AEntry.Raw ) - AEntry.Matches[ BestMatch ].StoredPrefixLen +
    Length( FCandidates[ AEntry.Matches[ BestMatch ].CandidateIndex ].Name ) + 3;
end;

function TPathCompactorAnalysis.IncrementalSaving( ACandidateIndex: Integer ): Integer;
var
  Trial             : TArray<Integer>;
  SetIndex, I       : Integer;
  Entries           : TArray<TPathEntry>;
begin
  Result            := 0;
  if FCandidates[ ACandidateIndex ].Accepted then
    Exit;

  Trial             := Copy( FAccepted );
  SetLength( Trial, Length( Trial ) + 1 );
  Trial[ High( Trial ) ] := ACandidateIndex;

  for SetIndex := 0 to FSets.Count - 1 do
  begin
    Entries         := FSets[ SetIndex ].Entries;
    for I := Low( Entries ) to High( Entries ) do
    begin
      if Entries[ I ].Drop then
        Continue;
      Inc( Result, StoredLengthUnder( Entries[ I ], FAccepted ) -
        StoredLengthUnder( Entries[ I ], Trial ) );
    end;
  end;
end;

procedure TPathCompactorAnalysis.SelectVariables;
var
  Best, BestGain, Gain, I: Integer;
begin
  while Length( FAccepted ) < FMaxVariables do
  begin
    Best            := -1;
    BestGain        := 0;

    // Re-score after every acceptance: prefixes nest, so a static ranking is
    // wrong the moment the first candidate is taken.
    for I := Low( FCandidates ) to High( FCandidates ) do
    begin
      Gain          := IncrementalSaving( I );
      if Gain > BestGain then
      begin
        BestGain    := Gain;
        Best        := I;
      end;
    end;

    if ( Best < 0 ) or ( BestGain < FMinNetSaving ) then
      Break;

    // Assign the final name now, in descending order of value, so the most
    // valuable prefix gets the unsuffixed name and only genuine collisions
    // between ACCEPTED variables ever pick up a _2/_3 suffix.
    if not FCandidates[ Best ].PreExisting then
      FCandidates[ Best ].Name := UniqueVariableName( FCandidates[ Best ].Prefix );

    FCandidates[ Best ].Accepted := True;
    FCandidates[ Best ].Enabled := True;
    FCandidates[ Best ].NetSaving := BestGain;
    SetLength( FAccepted, Length( FAccepted ) + 1 );
    FAccepted[ High( FAccepted ) ] := Best;
  end;
end;

procedure TPathCompactorAnalysis.RewriteEntries;
var
  SetIndex, I       : Integer;
  PathSet           : TPathSet;
  Entries           : TArray<TPathEntry>;
  J, K, BestMatch   : Integer;
  Candidate         : TVarCandidate;
begin
  for SetIndex := 0 to FSets.Count - 1 do
  begin
    PathSet         := FSets[ SetIndex ];
    Entries         := PathSet.Entries;

    for I := Low( Entries ) to High( Entries ) do
    begin
      Entries[ I ].NewRaw := '';
      if Entries[ I ].Opaque or Entries[ I ].Drop then
        Continue;

      BestMatch     := -1;
      for J := Low( Entries[ I ].Matches ) to High( Entries[ I ].Matches ) do
        for K := Low( FAccepted ) to High( FAccepted ) do
          if ( Entries[ I ].Matches[ J ].CandidateIndex = FAccepted[ K ] ) and FCandidates[ FAccepted[ K ] ].Enabled then
          begin
            if ( BestMatch < 0 ) or
              ( Entries[ I ].Matches[ J ].ExpandedPrefixLen >
              Entries[ I ].Matches[ BestMatch ].ExpandedPrefixLen ) then
              BestMatch := J;
            Break;
          end;

      if BestMatch < 0 then
        Continue;

      Candidate     := FCandidates[ Entries[ I ].Matches[ BestMatch ].CandidateIndex ];

      // Rewrite from the RAW text, replacing the raw prefix that maps to the
      // accepted expanded prefix. Rewriting from the expanded path instead
      // would lengthen every entry that was already stored as a macro.
      Entries[ I ].NewRaw := '$(' + Candidate.Name + ')' +
        Copy( Entries[ I ].Raw, Entries[ I ].Matches[ BestMatch ].StoredPrefixLen + 1, MaxInt );

      // Never emit a change that makes the stored string longer.
      if Length( Entries[ I ].NewRaw ) >= Length( Entries[ I ].Raw ) then
        Entries[ I ].NewRaw := '';
    end;

    PathSet.Entries := Entries;
  end;
end;

procedure TPathCompactorAnalysis.ApplyHygiene;
var
  SetIndex, I       : Integer;
  PathSet           : TPathSet;
  Entries           : TArray<TPathEntry>;
begin
  for SetIndex := 0 to FSets.Count - 1 do
  begin
    PathSet         := FSets[ SetIndex ];
    Entries         := PathSet.Entries;

    for I := Low( Entries ) to High( Entries ) do
    begin
      Entries[ I ].Drop := False;

      // An output folder is one value the compiler writes to: nothing is ever removed
      // from it, or the setting would be written back empty.  A folder not created yet
      // is normal ( review 2026-12-10, paths M2 ), and a dead macro there is a setting
      // to correct, not to blank.
      if PathSet.PathType.IsOutputFolder then
        Continue;

      // A dead macro reference is removable even though it is opaque — there is
      // nothing behind it to preserve. A DIVERGENT one never is.
      if FRemoveUndefinedMacros and Entries[ I ].UndefinedMacro then
      begin
        Entries[ I ].Drop := True;
        Continue;
      end;

      if Entries[ I ].Opaque then
        Continue;

      if FRemoveDuplicates and Entries[ I ].Duplicate then
        Entries[ I ].Drop := True;

      if FRemoveMissing and FCheckExistence and not Entries[ I ].Exists then
        Entries[ I ].Drop := True;
    end;

    PathSet.Entries := Entries;
  end;
end;

function TPathCompactorAnalysis.ExistingMacroFor( const APrefix: string ): string;
var
  I                 : Integer;
  Value             : string;
begin
  Result            := '';
  for I := 0 to FMacros.Count - 1 do
  begin
    if FMacros.Names[ I ] = '' then
      Continue;

    // Only a macro that resolves the same in both IDEs and in every session may be
    // reused; anything else would leave the rewritten entries dead somewhere.
    if FRestrictReuse and ( FReusableNames.IndexOf( FMacros.Names[ I ] ) < 0 ) then
      Continue;

    // Compare fully expanded, so "InterBase=$(BDS)\InterBase2020" is matched
    // by its resolved value rather than its literal text.
    Value           := NormalisePath( ExpandLibraryMacros( FMacros.ValueFromIndex[ I ], FMacros ) );
    if ( Value <> '' ) and SameText( Value, APrefix ) then
      Exit( FMacros.Names[ I ] );
  end;
end;

function TPathCompactorAnalysis.UniqueVariableName( const APrefix: string ): string;
var
  Base              : string;
  Suffix, I, Widen  : Integer;
  Taken             : Boolean;

  function NameIsTaken( const AName: string ): Boolean;
  var
    K               : Integer;
  begin
    Result          := True;

    // Never shadow an IDE built-in or a process environment variable.
    if FReservedNames.IndexOf( AName ) >= 0 then
      Exit;
    // Nor an existing IDE variable holding a different value.
    if FMacros.IndexOfName( AName ) >= 0 then
      Exit;
    // Nor a variable only the OTHER IDE bitness defines: the new variable is written
    // to both lists, and would replace that IDE's value.
    if ( FDivergentNames.IndexOf( AName ) >= 0 ) then
      Exit;
    // Only ALREADY-ACCEPTED variables can genuinely collide.
    for K := Low( FAccepted ) to High( FAccepted ) do
      if SameText( FCandidates[ FAccepted[ K ] ].Name, AName ) then
        Exit;

    Result          := False;
  end;

begin
  // Prefer a name that distinguishes the path: fold in another parent segment
  // before resorting to a numeric suffix, so two libraries that both end in
  // "...\Delphi 13 Florence\37.0" get their own names rather than X and X_2.
  for Widen := 0 to MaxWidenSteps do
  begin
    Result          := DeriveVariableName( APrefix, Widen );
    if not NameIsTaken( Result ) then
      Exit;
  end;

  Base              := DeriveVariableName( APrefix, MaxWidenSteps );
  Result            := Base;
  Suffix            := 1;

  repeat
    Taken           := False;

    // Never shadow an IDE built-in or a process environment variable: the
    // IDE's own expander consults the process environment first, so shadowing
    // one would break path resolution well beyond this feature.
    if FReservedNames.IndexOf( Result ) >= 0 then
      Taken         := True;

    // Nor an existing IDE variable holding a different value.
    if not Taken and ( FMacros.IndexOfName( Result ) >= 0 ) then
      Taken         := True;

    // Nor a variable only the other IDE bitness defines.
    if not Taken and ( FDivergentNames.IndexOf( Result ) >= 0 ) then
      Taken         := True;

    // Only ALREADY-ACCEPTED variables can genuinely collide. Testing every
    // candidate would compare against provisional names — including this
    // candidate's own — so every name would pick up a needless _2 suffix.
    if not Taken then
      for I := Low( FAccepted ) to High( FAccepted ) do
        if SameText( FCandidates[ FAccepted[ I ] ].Name, Result ) then
        begin
          Taken     := True;
          Break;
        end;

    if Taken then
    begin
      Inc( Suffix );
      Result        := Base + '_' + IntToStr( Suffix );
    end;
  until not Taken;
end;

procedure TPathCompactorAnalysis.Analyse;
begin
  ExpandEntries;
  DetectDuplicates;

  // Hygiene BEFORE candidate selection. An entry that is about to be removed
  // must not vote for a variable: doing so can define a variable whose every
  // user then disappears, and it overstates the saving by counting characters
  // that were never going to be written.
  ApplyHygiene;

  GenerateCandidates;
  SelectVariables;
  RewriteEntries;
end;

function TPathCompactorAnalysis.AcceptedVariables: TArray<TVarCandidate>;
var
  I                 : Integer;
begin
  SetLength( Result, Length( FAccepted ) );
  for I := Low( FAccepted ) to High( FAccepted ) do
    Result[ I ]     := FCandidates[ FAccepted[ I ] ];
end;

function TPathCompactorAnalysis.TotalStoredBefore: Integer;
var
  I                 : Integer;
begin
  Result            := 0;
  for I := 0 to FSets.Count - 1 do
    Inc( Result, FSets[ I ].OriginalLength );
end;

function TPathCompactorAnalysis.TotalStoredAfter: Integer;
var
  I                 : Integer;
begin
  Result            := 0;
  for I := 0 to FSets.Count - 1 do
    Inc( Result, FSets[ I ].ResultLength );
end;

function TPathCompactorAnalysis.DuplicateCount: Integer;
var
  SetIndex, I       : Integer;
  Entries           : TArray<TPathEntry>;
begin
  Result            := 0;
  for SetIndex := 0 to FSets.Count - 1 do
  begin
    Entries         := FSets[ SetIndex ].Entries;
    for I := Low( Entries ) to High( Entries ) do
      if Entries[ I ].Duplicate then
        Inc( Result );
  end;
end;

function TPathCompactorAnalysis.MissingCount: Integer;
var
  SetIndex, I       : Integer;
  Entries           : TArray<TPathEntry>;
begin
  Result            := 0;
  if not FCheckExistence then
    Exit;

  for SetIndex := 0 to FSets.Count - 1 do
  begin
    // An output folder not created yet is normal, not "missing" ( see ApplyHygiene ).
    if FSets[ SetIndex ].PathType.IsOutputFolder then
      Continue;
    Entries         := FSets[ SetIndex ].Entries;
    for I := Low( Entries ) to High( Entries ) do
      if not Entries[ I ].Opaque and not Entries[ I ].Exists then
        Inc( Result );
  end;
end;

function TPathCompactorAnalysis.RevalidateDrops: Integer;
var
  SetIndex, I       : Integer;
  PathSet           : TPathSet;
  Entries           : TArray<TPathEntry>;
  Expanded          : string;
  StillGone         : Boolean;
begin
  Result            := 0;

  for SetIndex := 0 to FSets.Count - 1 do
  begin
    PathSet         := FSets[ SetIndex ];
    Entries         := PathSet.Entries;

    for I := Low( Entries ) to High( Entries ) do
    begin
      if not Entries[ I ].Drop then
        Continue;

      // A duplicate cannot stop being a duplicate, so only the two disc- and
      // macro-dependent reasons are worth re-testing.
      if Entries[ I ].UndefinedMacro then
      begin
        Expanded    := ExpandLibraryMacros( Entries[ I ].Raw, FMacros );
        StillGone   := Pos( '$(', Expanded ) > 0;
        if not StillGone then
        begin
          // The macro resolves now; keep the entry and correct its state.
          Entries[ I ].Drop := False;
          Entries[ I ].UndefinedMacro := False;
          Entries[ I ].Expanded := NormalisePath( Expanded );
          Inc( Result );
        end;
      end
      else if not Entries[ I ].Duplicate and FCheckExistence then
      begin
        // Re-probe the file system: a share may have reconnected, or an
        // installer finished, since the analysis ran.
        if ( Entries[ I ].Expanded <> '' ) and TDirectory.Exists( Entries[ I ].Expanded ) then
        begin
          Entries[ I ].Drop := False;
          Entries[ I ].Exists := True;
          Inc( Result );
        end;
      end;
    end;

    PathSet.Entries := Entries;
  end;
end;

function TPathCompactorAnalysis.DropCount: Integer;
var
  SetIndex, I       : Integer;
  Entries           : TArray<TPathEntry>;
begin
  Result            := 0;
  for SetIndex := 0 to FSets.Count - 1 do
  begin
    Entries         := FSets[ SetIndex ].Entries;
    for I := Low( Entries ) to High( Entries ) do
      if Entries[ I ].Drop then
        Inc( Result );
  end;
end;

function TPathCompactorAnalysis.DropSummary: TArray<string>;
var
  SetIndex, I       : Integer;
  PathSet           : TPathSet;
  Entries           : TArray<TPathEntry>;
  Reason            : string;
begin
  SetLength( Result, 0 );
  for SetIndex := 0 to FSets.Count - 1 do
  begin
    PathSet         := FSets[ SetIndex ];
    Entries         := PathSet.Entries;
    for I := Low( Entries ) to High( Entries ) do
    begin
      if not Entries[ I ].Drop then
        Continue;

      if Entries[ I ].UndefinedMacro then
        Reason      := 'undefined macro'
      else if Entries[ I ].Duplicate then
        Reason      := 'duplicate'
      else
        Reason      := 'directory missing';

      SetLength( Result, Length( Result ) + 1 );
      Result[ High( Result ) ] := Format( '%s / %s  [%s]  %s',
        [ PathSet.PlatformName, PathSet.PathType.ToDisplayName, Reason, Entries[ I ].Raw ] );
    end;
  end;
end;

function TPathCompactorAnalysis.DivergentMacroCount: Integer;
var
  SetIndex, I       : Integer;
  Entries           : TArray<TPathEntry>;
begin
  Result            := 0;
  for SetIndex := 0 to FSets.Count - 1 do
  begin
    Entries         := FSets[ SetIndex ].Entries;
    for I := Low( Entries ) to High( Entries ) do
      if Entries[ I ].DivergentMacro then
        Inc( Result );
  end;
end;

function TPathCompactorAnalysis.UndefinedMacroCount: Integer;
var
  SetIndex, I       : Integer;
  Entries           : TArray<TPathEntry>;
begin
  Result            := 0;
  for SetIndex := 0 to FSets.Count - 1 do
  begin
    Entries         := FSets[ SetIndex ].Entries;
    for I := Low( Entries ) to High( Entries ) do
      if Entries[ I ].UndefinedMacro then
        Inc( Result );
  end;
end;


/// <summary>
/// True for a name with a drive, a UNC share or a leading separator ( <c>\</c> or <c>/</c> ).  Unlike
/// <c>IsAbsolutePath</c>, a root-relative <c>\x</c> counts: joined to a base folder it would be wrong.
/// </summary>
/// <param name="Path">The name.</param>
/// <returns>True when Path is not to be joined to a base folder.</returns>
function IsRootedSearchName( const Path: string ): Boolean;
begin
  Result            := ( ExtractFileDrive( Path ) <> '' ) or Path.StartsWith( '\' ) or Path.StartsWith( '/' );
end;

/// <summary>
/// Path made independent of the current directory: a relative name is joined to BaseDir, and a root-relative
/// <c>\x</c> takes BaseDir's drive or UNC share, as it did when the current directory was BaseDir.
/// </summary>
/// <param name="Path">The name.</param>
/// <param name="BaseDir">The folder to resolve against; empty to leave Path as it is.</param>
/// <returns>The name, not yet expanded.</returns>
function AnchoredPath( const Path, BaseDir: string ): string;
begin
  if ( BaseDir = '' ) or ( ExtractFileDrive( Path ) <> '' ) or Path.StartsWith( '\\' ) or Path.StartsWith( '//' ) then
    Result          := Path
  else if Path.StartsWith( '\' ) or Path.StartsWith( '/' ) then
    Result          := ExtractFileDrive( BaseDir ) + Path
  else
    Result          := IncludeTrailingPathDelimiter( BaseDir ) + Path;
end;

function AbsoluteDirList( const DirList, BaseDir: string ): string;
begin
  Result            := '';
  for var sDir in DirList.Split( [ ';' ] ) do
  begin
    if sDir = '' then
      Continue;
    if Result <> '' then
      Result        := Result + ';';
    Result          := Result + ExpandFileName( AnchoredPath( sDir, BaseDir ) );
  end;
end;

function FindFileInDirs( const FileName, DirList, BaseDir: string ): string;
begin
  Result            := '';
  if IsRootedSearchName( FileName ) then
  begin
    var sName       := ExpandFileName( AnchoredPath( FileName, BaseDir ) );
    if FileExists( sName ) then
      Result        := sName;
    Exit;
  end;
  for var sDir in DirList.Split( [ ';' ] ) do
  begin
    if sDir = '' then
      Continue;
    var sCandidate  := IncludeTrailingPathDelimiter( sDir ) + FileName;
    if FileExists( sCandidate ) then
      Exit( ExpandFileName( sCandidate ) );
  end;
end;
end.

