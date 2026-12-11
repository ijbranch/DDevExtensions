{******************************************************************************}
{*                                                                            *}
{* DDevExtensions                                                             *}
{*                                                                            *}
{* (C) 2006-2011 Andreas Hausladen                                            *}
{* (C) 2026 Ian Branch, Claude Code                                           *}
{*                                                                            *}
{******************************************************************************}

unit CodeStyleCore;

/// <summary>
/// Analysis core of the Code Style Checker: lexes one Pascal unit and reports naming-convention
/// violations ( T/I/F/E/P prefixes, parameter and variable prefix rules, missing unit-scope prefixes )
/// and the opt-in anti-patterns ( empty finally, nested with, deep nesting, long methods, long
/// parameter lists ).
/// </summary>
/// <remarks>
/// RTL and <c>DelphiLexer</c> only - no ToolsAPI, no VCL - so it is unit-testable outside the IDE
/// like the other <c>*Core</c> units.  The IDE plug-in ( <c>CodeStyleChecker</c> ) reads the unit,
/// fills a <see cref="TStyleCheckOptions"/> from its persisted settings and calls
/// <see cref="CheckStyleSource"/>.
/// </remarks>

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections;

type
  /// <summary>
  /// Single style or anti-pattern violation discovered while analysing a Pascal source unit.
  /// </summary>
  TStyleViolation = record
    /// <summary>Absolute path of the file containing the violation.</summary>
    FileName: string;
    /// <summary>Bare unit name (without extension) for display.</summary>
    UnitName: string;
    /// <summary>One-based line number of the violation.</summary>
    Line: Integer;
    /// <summary>Column number reported by the lexer.</summary>
    Column: Integer;
    /// <summary>Identifier of the rule that was violated (e.g. <c>TypePrefix</c>).</summary>
    Rule: string;
    /// <summary>Description of what the analyser expected to see.</summary>
    Expected: string;
    /// <summary>The offending value as found in the source.</summary>
    Actual: string;
    /// <summary>Severity classification: <c>Warning</c> or <c>Info</c>.</summary>
    Severity: string;
    /// <summary>Top-level category — <c>NamingConvention</c> or <c>AntiPattern</c>.</summary>
    Category: string;
  end;

  /// <summary>
  /// User-defined mapping that associates a type-name pattern with a required identifier prefix
  /// (for example <c>String</c> -&gt; <c>s</c>, <c>TStringList</c> -&gt; <c>l</c>).
  /// </summary>
  TTypePrefixRule = record
    /// <summary>Type pattern such as <c>String</c>, <c>Integer</c>, or <c>TStringList</c>.</summary>
    TypePattern: string;
    /// <summary>Required identifier prefix (e.g. <c>s</c>, <c>i</c>, <c>l</c>).</summary>
    Prefix: string;
    /// <summary>Whether the rule participates in checking.</summary>
    Enabled: Boolean;
  end;


  /// <summary>Which checks <see cref="CheckStyleSource"/> runs, and their limits.</summary>
  TStyleCheckOptions = record
    /// <summary>Type names must start with T.</summary>
    CheckTypes: Boolean;
    /// <summary>Interface names must start with I.</summary>
    CheckInterfaces: Boolean;
    /// <summary>Private and protected field names must start with F.</summary>
    CheckFields: Boolean;
    /// <summary>Exception type names must start with E.</summary>
    CheckExceptions: Boolean;
    /// <summary>Pointer type names must start with P.</summary>
    CheckPointers: Boolean;
    /// <summary>Parameter names must start with A.</summary>
    CheckParameters: Boolean;
    /// <summary>Variables and fields are checked against <see cref="TypePrefixRules"/>.</summary>
    CheckVariablePrefixes: Boolean;
    /// <summary>Unscoped RTL/VCL unit names in a uses clause are reported.</summary>
    CheckUnitScopeNames: Boolean;
    /// <summary>When False the type prefix rules are not applied at all ( no plug-in settings ).</summary>
    UseTypePrefixRules: Boolean;
    /// <summary>Type-to-prefix rules, in the order they are tried.</summary>
    TypePrefixRules: TArray<TTypePrefixRule>;
    /// <summary>Master switch for the anti-pattern checks below.</summary>
    CheckAntiPatterns: Boolean;
    /// <summary>Report a finally section with no statements.</summary>
    CheckEmptyFinally: Boolean;
    /// <summary>Report a with statement nested in another.</summary>
    CheckNestedWith: Boolean;
    /// <summary>Report control statements nested deeper than <see cref="MaxNestingDepth"/>.</summary>
    CheckDeepNesting: Boolean;
    /// <summary>Report routine bodies longer than <see cref="MaxMethodLines"/>.</summary>
    CheckLongMethods: Boolean;
    /// <summary>Report parameter lists longer than <see cref="MaxParameters"/>.</summary>
    CheckLongParamLists: Boolean;
    /// <summary>Deepest allowed control-statement nesting.</summary>
    MaxNestingDepth: Integer;
    /// <summary>Longest allowed routine body, in lines.</summary>
    MaxMethodLines: Integer;
    /// <summary>Most parameters allowed in one declaration.</summary>
    MaxParameters: Integer;
    /// <summary>Returns the defaults used when no plug-in settings exist ( anti-patterns off ).</summary>
    /// <returns>The default options.</returns>
    class function Defaults: TStyleCheckOptions; static;
  end;

/// <summary>Returns the scoped name of a well-known unscoped RTL/VCL unit name.</summary>
/// <param name="UnitName">Unit name as written, without scope ( for example <c>SysUtils</c> ).</param>
/// <returns>The scoped name ( <c>System.SysUtils</c> ), or an empty string when it is not a known unscoped name.</returns>
function GetQualifiedUnitName( const UnitName: string ): string;

/// <summary>Tells whether a type name matches a type prefix rule's pattern.</summary>
/// <param name="TypeName">Type name as written in the declaration.</param>
/// <param name="Pattern">The rule's type pattern.</param>
/// <returns>True when <paramref name="TypeName"/> matches <paramref name="Pattern"/>.</returns>
function MatchesTypePattern( const TypeName, Pattern: string ): Boolean;

/// <summary>
/// The type-prefix rule patterns that hide a later one: a pattern matches every type name it starts, and the first
/// matching rule wins, so a shorter pattern listed before a longer one it starts ( <c>TList</c> before
/// <c>TListView</c> ) takes the longer one's types.  Listed after it, it does no harm.
/// </summary>
/// <param name="Patterns">The enabled rules' patterns, in rule order.</param>
/// <returns>Each conflict as <c>Shorter -&gt; Longer</c>, in rule order; empty when there is none.</returns>
function TypePatternConflicts( const Patterns: TArray<string> ): TArray<string>;

/// <summary>
/// Lexes <paramref name="Source"/> and returns every naming and anti-pattern violation the checks
/// switched on in <paramref name="Options"/> find.
/// </summary>
/// <param name="FileName">Path of the unit, stored on each violation.</param>
/// <param name="Source">UTF-8 text of the unit.</param>
/// <param name="Options">Which checks run, and their limits.</param>
/// <returns>The violations in source order of detection; empty when there are none.</returns>
function CheckStyleSource( const FileName: string; const Source: UTF8String;
  const Options: TStyleCheckOptions ): TArray<TStyleViolation>;

implementation

uses
  DelphiLexer;

{ TStyleCheckOptions }

class function TStyleCheckOptions.Defaults: TStyleCheckOptions;
begin
  Result            := Default( TStyleCheckOptions );
  Result.CheckTypes := True;
  Result.CheckInterfaces := True;
  Result.CheckFields := True;
  Result.CheckExceptions := True;
  Result.CheckPointers := True;
  Result.CheckEmptyFinally := True;
  Result.CheckNestedWith := True;
  Result.CheckDeepNesting := True;
  Result.CheckLongMethods := True;
  Result.CheckLongParamLists := True;
  Result.MaxNestingDepth := 4;
  Result.MaxMethodLines := 100;
  Result.MaxParameters := 6;
end;

type
  TUnitScopeMapping = record
    UnitName: string;
    QualifiedName: string;
  end;

const
  // Common unit scope name mappings (XE2+)
  // This covers the most commonly used units that should use unit scope prefixes
  UnitScopeMappings : array[ 0..94 ] of TUnitScopeMapping = (
    // System units
    ( UnitName: 'SysUtils'; QualifiedName: 'System.SysUtils' ),
    ( UnitName: 'Classes'; QualifiedName: 'System.Classes' ),
    ( UnitName: 'Types'; QualifiedName: 'System.Types' ),
    ( UnitName: 'TypInfo'; QualifiedName: 'System.TypInfo' ),
    ( UnitName: 'Variants'; QualifiedName: 'System.Variants' ),
    ( UnitName: 'VarUtils'; QualifiedName: 'System.VarUtils' ),
    ( UnitName: 'StrUtils'; QualifiedName: 'System.StrUtils' ),
    ( UnitName: 'DateUtils'; QualifiedName: 'System.DateUtils' ),
    ( UnitName: 'Math'; QualifiedName: 'System.Math' ),
    ( UnitName: 'IOUtils'; QualifiedName: 'System.IOUtils' ),
    ( UnitName: 'IniFiles'; QualifiedName: 'System.IniFiles' ),
    ( UnitName: 'Registry'; QualifiedName: 'System.Registry' ),
    ( UnitName: 'RegularExpressions'; QualifiedName: 'System.RegularExpressions' ),
    ( UnitName: 'SyncObjs'; QualifiedName: 'System.SyncObjs' ),
    ( UnitName: 'Contnrs'; QualifiedName: 'System.Contnrs' ),
    ( UnitName: 'Actions'; QualifiedName: 'System.Actions' ),
    ( UnitName: 'ImageList'; QualifiedName: 'System.ImageList' ),
    ( UnitName: 'UITypes'; QualifiedName: 'System.UITypes' ),
    ( UnitName: 'Rtti'; QualifiedName: 'System.Rtti' ),
    ( UnitName: 'Masks'; QualifiedName: 'System.Masks' ),
    ( UnitName: 'AnsiStrings'; QualifiedName: 'System.AnsiStrings' ),
    ( UnitName: 'Character'; QualifiedName: 'System.Character' ),
    ( UnitName: 'NetEncoding'; QualifiedName: 'System.NetEncoding' ),
    ( UnitName: 'Hash'; QualifiedName: 'System.Hash' ),
    ( UnitName: 'JSON'; QualifiedName: 'System.JSON' ),
    ( UnitName: 'Zip'; QualifiedName: 'System.Zip' ),
    ( UnitName: 'Zlib'; QualifiedName: 'System.Zlib' ),
    ( UnitName: 'ZLibConst'; QualifiedName: 'System.ZLibConst' ),
    ( UnitName: 'TimeSpan'; QualifiedName: 'System.TimeSpan' ),
    ( UnitName: 'Generics.Collections'; QualifiedName: 'System.Generics.Collections' ),
    ( UnitName: 'Generics.Defaults'; QualifiedName: 'System.Generics.Defaults' ),
    // Vcl units
    ( UnitName: 'Forms'; QualifiedName: 'Vcl.Forms' ),
    ( UnitName: 'Controls'; QualifiedName: 'Vcl.Controls' ),
    ( UnitName: 'StdCtrls'; QualifiedName: 'Vcl.StdCtrls' ),
    ( UnitName: 'ExtCtrls'; QualifiedName: 'Vcl.ExtCtrls' ),
    ( UnitName: 'Dialogs'; QualifiedName: 'Vcl.Dialogs' ),
    ( UnitName: 'Graphics'; QualifiedName: 'Vcl.Graphics' ),
    ( UnitName: 'Menus'; QualifiedName: 'Vcl.Menus' ),
    ( UnitName: 'ComCtrls'; QualifiedName: 'Vcl.ComCtrls' ),
    ( UnitName: 'Buttons'; QualifiedName: 'Vcl.Buttons' ),
    ( UnitName: 'ActnList'; QualifiedName: 'Vcl.ActnList' ),
    ( UnitName: 'ImgList'; QualifiedName: 'Vcl.ImgList' ),
    ( UnitName: 'Grids'; QualifiedName: 'Vcl.Grids' ),
    ( UnitName: 'ValEdit'; QualifiedName: 'Vcl.ValEdit' ),
    ( UnitName: 'DBGrids'; QualifiedName: 'Vcl.DBGrids' ),
    ( UnitName: 'DBCtrls'; QualifiedName: 'Vcl.DBCtrls' ),
    ( UnitName: 'Clipbrd'; QualifiedName: 'Vcl.Clipbrd' ),
    ( UnitName: 'Printers'; QualifiedName: 'Vcl.Printers' ),
    ( UnitName: 'Themes'; QualifiedName: 'Vcl.Themes' ),
    ( UnitName: 'Styles'; QualifiedName: 'Vcl.Styles' ),
    ( UnitName: 'Mask'; QualifiedName: 'Vcl.Mask' ),
    ( UnitName: 'CheckLst'; QualifiedName: 'Vcl.CheckLst' ),
    ( UnitName: 'FileCtrl'; QualifiedName: 'Vcl.FileCtrl' ),
    ( UnitName: 'CategoryButtons'; QualifiedName: 'Vcl.CategoryButtons' ),
    ( UnitName: 'ButtonGroup'; QualifiedName: 'Vcl.ButtonGroup' ),
    ( UnitName: 'ExtDlgs'; QualifiedName: 'Vcl.ExtDlgs' ),
    ( UnitName: 'ToolWin'; QualifiedName: 'Vcl.ToolWin' ),
    ( UnitName: 'AppEvnts'; QualifiedName: 'Vcl.AppEvnts' ),
    ( UnitName: 'OleCtrls'; QualifiedName: 'Vcl.OleCtrls' ),
    ( UnitName: 'StdActns'; QualifiedName: 'Vcl.StdActns' ),
    ( UnitName: 'Samples'; QualifiedName: 'Vcl.Samples' ),
    // Winapi units
    ( UnitName: 'Windows'; QualifiedName: 'Winapi.Windows' ),
    ( UnitName: 'Messages'; QualifiedName: 'Winapi.Messages' ),
    ( UnitName: 'ShellAPI'; QualifiedName: 'Winapi.ShellAPI' ),
    ( UnitName: 'ShlObj'; QualifiedName: 'Winapi.ShlObj' ),
    ( UnitName: 'CommCtrl'; QualifiedName: 'Winapi.CommCtrl' ),
    ( UnitName: 'CommDlg'; QualifiedName: 'Winapi.CommDlg' ),
    ( UnitName: 'ActiveX'; QualifiedName: 'Winapi.ActiveX' ),
    ( UnitName: 'WinSock'; QualifiedName: 'Winapi.WinSock' ),
    ( UnitName: 'WinSock2'; QualifiedName: 'Winapi.WinSock2' ),
    ( UnitName: 'WinInet'; QualifiedName: 'Winapi.WinInet' ),
    ( UnitName: 'TlHelp32'; QualifiedName: 'Winapi.TlHelp32' ),
    ( UnitName: 'PsAPI'; QualifiedName: 'Winapi.PsAPI' ),
    ( UnitName: 'MMSystem'; QualifiedName: 'Winapi.MMSystem' ),
    ( UnitName: 'RichEdit'; QualifiedName: 'Winapi.RichEdit' ),
    ( UnitName: 'UxTheme'; QualifiedName: 'Winapi.UxTheme' ),
    ( UnitName: 'DwmApi'; QualifiedName: 'Winapi.DwmApi' ),
    ( UnitName: 'GDIPAPI'; QualifiedName: 'Winapi.GDIPAPI' ),
    ( UnitName: 'GDIPOBJ'; QualifiedName: 'Winapi.GDIPOBJ' ),
    ( UnitName: 'Winsvc'; QualifiedName: 'Winapi.Winsvc' ),
    ( UnitName: 'ImageHlp'; QualifiedName: 'Winapi.ImageHlp' ),
    // Data units
    ( UnitName: 'DB'; QualifiedName: 'Data.DB' ),
    ( UnitName: 'DBCommon'; QualifiedName: 'Data.DBCommon' ),
    ( UnitName: 'FMTBcd'; QualifiedName: 'Data.FMTBcd' ),
    ( UnitName: 'SqlExpr'; QualifiedName: 'Data.SqlExpr' ),
    ( UnitName: 'SqlTimSt'; QualifiedName: 'Data.SqlTimSt' ),
    // Datasnap units
    ( UnitName: 'DBClient'; QualifiedName: 'Datasnap.DBClient' ),
    ( UnitName: 'Provider'; QualifiedName: 'Datasnap.Provider' ),
    // XML units
    ( UnitName: 'XMLIntf'; QualifiedName: 'Xml.XMLIntf' ),
    ( UnitName: 'XMLDoc'; QualifiedName: 'Xml.XMLDoc' ),
    ( UnitName: 'XMLDom'; QualifiedName: 'Xml.XMLDom' ),
    ( UnitName: 'OmniXML'; QualifiedName: 'Xml.OmniXML' ),
    // Internet units
    ( UnitName: 'HTTPApp'; QualifiedName: 'Web.HTTPApp' ),
    // Soap units
    ( UnitName: 'InvokeRegistry'; QualifiedName: 'Soap.InvokeRegistry' ),
    ( UnitName: 'XSBuiltIns'; QualifiedName: 'Soap.XSBuiltIns' )
    );

function GetQualifiedUnitName( const UnitName: string ): string;
var
  I                 : Integer;
begin

  Result            := '';

  for I := Low( UnitScopeMappings ) to High( UnitScopeMappings ) do
  begin
    if SameText( UnitScopeMappings[ I ].UnitName, UnitName ) then
    begin
      Result        := UnitScopeMappings[ I ].QualifiedName;
      Exit;
    end;
  end;

end;

function CheckName( const Name, RuleName, Prefix: string;
  Line, Column: Integer; const FileName, UnitName, Severity: string;
  var Violation: TStyleViolation ): Boolean;
var
  bHasPrefix        : Boolean;
begin

  Result            := False;

  // A lowercase prefix is Hungarian notation and is matched exactly ( Index does not start with
  // the i of iIndex ); an uppercase one ( T, F, I ) still accepts either case, as it always has.
  if Prefix = UpperCase( Prefix ) then
    bHasPrefix      := SameText( Copy( Name, 1, Length( Prefix ) ), Prefix )
  else
    bHasPrefix      := Copy( Name, 1, Length( Prefix ) ) = Prefix;

  if ( Length( Name ) > 0 ) and not bHasPrefix then
  begin
    Violation.FileName := FileName;
    Violation.UnitName := UnitName;
    Violation.Line  := Line + 1; // Convert from 0-based (lexer) to 1-based (IDE)
    Violation.Column := Column;
    Violation.Rule  := RuleName;
    Violation.Expected := Prefix + '...';
    Violation.Actual := Name;
    Violation.Severity := Severity;
    Violation.Category := 'NamingConvention';
    Result          := True;
  end;

end;

function IsBuiltInType( const Name: string ): Boolean;
var
  UpperName         : string;
begin

  UpperName         := UpperCase( Name );
  Result            := ( UpperName = 'BOOLEAN' ) or
    ( UpperName = 'INTEGER' ) or
    ( UpperName = 'CARDINAL' ) or
    ( UpperName = 'INT64' ) or
    ( UpperName = 'UINT64' ) or
    ( UpperName = 'BYTE' ) or
    ( UpperName = 'WORD' ) or
    ( UpperName = 'LONGWORD' ) or
    ( UpperName = 'SHORTINT' ) or
    ( UpperName = 'SMALLINT' ) or
    ( UpperName = 'LONGINT' ) or
    ( UpperName = 'NATIVEINT' ) or
    ( UpperName = 'NATIVEUINT' ) or
    ( UpperName = 'SINGLE' ) or
    ( UpperName = 'DOUBLE' ) or
    ( UpperName = 'EXTENDED' ) or
    ( UpperName = 'REAL' ) or
    ( UpperName = 'CURRENCY' ) or
    ( UpperName = 'COMP' ) or
    ( UpperName = 'STRING' ) or
    ( UpperName = 'ANSISTRING' ) or
    ( UpperName = 'WIDESTRING' ) or
    ( UpperName = 'UNICODESTRING' ) or
    ( UpperName = 'SHORTSTRING' ) or
    ( UpperName = 'CHAR' ) or
    ( UpperName = 'ANSICHAR' ) or
    ( UpperName = 'WIDECHAR' ) or
    ( UpperName = 'PCHAR' ) or
    ( UpperName = 'PANSICHAR' ) or
    ( UpperName = 'PWIDECHAR' ) or
    ( UpperName = 'POINTER' ) or
    ( UpperName = 'VARIANT' ) or
    ( UpperName = 'OLEVARIANT' ) or
    ( UpperName = 'TDATETIME' ) or
    ( UpperName = 'TDATE' ) or
    ( UpperName = 'TTIME' );

end;

function MatchesTypePattern( const TypeName, Pattern: string ): Boolean;
begin

  // Case-insensitive match - pattern matches if type name starts with pattern
  Result            := SameText( TypeName, Pattern ) or
    ( Pos( UpperCase( Pattern ), UpperCase( TypeName ) ) = 1 );

end;

function TypePatternConflicts( const Patterns: TArray<string> ): TArray<string>;
begin
  Result            := nil;
  for var I := 0 to High( Patterns ) do
    for var J := I + 1 to High( Patterns ) do
      if ( Length( Patterns[ I ] ) < Length( Patterns[ J ] ) ) and MatchesTypePattern( Patterns[ J ], Patterns[ I ] ) then
        Result      := Result + [ Patterns[ I ] + ' -> ' + Patterns[ J ] ];
end;

function FindMoreSpecificRule( const TypeName: string; const Rules: TArray<TTypePrefixRule>;
  MatchedIndex: Integer ): string;
var
  J                 : Integer;
  MatchedPattern    : string;
begin

  // Check if there's a more specific rule (longer pattern) that also matches
  // Returns the pattern name if found, empty string if not
  Result            := '';

  MatchedPattern    := Rules[ MatchedIndex ].TypePattern;

  for J := 0 to High( Rules ) do
  begin
    if J = MatchedIndex then
      Continue;

    if not Rules[ J ].Enabled then
      Continue;

    // Check if this rule's pattern is more specific (longer) and also matches
    if ( Length( Rules[ J ].TypePattern ) >
      Length( MatchedPattern ) ) and
      MatchesTypePattern( TypeName, Rules[ J ].TypePattern ) then
    begin
      Result        := Rules[ J ].TypePattern;
      Exit; // Return first more specific match found
    end;
  end;

end;

/// <summary>
/// Tells whether a token can be the name in a field or variable declaration: a plain identifier
/// or a word the lexer reads as a directive ( Name, Index, Default, Read, ... ), but not a
/// visibility word.
/// </summary>
function IsDeclaredName( Token: TToken ): Boolean;
begin
  Result            := Token.IsFreeUsableIdent and
    not ( Token.Kind in [ tkI_strict, tkI_private, tkI_protected, tkI_public, tkI_published, tkI_automated ] );
end;

/// <summary>Tells whether a class name follows the exception convention: E and then a capital ( EFooError ).</summary>
function IsExceptionClassName( const Name: string ): Boolean;
begin
  Result            := ( Length( Name ) >= 2 ) and ( Name[ 1 ] = 'E' ) and CharInSet( Name[ 2 ], [ 'A'..'Z' ] );
end;

type
  /// <summary>An open construct on the statement stack of <see cref="CheckStatementAntiPatterns"/>.</summary>
  TStatementKind = (
    /// <summary>begin ... end.</summary>
    skBegin,
    /// <summary>asm ... end.</summary>
    skAsm,
    /// <summary>try ... end.</summary>
    skTry,
    /// <summary>case ... end ( in code ).</summary>
    skCase,
    /// <summary>repeat ... until.</summary>
    skRepeat,
    /// <summary>A record, class, object or interface body, closed by end.</summary>
    skTypeBody,
    /// <summary>if statement, open until its statement ends.</summary>
    skIf,
    /// <summary>for statement, open until its statement ends.</summary>
    skFor,
    /// <summary>while statement, open until its statement ends.</summary>
    skWhile,
    /// <summary>with statement, open until its statement ends.</summary>
    skWith
    );

  /// <summary>A set of <see cref="TStatementKind"/> values.</summary>
  TStatementKindSet = set of TStatementKind;

/// <summary>
/// The nesting anti-patterns ( NestedWith, DeepNesting, LongMethod ), on a stack of the open
/// blocks and statements.  A block ( begin, try, case, asm, repeat, a type body ) is closed by its
/// own end or until; a control statement ( if, for, while, with ) by the ';', end, until, except
/// or finally that ends its statement, so statements in sequence never add up to nesting.
/// </summary>
/// <param name="FileName">Path of the unit, stored on each violation.</param>
/// <param name="UnitName">Unit name, stored on each violation.</param>
/// <param name="Source">UTF-8 text of the unit.</param>
/// <param name="Options">Which of the three checks run, and their limits.</param>
/// <param name="Violations">Receives the violations found.</param>
procedure CheckStatementAntiPatterns( const FileName, UnitName: string; const Source: UTF8String;
  const Options: TStyleCheckOptions; Violations: TList<TStyleViolation> );
const
  BlockKinds        = [ skBegin, skAsm, skTry, skCase, skRepeat, skTypeBody ];
  CodeBlockKinds    = [ skBegin, skAsm, skTry, skCase, skRepeat ];
  NestKinds         = [ skCase, skRepeat, skIf, skFor, skWhile ];
var
  Stack             : TList<TStatementKind>;
  Lexer             : TDelphiLexer;
  Token, PrevToken  : TToken;
  CodeDepth         : Integer; // open code blocks ( begin, asm, try, case, repeat )
  BodyIndex         : Integer; // stack index of the open routine body's begin, or -1
  BodyStartLine     : Integer;
  BodyName          : string; // name of the routine whose body is open
  Headings          : TList<string>; // routine headings seen whose body has not opened yet, newest last
  CapturingName     : Boolean;
  NamedHeadingCheck : Boolean; // a routine keyword was seen: is the next token its name?
  IsProgram         : Boolean; // the source is a program or library ( it has a main block )
  PendingBody       : ( pbNone, pbNext, pbInParen ); // a pushed type body awaiting proof it has one
  PendingParen      : Integer;
  ParenDepth        : Integer;

  procedure Report( const Rule, Expected, Actual: string; Line, Column: Integer );
  var
    Violation       : TStyleViolation;
  begin
    Violation.FileName := FileName;
    Violation.UnitName := UnitName;
    Violation.Line  := Line;
    Violation.Column := Column;
    Violation.Rule  := Rule;
    Violation.Expected := Expected;
    Violation.Actual := Actual;
    Violation.Severity := 'Warning';
    Violation.Category := 'AntiPattern';
    Violations.Add( Violation );
  end;

  function CountOf( Kinds: TStatementKindSet ): Integer;
  begin
    Result          := 0;
    for var Kind in Stack do
      if Kind in Kinds then
        Inc( Result );
  end;

  procedure Push( Kind: TStatementKind );
  begin
    if Kind in CodeBlockKinds then
      Inc( CodeDepth );
    Stack.Add( Kind );

    if ( Kind = skWith ) and Options.CheckNestedWith and ( CountOf( [ skWith ] ) > 1 ) then
      Report( 'NestedWith', 'Avoid nested "with" statements', 'Nested "with" at depth ' + IntToStr( CountOf( [ skWith ] ) ),
        Token.Line + 1, Token.Column );
    if ( Kind in NestKinds ) and Options.CheckDeepNesting and ( CountOf( NestKinds ) > Options.MaxNestingDepth ) then
      Report( 'DeepNesting', 'Nesting depth should be <= ' + IntToStr( Options.MaxNestingDepth ),
        'Nesting depth is ' + IntToStr( CountOf( NestKinds ) ), Token.Line + 1, Token.Column );
  end;

  procedure Pop;
  begin
    var Kind        := Stack.Last;
    Stack.Delete( Stack.Count - 1 );
    if Kind in CodeBlockKinds then
      Dec( CodeDepth );

    // The routine body's own end: measure it.
    if ( Stack.Count = BodyIndex ) and ( Kind in [ skBegin, skAsm ] ) then
    begin
      if Options.CheckLongMethods and ( Token.Line - BodyStartLine + 1 > Options.MaxMethodLines ) then
        Report( 'LongMethod', 'Method should be < ' + IntToStr( Options.MaxMethodLines ) + ' lines',
          BodyName + ' is ' + IntToStr( Token.Line - BodyStartLine + 1 ) + ' lines', BodyStartLine + 1, 0 );
      BodyIndex     := -1;
      BodyName      := '';
    end;
  end;

  procedure PopStatements;
  begin
    while ( Stack.Count > 0 ) and not ( Stack.Last in BlockKinds ) do
      Pop;
  end;

  procedure PushBlock( Kind: TStatementKind );
  begin
    // The first begin ( or asm ) outside any code block opens a routine body ( or the program's ).
    if ( Kind in [ skBegin, skAsm ] ) and ( CodeDepth = 0 ) then
    begin
      BodyIndex     := Stack.Count;
      BodyStartLine := Token.Line;
      // The newest heading without a body is this body's routine ( a nested routine's body
      // closes before its outer routine's opens ).  A body with none is a program's main block, or
      // in a unit the second body of a routine whose $IFDEF gives it two ( both are lexed ).
      if Headings.Count > 0 then
      begin
        BodyName    := Headings.Last;
        Headings.Delete( Headings.Count - 1 );
      end
      else if IsProgram then
        BodyName    := 'main block'
      else
        BodyName    := 'unnamed body';
    end;
    Push( Kind );
  end;

  procedure ResetCode;
  // Forget every open code block and statement ( kept: type bodies ).  Used where no code can be
  // open, so whatever is left over came from lexing both branches of an $IFDEF.
  begin
    for var i := Stack.Count - 1 downto 0 do
      if Stack[ i ] <> skTypeBody then
        Stack.Delete( i );
    CodeDepth       := 0;
    BodyIndex       := -1;
    BodyName        := '';
  end;

begin
  Stack             := TList<TStatementKind>.Create;
  Headings          := TList<string>.Create;
  Lexer             := TDelphiLexer.Create( FileName, Source );
  try
    PrevToken       := nil;
    CodeDepth       := 0;
    BodyIndex       := -1;
    BodyStartLine   := 0;
    BodyName        := '';
    CapturingName   := False;
    NamedHeadingCheck := False;
    IsProgram       := False;
    PendingBody     := pbNone;
    PendingParen    := 0;
    ParenDepth      := 0;

    while Lexer.NextToken( Token ) do
    begin
      if Token.Kind in [ tkComment, tkDirective ] then
        Continue;

      if Token.Kind = tkLParan then
        Inc( ParenDepth )
      else if ( Token.Kind = tkRParan ) and ( ParenDepth > 0 ) then
        Dec( ParenDepth );

      // A type body pushed on the previous token: "class of X", "class;", "class( TBase );" and a
      // generic constraint ( <T: record> ) open no body, so their push is undone.
      if PendingBody = pbNext then
      begin
        if Token.Kind in [ tkI_of, tkSemicolon, tkGreaterThan, tkComma ] then
        begin
          if ( Stack.Count > 0 ) and ( Stack.Last = skTypeBody ) then
            Pop;
          PendingBody := pbNone;
        end
        else if Token.Kind = tkLParan then
        begin
          PendingBody := pbInParen;
          PendingParen := ParenDepth - 1;
        end
        else
          PendingBody := pbNone;
      end
      else if ( PendingBody = pbInParen ) and ( Token.Kind = tkRParan ) and ( ParenDepth = PendingParen ) then
      begin
        PendingBody := pbNext;
        PrevToken   := Token;
        Continue;
      end;

      // A routine keyword followed by a name is a heading, never an anonymous method, so no code
      // can be open there: anything still open is left over from both branches of an $IFDEF.
      if NamedHeadingCheck then
      begin
        NamedHeadingCheck := False;
        if Token.IsIdent and ( CodeDepth > 0 ) then
        begin
          ResetCode;
          Headings.Add( '' );
          CapturingName := True;
        end;
      end;

      // The routine name after procedure / function ...: identifiers and dots.
      if CapturingName then
      begin
        // A reserved word ends the name ( "procedure of object", a section keyword ).
        if ( IsDeclaredName( Token ) or ( Token.Kind = tkQualifier ) ) and ( Headings.Count > 0 ) then
          Headings[ Headings.Count - 1 ] := Headings.Last + Token.Value
        else
          CapturingName := False;
      end;

      case Token.Kind of
        tkI_procedure, tkI_function, tkI_constructor, tkI_destructor, tkI_operator:
          // A routine header outside any code ( not an anonymous method ): nothing left open in
          // the previous routine may count against this one.
          if CodeDepth = 0 then
          begin
            PopStatements;
            // A method declared in a type body and a procedural type ( after '=', ':' or 'to' )
            // have no body here, so they name none.
            if not ( ( Stack.Count > 0 ) and ( Stack.Last = skTypeBody ) ) and
              not ( ( PrevToken <> nil ) and ( PrevToken.Kind in [ tkEqual, tkColon, tkI_to ] ) ) then
            begin
              Headings.Add( '' );
              CapturingName := True;
            end;
          end
          else
            NamedHeadingCheck := True;
        tkI_external, tkI_forward:
          // An external or forward declaration has no body here: its heading names none.
          if ( CodeDepth = 0 ) and ( Headings.Count > 0 ) and ( PrevToken <> nil ) and ( PrevToken.Kind = tkSemicolon ) and
            not ( ( Stack.Count > 0 ) and ( Stack.Last = skTypeBody ) ) then
            Headings.Delete( Headings.Count - 1 );
        tkI_program, tkI_library:
          // Only as the first word: library is also a hint directive ( procedure X; library; ).
          if PrevToken = nil then
            IsProgram := True;
        tkI_implementation, tkI_initialization, tkI_finalization:
          begin
            ResetCode;
            Headings.Clear;
          end;
        tkI_begin:
          PushBlock( skBegin );
        tkI_asm:
          PushBlock( skAsm );
        tkI_try:
          PushBlock( skTry );
        tkI_repeat:
          PushBlock( skRepeat );
        tkI_case:
          // A variant part of a record has no end of its own: the record's end closes it.
          if not ( ( Stack.Count > 0 ) and ( Stack.Last = skTypeBody ) ) then
            PushBlock( skCase );
        tkI_record, tkI_class, tkI_object, tkI_interface, tkI_dispinterface:
          if ( PrevToken <> nil ) and ( PrevToken.Kind in [ tkEqual, tkI_packed, tkColon ] ) then
          begin
            Push( skTypeBody );
            PendingBody := pbNext;
          end;
        tkI_if:
          begin
            // else if: the if after else replaces the one the else belongs to, so a chain is one level.
            if ( PrevToken <> nil ) and ( PrevToken.Kind = tkI_else ) and ( Stack.Count > 0 ) and ( Stack.Last = skIf ) then
              Pop;
            Push( skIf );
          end;
        tkI_for:
          Push( skFor );
        tkI_while:
          Push( skWhile );
        tkI_with:
          Push( skWith );
        tkSemicolon, tkI_except, tkI_finally:
          PopStatements;
        tkI_else:
          // else belongs to the innermost open if, which stays open until its statement ends.
          while ( Stack.Count > 0 ) and not ( Stack.Last in BlockKinds ) and ( Stack.Last <> skIf ) do
            Pop;
        tkI_end:
          begin
            PopStatements;
            if Stack.Count > 0 then
              Pop;
          end;
        tkI_until:
          begin
            PopStatements;
            if ( Stack.Count > 0 ) and ( Stack.Last = skRepeat ) then
              Pop;
          end;
      end;

      PrevToken     := Token;
    end;
  finally
    Lexer.Free;
    Headings.Free;
    Stack.Free;
  end;
end;

/// <summary>
/// Reports each routine heading whose parameter list names more than <c>Options.MaxParameters</c>
/// parameters, in a pass of its own over the unit.  A parameter is a name ( <c>A, B: Integer</c> is two ).
/// A heading with a qualified name ( a method body, <c>TFoo.Bar</c> ) is not counted, because the class
/// declares it; an implementation heading that repeats an interface declaration ( same name and count )
/// is not reported again; a heading with no name ( a procedural type, an anonymous method ) is skipped.
/// </summary>
/// <param name="FileName">Path of the unit, stored on each violation.</param>
/// <param name="UnitName">Unit name, stored on each violation.</param>
/// <param name="Source">UTF-8 text of the unit.</param>
/// <param name="Options">Supplies <c>MaxParameters</c>.</param>
/// <param name="Violations">Receives the violations found.</param>
procedure CheckLongParameterLists( const FileName, UnitName: string; const Source: UTF8String;
  const Options: TStyleCheckOptions; Violations: TList<TStyleViolation> );
type
  TState            = ( lsIdle, lsName, lsList );
var
  Lexer             : TDelphiLexer;
  Token             : TToken;
  State             : TState;
  RoutineName       : string;
  Qualified         : Boolean;
  InImplementation  : Boolean;
  ParenDepth        : Integer;
  BracketDepth      : Integer;
  AngleDepth        : Integer; // inside a generic name's < >, whose constraints hold ':' and ','
  ParamCount        : Integer;
  InNames           : Boolean;
  InterfaceKeys     : TStringList;
  Violation         : TStyleViolation;
begin
  InterfaceKeys     := TStringList.Create;
  Lexer             := TDelphiLexer.Create( FileName, Source );
  try
    InterfaceKeys.CaseSensitive := False;
    InterfaceKeys.Sorted := True;
    InterfaceKeys.Duplicates := dupIgnore;
    State           := lsIdle;
    RoutineName     := '';
    Qualified       := False;
    InImplementation := False;
    ParenDepth      := 0;
    BracketDepth    := 0;
    AngleDepth      := 0;
    ParamCount      := 0;
    InNames         := False;

    while Lexer.NextToken( Token ) do
    begin
      if Token.Kind in [ tkComment, tkDirective ] then
        Continue;

      case State of
        lsIdle:
          if Token.Kind = tkI_implementation then
            InImplementation := True
          else if Token.Kind in [ tkI_procedure, tkI_function, tkI_constructor, tkI_destructor, tkI_operator ] then
          begin
            State   := lsName;
            RoutineName := '';
            Qualified := False;
            AngleDepth := 0;
          end;

        lsName:
          if Token.Kind = tkLessThan then
            Inc( AngleDepth )
          else if Token.Kind = tkGreaterThan then
            Dec( AngleDepth )
          else if AngleDepth > 0 then
            // a generic parameter or its constraint ( <T: class, constructor> ): part of the name
          else if Token.Kind = tkLParan then
          begin
            if RoutineName = '' then
              State := lsIdle // procedural type or anonymous method: no name
            else
            begin
              State := lsList;
              ParenDepth := 1;
              BracketDepth := 0;
              ParamCount := 0;
              InNames := True;
            end;
          end
          else if Token.Kind = tkDot then
            Qualified := True
          else if Token.Kind in [ tkSemicolon, tkColon, tkEqual ] then
            State   := lsIdle // no parameter list
          else if not IsDeclaredName( Token ) then
            State   := lsIdle // a reserved word ( begin, of ... ): an anonymous method or a type, not a heading
          else if RoutineName = '' then
            RoutineName := Token.Value;

        lsList:
          if Token.Kind = tkLParan then
            Inc( ParenDepth )
          else if Token.Kind = tkRParan then
          begin
            Dec( ParenDepth );
            if ParenDepth = 0 then
            begin
              State := lsIdle;
              var sKey := RoutineName + '/' + IntToStr( ParamCount );
              var bRepeat := InImplementation and ( InterfaceKeys.IndexOf( sKey ) >= 0 );
              if not InImplementation then
                InterfaceKeys.Add( sKey );
              if not Qualified and not bRepeat and ( ParamCount > Options.MaxParameters ) then
              begin
                Violation.FileName := FileName;
                Violation.UnitName := UnitName;
                Violation.Line := Token.Line + 1;
                Violation.Column := Token.Column;
                Violation.Rule := 'LongParamList';
                Violation.Expected := 'Parameter count should be <= ' + IntToStr( Options.MaxParameters );
                Violation.Actual := IntToStr( ParamCount ) + ' parameters';
                Violation.Severity := 'Info';
                Violation.Category := 'AntiPattern';
                Violations.Add( Violation );
              end;
            end;
          end
          else if ParenDepth = 1 then
          begin
            if Token.Kind = tkLBracket then
              Inc( BracketDepth )
            else if Token.Kind = tkRBracket then
              Dec( BracketDepth )
            else if BracketDepth = 0 then
            begin
              if Token.Kind = tkSemicolon then
                InNames := True
              else if Token.Kind = tkColon then
                InNames := False
              else if InNames and IsDeclaredName( Token ) and ( Token.Kind <> tkI_out ) and
                not SameText( Token.Value, 'constref' ) then
                Inc( ParamCount );
            end;
          end;
      end;
    end;
  finally
    Lexer.Free;
    InterfaceKeys.Free;
  end;
end;

function CheckStyleSource( const FileName: string; const Source: UTF8String;
  const Options: TStyleCheckOptions ): TArray<TStyleViolation>;
var
  Lexer             : TDelphiLexer;
  Token, IdentToken, TypeToken: TToken;
  ViolationList     : TList<TStyleViolation>;
  Violation         : TStyleViolation;
  UnitName, TypeName, QualifiedName: string;
  InType, InClass   : Boolean;
  InPrivate, InProtected: Boolean;
  InParameterList, InMethodDeclaration: Boolean;
  InVarSection, InUsesClause: Boolean;
  ParenDepth        : Integer;
  CheckTypes, CheckInterfaces, CheckFields: Boolean;
  CheckExceptions, CheckPointers, CheckParameters: Boolean;
  CheckVariablePrefixes, CheckUnitScopeNames: Boolean;
  I                 : Integer;
  // Anti-pattern detection variables
  CheckAntiPatterns, CheckEmptyFinally: Boolean;
  InFinally         : Boolean;
  FinallyLine       : Integer;
  FinallyHasContent : Boolean;
  InPropertyDecl    : Boolean;
  PropertyNesting   : Integer; // ( and [ open inside the current property declaration
  UsesName          : string;
  UsesToken         : TToken;
  UsesAfterDot      : Boolean;
  Rules             : TArray<TTypePrefixRule>;
begin

  Result            := nil;
  CheckTypes        := Options.CheckTypes;
  CheckInterfaces   := Options.CheckInterfaces;
  CheckFields       := Options.CheckFields;
  CheckExceptions   := Options.CheckExceptions;
  CheckPointers     := Options.CheckPointers;
  CheckParameters   := Options.CheckParameters;
  CheckVariablePrefixes := Options.CheckVariablePrefixes;
  CheckUnitScopeNames := Options.CheckUnitScopeNames;
  CheckAntiPatterns := Options.CheckAntiPatterns;
  CheckEmptyFinally := Options.CheckEmptyFinally;
  Rules             := Options.TypePrefixRules;

  UnitName          := ChangeFileExt( ExtractFileName( FileName ), '' );
  ViolationList     := TList<TStyleViolation>.Create;
  InType            := False;
  InClass           := False;
  InPrivate         := False;
  InProtected       := False;
  InParameterList   := False;
  InMethodDeclaration := False;
  InVarSection      := False;
  InUsesClause      := False;
  ParenDepth        := 0;
  // Anti-pattern state initialization
  InFinally         := False;
  FinallyLine       := 0;
  FinallyHasContent := False;
  InPropertyDecl    := False;
  PropertyNesting   := 0;
  UsesName          := '';
  UsesToken         := nil;
  UsesAfterDot      := False;

  try
    Lexer           := TDelphiLexer.Create( FileName, Source );

    try
      while Lexer.NextToken( Token ) do
      begin
        // Track the uses clause and collect each unit name whole, its dotted parts included, so a
        // name already written with its scope ( System.SysUtils ) is not looked up again by its last
        // part.  A name is checked when the comma, the semicolon or "in" after it arrives.
        if Token.Kind = tkI_uses then
        begin
          InUsesClause := True;
          UsesName := '';
          UsesAfterDot := False;
        end
        else if InUsesClause then
        begin
          if Token.IsIdent and ( Token.Kind <> tkI_in ) then
          begin
            if UsesAfterDot and ( UsesName <> '' ) then
              UsesName := UsesName + '.' + Token.Value
            else
            begin
              UsesName := Token.Value;
              UsesToken := Token;
            end;
            UsesAfterDot := False;
          end
          else if Token.Kind = tkQualifier then
            UsesAfterDot := True
          else if Token.Kind in [ tkComma, tkSemicolon, tkI_in ] then
          begin
            if CheckUnitScopeNames and ( UsesName <> '' ) then
            begin
              QualifiedName := GetQualifiedUnitName( UsesName );
              if ( QualifiedName <> '' ) and not SameText( QualifiedName, UsesName ) then
              begin
                Violation.FileName := FileName;
                Violation.UnitName := UnitName;
                Violation.Line := UsesToken.Line + 1;
                Violation.Column := UsesToken.Column;
                Violation.Rule := 'UnitScopePrefix';
                Violation.Expected := QualifiedName;
                Violation.Actual := UsesName;
                Violation.Severity := 'Warning';
                Violation.Category := 'NamingConvention';
                ViolationList.Add( Violation );
              end;
            end;
            UsesName := '';
            UsesAfterDot := False;
            if Token.Kind = tkSemicolon then
              InUsesClause := False;
          end;
        end;

        // Track type section
        if Token.Kind = tkI_type then
        begin
          InType    := True;
          InClass   := False;
          InVarSection := False;
        end
        else if Token.Kind = tkI_var then
        begin
          // Enter var section (but not inside a class - those are fields)
          if not InClass then
          begin
            InType  := False;
            InVarSection := True;
          end;
        end
        else if Token.Kind in [ tkI_const, tkI_implementation,
          tkI_procedure, tkI_function, tkI_constructor,
          tkI_destructor, tkI_begin ] then
        begin
          // End var section on other keywords
          InVarSection := False;

          // Only end type/class context if we're NOT inside a class declaration
          // Method declarations inside a class shouldn't reset InClass
          if not InClass then
          begin
            InType  := False;
            InClass := False;
          end
          else
          begin
            // Inside a class - this is a method declaration
            if Token.Kind in [ tkI_procedure, tkI_function, tkI_constructor, tkI_destructor ] then
              InMethodDeclaration := True;
          end;
        end;

        // End method declaration on semicolon (when not in nested parentheses)
        if ( Token.Kind = tkSemicolon ) and ( ParenDepth = 0 ) then
          InMethodDeclaration := False;

        // Track class context
        if Token.Kind = tkI_class then
        begin
          InClass   := True;
          // Don't assume private - the implicit section before any visibility
          // keyword is "published" for forms (VCL components). Only check fields
          // after an explicit private/protected keyword.
          InPrivate := False;
          InProtected := False;
        end
        else if Token.Kind = tkI_end then
        begin
          InClass   := False;
          InPrivate := False;
          InProtected := False;
        end;

        // Track visibility
        if InClass then
        begin
          if Token.Kind = tkI_private then
          begin
            InPrivate := True;
            InProtected := False;
          end
          else if Token.Kind = tkI_protected then
          begin
            InPrivate := False;
            InProtected := True;
          end
          else if Token.Kind in [ tkI_public, tkI_published ] then
          begin
            InPrivate := False;
            InProtected := False;
          end;
        end;

        // A property declaration names no field: skip it up to its own ';' ( an index list in [ ]
        // may hold ';' of its own ).  Its brackets are counted only inside it: no look-ahead runs
        // there, while elsewhere one can swallow a ']' ( [Volatile] FRefCount ).
        if InClass and ( Token.Kind = tkI_property ) then
        begin
          InPropertyDecl := True;
          PropertyNesting := 0;
        end
        else if InPropertyDecl then
        begin
          if Token.Kind in [ tkLBracket, tkLParan ] then
            Inc( PropertyNesting )
          else if ( Token.Kind in [ tkRBracket, tkRParan ] ) and ( PropertyNesting > 0 ) then
            Dec( PropertyNesting )
          else if ( Token.Kind = tkSemicolon ) and ( PropertyNesting = 0 ) then
            InPropertyDecl := False;
        end;

        // Track parameter lists
        if Token.Kind = tkLParan then
        begin
          // When in a method declaration, the first ( starts the parameter list
          if InMethodDeclaration and ( ParenDepth = 0 ) then
            InParameterList := True;
          Inc( ParenDepth );
        end
        else if Token.Kind = tkRParan then
        begin
          Dec( ParenDepth );
          if ParenDepth <= 0 then
          begin
            InParameterList := False;
            ParenDepth := 0;
          end;
        end;

        // Check type definitions and field declarations
        // Note: Both checks are combined because look-ahead consumes the next token
        // Skip when inside parentheses (e.g., default parameter values like "Boolean = True")
        if InType and IsDeclaredName( Token ) and ( ParenDepth = 0 ) and not InPropertyDecl then
        begin
          IdentToken := Token;

          // Look ahead to determine if this is a type definition (=) or field (:)
          if Lexer.NextToken( Token ) then
          begin
            // Update ParenDepth for tokens consumed via look-ahead
            if Token.Kind = tkLParan then
              Inc( ParenDepth )
            else if Token.Kind = tkRParan then
              Dec( ParenDepth );

            // A ';' consumed here ( procedure Refresh; ) still ends the method declaration, or the
            // field after it would be skipped as part of it.
            if ( Token.Kind = tkSemicolon ) and ( ParenDepth = 0 ) then
              InMethodDeclaration := False;

            if Token.Kind = tkEqual then
            begin
              // It's a type definition - look for the type being defined
              if Lexer.NextToken( Token ) then
              begin
                // An enumeration's '(' is consumed here, so count it: its values are not fields.
                if Token.Kind = tkLParan then
                  Inc( ParenDepth );

                // Skip "packed" if present
                if Token.Kind = tkI_packed then
                  Lexer.NextToken( Token );

                // Check what kind of type it is
                if Token.Kind = tkI_class then
                begin
                  // We consumed the 'class' keyword via look-ahead, so set InClass here
                  InClass := True;
                  InPrivate := False;
                  InProtected := False;

                  // Check for T prefix; an exception class ( EFoo = class( Exception ) ) carries E
                  if CheckTypes and not IsExceptionClassName( IdentToken.Value ) then
                  begin
                    if CheckName( IdentToken.Value, 'TypePrefix', 'T', IdentToken.Line,
                      IdentToken.Column, FileName, UnitName, 'Warning', Violation ) then
                      ViolationList.Add( Violation );
                  end;
                end
                else if Token.Kind = tkI_interface then
                begin
                  // Check for I prefix
                  if CheckInterfaces then
                  begin
                    if CheckName( IdentToken.Value, 'InterfacePrefix', 'I', IdentToken.Line,
                      IdentToken.Column, FileName, UnitName, 'Warning', Violation ) then
                      ViolationList.Add( Violation );
                  end;
                end
                else if Token.Kind = tkI_record then
                begin
                  // Check for T prefix
                  if CheckTypes then
                  begin
                    if CheckName( IdentToken.Value, 'TypePrefix', 'T', IdentToken.Line,
                      IdentToken.Column, FileName, UnitName, 'Warning', Violation ) then
                      ViolationList.Add( Violation );
                  end;
                end
                else if Token.Kind = tkPointer then
                begin
                  // Pointer type (^Something)
                  if CheckPointers then
                  begin
                    if CheckName( IdentToken.Value, 'PointerPrefix', 'P', IdentToken.Line,
                      IdentToken.Column, FileName, UnitName, 'Info', Violation ) then
                      ViolationList.Add( Violation );
                  end;
                end
                else if ( Token.Kind = tkI_type ) or ( Token.Kind = tkIdent ) then
                begin
                  // Type alias or enumeration - check if it's Exception-derived
                  if SameText( Token.Value, 'Exception' ) or
                    ( Pos( 'EXCEPTION', UpperCase( Token.Value ) ) > 0 ) then
                  begin
                    if CheckExceptions then
                    begin
                      if CheckName( IdentToken.Value, 'ExceptionPrefix', 'E', IdentToken.Line,
                        IdentToken.Column, FileName, UnitName, 'Warning', Violation ) then
                        ViolationList.Add( Violation );
                    end;
                  end
                  else
                  begin
                    // Generic type alias - check for T prefix
                    // Skip built-in types (Boolean, Integer, etc.) - these are valid type aliases
                    // and also appear in default parameter values like "Boolean = True"
                    if CheckTypes and not IsBuiltInType( IdentToken.Value ) then
                    begin
                      if CheckName( IdentToken.Value, 'TypePrefix', 'T', IdentToken.Line,
                        IdentToken.Column, FileName, UnitName, 'Info', Violation ) then
                        ViolationList.Add( Violation );
                    end;
                  end;
                end;
              end;
            end
            else if ( Token.Kind = tkColon ) and InClass and ( InPrivate or InProtected )
              and not InMethodDeclaration then
            begin
              // It's a field declaration inside a class
              // Get the field's type to check for variable prefix rules
              TypeName := '';
              if Lexer.NextToken( TypeToken ) then
              begin
                if TypeToken.Kind in [ tkIdent, tkI_string ] then
                  TypeName := TypeToken.Value;
              end;

              // If variable prefix rules are enabled and the type matches a rule,
              // check against that rule instead of the F prefix rule
              if CheckVariablePrefixes and ( TypeName <> '' ) and Options.UseTypePrefixRules then
              begin
                for I := 0 to High( Rules ) do
                begin
                  if not Rules[ I ].Enabled then
                    Continue;

                  if MatchesTypePattern( TypeName, Rules[ I ].TypePattern ) then
                  begin
                    // Type matches a rule - check against type prefix, not F prefix
                    if CheckName( IdentToken.Value, 'FieldTypePrefix',
                      Rules[ I ].Prefix, IdentToken.Line,
                      IdentToken.Column, FileName, UnitName, 'Warning', Violation ) then
                    begin
                      Violation.Expected := Rules[ I ].Prefix +
                        '... (for ' + Rules[ I ].TypePattern + ')';

                      // Check for more specific rule that also matches
                      QualifiedName := FindMoreSpecificRule( TypeName, Rules, I );
                      if QualifiedName <> '' then
                        Violation.Expected := Violation.Expected + ' [Note: also matches ' + QualifiedName + ' rule]';

                      ViolationList.Add( Violation );
                    end;
                    TypeName := ''; // Mark as handled
                    Break;
                  end;
                end;
              end;

              // If no type prefix rule matched, check for standard F prefix
              if ( TypeName <> '' ) and CheckFields then
              begin
                if CheckName( IdentToken.Value, 'FieldPrefix', 'F', IdentToken.Line,
                  IdentToken.Column, FileName, UnitName, 'Warning', Violation ) then
                  ViolationList.Add( Violation );
              end;
            end;
          end;
        end
          // Check field declarations in classes (when not in type section or method declaration)
        else if InClass and ( InPrivate or InProtected ) and IsDeclaredName( Token )
          and not InMethodDeclaration and not InPropertyDecl then
        begin
          IdentToken := Token;

          // Look ahead for : to confirm it's a field declaration
          if Lexer.NextToken( Token ) then
          begin
            if Token.Kind = tkColon then
            begin
              // Get the field's type to check for variable prefix rules
              TypeName := '';
              if Lexer.NextToken( TypeToken ) then
              begin
                if TypeToken.Kind in [ tkIdent, tkI_string ] then
                  TypeName := TypeToken.Value;
              end;

              // If variable prefix rules are enabled and the type matches a rule,
              // check against that rule instead of the F prefix rule
              if CheckVariablePrefixes and ( TypeName <> '' ) and Options.UseTypePrefixRules then
              begin
                for I := 0 to High( Rules ) do
                begin
                  if not Rules[ I ].Enabled then
                    Continue;

                  if MatchesTypePattern( TypeName, Rules[ I ].TypePattern ) then
                  begin
                    // Type matches a rule - check against type prefix, not F prefix
                    if CheckName( IdentToken.Value, 'FieldTypePrefix',
                      Rules[ I ].Prefix, IdentToken.Line,
                      IdentToken.Column, FileName, UnitName, 'Warning', Violation ) then
                    begin
                      Violation.Expected := Rules[ I ].Prefix +
                        '... (for ' + Rules[ I ].TypePattern + ')';

                      // Check for more specific rule that also matches
                      QualifiedName := FindMoreSpecificRule( TypeName, Rules, I );
                      if QualifiedName <> '' then
                        Violation.Expected := Violation.Expected + ' [Note: also matches ' + QualifiedName + ' rule]';

                      ViolationList.Add( Violation );
                    end;
                    TypeName := ''; // Mark as handled
                    Break;
                  end;
                end;
              end;

              // If no type prefix rule matched, check for standard F prefix
              if ( TypeName <> '' ) and CheckFields then
              begin
                if CheckName( IdentToken.Value, 'FieldPrefix', 'F', IdentToken.Line,
                  IdentToken.Column, FileName, UnitName, 'Warning', Violation ) then
                  ViolationList.Add( Violation );
              end;
            end;
          end;
        end;

        // Check parameter names
        if InParameterList and ( Token.Kind = tkIdent ) and CheckParameters then
        begin
          IdentToken := Token;

          // Look ahead for : or , or ; to confirm it's a parameter name
          if Lexer.NextToken( Token ) then
          begin
            // Update state for consumed token (look-ahead consumes tokens)
            if Token.Kind = tkRParan then
            begin
              Dec( ParenDepth );
              if ParenDepth <= 0 then
              begin
                InParameterList := False;
                ParenDepth := 0;
              end;
            end
            else if Token.Kind = tkLParan then
              Inc( ParenDepth );

            if Token.Kind in [ tkColon, tkComma, tkSemicolon ] then
            begin
              if CheckName( IdentToken.Value, 'ParameterPrefix', 'A', IdentToken.Line,
                IdentToken.Column, FileName, UnitName, 'Info', Violation ) then
                ViolationList.Add( Violation );
            end;
          end;
        end;

        // Check variable declarations in var section
        if InVarSection and IsDeclaredName( Token ) and CheckVariablePrefixes and
          Options.UseTypePrefixRules and not InClass then
        begin
          IdentToken := Token;

          // Look ahead for : to confirm it's a variable declaration
          if Lexer.NextToken( Token ) then
          begin
            if Token.Kind = tkColon then
            begin
              // Get the type name
              if Lexer.NextToken( TypeToken ) then
              begin
                TypeName := '';

                // Handle identifier types (String, Integer, TMyClass, etc.)
                if TypeToken.Kind in [ tkIdent, tkI_string ] then
                  TypeName := TypeToken.Value
                    // Handle array of X types
                else if TypeToken.Kind = tkI_array then
                begin
                  // Look for 'of' keyword
                  if Lexer.NextToken( Token ) and ( Token.Kind = tkI_of ) then
                  begin
                    // Get the element type
                    if Lexer.NextToken( Token ) and ( Token.Kind in [ tkIdent, tkI_string ] ) then
                      TypeName := 'array of ' + Token.Value;
                  end;
                end;

                // Check against type prefix rules if we have a type name
                if TypeName <> '' then
                begin
                  for I := 0 to High( Rules ) do
                  begin
                    if not Rules[ I ].Enabled then
                      Continue;

                    if MatchesTypePattern( TypeName, Rules[ I ].TypePattern ) then
                    begin
                      if CheckName( IdentToken.Value, 'VariablePrefix',
                        Rules[ I ].Prefix, IdentToken.Line,
                        IdentToken.Column, FileName, UnitName, 'Warning', Violation ) then
                      begin
                        Violation.Expected := Rules[ I ].Prefix +
                          '... (for ' + Rules[ I ].TypePattern + ')';

                        // Check for more specific rule that also matches
                        QualifiedName := FindMoreSpecificRule( TypeName, Rules, I );
                        if QualifiedName <> '' then
                          Violation.Expected := Violation.Expected + ' [Note: also matches ' + QualifiedName + ' rule]';

                        ViolationList.Add( Violation );
                      end;

                      Break; // First matching rule wins
                    end;
                  end;
                end;
              end;
            end;
          end;
        end;

        // =================================================================
        // Anti-pattern detection
        // =================================================================
        if CheckAntiPatterns then
        begin
          // Track try/finally/except for empty finally detection
          if Token.Kind = tkI_finally then
          begin
            InFinally := True;
            FinallyLine := Token.Line;
            FinallyHasContent := False;
          end
          else if Token.Kind = tkI_except then
          begin
            InFinally := False; // except ends finally
          end
          else if InFinally then
          begin
            // Check if finally block has content (any token except 'end')
            if Token.Kind = tkI_end then
            begin
              // Check if finally was empty
              if CheckEmptyFinally and not FinallyHasContent then
              begin
                Violation.FileName := FileName;
                Violation.UnitName := UnitName;
                Violation.Line := FinallyLine + 1;
                Violation.Column := 0;
                Violation.Rule := 'EmptyFinally';
                Violation.Expected := 'Finally block should contain cleanup code';
                Violation.Actual := 'Empty finally block';
                Violation.Severity := 'Warning';
                Violation.Category := 'AntiPattern';
                ViolationList.Add( Violation );
              end;
              InFinally := False;
            end
            else if not ( Token.Kind in [ tkComment, tkDirective ] ) then
              FinallyHasContent := True;
          end;

        end;
        // End anti-pattern detection
      end;

      if CheckAntiPatterns then
        CheckStatementAntiPatterns( FileName, UnitName, Source, Options, ViolationList );
      if CheckAntiPatterns and Options.CheckLongParamLists then
        CheckLongParameterLists( FileName, UnitName, Source, Options, ViolationList );

      // The passes each append in file order; merge them back into one file order ( an insertion
      // sort: stable, so findings at one position keep their pass order, and fast on runs already
      // sorted: over the RTL's 410 units an index sort with TArray.Sort measured no faster ).
      Result        := ViolationList.ToArray;
      for var iSort := 1 to High( Result ) do
      begin
        var Moving  := Result[ iSort ];
        var j       := iSort - 1;
        while ( j >= 0 ) and ( ( Result[ j ].Line > Moving.Line ) or
          ( ( Result[ j ].Line = Moving.Line ) and ( Result[ j ].Column > Moving.Column ) ) ) do
        begin
          Result[ j + 1 ] := Result[ j ];
          Dec( j );
        end;
        Result[ j + 1 ] := Moving;
      end;
    finally
      Lexer.Free;
    end;
  finally
    ViolationList.Free;
  end;

end;


end.
