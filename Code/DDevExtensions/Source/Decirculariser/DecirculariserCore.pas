{******************************************************************************}
{*                                                                            *}
{* DDevExtensions                                                             *}
{*                                                                            *}
{* (C) 2006-2024 Andreas Hausladen                                            *}
{* (C) 2026 Ian Branch, Claude code                                           *}
{*                                                                            *}
{******************************************************************************}

unit DecirculariserCore;

/// <summary>
/// Pure analysis core for the Decirculariser: finds the entangled groups of units in a
/// project, judges how dangerous each one is, and works out what it would actually take to
/// break them - down to naming the individual identifiers that hold each edge in place.
/// </summary>
/// <remarks>
/// RTL, <c>DelphiLexer</c> and <c>UsesClauseManagerCore</c> only - no ToolsAPI, no VCL and
/// no IDE - so it is unit-testable outside the IDE like the other <c>*Core</c> units.
///
/// Three decisions here are deliberate, and they are the reason this is worth having over a
/// plain cycle report:
///
/// - <b>Entanglement is reported as strongly-connected components, not as cycles.</b> A group
///   of n mutually-dependent units can contain a factorial number of distinct cycles, so
///   enumerating them does not terminate usefully on a real project. The group is the honest
///   unit of "these units are stuck together".
///
/// - <b>Not every cycle is a problem, and the dangerous ones are the SMALL ones.</b> Delphi
///   permits a cycle through <c>implementation</c> sections - that is what the two-part unit
///   is FOR - and such a cycle costs nothing at compile time. What bites is a group held
///   together by exactly ONE implementation edge: the other direction is already an interface
///   use, so the day somebody needs that type in the interface they get <c>E2004 Circular
///   unit reference</c> and a hard stop, with no prior warning. Those are reported as
///   <c>dcgFragile</c> and sorted to the top.
///
/// - <b>An edge is judged by the identifiers that actually cross it</b>, not by its
///   existence. An edge nothing crosses is a dead uses entry and can simply be deleted; an
///   edge carrying two identifiers is an extract-to-leaf-unit job; an edge carrying forty is
///   genuine collaboration and no tool should pretend to automate it. That distinction is the
///   whole value of this unit, and it is why it needs the exports database from
///   <c>UsesClauseManagerCore</c> rather than just a graph.
///
/// This unit writes no file and touches no editor.  It reports what to do and how big the job
/// is; for the one trivial case - a dead entry to a unit with no start-up code
/// ( <c>CanAutoRemove</c> ) - <see cref="RemoveUsesEntry"/> returns the edited text, and the
/// IDE plugin decides whether to apply it.
/// </remarks>

{$I ..\DelphiExtension.inc}

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections,
  UsesClauseManagerCore;

type
  /// <summary>One directed uses-clause reference between two units of the analysed set.</summary>
  TDcEdge = record
    /// <summary>Unit whose uses clause carries the reference.</summary>
    FromUnit: string;
    /// <summary>Unit being referred to.</summary>
    ToUnit: string;
    /// <summary>Section the reference appears in.</summary>
    Section: TUsesSection;
    /// <summary>Source line of the reference, 1-based as the editor shows it.</summary>
    LineNumber: Integer;
  end;

  /// <summary>How dangerous an entangled group is.</summary>
  TDcGroupKind = (
    /// <summary>Held together by several implementation edges. Legal, idiomatic Delphi, and
    /// free at compile time. Worth breaking for comprehensibility, not for correctness.</summary>
    dcgBenign,
    /// <summary>Held together by exactly ONE implementation edge, so the opposite direction is
    /// already an interface use. Promoting that one uses clause to the interface section yields
    /// E2004 and a hard build break, with nothing to warn you beforehand.</summary>
    dcgFragile,
    /// <summary>Every edge in the group is an interface edge, which cannot compile. Only
    /// reachable when the analysed set is partial or the sources are inconsistent.</summary>
    dcgUncompilable
    );

  /// <summary>What breaking one edge would cost.</summary>
  TDcVerdict = (
    /// <summary>No identifier of the target is referenced. The uses entry is dead - delete it.</summary>
    dcvUnusedEdge,
    /// <summary>Nothing UNIQUE to the target is referenced, but identifiers that several
    /// units declare are. The edge may be dead or may not - this cannot tell, and says so
    /// rather than advising a deletion it cannot justify. The compiler settles it.</summary>
    dcvAmbiguous,
    /// <summary>A handful of identifiers cross it. Movable to a shared leaf unit.</summary>
    dcvFewSymbols,
    /// <summary>Genuine collaboration. Needs an interface, an event or a registry - a design
    /// decision, not a refactoring a tool should make.</summary>
    dcvManySymbols
    );

  /// <summary>One edge of an entangled group, with what holds it in place.</summary>
  TDcBreakCandidate = record
    /// <summary>The edge that would be removed.</summary>
    Edge: TDcEdge;
    /// <summary>Identifiers exported by <c>Edge.ToUnit</c> that <c>Edge.FromUnit</c> references.</summary>
    CrossingSymbols: TArray<string>;
    /// <summary>Identifiers excluded because more than one unit in the analysed set
    /// exports them, so they are no evidence for THIS edge: two units that each declare a
    /// routine, type or constant of the same name.</summary>
    AmbiguousSymbolCount: Integer;
    /// <summary>How big the job is.</summary>
    Verdict: TDcVerdict;
    /// <summary>True when <c>Edge.ToUnit</c> runs code of its own at start-up or shut-down: an
    /// <c>initialization</c> or <c>finalization</c> section, or a class constructor or
    /// destructor.  Nothing crossing the edge then does not make the entry safe to delete -
    /// it can be what links that code in, or what decides the order it runs in, and the
    /// compiler cannot tell you either has changed.</summary>
    TargetHasStartupCode: Boolean;
    /// <summary>True for the one case a tool may fix by itself: a dead entry
    /// ( <c>dcvUnusedEdge</c> ) to a unit with no start-up code that need not be kept for another
    /// reason ( <c>UnitMustBeKept</c> ), from a unit whose uses can be judged ( no unreadable form,
    /// no file included after <c>interface</c> ), which
    /// <see cref="RemoveUsesEntry"/> can delete without changing what the program does.</summary>
    CanAutoRemove: Boolean;
    /// <summary>One line saying what to do about it.</summary>
    Advice: string;
  end;

  /// <summary>One group of mutually entangled units.</summary>
  TDcGroup = record
    /// <summary>Members of the group, alphabetically.</summary>
    Units: TArray<string>;
    /// <summary>How dangerous it is.</summary>
    Kind: TDcGroupKind;
    /// <summary>Interface-section edges wholly inside the group.</summary>
    InterfaceEdgeCount: Integer;
    /// <summary>Implementation-section edges wholly inside the group.</summary>
    ImplementationEdgeCount: Integer;
    /// <summary>The implementation edges, cheapest to break first. Interface edges are never
    /// offered: a group that compiles is always held together by implementation edges, and
    /// those are the only ones that can actually be moved.</summary>
    Candidates: TArray<TDcBreakCandidate>;
  end;

  /// <summary>
  /// Builds the unit graph for a set of sources, finds the entangled groups and ranks the
  /// break candidates within each.
  /// </summary>
  TDecirculariser = class
  private
    /// <summary>Source text of each added unit, keyed by lower-case unit name.</summary>
    FSources: TDictionary<string, UTF8String>;
    /// <summary>Added unit names in their original casing, keyed by lower-case name.</summary>
    FNames: TDictionary<string, string>;
    /// <summary>Every edge whose two ends are both in the analysed set.</summary>
    FEdges: TList<TDcEdge>;
    /// <summary>Identifiers each unit references anywhere in its own source.</summary>
    FUsedIdents: TObjectDictionary<string, TStringList>;
    /// <summary>What each unit exports, shared with the usage analysis.</summary>
    FExports: TUnitExportsDatabase;
    /// <summary>Result of the last <see cref="Analyse"/>.</summary>
    FGroups: TArray<TDcGroup>;
    /// <summary>Threshold at and below which an edge is judged extractable.</summary>
    FFewSymbolsLimit: Integer;
    /// <summary>Lower-case names of the added units that have start-up code
    /// ( <see cref="HasStartupCode"/> ), filled by <see cref="BuildGraph"/>.</summary>
    FStartupUnits: TDictionary<string, Boolean>;
    /// <summary>Lower-case names of the added units that must be kept whatever use is made of their
    /// names ( <c>UnitMustBeKept</c>: a helper, an operator, an include file, a linked resource, an
    /// old-style <c>begin ... end.</c> block ), filled by <see cref="BuildGraph"/>.</summary>
    FMustKeepUnits: TDictionary<string, Boolean>;
    /// <summary>Text of each added unit's form, keyed by lower-case unit name; a unit without a
    /// form has no entry.  Its words count as references, as the designer's links do.</summary>
    FFormTexts: TDictionary<string, string>;
    /// <summary>Lower-case names of the added units whose uses cannot be judged from what was read:
    /// a form that could not be read, or a file included after <c>interface</c>.  The second is
    /// found by <see cref="BuildGraph"/>.</summary>
    FCannotJudge: TDictionary<string, Boolean>;
    /// <summary>Lower-case names of the units whose form was unreadable, as <see cref="AddUnit"/>
    /// was told; kept apart from <see cref="FCannotJudge"/>, which BuildGraph rebuilds.</summary>
    FUnreadableForms: TDictionary<string, Boolean>;
    /// <summary>Parses every added unit into edges, exports and referenced identifiers.</summary>
    procedure BuildGraph;
    /// <summary>Iterative Tarjan. Returns only components of more than one unit.</summary>
    /// <returns>Each group as its members, alphabetically.</returns>
    function FindGroups: TArray<TArray<string>>;
    /// <summary>Identifiers of <paramref name="AToUnit"/> that <paramref name="AFromUnit"/> uses.</summary>
    /// <param name="AFromUnit">Unit whose uses clause carries the edge.</param>
    /// <param name="AToUnit">Unit the edge refers to.</param>
    /// <param name="AAmbiguous">Receives how many referenced identifiers were excluded because several units declare them.</param>
    /// <returns>The identifiers unique to the target that the source references, alphabetically.</returns>
    function CrossingSymbols( const AFromUnit, AToUnit: string;
      out AAmbiguous: Integer ): TArray<string>;
    /// <summary>Fills in the candidates, counts and kind for one group.</summary>
    /// <param name="AMembers">Members of the group.</param>
    /// <returns>The described group.</returns>
    function DescribeGroup( const AMembers: TArray<string> ): TDcGroup;
  public
    /// <summary>Creates an empty analyser.</summary>
    constructor Create;
    /// <summary>Releases all owned collections.</summary>
    destructor Destroy; override;
    /// <summary>Adds one unit's source to the set to be analysed.</summary>
    /// <param name="AUnitName">Unit name without path or extension.</param>
    /// <param name="ASource">UTF-8 source text.</param>
    /// <param name="AFormText">The unit's form as text, empty when it has none.  Every word of it
    /// counts as a reference: the designer adds a data module to a form's uses clause for a link
    /// made in the Object Inspector ( <c>DataSource = DM.dsOrders</c> ) that the code never names.</param>
    /// <param name="AFormReadable">False when the unit has a form that could not be read: what the
    /// form links to is then unknown, so no entry of the unit is offered for removal.</param>
    /// <remarks>Only references BETWEEN added units become edges; anything else - the RTL, the
    /// VCL, units outside the project - is ignored, which is what keeps the result about the
    /// code you can actually change.</remarks>
    procedure AddUnit( const AUnitName: string; const ASource: UTF8String; const AFormText: string = '';
      AFormReadable: Boolean = True );
    /// <summary>Adds every .pas file in a directory. Returns how many were added.</summary>
    /// <param name="ADirectory">Directory to read; not searched recursively.</param>
    /// <returns>How many units were added; an unreadable file is skipped.</returns>
    function AddDirectory( const ADirectory: string ): Integer;
    /// <summary>Runs the analysis. Safe to call again after adding more units.</summary>
    procedure Analyse;
    /// <summary>Renders the analysis as a plain-text report.</summary>
    /// <returns>The report text, one group after another.</returns>
    function Report: string;
    /// <summary>Entangled groups, most dangerous first, then largest.</summary>
    property Groups: TArray<TDcGroup> read FGroups;
    /// <summary>Number of units added.</summary>
    /// <returns>The number of distinct units added.</returns>
    function UnitCount: Integer;
    /// <summary>At and below this many crossing identifiers an edge is judged extractable
    /// rather than genuine collaboration. Defaults to 3.</summary>
    property FewSymbolsLimit: Integer read FFewSymbolsLimit write FFewSymbolsLimit;
  end;

/// <summary>Human-readable name of a group kind.</summary>
/// <param name="AKind">The kind to name.</param>
/// <returns>The name used in the report and the window.</returns>
function DcGroupKindToStr( AKind: TDcGroupKind ): string;
/// <summary>Human-readable name of a verdict.</summary>
/// <param name="AVerdict">The verdict to name.</param>
/// <returns>The name used in the report and the window.</returns>
function DcVerdictToStr( AVerdict: TDcVerdict ): string;

/// <summary>
/// True when the source runs code of its own at start-up or shut-down: an
/// <c>initialization</c> or <c>finalization</c> section, or a class constructor or destructor.
/// </summary>
/// <param name="ASource">UTF-8 source text of one unit, without a BOM.</param>
/// <returns>True when any of them is present; words inside comments and strings do not count.</returns>
/// <remarks>An old-style unit body ( <c>begin ... end.</c> in place of an <c>initialization</c>
/// section ) is not detected.</remarks>
function HasStartupCode( const ASource: UTF8String ): Boolean;

/// <summary>
/// Deletes one entry from one uses clause and changes nothing else: the entry's name, any
/// <c>in '...'</c> part and its separating comma go, and so does the line it stood on when that
/// line is left empty.  The only entry of a clause takes the whole <c>uses ... ;</c> with it.
/// </summary>
/// <param name="ASource">UTF-8 source text of the unit, without a BOM.</param>
/// <param name="AUnitName">The entry to remove, matched on its full name only ( case aside ), as
/// <c>TDecirculariser</c> resolves edges: <c>Types</c> never finds <c>System.Types</c>.</param>
/// <param name="ASection">The uses clause to edit: the interface one or the implementation one.</param>
/// <param name="ANewSource">The edited source; equal to <paramref name="ASource"/> on refusal.</param>
/// <param name="AReason">Why nothing was changed; empty on success.</param>
/// <returns>True when the entry was removed.  False - with the source unchanged - when the section
/// has no uses clause, the entry is not in it or matches more than once, the clause holds a
/// compiler directive ( which entries a directive governs is not decidable here ), a comment lies
/// inside the text to delete, or the clause cannot be read.</returns>
function RemoveUsesEntry( const ASource: UTF8String; const AUnitName: string; ASection: TUsesSection;
  out ANewSource: UTF8String; out AReason: string ): Boolean;

/// <summary>
/// The one edit that turns one text into another: the bytes the two do not share at their start
/// and end.  Replayed through an <c>IOTAEditWriter</c>, it changes only that span, so breakpoints,
/// bookmarks and folding elsewhere in the unit are kept, as they are not by rewriting the buffer.
/// </summary>
/// <param name="AOld">The text as it is.</param>
/// <param name="ANew">The text as it should be.</param>
/// <returns>The span of <paramref name="AOld"/> to replace ( 0-based byte offset, byte count ) and
/// the bytes of <paramref name="ANew"/> to put there; a zero-length edit with no text when the two
/// are equal.</returns>
function UsesEditBetween( const AOld, ANew: UTF8String ): TUsesEdit;

/// <summary>
/// The strongly-connected components of a directed graph that hold more than one node, found by
/// an iterative Tarjan ( a recursive one overflows the stack on an estate-sized graph ).
/// </summary>
/// <param name="ANodes">Every node of the graph.  The walk starts from them in this order, so a
/// sorted array gives a repeatable result.</param>
/// <param name="AAdjacency">Each node's successors; a node with none may be missing.  A successor
/// that is not in <paramref name="ANodes"/> is walked like any other node.</param>
/// <returns>Each component of two or more nodes once, its members sorted case-insensitively.  A
/// single node, even one with an edge to itself, is not a component here.</returns>
function FindStronglyConnectedGroups( const ANodes: TArray<string>;
  AAdjacency: TObjectDictionary<string, TStringList> ): TArray<TArray<string>>;

/// <summary>
/// Decodes the bytes of a source file to UTF-8 text without a BOM: a UTF-8 BOM is dropped, valid
/// UTF-8 is taken as it is, and anything else is read in the ANSI code page.
/// </summary>
/// <param name="ABytes">The file's bytes.</param>
/// <returns>The text as UTF-8, without a BOM; empty for an empty file.</returns>
/// <remarks>A UTF-16 file ( FF FE / FE FF BOM ) is decoded as UTF-16.</remarks>
function DecodeSourceBytes( const ABytes: TBytes ): UTF8String;

implementation

uses
  Winapi.Windows, System.Generics.Defaults, System.Math, System.IOUtils, DelphiLexer, UnusedUnitCore;

const
  /// <summary>Default for <see cref="TDecirculariser.FewSymbolsLimit"/>.</summary>
  DEFAULT_FEW_SYMBOLS = 3;

function DcGroupKindToStr( AKind: TDcGroupKind ): string;
begin
  case AKind of
    dcgFragile:
      Result        := 'FRAGILE';
    dcgUncompilable:
      Result        := 'UNCOMPILABLE';
  else
    Result          := 'benign';
  end;
end;

function DcVerdictToStr( AVerdict: TDcVerdict ): string;
begin
  case AVerdict of
    dcvUnusedEdge:
      Result        := 'dead uses entry';
    dcvAmbiguous:
      Result        := 'cannot tell';
    dcvFewSymbols:
      Result        := 'extractable';
  else
    Result          := 'collaboration';
  end;
end;

function HasStartupCode( const ASource: UTF8String ): Boolean;
var
  Lexer             : TDelphiLexer;
  Token             : TToken;
  bAfterClass       : Boolean;
  PrevKind          : TTokenKind;
begin
  Result            := False;
  bAfterClass       := False;
  PrevKind          := tkComment;
  Lexer             := TDelphiLexer.Create( '', ASource );
  try
    while Lexer.NextToken( Token ) do
    begin
      if Token.Kind in [ tkComment, tkDirective ] then
        Continue;

      case Token.Kind of
        tkI_initialization, tkI_finalization:
          Exit( True );
        tkI_constructor, tkI_destructor:
          if bAfterClass then
            Exit( True );
      end;
      { "class" straight after "=" or "packed" opens a type ( "TA = class" ), and its first
        member may well be an ordinary constructor; only elsewhere is it the modifier of a
        class constructor or destructor. }
      bAfterClass   := ( Token.Kind = tkI_class ) and not ( PrevKind in [ tkEqual, tkI_packed ] );
      PrevKind      := Token.Kind;
    end;
  finally
    Lexer.Free;
  end;
end;

type
  /// <summary>One entry of a uses clause as <see cref="RemoveUsesEntry"/> reads it, as half-open
  /// 1-based byte ranges into the source.</summary>
  TUsesEntrySpan = record
    /// <summary>Name as written, dotted parts joined.</summary>
    Name: string;
    /// <summary>First byte of the name.</summary>
    StartIdx: Integer;
    /// <summary>Byte after the name or after its <c>in '...'</c> string.</summary>
    EndIdx: Integer;
    /// <summary>First byte of the comma or semicolon that follows.</summary>
    SepIdx: Integer;
    /// <summary>Byte after that comma or semicolon.</summary>
    SepEndIdx: Integer;
  end;

function RemoveUsesEntry( const ASource: UTF8String; const AUnitName: string; ASection: TUsesSection;
  out ANewSource: UTF8String; out AReason: string ): Boolean;
var
  Lexer             : TDelphiLexer;
  Token             : TToken;
  Entries           : TList<TUsesEntrySpan>;
  Comments          : TList<Integer>;
  CommentEnds       : TList<Integer>;
  Entry             : TUsesEntrySpan;
  iUsesIdx, iMatch, iDelFrom, iDelTo, I: Integer;
  SectionKind       : TTokenKind;

  { The next token that is not a comment; records each comment's start so that a deletion can
    refuse to swallow one.  Nil at the end of the source. }
  function NextCode: TToken;
  begin
    while Lexer.NextToken( Result ) do
    begin
      if Result.Kind <> tkComment then
        Exit;
      Comments.Add( Result.Index );
      CommentEnds.Add( Result.Index + Result.TokenLength );
    end;
    Result          := nil;
  end;

  function Refuse( const AWhy: string ): Boolean;
  begin
    AReason         := AWhy;
    ANewSource      := ASource;
    Result          := False;
  end;

  function IsBlank( AFrom, ATo: Integer ): Boolean;
  var
    J               : Integer;
  begin
    for J := AFrom to ATo - 1 do
      if not ( ASource[ J ] in [ ' ', #9 ] ) then
        Exit( False );
    Result          := True;
  end;

  function CommentIn( AFrom, ATo: Integer ): Boolean;
  var
    iIdx            : Integer;
  begin
    for iIdx in Comments do
      if ( iIdx >= AFrom ) and ( iIdx < ATo ) then
        Exit( True );
    Result          := False;
  end;

  { True when a comment closes the line straight after the deleted text ( a ";" between them
    allowed ): "A, // about A" or "B; (* about B *)".  It describes the entry, and left behind it would
    describe the next one. }
  function TrailingCommentAfter( AFrom: Integer ): Boolean;
  var
    J, iIdx         : Integer;
  begin
    J               := AFrom;
    while ( J <= Length( ASource ) ) and ( ASource[ J ] in [ ' ', #9 ] ) do
      Inc( J );
    if ( J <= Length( ASource ) ) and ( ASource[ J ] = ';' ) then
    begin
      Inc( J );
      while ( J <= Length( ASource ) ) and ( ASource[ J ] in [ ' ', #9 ] ) do
        Inc( J );
    end;
    { Comments in a row ( "A, (* x *) // about A" ): the line must end after the last of them. }
    iIdx            := Comments.IndexOf( J );
    if iIdx < 0 then
      Exit( False );
    repeat
      J             := CommentEnds[ iIdx ];
      while ( J <= Length( ASource ) ) and ( ASource[ J ] in [ ' ', #9 ] ) do
        Inc( J );
      iIdx          := Comments.IndexOf( J );
    until iIdx < 0;
    Result          := ( J > Length( ASource ) ) or ( ASource[ J ] in [ #10, #13 ] );
  end;

  { When the deletion leaves its line holding nothing but spaces, the whole line goes, break included. }
  procedure TakeWholeLine;
  var
    iLineStart, iLineEnd: Integer;
  begin
    iLineStart      := iDelFrom;
    while ( iLineStart > 1 ) and not ( ASource[ iLineStart - 1 ] in [ #10, #13 ] ) do
      Dec( iLineStart );
    iLineEnd        := iDelTo;
    while ( iLineEnd <= Length( ASource ) ) and not ( ASource[ iLineEnd ] in [ #10, #13 ] ) do
      Inc( iLineEnd );
    if not ( IsBlank( iLineStart, iDelFrom ) and IsBlank( iDelTo, iLineEnd ) ) then
      Exit;

    iDelFrom        := iLineStart;
    iDelTo          := iLineEnd;
    if ( iDelTo <= Length( ASource ) ) and ( ASource[ iDelTo ] = #13 ) then
      Inc( iDelTo );
    if ( iDelTo <= Length( ASource ) ) and ( ASource[ iDelTo ] = #10 ) then
      Inc( iDelTo );
  end;

begin
  AReason           := '';
  ANewSource        := ASource;
  if ASection = usInterface then
    SectionKind     := tkI_interface
  else
    SectionKind     := tkI_implementation;

  Lexer             := TDelphiLexer.Create( '', ASource );
  Entries           := TList<TUsesEntrySpan>.Create;
  Comments          := TList<Integer>.Create;
  CommentEnds       := TList<Integer>.Create;
  try
    { The section keyword: the first "interface" is the section, any later one a type. }
    repeat
      Token         := NextCode;
    until ( Token = nil ) or ( Token.Kind = SectionKind );
    if Token = nil then
      Exit( Refuse( 'the unit has no such section' ) );

    repeat
      Token         := NextCode;
    until ( Token = nil ) or ( Token.Kind <> tkDirective );
    if ( Token = nil ) or ( Token.Kind <> tkI_uses ) then
      Exit( Refuse( 'the section has no uses clause' ) );
    iUsesIdx        := Token.Index;

    repeat
      Token         := NextCode;
      if ( Token <> nil ) and ( Token.Kind = tkDirective ) then
        Exit( Refuse( 'the uses clause holds a compiler directive, so which entries it governs ' +
            'cannot be decided here - remove the entry by hand' ) );
      if ( Token = nil ) or not Token.IsIdent then
        Exit( Refuse( 'the uses clause could not be read' ) );

      Entry         := Default( TUsesEntrySpan );
      Entry.Name    := Token.Value;
      Entry.StartIdx := Token.Index;
      Entry.EndIdx  := Token.Index + Token.TokenLength;
      Token         := NextCode;
      while ( Token <> nil ) and ( Token.Kind = tkQualifier ) do
      begin
        Token       := NextCode;
        if ( Token = nil ) or not Token.IsIdent then
          Exit( Refuse( 'the uses clause could not be read' ) );
        Entry.Name  := Entry.Name + '.' + Token.Value;
        Entry.EndIdx := Token.Index + Token.TokenLength;
        Token       := NextCode;
      end;

      if ( Token <> nil ) and ( Token.Kind = tkI_in ) then
      begin
        Token       := NextCode;
        if ( Token = nil ) or ( Token.Kind <> tkString ) then
          Exit( Refuse( 'the uses clause could not be read' ) );
        Entry.EndIdx := Token.Index + Token.TokenLength;
        Token       := NextCode;
      end;

      if ( Token <> nil ) and ( Token.Kind = tkDirective ) then
        Exit( Refuse( 'the uses clause holds a compiler directive, so which entries it governs ' +
            'cannot be decided here - remove the entry by hand' ) );
      if ( Token = nil ) or not ( Token.Kind in [ tkComma, tkSemicolon ] ) then
        Exit( Refuse( 'the uses clause could not be read' ) );
      Entry.SepIdx  := Token.Index;
      Entry.SepEndIdx := Token.Index + Token.TokenLength;
      Entries.Add( Entry );
    until Token.Kind = tkSemicolon;
    NextCode; { records a comment after the semicolon, for TrailingCommentAfter }

    iMatch          := -1;
    for I := 0 to Entries.Count - 1 do
      if SameText( Entries[ I ].Name, AUnitName ) then
      begin
        if iMatch >= 0 then
          Exit( Refuse( Format( '%s matches more than one entry of the uses clause', [ AUnitName ] ) ) );
        iMatch      := I;
      end;
    if iMatch < 0 then
      Exit( Refuse( Format( '%s is not in the uses clause', [ AUnitName ] ) ) );

    Entry           := Entries[ iMatch ];
    if Entries.Count = 1 then
    begin
      { The only entry: the clause goes with it. }
      iDelFrom      := iUsesIdx;
      iDelTo        := Entry.SepEndIdx;
    end
    else if iMatch < Entries.Count - 1 then
    begin
      { Not the last: the entry, its comma and the spaces after them. }
      iDelFrom      := Entry.StartIdx;
      iDelTo        := Entry.SepEndIdx;
      while ( iDelTo <= Length( ASource ) ) and ( ASource[ iDelTo ] in [ ' ', #9 ] ) do
        Inc( iDelTo );
    end
    else
    begin
      { The last: from the comma before it, so the semicolon stays where it is. }
      iDelFrom      := Entries[ iMatch - 1 ].SepIdx;
      iDelTo        := Entry.EndIdx;
    end;

    if CommentIn( iDelFrom, iDelTo ) then
      Exit( Refuse( 'a comment lies inside the text that would be deleted - remove the entry by hand' ) );
    if TrailingCommentAfter( iDelTo ) then
      Exit( Refuse( 'a comment follows the entry on its line, and would be left describing the next one ' +
          '- remove the entry by hand' ) );

    TakeWholeLine;
    ANewSource      := Copy( ASource, 1, iDelFrom - 1 ) + Copy( ASource, iDelTo, MaxInt );
    Result          := True;
  finally
    CommentEnds.Free;
    Comments.Free;
    Entries.Free;
    Lexer.Free;
  end;
end;

function UsesEditBetween( const AOld, ANew: UTF8String ): TUsesEdit;
var
  iPrefix, iSuffix, iMax: Integer;
begin
  iMax              := Min( Length( AOld ), Length( ANew ) );
  iPrefix           := 0;
  while ( iPrefix < iMax ) and ( AOld[ iPrefix + 1 ] = ANew[ iPrefix + 1 ] ) do
    Inc( iPrefix );
  { The shared end may not reach back into the shared start: "aa" to "a" is one byte at offset 1. }
  iSuffix           := 0;
  while ( iSuffix < iMax - iPrefix ) and
    ( AOld[ Length( AOld ) - iSuffix ] = ANew[ Length( ANew ) - iSuffix ] ) do
    Inc( iSuffix );
  { Neither end may fall inside a character: two characters can share a lead byte ( é and è ), and
    a span starting or ending on a continuation byte ( 10xxxxxx ) would split one. }
  while ( iPrefix > 0 ) and ( iPrefix < Length( AOld ) ) and ( Ord( AOld[ iPrefix + 1 ] ) and $C0 = $80 ) do
    Dec( iPrefix );
  while ( iSuffix > 0 ) and ( Ord( AOld[ Length( AOld ) - iSuffix + 1 ] ) and $C0 = $80 ) do
    Dec( iSuffix );

  Result.Offset     := iPrefix;
  Result.DeleteCount := Length( AOld ) - iPrefix - iSuffix;
  Result.Text       := Copy( ANew, iPrefix + 1, Length( ANew ) - iPrefix - iSuffix );
end;

{ TDecirculariser }

constructor TDecirculariser.Create;
begin
  inherited Create;
  FSources          := TDictionary<string, UTF8String>.Create;
  FNames            := TDictionary<string, string>.Create;
  FEdges            := TList<TDcEdge>.Create;
  FUsedIdents       := TObjectDictionary<string, TStringList>.Create( [ doOwnsValues ] );
  FExports          := TUnitExportsDatabase.Create;
  FFewSymbolsLimit  := DEFAULT_FEW_SYMBOLS;
  FStartupUnits     := TDictionary<string, Boolean>.Create;
  FMustKeepUnits    := TDictionary<string, Boolean>.Create;
  FFormTexts        := TDictionary<string, string>.Create;
  FCannotJudge      := TDictionary<string, Boolean>.Create;
  FUnreadableForms  := TDictionary<string, Boolean>.Create;
end;

destructor TDecirculariser.Destroy;
begin
  FUnreadableForms.Free;
  FCannotJudge.Free;
  FFormTexts.Free;
  FMustKeepUnits.Free;
  FStartupUnits.Free;
  FExports.Free;
  FUsedIdents.Free;
  FEdges.Free;
  FNames.Free;
  FSources.Free;
  inherited Destroy;
end;

procedure TDecirculariser.AddUnit( const AUnitName: string; const ASource: UTF8String; const AFormText: string;
  AFormReadable: Boolean );
var
  sKey              : string;
begin
  sKey              := LowerCase( Trim( AUnitName ) );
  if sKey = '' then
    Exit;

  FSources.AddOrSetValue( sKey, ASource );
  FNames.AddOrSetValue( sKey, Trim( AUnitName ) );
  { Adding a unit again replaces all of it, its form included. }
  if AFormText <> '' then
    FFormTexts.AddOrSetValue( sKey, AFormText )
  else
    FFormTexts.Remove( sKey );
  if AFormReadable then
    FUnreadableForms.Remove( sKey )
  else
    FUnreadableForms.AddOrSetValue( sKey, True );
end;

function TDecirculariser.AddDirectory( const ADirectory: string ): Integer;
var
  SR                : TSearchRec;
  sPath             : string;
  Source            : UTF8String;
begin
  Result            := 0;
  sPath             := IncludeTrailingPathDelimiter( ADirectory );
  if ( not DirectoryExists( sPath ) ) then
    Exit;

  if ( FindFirst( sPath + '*.pas', faAnyFile, SR ) <> 0 ) then
    Exit;
  try
    repeat
      try
        { Decoded as the IDE reads it: a UTF-8 file without a BOM is UTF-8, not ANSI. }
        Source      := DecodeSourceBytes( TFile.ReadAllBytes( sPath + SR.Name ) );
      except
        { A locked or vanished file is skipped rather than aborting the scan - one unreadable
          unit should not cost the whole analysis. }
        on EInOutError do
          Continue;
        on EFOpenError do
          Continue;
      end;
      AddUnit( ChangeFileExt( SR.Name, '' ), Source );
      Inc( Result );
    until ( FindNext( SR ) <> 0 );
  finally
    System.SysUtils.FindClose( SR );
  end;
end;

function TDecirculariser.UnitCount: Integer;
begin
  Result            := FSources.Count;
end;

procedure TDecirculariser.BuildGraph;
var
  Analyzer          : TIdentifierUsageAnalyzer;
  Pair              : TPair<string, UTF8String>;
  Used              : UsesClauseManagerCore.TUsedUnitInfo;
  Edge              : TDcEdge;
  Idents            : TStringList;
  I                 : Integer;

  procedure AddEdge( const AFrom: string; const AUsed: UsesClauseManagerCore.TUsedUnitInfo );
  var
    sTo             : string;
  begin
    { A reference resolves on its exact name only.  The compiler never strips a prefix from a dotted
      name, so "System.Types" is the RTL's unit even when the project has a Types.pas: resolving it on
      its leaf judged a genuinely used RTL entry against the wrong unit, and offered it for removal. }
    sTo             := LowerCase( AUsed.UnitName );

    { Only edges INSIDE the analysed set are of interest - the RTL and the VCL are not
      things the caller can restructure. }
    if not FSources.ContainsKey( sTo ) or SameText( sTo, AFrom ) then
      Exit;

    Edge.FromUnit   := FNames[ AFrom ];
    Edge.ToUnit     := FNames[ sTo ];
    Edge.Section    := AUsed.Section;
    { The lexer counts lines from 0; the editor, and every reader of a report, from 1. }
    Edge.LineNumber := AUsed.LineNumber + 1;
    FEdges.Add( Edge );
  end;

begin
  FEdges.Clear;
  FUsedIdents.Clear;
  FExports.Clear;
  FStartupUnits.Clear;
  FMustKeepUnits.Clear;
  FCannotJudge.Clear;

  { Pass one: every unit's exports, so that symbol attribution can resolve either way round;
    whether it runs start-up code or must be kept for another reason, which decides whether a dead
    entry to it may be deleted; and whether its own uses can be judged at all. }
  for Pair in FSources do
  begin
    FExports.ScanSource( FNames[ Pair.Key ], FNames[ Pair.Key ] + '.pas', Pair.Value );
    FStartupUnits.AddOrSetValue( Pair.Key, HasStartupCode( Pair.Value ) );
    var sText       := UTF8ToString( Pair.Value );
    FMustKeepUnits.AddOrSetValue( Pair.Key, UnitMustBeKept( sText ) );
    if FUnreadableForms.ContainsKey( Pair.Key ) or IncludesFileAfterInterface( sText ) then
      FCannotJudge.AddOrSetValue( Pair.Key, True );
  end;

  { Pass two: the uses clauses and the identifiers each unit actually mentions. }
  Analyzer          := TIdentifierUsageAnalyzer.Create;
  try
    for Pair in FSources do
    begin
      Analyzer.Clear;
      Analyzer.Analyze( Pair.Value );

      for Used in Analyzer.InterfaceUsedUnits do
        AddEdge( Pair.Key, Used );
      for Used in Analyzer.ImplementationUsedUnits do
        AddEdge( Pair.Key, Used );

      Idents        := TStringList.Create;
      Idents.CaseSensitive := False;
      Idents.Duplicates := dupIgnore;
      Idents.Sorted := True;
      for I := 0 to Analyzer.InterfaceIdentifiers.Count - 1 do
        Idents.Add( Analyzer.InterfaceIdentifiers[ I ] );
      for I := 0 to Analyzer.ImplementationIdentifiers.Count - 1 do
        Idents.Add( Analyzer.ImplementationIdentifiers[ I ] );
      { Every word of the form counts, as in the Unused Unit Detector: a streamed class name and
        an identifier property value ( DataSource = DM.dsOrders ) alike. }
      var sForm: string;
      if FFormTexts.TryGetValue( Pair.Key, sForm ) then
        CollectFormWords( sForm, Idents );
      FUsedIdents.AddOrSetValue( Pair.Key, Idents );
    end;
  finally
    Analyzer.Free;
  end;
end;

function FindStronglyConnectedGroups( const ANodes: TArray<string>;
  AAdjacency: TObjectDictionary<string, TStringList> ): TArray<TArray<string>>;
type
  /// <summary>One node of the explicit walk: the node and the next successor to visit.</summary>
  TFrame = record
    /// <summary>The node this frame walks.</summary>
    Node: string;
    /// <summary>Index of the next successor to visit.</summary>
    Next: Integer;
  end;
var
  Index, LowLink    : TDictionary<string, Integer>;
  OnStack           : TDictionary<string, Boolean>;
  Stack             : TStack<string>;
  Frames            : TList<TFrame>;
  Groups            : TList<TArray<string>>;
  iCounter          : Integer;

  procedure Visit( const ANode: string );
  var
    Frame           : TFrame;
  begin
    Index.AddOrSetValue( ANode, iCounter );
    LowLink.AddOrSetValue( ANode, iCounter );
    Inc( iCounter );
    Stack.Push( ANode );
    OnStack.AddOrSetValue( ANode, True );
    Frame.Node      := ANode;
    Frame.Next      := 0;
    Frames.Add( Frame );
  end;

  procedure StrongConnect( const ARoot: string );
  var
    Frame           : TFrame;
    sChild, sPopped : string;
    Neighbours      : TStringList;
    Comp            : TStringList;
  begin
    Visit( ARoot );
    while ( Frames.Count > 0 ) do
    begin
      Frame         := Frames[ Frames.Count - 1 ];
      if ( not AAdjacency.TryGetValue( Frame.Node, Neighbours ) ) then
        Neighbours  := nil;

      if ( Neighbours <> nil ) and ( Frame.Next < Neighbours.Count ) then
      begin
        sChild      := Neighbours[ Frame.Next ];
        Inc( Frame.Next );
        Frames[ Frames.Count - 1 ] := Frame;

        if ( not Index.ContainsKey( sChild ) ) then
          Visit( sChild )
        else if OnStack.ContainsKey( sChild ) and OnStack[ sChild ] then
          LowLink[ Frame.Node ] := Min( LowLink[ Frame.Node ], Index[ sChild ] );
        Continue;
      end;

      { Every successor done - close this node off. }
      Frames.Delete( Frames.Count - 1 );
      if ( Frames.Count > 0 ) then
      begin
        sChild      := Frames[ Frames.Count - 1 ].Node;
        LowLink[ sChild ] := Min( LowLink[ sChild ], LowLink[ Frame.Node ] );
      end;

      if ( LowLink[ Frame.Node ] = Index[ Frame.Node ] ) then
      begin
        Comp        := TStringList.Create;
        try
          repeat
            sPopped := Stack.Pop;
            OnStack[ sPopped ] := False;
            Comp.Add( sPopped );
          until ( sPopped = Frame.Node );

          { A single node is not an entanglement - only groups of two or more. }
          if ( Comp.Count > 1 ) then
          begin
            Comp.Sort;
            Groups.Add( Comp.ToStringArray );
          end;
        finally
          Comp.Free;
        end;
      end;
    end;
  end;

begin
  Index             := TDictionary<string, Integer>.Create;
  LowLink           := TDictionary<string, Integer>.Create;
  OnStack           := TDictionary<string, Boolean>.Create;
  Stack             := TStack<string>.Create;
  Frames            := TList<TFrame>.Create;
  Groups            := TList<TArray<string>>.Create;
  try
    iCounter        := 0;
    for var sNode in ANodes do
      if ( not Index.ContainsKey( sNode ) ) then
        StrongConnect( sNode );
    Result          := Groups.ToArray;
  finally
    Groups.Free;
    Frames.Free;
    Stack.Free;
    OnStack.Free;
    LowLink.Free;
    Index.Free;
  end;
end;

function DecodeSourceBytes( const ABytes: TBytes ): UTF8String;
var
  iStart            : Integer;
begin
  if ( Length( ABytes ) >= 2 ) and ( ( ( ABytes[ 0 ] = $FF ) and ( ABytes[ 1 ] = $FE ) ) or
    ( ( ABytes[ 0 ] = $FE ) and ( ABytes[ 1 ] = $FF ) ) ) then
  begin
    if ( ABytes[ 0 ] = $FF ) then
      Exit( UTF8Encode( TEncoding.Unicode.GetString( ABytes, 2, Length( ABytes ) - 2 ) ) );
    Exit( UTF8Encode( TEncoding.BigEndianUnicode.GetString( ABytes, 2, Length( ABytes ) - 2 ) ) );
  end;

  iStart            := 0;
  if ( Length( ABytes ) >= 3 ) and ( ABytes[ 0 ] = $EF ) and ( ABytes[ 1 ] = $BB ) and ( ABytes[ 2 ] = $BF ) then
    iStart          := 3;
  if ( Length( ABytes ) <= iStart ) then
    Exit( '' );

  if ( MultiByteToWideChar( CP_UTF8, MB_ERR_INVALID_CHARS,
      PAnsiChar( @ABytes[ iStart ] ), Length( ABytes ) - iStart, nil, 0 ) = 0 ) then
    Exit( UTF8Encode( TEncoding.ANSI.GetString( ABytes, iStart, Length( ABytes ) - iStart ) ) );

  SetString( Result, PAnsiChar( @ABytes[ iStart ] ), Length( ABytes ) - iStart );
end;

function TDecirculariser.FindGroups: TArray<TArray<string>>;
var
  Adjacency         : TObjectDictionary<string, TStringList>;
  Members           : TStringList;
  Nodes             : TArray<string>;
  Groups            : TArray<TArray<string>>;
  I, J              : Integer;
begin
  Adjacency         := TObjectDictionary<string, TStringList>.Create( [ doOwnsValues ] );
  try
    for var Edge in FEdges do
    begin
      var sKey := LowerCase( Edge.FromUnit );
      if ( not Adjacency.TryGetValue( sKey, Members ) ) then
      begin
        Members     := TStringList.Create;
        Members.Duplicates := dupIgnore;
        Members.Sorted := True;
        Adjacency.Add( sKey, Members );
      end;
      Members.Add( LowerCase( Edge.ToUnit ) );
    end;

    Nodes           := FSources.Keys.ToArray;
    TArray.Sort<string>( Nodes );
    Groups          := FindStronglyConnectedGroups( Nodes, Adjacency );
  finally
    Adjacency.Free;
  end;

  { The walk works on the lower-case keys; report each member as it was named. }
  for I := 0 to High( Groups ) do
  begin
    for J := 0 to High( Groups[ I ] ) do
      Groups[ I ][ J ] := FNames[ Groups[ I ][ J ] ];
    TArray.Sort<string>( Groups[ I ], TIStringComparer.Ordinal );
  end;
  Result            := Groups;
end;

function TDecirculariser.CrossingSymbols( const AFromUnit, AToUnit: string;
  out AAmbiguous: Integer ): TArray<string>;
var
  Exported          : TList<TUnitExport>;
  Used              : TStringList;
  Found             : TStringList;
  Providers         : TStringList;
  Item              : TUnitExport;
  I                 : Integer;
begin
  Result            := nil;
  AAmbiguous        := 0;

  Exported          := FExports.GetExports( AToUnit );
  if Exported = nil then
    Exit;
  if not FUsedIdents.TryGetValue( LowerCase( AFromUnit ), Used ) then
    Exit;

  Found             := TStringList.Create;
  try
    Found.CaseSensitive := False;
    Found.Duplicates := dupIgnore;
    Found.Sorted    := True;
    for Item in Exported do
    begin
      if Used.IndexOf( Item.Identifier ) < 0 then
        Continue;

      { An identifier several units in the set export is no evidence for THIS edge.
        The exports scanner records class member names, so every form "exports"
        FormCreate - and without this, forty unrelated forms each look as though they
        depend on the main form because of it. Counted rather than silently dropped. }
      Providers     := FExports.FindUnitsForIdentifier( Item.Identifier );
      if ( Providers <> nil ) and ( Providers.Count > 1 ) then
      begin
        Inc( AAmbiguous );
        Continue;
      end;

      Found.Add( Item.Identifier );
    end;

    SetLength( Result, Found.Count );
    for I := 0 to Found.Count - 1 do
      Result[ I ]   := Found[ I ];
  finally
    Found.Free;
  end;
end;

function TDecirculariser.DescribeGroup( const AMembers: TArray<string> ): TDcGroup;
var
  InGroup           : TStringList;
  Edge              : TDcEdge;
  Candidate         : TDcBreakCandidate;
  Candidates        : TList<TDcBreakCandidate>;
  Member            : string;
begin
  Result            := Default( TDcGroup );
  Result.Units      := AMembers;
  Result.InterfaceEdgeCount := 0;
  Result.ImplementationEdgeCount := 0;

  InGroup           := TStringList.Create;
  Candidates        := TList<TDcBreakCandidate>.Create;
  try
    InGroup.CaseSensitive := False;
    InGroup.Sorted  := True;
    for Member in AMembers do
      InGroup.Add( LowerCase( Member ) );

    for Edge in FEdges do
    begin
      if ( InGroup.IndexOf( LowerCase( Edge.FromUnit ) ) < 0 ) or
        ( InGroup.IndexOf( LowerCase( Edge.ToUnit ) ) < 0 ) then
        Continue;

      if Edge.Section = usInterface then
      begin
        Inc( Result.InterfaceEdgeCount );
        Continue;
      end;

      Inc( Result.ImplementationEdgeCount );

      Candidate     := Default( TDcBreakCandidate );
      Candidate.Edge := Edge;
      Candidate.TargetHasStartupCode := FStartupUnits.ContainsKey( LowerCase( Edge.ToUnit ) ) and
        FStartupUnits[ LowerCase( Edge.ToUnit ) ];
      Candidate.CrossingSymbols := CrossingSymbols( Edge.FromUnit, Edge.ToUnit,
        Candidate.AmbiguousSymbolCount );

      if ( Length( Candidate.CrossingSymbols ) = 0 ) and
        ( Candidate.AmbiguousSymbolCount > 0 ) then
      begin
        Candidate.Verdict := dcvAmbiguous;
        Candidate.Advice    := Format(
          'Cannot tell. Nothing unique to %s is referenced by %s, but %d identifier(s) that several units here declare are - ' +
          'most often inherited form members. Remove the entry and let the compiler decide.',
          [ Edge.ToUnit, Edge.FromUnit, Candidate.AmbiguousSymbolCount ] );
      end
      else if Length( Candidate.CrossingSymbols ) = 0 then
      begin
        Candidate.Verdict := dcvUnusedEdge;
        Candidate.CanAutoRemove := not Candidate.TargetHasStartupCode and
          not FMustKeepUnits[ LowerCase( Edge.ToUnit ) ] and not FCannotJudge.ContainsKey( LowerCase( Edge.FromUnit ) );
        if Candidate.CanAutoRemove then
          Candidate.Advice := Format( 'No identifier of %s is referenced at all - remove it ' +
            'from the implementation uses clause of %s.', [ Edge.ToUnit, Edge.FromUnit ] )
        else if FCannotJudge.ContainsKey( LowerCase( Edge.FromUnit ) ) then
          Candidate.Advice := Format( 'No identifier of %s is seen in %s, but %s includes a file or has a form ' +
            'that could not be read, so what it uses cannot be judged - remove the entry by hand and let the ' +
            'compiler decide.', [ Edge.ToUnit, Edge.FromUnit, Edge.FromUnit ] )
        else if not Candidate.TargetHasStartupCode then
          Candidate.Advice := Format( 'No identifier of %s is referenced by name, but %s declares a helper or an ' +
            'operator, includes a file, links a resource or ends in a begin ... end. block, none of which a name search can see - remove it ' +
            'from %s by hand only after the compiler agrees.', [ Edge.ToUnit, Edge.ToUnit, Edge.FromUnit ] )
        else
          Candidate.Advice := Format( 'No identifier of %s is referenced, but %s runs start-up code ' +
            '(initialization, finalization or a class constructor). The entry may be what links it in ' +
            'or what orders it, which no compiler checks - remove it from %s by hand only if that ' +
            'does not matter.', [ Edge.ToUnit, Edge.ToUnit, Edge.FromUnit ] );
      end
      else if Length( Candidate.CrossingSymbols ) <= FFewSymbolsLimit then
      begin
        Candidate.Verdict := dcvFewSymbols;
        Candidate.Advice := Format( 'Only %d identifier(s) cross this edge (%s) - move them to ' +
          'a shared leaf unit and both sides can use that instead.',
          [ Length( Candidate.CrossingSymbols ), string.Join( ', ', Candidate.CrossingSymbols ) ] );
      end
      else
      begin
        Candidate.Verdict := dcvManySymbols;
        Candidate.Advice := Format( '%d identifiers cross this edge - genuine collaboration. ' +
          'Breaking it needs an interface, an event or a registry, which is a design decision.',
          [ Length( Candidate.CrossingSymbols ) ] );
      end;

      Candidates.Add( Candidate );
    end;

    { Cheapest first: a dead entry, then the smallest extraction. }
    Candidates.Sort( TComparer<TDcBreakCandidate>.Construct(
        function( const A, B: TDcBreakCandidate ): Integer
        begin
          Result    := Length( A.CrossingSymbols ) - Length( B.CrossingSymbols );
          if Result = 0 then
            Result  := CompareText( A.Edge.FromUnit, B.Edge.FromUnit );
        end ) );
    Result.Candidates := Candidates.ToArray;

    if Result.ImplementationEdgeCount = 0 then
      Result.Kind   := dcgUncompilable
    else if Result.ImplementationEdgeCount = 1 then
      Result.Kind   := dcgFragile
    else
      Result.Kind   := dcgBenign;
  finally
    Candidates.Free;
    InGroup.Free;
  end;
end;

procedure TDecirculariser.Analyse;
var
  Raw               : TArray<TArray<string>>;
  Built             : TList<TDcGroup>;
  Members           : TArray<string>;
begin
  BuildGraph;

  Built             := TList<TDcGroup>.Create;
  try
    Raw             := FindGroups;
    for Members in Raw do
      Built.Add( DescribeGroup( Members ) );

    { Most dangerous first, then the biggest - an uncompilable group outranks a fragile one,
      and a fragile one outranks a large benign mesh however impressive the mesh looks. }
    Built.Sort( TComparer<TDcGroup>.Construct(
        function( const A, B: TDcGroup ): Integer
        begin
          Result    := Ord( B.Kind ) - Ord( A.Kind );
          if Result = 0 then
            Result  := Length( B.Units ) - Length( A.Units );
          if ( Result = 0 ) and ( Length( A.Units ) > 0 ) and ( Length( B.Units ) > 0 ) then
            Result  := CompareText( A.Units[ 0 ], B.Units[ 0 ] );
        end ) );
    FGroups         := Built.ToArray;
  finally
    Built.Free;
  end;
end;

function TDecirculariser.Report: string;
var
  sb                : TStringBuilder;
  Group             : TDcGroup;
  Candidate         : TDcBreakCandidate;
  I, iShown         : Integer;
  iFragile, iUncompilable: Integer;
begin
  sb                := TStringBuilder.Create;
  try
    sb.AppendLine( 'Circular unit references' );
    sb.AppendLine( '========================' );
    sb.AppendLine( Format( 'Units analysed: %d    Edges between them: %d',
        [ FSources.Count, FEdges.Count ] ) );
    sb.AppendLine;

    if Length( FGroups ) = 0 then
    begin
      sb.AppendLine( 'No entangled groups. Every unit dependency in this set is acyclic.' );
      Exit( sb.ToString );
    end;

    iFragile        := 0;
    iUncompilable   := 0;
    for Group in FGroups do
      if Group.Kind = dcgFragile then
        Inc( iFragile )
      else if Group.Kind = dcgUncompilable then
        Inc( iUncompilable );

    sb.AppendLine( Format( '%d entangled group(s): %d uncompilable, %d FRAGILE, %d benign.',
        [ Length( FGroups ), iUncompilable, iFragile,
          Length( FGroups ) - iFragile - iUncompilable ] ) );
    if iFragile > 0 then
    begin
      sb.AppendLine;
      sb.AppendLine( 'A FRAGILE group is held together by a single implementation-section edge, so the' );
      sb.AppendLine( 'opposite direction is already an interface use. Promote that one uses clause and' );
      sb.AppendLine( 'the build stops with E2004. Nothing warns you until it does.' );
    end;
    sb.AppendLine;

    for I := 0 to High( FGroups ) do
    begin
      Group         := FGroups[ I ];
      sb.AppendLine( Format( '[%d] %s - %d units, %d interface / %d implementation edges',
          [ I + 1, DcGroupKindToStr( Group.Kind ), Length( Group.Units ),
            Group.InterfaceEdgeCount, Group.ImplementationEdgeCount ] ) );
      sb.AppendLine( '    ' + string.Join( '  ', Group.Units ) );

      if Length( Group.Candidates ) = 0 then
      begin
        sb.AppendLine( '    No implementation edge to cut. A group that compiles always has one, so' );
        sb.AppendLine( '    either the analysed set is partial or these sources do not compile.' );
        sb.AppendLine;
        Continue;
      end;

      iShown        := 0;
      for Candidate in Group.Candidates do
      begin
        sb.AppendLine( Format( '    %s -> %s  (line %d)  %s',
            [ Candidate.Edge.FromUnit, Candidate.Edge.ToUnit, Candidate.Edge.LineNumber,
              DcVerdictToStr( Candidate.Verdict ) ] ) );
        sb.AppendLine( '        ' + Candidate.Advice );
        Inc( iShown );
        if iShown >= 5 then
        begin
          if Length( Group.Candidates ) > iShown then
            sb.AppendLine( Format( '    ... and %d more edge(s) in this group.',
                [ Length( Group.Candidates ) - iShown ] ) );
          Break;
        end;
      end;
      sb.AppendLine;
    end;

    Result          := sb.ToString;
  finally
    sb.Free;
  end;
end;

end.

