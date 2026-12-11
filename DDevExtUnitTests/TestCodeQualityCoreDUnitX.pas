unit TestCodeQualityCoreDUnitX;

/// <summary>
/// DUnitX fixture for <c>CodeQualityCore</c>, the analysis core of the Code Quality Analyser.  Each
/// case feeds a small unit through <c>AnalyzeCodeQuality</c> with one check switched on and counts
/// the issues of that check's category.  A false finding costs the user's trust in every other
/// finding, so most cases prove ordinary code is NOT reported, each with a control proving the
/// check still fires on the defect it exists for.
/// </summary>

interface

uses
  DUnitX.TestFramework, CodeQualityCore;

type
  /// <summary>DUnitX test fixture for the Code Quality Analyser's analysis core.</summary>
  [ TestFixture ]
  TTestCodeQualityCore = class
  private
    /// <summary>Analyses a unit with only one check on and counts the issues of one category.</summary>
    /// <param name="Source">Text of the unit.</param>
    /// <param name="Category">Category to count; its check is the only one switched on.</param>
    /// <returns>The number of issues of <paramref name="Category"/>.</returns>
    function CountIssues( const Source: string; Category: TIssueCategory ): Integer;
  public
    /// <summary>
    /// Proves a <c>raise EFoo.Create</c> after an unrelated assignment is not reported as that
    /// variable's creation without try/finally: the last assigned name used to survive the end of
    /// its statement, so the raise was blamed on it.
    /// </summary>
    [ Test ]
    procedure TestRaiseAfterAssignmentIsNotMissingTryFinally;
    /// <summary>
    /// Proves creations the owner frees elsewhere are not reported: a field ( <c>FList</c> ) and
    /// any qualified target ( <c>Self.Items</c> ) set in a constructor, and <c>Result</c> set in a factory.
    /// </summary>
    [ Test ]
    procedure TestOwnerHeldCreationsAreNotMissingTryFinally;
    /// <summary>
    /// Proves a LOCAL whose name looks like a field ( <c>FS: TFileStream</c>, and an inline
    /// <c>var FW := ...</c> ) is still reported when created with no try/finally: the field rule
    /// used to skip every F-name.
    /// </summary>
    [ Test ]
    procedure TestLocalWithFieldLikeNameIsReported;
    /// <summary>
    /// Proves fields and globals are not taken for locals: a <c>class var</c> and a
    /// <c>private var</c> of a class declared in the implementation section, and a unit-level
    /// <c>var</c> ( after an external routine, whose heading has no body ), were collected as locals, so a singleton's <c>FInstance := TFoo.Create</c>
    /// was reported as a creation without try/finally.
    /// </summary>
    [ Test ]
    procedure TestClassAndUnitVarsAreNotLocals;
    /// <summary>Control: a local created with no try/finally is still reported, once, on its line.</summary>
    [ Test ]
    procedure TestUnprotectedLocalCreationIsReported;
    /// <summary>
    /// Proves prose comments are not reported as commented-out code: "beginning" used to match
    /// <c>begin</c> and a DocInsight line's "function" the routine keyword, each scoring the
    /// default threshold alone.
    /// </summary>
    [ Test ]
    procedure TestProseCommentsAreNotCommentedCode;
    /// <summary>
    /// Proves the word <c>end</c> in prose with a <c>;</c> somewhere in it is not code: only the
    /// shape of code ( <c>end;</c>, <c>end else</c>, and <c>end.</c> only where the comment ends ) counts.
    /// </summary>
    [ Test ]
    procedure TestProseEndWithSemicolonIsNotCommentedCode;
    /// <summary>Control: comments holding real statements and declarations are still reported.</summary>
    [ Test ]
    procedure TestCodeInCommentsIsReported;
    /// <summary>
    /// Proves a handler that only cleans up and re-raises ( <c>except Log; raise; end</c> ) is not reported as a
    /// catch-all, while one that swallows the exception still is ( review 2026-12-10, parser Low #10 ).
    /// </summary>
    [ Test ]
    procedure TestLogAndReraiseIsNotCatchAll;
    /// <summary>
    /// Proves a negative whitelist entry ( <c>-7</c> ) matches a negative literal, which the lexer gives as two
    /// tokens, while a positive 7 and a subtraction <c>A - 7</c> are still reported ( review 2026-12-10, parser
    /// Low #10 ).
    /// </summary>
    [ Test ]
    procedure TestNegativeWhitelistEntryMatches;
    /// <summary>
    /// Proves a <c>try</c> protects only the object created just before it: in
    /// <c>A := TA.Create; B := TB.Create; try</c> A still leaks if TB.Create raises, so A is reported and B is not
    /// ( review 2026-12-10, parser Low #10 ).
    /// </summary>
    [ Test ]
    procedure TestTryProtectsOnlyTheLastCreation;
  end;

implementation

uses
  System.SysUtils;

const
  CRLF              = #13#10;

function TTestCodeQualityCore.CountIssues( const Source: string; Category: TIssueCategory ): Integer;
begin
  var Options       := Default( TCodeQualityOptions );
  Options.CommentCodeThreshold := TCodeQualityOptions.Defaults.CommentCodeThreshold;
  case Category of
    icCommentedCode: Options.CheckCommentedCode := True;
    icMissingTryFinally: Options.CheckMissingTryFinally := True;
  end;

  Result            := 0;
  for var Issue in AnalyzeCodeQuality( UTF8String( Source ), 'C:\p\Sample.pas', Options ) do
    if Issue.Category = Category then
      Inc( Result );
end;

procedure TTestCodeQualityCore.TestRaiseAfterAssignmentIsNotMissingTryFinally;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF + 'implementation' + CRLF +
    'procedure Check( X: Integer );' + CRLF +
    'var' + CRLF + '  Y: Integer;' + CRLF +
    'begin' + CRLF +
    '  Y := X + 1;' + CRLF +
    '  if Y > 5 then' + CRLF +
    '    raise Exception.Create( ''too big'' );' + CRLF +
    'end;' + CRLF + 'end.';

  Assert.AreEqual( 0, CountIssues( sUnit, icMissingTryFinally ), 'a raise is not an unprotected creation' );
end;

procedure TTestCodeQualityCore.TestOwnerHeldCreationsAreNotMissingTryFinally;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF + 'implementation' + CRLF +
    'constructor TThing.Create;' + CRLF +
    'begin' + CRLF +
    '  FList := TList.Create;' + CRLF +
    '  Self.Items := TStringList.Create;' + CRLF +
    'end;' + CRLF +
    'function MakeThing: TThing;' + CRLF +
    'begin' + CRLF +
    '  Result := TThing.Create;' + CRLF +
    'end;' + CRLF + 'end.';

  Assert.AreEqual( 0, CountIssues( sUnit, icMissingTryFinally ), 'fields and Result are owned elsewhere' );
end;

procedure TTestCodeQualityCore.TestLocalWithFieldLikeNameIsReported;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF + 'implementation' + CRLF +
    'procedure Save;' + CRLF +
    'var' + CRLF + '  FS: TFileStream;' + CRLF +
    'begin' + CRLF +
    '  FS := TFileStream.Create( ''a.txt'', fmCreate );' + CRLF +
    '  var FW := TStreamWriter.Create( FS );' + CRLF +
    '  FW.Write( ''x'' );' + CRLF +
    'end;' + CRLF +
    'procedure Load;' + CRLF +
    'begin' + CRLF +
    '  FData := TList.Create;' + CRLF +
    'end;' + CRLF + 'end.';

  var sNames        := '';
  for var Issue in AnalyzeCodeQuality( UTF8String( sUnit ), 'C:\p\Sample.pas', TCodeQualityOptions.Defaults ) do
    if Issue.Category = icMissingTryFinally then
      sNames        := sNames + Issue.CodePreview + ';';
  Assert.AreEqual( 'FS := ...Create;FW := ...Create;', sNames, False,
    'the locals are reported; FData, declared in no var section of Load, is taken as a field' );
end;

procedure TTestCodeQualityCore.TestClassAndUnitVarsAreNotLocals;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF + 'implementation' + CRLF +
    'type' + CRLF +
    '  TFoo = class' + CRLF +
    '  private' + CRLF +
    '    class var FInstance: TFoo;' + CRLF +
    '  private var' + CRLF +
    '    FItems: TList;' + CRLF +
    '  end;' + CRLF +
    'procedure Ext; external ''x.dll'';' + CRLF +
    'var' + CRLF +
    '  FCache: TList;' + CRLF +
    'procedure Setup;' + CRLF +
    'begin' + CRLF +
    '  TFoo.FInstance := nil;' + CRLF +
    '  FInstance := TFoo.Create;' + CRLF +
    '  FItems := TList.Create;' + CRLF +
    '  FCache := TList.Create;' + CRLF +
    'end;' + CRLF + 'end.';

  Assert.AreEqual( 0, CountIssues( sUnit, icMissingTryFinally ), 'class vars, fields and unit vars are freed by their owner' );

  // A method declared in a class body ( it has no body there ) must not leave the unit var that follows read as a local
  sUnit             := 'unit Sample;' + CRLF + 'interface' + CRLF + 'implementation' + CRLF +
    'type' + CRLF +
    '  TFoo = class' + CRLF +
    '    procedure M;' + CRLF +
    '  end;' + CRLF +
    'var' + CRLF +
    '  FCache: TList;' + CRLF +
    'procedure Setup;' + CRLF +
    'begin' + CRLF +
    '  FCache := TList.Create;' + CRLF +
    'end;' + CRLF + 'end.';
  Assert.AreEqual( 0, CountIssues( sUnit, icMissingTryFinally ), 'a unit var after a class with a method is not a local' );
end;

procedure TTestCodeQualityCore.TestUnprotectedLocalCreationIsReported;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF + 'implementation' + CRLF +
    'procedure Fill;' + CRLF +
    'var' + CRLF + '  L: TList;' + CRLF +
    'begin' + CRLF +
    '  L := TList.Create;' + CRLF +
    '  L.Add( nil );' + CRLF +
    'end;' + CRLF + 'end.';

  var aIssues       := AnalyzeCodeQuality( UTF8String( sUnit ), 'C:\p\Sample.pas', TCodeQualityOptions.Defaults );
  var iFound        := 0;
  for var Issue in aIssues do
    if Issue.Category = icMissingTryFinally then
    begin
      Inc( iFound );
      Assert.AreEqual( 8, Issue.Line, 'reported on the creation''s 1-based line' );
      Assert.StartsWith( 'L.Create', Issue.Description );
    end;
  Assert.AreEqual( 1, iFound, 'the unprotected local is reported once' );
end;

procedure TTestCodeQualityCore.TestProseCommentsAreNotCommentedCode;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF +
    '/// <summary>This function returns the number of items in the list.</summary>' + CRLF +
    '/// <param name="List">The list whose items are counted.</param>' + CRLF +
    'function CountOf( List: TObject ): Integer;' + CRLF +
    'implementation' + CRLF +
    'function CountOf( List: TObject ): Integer;' + CRLF +
    'begin' + CRLF +
    '  // Reset to the beginning of the list' + CRLF +
    '  // Reset to the beginning; then count' + CRLF +
    '  /// <code>X := 1</code>' + CRLF +
    '  Result := 0;' + CRLF +
    '  { This procedure is called by the timer: it must be quick. }' + CRLF +
    'end;' + CRLF + 'end.';

  Assert.AreEqual( 0, CountIssues( sUnit, icCommentedCode ), 'prose and DocInsight are not code' );
end;

procedure TTestCodeQualityCore.TestProseEndWithSemicolonIsNotCommentedCode;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF + 'implementation' + CRLF +
    'procedure Run;' + CRLF +
    'begin' + CRLF +
    '  // That covers the end case; see Run' + CRLF +
    'end;' + CRLF +
    'procedure Walk;' + CRLF +
    'begin' + CRLF +
    '  // Reads to the end.  Then call Foo;' + CRLF +
    'end;' + CRLF + 'end.';

  Assert.AreEqual( 0, CountIssues( sUnit, icCommentedCode ), 'the word end in prose is not code' );
end;

procedure TTestCodeQualityCore.TestCodeInCommentsIsReported;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF + 'implementation' + CRLF +
    'procedure Run;' + CRLF +
    'begin' + CRLF +
    '  // Total := Total + 1;' + CRLF +
    '  { if Done then' + CRLF + '      Exit; }' + CRLF +
    '  // procedure OldRun;' + CRLF +
    '  (* begin' + CRLF + '    Run;' + CRLF + '  end; *)' + CRLF +
    'end;' + CRLF + 'end.';

  Assert.AreEqual( 4, CountIssues( sUnit, icCommentedCode ), 'each commented-out statement is reported' );
end;

procedure TTestCodeQualityCore.TestLogAndReraiseIsNotCatchAll;
const
  CHead             = 'unit Sample;' + CRLF + 'interface' + CRLF + 'implementation' + CRLF + 'procedure Run;' + CRLF +
    'begin' + CRLF + '  try' + CRLF + '    Work;' + CRLF + '  except' + CRLF;
  CTail             = '  end;' + CRLF + 'end;' + CRLF + 'end.';
begin
  var Options       := Default( TCodeQualityOptions );
  Options.CheckCatchAllException := True;
  var iCount        := 0;
  for var Issue in AnalyzeCodeQuality( UTF8String( CHead + '    Log;' + CRLF + '    raise;' + CRLF + CTail ), 'C:\p\Sample.pas',
    Options ) do
    if Issue.Category = icCatchAllException then
      Inc( iCount );
  Assert.AreEqual( 0, iCount, 'log and re-raise' );
  iCount            := 0;
  for var Issue in AnalyzeCodeQuality( UTF8String( CHead + '    Log;' + CRLF + '    raise' + CRLF + CTail ), 'C:\p\Sample.pas',
    Options ) do
    if Issue.Category = icCatchAllException then
      Inc( iCount );
  Assert.AreEqual( 0, iCount, 'a re-raise without its semicolon' );
  iCount            := 0;
  for var Issue in AnalyzeCodeQuality( UTF8String( CHead + '    Log;' + CRLF + CTail ), 'C:\p\Sample.pas', Options ) do
    if Issue.Category = icCatchAllException then
      Inc( iCount );
  Assert.AreEqual( 1, iCount, 'a handler that swallows' );
  iCount            := 0;
  for var Issue in AnalyzeCodeQuality( UTF8String( CHead + '    if not Handled then' + CRLF + '      raise;' + CRLF + CTail ),
    'C:\p\Sample.pas', Options ) do
    if Issue.Category = icCatchAllException then
      Inc( iCount );
  Assert.AreEqual( 1, iCount, 'a conditional re-raise still swallows on the other path' );
end;

procedure TTestCodeQualityCore.TestNegativeWhitelistEntryMatches;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF + 'implementation' + CRLF + 'procedure Run;' + CRLF +
    'begin' + CRLF +
    '  X := -7;' + CRLF + // line 6: whitelisted
    '  Y := 7;' + CRLF + // line 7: reported
    '  Z := A - 7;' + CRLF + // line 8: a subtraction, reported
    '  W := ( -7 );' + CRLF + // line 9: whitelisted
    '  V := P^ - 7;' + CRLF + // line 10: a subtraction after a dereference, reported
    '  U := A { c } - 7;' + CRLF + // line 11: a comment between does not make it negative, reported
    'end;' + CRLF + 'end.';
  var Options       := Default( TCodeQualityOptions );
  Options.CheckMagicNumbers := True;
  Options.MagicNumberWhitelist := [ '-7' ];
  var sLines        := '';
  for var Issue in AnalyzeCodeQuality( UTF8String( sUnit ), 'C:\p\Sample.pas', Options ) do
    if Issue.Category = icMagicNumber then
      sLines        := sLines + IntToStr( Issue.Line ) + ';';
  Assert.AreEqual( '7;8;10;11;', sLines );
end;

procedure TTestCodeQualityCore.TestTryProtectsOnlyTheLastCreation;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF + 'implementation' + CRLF + 'procedure Run;' + CRLF +
    'var' + CRLF + '  A, B: TList;' + CRLF +
    'begin' + CRLF +
    '  A := TList.Create;' + CRLF + // line 8
    '  B := TList.Create;' + CRLF +
    '  try' + CRLF +
    '    A.Add( B );' + CRLF +
    '  finally' + CRLF +
    '    B.Free;' + CRLF +
    '    A.Free;' + CRLF +
    '  end;' + CRLF +
    'end;' + CRLF + 'end.';
  var sFound        := '';
  for var Issue in AnalyzeCodeQuality( UTF8String( sUnit ), 'C:\p\Sample.pas', TCodeQualityOptions.Defaults ) do
    if Issue.Category = icMissingTryFinally then
      sFound        := sFound + IntToStr( Issue.Line ) + ':' + Issue.Description + ';';
  Assert.AreEqual( '8:A.Create without try/finally/Free protection;', sFound );

  // Both branches of a conditional creation are protected by the try; an owned component needs none.
  sUnit             := 'unit Sample;' + CRLF + 'interface' + CRLF + 'implementation' + CRLF + 'procedure TForm1.Run;' + CRLF +
    'var' + CRLF + '  A, L: TList;' + CRLF + '  Btn: TButton;' + CRLF +
    'begin' + CRLF +
    '  Btn := TButton.Create( Self );' + CRLF +
    '  if X then' + CRLF + '    A := TList.Create' + CRLF + '  else' + CRLF + '    A := TObjectList.Create;' + CRLF +
    '  try' + CRLF + '    A.Add( Btn );' + CRLF + '  finally' + CRLF + '    A.Free;' + CRLF + '  end;' + CRLF +
    'end;' + CRLF + 'end.';
  sFound            := '';
  for var Issue in AnalyzeCodeQuality( UTF8String( sUnit ), 'C:\p\Sample.pas', TCodeQualityOptions.Defaults ) do
    if Issue.Category = icMissingTryFinally then
      sFound        := sFound + IntToStr( Issue.Line ) + ':' + Issue.Description + ';';
  Assert.AreEqual( '', sFound, 'conditional creation and an owned component' );
end;

initialization
  TDUnitX.RegisterTestFixture( TTestCodeQualityCore );

end.
