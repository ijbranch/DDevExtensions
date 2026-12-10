unit TestDecirculariserCoreDUnitX;

/// <summary>
/// DUnitX test fixtures for <c>DecirculariserCore</c> - the RTL-only analysis behind the
/// Decirculariser. Covers graph construction, the fragile/benign classification that is the
/// point of the tool, per-edge symbol attribution, candidate ranking and the report.
/// </summary>
/// <remarks>
/// Every fixture feeds the analyser source text directly, so the tests need no project, no
/// IDE and nothing on disk.
///
/// The fixtures use <c>procedure</c> and <c>const</c> declarations rather than types when the
/// exact set of exported identifiers matters. The exports scanner records every identifier
/// token inside a <c>type</c> block - including ancestors and member names - which is fine for
/// its own purpose but makes a test's expected set hard to state precisely.
/// </remarks>

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>Graph construction: which references become edges, and what is entangled.</summary>
  [ TestFixture ]
  TTestDecirculariserGraph = class
  public
    /// <summary>A set with no cycle yields no groups.</summary>
    [ Test ]
    procedure TestAcyclicSetHasNoGroups;
    /// <summary>Two units referring to each other form one group.</summary>
    [ Test ]
    procedure TestMutualPairIsOneGroup;
    /// <summary>The group names both participants.</summary>
    [ Test ]
    procedure TestGroupNamesItsMembers;
    /// <summary>A reference to a unit outside the analysed set is not an edge.</summary>
    [ Test ]
    procedure TestReferenceOutsideTheSetIsIgnored;
    /// <summary>Three units in a ring form a single group of three.</summary>
    [ Test ]
    procedure TestThreeUnitRingIsOneGroupOfThree;
    /// <summary>Two unrelated cycles are reported as two groups.</summary>
    [ Test ]
    procedure TestTwoSeparateCyclesAreTwoGroups;
    /// <summary>A unit added twice does not become two nodes.</summary>
    [ Test ]
    procedure TestAddingSameUnitTwiceReplacesIt;
  end;

  /// <summary>The risk classification - the reason this tool exists.</summary>
  [ TestFixture ]
  TTestDecirculariserClassification = class
  public
    /// <summary>Both directions in the implementation section is benign: legal and free.</summary>
    [ Test ]
    procedure TestTwoImplementationEdgesIsBenign;
    /// <summary>One interface edge plus one implementation edge is FRAGILE - one promotion from E2004.</summary>
    [ Test ]
    procedure TestSingleImplementationEdgeIsFragile;
    /// <summary>The edge counts are split by section.</summary>
    [ Test ]
    procedure TestEdgeCountsAreSplitBySection;
    /// <summary>A fragile group outranks a larger benign one in the ordering.</summary>
    [ Test ]
    procedure TestFragileGroupSortsAboveBenign;
  end;

  /// <summary>Per-edge symbol attribution, ranking and advice.</summary>
  [ TestFixture ]
  TTestDecirculariserCandidates = class
  public
    /// <summary>An edge nothing crosses is reported as a dead uses entry.</summary>
    [ Test ]
    procedure TestEdgeWithNoCrossingSymbolsIsUnused;
    /// <summary>An edge carrying one identifier is extractable, and names it.</summary>
    [ Test ]
    procedure TestEdgeWithOneSymbolIsExtractable;
    /// <summary>Above the threshold an edge is genuine collaboration, not a refactoring.</summary>
    [ Test ]
    procedure TestEdgeAboveThresholdIsCollaboration;
    /// <summary>Candidates are ordered cheapest first.</summary>
    [ Test ]
    procedure TestCandidatesAreRankedCheapestFirst;
    /// <summary>Interface edges are never offered as something to cut.</summary>
    [ Test ]
    procedure TestInterfaceEdgesAreNeverCandidates;
    /// <summary>Every candidate carries advice naming both ends.</summary>
    [ Test ]
    procedure TestCandidateAdviceNamesBothUnits;
    /// <summary>An identifier several units declare is no evidence for one edge, and is
    /// excluded and counted rather than silently dropped.</summary>
    [ Test ]
    procedure TestAmbiguousSymbolsAreExcludedAndCounted;
  end;

  /// <summary>The rendered report.</summary>
  [ TestFixture ]
  TTestDecirculariserReport = class
  public
    /// <summary>A clean set says so rather than printing an empty list.</summary>
    [ Test ]
    procedure TestCleanSetReportsNoGroups;
    /// <summary>A fragile group is called out, with the explanation of why it matters.</summary>
    [ Test ]
    procedure TestFragileIsCalledOutInTheReport;
    /// <summary>The report states how much was analysed.</summary>
    [ Test ]
    procedure TestReportStatesTheScope;
    /// <summary>Line numbers are the editor's, counted from 1: the lexer counts from 0, and
    /// passing that through sent every reader of the report to the line above.</summary>
    [ Test ]
    procedure TestEdgeLineNumberIsOneBased;
  end;

  /// <summary>Dotted unit names, which the suite and most modern code use.</summary>
  [ TestFixture ]
  TTestDecirculariserDottedNames = class
  public
    /// <summary>Two dotted units that use each other are a group.  Resolving every dotted
    /// reference on its last part alone missed them, so a project of App.Xxx units looked
    /// acyclic.</summary>
    [ Test ]
    procedure TestDottedUnitsFormAGroup;
    /// <summary>An RTL entry ( <c>System.Types</c> ) is no edge to a project unit of its last part
    /// ( Types.pas ).  Resolving it on the leaf made a false cycle, judged the RTL entry against the
    /// wrong unit's exports and offered a genuinely used entry for removal.</summary>
    [ Test ]
    procedure TestDottedRtlNameIsNotAProjectUnitOfItsLeaf;
  end;

  /// <summary>Start-up code, which decides whether a dead entry may be deleted by a tool.</summary>
  [ TestFixture ]
  TTestDecirculariserStartupCode = class
  public
    /// <summary>An initialization section is start-up code.</summary>
    [ Test ]
    procedure TestInitializationSectionCounts;
    /// <summary>A finalization section alone is start-up code too.</summary>
    [ Test ]
    procedure TestFinalizationSectionCounts;
    /// <summary>A class constructor runs before the unit's code is used, so it counts.</summary>
    [ Test ]
    procedure TestClassConstructorCounts;
    /// <summary>The words inside a comment or a string are not code, and an ordinary
    /// constructor is not start-up code.</summary>
    [ Test ]
    procedure TestWordsInCommentsAndPlainConstructorsDoNotCount;
    /// <summary>A dead entry to a plain unit is the one case offered for automatic removal.</summary>
    [ Test ]
    procedure TestDeadEntryToPlainUnitCanBeRemoved;
    /// <summary>A dead entry to a unit with start-up code is NOT offered: removing it compiles
    /// but can unlink or reorder that code, which nothing would report.</summary>
    [ Test ]
    procedure TestDeadEntryToUnitWithStartupCodeIsNotOffered;
    /// <summary>Only dead entries are ever offered, never an edge that carries identifiers.</summary>
    [ Test ]
    procedure TestExtractableEdgeIsNeverOffered;
  end;

  /// <summary><c>RemoveUsesEntry</c>: removes exactly one entry and changes nothing else.</summary>
  [ TestFixture ]
  TTestRemoveUsesEntry = class
  public
    /// <summary>A middle entry on one line takes its comma and space with it.</summary>
    [ Test ]
    procedure TestMiddleEntryOnOneLine;
    /// <summary>The first entry on one line.</summary>
    [ Test ]
    procedure TestFirstEntryOnOneLine;
    /// <summary>The last entry takes the comma before it, so the semicolon stays.</summary>
    [ Test ]
    procedure TestLastEntryOnOneLine;
    /// <summary>An entry on a line of its own takes the whole line, line break included.</summary>
    [ Test ]
    procedure TestEntryOnItsOwnLineTakesTheLine;
    /// <summary>The last of several entries, each on its own line, leaves the one before it
    /// ending in the semicolon.</summary>
    [ Test ]
    procedure TestLastEntryOnItsOwnLine;
    /// <summary>The only entry takes the whole uses clause with it.</summary>
    [ Test ]
    procedure TestOnlyEntryRemovesTheClause;
    /// <summary>An <c>in '...'</c> entry goes with its path.</summary>
    [ Test ]
    procedure TestEntryWithInPath;
    /// <summary>A dotted entry is NOT found by its last part: <c>Types</c> must never remove
    /// <c>System.Types</c>, which the compiler never resolves to a project's Types.pas.</summary>
    [ Test ]
    procedure TestDottedEntryIsNotFoundByLeafName;
    /// <summary>A dotted entry is found by its full name, which is how the analyser names the edge.</summary>
    [ Test ]
    procedure TestDottedEntryFoundByFullName;
    /// <summary>Only the named section is edited: the same name in the other clause is untouched.</summary>
    [ Test ]
    procedure TestOnlyTheNamedSectionIsEdited;
    /// <summary>A compiler directive in the clause is refused, source unchanged.</summary>
    [ Test ]
    procedure TestDirectiveInClauseIsRefused;
    /// <summary>An entry that is not there is refused with a reason, source unchanged.</summary>
    [ Test ]
    procedure TestMissingEntryIsRefused;
    /// <summary>A comment beside the deleted text survives.</summary>
    [ Test ]
    procedure TestCommentOutsideTheDeletionSurvives;
    /// <summary>A comment that would be swallowed is refused rather than lost.</summary>
    [ Test ]
    procedure TestCommentInsideTheDeletionIsRefused;
    /// <summary>A comment closing the entry's line describes the entry; left behind it would describe the
    /// next one, so the removal is refused - for a middle entry, for the last one, and behind another
    /// comment.</summary>
    [ Test ]
    procedure TestTrailingLineCommentIsRefused;
  end;

  /// <summary>Units a name search cannot judge, which must never be offered for automatic
  /// removal: the review found each of these reported "dead, auto" while removing the entry broke
  /// the build or, worse, the program, silently.</summary>
  [ TestFixture ]
  TTestDecirculariserMustKeep = class
  public
    /// <summary>A helper's methods are called by member name, never by the helper's, so nothing of
    /// its unit is seen to cross; removing the entry breaks the build or binds another helper.</summary>
    [ Test ]
    procedure TestHelperUnitIsNotOffered;
    /// <summary>An old-style <c>begin ... end.</c> block runs at start-up like an initialization
    /// section, which HasStartupCode alone did not see: removal would silently drop its registrations.</summary>
    [ Test ]
    procedure TestOldStyleInitialisationBlockIsNotOffered;
    /// <summary>A unit linking a resource ( <c>{$R}</c> ) is needed for it: removal compiles and loses
    /// the icons, manifest or string tables at run time.</summary>
    [ Test ]
    procedure TestResourceLinkingUnitIsNotOffered;
    /// <summary>A link made in the Object Inspector lives only in the form: its words count, so the
    /// data module it names is used, not dead.</summary>
    [ Test ]
    procedure TestFormWordMakesTheEdgeUsed;
    /// <summary>A unit whose form could not be read cannot be judged: its dead-looking entry stays
    /// for the compiler to settle.</summary>
    [ Test ]
    procedure TestUnreadableFormIsNotOffered;
    /// <summary>A unit whose code is in an included file cannot be judged: every edge looks dead.</summary>
    [ Test ]
    procedure TestIncludeAfterInterfaceIsNotOffered;
    /// <summary>Which includes count: a file after <c>interface</c> does, the usual settings include
    /// before it and the <c>{$I+}</c> switch do not ( else no unit of this project could be judged ).</summary>
    [ Test ]
    procedure TestIncludesFileAfterInterface;
  end;

  /// <summary><c>UsesEditBetween</c>: the one span that turns the old text into the new, which the
  /// plug-in replays so the rest of the buffer is left alone.</summary>
  [ TestFixture ]
  TTestUsesEditBetween = class
  public
    /// <summary>A removal inside the text is that removal and nothing more.</summary>
    [ Test ]
    procedure TestRemovalIsTheOnlySpan;
    /// <summary>Equal texts give an empty edit.</summary>
    [ Test ]
    procedure TestEqualTextsGiveNoEdit;
    /// <summary>A span never starts inside a character: é and è share their lead byte.</summary>
    [ Test ]
    procedure TestSpanDoesNotSplitACharacter;
    /// <summary>A removal that repeats the text after it ( "aa" to "a" ) still replays to the new text.</summary>
    [ Test ]
    procedure TestRepeatedTextReplaysExactly;
    /// <summary>A span never ends inside a character either: é and ĩ share their second byte.</summary>
    [ Test ]
    procedure TestSpanEndDoesNotSplitACharacter;
  end;

implementation

uses
  System.SysUtils, System.Classes,
  UsesClauseManagerCore, DecirculariserCore, UnusedUnitCore;

{ ---------------------------------------------------------------------------
  Helpers
  --------------------------------------------------------------------------- }

/// <summary>Joins the supplied lines with CRLF and returns them as UTF-8 source text.</summary>
function Src( const ALines: array of string ): UTF8String;
var
  sb                : TStringBuilder;
  I                 : Integer;
begin
  sb                := TStringBuilder.Create;
  try
    for I := Low( ALines ) to High( ALines ) do
      sb.Append( ALines[ I ] ).Append( sLineBreak );
    Result          := UTF8Encode( sb.ToString );
  finally
    sb.Free;
  end;
end;

/// <summary>Returns the group containing the named unit; fails the test when there is none.</summary>
function GroupWith( const AGroups: TArray<TDcGroup>; const AUnitName: string ): TDcGroup;
var
  G                 : TDcGroup;
  S                 : string;
begin
  for G in AGroups do
    for S in G.Units do
      if SameText( S, AUnitName ) then
        Exit( G );
  Assert.Fail( 'No entangled group contains ' + AUnitName );
  Result            := Default( TDcGroup );
end;

/// <summary>Returns the candidate for a specific edge; fails the test when it is absent.</summary>
function CandidateFor( const AGroup: TDcGroup; const AFrom, ATo: string ): TDcBreakCandidate;
var
  C                 : TDcBreakCandidate;
begin
  for C in AGroup.Candidates do
    if SameText( C.Edge.FromUnit, AFrom ) and SameText( C.Edge.ToUnit, ATo ) then
      Exit( C );
  Assert.Fail( Format( 'No break candidate for %s -> %s', [ AFrom, ATo ] ) );
  Result            := Default( TDcBreakCandidate );
end;

{ TTestDecirculariserGraph }

procedure TTestDecirculariserGraph.TestAcyclicSetHasNoGroups;
var
  D                 : TDecirculariser;
begin
  D                 := TDecirculariser.Create;
  try
    D.AddUnit( 'Leaf', Src( [
          'unit Leaf;', 'interface', 'procedure LeafThing;', 'implementation', 'end.' ] ) );
    D.AddUnit( 'Trunk', Src( [
          'unit Trunk;', 'interface', 'implementation', 'uses Leaf;',
          'procedure Go;', 'begin', '  LeafThing;', 'end;', 'end.' ] ) );
    D.Analyse;
    Assert.AreEqual<Integer>( 0, Length( D.Groups ),
      'a one-way dependency is not an entanglement' );
  finally
    D.Free;
  end;
end;

procedure TTestDecirculariserGraph.TestMutualPairIsOneGroup;
var
  D                 : TDecirculariser;
begin
  D                 := TDecirculariser.Create;
  try
    D.AddUnit( 'Alpha', Src( [
          'unit Alpha;', 'interface', 'procedure AlphaThing;',
          'implementation', 'uses Beta;', 'end.' ] ) );
    D.AddUnit( 'Beta', Src( [
          'unit Beta;', 'interface', 'procedure BetaThing;',
          'implementation', 'uses Alpha;', 'end.' ] ) );
    D.Analyse;
    Assert.AreEqual<Integer>( 1, Length( D.Groups ), 'the pair should be one entangled group' );
    Assert.AreEqual<Integer>( 2, Length( D.Groups[ 0 ].Units ), 'containing both units' );
  finally
    D.Free;
  end;
end;

procedure TTestDecirculariserGraph.TestGroupNamesItsMembers;
var
  D                 : TDecirculariser;
  G                 : TDcGroup;
begin
  D                 := TDecirculariser.Create;
  try
    D.AddUnit( 'Alpha', Src( [ 'unit Alpha;', 'interface', 'implementation', 'uses Beta;', 'end.' ] ) );
    D.AddUnit( 'Beta', Src( [ 'unit Beta;', 'interface', 'implementation', 'uses Alpha;', 'end.' ] ) );
    D.Analyse;
    G               := GroupWith( D.Groups, 'Alpha' );
    Assert.AreEqual( 'Alpha', G.Units[ 0 ], False, 'members are listed alphabetically' );
    Assert.AreEqual( 'Beta', G.Units[ 1 ], False, 'and both are present' );
  finally
    D.Free;
  end;
end;

procedure TTestDecirculariserGraph.TestReferenceOutsideTheSetIsIgnored;
var
  D                 : TDecirculariser;
begin
  D                 := TDecirculariser.Create;
  try
    { Both units also use System.Classes, which is not in the analysed set. }
    D.AddUnit( 'Alpha', Src( [
          'unit Alpha;', 'interface', 'uses System.Classes;', 'implementation', 'end.' ] ) );
    D.AddUnit( 'Beta', Src( [
          'unit Beta;', 'interface', 'uses System.Classes;', 'implementation', 'end.' ] ) );
    D.Analyse;
    Assert.AreEqual<Integer>( 0, Length( D.Groups ),
      'a shared RTL dependency does not entangle two units' );
  finally
    D.Free;
  end;
end;

procedure TTestDecirculariserGraph.TestThreeUnitRingIsOneGroupOfThree;
var
  D                 : TDecirculariser;
begin
  D                 := TDecirculariser.Create;
  try
    D.AddUnit( 'One', Src( [ 'unit One;', 'interface', 'implementation', 'uses Two;', 'end.' ] ) );
    D.AddUnit( 'Two', Src( [ 'unit Two;', 'interface', 'implementation', 'uses Three;', 'end.' ] ) );
    D.AddUnit( 'Three', Src( [ 'unit Three;', 'interface', 'implementation', 'uses One;', 'end.' ] ) );
    D.Analyse;
    Assert.AreEqual<Integer>( 1, Length( D.Groups ), 'a ring is a single group' );
    Assert.AreEqual<Integer>( 3, Length( D.Groups[ 0 ].Units ), 'of all three units' );
  finally
    D.Free;
  end;
end;

procedure TTestDecirculariserGraph.TestTwoSeparateCyclesAreTwoGroups;
var
  D                 : TDecirculariser;
begin
  D                 := TDecirculariser.Create;
  try
    D.AddUnit( 'Alpha', Src( [ 'unit Alpha;', 'interface', 'implementation', 'uses Beta;', 'end.' ] ) );
    D.AddUnit( 'Beta', Src( [ 'unit Beta;', 'interface', 'implementation', 'uses Alpha;', 'end.' ] ) );
    D.AddUnit( 'Gamma', Src( [ 'unit Gamma;', 'interface', 'implementation', 'uses Delta;', 'end.' ] ) );
    D.AddUnit( 'Delta', Src( [ 'unit Delta;', 'interface', 'implementation', 'uses Gamma;', 'end.' ] ) );
    D.Analyse;
    Assert.AreEqual<Integer>( 2, Length( D.Groups ), 'unrelated cycles stay separate groups' );
  finally
    D.Free;
  end;
end;

procedure TTestDecirculariserGraph.TestAddingSameUnitTwiceReplacesIt;
var
  D                 : TDecirculariser;
begin
  D                 := TDecirculariser.Create;
  try
    D.AddUnit( 'Alpha', Src( [ 'unit Alpha;', 'interface', 'implementation', 'end.' ] ) );
    D.AddUnit( 'Alpha', Src( [ 'unit Alpha;', 'interface', 'implementation', 'uses Beta;', 'end.' ] ) );
    D.AddUnit( 'Beta', Src( [ 'unit Beta;', 'interface', 'implementation', 'uses Alpha;', 'end.' ] ) );
    D.Analyse;
    Assert.AreEqual<Integer>( 2, D.UnitCount, 'the second Alpha replaces the first' );
    Assert.AreEqual<Integer>( 1, Length( D.Groups ), 'and it is the later source that is analysed' );
  finally
    D.Free;
  end;
end;

{ TTestDecirculariserClassification }

procedure TTestDecirculariserClassification.TestTwoImplementationEdgesIsBenign;
var
  D                 : TDecirculariser;
begin
  D                 := TDecirculariser.Create;
  try
    D.AddUnit( 'Alpha', Src( [ 'unit Alpha;', 'interface', 'implementation', 'uses Beta;', 'end.' ] ) );
    D.AddUnit( 'Beta', Src( [ 'unit Beta;', 'interface', 'implementation', 'uses Alpha;', 'end.' ] ) );
    D.Analyse;
    Assert.IsTrue( D.Groups[ 0 ].Kind = dcgBenign,
      'both directions in the implementation section is legal Delphi and costs nothing' );
  finally
    D.Free;
  end;
end;

procedure TTestDecirculariserClassification.TestSingleImplementationEdgeIsFragile;
var
  D                 : TDecirculariser;
begin
  D                 := TDecirculariser.Create;
  try
    { Beta is used by Alpha in the INTERFACE; Alpha is used by Beta only in the
      implementation. One promotion of that second clause and the build stops. }
    D.AddUnit( 'Alpha', Src( [
          'unit Alpha;', 'interface', 'uses Beta;', 'implementation', 'end.' ] ) );
    D.AddUnit( 'Beta', Src( [
          'unit Beta;', 'interface', 'implementation', 'uses Alpha;', 'end.' ] ) );
    D.Analyse;
    Assert.AreEqual<Integer>( 1, Length( D.Groups ), 'the pair is entangled' );
    Assert.IsTrue( D.Groups[ 0 ].Kind = dcgFragile,
      'a group held by a single implementation edge is one promotion away from E2004' );
  finally
    D.Free;
  end;
end;

procedure TTestDecirculariserClassification.TestEdgeCountsAreSplitBySection;
var
  D                 : TDecirculariser;
  G                 : TDcGroup;
begin
  D                 := TDecirculariser.Create;
  try
    D.AddUnit( 'Alpha', Src( [
          'unit Alpha;', 'interface', 'uses Beta;', 'implementation', 'end.' ] ) );
    D.AddUnit( 'Beta', Src( [
          'unit Beta;', 'interface', 'implementation', 'uses Alpha;', 'end.' ] ) );
    D.Analyse;
    G               := D.Groups[ 0 ];
    Assert.AreEqual<Integer>( 1, G.InterfaceEdgeCount, 'one interface edge' );
    Assert.AreEqual<Integer>( 1, G.ImplementationEdgeCount, 'and one implementation edge' );
  finally
    D.Free;
  end;
end;

procedure TTestDecirculariserClassification.TestFragileGroupSortsAboveBenign;
var
  D                 : TDecirculariser;
begin
  D                 := TDecirculariser.Create;
  try
    { A three-unit benign mesh, and a two-unit fragile pair. The small dangerous one
      must come first however impressive the large one looks. }
    D.AddUnit( 'One', Src( [ 'unit One;', 'interface', 'implementation', 'uses Two;', 'end.' ] ) );
    D.AddUnit( 'Two', Src( [ 'unit Two;', 'interface', 'implementation', 'uses Three;', 'end.' ] ) );
    D.AddUnit( 'Three', Src( [ 'unit Three;', 'interface', 'implementation', 'uses One;', 'end.' ] ) );
    D.AddUnit( 'Alpha', Src( [ 'unit Alpha;', 'interface', 'uses Beta;', 'implementation', 'end.' ] ) );
    D.AddUnit( 'Beta', Src( [ 'unit Beta;', 'interface', 'implementation', 'uses Alpha;', 'end.' ] ) );
    D.Analyse;
    Assert.AreEqual<Integer>( 2, Length( D.Groups ), 'two groups' );
    Assert.IsTrue( D.Groups[ 0 ].Kind = dcgFragile,
      'the fragile pair must be reported before the larger benign mesh' );
    Assert.AreEqual<Integer>( 3, Length( D.Groups[ 1 ].Units ), 'the mesh comes second' );
  finally
    D.Free;
  end;
end;

{ TTestDecirculariserCandidates }

procedure TTestDecirculariserCandidates.TestEdgeWithNoCrossingSymbolsIsUnused;
var
  D                 : TDecirculariser;
  C                 : TDcBreakCandidate;
begin
  D                 := TDecirculariser.Create;
  try
    { Alpha uses Beta but never mentions anything Beta exports. }
    D.AddUnit( 'Alpha', Src( [
          'unit Alpha;', 'interface', 'procedure AlphaThing;',
          'implementation', 'uses Beta;', 'end.' ] ) );
    D.AddUnit( 'Beta', Src( [
          'unit Beta;', 'interface', 'procedure BetaThing;',
          'implementation', 'uses Alpha;',
          'procedure Go;', 'begin', '  AlphaThing;', 'end;', 'end.' ] ) );
    D.Analyse;
    C               := CandidateFor( D.Groups[ 0 ], 'Alpha', 'Beta' );
    Assert.IsTrue( C.Verdict = dcvUnusedEdge,
      'nothing of Beta is referenced by Alpha, so the uses entry is dead' );
    Assert.AreEqual<Integer>( 0, Length( C.CrossingSymbols ), 'and no symbol crosses it' );
  finally
    D.Free;
  end;
end;

procedure TTestDecirculariserCandidates.TestEdgeWithOneSymbolIsExtractable;
var
  D                 : TDecirculariser;
  C                 : TDcBreakCandidate;
begin
  D                 := TDecirculariser.Create;
  try
    D.AddUnit( 'Alpha', Src( [
          'unit Alpha;', 'interface', 'procedure AlphaThing;',
          'implementation', 'uses Beta;',
          'procedure AlphaThing;', 'begin', '  BetaThing;', 'end;', 'end.' ] ) );
    D.AddUnit( 'Beta', Src( [
          'unit Beta;', 'interface', 'procedure BetaThing;',
          'implementation', 'uses Alpha;', 'end.' ] ) );
    D.Analyse;
    C               := CandidateFor( D.Groups[ 0 ], 'Alpha', 'Beta' );
    Assert.IsTrue( C.Verdict = dcvFewSymbols, 'one identifier crossing is an extraction job' );
    Assert.AreEqual<Integer>( 1, Length( C.CrossingSymbols ), 'exactly one symbol crosses' );
    Assert.AreEqual( 'BetaThing', C.CrossingSymbols[ 0 ], False, 'and it is named' );
  finally
    D.Free;
  end;
end;

procedure TTestDecirculariserCandidates.TestEdgeAboveThresholdIsCollaboration;
var
  D                 : TDecirculariser;
  C                 : TDcBreakCandidate;
begin
  D                 := TDecirculariser.Create;
  try
    D.FewSymbolsLimit := 1;
    D.AddUnit( 'Alpha', Src( [
          'unit Alpha;', 'interface', 'procedure AlphaThing;',
          'implementation', 'uses Beta;',
          'procedure AlphaThing;', 'begin', '  BetaOne;', '  BetaTwo;', 'end;', 'end.' ] ) );
    D.AddUnit( 'Beta', Src( [
          'unit Beta;', 'interface', 'procedure BetaOne;', 'procedure BetaTwo;',
          'implementation', 'uses Alpha;', 'end.' ] ) );
    D.Analyse;
    C               := CandidateFor( D.Groups[ 0 ], 'Alpha', 'Beta' );
    Assert.AreEqual<Integer>( 2, Length( C.CrossingSymbols ), 'two symbols cross' );
    Assert.IsTrue( C.Verdict = dcvManySymbols,
      'above the configured threshold this is collaboration, not a refactoring' );
  finally
    D.Free;
  end;
end;

procedure TTestDecirculariserCandidates.TestCandidatesAreRankedCheapestFirst;
var
  D                 : TDecirculariser;
  G                 : TDcGroup;
begin
  D                 := TDecirculariser.Create;
  try
    { Alpha -> Beta carries one symbol; Beta -> Alpha carries none. The dead one first. }
    D.AddUnit( 'Alpha', Src( [
          'unit Alpha;', 'interface', 'procedure AlphaThing;',
          'implementation', 'uses Beta;',
          'procedure AlphaThing;', 'begin', '  BetaThing;', 'end;', 'end.' ] ) );
    D.AddUnit( 'Beta', Src( [
          'unit Beta;', 'interface', 'procedure BetaThing;',
          'implementation', 'uses Alpha;', 'end.' ] ) );
    D.Analyse;
    G               := D.Groups[ 0 ];
    Assert.AreEqual<Integer>( 2, Length( G.Candidates ), 'both implementation edges are candidates' );
    Assert.IsTrue( G.Candidates[ 0 ].Verdict = dcvUnusedEdge,
      'the edge that costs nothing to remove is offered first' );
    Assert.AreEqual( 'Beta', G.Candidates[ 0 ].Edge.FromUnit, False,
      'and that is the Beta -> Alpha edge' );
  finally
    D.Free;
  end;
end;

procedure TTestDecirculariserCandidates.TestInterfaceEdgesAreNeverCandidates;
var
  D                 : TDecirculariser;
  C                 : TDcBreakCandidate;
begin
  D                 := TDecirculariser.Create;
  try
    D.AddUnit( 'Alpha', Src( [
          'unit Alpha;', 'interface', 'uses Beta;', 'implementation', 'end.' ] ) );
    D.AddUnit( 'Beta', Src( [
          'unit Beta;', 'interface', 'implementation', 'uses Alpha;', 'end.' ] ) );
    D.Analyse;
    for C in D.Groups[ 0 ].Candidates do
      Assert.IsTrue( C.Edge.Section = usImplementation,
        'only implementation edges can be moved, so only they are offered' );
    Assert.AreEqual<Integer>( 1, Length( D.Groups[ 0 ].Candidates ),
      'the single implementation edge is the only candidate' );
  finally
    D.Free;
  end;
end;

procedure TTestDecirculariserCandidates.TestCandidateAdviceNamesBothUnits;
var
  D                 : TDecirculariser;
  C                 : TDcBreakCandidate;
begin
  D                 := TDecirculariser.Create;
  try
    D.AddUnit( 'Alpha', Src( [
          'unit Alpha;', 'interface', 'procedure AlphaThing;',
          'implementation', 'uses Beta;', 'end.' ] ) );
    D.AddUnit( 'Beta', Src( [
          'unit Beta;', 'interface', 'procedure BetaThing;',
          'implementation', 'uses Alpha;', 'end.' ] ) );
    D.Analyse;
    C               := CandidateFor( D.Groups[ 0 ], 'Alpha', 'Beta' );
    Assert.IsTrue( Pos( 'Alpha', C.Advice ) > 0, 'the advice names the unit to edit' );
    Assert.IsTrue( Pos( 'Beta', C.Advice ) > 0, 'and the unit to stop using' );
  finally
    D.Free;
  end;
end;

procedure TTestDecirculariserCandidates.TestAmbiguousSymbolsAreExcludedAndCounted;
var
  D                 : TDecirculariser;
  C                 : TDcBreakCandidate;
begin
  D                 := TDecirculariser.Create;
  try
    { Both units declare FormCreate - the shape every VCL form has. Alpha referencing
      "FormCreate" is its OWN, and is no reason for it to use Beta. }
    D.AddUnit( 'Alpha', Src( [
          'unit Alpha;', 'interface', 'procedure FormCreate;',
          'implementation', 'uses Beta;',
          'procedure FormCreate;', 'begin', 'end;', 'end.' ] ) );
    D.AddUnit( 'Beta', Src( [
          'unit Beta;', 'interface', 'procedure FormCreate;',
          'implementation', 'uses Alpha;', 'end.' ] ) );
    D.Analyse;
    C               := CandidateFor( D.Groups[ 0 ], 'Alpha', 'Beta' );
    Assert.AreEqual<Integer>( 0, Length( C.CrossingSymbols ),
      'an identifier both units declare must not be counted as crossing the edge' );
    Assert.IsTrue( C.AmbiguousSymbolCount > 0,
      'but it is counted, so the exclusion is visible rather than silent' );
    Assert.IsTrue( C.Verdict = dcvAmbiguous,
      'and the edge is reported as UNDECIDABLE rather than confidently dead - advising a '
      + 'deletion on this evidence would be advising a guess' );
    Assert.IsTrue( Pos( 'Cannot tell', C.Advice ) > 0,
      'the advice says plainly that it cannot tell' );
  finally
    D.Free;
  end;
end;

{ TTestDecirculariserReport }

procedure TTestDecirculariserReport.TestCleanSetReportsNoGroups;
var
  D                 : TDecirculariser;
  S                 : string;
begin
  D                 := TDecirculariser.Create;
  try
    D.AddUnit( 'Leaf', Src( [ 'unit Leaf;', 'interface', 'implementation', 'end.' ] ) );
    D.AddUnit( 'Trunk', Src( [ 'unit Trunk;', 'interface', 'implementation', 'uses Leaf;', 'end.' ] ) );
    D.Analyse;
    S               := D.Report;
    Assert.IsTrue( Pos( 'No entangled groups', S ) > 0,
      'a clean set should say so rather than print an empty list' );
  finally
    D.Free;
  end;
end;

procedure TTestDecirculariserReport.TestFragileIsCalledOutInTheReport;
var
  D                 : TDecirculariser;
  S                 : string;
begin
  D                 := TDecirculariser.Create;
  try
    D.AddUnit( 'Alpha', Src( [ 'unit Alpha;', 'interface', 'uses Beta;', 'implementation', 'end.' ] ) );
    D.AddUnit( 'Beta', Src( [ 'unit Beta;', 'interface', 'implementation', 'uses Alpha;', 'end.' ] ) );
    D.Analyse;
    S               := D.Report;
    Assert.IsTrue( Pos( 'FRAGILE', S ) > 0, 'the fragile group is labelled' );
    Assert.IsTrue( Pos( 'E2004', S ) > 0, 'and the report says what will actually happen' );
  finally
    D.Free;
  end;
end;

procedure TTestDecirculariserReport.TestReportStatesTheScope;
var
  D                 : TDecirculariser;
  S                 : string;
begin
  D                 := TDecirculariser.Create;
  try
    D.AddUnit( 'Alpha', Src( [ 'unit Alpha;', 'interface', 'implementation', 'uses Beta;', 'end.' ] ) );
    D.AddUnit( 'Beta', Src( [ 'unit Beta;', 'interface', 'implementation', 'uses Alpha;', 'end.' ] ) );
    D.Analyse;
    S               := D.Report;
    Assert.IsTrue( Pos( 'Units analysed: 2', S ) > 0,
      'the report states how much was looked at, so a partial set is visible' );
  finally
    D.Free;
  end;
end;

procedure TTestDecirculariserReport.TestEdgeLineNumberIsOneBased;
var
  D                 : TDecirculariser;
  G                 : TDcGroup;
begin
  D                 := TDecirculariser.Create;
  try
    { "uses Beta;" is on line 5 of Alpha as the editor numbers it. }
    D.AddUnit( 'Alpha', Src( [
          'unit Alpha;', 'interface', 'procedure AlphaThing;', 'implementation', 'uses Beta;', 'end.' ] ) );
    D.AddUnit( 'Beta', Src( [
          'unit Beta;', 'interface', 'uses Alpha;', 'procedure BetaThing;', 'implementation', 'end.' ] ) );
    D.Analyse;
    G               := GroupWith( D.Groups, 'Alpha' );
    Assert.AreEqual<Integer>( 5, CandidateFor( G, 'Alpha', 'Beta' ).Edge.LineNumber,
      'the line the editor shows' );
    Assert.IsTrue( Pos( '(line 5)', D.Report ) > 0, 'and the report prints the same line' );
  finally
    D.Free;
  end;
end;

{ TTestDecirculariserDottedNames }

procedure TTestDecirculariserDottedNames.TestDottedUnitsFormAGroup;
var
  D                 : TDecirculariser;
begin
  D                 := TDecirculariser.Create;
  try
    D.AddUnit( 'App.Alpha', Src( [
          'unit App.Alpha;', 'interface', 'procedure AlphaThing;', 'implementation', 'uses App.Beta;', 'end.' ] ) );
    D.AddUnit( 'App.Beta', Src( [
          'unit App.Beta;', 'interface', 'procedure BetaThing;', 'implementation', 'uses App.Alpha;', 'end.' ] ) );
    D.Analyse;
    Assert.AreEqual<Integer>( 1, Length( D.Groups ), 'App.Alpha and App.Beta use each other' );
    Assert.AreEqual<Integer>( 2, Length( D.Groups[ 0 ].Units ), 'one group of both' );
  finally
    D.Free;
  end;
end;

procedure TTestDecirculariserDottedNames.TestDottedRtlNameIsNotAProjectUnitOfItsLeaf;
var
  D                 : TDecirculariser;
begin
  D                 := TDecirculariser.Create;
  try
    D.AddUnit( 'Alpha', Src( [
          'unit Alpha;', 'interface', 'procedure AlphaThing;', 'implementation', 'uses System.Types;', 'end.' ] ) );
    D.AddUnit( 'Types', Src( [
          'unit Types;', 'interface', 'procedure TypesThing;', 'implementation', 'uses Alpha;', 'end.' ] ) );
    D.Analyse;
    Assert.AreEqual<Integer>( 0, Length( D.Groups ), 'System.Types is the RTL unit, not the project''s Types' );
  finally
    D.Free;
  end;
end;

{ TTestDecirculariserStartupCode }

procedure TTestDecirculariserStartupCode.TestInitializationSectionCounts;
begin
  Assert.IsTrue( HasStartupCode( Src( [
          'unit A;', 'interface', 'implementation', 'initialization', '  RegisterThings;', 'end.' ] ) ) );
end;

procedure TTestDecirculariserStartupCode.TestFinalizationSectionCounts;
begin
  Assert.IsTrue( HasStartupCode( Src( [
          'unit A;', 'interface', 'implementation', 'finalization', '  FreeThings;', 'end.' ] ) ) );
end;

procedure TTestDecirculariserStartupCode.TestClassConstructorCounts;
begin
  Assert.IsTrue( HasStartupCode( Src( [
          'unit A;', 'interface', 'type', '  TA = class', '    class constructor Create;', '  end;',
          'implementation', 'class constructor TA.Create;', 'begin', 'end;', 'end.' ] ) ) );
end;

procedure TTestDecirculariserStartupCode.TestWordsInCommentsAndPlainConstructorsDoNotCount;
begin
  Assert.IsFalse( HasStartupCode( Src( [
          'unit A;', 'interface', 'type', '  TA = class', '    constructor Create;', '  end;',
          'const S = ''initialization'';', 'implementation', '{ finalization }', '// class constructor',
          'constructor TA.Create;', 'begin', 'end;', 'end.' ] ) ) );
end;

/// <summary>A pair whose Alpha -> Beta implementation edge carries nothing; Beta is given ATail.</summary>
function DeadEdgePair( const ABetaTail: array of string ): TDecirculariser;
var
  Lines             : TArray<string>;
  I                 : Integer;
begin
  Result            := TDecirculariser.Create;
  Result.AddUnit( 'Alpha', Src( [
        'unit Alpha;', 'interface', 'procedure AlphaThing;', 'implementation', 'uses Beta;', 'end.' ] ) );
  Lines             := [ 'unit Beta;', 'interface', 'uses Alpha;', 'procedure BetaThing;', 'implementation' ];
  for I := Low( ABetaTail ) to High( ABetaTail ) do
    Lines           := Lines + [ ABetaTail[ I ] ];
  Result.AddUnit( 'Beta', Src( Lines + [ 'end.' ] ) );
  Result.Analyse;
end;

procedure TTestDecirculariserStartupCode.TestDeadEntryToPlainUnitCanBeRemoved;
var
  D                 : TDecirculariser;
  C                 : TDcBreakCandidate;
begin
  D                 := DeadEdgePair( [ ] );
  try
    C               := CandidateFor( GroupWith( D.Groups, 'Alpha' ), 'Alpha', 'Beta' );
    Assert.AreEqual<TDcVerdict>( dcvUnusedEdge, C.Verdict, 'nothing of Beta is used by Alpha' );
    Assert.IsFalse( C.TargetHasStartupCode );
    Assert.IsTrue( C.CanAutoRemove, 'a dead entry to a plain unit is the safe case' );
  finally
    D.Free;
  end;
end;

procedure TTestDecirculariserStartupCode.TestDeadEntryToUnitWithStartupCodeIsNotOffered;
var
  D                 : TDecirculariser;
  C                 : TDcBreakCandidate;
begin
  D                 := DeadEdgePair( [ 'initialization', '  RegisterThings;' ] );
  try
    C               := CandidateFor( GroupWith( D.Groups, 'Alpha' ), 'Alpha', 'Beta' );
    Assert.AreEqual<TDcVerdict>( dcvUnusedEdge, C.Verdict, 'still dead: nothing of Beta is used' );
    Assert.IsTrue( C.TargetHasStartupCode );
    Assert.IsFalse( C.CanAutoRemove, 'but not for a tool to delete' );
    Assert.IsTrue( Pos( 'start-up code', C.Advice ) > 0, 'and the advice says why' );
  finally
    D.Free;
  end;
end;

procedure TTestDecirculariserStartupCode.TestExtractableEdgeIsNeverOffered;
var
  D                 : TDecirculariser;
  C                 : TDcBreakCandidate;
begin
  D                 := TDecirculariser.Create;
  try
    D.AddUnit( 'Alpha', Src( [
          'unit Alpha;', 'interface', 'procedure AlphaThing;', 'implementation', 'uses Beta;',
          'procedure AlphaThing;', 'begin', '  BetaThing;', 'end;', 'end.' ] ) );
    D.AddUnit( 'Beta', Src( [
          'unit Beta;', 'interface', 'uses Alpha;', 'procedure BetaThing;', 'implementation', 'end.' ] ) );
    D.Analyse;
    C               := CandidateFor( GroupWith( D.Groups, 'Alpha' ), 'Alpha', 'Beta' );
    Assert.AreEqual<TDcVerdict>( dcvFewSymbols, C.Verdict, 'BetaThing crosses the edge' );
    Assert.IsFalse( C.CanAutoRemove, 'an edge carrying identifiers is never removed by the tool' );
  finally
    D.Free;
  end;
end;

{ TTestRemoveUsesEntry }

/// <summary>Removes AName from ASection of ASource and asserts the result is exactly AExpected.</summary>
procedure CheckRemoved( const ASource: array of string; const AName: string; ASection: TUsesSection;
  const AExpected: array of string );
var
  sNew              : UTF8String;
  sWhy              : string;
begin
  Assert.IsTrue( RemoveUsesEntry( Src( ASource ), AName, ASection, sNew, sWhy ), 'refused: ' + sWhy );
  Assert.AreEqual( string( Src( AExpected ) ), string( sNew ), 'every other byte unchanged' );
end;

/// <summary>Asserts the removal is refused, the source comes back unchanged and a reason is given.</summary>
procedure CheckRefused( const ASource: array of string; const AName: string; ASection: TUsesSection );
var
  sNew              : UTF8String;
  sWhy              : string;
begin
  Assert.IsFalse( RemoveUsesEntry( Src( ASource ), AName, ASection, sNew, sWhy ), 'should be refused' );
  Assert.AreEqual( string( Src( ASource ) ), string( sNew ), 'source unchanged on refusal' );
  Assert.IsTrue( sWhy <> '', 'a refusal says why' );
end;

procedure TTestRemoveUsesEntry.TestMiddleEntryOnOneLine;
begin
  CheckRemoved( [ 'unit U;', 'interface', 'implementation', 'uses A, B, C;', 'end.' ], 'B', usImplementation,
    [ 'unit U;', 'interface', 'implementation', 'uses A, C;', 'end.' ] );
end;

procedure TTestRemoveUsesEntry.TestFirstEntryOnOneLine;
begin
  CheckRemoved( [ 'unit U;', 'interface', 'implementation', 'uses A, B, C;', 'end.' ], 'A', usImplementation,
    [ 'unit U;', 'interface', 'implementation', 'uses B, C;', 'end.' ] );
end;

procedure TTestRemoveUsesEntry.TestLastEntryOnOneLine;
begin
  CheckRemoved( [ 'unit U;', 'interface', 'implementation', 'uses A, B, C;', 'end.' ], 'C', usImplementation,
    [ 'unit U;', 'interface', 'implementation', 'uses A, B;', 'end.' ] );
end;

procedure TTestRemoveUsesEntry.TestEntryOnItsOwnLineTakesTheLine;
begin
  CheckRemoved( [ 'unit U;', 'interface', 'implementation', 'uses', '  A,', '  B,', '  C;', 'end.' ],
    'B', usImplementation,
    [ 'unit U;', 'interface', 'implementation', 'uses', '  A,', '  C;', 'end.' ] );
end;

procedure TTestRemoveUsesEntry.TestLastEntryOnItsOwnLine;
begin
  CheckRemoved( [ 'unit U;', 'interface', 'implementation', 'uses', '  A,', '  B;', 'end.' ],
    'B', usImplementation,
    [ 'unit U;', 'interface', 'implementation', 'uses', '  A;', 'end.' ] );
end;

procedure TTestRemoveUsesEntry.TestOnlyEntryRemovesTheClause;
begin
  CheckRemoved( [ 'unit U;', 'interface', 'implementation', 'uses', '  A;', '', 'procedure P;', 'end.' ],
    'A', usImplementation,
    [ 'unit U;', 'interface', 'implementation', '', 'procedure P;', 'end.' ] );
end;

procedure TTestRemoveUsesEntry.TestEntryWithInPath;
begin
  CheckRemoved( [ 'unit U;', 'interface', 'implementation', 'uses A in ''..\A.pas'', B;', 'end.' ],
    'A', usImplementation,
    [ 'unit U;', 'interface', 'implementation', 'uses B;', 'end.' ] );
end;

procedure TTestRemoveUsesEntry.TestDottedEntryIsNotFoundByLeafName;
begin
  CheckRefused( [ 'unit U;', 'interface', 'implementation', 'uses System.Types, App.Beta;', 'end.' ],
    'Types', usImplementation );
end;

procedure TTestRemoveUsesEntry.TestDottedEntryFoundByFullName;
begin
  CheckRemoved( [ 'unit U;', 'interface', 'implementation', 'uses App.Alpha, App.Beta;', 'end.' ],
    'App.Alpha', usImplementation,
    [ 'unit U;', 'interface', 'implementation', 'uses App.Beta;', 'end.' ] );
end;

procedure TTestRemoveUsesEntry.TestOnlyTheNamedSectionIsEdited;
begin
  CheckRemoved( [ 'unit U;', 'interface', 'uses A, B;', 'implementation', 'uses C, A;', 'end.' ],
    'A', usImplementation,
    [ 'unit U;', 'interface', 'uses A, B;', 'implementation', 'uses C;', 'end.' ] );
end;

procedure TTestRemoveUsesEntry.TestDirectiveInClauseIsRefused;
begin
  CheckRefused( [ 'unit U;', 'interface', 'implementation', 'uses A, {$IFDEF X} B, {$ENDIF} C;', 'end.' ],
    'A', usImplementation );
end;

procedure TTestRemoveUsesEntry.TestMissingEntryIsRefused;
begin
  CheckRefused( [ 'unit U;', 'interface', 'implementation', 'uses A, B;', 'end.' ], 'Z', usImplementation );
end;

procedure TTestRemoveUsesEntry.TestCommentOutsideTheDeletionSurvives;
begin
  CheckRemoved( [ 'unit U;', 'interface', 'implementation', 'uses A, { keep } B;', 'end.' ],
    'A', usImplementation,
    [ 'unit U;', 'interface', 'implementation', 'uses { keep } B;', 'end.' ] );
end;

procedure TTestRemoveUsesEntry.TestCommentInsideTheDeletionIsRefused;
begin
  CheckRefused( [ 'unit U;', 'interface', 'implementation', 'uses A, { about B } B;', 'end.' ],
    'B', usImplementation );
end;

procedure TTestRemoveUsesEntry.TestTrailingLineCommentIsRefused;
begin
  CheckRefused( [ 'unit U;', 'interface', 'implementation', 'uses', '  A, // about A', '  B;', 'end.' ],
    'A', usImplementation );
  CheckRefused( [ 'unit U;', 'interface', 'implementation', 'uses', '  A,', '  B; { about B }', 'end.' ],
    'B', usImplementation );
  CheckRefused( [ 'unit U;', 'interface', 'implementation', 'uses', '  A, { x } // about A', '  B;', 'end.' ],
    'A', usImplementation );
  CheckRemoved( [ 'unit U;', 'interface', 'implementation', 'uses', '  A, // about A', '  B,', '  C;', 'end.' ],
    'B', usImplementation,
    [ 'unit U;', 'interface', 'implementation', 'uses', '  A, // about A', '  C;', 'end.' ] );
end;

{ TTestDecirculariserMustKeep }

/// <summary>Alpha's implementation uses Beta and names nothing of it; Beta's interface uses Alpha.</summary>
/// <param name="ABetaInterface">Lines added to Beta's interface.</param>
/// <param name="ABetaTail">Lines added after Beta's <c>implementation</c>.</param>
/// <param name="AAlphaExtra">Lines added after Alpha's <c>implementation</c> uses clause.</param>
/// <param name="AAlphaForm">Alpha's form text.</param>
/// <param name="AAlphaFormReadable">Whether Alpha's form could be read.</param>
/// <returns>The analysed set; the caller frees it.</returns>
function MustKeepPair( const ABetaInterface, ABetaTail, AAlphaExtra: array of string; const AAlphaForm: string;
  AAlphaFormReadable: Boolean ): TDecirculariser;
var
  Lines             : TArray<string>;
  I                 : Integer;
begin
  Result            := TDecirculariser.Create;
  Lines             := [ 'unit Alpha;', 'interface', 'procedure AlphaThing;', 'implementation', 'uses Beta;' ];
  for I := Low( AAlphaExtra ) to High( AAlphaExtra ) do
    Lines           := Lines + [ AAlphaExtra[ I ] ];
  Result.AddUnit( 'Alpha', Src( Lines + [ 'end.' ] ), AAlphaForm, AAlphaFormReadable );
  Lines             := [ 'unit Beta;', 'interface', 'uses Alpha;', 'procedure BetaThing;' ];
  for I := Low( ABetaInterface ) to High( ABetaInterface ) do
    Lines           := Lines + [ ABetaInterface[ I ] ];
  Lines             := Lines + [ 'implementation' ];
  for I := Low( ABetaTail ) to High( ABetaTail ) do
    Lines           := Lines + [ ABetaTail[ I ] ];
  Result.AddUnit( 'Beta', Src( Lines + [ 'end.' ] ) );
  Result.Analyse;
end;

/// <summary>Asserts Alpha -&gt; Beta is dead but not offered, and the advice says why.</summary>
/// <param name="D">The analysed set; freed here.</param>
/// <param name="AWhy">Text the advice must hold.</param>
procedure CheckDeadButKept( D: TDecirculariser; const AWhy: string );
var
  C                 : TDcBreakCandidate;
begin
  try
    C               := CandidateFor( GroupWith( D.Groups, 'Alpha' ), 'Alpha', 'Beta' );
    Assert.AreEqual<TDcVerdict>( dcvUnusedEdge, C.Verdict, 'no name of Beta is seen in Alpha' );
    Assert.IsFalse( C.CanAutoRemove, 'but it is not for a tool to delete' );
    Assert.IsTrue( Pos( AWhy, C.Advice ) > 0, 'the advice says why: ' + C.Advice );
  finally
    D.Free;
  end;
end;

procedure TTestDecirculariserMustKeep.TestHelperUnitIsNotOffered;
begin
  CheckDeadButKept( MustKeepPair( [ 'type', '  TIntHelper = record helper for Integer', '    function Twice: Integer;',
        '  end;' ], [ 'function TIntHelper.Twice: Integer;', 'begin', '  Result := Self * 2;', 'end;' ], [ ], '', True ),
    'helper' );
end;

procedure TTestDecirculariserMustKeep.TestOldStyleInitialisationBlockIsNotOffered;
begin
  CheckDeadButKept( MustKeepPair( [ ], [ 'procedure BetaThing;', 'begin', 'end;', 'begin', '  BetaThing;' ], [ ], '', True ),
    'begin ... end.' );
end;

procedure TTestDecirculariserMustKeep.TestResourceLinkingUnitIsNotOffered;
begin
  CheckDeadButKept( MustKeepPair( [ ], [ '{$R Beta.res}' ], [ ], '', True ), 'resource' );
end;

procedure TTestDecirculariserMustKeep.TestFormWordMakesTheEdgeUsed;
var
  D                 : TDecirculariser;
  C                 : TDcBreakCandidate;
begin
  D                 := MustKeepPair( [ ], [ ], [ ], 'object Form1: TForm1' + sLineBreak + '  Link = BetaThing' +
    sLineBreak + 'end', True );
  try
    C               := CandidateFor( GroupWith( D.Groups, 'Alpha' ), 'Alpha', 'Beta' );
    Assert.AreEqual<TDcVerdict>( dcvFewSymbols, C.Verdict, 'the form names BetaThing' );
    Assert.AreEqual<Integer>( 1, Length( C.CrossingSymbols ) );
    Assert.AreEqual( 'BetaThing', C.CrossingSymbols[ 0 ] );
    Assert.IsFalse( C.CanAutoRemove );
  finally
    D.Free;
  end;
end;

procedure TTestDecirculariserMustKeep.TestUnreadableFormIsNotOffered;
begin
  CheckDeadButKept( MustKeepPair( [ ], [ ], [ ], '', False ), 'could not be read' );
end;

procedure TTestDecirculariserMustKeep.TestIncludeAfterInterfaceIsNotOffered;
begin
  CheckDeadButKept( MustKeepPair( [ ], [ ], [ '{$I AlphaCode.inc}' ], '', True ), 'includes a file' );
end;

procedure TTestDecirculariserMustKeep.TestIncludesFileAfterInterface;
begin
  Assert.IsTrue( IncludesFileAfterInterface( 'unit A; interface implementation {$I Code.inc} end.' ), '{$I file}' );
  Assert.IsTrue( IncludesFileAfterInterface( 'unit A; interface {$INCLUDE Decls.inc} implementation end.' ),
    '{$INCLUDE file}' );
  Assert.IsFalse( IncludesFileAfterInterface( 'unit A; {$I Settings.inc} interface implementation end.' ),
    'a settings include before interface' );
  Assert.IsFalse( IncludesFileAfterInterface( 'unit A; interface implementation {$I+} {$I-} end.' ),
    'the I/O checking switch' );
end;

{ TTestUsesEditBetween }

/// <summary>Replays an edit on the old text, as the plug-in's writer does.</summary>
/// <param name="AOld">The old text.</param>
/// <param name="AEdit">The edit.</param>
/// <returns>The text the writer would leave.</returns>
function Replay( const AOld: UTF8String; const AEdit: TUsesEdit ): UTF8String;
begin
  Result            := Copy( AOld, 1, AEdit.Offset ) + AEdit.Text + Copy( AOld, AEdit.Offset + AEdit.DeleteCount + 1, MaxInt );
end;

procedure TTestUsesEditBetween.TestRemovalIsTheOnlySpan;
var
  E                 : TUsesEdit;
begin
  E                 := UsesEditBetween( 'uses A, Bee, C;', 'uses A, C;' );
  Assert.AreEqual<Integer>( 8, E.Offset, 'after "uses A, "' );
  Assert.AreEqual<Integer>( 5, E.DeleteCount, '"Bee, " goes' );
  Assert.AreEqual( '', string( E.Text ) );
end;

procedure TTestUsesEditBetween.TestEqualTextsGiveNoEdit;
var
  E                 : TUsesEdit;
begin
  E                 := UsesEditBetween( 'uses A;', 'uses A;' );
  Assert.AreEqual<Integer>( 0, E.DeleteCount );
  Assert.AreEqual( '', string( E.Text ) );
end;

procedure TTestUsesEditBetween.TestSpanDoesNotSplitACharacter;
var
  sOld, sNew        : UTF8String;
  E                 : TUsesEdit;
begin
  sOld              := UTF8Encode( 'a' + #$00E9 + 'z' );
  sNew              := UTF8Encode( 'a' + #$00E8 + 'z' );
  E                 := UsesEditBetween( sOld, sNew );
  Assert.AreEqual<Integer>( 1, E.Offset, 'starts at the character, not at its second byte' );
  Assert.AreEqual<Integer>( 2, E.DeleteCount, 'the whole two-byte character' );
  Assert.AreEqual( string( sNew ), string( Replay( sOld, E ) ) );
end;

procedure TTestUsesEditBetween.TestSpanEndDoesNotSplitACharacter;
var
  sOld, sNew        : UTF8String;
  E                 : TUsesEdit;
begin
  sOld              := UTF8Encode( 'a' + #$00E9 + 'z' ); // C3 A9
  sNew              := UTF8Encode( 'a' + #$0129 + 'z' ); // C4 A9
  E                 := UsesEditBetween( sOld, sNew );
  Assert.AreEqual<Integer>( 1, E.Offset );
  Assert.AreEqual<Integer>( 2, E.DeleteCount, 'the whole character, not just its lead byte' );
  Assert.AreEqual<Integer>( 2, Length( E.Text ), 'and the whole new character' );
end;

procedure TTestUsesEditBetween.TestRepeatedTextReplaysExactly;
begin
  Assert.AreEqual( 'a', string( Replay( 'aa', UsesEditBetween( 'aa', 'a' ) ) ) );
  Assert.AreEqual( 'uses B;', string( Replay( 'uses B, B;', UsesEditBetween( 'uses B, B;', 'uses B;' ) ) ) );
end;

initialization
  TDUnitX.RegisterTestFixture( TTestDecirculariserGraph );
  TDUnitX.RegisterTestFixture( TTestDecirculariserClassification );
  TDUnitX.RegisterTestFixture( TTestDecirculariserCandidates );
  TDUnitX.RegisterTestFixture( TTestDecirculariserReport );
  TDUnitX.RegisterTestFixture( TTestDecirculariserDottedNames );
  TDUnitX.RegisterTestFixture( TTestDecirculariserStartupCode );
  TDUnitX.RegisterTestFixture( TTestRemoveUsesEntry );
  TDUnitX.RegisterTestFixture( TTestDecirculariserMustKeep );
  TDUnitX.RegisterTestFixture( TTestUsesEditBetween );

end.

