unit TestEmptyEventHandlerCoreDUnitX;

/// <summary>
/// DUnitX fixture for <c>EmptyEventHandlerCore</c>, the analyser behind the Empty Event Handler
/// Detector.  The report invites the user to delete what it lists, so a handler kept on purpose
/// must not be listed: an empty <c>OnExecute</c> keeps its action and every control using it
/// enabled, and a comment or directive in the body says the handler is meant to be there.
/// </summary>

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>DUnitX test fixture for the Empty Event Handler Detector's analyser.</summary>
  [ TestFixture ]
  TTestEmptyEventHandlerCore = class
  public
    /// <summary>
    /// Proves an empty <c>Click</c> handler is reported, with its class and the line of its
    /// <c>procedure</c> keyword: without it every "not reported" case below could pass on an
    /// analyser that reports nothing.
    /// </summary>
    [ Test ]
    procedure TestEmptyClickHandlerIsReported;
    /// <summary>
    /// Proves an empty <c>Execute</c> handler is not reported: deleting it disables its action
    /// ( <c>DisableIfNoHandler</c> ) and so every menu item and button using it.
    /// </summary>
    [ Test ]
    procedure TestEmptyExecuteHandlerIsNotReported;
    /// <summary>Proves a handler whose body holds only a comment is not reported: it was left on purpose.</summary>
    [ Test ]
    procedure TestHandlerWithOnlyCommentIsNotReported;
    /// <summary>Proves a handler whose body holds only a directive ( an include ) is not reported: the code is in the include.</summary>
    [ Test ]
    procedure TestHandlerWithOnlyDirectiveIsNotReported;
  end;

implementation

uses
  System.SysUtils, EmptyEventHandlerCore;

/// <summary>Wraps one method implementation in a minimal unit for the analyser.</summary>
/// <param name="AMethod">The method's full implementation text.</param>
/// <returns>The unit source as UTF-8.</returns>
function UnitWith( const AMethod: string ): UTF8String;
begin
  Result            := UTF8String( 'unit U;' + sLineBreak + 'interface' + sLineBreak + 'implementation' + sLineBreak +
    AMethod + sLineBreak + 'end.' );
end;

procedure TTestEmptyEventHandlerCore.TestEmptyClickHandlerIsReported;
begin
  var aFound        := TEmptyHandlerAnalyzer.AnalyzeUnit(
    UnitWith( 'procedure TForm1.Button1Click( Sender: TObject );' + sLineBreak + 'begin' + sLineBreak + 'end;' ),
    'C:\U.pas' );
  Assert.AreEqual( 1, Length( aFound ), 'the empty Click handler is reported' );
  Assert.AreEqual( 'Button1Click', aFound[ 0 ].MethodName );
  Assert.AreEqual( 'TForm1', aFound[ 0 ].ClassName );
  Assert.AreEqual( 4, aFound[ 0 ].LineNumber, 'the line of the procedure keyword' );
end;

procedure TTestEmptyEventHandlerCore.TestEmptyExecuteHandlerIsNotReported;
begin
  var aFound        := TEmptyHandlerAnalyzer.AnalyzeUnit(
    UnitWith( 'procedure TForm1.actFileExecute( Sender: TObject );' + sLineBreak + 'begin' + sLineBreak + 'end;' ),
    'C:\U.pas' );
  Assert.AreEqual( 0, Length( aFound ), 'an empty OnExecute keeps its action enabled, so it is not reported' );
end;

procedure TTestEmptyEventHandlerCore.TestHandlerWithOnlyCommentIsNotReported;
begin
  var aFound        := TEmptyHandlerAnalyzer.AnalyzeUnit(
    UnitWith( 'procedure TForm1.Edit1Change( Sender: TObject );' + sLineBreak + 'begin' + sLineBreak +
      '  // Nothing to do: assigned so the designer keeps the link.' + sLineBreak + 'end;' ),
    'C:\U.pas' );
  Assert.AreEqual( 0, Length( aFound ), 'a handler holding a comment was left on purpose' );
end;

procedure TTestEmptyEventHandlerCore.TestHandlerWithOnlyDirectiveIsNotReported;
begin
  var aFound        := TEmptyHandlerAnalyzer.AnalyzeUnit(
    UnitWith( 'procedure TForm1.Edit1Change( Sender: TObject );' + sLineBreak + 'begin' + sLineBreak +
      '  {$I Edit1Change.inc}' + sLineBreak + 'end;' ),
    'C:\U.pas' );
  Assert.AreEqual( 0, Length( aFound ), 'a handler holding an include has its code in the include' );
end;

initialization
  TDUnitX.RegisterTestFixture( TTestEmptyEventHandlerCore );

end.
