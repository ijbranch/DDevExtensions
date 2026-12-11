unit TestCodeStyleCoreDUnitX;

/// <summary>
/// DUnitX fixture for <c>CodeStyleCore</c>, the analysis core of the Code Style Checker.  Each case
/// feeds a small unit through <c>CheckStyleSource</c> with the checks under test switched on and
/// counts the violations of one rule.  Most cases prove correct code is NOT reported, each with a
/// control proving the rule still fires on the defect it exists for.
/// </summary>

interface

uses
  DUnitX.TestFramework, CodeStyleCore;

type
  /// <summary>DUnitX test fixture for the Code Style Checker's analysis core.</summary>
  [ TestFixture ]
  TTestCodeStyleCore = class
  private
    /// <summary>Checks a unit and counts the violations of one rule.</summary>
    /// <param name="Source">Text of the unit.</param>
    /// <param name="Options">Checks to run.</param>
    /// <param name="Rule">Rule name to count, such as <c>DeepNesting</c>.</param>
    /// <returns>The number of violations of <paramref name="Rule"/>.</returns>
    function CountRule( const Source: string; const Options: TStyleCheckOptions; const Rule: string ): Integer;
    /// <summary>Returns the defaults with the anti-pattern checks switched on.</summary>
    /// <returns>Options for the anti-pattern cases.</returns>
    function AntiPatternOptions: TStyleCheckOptions;
    /// <summary>Returns options with only the field and variable prefix checks on, and a few type rules.</summary>
    /// <returns>Options for the field-rule cases: String=s, Integer=i, Boolean=l.</returns>
    function PrefixOptions: TStyleCheckOptions;
  public
    /// <summary>
    /// Proves single-statement <c>if</c>s in sequence do not add up to "deep nesting": the depth
    /// rose on every <c>if</c> and fell only on <c>end</c>, so five of them anywhere in a unit made
    /// every later <c>if</c> a violation.
    /// </summary>
    [ Test ]
    procedure TestSequentialIfsAreNotDeepNesting;
    /// <summary>Control: control statements really nested past the limit are reported, once per level past it.</summary>
    [ Test ]
    procedure TestTrulyNestedIfsAreDeepNesting;
    /// <summary>
    /// Proves an <c>if .. else if .. else if</c> chain is one level, not one more per <c>else if</c>:
    /// <c>else</c> kept its <c>if</c> open, so a chain inside a <c>for</c> reached DeepNesting.
    /// </summary>
    [ Test ]
    procedure TestElseIfChainIsOneLevel;
    /// <summary>
    /// Proves a <c>begin</c> in both branches of an <c>$IFDEF</c> ( both are lexed ) does not stop
    /// LongMethod for the rest of the unit, and that each routine body is reported under its own
    /// name: an outer routine whose nested routine closed first used to be reported with no name,
    /// as was a program's main block.
    /// </summary>
    [ Test ]
    procedure TestLongMethodAfterIfdefBeginsAndNestedRoutine;
    /// <summary>
    /// Proves the violations come back in file order ( line, then column ) although the naming
    /// checks and the statement checks run as separate passes.
    /// </summary>
    [ Test ]
    procedure TestViolationsAreInFileOrder;
    /// <summary>
    /// Proves a <c>case</c> left open in the initialization section by both branches of an
    /// <c>$IFDEF</c> does not add a nesting level to the finalization section: each section starts
    /// with no code open.
    /// </summary>
    [ Test ]
    procedure TestSectionStartsWithNothingOpen;
    /// <summary>
    /// Proves two <c>with</c> statements one after the other are not "nested with": the with depth
    /// fell only on <c>end</c>, so <c>with A do Foo;</c> made the next <c>with</c> nested.
    /// </summary>
    [ Test ]
    procedure TestSequentialWithsAreNotNested;
    /// <summary>Control: a <c>with</c> inside another <c>with</c>'s statement is reported.</summary>
    [ Test ]
    procedure TestWithInsideWithIsNested;
    /// <summary>
    /// Proves a long routine is reported in a unit that declares a class: every <c>end</c>, the
    /// class's and a try's included, lowered the begin/end depth, so it never returned to zero and
    /// LongMethod never fired in a normal unit.  The short routine beside it is not reported.
    /// </summary>
    [ Test ]
    procedure TestLongMethodIsReportedInUnitWithClass;
    /// <summary>
    /// Proves each parameter list is counted on its own, and by parameter names: the count never reset ( the list's
    /// closing bracket had already lowered the depth when the check ran ), so it ran on across the unit into figures
    /// like "491 parameters", and <c>A, B: Integer</c> counted once.  Two short lists, then one of seven names
    /// ( six colons ) with a limit of six, give exactly one finding, of seven.
    /// </summary>
    [ Test ]
    procedure TestEachParameterListIsCountedOnItsOwn;
    /// <summary>
    /// Proves the parameter-list pass reads only headings: an anonymous method with no parameters took the next
    /// identifier as its name and counted a CALL's arguments ( "Log has 7 parameters" ), a generic constraint's colon
    /// ( <c>Foo&lt;T: class&gt;</c> ) ended the heading so the routine was never counted, and a <c>class operator</c>
    /// was never looked at.
    /// </summary>
    [ Test ]
    procedure TestParameterListsOfHeadingsOnly;
    /// <summary>Proves a property in a protected section is not reported as a field without F.</summary>
    [ Test ]
    procedure TestPropertyIsNotAField;
    /// <summary>
    /// Proves an attribute before a field ( <c>[Weak]</c> ) and an indexed property do not stop
    /// the checks after them: a field without F after both is still reported, once.
    /// </summary>
    [ Test ]
    procedure TestAttributeAndIndexedPropertyDoNotHideLaterFields;
    /// <summary>
    /// Proves an enumeration type does not switch the type checks off for the declarations after
    /// it ( the look-ahead used to leave the parenthesis depth at -1 ), and that an exception
    /// class ( <c>EOops = class( Exception )</c> ) is not told to start with T.
    /// </summary>
    [ Test ]
    procedure TestEnumerationDoesNotHideLaterDeclarations;
    /// <summary>
    /// Proves a field typed <c>string</c> is checked: the lexer reads <c>string</c> as a keyword,
    /// so the type name came out empty and the field was skipped by the F rule and by the
    /// <c>String=s</c> variable rule.
    /// </summary>
    [ Test ]
    procedure TestStringFieldAndVariableAreChecked;
    /// <summary>
    /// Proves a lowercase prefix rule is case-sensitive: <c>Item: Integer</c> used to pass the
    /// <c>i</c> rule and <c>LastName: Boolean</c> the <c>l</c> rule.  <c>iCount</c> and <c>lDone</c> pass.
    /// </summary>
    [ Test ]
    procedure TestLowercasePrefixIsCaseSensitive;
    /// <summary>
    /// Proves names the lexer reads as directive words ( <c>Name</c>, <c>Index</c>, <c>Default</c> )
    /// are checked like any other field name, and that a field after a parameterless method
    /// declaration is still checked.
    /// </summary>
    [ Test ]
    procedure TestDirectiveWordFieldNamesAreChecked;
    /// <summary>
    /// Proves units already written with their scope ( <c>System.SysUtils</c> ) are not reported:
    /// the part after the dot was looked up again as an unscoped name.
    /// </summary>
    [ Test ]
    procedure TestScopedUnitNamesAreNotReported;
    /// <summary>
    /// Control: unscoped names are reported with the right scoped name, a dotted unscoped name
    /// ( <c>Generics.Collections</c> ) included.
    /// </summary>
    [ Test ]
    procedure TestUnscopedUnitNamesAreReported;
    /// <summary>
    /// Proves the rule editor's conflict warning names only a shorter pattern listed before a longer one it starts
    /// ( the first matching rule wins ), ignoring case, and not the harmless reverse order ( review 2026-12-10, parser
    /// Low #14 ).
    /// </summary>
    [ Test ]
    procedure TestTypePatternConflictsNeedTheShorterFirst;
  end;

implementation

uses
  System.SysUtils;

const
  CRLF              = #13#10;

function TTestCodeStyleCore.CountRule( const Source: string; const Options: TStyleCheckOptions;
  const Rule: string ): Integer;
begin
  Result            := 0;
  for var Violation in CheckStyleSource( 'C:\p\Sample.pas', UTF8String( Source ), Options ) do
    if Violation.Rule = Rule then
      Inc( Result );
end;

function TTestCodeStyleCore.AntiPatternOptions: TStyleCheckOptions;
begin
  Result            := TStyleCheckOptions.Defaults;
  Result.CheckAntiPatterns := True;
end;

function TTestCodeStyleCore.PrefixOptions: TStyleCheckOptions;
begin
  Result            := Default( TStyleCheckOptions );
  Result.CheckFields := True;
  Result.CheckVariablePrefixes := True;
  Result.UseTypePrefixRules := True;
  SetLength( Result.TypePrefixRules, 3 );
  Result.TypePrefixRules[ 0 ].TypePattern := 'String';
  Result.TypePrefixRules[ 0 ].Prefix := 's';
  Result.TypePrefixRules[ 0 ].Enabled := True;
  Result.TypePrefixRules[ 1 ].TypePattern := 'Integer';
  Result.TypePrefixRules[ 1 ].Prefix := 'i';
  Result.TypePrefixRules[ 1 ].Enabled := True;
  Result.TypePrefixRules[ 2 ].TypePattern := 'Boolean';
  Result.TypePrefixRules[ 2 ].Prefix := 'l';
  Result.TypePrefixRules[ 2 ].Enabled := True;
end;

procedure TTestCodeStyleCore.TestSequentialIfsAreNotDeepNesting;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF + 'implementation' + CRLF +
    'procedure Run( A: Integer );' + CRLF +
    'begin' + CRLF +
    '  if A = 1 then Exit;' + CRLF +
    '  if A = 2 then Exit;' + CRLF +
    '  for var I := 1 to A do Beep;' + CRLF +
    '  while A > 9 do Dec( A );' + CRLF +
    '  if A = 3 then Exit;' + CRLF +
    '  if A = 4 then Exit;' + CRLF +
    '  if A = 5 then Exit;' + CRLF +
    '  if A = 6 then Exit else Beep;' + CRLF +
    'end;' + CRLF + 'end.';

  Assert.AreEqual( 0, CountRule( sUnit, AntiPatternOptions, 'DeepNesting' ), 'statements in sequence are not nested' );
end;

procedure TTestCodeStyleCore.TestTrulyNestedIfsAreDeepNesting;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF + 'implementation' + CRLF +
    'procedure Run( A: Integer );' + CRLF +
    'begin' + CRLF +
    '  if A > 1 then' + CRLF +
    '    for var I := 1 to A do' + CRLF +
    '    begin' + CRLF +
    '      while A > 2 do' + CRLF +
    '        if A > 3 then' + CRLF +
    '          if A > 4 then' + CRLF +
    '            Dec( A );' + CRLF +
    '    end;' + CRLF +
    '  if A = 0 then Exit;' + CRLF +
    'end;' + CRLF + 'end.';

  Assert.AreEqual( 1, CountRule( sUnit, AntiPatternOptions, 'DeepNesting' ), 'only the fifth level is past a limit of 4' );
end;

procedure TTestCodeStyleCore.TestElseIfChainIsOneLevel;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF + 'implementation' + CRLF +
    'procedure Run( A: Integer );' + CRLF +
    'begin' + CRLF +
    '  for var I := 1 to A do' + CRLF +
    '    if A = 1 then Beep' + CRLF +
    '    else if A = 2 then Beep' + CRLF +
    '    else if A = 3 then Beep' + CRLF +
    '    else if A = 4 then Beep' + CRLF +
    '    else if A = 5 then Beep' + CRLF +
    '    else Beep;' + CRLF +
    'end;' + CRLF + 'end.';

  Assert.AreEqual( 0, CountRule( sUnit, AntiPatternOptions, 'DeepNesting' ), 'an else-if chain is two levels deep here' );
end;

procedure TTestCodeStyleCore.TestLongMethodAfterIfdefBeginsAndNestedRoutine;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF + 'implementation' + CRLF +
    'procedure First;' + CRLF +
    '{$IFDEF A}' + CRLF + 'begin' + CRLF + '{$ELSE}' + CRLF + 'begin' + CRLF + '{$ENDIF}' + CRLF +
    '  Beep;' + CRLF +
    'end;' + CRLF +
    'procedure Outer;' + CRLF +
    '  procedure Inner;' + CRLF +
    '  begin' + CRLF +
    '  end;' + CRLF +
    'begin' + CRLF +
    '  Beep;' + CRLF +
    '  Beep;' + CRLF +
    '  Beep;' + CRLF +
    '  Beep;' + CRLF +
    '  Beep;' + CRLF +
    'end;' + CRLF + 'end.';

  var Options       := AntiPatternOptions;
  Options.MaxMethodLines := 5;
  var sFound        := '';
  for var Violation in CheckStyleSource( 'C:\p\Sample.pas', UTF8String( sUnit ), Options ) do
    if Violation.Rule = 'LongMethod' then
      sFound        := sFound + Violation.Actual + ';';
  Assert.AreEqual( 'Outer is 7 lines;', sFound, False, 'Outer is reported, under its own name' );

  // A program's main block has a label of its own.
  var sProgram      := 'program Sample;' + CRLF + 'procedure Run;' + CRLF + 'begin' + CRLF + 'end;' + CRLF +
    'begin' + CRLF + '  Run;' + CRLF + '  Run;' + CRLF + '  Run;' + CRLF + '  Run;' + CRLF + '  Run;' + CRLF + 'end.';
  sFound            := '';
  for var Violation in CheckStyleSource( 'C:\p\Sample.dpr', UTF8String( sProgram ), Options ) do
    if Violation.Rule = 'LongMethod' then
      sFound        := sFound + Violation.Actual + ';';
  Assert.AreEqual( 'main block is 7 lines;', sFound, False, 'the main block is named' );

  // Headings with no body of their own ( a class's methods, an external routine, a procedural
  // type ) do not lend their name to the main block.
  for var sDeclarations in [
    'type' + CRLF + '  TFoo = class' + CRLF + '    procedure A;' + CRLF + '    procedure B;' + CRLF + '  end;',
    'type' + CRLF + '  TProc = procedure( X: Integer );',
    'procedure Ext; external ''x.dll'';',
    'procedure Fwd; forward;' ] do
  begin
    sProgram        := 'program Sample;' + CRLF + sDeclarations + CRLF +
      'begin' + CRLF + '  Run;' + CRLF + '  Run;' + CRLF + '  Run;' + CRLF + '  Run;' + CRLF + '  Run;' + CRLF + 'end.';
    sFound          := '';
    for var Violation in CheckStyleSource( 'C:\p\Sample.dpr', UTF8String( sProgram ), Options ) do
      if Violation.Rule = 'LongMethod' then
        sFound      := sFound + Violation.Actual + ';';
    Assert.AreEqual( 'main block is 7 lines;', sFound, False, 'after: ' + sDeclarations );
  end;
end;

procedure TTestCodeStyleCore.TestSectionStartsWithNothingOpen;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF + 'implementation' + CRLF +
    'initialization' + CRLF +
    '{$IFDEF X}' + CRLF + '  case A of' + CRLF + '{$ELSE}' + CRLF + '  case A + 1 of' + CRLF + '{$ENDIF}' + CRLF +
    '    1: Beep;' + CRLF +
    '  end;' + CRLF +
    'finalization' + CRLF +
    '  if A then if B then Beep;' + CRLF +
    'end.';

  var Options       := AntiPatternOptions;
  Options.MaxNestingDepth := 2;
  Assert.AreEqual( 0, CountRule( sUnit, Options, 'DeepNesting' ), 'two ifs are two levels' );
end;

procedure TTestCodeStyleCore.TestViolationsAreInFileOrder;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF +
    'type' + CRLF +
    '  TThing = class' + CRLF +
    '  private' + CRLF +
    '    Count: Integer;' + CRLF +
    '  end;' + CRLF +
    'implementation' + CRLF +
    'procedure Run;' + CRLF +
    'begin' + CRLF +
    '  with A do with B do Foo;' + CRLF +
    'end;' + CRLF +
    'type' + CRLF +
    '  TOther = class' + CRLF +
    '  private' + CRLF +
    '    Size: Integer;' + CRLF +
    '  end;' + CRLF +
    'end.';

  var Options       := AntiPatternOptions;
  var sOrder        := '';
  for var Violation in CheckStyleSource( 'C:\p\Sample.pas', UTF8String( sUnit ), Options ) do
    sOrder          := sOrder + IntToStr( Violation.Line ) + ' ' + Violation.Rule + ';';
  Assert.AreEqual( '6 FieldPrefix;11 NestedWith;16 FieldPrefix;', sOrder, False );
end;

procedure TTestCodeStyleCore.TestSequentialWithsAreNotNested;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF + 'implementation' + CRLF +
    'procedure Run;' + CRLF +
    'begin' + CRLF +
    '  with A do Foo;' + CRLF +
    '  with B do Bar;' + CRLF +
    'end;' + CRLF + 'end.';

  Assert.AreEqual( 0, CountRule( sUnit, AntiPatternOptions, 'NestedWith' ), 'withs in sequence are not nested' );
end;

procedure TTestCodeStyleCore.TestWithInsideWithIsNested;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF + 'implementation' + CRLF +
    'procedure Run;' + CRLF +
    'begin' + CRLF +
    '  with A do' + CRLF +
    '  begin' + CRLF +
    '    Foo;' + CRLF +
    '    with B do Bar;' + CRLF +
    '  end;' + CRLF +
    '  with C do Baz;' + CRLF +
    'end;' + CRLF + 'end.';

  Assert.AreEqual( 1, CountRule( sUnit, AntiPatternOptions, 'NestedWith' ), 'only the with inside A''s block is nested' );
end;

procedure TTestCodeStyleCore.TestLongMethodIsReportedInUnitWithClass;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF +
    'type' + CRLF +
    '  TThing = class' + CRLF +
    '    procedure Long;' + CRLF +
    '    procedure Short;' + CRLF +
    '  end;' + CRLF +
    '  TPoint2 = record X, Y: Integer; end;' + CRLF +
    'implementation' + CRLF +
    'procedure TThing.Long;' + CRLF +
    'begin' + CRLF +
    '  try' + CRLF +
    '    case X of' + CRLF +
    '      1: Beep;' + CRLF +
    '    end;' + CRLF +
    '  finally' + CRLF +
    '    Beep;' + CRLF +
    '  end;' + CRLF +
    'end;' + CRLF +
    'procedure TThing.Short;' + CRLF +
    'begin' + CRLF +
    '  Beep;' + CRLF +
    'end;' + CRLF + 'end.';

  var Options       := AntiPatternOptions;
  Options.MaxMethodLines := 5;
  var iFound        := 0;
  for var Violation in CheckStyleSource( 'C:\p\Sample.pas', UTF8String( sUnit ), Options ) do
    if Violation.Rule = 'LongMethod' then
    begin
      Inc( iFound );
      Assert.AreEqual( 11, Violation.Line, 'reported at the body''s begin' );
      Assert.Contains( Violation.Actual, 'is 9 lines' );
    end;
  Assert.AreEqual( 1, iFound, 'the long routine, and only it, is reported' );
end;

procedure TTestCodeStyleCore.TestPropertyIsNotAField;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF +
    'type' + CRLF +
    '  TThing = class' + CRLF +
    '  private' + CRLF +
    '    FCount: Integer;' + CRLF +
    '  protected' + CRLF +
    '    property Count: Integer read FCount;' + CRLF +
    '    property Size: Integer read FCount write FCount;' + CRLF +
    '  end;' + CRLF +
    'implementation' + CRLF + 'end.';

  var Options       := Default( TStyleCheckOptions );
  Options.CheckFields := True;
  Assert.AreEqual( 0, CountRule( sUnit, Options, 'FieldPrefix' ), 'a property is not a field' );
end;

procedure TTestCodeStyleCore.TestAttributeAndIndexedPropertyDoNotHideLaterFields;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF +
    'type' + CRLF +
    '  TThing = class' + CRLF +
    '  private' + CRLF +
    '    [Weak] FOwner: TObject;' + CRLF +
    '    function GetItem( Index: Integer ): string;' + CRLF +
    '  protected' + CRLF +
    '    property Items[ Index: Integer; const Name: string ]: string read GetItem; default;' + CRLF +
    '    Count: Integer;' + CRLF +
    '  end;' + CRLF +
    'implementation' + CRLF + 'end.';

  var Options       := Default( TStyleCheckOptions );
  Options.CheckFields := True;
  Assert.AreEqual( 1, CountRule( sUnit, Options, 'FieldPrefix' ), 'only Count lacks F' );
end;

procedure TTestCodeStyleCore.TestEnumerationDoesNotHideLaterDeclarations;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF +
    'type' + CRLF +
    '  TKind = ( kOne, kTwo = High( Byte ) );' + CRLF +
    '  EOops = class( Exception );' + CRLF +
    '  Widget = class' + CRLF +
    '  private' + CRLF +
    '    Count: Integer;' + CRLF +
    '  end;' + CRLF +
    'implementation' + CRLF + 'end.';

  var Options       := Default( TStyleCheckOptions );
  Options.CheckFields := True;
  Options.CheckTypes := True;
  Assert.AreEqual( 1, CountRule( sUnit, Options, 'FieldPrefix' ), 'Count after the enumeration is checked' );
  var sNames        := '';
  for var Violation in CheckStyleSource( 'C:\p\Sample.pas', UTF8String( sUnit ), Options ) do
    if Violation.Rule = 'TypePrefix' then
      sNames        := sNames + Violation.Actual + ';';
  Assert.AreEqual( 'Widget;', sNames, False, 'Widget lacks T; EOops is an exception class' );
end;

procedure TTestCodeStyleCore.TestStringFieldAndVariableAreChecked;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF +
    'type' + CRLF +
    '  TThing = class' + CRLF +
    '  private' + CRLF +
    '    Caption: string;' + CRLF +
    '  end;' + CRLF +
    'implementation' + CRLF +
    'var' + CRLF +
    '  Title: string;' + CRLF +
    '  sName: string;' + CRLF +
    'end.';

  var Options       := Default( TStyleCheckOptions );
  Options.CheckFields := True;
  Assert.AreEqual( 1, CountRule( sUnit, Options, 'FieldPrefix' ), 'a string field without F is reported' );
  Assert.AreEqual( 1, CountRule( sUnit, PrefixOptions, 'VariablePrefix' ), 'the String=s rule reports Title only' );
end;

procedure TTestCodeStyleCore.TestLowercasePrefixIsCaseSensitive;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF + 'implementation' + CRLF +
    'var' + CRLF +
    '  Item: Integer;' + CRLF +
    '  LastName: Boolean;' + CRLF +
    '  iCount: Integer;' + CRLF +
    '  lDone: Boolean;' + CRLF +
    'end.';

  Assert.AreEqual( 2, CountRule( sUnit, PrefixOptions, 'VariablePrefix' ), 'Item and LastName lack the lowercase prefix' );
end;

procedure TTestCodeStyleCore.TestDirectiveWordFieldNamesAreChecked;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF +
    'type' + CRLF +
    '  TThing = class' + CRLF +
    '  strict private' + CRLF +
    '    Name: Integer;' + CRLF +
    '    Index: Integer;' + CRLF +
    '    FOk: Integer;' + CRLF +
    '  protected' + CRLF +
    '    procedure Refresh;' + CRLF +
    '    Default: Integer;' + CRLF +
    '    procedure Read; virtual;' + CRLF +
    '    Count: Integer;' + CRLF +
    '  end;' + CRLF +
    'implementation' + CRLF + 'end.';

  var Options       := Default( TStyleCheckOptions );
  Options.CheckFields := True;
  Assert.AreEqual( 4, CountRule( sUnit, Options, 'FieldPrefix' ), 'Name, Index, Default and Count lack F' );
end;

procedure TTestCodeStyleCore.TestEachParameterListIsCountedOnItsOwn;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF +
    'procedure P1( A: Integer; B: Integer; C: Integer; D: Integer );' + CRLF +
    'procedure P2( A: Integer; B: Integer; C: Integer; D: Integer );' + CRLF +
    'function P3( A, B: Integer; C: string; D: Boolean; E: Integer; F: Integer; G: Integer ): Integer;' + CRLF +
    'type' + CRLF + '  TFoo = class' + CRLF +
    '    procedure M( out A: Integer; const [ Ref ] B: Integer; var C, D, E, F: Integer );' + CRLF +
    '  end;' + CRLF +
    '  TProc = procedure( A, B, C, D, E, F, G: Integer ) of object;' + CRLF +
    'implementation' + CRLF +
    'function P3( A, B: Integer; C: string; D: Boolean; E: Integer; F: Integer; G: Integer ): Integer;' + CRLF +
    'begin Result := 0; end;' + CRLF +
    'procedure TFoo.M( out A: Integer; const [ Ref ] B: Integer; var C, D, E, F, G: Integer );' + CRLF +
    'begin end;' + CRLF +
    'end.';

  var Options       := AntiPatternOptions;
  Options.MaxParameters := 6;
  var sFound        := '';
  for var Violation in CheckStyleSource( 'C:\p\Sample.pas', UTF8String( sUnit ), Options ) do
    if Violation.Rule = 'LongParamList' then
      sFound        := sFound + IntToStr( Violation.Line ) + ':' + Violation.Actual + ';';
  Assert.AreEqual( '5:7 parameters;', sFound,
    'only P3''s declaration, on line 5: M has six ( out and [ Ref ] are not names ), a procedural type, the repeated ' +
    'P3 heading and the method body are not counted' );
end;

procedure TTestCodeStyleCore.TestParameterListsOfHeadingsOnly;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF +
    'function Foo<T: class>( A, B, C, D, E, F, G: Integer ): Integer;' + CRLF +
    'type' + CRLF + '  TRec = record' + CRLF +
    '    class operator Add( A, B, C, D, E, F, G: TRec ): TRec;' + CRLF +
    '  end;' + CRLF +
    'implementation' + CRLF +
    'procedure Run;' + CRLF +
    'begin' + CRLF +
    '  TThread.Queue( nil, procedure begin Log( A, B, C, D, E, F, G ); end );' + CRLF +
    'end;' + CRLF +
    'end.';

  var Options       := AntiPatternOptions;
  Options.MaxParameters := 6;
  var sFound        := '';
  for var Violation in CheckStyleSource( 'C:\p\Sample.pas', UTF8String( sUnit ), Options ) do
    if Violation.Rule = 'LongParamList' then
      sFound        := sFound + IntToStr( Violation.Line ) + ':' + Violation.Actual + ';';
  Assert.AreEqual( '3:7 parameters;6:7 parameters;', sFound,
    'Foo ( line 3 ) and the operator ( line 6 ) have seven; the call inside the anonymous method is not a heading' );
end;

procedure TTestCodeStyleCore.TestScopedUnitNamesAreNotReported;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF +
    'uses' + CRLF + '  System.SysUtils, Vcl.Forms, System.Generics.Collections, Web.HTTPApp;' + CRLF +
    'implementation' + CRLF +
    'uses' + CRLF + '  Winapi.Windows {$IFDEF X}, Data.DB{$ENDIF};' + CRLF +
    'end.';

  var Options       := Default( TStyleCheckOptions );
  Options.CheckUnitScopeNames := True;
  Assert.AreEqual( 0, CountRule( sUnit, Options, 'UnitScopePrefix' ), 'scoped names are already right' );
end;

procedure TTestCodeStyleCore.TestUnscopedUnitNamesAreReported;
begin
  var sUnit         := 'unit Sample;' + CRLF + 'interface' + CRLF +
    'uses' + CRLF + '  SysUtils, Generics.Collections, HTTPApp, MyOwnUnit in ''MyOwnUnit.pas'', Forms;' + CRLF +
    'implementation' + CRLF + 'end.';

  var Options       := Default( TStyleCheckOptions );
  Options.CheckUnitScopeNames := True;
  var sExpected     := '';
  for var Violation in CheckStyleSource( 'C:\p\Sample.pas', UTF8String( sUnit ), Options ) do
    if Violation.Rule = 'UnitScopePrefix' then
    begin
      sExpected     := sExpected + Violation.Actual + '=' + Violation.Expected + ';';
      // The list's category filter compares this value ( review 2026-12-10, parser Low #7 ).
      Assert.AreEqual( 'NamingConvention', Violation.Category, 'the category the filter matches' );
    end;
  Assert.AreEqual( 'SysUtils=System.SysUtils;Generics.Collections=System.Generics.Collections;' +
    'HTTPApp=Web.HTTPApp;Forms=Vcl.Forms;', sExpected, False );
end;

procedure TTestCodeStyleCore.TestTypePatternConflictsNeedTheShorterFirst;
begin
  Assert.AreEqual( 'TList -> TListView', string.Join( ';', TypePatternConflicts( [ 'TList', 'TObject', 'TListView' ] ) ) );
  Assert.AreEqual( '', string.Join( ';', TypePatternConflicts( [ 'TListView', 'TList' ] ) ), 'longer first is harmless' );
  Assert.AreEqual( 'tlist -> TListView', string.Join( ';', TypePatternConflicts( [ 'tlist', 'TListView' ] ) ), 'any case' );
  Assert.AreEqual( '', string.Join( ';', TypePatternConflicts( [ 'TList', 'TLIST' ] ) ), 'same length is no conflict' );
end;

initialization
  TDUnitX.RegisterTestFixture( TTestCodeStyleCore );

end.
