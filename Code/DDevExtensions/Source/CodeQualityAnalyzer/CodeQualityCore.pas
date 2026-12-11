{******************************************************************************}
{*                                                                            *}
{* DDevExtensions                                                             *}
{*                                                                            *}
{* (C) 2006-2024 Andreas Hausladen                                            *}
{* (C) 2026 Ian Branch, Claude Code                                           *}
{*                                                                            *}
{******************************************************************************}

unit CodeQualityCore;

/// <summary>
/// Analysis core of the Code Quality Analyser: lexes one Pascal unit and reports magic numbers,
/// hardcoded strings, commented-out code, empty and catch-all exception handlers, and creations
/// without try/finally protection.
/// </summary>
/// <remarks>
/// RTL and <c>DelphiLexer</c> only - no ToolsAPI, no VCL - so it is unit-testable outside the IDE
/// like the other <c>*Core</c> units.  The IDE plug-in ( <c>CodeQualityAnalyzer</c> ) fills a
/// <see cref="TCodeQualityOptions"/> from its persisted settings and calls
/// <see cref="AnalyzeCodeQuality"/>.
/// </remarks>

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections;

type
  /// <summary>Category of code-quality issue produced by the analyser.</summary>
  TIssueCategory = (
    /// <summary>Numeric literal that should be a named constant.</summary>
    icMagicNumber,
    /// <summary>String literal that should be a resource or constant.</summary>
    icHardcodedString,
    /// <summary>Block of comment text that resembles real source code.</summary>
    icCommentedCode,
    /// <summary>Empty <c>except</c> block that silently swallows exceptions.</summary>
    icEmptyExcept,
    /// <summary>Generic <c>except</c> block with no <c>on E:</c> clause.</summary>
    icCatchAllException,
    /// <summary>Constructor call without try/finally protection.</summary>
    icMissingTryFinally,
    /// <summary>Suspected memory leak (reserved for future use).</summary>
    icMemoryLeak
    );

  /// <summary>Severity classification for a <see cref="TCodeQualityIssue"/>.</summary>
  TIssueSeverity = (
    /// <summary>Informational note.</summary>
    isInfo,
    /// <summary>Warning that should be addressed.</summary>
    isWarning,
    /// <summary>Error-level finding.</summary>
    isError
    );

  /// <summary>Detected issue with full source location and supporting metadata.</summary>
  TCodeQualityIssue = record
    /// <summary>Absolute path of the file containing the issue.</summary>
    FileName: string;
    /// <summary>Bare unit name for display.</summary>
    UnitName: string;
    /// <summary>One-based line number.</summary>
    Line: Integer;
    /// <summary>Column number reported by the lexer.</summary>
    Column: Integer;
    /// <summary>Issue category.</summary>
    Category: TIssueCategory;
    /// <summary>Issue severity.</summary>
    Severity: TIssueSeverity;
    /// <summary>Human-readable description of the issue.</summary>
    Description: string;
    /// <summary>Snippet from the source illustrating the issue.</summary>
    CodePreview: string;
  end;

  /// <summary>Which checks <see cref="AnalyzeCodeQuality"/> runs, and their thresholds.</summary>
  TCodeQualityOptions = record
    /// <summary>Whether magic-number detection is active.</summary>
    CheckMagicNumbers: Boolean;
    /// <summary>Literal values exempt from the magic-number check, each already trimmed.</summary>
    MagicNumberWhitelist: TArray<string>;
    /// <summary>When set, numeric literals inside <c>[ ]</c> are exempt.</summary>
    AllowMagicInArrayIndex: Boolean;
    /// <summary>Whether hardcoded-string detection is active.</summary>
    CheckHardcodedStrings: Boolean;
    /// <summary>Minimum string length that triggers a finding.</summary>
    MinStringLength: Integer;
    /// <summary>When set, format strings ( containing <c>%s</c>, <c>%d</c>, ... ) are exempt.</summary>
    ExcludeFormatStrings: Boolean;
    /// <summary>When set, strings containing SQL keywords are exempt.</summary>
    ExcludeSQLKeywords: Boolean;
    /// <summary>Whether commented-out-code detection is active.</summary>
    CheckCommentedCode: Boolean;
    /// <summary>Heuristic score at or above which a comment is reported.</summary>
    CommentCodeThreshold: Integer;
    /// <summary>Whether empty-except detection is active.</summary>
    CheckEmptyExcept: Boolean;
    /// <summary>Whether catch-all-exception detection is active.</summary>
    CheckCatchAllException: Boolean;
    /// <summary>Whether creation-without-try/finally detection is active.</summary>
    CheckMissingTryFinally: Boolean;
    /// <summary>Returns the plug-in's built-in defaults, every check on.</summary>
    /// <returns>The default options.</returns>
    class function Defaults: TCodeQualityOptions; static;
  end;

/// <summary>Returns a human-readable label for the supplied <paramref name="Category"/>.</summary>
/// <param name="Category">The category to name.</param>
/// <returns>The label shown in the results list and the category filter.</returns>
function IssueCategoryToString( Category: TIssueCategory ): string;
/// <summary>Returns a human-readable label for the supplied <paramref name="Severity"/>.</summary>
/// <param name="Severity">The severity to name.</param>
/// <returns>The label shown in the results list and the severity filter.</returns>
function IssueSeverityToString( Severity: TIssueSeverity ): string;

/// <summary>
/// Tokenises <paramref name="Source"/> with the Delphi lexer and returns every issue the checks
/// switched on in <paramref name="Options"/> detect.
/// </summary>
/// <param name="Source">UTF-8 source text to analyse.</param>
/// <param name="FileName">Absolute path of the source file ( used for report metadata ).</param>
/// <param name="Options">Which checks run, and their thresholds.</param>
/// <returns>Array of <see cref="TCodeQualityIssue"/> values; empty when no issues are found.</returns>
function AnalyzeCodeQuality( const Source: UTF8String; const FileName: string;
  const Options: TCodeQualityOptions ): TArray<TCodeQualityIssue>;

implementation

uses
  DelphiLexer;

{ TCodeQualityOptions }

class function TCodeQualityOptions.Defaults: TCodeQualityOptions;
begin
  Result            := Default( TCodeQualityOptions );
  Result.CheckMagicNumbers := True;
  Result.MagicNumberWhitelist := [ '0', '1', '-1', '2', '10', '100', '1000' ];
  Result.AllowMagicInArrayIndex := True;
  Result.CheckHardcodedStrings := True;
  Result.MinStringLength := 3;
  Result.ExcludeFormatStrings := True;
  Result.ExcludeSQLKeywords := True;
  Result.CheckCommentedCode := True;
  Result.CommentCodeThreshold := 3;
  Result.CheckEmptyExcept := True;
  Result.CheckCatchAllException := True;
  Result.CheckMissingTryFinally := True;
end;


function IssueCategoryToString( Category: TIssueCategory ): string;
begin
  case Category of
    icMagicNumber: Result := 'Magic Number';
    icHardcodedString: Result := 'Hardcoded String';
    icCommentedCode: Result := 'Commented Code';
    icEmptyExcept: Result := 'Empty Except';
    icCatchAllException: Result := 'Catch-All Exception';
    icMissingTryFinally: Result := 'Missing Try/Finally';
    icMemoryLeak: Result := 'Memory Leak';
  else
    Result          := 'Unknown';
  end;
end;

function IssueSeverityToString( Severity: TIssueSeverity ): string;
begin
  case Severity of
    isInfo: Result  := 'Info';
    isWarning: Result := 'Warning';
    isError: Result := 'Error';
  else
    Result          := 'Unknown';
  end;
end;

type
  TQABlockKind = ( qabOther, qabTry );

  // One entry per open structural block (begin/case/record/class/asm/try...),
  // so each 'end' can be matched to the construct it actually closes.
  TQABlock = record
    Kind: TQABlockKind;
    HadExcept: Boolean; // this try block has an 'except' section
    InExcept: Boolean; // currently inside the except (not finally) section
    ExceptStartLine: Integer;
    ExceptHasStatements: Boolean;
    ExceptHasOnClause: Boolean;
    ExceptReraises: Boolean; // a bare "raise" at the except section's own level: cleanup, then pass it on
  end;

function AnalyzeCodeQuality( const Source: UTF8String; const FileName: string;
  const Options: TCodeQualityOptions ): TArray<TCodeQualityIssue>;
var
  Lexer             : TDelphiLexer;
  Token, PrevToken  : TToken;
  PrevPrevToken     : TToken; // the token before PrevToken, to see whether an assignment target is qualified
  OwnerStep         : Integer; // after a pending .Create: 1 awaits "(", 2 the owner, 3 the ")" of Create( Self )
  Results           : TList<TCodeQualityIssue>;
  Issue             : TCodeQualityIssue;
  InImplementation  : Boolean;
  InConstSection    : Boolean;
  InResourceString  : Boolean;
  Blocks            : TArray<TQABlock>; // structural block stack for matching 'end's
  BlockCount        : Integer; // number of open blocks on the stack
  OpenTryCount      : Integer; // how many of those open blocks are try blocks
  LastClosedBlock   : TQABlock; // the block most recently popped by an 'end'
  ClassObjPending   : Boolean; // a class/object opener awaiting body confirmation
  ParenDepth        : Integer; // parenthesis nesting (to ignore 'const' parameter modifiers)
  BracketDepth      : Integer; // [] nesting (literals inside an index are treated as array indices)
  UnitName          : string;
  Whitelist         : TArray<string>;
  I                 : Integer;
  CommentBody       : string;
  CodeScore         : Integer;
  StringValue       : string;

  // Pending Create calls waiting for try/finally
  PendingCreates    : TList<TPair<string, Integer>>; // VarName, Line
  LastAssignedVar   : string;
  LastAssignedLine  : Integer;

  // Local variables of the open routines ( var sections and inline vars ), so a local named like
  // a field ( FS ) is still tracked.  Marks holds, per routine heading, where its locals start.
  Locals            : TList<string>;
  Marks             : TList<Integer>;
  InVarSection      : Boolean; // in a var section ( outside any code )
  InInlineVar       : Boolean; // between an inline var and its ':' or ':='
  BodyOpen          : Boolean; // a routine body's begin / asm is open

  function IsInWhitelist( const Value: string ): Boolean;
  var
    S               : string;
  begin
    Result          := False;
    for S in Whitelist do
    begin
      if SameText( Trim( Value ), Trim( S ) ) then
      begin
        Result      := True;
        Exit;
      end;
    end;
  end;

  function IsFormatString( const S: string ): Boolean;
  begin
    Result          := ( Pos( '%s', S ) > 0 ) or ( Pos( '%d', S ) > 0 ) or
      ( Pos( '%f', S ) > 0 ) or ( Pos( '%g', S ) > 0 ) or
      ( Pos( '%n', S ) > 0 ) or ( Pos( '%x', S ) > 0 ) or
      ( Pos( '%e', S ) > 0 ) or ( Pos( '%.', S ) > 0 ) or
      ( Pos( '%0', S ) > 0 ) or ( Pos( '%1', S ) > 0 ) or
      ( Pos( '%2', S ) > 0 ) or ( Pos( '%3', S ) > 0 );
  end;

  function IsSQLKeyword( const S: string ): Boolean;
  var
    UpperS          : string;
  begin
    UpperS          := UpperCase( Trim( S ) );
    Result          := ( Pos( 'SELECT ', UpperS ) > 0 ) or ( Pos( 'INSERT ', UpperS ) > 0 ) or
      ( Pos( 'UPDATE ', UpperS ) > 0 ) or ( Pos( 'DELETE ', UpperS ) > 0 ) or
      ( Pos( 'FROM ', UpperS ) > 0 ) or ( Pos( 'WHERE ', UpperS ) > 0 ) or
      ( Pos( 'CREATE ', UpperS ) > 0 ) or ( Pos( 'DROP ', UpperS ) > 0 ) or
      ( Pos( 'ALTER ', UpperS ) > 0 ) or ( Pos( 'ORDER BY', UpperS ) > 0 ) or
      ( Pos( 'GROUP BY', UpperS ) > 0 ) or ( Pos( 'INNER JOIN', UpperS ) > 0 ) or
      ( Pos( 'LEFT JOIN', UpperS ) > 0 ) or ( Pos( 'RIGHT JOIN', UpperS ) > 0 );
  end;

  function IsFilePath( const S: string ): Boolean;
  begin
    Result          := ( Pos( ':\', S ) > 0 ) or ( Pos( '/', S ) = 1 ) or
      ( Pos( '.\', S ) = 1 ) or ( Pos( './', S ) = 1 ) or
      ( Pos( '\', S ) = 1 ) or ( Pos( '..', S ) > 0 );
  end;

  function IsLocal( const Name: string ): Boolean;
  begin
    Result          := False;
    for var sLocal in Locals do
      if SameText( sLocal, Name ) then
        Exit( True );
  end;

  function IsOwnerHeldTarget( const Name: string; Qualified: Boolean ): Boolean;
  // A field ( FName not declared as a local of the open routines, or any qualified target such as
  // Self.Items ) and a function's Result are freed by their owner.
  begin
    Result          := Qualified or SameText( Name, 'Result' ) or
      ( ( Length( Name ) >= 2 ) and ( Name[ 1 ] = 'F' ) and CharInSet( Name[ 2 ], [ 'A'..'Z' ] ) and not IsLocal( Name ) );
  end;

  function HasEndInCodeShape( const Text: string ): Boolean;
  // Text lower case; True when the word end is followed by ';' or else, or by the '.' that ends
  // the text, as code has it.
  var
    iPos            : Integer;
    iAfter          : Integer;
  begin
    Result          := False;
    iPos            := Pos( 'end', Text );
    while iPos > 0 do
    begin
      iAfter        := iPos + 3;
      if ( iPos = 1 ) or not CharInSet( Text[ iPos - 1 ], [ 'a'..'z', '0'..'9', '_' ] ) then
      begin
        while ( iAfter <= Length( Text ) ) and ( Text[ iAfter ] = ' ' ) do
          Inc( iAfter );
        if ( iAfter <= Length( Text ) ) and ( Text[ iAfter ] = ';' ) then
          Exit( True );
        // end. closes a unit, so it ends the text too ( "to the end. Then ..." is prose ).
        if ( iAfter <= Length( Text ) ) and ( Text[ iAfter ] = '.' ) and ( Trim( Copy( Text, iAfter + 1, MaxInt ) ) = '' ) then
          Exit( True );
        if ( Copy( Text, iAfter, 4 ) = 'else' ) and ( iAfter > iPos + 3 ) and
          ( ( iAfter + 4 > Length( Text ) ) or not CharInSet( Text[ iAfter + 4 ], [ 'a'..'z', '0'..'9', '_' ] ) ) then
          Exit( True );
      end;
      iPos          := Pos( 'end', Text, iPos + 1 );
    end;
  end;

  function ContainsWord( const Text, Word: string ): Boolean;
  // Text and Word lower case; True when Word occurs with no identifier character either side.
  var
    iPos            : Integer;
    iAfter          : Integer;
  begin
    Result          := False;
    iPos            := Pos( Word, Text );
    while iPos > 0 do
    begin
      iAfter        := iPos + Length( Word );
      if ( ( iPos = 1 ) or not CharInSet( Text[ iPos - 1 ], [ 'a'..'z', '0'..'9', '_' ] ) ) and
        ( ( iAfter > Length( Text ) ) or not CharInSet( Text[ iAfter ], [ 'a'..'z', '0'..'9', '_' ] ) ) then
        Exit( True );
      iPos          := Pos( Word, Text, iPos + 1 );
    end;
  end;

  function CalculateCodeScore( const Comment: string ): Integer;
  // Keywords alone are prose ( "the beginning", "this function returns" ): they score only when
  // the comment also carries Pascal statement punctuation, a ';' or ':='.
  var
    Lines           : TStringList;
    Line            : string;
    Lower           : string;
    SemicolonLines  : Integer;
    HasPunctuation  : Boolean;
  begin
    Result          := 0;
    SemicolonLines  := 0;
    Lower           := LowerCase( Comment );
    HasPunctuation  := ( Pos( ';', Comment ) > 0 ) or ( Pos( ':=', Comment ) > 0 );

    // Assignment operator
    if Pos( ':=', Comment ) > 0 then
      Inc( Result, 3 );

    if HasPunctuation then
    begin
      // Begin/end keywords ( end only as code has it: "the end case; see X" is prose )
      if ContainsWord( Lower, 'begin' ) or HasEndInCodeShape( Lower ) then
        Inc( Result, 3 );

      // Control flow
      if ContainsWord( Lower, 'if' ) and ContainsWord( Lower, 'then' ) then
        Inc( Result, 2 );

      // Procedure/function declarations
      if ContainsWord( Lower, 'procedure' ) or ContainsWord( Lower, 'function' ) then
        Inc( Result, 3 );

      // Variable declarations (Name: TType pattern)
      if Pos( ': T', Comment ) > 0 then
        Inc( Result, 2 );
    end;

    // Count lines ending with semicolons
    Lines           := TStringList.Create;
    try
      Lines.Text    := Comment;
      for Line in Lines do
      begin
        if ( Length( Trim( Line ) ) > 0 ) and
          ( Trim( Line )[ Length( Trim( Line ) ) ] = ';' ) then
          Inc( SemicolonLines );
      end;
      Inc( Result, SemicolonLines );
    finally
      Lines.Free;
    end;
  end;

  procedure PushBlock( AKind: TQABlockKind );
  begin

    // A nested construct opening inside an except section is itself content,
    // so the enclosing handler is not considered empty.
    if ( BlockCount > 0 ) and ( Blocks[ BlockCount - 1 ].Kind = qabTry ) and
      Blocks[ BlockCount - 1 ].InExcept then
      Blocks[ BlockCount - 1 ].ExceptHasStatements := True;

    if BlockCount >= Length( Blocks ) then
      SetLength( Blocks, BlockCount + 16 );

    Blocks[ BlockCount ] := Default( TQABlock );
    Blocks[ BlockCount ].Kind := AKind;
    Inc( BlockCount );

    if AKind = qabTry then
      Inc( OpenTryCount );

  end;

  procedure PopBlock;
  begin

    if BlockCount = 0 then
      Exit;

    Dec( BlockCount );
    LastClosedBlock := Blocks[ BlockCount ];

    if ( LastClosedBlock.Kind = qabTry ) and ( OpenTryCount > 0 ) then
      Dec( OpenTryCount );

  end;

begin
  Results           := TList<TCodeQualityIssue>.Create;
  PendingCreates    := TList<TPair<string, Integer>>.Create;
  Locals            := TList<string>.Create;
  Marks             := TList<Integer>.Create;
  try
    UnitName        := ChangeFileExt( ExtractFileName( FileName ), '' );
    Whitelist       := Options.MagicNumberWhitelist;

    Lexer           := TDelphiLexer.Create( '', Source );
    try
      InImplementation := False;
      InConstSection := False;
      InResourceString := False;
      BlockCount    := 0;
      OpenTryCount  := 0;
      ClassObjPending := False;
      ParenDepth    := 0;
      BracketDepth  := 0;
      LastAssignedVar := '';
      LastAssignedLine := 0;
      InVarSection  := False;
      InInlineVar   := False;
      BodyOpen      := False;

      PrevToken     := nil;
      PrevPrevToken := nil;
      OwnerStep     := 0;

      while Lexer.NextToken( Token ) do
      begin
        // Track implementation section
        if Token.Kind = tkI_implementation then
        begin
          InImplementation := True;
          InConstSection := False;
          InResourceString := False;
          // Reset the structural stack so any imbalance from interface-section
          // type declarations cannot leak into the implementation analysis.
          BlockCount := 0;
          OpenTryCount := 0;
          ClassObjPending := False;
          PrevPrevToken := PrevToken;
          PrevToken := Token;
          Continue;
        end;

        // Track parenthesis depth so a 'const' parameter modifier
        // (procedure Foo(const X: ...)) is not mistaken for a const section, and
        // bracket depth so any literal inside [ ... ] counts as an array index
        // when AllowMagicInArrayIndex is on (not only the token right after '[').
        if Token.Kind = tkLParan then
          Inc( ParenDepth )
        else if Token.Kind = tkRParan then
        begin
          if ParenDepth > 0 then
            Dec( ParenDepth );
        end
        else if Token.Kind = tkLBracket then
          Inc( BracketDepth )
        else if Token.Kind = tkRBracket then
        begin
          if BracketDepth > 0 then
            Dec( BracketDepth );
        end;

        // Track const/resourcestring sections
        if ( Token.Kind = tkI_const ) and ( ParenDepth = 0 ) then
        begin
          InConstSection := True;
          InResourceString := False;
        end
        else if Token.Kind = tkI_resourcestring then
        begin
          InResourceString := True;
          InConstSection := False;
        end
        else if Token.Kind in [ tkI_var, tkI_type, tkI_procedure, tkI_function,
          tkI_begin, tkI_implementation ] then
        begin
          InConstSection := False;
          InResourceString := False;
        end;

        // =====================================================================
        // Magic Number Detection
        // =====================================================================
        if Options.CheckMagicNumbers and InImplementation and
          ( Token.Kind in [ tkInt, tkFloat ] ) and
          not InConstSection then
        begin
          // Check if it's in the whitelist
          // A negative literal is two tokens ( "-" and "1" ): its whitelist entry is "-1".  A minus is unary
          // when nothing it could subtract from precedes it.
          var bNegated := ( PrevToken <> nil ) and ( PrevToken.Kind = tkMinus ) and
            not ( ( PrevPrevToken <> nil ) and ( PrevPrevToken.Kind in [ tkComment, tkDirective ] ) ) and
            not ( ( PrevPrevToken <> nil ) and ( ( PrevPrevToken.Kind >= tkIdent ) and not ( PrevPrevToken.Kind in
              [ tkI_and, tkI_or, tkI_xor, tkI_not, tkI_div, tkI_mod, tkI_shl, tkI_shr, tkI_in, tkI_is, tkI_as, tkI_of,
              tkI_then, tkI_do, tkI_to, tkI_downto, tkI_else, tkI_until, tkI_case, tkI_if, tkI_while, tkI_begin,
              tkI_repeat, tkI_try, tkI_except, tkI_finally, tkI_raise, tkI_with ] ) or
              ( PrevPrevToken.Kind in [ tkInt, tkFloat, tkString, tkRParan, tkRBracket, tkPointer ] ) ) );
          if not IsInWhitelist( string( Token.Value ) ) and
            not ( bNegated and IsInWhitelist( '-' + string( Token.Value ) ) ) then
          begin
            // Check if it's an array index and we should allow it. Any literal
            // nested inside [ ... ] is treated as an index, not just the token
            // immediately after '[' (covers A[ I + 5 ] and multi-dim indices).
            if not ( Options.AllowMagicInArrayIndex and ( BracketDepth > 0 ) ) then
            begin
              Issue := Default( TCodeQualityIssue );
              Issue.FileName := FileName;
              Issue.UnitName := UnitName;
              // TToken.Line is 0-based (see DelphiLexer); +1 yields the 1-based
              // editor line used by IOTAEditView navigation.
              Issue.Line := Token.Line + 1;
              Issue.Column := Token.Column;
              Issue.Category := icMagicNumber;
              Issue.Severity := isWarning;
              Issue.Description := 'Magic number: ' + string( Token.Value ) + ' should be a named constant';
              Issue.CodePreview := string( Token.Value );
              Results.Add( Issue );
            end;
          end;
        end;

        // =====================================================================
        // Hardcoded String Detection
        // =====================================================================
        if Options.CheckHardcodedStrings and InImplementation and
          ( Token.Kind = tkString ) and
          not InConstSection and not InResourceString then
        begin
          StringValue := string( Token.Value );

          // Only measure simple single-quoted literals. Tokens with #nn char
          // codes (#13#10, 'a'#9'b') are not plain text - blank them so the
          // length check below skips them; un-double embedded '' for the rest.
          if ( Length( StringValue ) >= 2 ) and
            ( StringValue[ 1 ] = '''' ) and
            ( StringValue[ Length( StringValue ) ] = '''' ) then
            StringValue := StringReplace( Copy( StringValue, 2, Length( StringValue ) - 2 ),
              '''''', '''', [ rfReplaceAll ] )
          else
            StringValue := '';

          if Length( StringValue ) >= Options.MinStringLength then
          begin
            // Apply exclusions
            if not ( Options.ExcludeFormatStrings and IsFormatString( StringValue ) ) and
              not ( Options.ExcludeSQLKeywords and IsSQLKeyword( StringValue ) ) and
              not IsFilePath( StringValue ) then
            begin
              Issue := Default( TCodeQualityIssue );
              Issue.FileName := FileName;
              Issue.UnitName := UnitName;
              Issue.Line := Token.Line + 1;
              Issue.Column := Token.Column;
              Issue.Category := icHardcodedString;
              Issue.Severity := isInfo;
              if Length( StringValue ) > 30 then
                Issue.Description := 'Hardcoded string: ''' + Copy( StringValue, 1, 30 ) + '...'''
              else
                Issue.Description := 'Hardcoded string: ''' + StringValue + '''';
              Issue.CodePreview := string( Token.Value );
              Results.Add( Issue );
            end;
          end;
        end;

        // =====================================================================
        // Commented-Out Code Detection
        // =====================================================================
        // A DocInsight line ( /// ) is documentation, never commented-out code.
        if Options.CheckCommentedCode and ( Token.Kind = tkComment ) and
          ( Copy( string( Token.Value ), 1, 3 ) <> '///' ) then
        begin
          CommentBody := string( Token.Value );

          // Remove comment delimiters
          if ( Length( CommentBody ) >= 2 ) and ( CommentBody[ 1 ] = '{' ) then
            CommentBody := Copy( CommentBody, 2, Length( CommentBody ) - 2 )
          else if ( Length( CommentBody ) >= 4 ) and ( Copy( CommentBody, 1, 2 ) = '(*' ) then
            CommentBody := Copy( CommentBody, 3, Length( CommentBody ) - 4 )
          else if ( Length( CommentBody ) >= 2 ) and ( Copy( CommentBody, 1, 2 ) = '//' ) then
            CommentBody := Copy( CommentBody, 3, Length( CommentBody ) - 2 );

          CodeScore := CalculateCodeScore( CommentBody );

          if CodeScore >= Options.CommentCodeThreshold then
          begin
            Issue   := Default( TCodeQualityIssue );
            Issue.FileName := FileName;
            Issue.UnitName := UnitName;
            Issue.Line := Token.Line + 1;
            Issue.Column := Token.Column;
            Issue.Category := icCommentedCode;
            Issue.Severity := isInfo;
            Issue.Description := 'Possible commented-out code (score: ' + IntToStr( CodeScore ) + ')';
            if Length( CommentBody ) > 40 then
              Issue.CodePreview := Copy( CommentBody, 1, 40 ) + '...'
            else
              Issue.CodePreview := CommentBody;
            Results.Add( Issue );
          end;
        end;

        // =====================================================================
        // Exception Handler Analysis
        // =====================================================================
        if ClassObjPending then
        begin
          // A class/object opener was pushed speculatively on the previous
          // token. 'class of X' (metaclass) and a forward 'class;' open no body,
          // so undo that push when the following token proves it is not a body.
          if Token.Kind in [ tkI_of, tkSemicolon ] then
            PopBlock;
          ClassObjPending := False;
        end;

        if Token.Kind = tkI_try then
          PushBlock( qabTry )
        else if Token.Kind in [ tkI_begin, tkI_case, tkI_asm ] then
          PushBlock( qabOther )
        else if ( Token.Kind in [ tkI_record, tkI_class, tkI_object,
            tkI_interface, tkI_dispinterface ] ) and
          ( PrevToken <> nil ) and ( PrevToken.Kind in [ tkEqual, tkI_packed ] ) then
        begin
          // A type body: TFoo = class/record/object/interface ... end.
          PushBlock( qabOther );
          ClassObjPending := Token.Kind in [ tkI_class, tkI_object ];
        end
        else if Token.Kind = tkI_except then
        begin
          if ( BlockCount > 0 ) and ( Blocks[ BlockCount - 1 ].Kind = qabTry ) then
          begin
            Blocks[ BlockCount - 1 ].HadExcept := True;
            Blocks[ BlockCount - 1 ].InExcept := True;
            Blocks[ BlockCount - 1 ].ExceptStartLine := Token.Line + 1;
            Blocks[ BlockCount - 1 ].ExceptHasStatements := False;
            Blocks[ BlockCount - 1 ].ExceptHasOnClause := False;
            Blocks[ BlockCount - 1 ].ExceptReraises := False;
          end;
        end
        else if Token.Kind = tkI_finally then
        begin
          if ( BlockCount > 0 ) and ( Blocks[ BlockCount - 1 ].Kind = qabTry ) then
            Blocks[ BlockCount - 1 ].InExcept := False;
        end
        else if Token.Kind = tkI_on then
        begin
          if ( BlockCount > 0 ) and ( Blocks[ BlockCount - 1 ].Kind = qabTry ) and
            Blocks[ BlockCount - 1 ].InExcept then
            Blocks[ BlockCount - 1 ].ExceptHasOnClause := True;
        end
        else if Token.Kind = tkI_end then
        begin
          if BlockCount > 0 then
          begin
            PopBlock;
            // Only a try..except that closed while still in its except section
            // (no trailing finally) is a candidate for the empty / catch-all
            // checks. A token-level scan now matches this 'end' to the exact
            // construct it closes, so try/finally no longer leaks the depth and
            // a record/class/case 'end' no longer corrupts the try state.
            if ( LastClosedBlock.Kind = qabTry ) and
              LastClosedBlock.HadExcept and LastClosedBlock.InExcept then
            begin
              if Options.CheckEmptyExcept and
                not LastClosedBlock.ExceptHasStatements and
                not LastClosedBlock.ExceptHasOnClause then
              begin
                Issue := Default( TCodeQualityIssue );
                Issue.FileName := FileName;
                Issue.UnitName := UnitName;
                Issue.Line := LastClosedBlock.ExceptStartLine;
                Issue.Column := 1;
                Issue.Category := icEmptyExcept;
                Issue.Severity := isWarning;
                Issue.Description := 'Empty except block - exceptions are silently swallowed';
                Issue.CodePreview := 'except ... end';
                Results.Add( Issue );
              end
              else if Options.CheckCatchAllException and
                LastClosedBlock.ExceptHasStatements and
                not LastClosedBlock.ExceptHasOnClause and not LastClosedBlock.ExceptReraises then
              begin
                Issue := Default( TCodeQualityIssue );
                Issue.FileName := FileName;
                Issue.UnitName := UnitName;
                Issue.Line := LastClosedBlock.ExceptStartLine;
                Issue.Column := 1;
                Issue.Category := icCatchAllException;
                Issue.Severity := isInfo;
                Issue.Description := 'Catch-all exception handler without specific "on E:" clause';
                Issue.CodePreview := 'except ... end';
                Results.Add( Issue );
              end;
            end;
          end;
        end
        else if ( BlockCount > 0 ) and ( Blocks[ BlockCount - 1 ].Kind = qabTry ) and
          Blocks[ BlockCount - 1 ].InExcept and
          ( Token.Kind >= tkIdent ) and
          not ( Token.Kind in [ tkI_end, tkI_on, tkI_else ] ) then
        begin
          // Any identifier or statement in the except section counts as content.
          Blocks[ BlockCount - 1 ].ExceptHasStatements := True;
          // "except Log; raise; end" handles nothing: it passes the exception on.  Only a raise that is a
          // statement of the section itself counts: "if X then raise;" still swallows on the other path.
          if ( Token.Kind = tkI_raise ) and ( PrevToken <> nil ) and ( PrevToken.Kind in [ tkSemicolon, tkI_except ] ) then
          begin
            var oNext := Lexer.LookAheadNoComment;
            if ( oNext = nil ) or ( oNext.Kind in [ tkSemicolon, tkI_end ] ) then
              Blocks[ BlockCount - 1 ].ExceptReraises := True;
          end;
        end;

        // =====================================================================
        // Try/Finally Pattern Detection (Create without try/finally)
        // =====================================================================
        if Options.CheckMissingTryFinally and InImplementation then
        begin
          // "X := TButton.Create( Self )": the owner frees it, so it needs no try/finally.  Owner, AOwner and
          // Application likewise.
          case OwnerStep of
            1:
              if Token.Kind = tkLParan then
                OwnerStep := 2
              else
                OwnerStep := 0;
            2:
              if ( Token.Kind >= tkIdent ) and ( SameText( string( Token.Value ), 'Self' ) or
                SameText( string( Token.Value ), 'Owner' ) or SameText( string( Token.Value ), 'AOwner' ) or
                SameText( string( Token.Value ), 'Application' ) ) then
                OwnerStep := 3
              else
                OwnerStep := 0;
            3:
              begin
                if ( Token.Kind = tkRParan ) and ( PendingCreates.Count > 0 ) then
                  PendingCreates.Delete( PendingCreates.Count - 1 );
                OwnerStep := 0;
              end;
          end;

          // Track the locals of the open routines.  A routine heading outside any code ( not a
          // procedural type, after '=', ':' or 'to' ) marks where its locals start; its body's end
          // drops them.
          if ( Token.Kind in [ tkI_procedure, tkI_function, tkI_constructor, tkI_destructor, tkI_operator ] ) and
            ( BlockCount = 0 ) and not ( ( PrevToken <> nil ) and ( PrevToken.Kind in [ tkEqual, tkColon, tkI_to ] ) ) then
          begin
            Marks.Add( Locals.Count );
            InVarSection := False;
          end
          else if ( Token.Kind in [ tkI_external, tkI_forward ] ) and ( BlockCount = 0 ) and ( Marks.Count > 0 ) and
            ( PrevToken <> nil ) and ( PrevToken.Kind = tkSemicolon ) then
          begin
            // An external or forward declaration has no body to drop its mark.
            Locals.Count    := Marks.Last;
            Marks.Delete( Marks.Count - 1 );
          end
          else if ( Token.Kind = tkI_var ) and ( ParenDepth = 0 ) then
          begin
            // Only a routine's own var section or an inline var in its body declares locals: a unit
            // var, a class var and a class's "private var" declare globals and fields.
            InVarSection := ( BlockCount = 0 ) and ( Marks.Count > 0 );
            InInlineVar := ( BlockCount > 0 ) and BodyOpen;
          end
          else if ( Token.Kind in [ tkI_begin, tkI_asm, tkI_const, tkI_type, tkI_label, tkI_resourcestring,
            tkI_threadvar ] ) and ( BlockCount <= 1 ) then
            InVarSection := False
          else if Token.Kind in [ tkColon, tkAssign, tkSemicolon ] then
            InInlineVar := False
          else if ( Token.Kind >= tkIdent ) and ( ParenDepth = 0 ) and ( PrevToken <> nil ) and
            ( ( ( InVarSection or InInlineVar ) and ( PrevToken.Kind in [ tkI_var, tkComma ] ) ) or
              ( InVarSection and ( PrevToken.Kind = tkSemicolon ) ) ) then
            Locals.Add( string( Token.Value ) );

          if ( Token.Kind in [ tkI_begin, tkI_asm ] ) and ( BlockCount = 1 ) then
            BodyOpen        := True
          else if ( Token.Kind = tkI_end ) and ( BlockCount = 0 ) and BodyOpen then
          begin
            BodyOpen        := False;
            if Marks.Count > 0 then
            begin
              Locals.Count  := Marks.Last;
              Marks.Delete( Marks.Count - 1 );
            end
            else
              Locals.Clear;
          end;

          // Track assignments: VarName := Something.Create
          if ( Token.Kind = tkAssign ) and ( PrevToken <> nil ) and ( PrevToken.Kind >= tkIdent ) then
          begin
            // An object its owner frees elsewhere is not tracked: a field ( FName, or any qualified
            // target such as Self.FName ) and a function's Result.
            if IsOwnerHeldTarget( string( PrevToken.Value ),
              ( PrevPrevToken <> nil ) and ( PrevPrevToken.Kind = tkQualifier ) ) then
              LastAssignedVar := ''
            else
            begin
              LastAssignedVar := string( PrevToken.Value );
              LastAssignedLine := Token.Line + 1;
            end;
          end
            // Detect .Create call
          else if ( Token.Kind >= tkIdent ) and
            SameText( string( Token.Value ), 'Create' ) and
            ( PrevToken <> nil ) and ( PrevToken.Kind = tkQualifier ) and
            ( LastAssignedVar <> '' ) then
          begin
            // Check if we're already in a try block
            if OpenTryCount = 0 then
            begin
              PendingCreates.Add( TPair<string, Integer>.Create( LastAssignedVar, LastAssignedLine ) );
              OwnerStep := 1;
            end;
            LastAssignedVar := '';
          end
            // A try protects the object created just before it ( "A := TA.Create; try" ); one created
          // earlier still leaks if that Create raises.
          else if Token.Kind = tkI_try then
          begin
            // Every pending creation of that variable: "if X then A := TA.Create else A := TB.Create; try".
            if PendingCreates.Count > 0 then
            begin
              var sProtected := PendingCreates.Last.Key;
              for var iP := PendingCreates.Count - 1 downto 0 do
                if SameText( PendingCreates[ iP ].Key, sProtected ) then
                  PendingCreates.Delete( iP );
            end;
          end
            // Check for method end - report unprotected creates. The block stack
            // is already updated for this 'end' above, so BlockCount = 0 means we
            // have returned to top level (end of the routine body).
          else if ( Token.Kind = tkI_end ) and ( BlockCount = 0 ) and
            ( PendingCreates.Count > 0 ) then
          begin
            for I := 0 to PendingCreates.Count - 1 do
            begin
              Issue := Default( TCodeQualityIssue );
              Issue.FileName := FileName;
              Issue.UnitName := UnitName;
              Issue.Line := PendingCreates[ I ].Value;
              Issue.Column := 1;
              Issue.Category := icMissingTryFinally;
              Issue.Severity := isWarning;
              Issue.Description := PendingCreates[ I ].Key + '.Create without try/finally/Free protection';
              Issue.CodePreview := PendingCreates[ I ].Key + ' := ...Create';
              Results.Add( Issue );
            end;
            PendingCreates.Clear;
          end;

          // The assignment ends with its statement, so a later .Create ( raise EFoo.Create ) is
          // not blamed on it.
          if Token.Kind in [ tkSemicolon, tkI_end, tkI_else, tkI_except, tkI_finally, tkI_until ] then
            LastAssignedVar := '';
        end;

        PrevPrevToken := PrevToken;
        PrevToken   := Token;
      end;

    finally
      Lexer.Free;
    end;

    Result          := Results.ToArray;
  finally
    Marks.Free;
    Locals.Free;
    Results.Free;
    PendingCreates.Free;
  end;
end;

end.
