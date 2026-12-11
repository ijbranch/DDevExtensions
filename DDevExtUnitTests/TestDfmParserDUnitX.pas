unit TestDfmParserDUnitX;

/// <summary>
/// DUnitX test fixture for the Delphi DFM parser in <c>gllDelphiDFMParser</c>. Verifies
/// parsing, round-trip serialisation, property manipulation, edge cases and real-world
/// DFM files copied from production projects. The fixture is registered in this unit's
/// initialisation section.
/// </summary>

interface

uses
  DUnitX.TestFramework,
  System.SysUtils,
  System.Classes,
  System.IOUtils,
  gllDelphiDFMParser;

type
  /// <summary>DUnitX test fixture exercising the Delphi DFM parser API surface.</summary>
  [ TestFixture ]
  TTestDelphiDfmParser = class
  public
    /// <summary>Per-test setup hook (currently a no-op).</summary>
    [ Setup ]
    procedure Setup;
    /// <summary>Per-test teardown hook (currently a no-op).</summary>
    [ TearDown ]
    procedure TearDown;

    // Basic parsing tests
    /// <summary>Verifies that a small form with three primitive properties parses to the expected name, type, count and CRLF line ending.</summary>
    [ Test ]
    procedure TestSimpleProperties;
    /// <summary>Verifies that nested <c>object</c> blocks build the expected parent/child component tree.</summary>
    [ Test ]
    procedure TestNestedComponents;
    /// <summary>Verifies that the <c>inherited</c> keyword maps the child component's <c>ObjectKind</c> to <c>dokInherited</c>.</summary>
    [ Test ]
    procedure TestInheritedKeyword;
    /// <summary>Verifies that the <c>inline</c> keyword maps the child component's <c>ObjectKind</c> to <c>dokInline</c>.</summary>
    [ Test ]
    procedure TestInlineKeyword;

    // Round-trip tests
    /// <summary>Verifies that a simple form is reproduced byte-exact when parsed and re-serialised.</summary>
    [ Test ]
    procedure TestRoundTripSimple;
    /// <summary>Verifies that a form with nested components is reproduced byte-exact when parsed and re-serialised.</summary>
    [ Test ]
    procedure TestRoundTripNested;

    // Property manipulation tests
    /// <summary>Verifies that <c>SetProperty</c> updates an existing property's <c>RawValue</c>.</summary>
    [ Test ]
    procedure TestPropertyModification;
    /// <summary>Verifies that <c>DeleteProperty</c> removes a property and decrements the property count.</summary>
    [ Test ]
    procedure TestPropertyDeletion;
    /// <summary>Verifies that <c>SetProperty</c> appends a brand-new property when one with that name does not exist.</summary>
    [ Test ]
    procedure TestPropertyAddition;
    /// <summary>
    /// Proves a modify, a delete and an add made through the object model all reach the
    /// serialised text, not just the in-memory tree: the DFM cleaners write that text
    /// back to disk, so an edit that never serialises is silently lost.
    /// </summary>
    [ Test ]
    procedure TestPropertyEditsReachSerialisedOutput;

    // Advanced value type tests
    /// <summary>Verifies that <c>{ ... }</c> binary blocks parse with <c>ValueKind = dvkBinary</c> and preserve the braces in <c>RawValue</c>.</summary>
    [ Test ]
    procedure TestBinaryData;
    /// <summary>Verifies that <c>&lt; ... &gt;</c> collection literals parse with <c>ValueKind = dvkCollection</c> and preserve their items.</summary>
    [ Test ]
    procedure TestCollectionProperties;
    /// <summary>Verifies that multi-line parenthesised string lists parse with <c>ValueKind = dvkParenList</c> and retain every line.</summary>
    [ Test ]
    procedure TestMultiLineStrings;
    /// <summary>Verifies that <c>[ ... ]</c> set literals parse with <c>ValueKind = dvkSet</c> and preserve the brackets.</summary>
    [ Test ]
    procedure TestSetProperties;
    /// <summary>Verifies that simple parenthesised string lists parse with <c>ValueKind = dvkParenList</c>.</summary>
    [ Test ]
    procedure TestParenthesizedLists;

    // Edge case tests
    /// <summary>Verifies that a form with no properties and no children parses with empty collections.</summary>
    [ Test ]
    procedure TestEmptyDfm;
    /// <summary>Verifies that a child component without any properties is captured as a child with an empty property list.</summary>
    [ Test ]
    procedure TestComponentWithNoProperties;
    /// <summary>Verifies that a form with properties but no children parses with the expected property count and zero children.</summary>
    [ Test ]
    procedure TestComponentWithNoChildren;
    /// <summary>Verifies that DFM-style escaped quotes (<c>''</c> within a string literal) are preserved in <c>RawValue</c>.</summary>
    [ Test ]
    procedure TestEscapedQuotes;
    /// <summary>Verifies that hexadecimal numeric values such as <c>$00FF00FF</c> are preserved verbatim.</summary>
    [ Test ]
    procedure TestHexColorValues;
    /// <summary>Verifies that an empty set <c>[]</c> is preserved verbatim.</summary>
    [ Test ]
    procedure TestEmptySet;
    /// <summary>Verifies that negative numeric values such as <c>-100</c> are preserved verbatim.</summary>
    [ Test ]
    procedure TestNegativeNumbers;

    // Brackets inside string literals ( 2026-11-28 )
    /// <summary>
    /// Proves a <c>(</c>, <c>{</c> or <c>&lt;</c> inside a quoted value ends the property on its
    /// own line: the parser used to take it as the start of a list, binary block or collection
    /// and swallowed the following properties into the value, which round-trip tests cannot see.
    /// </summary>
    [ Test ]
    procedure TestBracketInStringDoesNotSwallowNextProperty;
    /// <summary>
    /// Proves a <c>)</c> inside a quoted list item does not end the list early: the parser used
    /// to close the list there, so the next item line became an orphan and was dropped from the
    /// serialised text.
    /// </summary>
    [ Test ]
    procedure TestCloseParenInStringKeepsListOpen;
    /// <summary>
    /// Proves an unbalanced <c>&lt;</c> inside a quoted collection item neither ends nor extends the
    /// collection: the property after the collection is still found, with the exact value.
    /// </summary>
    [ Test ]
    procedure TestAngleInCollectionItemString;
    /// <summary>
    /// Proves a value written as a string, a <c>+</c> at the end of the line and the rest on the
    /// next line is one property, while a <c>+</c> INSIDE the quotes at the end of a line is not a
    /// continuation.
    /// </summary>
    [ Test ]
    procedure TestPlusContinuationOnlyOutsideString;
    /// <summary>
    /// Proves an inherited header's <c>[n]</c> creation-order index is split from the class name
    /// into <c>OrderIndex</c>, and that the header still serialises byte-exact.
    /// </summary>
    [ Test ]
    procedure TestInheritedOrderIndex;
    /// <summary>
    /// Proves a value that starts on the line after a bare <c>Name =</c> ( how the IDE wraps a long
    /// string ) round-trips byte-exact: the parser used to write <c>Name = </c> back with a trailing
    /// space, found in 18 of 246 DBiWorkflow forms by <c>DfmNoiseMeasure identity</c>.
    /// </summary>
    [ Test ]
    procedure TestValueOnNextLineRoundTrips;
    /// <summary>
    /// Proves a malformed value made only of a closing bracket ( <c>Foo = )</c> ) ends on its own line:
    /// it used to count as "no value yet", so the property swallowed every following line, the
    /// <c>end</c> lines included, and the rest of the tree was lost.
    /// </summary>
    [ Test ]
    procedure TestStrayClosingBracketDoesNotSwallowFile;

    // File round-trip tests
    /// <summary>Round-trips <c>TestData\Simple.dfm</c> and asserts the serialised output matches the original byte-for-byte.</summary>
    [ Test ]
    procedure TestFileRoundTrip_Simple;
    /// <summary>Round-trips <c>TestData\Nested.dfm</c> and asserts the serialised output matches the original byte-for-byte.</summary>
    [ Test ]
    procedure TestFileRoundTrip_Nested;
    /// <summary>Round-trips <c>TestData\Binary.dfm</c> covering binary <c>{...}</c> data blocks.</summary>
    [ Test ]
    procedure TestFileRoundTrip_Binary;
    /// <summary>Round-trips <c>TestData\Collections.dfm</c> covering <c>&lt;...&gt;</c> collection properties.</summary>
    [ Test ]
    procedure TestFileRoundTrip_Collections;
    /// <summary>Round-trips <c>TestData\MultiLineStrings.dfm</c> covering parenthesised string lists.</summary>
    [ Test ]
    procedure TestFileRoundTrip_MultiLineStrings;
    /// <summary>Round-trips <c>TestData\Complex.dfm</c> covering a mixed-feature form.</summary>
    [ Test ]
    procedure TestFileRoundTrip_Complex;

    // Real-world file tests from DBiWorkflow
    /// <summary>Round-trips the real-world <c>BackupDialog</c> DFM copied from production code.</summary>
    [ Test ]
    procedure TestFileRoundTrip_RealWorld_BackupDialog;
    /// <summary>Round-trips the real-world <c>DataModule</c> DFM copied from production code.</summary>
    [ Test ]
    procedure TestFileRoundTrip_RealWorld_DataModule;
    /// <summary>Round-trips the real-world <c>LoginDialog</c> DFM copied from production code.</summary>
    [ Test ]
    procedure TestFileRoundTrip_RealWorld_LoginDialog;
    /// <summary>Round-trips the real-world <c>PrintForm</c> DFM copied from production code.</summary>
    [ Test ]
    procedure TestFileRoundTrip_RealWorld_PrintForm;
    /// <summary>Round-trips the real-world <c>StatusViewer</c> DFM copied from production code.</summary>
    [ Test ]
    procedure TestFileRoundTrip_RealWorld_StatusViewer;

    // Folder sweep
    /// <summary>
    /// Proves EVERY <c>.dfm</c> in <c>TestData</c> round-trips byte-exact, including any
    /// file added after the named tests above were written; it fails when the folder
    /// holds no <c>.dfm</c> at all, so a mislocated folder cannot pass by default.
    /// </summary>
    [ Test ]
    procedure TestFileRoundTrip_EveryTestDataFile;
    /// <summary>
    /// Proves an <c>end</c> line with trailing blanks still closes its object, so the next object is a sibling, not
    /// a child one level too deep ( review 2026-12-10, parser Low #13 ).
    /// </summary>
    [ Test ]
    procedure TestEndWithTrailingBlanksClosesObject;
  end;

implementation

/// <summary>Locates the <c>TestData</c> folder of DFM fixtures.</summary>
/// <remarks>
/// The runner is built into <c>..\bin</c> and may be started from there or from this
/// folder, so a bare relative <c>TestData</c> path found nothing from <c>bin</c> and every
/// file test passed by skipping.  The current directory is tried first, then
/// <c>..\DDevExtUnitTests\TestData</c> relative to the executable.
/// </remarks>
/// <returns>The full path of the folder, or the bare relative path when neither exists.</returns>
function TestDataDir: string;
begin

  if TDirectory.Exists( 'TestData' ) then Exit( TPath.GetFullPath( 'TestData' ) );

  Result            := TPath.GetFullPath( TPath.Combine( ExtractFilePath( ParamStr( 0 ) ), '..\DDevExtUnitTests\TestData' ) );

  if ( not TDirectory.Exists( Result ) ) then Result := 'TestData';
end;

/// <summary>Returns the full path of a file in the <c>TestData</c> folder.</summary>
/// <param name="AFileName">Bare file name, for example <c>Simple.dfm</c>.</param>
/// <returns>AFileName combined with <see cref="TestDataDir"/>.</returns>
function TestDataFile( const AFileName: string ): string;
begin
  Result            := TPath.Combine( TestDataDir, AFileName );
end;

procedure TTestDelphiDfmParser.Setup;
begin
  // Setup code (if needed)
end;

procedure TTestDelphiDfmParser.TearDown;
begin
  // Teardown code (if needed)
end;

{ Basic Parsing Tests }

procedure TTestDelphiDfmParser.TestSimpleProperties;
var
  Doc               : TDfmDocument;
  DfmText           : string;
begin
  DfmText           :=
    'object Form1: TForm1' + #13#10 +
    '  Caption = ''My Form''' + #13#10 +
    '  Width = 800' + #13#10 +
    '  Visible = True' + #13#10 +
    'end' + #13#10;

  Doc               := TDelphiDfmParser.Parse( DfmText );
  try
    Assert.AreEqual( 'Form1', Doc.Root.Name, 'Root name' );
    Assert.AreEqual( 'TForm1', Doc.Root.TypeName, 'Root type' );
    Assert.AreEqual<Integer>( 3, Doc.Root.Properties.Count, 'Property count' );
    Assert.IsNotNull( Doc.Root.FindProperty( 'Caption' ), 'Caption property exists' );
    Assert.IsNotNull( Doc.Root.FindProperty( 'Width' ), 'Width property exists' );
    Assert.IsNotNull( Doc.Root.FindProperty( 'Visible' ), 'Visible property exists' );
    Assert.AreEqual( #13#10, Doc.LineEnding, 'Line ending' );
  finally
    Doc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestNestedComponents;
var
  Doc               : TDfmDocument;
  Panel             : TDfmComponent;
  DfmText           : string;
begin
  DfmText           :=
    'object Form1: TForm1' + #13#10 +
    '  object Panel1: TPanel' + #13#10 +
    '    Align = alTop' + #13#10 +
    '    object Button1: TButton' + #13#10 +
    '      Caption = ''OK''' + #13#10 +
    '    end' + #13#10 +
    '  end' + #13#10 +
    'end' + #13#10;

  Doc               := TDelphiDfmParser.Parse( DfmText );
  try
    Assert.AreEqual<Integer>( 1, Doc.Root.Children.Count, 'Form has 1 child' );
    Panel           := Doc.Root.Children[ 0 ];
    Assert.AreEqual( 'Panel1', Panel.Name, 'Panel name' );
    Assert.AreEqual( 'TPanel', Panel.TypeName, 'Panel type' );
    Assert.AreEqual<Integer>( 1, Panel.Children.Count, 'Panel has 1 child' );
    Assert.AreEqual( 'Button1', Panel.Children[ 0 ].Name, 'Button name' );
    Assert.AreEqual( 'TButton', Panel.Children[ 0 ].TypeName, 'Button type' );
  finally
    Doc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestInheritedKeyword;
var
  Doc               : TDfmDocument;
  DfmText           : string;
begin
  DfmText           :=
    'object Form2: TForm2' + #13#10 +
    '  inherited Panel1: TPanel' + #13#10 +
    '    Caption = ''Modified''' + #13#10 +
    '  end' + #13#10 +
    'end' + #13#10;

  Doc               := TDelphiDfmParser.Parse( DfmText );
  try
    Assert.AreEqual<Integer>( 1, Doc.Root.Children.Count, 'Form has 1 child' );
    Assert.IsTrue( Doc.Root.Children[ 0 ].ObjectKind = dokInherited, 'Child is inherited' );
    Assert.AreEqual( 'Panel1', Doc.Root.Children[ 0 ].Name, 'Component name' );
  finally
    Doc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestInlineKeyword;
var
  Doc               : TDfmDocument;
  DfmText           : string;
begin
  DfmText           :=
    'object Form1: TForm1' + #13#10 +
    '  inline Frame1: TFrame1' + #13#10 +
    '    Align = alClient' + #13#10 +
    '  end' + #13#10 +
    'end' + #13#10;

  Doc               := TDelphiDfmParser.Parse( DfmText );
  try
    Assert.AreEqual<Integer>( 1, Doc.Root.Children.Count, 'Form has 1 child' );
    Assert.IsTrue( Doc.Root.Children[ 0 ].ObjectKind = dokInline, 'Child is inline' );
    Assert.AreEqual( 'Frame1', Doc.Root.Children[ 0 ].Name, 'Frame name' );
  finally
    Doc.Free;
  end;
end;

{ Round-Trip Tests }

procedure TTestDelphiDfmParser.TestRoundTripSimple;
var
  Original, Serialized: string;
  Doc               : TDfmDocument;
begin
  Original          :=
    'object FormTest: TFormTest' + #13#10 +
    '  Left = 0' + #13#10 +
    '  Top = 0' + #13#10 +
    '  Caption = ''Test Form''' + #13#10 +
    '  ClientHeight = 300' + #13#10 +
    '  ClientWidth = 400' + #13#10 +
    'end' + #13#10;

  Doc               := TDelphiDfmParser.Parse( Original );
  try
    Serialized      := TDelphiDfmParser.Serialize( Doc );
    Assert.AreEqual( Original, Serialized, 'Round-trip must be lossless' );
  finally
    Doc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestRoundTripNested;
var
  Original, Serialized: string;
  Doc               : TDfmDocument;
begin
  Original          :=
    'object Form1: TForm1' + #13#10 +
    '  Caption = ''Nested Test''' + #13#10 +
    '  object Panel1: TPanel' + #13#10 +
    '    Align = alTop' + #13#10 +
    '    Height = 50' + #13#10 +
    '    object Button1: TButton' + #13#10 +
    '      Caption = ''Click Me''' + #13#10 +
    '    end' + #13#10 +
    '  end' + #13#10 +
    'end' + #13#10;

  Doc               := TDelphiDfmParser.Parse( Original );
  try
    Serialized      := TDelphiDfmParser.Serialize( Doc );
    Assert.AreEqual( Original, Serialized, 'Nested round-trip must be lossless' );
  finally
    Doc.Free;
  end;
end;

{ Property Manipulation Tests }

procedure TTestDelphiDfmParser.TestPropertyModification;
var
  Doc               : TDfmDocument;
  Prop              : TDfmProperty;
  DfmText           : string;
begin
  DfmText           :=
    'object Form1: TForm1' + #13#10 +
    '  Caption = ''Original''' + #13#10 +
    'end' + #13#10;

  Doc               := TDelphiDfmParser.Parse( DfmText );
  try
    Doc.Root.SetProperty( 'Caption', '''Modified''' );
    Prop            := Doc.Root.FindProperty( 'Caption' );
    Assert.IsNotNull( Prop, 'Caption property exists' );
    Assert.AreEqual( '''Modified''', Prop.RawValue, 'Caption value modified' );
  finally
    Doc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestPropertyDeletion;
var
  Doc               : TDfmDocument;
  DfmText           : string;
begin
  DfmText           :=
    'object Form1: TForm1' + #13#10 +
    '  Caption = ''Test''' + #13#10 +
    '  Width = 800' + #13#10 +
    'end' + #13#10;

  Doc               := TDelphiDfmParser.Parse( DfmText );
  try
    Assert.AreEqual<Integer>( 2, Doc.Root.Properties.Count, 'Initial property count' );
    Doc.Root.DeleteProperty( 'Width' );
    Assert.AreEqual<Integer>( 1, Doc.Root.Properties.Count, 'Property count after deletion' );
    Assert.IsNull( Doc.Root.FindProperty( 'Width' ), 'Width property deleted' );
  finally
    Doc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestPropertyAddition;
var
  Doc               : TDfmDocument;
  DfmText           : string;
begin
  DfmText           :=
    'object Form1: TForm1' + #13#10 +
    '  Caption = ''Test''' + #13#10 +
    'end' + #13#10;

  Doc               := TDelphiDfmParser.Parse( DfmText );
  try
    Assert.AreEqual<Integer>( 1, Doc.Root.Properties.Count, 'Initial property count' );
    Doc.Root.SetProperty( 'Width', '800' );
    Assert.AreEqual<Integer>( 2, Doc.Root.Properties.Count, 'Property count after addition' );
    Assert.IsNotNull( Doc.Root.FindProperty( 'Width' ), 'Width property added' );
  finally
    Doc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestPropertyEditsReachSerialisedOutput;
begin
  var sOriginal     :=
    'object Form1: TForm1' + #13#10 +
    '  Caption = ''Original''' + #13#10 +
    '  Width = 800' + #13#10 +
    'end' + #13#10;

  var oDoc          := TDelphiDfmParser.Parse( sOriginal );
  try
    oDoc.Root.SetProperty( 'Caption', '''Modified''' );
    oDoc.Root.DeleteProperty( 'Width' );
    oDoc.Root.SetProperty( 'Height', '600' );

    var sModified   := TDelphiDfmParser.Serialize( oDoc );
    Assert.Contains( sModified, 'Modified', False, 'the modified caption is in the output' );
    Assert.DoesNotContain( sModified, 'Width', False, 'the deleted Width is gone from the output' );
    Assert.Contains( sModified, 'Height', False, 'the added Height is in the output' );
  finally
    oDoc.Free;
  end;
end;

{ Advanced Value Type Tests }

procedure TTestDelphiDfmParser.TestBinaryData;
var
  Doc               : TDfmDocument;
  Prop              : TDfmProperty;
  DfmText           : string;
begin
  DfmText           :=
    'object Form1: TForm1' + #13#10 +
    '  Bitmap.Data = {' + #13#10 +
    '    424D3E00000000000000360000002800000010000000100000000100' + #13#10 +
    '    180000000000080000000000000000000000000000000000000000FF}' + #13#10 +
    'end' + #13#10;

  Doc               := TDelphiDfmParser.Parse( DfmText );
  try
    Prop            := Doc.Root.FindProperty( 'Bitmap.Data' );
    Assert.IsNotNull( Prop, 'Binary property exists' );
    Assert.IsTrue( Prop.ValueKind = dvkBinary, 'Property is binary type' );
    Assert.AreEqual( '{' + #13#10 +
      '    424D3E00000000000000360000002800000010000000100000000100' + #13#10 +
      '    180000000000080000000000000000000000000000000000000000FF}', Prop.RawValue, 'the whole binary value' );
  finally
    Doc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestCollectionProperties;
var
  Doc               : TDfmDocument;
  Prop              : TDfmProperty;
  DfmText           : string;
begin
  DfmText           :=
    'object ListView1: TListView' + #13#10 +
    '  Columns = <' + #13#10 +
    '    item' + #13#10 +
    '      Caption = ''Name''' + #13#10 +
    '      Width = 150' + #13#10 +
    '    end' + #13#10 +
    '    item' + #13#10 +
    '      Caption = ''Value''' + #13#10 +
    '      Width = 200' + #13#10 +
    '    end>' + #13#10 +
    'end' + #13#10;

  Doc               := TDelphiDfmParser.Parse( DfmText );
  try
    Prop            := Doc.Root.FindProperty( 'Columns' );
    Assert.IsNotNull( Prop, 'Columns property exists' );
    Assert.IsTrue( Prop.ValueKind = dvkCollection, 'Property is collection type' );
    Assert.AreEqual( '<' + #13#10 +
      '    item' + #13#10 +
      '      Caption = ''Name''' + #13#10 +
      '      Width = 150' + #13#10 +
      '    end' + #13#10 +
      '    item' + #13#10 +
      '      Caption = ''Value''' + #13#10 +
      '      Width = 200' + #13#10 +
      '    end>', Prop.RawValue, 'the whole collection, both items' );
  finally
    Doc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestMultiLineStrings;
var
  Doc               : TDfmDocument;
  Prop              : TDfmProperty;
  DfmText           : string;
begin
  DfmText           :=
    'object Memo1: TMemo' + #13#10 +
    '  Lines.Strings = (' + #13#10 +
    '    ''Line 1''' + #13#10 +
    '    ''Line 2 with ''''quotes''''' + #13#10 +
    '    ''Line 3'')' + #13#10 +
    'end' + #13#10;

  Doc               := TDelphiDfmParser.Parse( DfmText );
  try
    Prop            := Doc.Root.FindProperty( 'Lines.Strings' );
    Assert.IsNotNull( Prop, 'Lines.Strings property exists' );
    Assert.IsTrue( Prop.ValueKind = dvkParenList, 'Property is paren list type' );
    Assert.AreEqual( '(' + #13#10 +
      '    ''Line 1''' + #13#10 +
      '    ''Line 2 with ''''quotes''''' + #13#10 +
      '    ''Line 3'')', Prop.RawValue, 'every line, the doubled quotes kept' );
  finally
    Doc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestSetProperties;
var
  Doc               : TDfmDocument;
  Prop              : TDfmProperty;
  DfmText           : string;
begin
  DfmText           :=
    'object Form1: TForm1' + #13#10 +
    '  Font.Style = [fsBold, fsItalic]' + #13#10 +
    'end' + #13#10;

  Doc               := TDelphiDfmParser.Parse( DfmText );
  try
    Prop            := Doc.Root.FindProperty( 'Font.Style' );
    Assert.IsNotNull( Prop, 'Font.Style property exists' );
    Assert.IsTrue( Prop.ValueKind = dvkSet, 'Property is set type' );
    Assert.AreEqual( '[fsBold, fsItalic]', Prop.RawValue, 'the whole set' );
  finally
    Doc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestParenthesizedLists;
var
  Doc               : TDfmDocument;
  Prop              : TDfmProperty;
  DfmText           : string;
begin
  DfmText           :=
    'object ComboBox1: TComboBox' + #13#10 +
    '  Items.Strings = (' + #13#10 +
    '    ''Item 1''' + #13#10 +
    '    ''Item 2''' + #13#10 +
    '    ''Item 3'')' + #13#10 +
    'end' + #13#10;

  Doc               := TDelphiDfmParser.Parse( DfmText );
  try
    Prop            := Doc.Root.FindProperty( 'Items.Strings' );
    Assert.IsNotNull( Prop, 'Items.Strings property exists' );
    Assert.IsTrue( Prop.ValueKind = dvkParenList, 'Property is paren list type' );
    Assert.AreEqual( '(' + #13#10 +
      '    ''Item 1''' + #13#10 +
      '    ''Item 2''' + #13#10 +
      '    ''Item 3'')', Prop.RawValue, 'all three items' );
  finally
    Doc.Free;
  end;
end;

{ Edge Case Tests }

procedure TTestDelphiDfmParser.TestEmptyDfm;
var
  Doc               : TDfmDocument;
  DfmText           : string;
begin
  DfmText           :=
    'object Form1: TForm1' + #13#10 +
    'end' + #13#10;

  Doc               := TDelphiDfmParser.Parse( DfmText );
  try
    Assert.AreEqual( 'Form1', Doc.Root.Name, 'Root name' );
    Assert.AreEqual<Integer>( 0, Doc.Root.Properties.Count, 'No properties' );
    Assert.AreEqual<Integer>( 0, Doc.Root.Children.Count, 'No children' );
  finally
    Doc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestComponentWithNoProperties;
var
  Doc               : TDfmDocument;
  DfmText           : string;
begin
  DfmText           :=
    'object Form1: TForm1' + #13#10 +
    '  object Panel1: TPanel' + #13#10 +
    '  end' + #13#10 +
    'end' + #13#10;

  Doc               := TDelphiDfmParser.Parse( DfmText );
  try
    Assert.AreEqual<Integer>( 1, Doc.Root.Children.Count, 'Has 1 child' );
    Assert.AreEqual<Integer>( 0, Doc.Root.Children[ 0 ].Properties.Count, 'Child has no properties' );
  finally
    Doc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestComponentWithNoChildren;
var
  Doc               : TDfmDocument;
  DfmText           : string;
begin
  DfmText           :=
    'object Form1: TForm1' + #13#10 +
    '  Caption = ''Test''' + #13#10 +
    '  Width = 800' + #13#10 +
    'end' + #13#10;

  Doc               := TDelphiDfmParser.Parse( DfmText );
  try
    Assert.AreEqual<Integer>( 2, Doc.Root.Properties.Count, 'Has properties' );
    Assert.AreEqual<Integer>( 0, Doc.Root.Children.Count, 'Has no children' );
  finally
    Doc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestEscapedQuotes;
var
  Doc               : TDfmDocument;
  Prop              : TDfmProperty;
  DfmText           : string;
begin
  DfmText           :=
    'object Form1: TForm1' + #13#10 +
    '  Caption = ''It''''s OK''' + #13#10 +
    'end' + #13#10;

  Doc               := TDelphiDfmParser.Parse( DfmText );
  try
    Prop            := Doc.Root.FindProperty( 'Caption' );
    Assert.IsNotNull( Prop, 'Caption exists' );
    Assert.AreEqual( '''It''''s OK''', Prop.RawValue, 'the escaped quote is kept doubled, the value whole' );
  finally
    Doc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestHexColorValues;
var
  Doc               : TDfmDocument;
  Prop              : TDfmProperty;
  DfmText           : string;
begin
  DfmText           :=
    'object Form1: TForm1' + #13#10 +
    '  Color = $00FF00FF' + #13#10 +
    'end' + #13#10;

  Doc               := TDelphiDfmParser.Parse( DfmText );
  try
    Prop            := Doc.Root.FindProperty( 'Color' );
    Assert.IsNotNull( Prop, 'Color property exists' );
    Assert.AreEqual( '$00FF00FF', Prop.RawValue, 'Hex value preserved' );
  finally
    Doc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestEmptySet;
var
  Doc               : TDfmDocument;
  Prop              : TDfmProperty;
  DfmText           : string;
begin
  DfmText           :=
    'object Form1: TForm1' + #13#10 +
    '  Font.Style = []' + #13#10 +
    'end' + #13#10;

  Doc               := TDelphiDfmParser.Parse( DfmText );
  try
    Prop            := Doc.Root.FindProperty( 'Font.Style' );
    Assert.IsNotNull( Prop, 'Font.Style exists' );
    Assert.AreEqual( '[]', Prop.RawValue, 'Empty set preserved' );
  finally
    Doc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestNegativeNumbers;
var
  Doc               : TDfmDocument;
  Prop              : TDfmProperty;
  DfmText           : string;
begin
  DfmText           :=
    'object Form1: TForm1' + #13#10 +
    '  Left = -100' + #13#10 +
    '  Top = -50' + #13#10 +
    'end' + #13#10;

  Doc               := TDelphiDfmParser.Parse( DfmText );
  try
    Prop            := Doc.Root.FindProperty( 'Left' );
    Assert.IsNotNull( Prop, 'Left exists' );
    Assert.AreEqual( '-100', Prop.RawValue, 'Negative number preserved' );
  finally
    Doc.Free;
  end;
end;

{ File Round-Trip Tests }

procedure TTestDelphiDfmParser.TestFileRoundTrip_Simple;
var
  FileName          : string;
  Original, Serialized: string;
  Doc               : TDfmDocument;
begin
  FileName          := TestDataFile( 'Simple.dfm' );
  if not FileExists( FileName ) then
    Assert.Fail( 'TestData file missing: ' + FileName );

  Original          := TFile.ReadAllText( FileName, TEncoding.UTF8 );
  Doc               := TDelphiDfmParser.Parse( Original );
  try
    Serialized      := TDelphiDfmParser.Serialize( Doc );
    Assert.AreEqual( Original, Serialized, 'File round-trip must be lossless' );
  finally
    Doc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestFileRoundTrip_Nested;
var
  FileName          : string;
  Original, Serialized: string;
  Doc               : TDfmDocument;
begin
  FileName          := TestDataFile( 'Nested.dfm' );
  if not FileExists( FileName ) then
    Assert.Fail( 'TestData file missing: ' + FileName );

  Original          := TFile.ReadAllText( FileName, TEncoding.UTF8 );
  Doc               := TDelphiDfmParser.Parse( Original );
  try
    Serialized      := TDelphiDfmParser.Serialize( Doc );
    Assert.AreEqual( Original, Serialized, 'File round-trip must be lossless' );
  finally
    Doc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestFileRoundTrip_Binary;
var
  FileName          : string;
  Original, Serialized: string;
  Doc               : TDfmDocument;
begin
  FileName          := TestDataFile( 'Binary.dfm' );
  if not FileExists( FileName ) then
    Assert.Fail( 'TestData file missing: ' + FileName );

  Original          := TFile.ReadAllText( FileName, TEncoding.UTF8 );
  Doc               := TDelphiDfmParser.Parse( Original );
  try
    Serialized      := TDelphiDfmParser.Serialize( Doc );
    Assert.AreEqual( Original, Serialized, 'Binary file round-trip must be lossless' );
  finally
    Doc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestFileRoundTrip_Collections;
var
  FileName          : string;
  Original, Serialized: string;
  Doc               : TDfmDocument;
begin
  FileName          := TestDataFile( 'Collections.dfm' );
  if not FileExists( FileName ) then
    Assert.Fail( 'TestData file missing: ' + FileName );

  Original          := TFile.ReadAllText( FileName, TEncoding.UTF8 );
  Doc               := TDelphiDfmParser.Parse( Original );
  try
    Serialized      := TDelphiDfmParser.Serialize( Doc );
    Assert.AreEqual( Original, Serialized, 'Collections file round-trip must be lossless' );
  finally
    Doc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestFileRoundTrip_MultiLineStrings;
var
  FileName          : string;
  Original, Serialized: string;
  Doc               : TDfmDocument;
begin
  FileName          := TestDataFile( 'MultiLineStrings.dfm' );
  if not FileExists( FileName ) then
    Assert.Fail( 'TestData file missing: ' + FileName );

  Original          := TFile.ReadAllText( FileName, TEncoding.UTF8 );
  Doc               := TDelphiDfmParser.Parse( Original );
  try
    Serialized      := TDelphiDfmParser.Serialize( Doc );
    Assert.AreEqual( Original, Serialized, 'MultiLine strings file round-trip must be lossless' );
  finally
    Doc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestFileRoundTrip_Complex;
var
  FileName          : string;
  Original, Serialized: string;
  Doc               : TDfmDocument;
begin
  FileName          := TestDataFile( 'Complex.dfm' );
  if not FileExists( FileName ) then
    Assert.Fail( 'TestData file missing: ' + FileName );

  Original          := TFile.ReadAllText( FileName, TEncoding.UTF8 );
  Doc               := TDelphiDfmParser.Parse( Original );
  try
    Serialized      := TDelphiDfmParser.Serialize( Doc );
    Assert.AreEqual( Original, Serialized, 'Complex file round-trip must be lossless' );
  finally
    Doc.Free;
  end;
end;

{ Real-World File Tests }

procedure TTestDelphiDfmParser.TestFileRoundTrip_RealWorld_BackupDialog;
var
  FileName          : string;
  Original, Serialized: string;
  Doc               : TDfmDocument;
begin
  FileName          := TestDataFile( 'RealWorld_BackupDialog.dfm' );
  if not FileExists( FileName ) then
    Assert.Fail( 'Real-world TestData file missing ( COPY-REAL-WORLD-TESTS.bat restores it ): ' + FileName );

  Original          := TFile.ReadAllText( FileName, TEncoding.UTF8 );
  Doc               := TDelphiDfmParser.Parse( Original );
  try
    Serialized      := TDelphiDfmParser.Serialize( Doc );
    Assert.AreEqual( Original, Serialized, 'Real-world BackupDialog round-trip must be lossless' );
  finally
    Doc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestFileRoundTrip_RealWorld_DataModule;
var
  FileName          : string;
  Original, Serialized: string;
  Doc               : TDfmDocument;
begin
  FileName          := TestDataFile( 'RealWorld_DataModule.dfm' );
  if not FileExists( FileName ) then
    Assert.Fail( 'Real-world TestData file missing ( COPY-REAL-WORLD-TESTS.bat restores it ): ' + FileName );

  Original          := TFile.ReadAllText( FileName, TEncoding.UTF8 );
  Doc               := TDelphiDfmParser.Parse( Original );
  try
    Serialized      := TDelphiDfmParser.Serialize( Doc );
    Assert.AreEqual( Original, Serialized, 'Real-world DataModule round-trip must be lossless' );
  finally
    Doc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestFileRoundTrip_RealWorld_LoginDialog;
var
  FileName          : string;
  Original, Serialized: string;
  Doc               : TDfmDocument;
begin
  FileName          := TestDataFile( 'RealWorld_LoginDialog.dfm' );
  if not FileExists( FileName ) then
    Assert.Fail( 'Real-world TestData file missing ( COPY-REAL-WORLD-TESTS.bat restores it ): ' + FileName );

  Original          := TFile.ReadAllText( FileName, TEncoding.UTF8 );
  Doc               := TDelphiDfmParser.Parse( Original );
  try
    Serialized      := TDelphiDfmParser.Serialize( Doc );
    Assert.AreEqual( Original, Serialized, 'Real-world LoginDialog round-trip must be lossless' );
  finally
    Doc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestFileRoundTrip_RealWorld_PrintForm;
var
  FileName          : string;
  Original, Serialized: string;
  Doc               : TDfmDocument;
begin
  FileName          := TestDataFile( 'RealWorld_PrintForm.dfm' );
  if not FileExists( FileName ) then
    Assert.Fail( 'Real-world TestData file missing ( COPY-REAL-WORLD-TESTS.bat restores it ): ' + FileName );

  Original          := TFile.ReadAllText( FileName, TEncoding.UTF8 );
  Doc               := TDelphiDfmParser.Parse( Original );
  try
    Serialized      := TDelphiDfmParser.Serialize( Doc );
    Assert.AreEqual( Original, Serialized, 'Real-world PrintForm round-trip must be lossless' );
  finally
    Doc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestFileRoundTrip_RealWorld_StatusViewer;
var
  FileName          : string;
  Original, Serialized: string;
  Doc               : TDfmDocument;
begin
  FileName          := TestDataFile( 'RealWorld_StatusViewer.dfm' );
  if not FileExists( FileName ) then
    Assert.Fail( 'Real-world TestData file missing ( COPY-REAL-WORLD-TESTS.bat restores it ): ' + FileName );

  Original          := TFile.ReadAllText( FileName, TEncoding.UTF8 );
  Doc               := TDelphiDfmParser.Parse( Original );
  try
    Serialized      := TDelphiDfmParser.Serialize( Doc );
    Assert.AreEqual( Original, Serialized, 'Real-world StatusViewer round-trip must be lossless' );
  finally
    Doc.Free;
  end;
end;

{ Brackets inside string literals }

procedure TTestDelphiDfmParser.TestBracketInStringDoesNotSwallowNextProperty;
begin
  var sDfm          :=
    'object Form1: TForm1' + #13#10 +
    '  Caption = ''Save (F2)''' + #13#10 +
    '  Hint = ''a {b'' + ''<c''' + #13#10 +
    '  Width = 80' + #13#10 +
    'end' + #13#10;

  var oDoc          := TDelphiDfmParser.Parse( sDfm );
  try
    Assert.AreEqual<Integer>( 3, oDoc.Root.Properties.Count, 'Caption, Hint and Width are three properties' );
    Assert.AreEqual( '''Save (F2)''', oDoc.Root.FindProperty( 'Caption' ).RawValue, False );
    Assert.AreEqual( '''a {b'' + ''<c''', oDoc.Root.FindProperty( 'Hint' ).RawValue, False );
    Assert.IsTrue( oDoc.Root.FindProperty( 'Caption' ).ValueKind = dvkString, 'Caption is a string value' );
    Assert.IsNotNull( oDoc.Root.FindProperty( 'Width' ), 'Width is its own property' );
    Assert.AreEqual( sDfm, TDelphiDfmParser.Serialize( oDoc ), False );
  finally
    oDoc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestCloseParenInStringKeepsListOpen;
begin
  var sDfm          :=
    'object Form1: TForm1' + #13#10 +
    '  Items.Strings = (' + #13#10 +
    '    ''a)''' + #13#10 +
    '    ''b'')' + #13#10 +
    '  Tag = 1' + #13#10 +
    'end' + #13#10;

  var oDoc          := TDelphiDfmParser.Parse( sDfm );
  try
    Assert.AreEqual<Integer>( 2, oDoc.Root.Properties.Count, 'Items.Strings and Tag' );
    Assert.AreEqual( '(' + #13#10 + '    ''a)''' + #13#10 + '    ''b'')', oDoc.Root.FindProperty( 'Items.Strings' ).RawValue, False );
    Assert.AreEqual( '1', oDoc.Root.FindProperty( 'Tag' ).RawValue, False );
    Assert.AreEqual( sDfm, TDelphiDfmParser.Serialize( oDoc ), False );
  finally
    oDoc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestAngleInCollectionItemString;
begin
  var sDfm          :=
    'object Form1: TForm1' + #13#10 +
    '  Columns = <' + #13#10 +
    '    item' + #13#10 +
    '      Caption = ''x < 5''' + #13#10 +
    '    end>' + #13#10 +
    '  Left = 7' + #13#10 +
    'end' + #13#10;

  var oDoc          := TDelphiDfmParser.Parse( sDfm );
  try
    Assert.AreEqual<Integer>( 2, oDoc.Root.Properties.Count, 'Columns and Left' );
    Assert.IsTrue( oDoc.Root.FindProperty( 'Columns' ).ValueKind = dvkCollection, 'Columns is a collection' );
    Assert.AreEqual( '7', oDoc.Root.FindProperty( 'Left' ).RawValue, False );
    Assert.AreEqual( sDfm, TDelphiDfmParser.Serialize( oDoc ), False );
  finally
    oDoc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestPlusContinuationOnlyOutsideString;
begin
  var sDfm          :=
    'object Form1: TForm1' + #13#10 +
    '  Caption = ''one'' +' + #13#10 +
    '    ''two''' + #13#10 +
    '  Hint = ''ends with +''' + #13#10 +
    '  Tag = 3' + #13#10 +
    'end' + #13#10;

  var oDoc          := TDelphiDfmParser.Parse( sDfm );
  try
    Assert.AreEqual<Integer>( 3, oDoc.Root.Properties.Count, 'Caption, Hint and Tag' );
    Assert.AreEqual( '''one'' +' + #13#10 + '    ''two''', oDoc.Root.FindProperty( 'Caption' ).RawValue, False );
    Assert.AreEqual( '''ends with +''', oDoc.Root.FindProperty( 'Hint' ).RawValue, False );
    Assert.AreEqual( sDfm, TDelphiDfmParser.Serialize( oDoc ), False );
  finally
    oDoc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestInheritedOrderIndex;
begin
  var sDfm          :=
    'inherited Form2: TForm2' + #13#10 +
    '  inherited Panel1: TPanel [3]' + #13#10 +
    '  end' + #13#10 +
    'end' + #13#10;

  var oDoc          := TDelphiDfmParser.Parse( sDfm );
  try
    var oPanel      := oDoc.Root.Children[ 0 ];
    Assert.AreEqual( 'TPanel', oPanel.TypeName, False );
    Assert.AreEqual( '3', oPanel.OrderIndex, False );
    Assert.AreEqual( '', oDoc.Root.OrderIndex, False );
    Assert.AreEqual( sDfm, TDelphiDfmParser.Serialize( oDoc ), False );
  finally
    oDoc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestValueOnNextLineRoundTrips;
begin
  var sDfm          :=
    'object Form1: TForm1' + #13#10 +
    '  Caption =' + #13#10 +
    '    ''A long caption that the IDE wrapped'' +' + #13#10 +
    '    '' onto two lines''' + #13#10 +
    '  Tag = 2' + #13#10 +
    'end' + #13#10;

  var oDoc          := TDelphiDfmParser.Parse( sDfm );
  try
    Assert.AreEqual<Integer>( 2, oDoc.Root.Properties.Count, 'Caption and Tag' );
    Assert.AreEqual( '2', oDoc.Root.FindProperty( 'Tag' ).RawValue, False );
    Assert.AreEqual( sDfm, TDelphiDfmParser.Serialize( oDoc ), False );
  finally
    oDoc.Free;
  end;
end;

procedure TTestDelphiDfmParser.TestStrayClosingBracketDoesNotSwallowFile;
begin
  var sDfm          :=
    'object Form1: TForm1' + #13#10 +
    '  Foo = )' + #13#10 +
    '  object Panel1: TPanel' + #13#10 +
    '    Tag = 4' + #13#10 +
    '  end' + #13#10 +
    'end' + #13#10;

  var oDoc          := TDelphiDfmParser.Parse( sDfm );
  try
    Assert.AreEqual( ')', oDoc.Root.FindProperty( 'Foo' ).RawValue, False );
    Assert.AreEqual<Integer>( 1, oDoc.Root.Children.Count, 'Panel1 is still a child' );
    Assert.AreEqual( '4', oDoc.Root.Children[ 0 ].FindProperty( 'Tag' ).RawValue, False );
    Assert.AreEqual( sDfm, TDelphiDfmParser.Serialize( oDoc ), False );
  finally
    oDoc.Free;
  end;
end;

{ Folder Sweep }

procedure TTestDelphiDfmParser.TestFileRoundTrip_EveryTestDataFile;
begin
  var sDir          := TestDataDir;
  var saFiles: TArray<string> := nil;

  if TDirectory.Exists( sDir ) then saFiles := TDirectory.GetFiles( sDir, '*.dfm' );

  if Length( saFiles ) = 0 then Assert.Fail( 'No .dfm files found in ' + sDir );

  for var sFileName in saFiles do
  begin
    var sOriginal := TFile.ReadAllText( sFileName, TEncoding.UTF8 );
    var oDoc        := TDelphiDfmParser.Parse( sOriginal );
    try
      Assert.AreEqual( sOriginal, TDelphiDfmParser.Serialize( oDoc ), 'Round-trip must be lossless: ' + ExtractFileName( sFileName ) );
    finally
      oDoc.Free;
    end;
  end;
end;

procedure TTestDelphiDfmParser.TestEndWithTrailingBlanksClosesObject;
begin
  var oDoc          := TDelphiDfmParser.Parse(
    'object Form1: TForm1'#13#10 +
    '  object Panel1: TPanel'#13#10 +
    '  end  '#13#10 +
    '  object Edit1: TEdit'#13#10 +
    '  end'#13#10 +
    'end'#13#10 );
  try
    Assert.AreEqual<Integer>( 2, oDoc.Root.Children.Count, 'Panel1 and Edit1 are both children of the form' );
  finally
    oDoc.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture( TTestDelphiDfmParser );

end.

