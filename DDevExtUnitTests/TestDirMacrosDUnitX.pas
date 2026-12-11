unit TestDirMacrosDUnitX;

/// <summary>
/// DUnitX test fixture for <c>DirMacros.ExpandDirMacroText</c>, the scanner behind
/// IDEUtils.ExpandDirMacros, and for <c>FrmBase.IsSkippableDfmReadError</c>, the filter behind the
/// form and frame base classes' DFM reader-error handlers.
/// </summary>

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>DUnitX test fixture exercising <c>DirMacros</c> and <c>FrmBase.IsSkippableDfmReadError</c>.</summary>
  [ TestFixture ]
  TTestDirMacros = class
  public
    /// <summary>Proves known macros are replaced, by upper-cased name, wherever they stand.</summary>
    [ Test ]
    procedure TestKnownMacrosAreReplaced;
    /// <summary>
    /// Proves an unknown macro is left as written.  It was deleted, so <c>$(Unknown)\Source</c>
    /// became <c>\Source</c>, a real folder at the root of the current drive.
    /// </summary>
    [ Test ]
    procedure TestUnknownMacroIsKept;
    /// <summary>Proves an unterminated <c>$(</c> and a lone <c>$</c> are copied unchanged.</summary>
    [ Test ]
    procedure TestUnterminatedMacroIsKept;
    /// <summary>Proves a value is not scanned again, so a value holding <c>$(X)</c> stays literal.</summary>
    [ Test ]
    procedure TestValueIsNotRescanned;
    /// <summary>
    /// Proves the reader-error filter skips only a property this VCL lacks or a value it cannot
    /// take ( a form from a newer IDE ).  Every error used to be skipped, so a missing class or a
    /// damaged stream gave a half-loaded form and never reached EurekaLog.
    /// </summary>
    [ Test ]
    procedure TestOnlyNewerIdeReadErrorsAreSkipped;
  end;

implementation

uses
  System.SysUtils, System.RTLConsts, DirMacros, FrmBase;

/// <summary>Resolver for the tests: PLATFORM is Win64, CONFIG is Release, LOOP is '$(PLATFORM)'.</summary>
/// <param name="Name">Upper-cased macro name.</param>
/// <param name="Value">Receives the value.</param>
/// <returns>True for the three known names.</returns>
function TestResolve( const Name: string; out Value: string ): Boolean;
begin
  Result            := True;
  if Name = 'PLATFORM' then
    Value           := 'Win64'
  else if Name = 'CONFIG' then
    Value           := 'Release'
  else if Name = 'LOOP' then
    Value           := '$(PLATFORM)'
  else
    Result          := False;
end;

procedure TTestDirMacros.TestKnownMacrosAreReplaced;
begin
  Assert.AreEqual( 'C:\Lib\Win64\Release\x', ExpandDirMacroText( 'C:\Lib\$(Platform)\$(CONFIG)\x', TestResolve ) );
  Assert.AreEqual( 'Win64', ExpandDirMacroText( '$(platform)', TestResolve ) );
end;

procedure TTestDirMacros.TestUnknownMacroIsKept;
begin
  Assert.AreEqual( '$(Unknown)\Source\Win64', ExpandDirMacroText( '$(Unknown)\Source\$(Platform)', TestResolve ) );
end;

procedure TTestDirMacros.TestUnterminatedMacroIsKept;
begin
  Assert.AreEqual( 'C:\Win64\$(Config', ExpandDirMacroText( 'C:\$(Platform)\$(Config', TestResolve ) );
  Assert.AreEqual( 'C:\$\a$', ExpandDirMacroText( 'C:\$\a$', TestResolve ) );
end;

procedure TTestDirMacros.TestValueIsNotRescanned;
begin
  Assert.AreEqual( 'x\$(PLATFORM)\y', ExpandDirMacroText( 'x\$(Loop)\y', TestResolve ) );
end;

/// <summary>The message OnError receives for a property: TReader.ReadProperty wraps the reason.</summary>
/// <param name="AReason">The reason, as the reader raised it.</param>
/// <returns>'Error reading lblCaption.StyleName: ' followed by AReason.</returns>
function ReaderMessage( const AReason: string ): string;
begin
  Result            := Format( SPropertyException, [ 'lblCaption', '.', 'StyleName', AReason ] );
end;

procedure TTestDirMacros.TestOnlyNewerIdeReadErrorsAreSkipped;
begin
  Assert.IsTrue( IsSkippableDfmReadError( ReaderMessage( Format( SUnknownProperty, [ 'StyleName' ] ) ) ), 'unknown property' );
  Assert.IsTrue( IsSkippableDfmReadError( ReaderMessage( SInvalidPropertyValue ) ), 'invalid property value' );
  Assert.IsTrue( IsSkippableDfmReadError( Format( SUnknownProperty, [ 'StyleName' ] ) ), 'unknown property, unwrapped' );
  Assert.IsFalse( IsSkippableDfmReadError( ReaderMessage( SInvalidImage ) ), 'wrapped damaged stream' );
  Assert.IsFalse( IsSkippableDfmReadError( Format( SClassNotFound, [ 'TFancyButton' ] ) ), 'class not found' );
  Assert.IsFalse( IsSkippableDfmReadError( SInvalidImage ), 'damaged stream' );
  Assert.IsFalse( IsSkippableDfmReadError( '' ), 'empty' );
end;

initialization
  TDUnitX.RegisterTestFixture( TTestDirMacros );

end.
