unit TestPathCompactorDUnitX;

/// <summary>
/// DUnitX test fixture for <c>PathCompactorCore</c> — the RTL-only analysis
/// behind the IDE Path Compactor. Covers macro expansion, segment-boundary
/// matching, candidate scoring in stored space, variable naming, hygiene
/// detection and the two whole-fixture invariants (stored length never grows,
/// and the expanded path set round-trips).
/// </summary>
/// <remarks>
/// The core takes its macro table from the caller and never touches the
/// registry, so every test here runs against a plain <c>TStringList</c> with no
/// IDE present. Existence probing is switched off throughout — these fixtures
/// describe directory layouts that do not exist on the test machine.
/// </remarks>

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>DUnitX test fixture exercising the path compactor core.</summary>
  [ TestFixture ]
  TTestPathCompactor = class
  public
    /// <summary>An unknown macro is left intact and terminates the pass.</summary>
    [ Test ]
    procedure TestUnknownMacroLeftIntact;
    /// <summary>A self-referential macro hits the depth cap instead of hanging.</summary>
    [ Test ]
    procedure TestSelfReferentialMacroTerminates;
    /// <summary>A prefix only matches at a directory-separator boundary.</summary>
    [ Test ]
    procedure TestSegmentBoundaryMatching;
    /// <summary>Nested prefixes: the rewrite applies the longest accepted prefix.</summary>
    [ Test ]
    procedure TestNestedPrefixesUseLongestAccepted;
    /// <summary>An entry containing $(Config) survives byte-for-byte and is never deduplicated.</summary>
    [ Test ]
    procedure TestOpaqueEntrySurvivesUnchanged;
    /// <summary>Duplicate detection is case-insensitive and ignores a trailing separator.</summary>
    [ Test ]
    procedure TestDuplicateDetectionNormalises;
    /// <summary>A name colliding with an existing variable of a different value gains a suffix.</summary>
    [ Test ]
    procedure TestNameCollisionWithExistingVariable;
    /// <summary>An existing variable equal to the candidate prefix is reused, not redefined.</summary>
    [ Test ]
    procedure TestExistingVariableReused;
    /// <summary>A derived name colliding with a reserved built-in is renamed.</summary>
    [ Test ]
    procedure TestReservedNameIsNeverEmitted;
    /// <summary>Output entry count equals input count minus intentional drops.</summary>
    [ Test ]
    procedure TestEntryCountPreserved;
    /// <summary>A platform or config token never becomes a variable name on its own.</summary>
    [ Test ]
    procedure TestPlatformTokenNaming;
    /// <summary>An entry already stored as a macro is not re-expressed under a new one.</summary>
    [ Test ]
    procedure TestAlreadyMacroisedEntryNotLengthened;
    /// <summary>A candidate equal to a built-in's value is emitted as that built-in.</summary>
    [ Test ]
    procedure TestBuiltInMacroPreferredOverNewVariable;
    /// <summary>Namespace Prefixes is refused by the core, not merely hidden by the dialog.</summary>
    [ Test ]
    procedure TestNamespacePrefixesRefused;
    /// <summary>The supplied macro table is never modified.</summary>
    [ Test ]
    procedure TestMacroTableNotModified;
    /// <summary>Stored length never increases, on a fixture designed to tempt it.</summary>
    [ Test ]
    procedure TestStoredLengthNeverIncreases;
    /// <summary>Duplicate removal is off by default: reported, but nothing dropped.</summary>
    [ Test ]
    procedure TestDuplicateRemovalIsOptIn;
    /// <summary>A dead macro reference is removable; a divergent one never is.</summary>
    [ Test ]
    procedure TestDeadMacroRemovableButDivergentIsNot;
    /// <summary>Revalidation rescues an entry whose macro resolves by the time Apply runs.</summary>
    [ Test ]
    procedure TestRevalidateRescuesResolvedMacro;
    /// <summary>A bare version folder never becomes a variable name on its own.</summary>
    [ Test ]
    procedure TestVersionSegmentNaming;
    /// <summary>Widening skips structural folder names that identify no library.</summary>
    [ Test ]
    procedure TestWideningSkipsNoiseSegments;
    /// <summary>Common words are flagged as poor machine-wide variable names.</summary>
    [ Test ]
    procedure TestGenericNameDetection;
    /// <summary>Two paths with identical tails get distinguishing names, not X and X_2.</summary>
    [ Test ]
    procedure TestCollisionWidensRatherThanSuffixes;
    /// <summary>An entry that will be removed does not vote for a macro variable.</summary>
    [ Test ]
    procedure TestDroppedEntriesDoNotVoteForVariables;
    /// <summary>Analyse then rewrite then expand yields the original expanded set.</summary>
    [ Test ]
    procedure TestRoundTripInvariant;
    /// <summary>
    /// Unticking an accepted variable removes it from every rewritten entry, so the value
    /// written never names a variable that is not being defined (audit E1).
    /// </summary>
    [ Test ]
    procedure TestDisabledVariableIsNotUsed;
    /// <summary>
    /// A new variable never takes a name that only the other IDE's list defines; writing it to
    /// both lists would replace that IDE's value (audit E7).
    /// </summary>
    [ Test ]
    procedure TestDivergentNameNeverTaken;
    /// <summary>
    /// With reuse restricted, a macro outside the reusable set is not reused for its prefix
    /// (a variable only this IDE defines, or a process-only one, audit E2/E15); a listed one is.
    /// </summary>
    [ Test ]
    procedure TestReuseRestrictedToReusableNames;
    /// <summary>
    /// A relative entry is left exactly as stored: never dropped as missing, never rewritten,
    /// never counted as a duplicate (audit E16).
    /// </summary>
    [ Test ]
    procedure TestRelativeEntryLeftAlone;
    /// <summary>With RemoveMissing on, an absent directory is dropped and an existing one kept.</summary>
    [ Test ]
    procedure TestRemoveMissingDropsOnlyAbsentDirectories;
    /// <summary>
    /// Proves cleanup never empties an output-folder value ( Package DCP Output, Package DPL
    /// Output, HPP Output Directory ): a folder the compiler has not created yet is normal there,
    /// and is not counted as missing; neither it nor a dead macro is removed, which wrote the
    /// setting back empty ( review 2026-12-10, paths M2 ).
    /// </summary>
    /// <param name="APathType">The output-folder path type, as its ordinal.</param>
    [ Test ]
    [ NamedTestCase( 'PackageDCPOutput', '5' ) ]
    [ NamedTestCase( 'PackageDPLOutput', '6' ) ]
    [ NamedTestCase( 'HPPOutputDirectory', '3' ) ]
    procedure TestRemoveMissingKeepsMissingOutputFolder( APathType: Integer );
    /// <summary>
    /// Proves an entry using a macro this IDE defines but the other IDE defines DIFFERENTLY is left
    /// alone: judged with this IDE's value, <c>$(X)\Lib</c> looked like a duplicate of a literal path
    /// that is a different folder in the other IDE, so removing that literal broke the other IDE
    /// ( review 2026-12-10, High #4 ).
    /// </summary>
    [ Test ]
    procedure TestDefinedButDivergentMacroIsLeftAlone;
    /// <summary>
    /// Proves <c>AbsoluteDirList</c> resolves a relative entry against the given folder, keeps an absolute one and
    /// drops an empty one, so Open File at Cursor can resolve a project's search path without setting the IDE's
    /// shared current directory ( review 2026-12-10, Low #15 ).
    /// </summary>
    [ Test ]
    procedure TestAbsoluteDirListResolvesAgainstBase;
    /// <summary>
    /// Proves <c>FindFileInDirs</c> never looks in the current directory: with the same file there and in a listed
    /// folder, the listed one is found, and a file only in the current directory is not found at all.
    /// </summary>
    [ Test ]
    procedure TestFindFileInDirsSkipsCurrentDir;
    /// <summary>
    /// Proves UNC entries are compacted: the proposed variable keeps the leading \\ ( the segment join once dropped
    /// it, so no UNC prefix ever matched and junk "server\share" candidates were tallied ), and every
    /// entry is rewritten to use the variable ( review 2026-12-10, paths L6 ); a bare \\server is never proposed.
    /// </summary>
    [ Test ]
    procedure TestUncEntriesAreCompacted;
    /// <summary>
    /// Proves a set with nothing dropped or rewritten is returned exactly as stored, spaces and empty entries
    /// included, so Apply neither rewrites nor backs it up; once something does change, the tidied form is
    /// written ( review 2026-12-10, paths L7 ).
    /// </summary>
    [ Test ]
    procedure TestUnchangedSetKeepsItsStoredForm;
  end;

implementation

uses
  System.SysUtils, System.Classes, System.StrUtils, System.IOUtils,
  PathCompactorCore;

const
  BdsDir            = 'C:\Program Files (x86)\Embarcadero\Studio\37.0';

/// <summary>Builds a macro table holding just the entries the fixtures need.</summary>
function MakeMacros( const APairs: array of string ): TStringList;
var
  I                 : Integer;
begin
  Result            := TStringList.Create;
  Result.CaseSensitive := False;
  Result.NameValueSeparator := '=';
  for I := Low( APairs ) to High( APairs ) do
    Result.Add( APairs[ I ] );
end;

/// <summary>Creates an analysis wired to AMacros with existence probing off.</summary>
function MakeAnalysis( AMacros: TStrings ): TPathCompactorAnalysis;
begin
  Result            := TPathCompactorAnalysis.Create;
  Result.SetMacros( AMacros );
  Result.CheckExistence := False;
end;

/// <summary>
/// Returns the expansion the analysis recorded from the ORIGINAL raw text, one
/// surviving entry per line. Never derived from NewRaw, or the round-trip test
/// would be comparing the rewrite against itself.
/// </summary>
function OriginalExpandedOf( APathSet: TPathSet ): string;
var
  Entries           : TArray<TPathEntry>;
  I                 : Integer;
  Text              : string;
begin
  Text              := '';
  Entries           := APathSet.Entries;
  for I := Low( Entries ) to High( Entries ) do
  begin
    if Entries[ I ].Drop then
      Continue;
    if Text <> '' then
      Text          := Text + sLineBreak;
    if Entries[ I ].Expanded <> '' then
      Text          := Text + Entries[ I ].Expanded
    else
      Text          := Text + Entries[ I ].Raw;
  end;
  Result            := Text;
end;

/// <summary>Expands the entries as they would be WRITTEN, one surviving entry per line.</summary>
function RewrittenExpandedOf( APathSet: TPathSet; AMacros: TStrings ): string;
var
  Entries           : TArray<TPathEntry>;
  I                 : Integer;
  Text, Effective, Expanded: string;
begin
  Text              := '';
  Entries           := APathSet.Entries;
  for I := Low( Entries ) to High( Entries ) do
  begin
    if Entries[ I ].Drop then
      Continue;
    if Text <> '' then
      Text          := Text + sLineBreak;

    if Entries[ I ].NewRaw <> '' then
      Effective     := Entries[ I ].NewRaw
    else
      Effective     := Entries[ I ].Raw;

    Expanded        := NormalisePath( ExpandLibraryMacros( Effective, AMacros ) );
    if Expanded <> '' then
      Text          := Text + Expanded
    else
      Text          := Text + Effective;
  end;
  Result            := Text;
end;

/// <summary>
/// Returns AMacros plus every variable the analysis accepted. After Apply those
/// variables exist in the IDE, so the round-trip must resolve them — expanding
/// with the original table alone would leave a newly created macro unresolved
/// and report a false failure.
/// </summary>
function MacrosWithAccepted( AAnalysis: TPathCompactorAnalysis; AMacros: TStrings ): TStringList;
var
  Vars              : TArray<TVarCandidate>;
  I                 : Integer;
begin
  Result            := TStringList.Create;
  Result.CaseSensitive := False;
  Result.NameValueSeparator := '=';
  Result.Assign( AMacros );

  Vars              := AAnalysis.AcceptedVariables;
  for I := Low( Vars ) to High( Vars ) do
    if Result.IndexOfName( Vars[ I ].Name ) < 0 then
      Result.Add( Vars[ I ].Name + '=' + Vars[ I ].Prefix );
end;

/// <summary>Asserts the two invariants every fixture must satisfy.</summary>
procedure AssertInvariants( AAnalysis: TPathCompactorAnalysis; AMacros: TStrings;
  const AOriginalExpanded: array of string );
var
  I                 : Integer;
  Effective         : TStringList;
begin
  // Stored length must never grow. A rewrite that lengthens the registry string
  // is a failure however sound its round-trip.
  Assert.IsTrue( AAnalysis.TotalStoredAfter <= AAnalysis.TotalStoredBefore,
    Format( 'stored length grew: %d -> %d',
      [ AAnalysis.TotalStoredBefore, AAnalysis.TotalStoredAfter ] ) );

  // The expanded path set must be unchanged, minus intentional drops.
  Effective         := MacrosWithAccepted( AAnalysis, AMacros );
  try
    for I := 0 to AAnalysis.Sets.Count - 1 do
      Assert.AreEqual( AOriginalExpanded[ I ],
        RewrittenExpandedOf( AAnalysis.Sets[ I ], Effective ),
        'round-trip changed the expanded path set' );
  finally
    Effective.Free;
  end;
end;

{ TTestPathCompactor }

procedure TTestPathCompactor.TestUnknownMacroLeftIntact;
var
  Macros            : TStringList;
begin
  Macros            := MakeMacros( [ 'BDS=' + BdsDir ] );
  try
    // An unknown macro is kept, never deleted: a bare "\x" would name the root of the
    // current drive ( IDEUtils.ExpandDirMacros has behaved the same since 3.26.41 ).
    Assert.AreEqual( '$(NOPE)\x', ExpandLibraryMacros( '$(NOPE)\x', Macros ) );
  finally
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestSelfReferentialMacroTerminates;
var
  Macros            : TStringList;
  Value             : string;
begin
  Macros            := MakeMacros( [ 'A=$(A)\x' ] );
  try
    // The point of this test is that it returns at all.
    Value           := ExpandLibraryMacros( '$(A)', Macros, 8 );
    // AMaxDepth is the most substitutions: eight, each adding one "\x", and the cycle left unresolved
    Assert.AreEqual( '$(A)\x\x\x\x\x\x\x\x', Value,
      'the depth cap stops after exactly eight substitutions rather than hang' );
  finally
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestSegmentBoundaryMatching;
begin
  Assert.IsFalse( StartsWithSegment( 'D:\Library\Foo', 'D:\Lib' ),
    'D:\Lib must not match D:\Library\Foo' );
  Assert.IsTrue( StartsWithSegment( 'D:\Lib\Foo', 'D:\Lib' ) );
  Assert.IsTrue( StartsWithSegment( 'D:\Lib', 'D:\Lib' ) );
end;

procedure TTestPathCompactor.TestNestedPrefixesUseLongestAccepted;
var
  Macros            : TStringList;
  Analysis          : TPathCompactorAnalysis;
  Entries           : TArray<TPathEntry>;
  I                 : Integer;
  Found             : Boolean;
begin
  Macros            := MakeMacros( [ ] );
  Analysis          := MakeAnalysis( Macros );
  try
    // A low threshold so both nesting levels are taken: the outer prefix first
    // (it covers every entry), then the inner one on its incremental gain.
    Analysis.MinNetSaving := 5;
    Analysis.AddPathSet( 'Win64', lptSearchPath,
      'D:\Vendor\Framework\Core\Alpha;D:\Vendor\Framework\Core\Beta;' +
      'D:\Vendor\Framework\Core\Gamma;D:\Vendor\Framework\Core\Delta;' +
      'D:\Vendor\Framework\Core\Epsilon;D:\Vendor\Framework\Core\Zeta;' +
      'D:\Vendor\Framework\Extras\One;D:\Vendor\Framework\Extras\Two;' +
      'D:\Vendor\Framework\Extras\Three;D:\Vendor\Framework\Extras\Four' );
    Analysis.Analyse;

    // An entry must be rewritten under the LONGEST accepted prefix that matches
    // it, never a shorter ancestor — so a Core entry becomes $(CORE)\Alpha and
    // not $(FRAMEWORK)\Core\Alpha.
    Entries         := Analysis.Sets[ 0 ].Entries;
    Found           := False;
    for I := Low( Entries ) to High( Entries ) do
      if SameText( Entries[ I ].Raw, 'D:\Vendor\Framework\Core\Alpha' ) then
      begin
        Found       := True;
        Assert.AreEqual( '$(CORE)\Alpha', Entries[ I ].NewRaw,
          'the longest accepted prefix should have absorbed the Core segment' );
      end;

    Assert.IsTrue( Found, 'expected the Core\Alpha entry to be present' );
  finally
    Analysis.Free;
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestOpaqueEntrySurvivesUnchanged;
var
  Macros            : TStringList;
  Analysis          : TPathCompactorAnalysis;
  Entries           : TArray<TPathEntry>;
begin
  Macros            := MakeMacros( [ ] );
  Analysis          := MakeAnalysis( Macros );
  try
    Analysis.RemoveDuplicates := True;
    Analysis.AddPathSet( 'Win64', lptSearchPath,
      'D:\Vendor\Suite\Lib\$(Config);D:\Vendor\Suite\Lib\$(Config);' +
      'D:\Vendor\Suite\Lib\Alpha;D:\Vendor\Suite\Lib\Beta' );
    Analysis.Analyse;

    Entries         := Analysis.Sets[ 0 ].Entries;
    Assert.IsTrue( Entries[ 0 ].Opaque, '$(Config) entry must be opaque' );
    Assert.AreEqual( '', Entries[ 0 ].NewRaw, 'an opaque entry must not be rewritten' );
    Assert.IsFalse( Entries[ 1 ].Duplicate,
      'opaque entries must never be deduplicated — they can differ at build time' );
    Assert.IsFalse( Entries[ 1 ].Drop );
  finally
    Analysis.Free;
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestDuplicateDetectionNormalises;
var
  Macros            : TStringList;
  Analysis          : TPathCompactorAnalysis;
begin
  Macros            := MakeMacros( [ ] );
  Analysis          := MakeAnalysis( Macros );
  try
    Analysis.AddPathSet( 'Win64', lptSearchPath, 'D:\Shared\Units;d:\shared\units\;D:\Other' );
    Analysis.Analyse;

    Assert.AreEqual( 1, Analysis.DuplicateCount,
      'case and a trailing separator must not hide a duplicate' );
  finally
    Analysis.Free;
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestNameCollisionWithExistingVariable;
var
  Macros            : TStringList;
  Analysis          : TPathCompactorAnalysis;
  Vars              : TArray<TVarCandidate>;
  I                 : Integer;
begin
  // An existing variable named LIB holding a DIFFERENT value.
  Macros            := MakeMacros( [ 'LIB=D:\Somewhere\Unrelated' ] );
  Analysis          := MakeAnalysis( Macros );
  try
    Analysis.MinNetSaving := 10;
    Analysis.AddPathSet( 'Win64', lptSearchPath,
      'D:\Vendor\ComponentSuite\Delphi13\Lib\Alpha;' +
      'D:\Vendor\ComponentSuite\Delphi13\Lib\Beta;' +
      'D:\Vendor\ComponentSuite\Delphi13\Lib\Gamma' );
    Analysis.Analyse;

    Vars            := Analysis.AcceptedVariables;
    Assert.IsTrue( Length( Vars ) > 0, 'expected a variable to be proposed' );
    for I := Low( Vars ) to High( Vars ) do
      Assert.AreNotEqual( 'LIB', Vars[ I ].Name,
        'must not reuse the name of an existing variable holding a different value' );
  finally
    Analysis.Free;
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestExistingVariableReused;
var
  Macros            : TStringList;
  Analysis          : TPathCompactorAnalysis;
  Vars              : TArray<TVarCandidate>;
  I                 : Integer;
  Reused            : Boolean;
begin
  Macros            := MakeMacros( [ 'SUITE=D:\Vendor\ComponentSuite\Delphi13\Lib' ] );
  Analysis          := MakeAnalysis( Macros );
  try
    Analysis.MinNetSaving := 10;
    Analysis.AddPathSet( 'Win64', lptSearchPath,
      'D:\Vendor\ComponentSuite\Delphi13\Lib\Alpha;' +
      'D:\Vendor\ComponentSuite\Delphi13\Lib\Beta;' +
      'D:\Vendor\ComponentSuite\Delphi13\Lib\Gamma' );
    Analysis.Analyse;

    Vars            := Analysis.AcceptedVariables;
    Reused          := False;
    for I := Low( Vars ) to High( Vars ) do
      if SameText( Vars[ I ].Name, 'SUITE' ) then
      begin
        Reused      := True;
        Assert.IsTrue( Vars[ I ].PreExisting,
          'an existing variable of the same value must be flagged PreExisting' );
      end;

    Assert.IsTrue( Reused, 'the existing SUITE variable should have been reused' );
  finally
    Analysis.Free;
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestReservedNameIsNeverEmitted;
var
  Macros, Reserved  : TStringList;
  Analysis          : TPathCompactorAnalysis;
  Vars              : TArray<TVarCandidate>;
  I                 : Integer;
begin
  Macros            := MakeMacros( [ ] );
  Analysis          := MakeAnalysis( Macros );
  Reserved          := TStringList.Create;
  try
    Reserved.Add( 'BDS' );
    Analysis.SetReservedNames( Reserved );
    Analysis.MinNetSaving := 10;

    // The trailing segment derives the name "BDS", which is reserved.
    Analysis.AddPathSet( 'Win64', lptSearchPath,
      'D:\Vendor\Tooling\Bds\Alpha;D:\Vendor\Tooling\Bds\Beta;D:\Vendor\Tooling\Bds\Gamma' );
    Analysis.Analyse;

    Vars            := Analysis.AcceptedVariables;
    // Without this, an analysis that proposes nothing at all would pass
    Assert.IsTrue( Length( Vars ) > 0, 'the common prefix is still worth a variable, under another name' );
    for I := Low( Vars ) to High( Vars ) do
      Assert.AreNotEqual( 'BDS', Vars[ I ].Name,
        'shadowing an IDE built-in would break path resolution IDE-wide' );
  finally
    Reserved.Free;
    Analysis.Free;
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestEntryCountPreserved;
var
  Macros            : TStringList;
  Analysis          : TPathCompactorAnalysis;
  Value             : string;
  Parts             : TArray<string>;
begin
  Macros            := MakeMacros( [ ] );
  Analysis          := MakeAnalysis( Macros );
  try
    Analysis.AddPathSet( 'Win64', lptSearchPath,
      'D:\Vendor\Suite\Lib\Alpha;D:\Vendor\Suite\Lib\Beta;D:\Vendor\Suite\Lib\Gamma' );
    Analysis.Analyse;

    Value           := Analysis.Sets[ 0 ].BuildResult;
    Parts           := Value.Split( [ ';' ] );
    Assert.AreEqual( 3, Integer( Length( Parts ) ), 'no entry may be lost while rebuilding' );
  finally
    Analysis.Free;
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestPlatformTokenNaming;
begin
  // The last-segment rule alone would produce the misleading WIN32 / RELEASE.
  Assert.AreEqual( 'DCP_WIN32', DeriveVariableName( 'D:\Build\Output\Dcp\Win32' ) );
  Assert.AreEqual( 'BPL_WIN64', DeriveVariableName( 'D:\Build\Output\Bpl\Win64' ) );
  // Recurses while the newly leading segment is itself a token.
  Assert.AreEqual( 'OUT_WIN64_RELEAS', DeriveVariableName( 'D:\Build\Out\Win64\Release' ) );
end;

procedure TTestPathCompactor.TestAlreadyMacroisedEntryNotLengthened;
var
  Macros            : TStringList;
  Analysis          : TPathCompactorAnalysis;
  Entries           : TArray<TPathEntry>;
  I                 : Integer;
begin
  Macros            := MakeMacros( [ 'BDS=' + BdsDir ] );
  Analysis          := MakeAnalysis( Macros );
  try
    // Every entry is already stored as $(BDS)\... — scoring in EXPANDED space
    // would rank the Studio directory top and rewrite all of them LONGER while
    // reporting a large saving. This is the regression test for that defect.
    Analysis.AddPathSet( 'Win64', lptSearchPath,
      '$(BDS)\source\rtl;$(BDS)\source\vcl;$(BDS)\source\fmx;$(BDS)\source\soap;' +
      '$(BDS)\source\databinding;$(BDS)\source\Indy10' );
    Analysis.Analyse;

    Assert.IsTrue( Analysis.TotalStoredAfter <= Analysis.TotalStoredBefore,
      'already-macroised entries must never be made longer' );

    Entries         := Analysis.Sets[ 0 ].Entries;
    for I := Low( Entries ) to High( Entries ) do
      if Entries[ I ].NewRaw <> '' then
        Assert.IsTrue( Length( Entries[ I ].NewRaw ) < Length( Entries[ I ].Raw ),
          'a rewrite must be shorter than what it replaces: ' + Entries[ I ].Raw +
          ' -> ' + Entries[ I ].NewRaw );
  finally
    Analysis.Free;
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestBuiltInMacroPreferredOverNewVariable;
var
  Macros            : TStringList;
  Analysis          : TPathCompactorAnalysis;
  Vars              : TArray<TVarCandidate>;
  I                 : Integer;
  UsedBds           : Boolean;
begin
  Macros            := MakeMacros( [ 'BDS=' + BdsDir ] );
  Analysis          := MakeAnalysis( Macros );
  try
    Analysis.MinNetSaving := 10;
    // Stored as literals directly under the Studio directory, with no common
    // sub-directory below it — so $(BDS) is the only viable prefix and the win
    // is to reuse the built-in rather than invent a second name for it.
    Analysis.AddPathSet( 'Win64', lptSearchPath,
      BdsDir + '\source;' + BdsDir + '\lib;' + BdsDir + '\include;' + BdsDir + '\bin' );
    Analysis.Analyse;

    Vars            := Analysis.AcceptedVariables;
    UsedBds         := False;
    for I := Low( Vars ) to High( Vars ) do
      if SameText( Vars[ I ].Name, 'BDS' ) then
      begin
        UsedBds     := True;
        Assert.IsTrue( Vars[ I ].PreExisting, 'a built-in must be flagged PreExisting' );
      end;

    Assert.IsTrue( UsedBds, 'the existing $(BDS) built-in should have been used' );
  finally
    Analysis.Free;
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestNamespacePrefixesRefused;
var
  Macros            : TStringList;
  Analysis          : TPathCompactorAnalysis;
  Raised            : Boolean;
begin
  Macros            := MakeMacros( [ ] );
  Analysis          := MakeAnalysis( Macros );
  try
    // Enforced in the core, not just omitted from the dialog: a stale config
    // must not be able to reach the compactor with this path type.
    Raised          := False;
    try
      Analysis.AddPathSet( 'Win64', lptNamespacePrefixes, 'Vcl;System;Winapi' );
    except
      on E: EPathCompactorError do
        Raised      := True;
    end;
    Assert.IsTrue( Raised,
      'the core must refuse Namespace Prefixes, not merely have the dialog hide it' );
  finally
    Analysis.Free;
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestMacroTableNotModified;
var
  Macros            : TStringList;
  Analysis          : TPathCompactorAnalysis;
  Before            : string;
begin
  Macros            := MakeMacros( [ 'BDS=' + BdsDir, 'SUITE=D:\Vendor\Suite' ] );
  Analysis          := MakeAnalysis( Macros );
  try
    Before          := Macros.Text;
    Analysis.MinNetSaving := 10;
    Analysis.AddPathSet( 'Win64', lptSearchPath,
      'D:\Vendor\Suite\Alpha;D:\Vendor\Suite\Beta;D:\Vendor\Suite\Gamma' );
    Analysis.Analyse;

    // The compactor only ever ADDS names; it never edits an existing variable's
    // value. That is what makes "remove created variables" safe.
    Assert.AreEqual( Before, Macros.Text, 'the supplied macro table must not be modified' );
  finally
    Analysis.Free;
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestStoredLengthNeverIncreases;
var
  Macros            : TStringList;
  Analysis          : TPathCompactorAnalysis;
  Original          : TArray<string>;
  I                 : Integer;
begin
  Macros            := MakeMacros( [ 'BDS=' + BdsDir ] );
  Analysis          := MakeAnalysis( Macros );
  try
    Analysis.MinNetSaving := 10;
    // A deliberately mixed fixture: already-macroised entries alongside long
    // literals, which is the shape that tempts the wrong scoring.
    Analysis.AddPathSet( 'Win64', lptSearchPath,
      '$(BDS)\source\rtl;$(BDS)\source\vcl;' +
      'D:\Vendor\ComponentSuite\Delphi13\Lib\Alpha;' +
      'D:\Vendor\ComponentSuite\Delphi13\Lib\Beta;' +
      'D:\Vendor\ComponentSuite\Delphi13\Lib\Gamma' );
    Analysis.AddPathSet( 'Win32', lptBrowsingPath,
      'D:\Vendor\ComponentSuite\Delphi13\Lib\Delta;$(BDS)\source\fmx' );
    Analysis.Analyse;

    SetLength( Original, Analysis.Sets.Count );
    for I := 0 to Analysis.Sets.Count - 1 do
      Original[ I ] := OriginalExpandedOf( Analysis.Sets[ I ] );

    AssertInvariants( Analysis, Macros, Original );
    Assert.IsTrue( Analysis.TotalStoredAfter < Analysis.TotalStoredBefore,
      'this fixture should genuinely compact' );
  finally
    Analysis.Free;
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestDuplicateRemovalIsOptIn;
var
  Macros            : TStringList;
  Analysis          : TPathCompactorAnalysis;
  Parts             : TArray<string>;
begin
  Macros            := MakeMacros( [ ] );
  Analysis          := MakeAnalysis( Macros );
  try
    // RemoveDuplicates defaults to False: detection is always on, removal is not.
    Assert.IsFalse( Analysis.RemoveDuplicates, 'duplicate removal must default to off' );

    Analysis.AddPathSet( 'Win64', lptSearchPath, 'D:\Shared\Units;D:\Shared\Units;D:\Other' );
    Analysis.Analyse;

    Assert.AreEqual( 1, Analysis.DuplicateCount, 'the duplicate must still be reported' );

    Parts           := Analysis.Sets[ 0 ].BuildResult.Split( [ ';' ] );
    Assert.AreEqual( 3, Integer( Length( Parts ) ),
      'nothing may be dropped while removal is off' );
  finally
    Analysis.Free;
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestDeadMacroRemovableButDivergentIsNot;
var
  Macros, Divergent : TStringList;
  Analysis          : TPathCompactorAnalysis;
  Entries           : TArray<TPathEntry>;
begin
  Macros            := MakeMacros( [ ] );
  Analysis          := MakeAnalysis( Macros );
  Divergent         := TStringList.Create;
  try
    // DUNITX is defined in the OTHER IDE bitness only, so the entry is live
    // there; NOPE is defined nowhere at all.
    Divergent.Add( 'DUNITX' );
    Analysis.SetDivergentNames( Divergent );
    Analysis.RemoveUndefinedMacros := True;

    Analysis.AddPathSet( 'Win64', lptSearchPath, '$(DUNITX);$(NOPE)\Lib;D:\Real\Path' );
    Analysis.Analyse;

    Entries         := Analysis.Sets[ 0 ].Entries;

    Assert.IsTrue( Entries[ 0 ].DivergentMacro, '$(DUNITX) should be divergent' );
    Assert.IsFalse( Entries[ 0 ].UndefinedMacro, 'a divergent macro is not dead' );
    Assert.IsFalse( Entries[ 0 ].Drop,
      'a divergent entry must never be removed - it resolves in the other IDE' );

    Assert.IsTrue( Entries[ 1 ].UndefinedMacro, '$(NOPE) resolves nowhere' );
    Assert.IsTrue( Entries[ 1 ].Drop, 'a dead macro reference should be removable' );

    Assert.AreEqual( 1, Analysis.DivergentMacroCount );
    Assert.AreEqual( 1, Analysis.UndefinedMacroCount );
    Assert.AreEqual( 1, Analysis.DropCount );
  finally
    Divergent.Free;
    Analysis.Free;
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestRevalidateRescuesResolvedMacro;
var
  Macros            : TStringList;
  Analysis          : TPathCompactorAnalysis;
  Rescued           : Integer;
begin
  Macros            := MakeMacros( [ ] );
  Analysis          := MakeAnalysis( Macros );
  try
    Analysis.RemoveUndefinedMacros := True;
    Analysis.AddPathSet( 'Win64', lptSearchPath, '$(LATER)\Lib;D:\Real\Path' );
    Analysis.Analyse;
    Assert.AreEqual( 1, Analysis.DropCount, 'the dead entry should be marked' );

    // The variable comes into existence between Analyse and Apply - a share
    // reconnects, an installer finishes. Nothing may be deleted on a stale probe.
    Macros.Add( 'LATER=D:\Now\Defined' );
    Analysis.SetMacros( Macros );

    Rescued         := Analysis.RevalidateDrops;
    Assert.AreEqual( 1, Rescued, 'the entry should have been rescued' );
    Assert.AreEqual( 0, Analysis.DropCount, 'nothing should remain marked' );
  finally
    Analysis.Free;
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestVersionSegmentNaming;
begin
  // A bare version folder names nothing, so the rule widens to its parent -
  // otherwise the sanitiser produces the meaningless $(V37_0).
  Assert.AreEqual( 'FLORENCE_37_0',
    DeriveVariableName( 'D:\Libs\Florence\37.0' ) );
  Assert.AreEqual( 'BONUSKSVC_8_0_2',
    DeriveVariableName( 'D:\Vendor\BonusKSVC\8.0.2' ) );
  // Digits alone are version-like; a name with letters is not.
  Assert.IsTrue( IsVersionLikeSegment( '37.0' ) );
  Assert.IsTrue( IsVersionLikeSegment( '13' ) );
  Assert.IsFalse( IsVersionLikeSegment( 'd13' ) );
  Assert.IsFalse( IsVersionLikeSegment( 'Florence' ) );
end;

procedure TTestPathCompactor.TestWideningSkipsNoiseSegments;
begin
  // Base name only - no widening requested.
  Assert.AreEqual( 'D13', DeriveVariableName( 'D:\TMS\Products\tms.vcl.uipack\packages\d13' ) );

  // Widened by one to break a clash: "packages" identifies no library, so the
  // rule must reach past it. PACKAGES_D13 would be no more useful than D13_2.
  Assert.AreEqual( 'TMS_VCL_UIPACK_D13',
    DeriveVariableName( 'D:\TMS\Products\tms.vcl.uipack\packages\d13', 1 ) );

  // Same for lib/src and friends.
  Assert.AreEqual( 'INFOPOWER_LIB',
    DeriveVariableName( 'D:\woll2woll\InfoPower\lib', 1 ) );

  Assert.IsTrue( IsNoiseSegment( 'packages' ) );
  Assert.IsTrue( IsNoiseSegment( 'Lib' ) );
  Assert.IsTrue( IsNoiseSegment( 'SRC' ) );
  Assert.IsFalse( IsNoiseSegment( 'EurekaLog 7' ) );
  Assert.IsFalse( IsNoiseSegment( 'tms.vcl.uipack' ) );
end;

procedure TTestPathCompactor.TestGenericNameDetection;
begin
  // These are fine inside the IDE's own list but poor once every process on the
  // machine inherits them.
  Assert.IsTrue( IsGenericVariableName( 'SRC' ) );
  Assert.IsTrue( IsGenericVariableName( 'COMMON' ) );
  Assert.IsTrue( IsGenericVariableName( 'CODE' ) );
  Assert.IsTrue( IsGenericVariableName( 'data' ) );
  Assert.IsFalse( IsGenericVariableName( 'EUREKALOG_7' ) );
  Assert.IsFalse( IsGenericVariableName( 'TMS_VCL_UIPACK' ) );
  Assert.IsFalse( IsGenericVariableName( 'DUNITX' ) );
end;

procedure TTestPathCompactor.TestCollisionWidensRatherThanSuffixes;
var
  Macros            : TStringList;
  Analysis          : TPathCompactorAnalysis;
  Vars              : TArray<TVarCandidate>;
  I                 : Integer;
  Suffixed          : Integer;
begin
  Macros            := MakeMacros( [ ] );
  Analysis          := MakeAnalysis( Macros );
  try
    Analysis.MinNetSaving := 5;
    // Two different libraries whose paths end identically. Naming from the tail
    // alone gives both the same name; the second would become X_2, which says
    // nothing about which library it is.
    Analysis.AddPathSet( 'Win64', lptSearchPath,
      'D:\gllOmniThreadLibrary\packages\Florence\37.0\Alpha;' +
      'D:\gllOmniThreadLibrary\packages\Florence\37.0\Beta;' +
      'D:\gllOmniThreadLibrary\packages\Florence\37.0\Gamma;' +
      'D:\gllZylIdleTimer\packages\Florence\37.0\Delta;' +
      'D:\gllZylIdleTimer\packages\Florence\37.0\Epsilon;' +
      'D:\gllZylIdleTimer\packages\Florence\37.0\Zeta' );
    Analysis.Analyse;

    Vars            := Analysis.AcceptedVariables;
    Assert.IsTrue( Length( Vars ) >= 2, 'expected a variable for each library' );

    Suffixed        := 0;
    for I := Low( Vars ) to High( Vars ) do
      if EndsText( '_2', Vars[ I ].Name ) or EndsText( '_3', Vars[ I ].Name ) then
        Inc( Suffixed );

    Assert.AreEqual( 0, Suffixed,
      'a collision should widen to a distinguishing name, not append a suffix' );

    // Every accepted name must still be unique.
    for I := Low( Vars ) to High( Vars ) do
      for var J := I + 1 to High( Vars ) do
        Assert.AreNotEqual( Vars[ I ].Name, Vars[ J ].Name, 'names must be unique' );
  finally
    Analysis.Free;
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestDroppedEntriesDoNotVoteForVariables;
var
  Macros            : TStringList;
  Analysis          : TPathCompactorAnalysis;
  Vars              : TArray<TVarCandidate>;
  I                 : Integer;
begin
  Macros            := MakeMacros( [ ] );
  Analysis          := MakeAnalysis( Macros );
  try
    // Only ONE surviving entry sits under this prefix; the other two are exact
    // duplicates that hygiene will drop. Before hygiene ran ahead of candidate
    // selection, the prefix scored three uses and won a variable whose users
    // then vanished - an orphaned variable and an overstated saving.
    Analysis.RemoveDuplicates := True;
    Analysis.MinOccurrences := 2;
    Analysis.MinNetSaving := 5;
    Analysis.AddPathSet( 'Win64', lptSearchPath,
      'D:\Vendor\ComponentSuite\Delphi13\Lib\Alpha;' +
      'D:\Vendor\ComponentSuite\Delphi13\Lib\Alpha;' +
      'D:\Vendor\ComponentSuite\Delphi13\Lib\Alpha;' +
      'D:\Elsewhere\Thing' );
    Analysis.Analyse;

    Assert.AreEqual( 2, Analysis.DropCount, 'the two duplicates should be dropped' );

    Vars            := Analysis.AcceptedVariables;
    for I := Low( Vars ) to High( Vars ) do
      Assert.IsFalse( ContainsText( Vars[ I ].Prefix, 'ComponentSuite' ),
        'a prefix used by only one surviving entry must not become a variable' );
  finally
    Analysis.Free;
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestRoundTripInvariant;
var
  Macros            : TStringList;
  Analysis          : TPathCompactorAnalysis;
  Original          : TArray<string>;
  I                 : Integer;
begin
  Macros            := MakeMacros( [ 'BDS=' + BdsDir, 'SUITE=D:\Vendor\ComponentSuite\Delphi13\Lib' ] );
  Analysis          := MakeAnalysis( Macros );
  try
    Analysis.MinNetSaving := 10;
    Analysis.AddPathSet( 'Win64', lptSearchPath,
      '$(BDS)\source\rtl;D:\Vendor\ComponentSuite\Delphi13\Lib\Alpha;' +
      'D:\Vendor\ComponentSuite\Delphi13\Lib\Beta;D:\Vendor\Other\Thing;' +
      'D:\Vendor\Suite\Lib\$(Config)' );
    Analysis.Analyse;

    SetLength( Original, Analysis.Sets.Count );
    for I := 0 to Analysis.Sets.Count - 1 do
      Original[ I ] := OriginalExpandedOf( Analysis.Sets[ I ] );

    AssertInvariants( Analysis, Macros, Original );
    // The invariants hold trivially for an analysis that rewrites nothing: this fixture must really compact
    Assert.IsTrue( Analysis.TotalStoredAfter < Analysis.TotalStoredBefore, 'something was compacted' );
  finally
    Analysis.Free;
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestDisabledVariableIsNotUsed;
var
  Macros            : TStringList;
  Analysis          : TPathCompactorAnalysis;
begin
  Macros            := MakeMacros( [ ] );
  Analysis          := MakeAnalysis( Macros );
  try
    Analysis.MinNetSaving := 10;
    Analysis.AddPathSet( 'Win64', lptSearchPath,
      'D:\Vendor\Suite\Lib\Alpha;D:\Vendor\Suite\Lib\Beta;D:\Vendor\Suite\Lib\Gamma' );
    Analysis.Analyse;
    var Vars        := Analysis.AcceptedVariables;
    Assert.IsTrue( Length( Vars ) > 0, 'the fixture must propose a variable' );
    Assert.IsTrue( Pos( '$(' + Vars[ 0 ].Name + ')', Analysis.Sets[ 0 ].BuildResult ) > 0, 'precondition: variable used' );

    Analysis.SetVariableEnabled( 0, False );

    Assert.AreEqual( 0, Pos( '$(' + Vars[ 0 ].Name + ')', Analysis.Sets[ 0 ].BuildResult ),
      'an unticked variable must not appear in the value written' );
    Assert.AreEqual( 'D:\Vendor\Suite\Lib\Alpha;D:\Vendor\Suite\Lib\Beta;D:\Vendor\Suite\Lib\Gamma',
      Analysis.Sets[ 0 ].BuildResult, 'with its only variable unticked the value is unchanged' );
  finally
    Analysis.Free;
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestDivergentNameNeverTaken;
var
  Macros, Divergent : TStringList;
  Analysis          : TPathCompactorAnalysis;
begin
  Macros            := MakeMacros( [ ] );
  Analysis          := MakeAnalysis( Macros );
  Divergent         := TStringList.Create;
  try
    Divergent.Add( 'BDS' );
    Analysis.SetDivergentNames( Divergent );
    Analysis.MinNetSaving := 10;
    // The trailing segment derives the name "BDS", which only the other IDE's list defines.
    Analysis.AddPathSet( 'Win64', lptSearchPath,
      'D:\Vendor\Tooling\Bds\Alpha;D:\Vendor\Tooling\Bds\Beta;D:\Vendor\Tooling\Bds\Gamma' );
    Analysis.Analyse;

    var Vars        := Analysis.AcceptedVariables;
    Assert.IsTrue( Length( Vars ) > 0, 'the fixture must propose a variable' );
    for var Candidate in Vars do
      Assert.IsFalse( SameText( 'BDS', Candidate.Name ), 'the other IDE''s variable would be overwritten' );
  finally
    Divergent.Free;
    Analysis.Free;
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestReuseRestrictedToReusableNames;
var
  Macros, Reusable  : TStringList;
  Analysis          : TPathCompactorAnalysis;
  Value             : string;
begin
  Macros            := MakeMacros( [ 'MINEONLY=D:\Vendor\Suite\Lib' ] );
  Reusable          := TStringList.Create;
  try
    // Restricted, MINEONLY not listed: it must not be reused.
    Analysis        := MakeAnalysis( Macros );
    try
      Analysis.SetReusableNames( Reusable );
      Analysis.MinNetSaving := 10;
      Analysis.AddPathSet( 'Win64', lptSearchPath,
        'D:\Vendor\Suite\Lib\Alpha;D:\Vendor\Suite\Lib\Beta;D:\Vendor\Suite\Lib\Gamma' );
      Analysis.Analyse;
      Value         := Analysis.Sets[ 0 ].BuildResult;
      Assert.AreEqual( 0, Pos( '$(MINEONLY)', Value ), 'a variable not reusable everywhere was reused' );
      for var Candidate in Analysis.AcceptedVariables do
        Assert.IsFalse( SameText( 'MINEONLY', Candidate.Name ), 'the existing name must not be redefined either' );
    finally
      Analysis.Free;
    end;

    // Listed: it is reused.
    Reusable.Add( 'MINEONLY' );
    Analysis        := MakeAnalysis( Macros );
    try
      Analysis.SetReusableNames( Reusable );
      Analysis.MinNetSaving := 10;
      Analysis.AddPathSet( 'Win64', lptSearchPath,
        'D:\Vendor\Suite\Lib\Alpha;D:\Vendor\Suite\Lib\Beta;D:\Vendor\Suite\Lib\Gamma' );
      Analysis.Analyse;
      Assert.IsTrue( Pos( '$(MINEONLY)', Analysis.Sets[ 0 ].BuildResult ) > 0, 'a reusable variable was not reused' );
    finally
      Analysis.Free;
    end;
  finally
    Reusable.Free;
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestRelativeEntryLeftAlone;
var
  Macros            : TStringList;
  Analysis          : TPathCompactorAnalysis;
begin
  Macros            := MakeMacros( [ ] );
  Analysis          := MakeAnalysis( Macros );
  try
    Analysis.CheckExistence := True;
    Analysis.RemoveMissing := True;
    Analysis.RemoveDuplicates := True;
    Analysis.AddPathSet( 'Win64', lptSearchPath, '..\Lib;..\Lib;Source' );
    Analysis.Analyse;
    Assert.AreEqual( '..\Lib;..\Lib;Source', Analysis.Sets[ 0 ].BuildResult,
      'relative entries must survive exactly as stored' );
    Assert.AreEqual( 0, Analysis.DropCount, 'no relative entry may be marked for removal' );
  finally
    Analysis.Free;
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestRemoveMissingDropsOnlyAbsentDirectories;
var
  Macros            : TStringList;
  Analysis          : TPathCompactorAnalysis;
begin
  var Existing      := ExcludeTrailingPathDelimiter( TPath.GetTempPath );
  var Missing       := TPath.Combine( Existing, 'DDevExt-missing-' + TGUID.NewGuid.ToString );
  Macros            := MakeMacros( [ ] );
  Analysis          := MakeAnalysis( Macros );
  try
    Analysis.CheckExistence := True;
    Analysis.RemoveMissing := True;
    Analysis.AddPathSet( 'Win64', lptSearchPath, Existing + ';' + Missing );
    Analysis.Analyse;
    Assert.AreEqual( 1, Analysis.DropCount, 'exactly the missing directory is marked' );
    Assert.AreEqual( Existing, Analysis.Sets[ 0 ].BuildResult, 'the existing directory is kept, the missing one dropped' );
  finally
    Analysis.Free;
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestRemoveMissingKeepsMissingOutputFolder( APathType: Integer );
var
  Macros            : TStringList;
  Analysis          : TPathCompactorAnalysis;
begin
  var PathType      := TLibraryPathType( APathType );
  Assert.IsTrue( PathType in [ lptHPPOutputDirectory, lptPackageDCPOutput, lptPackageDPLOutput ],
    'the test case names an output-folder type' );
  var Missing       := TPath.Combine( ExcludeTrailingPathDelimiter( TPath.GetTempPath ),
    'DDevExt-missing-' + TGUID.NewGuid.ToString );
  Macros            := MakeMacros( [ ] );
  Analysis          := MakeAnalysis( Macros );
  try
    Analysis.CheckExistence := True;
    Analysis.RemoveMissing := True;
    Analysis.RemoveUndefinedMacros := True;
    Analysis.AddPathSet( 'Win64', PathType, Missing );
    Analysis.AddPathSet( 'Win32', PathType, '$(DDEVEXT_NO_SUCH_MACRO)\Out' );
    Analysis.Analyse;
    Assert.AreEqual( 0, Analysis.DropCount, 'neither a missing folder nor a dead macro is removed from an output folder' );
    Assert.AreEqual( 0, Analysis.MissingCount, 'a folder not created yet is not reported as missing' );
    Assert.AreEqual( Missing, Analysis.Sets[ 0 ].BuildResult, 'the output folder value is kept' );
    Assert.AreEqual( '$(DDEVEXT_NO_SUCH_MACRO)\Out', Analysis.Sets[ 1 ].BuildResult,
      'the dead-macro output folder value is kept' );
  finally
    Analysis.Free;
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestDefinedButDivergentMacroIsLeftAlone;
var
  Macros, Divergent : TStringList;
  Analysis          : TPathCompactorAnalysis;
begin
  // INDYX is defined here as D:\Indy64; the other IDE defines it as another folder.
  Macros            := MakeMacros( [ 'INDYX=D:\Indy64' ] );
  Analysis          := MakeAnalysis( Macros );
  Divergent         := TStringList.Create;
  try
    Divergent.Add( 'INDYX' );
    Analysis.SetDivergentNames( Divergent );
    Analysis.RemoveDuplicates := True;
    Analysis.AddPathSet( 'Win64', lptSearchPath, '$(INDYX)\Lib;D:\Indy64\Lib' );
    // The literal first: the macro entry must not be taken as its duplicate either.
    Analysis.AddPathSet( 'Win32', lptSearchPath, 'D:\Indy64\Lib;$(INDYX)\Lib' );
    Analysis.Analyse;
    Assert.AreEqual( 0, Analysis.DropCount, 'no entry is removed: they differ in the other IDE' );
    Assert.AreEqual( 2, Analysis.DivergentMacroCount, 'each macro entry is reported as divergent' );
    Assert.AreEqual( '$(INDYX)\Lib;D:\Indy64\Lib', Analysis.Sets[ 0 ].BuildResult, 'the value is unchanged' );
    Assert.AreEqual( 'D:\Indy64\Lib;$(INDYX)\Lib', Analysis.Sets[ 1 ].BuildResult, 'the value is unchanged' );
  finally
    Divergent.Free;
    Analysis.Free;
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestAbsoluteDirListResolvesAgainstBase;
begin
  Assert.AreEqual( 'C:\Proj\lib;D:\Abs;C:\Proj\App\sub', AbsoluteDirList( '..\lib;D:\Abs;;sub', 'C:\Proj\App' ) );
  // Root-relative entries take the base folder's drive or share, never the current one; '/' is a separator too.
  Assert.AreEqual( 'Q:\inc;Q:\fwd', AbsoluteDirList( '\inc;/fwd', 'Q:\Proj\App' ) );
  Assert.AreEqual( '\\srv\share\inc', AbsoluteDirList( '\inc', '\\srv\share\Proj' ) );
end;

procedure TTestPathCompactor.TestFindFileInDirsSkipsCurrentDir;
begin
  var sRoot         := TPath.Combine( TPath.GetTempPath, 'DDevExtFindFile' + TGUID.NewGuid.ToString );
  var sCurrent      := TPath.Combine( sRoot, 'current' );
  var sListed       := TPath.Combine( sRoot, 'listed' );
  TDirectory.CreateDirectory( sCurrent );
  TDirectory.CreateDirectory( sListed );
  var sOldDir       := GetCurrentDir;
  try
    TFile.WriteAllText( TPath.Combine( sCurrent, 'Both.pas' ), 'unit Both;' );
    TFile.WriteAllText( TPath.Combine( sListed, 'Both.pas' ), 'unit Both;' );
    TFile.WriteAllText( TPath.Combine( sCurrent, 'OnlyHere.pas' ), 'unit OnlyHere;' );
    SetCurrentDir( sCurrent );
    var sListedBoth := TPath.Combine( sListed, 'Both.pas' );
    Assert.AreEqual( sListedBoth, FindFileInDirs( 'Both.pas', sListed, sCurrent ) );
    Assert.AreEqual( '', FindFileInDirs( 'OnlyHere.pas', sListed, sCurrent ), 'the current directory was searched' );
    // A root-relative name comes back with its drive: IOTAActionServices.OpenFile needs the full name.
    Assert.AreEqual( sListedBoth, FindFileInDirs( Copy( sListedBoth, 3, MaxInt ), sListed, sCurrent ) );
  finally
    SetCurrentDir( sOldDir );
    TDirectory.Delete( sRoot, True );
  end;
end;

procedure TTestPathCompactor.TestUncEntriesAreCompacted;
var
  Macros            : TStringList;
  Analysis          : TPathCompactorAnalysis;
begin
  Macros            := MakeMacros( [ ] );
  Analysis          := MakeAnalysis( Macros );
  try
    Analysis.MinNetSaving := 10;
    Analysis.AddPathSet( 'Win64', lptSearchPath,
      '\\FileServer\Builds\Vendor\Suite\Lib\Alpha;\\FileServer\Builds\Vendor\Suite\Lib\Beta;' +
      '\\FileServer\Builds\Vendor\Suite\Lib\Gamma' );
    Analysis.Analyse;
    var Vars        := Analysis.AcceptedVariables;
    Assert.IsTrue( Length( Vars ) > 0, 'no variable proposed for UNC entries' );
    Assert.StartsWith( '\\FileServer\Builds\', Vars[ 0 ].Prefix, False, 'the variable lost the UNC form' );
    var Parts       := Analysis.Sets[ 0 ].BuildResult.Split( [ ';' ] );
    Assert.AreEqual( 3, Integer( Length( Parts ) ), 'entry count' );
    for var Part in Parts do
      Assert.StartsWith( '$(' + Vars[ 0 ].Name + ')', Part, False, 'an entry was not rewritten: ' + Part );
  finally
    Analysis.Free;
  end;

  // Three shares on one server: the only common prefix is the bare server, which is no folder.
  Analysis          := MakeAnalysis( Macros );
  try
    Analysis.MinNetSaving := 1;
    Analysis.AddPathSet( 'Win64', lptSearchPath,
      '\\BuildFileServerName\ShareOne\Lib;\\BuildFileServerName\ShareTwo\Lib;\\BuildFileServerName\ShareThree\Lib' );
    Analysis.Analyse;
    Assert.AreEqual( 0, Integer( Length( Analysis.AcceptedVariables ) ), 'a bare \\server was proposed as a variable' );
  finally
    Analysis.Free;
    Macros.Free;
  end;
end;

procedure TTestPathCompactor.TestUnchangedSetKeepsItsStoredForm;
var
  Macros            : TStringList;
  Analysis          : TPathCompactorAnalysis;
begin
  Macros            := MakeMacros( [ ] );
  Analysis          := MakeAnalysis( Macros );
  try
    Analysis.RemoveDuplicates := True;
    Analysis.AddPathSet( 'Win64', lptSearchPath, ' C:\A ;;C:\B' );
    Analysis.AddPathSet( 'Win64', lptBrowsingPath, ' C:\A ;;C:\A' );
    Analysis.Analyse;
    Assert.AreEqual( ' C:\A ;;C:\B', Analysis.Sets[ 0 ].BuildResult, 'an unchanged set must be returned as stored' );
    Assert.AreEqual( 'C:\A', Analysis.Sets[ 1 ].BuildResult, 'a changed set is written in its tidied form' );
  finally
    Analysis.Free;
    Macros.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture( TTestPathCompactor );

end.

