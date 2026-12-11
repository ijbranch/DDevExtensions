unit TestStartParameterClassesDUnitX;

/// <summary>
/// DUnitX fixture for <c>StartParameterClasses</c>, the reader and writer of the Start Parameters
/// <c>.params</c> files.  It proves that a file macro written by the plug-in reads back as written, that a
/// file written by an older build still reads, and that a parameter's resolved value follows its macros
/// rather than keeping the first value it was resolved to.  Each test works in a fresh temporary folder.
/// </summary>

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>Tests that <c>.params</c> files round-trip and that resolved parameter values are current.</summary>
  [ TestFixture ]
  TTestStartParameterClasses = class
  private
    /// <summary>Temporary folder holding this test's files.</summary>
    FFolder: string;
    /// <summary>The <c>.params</c> file under test.</summary>
    FFileName: string;
    /// <summary>Writes a <c>.params</c> file whose root element holds the given items.</summary>
    /// <param name="AItems">The XML of the items inside <c>&lt;StartParameters&gt;</c>.</param>
    procedure WriteParamsFile( const AItems: string );
    /// <summary>Returns the text of the <c>.params</c> file.</summary>
    /// <returns>The file's text.</returns>
    function ParamsFileText: string;
  public
    /// <summary>Initialises COM for MSXML and creates the temporary folder.</summary>
    [ Setup ]
    procedure Setup;
    /// <summary>Deletes the temporary folder and releases COM.</summary>
    [ TearDown ]
    procedure TearDown;

    /// <summary>
    /// A file macro the plug-in creates is saved with the <c>FromFile</c> attribute the reader looks for, and
    /// loads back as a file macro.  It was saved as <c>FormFile</c>, so it loaded back as a broken value macro.
    /// </summary>
    [ Test ]
    procedure TestNewFileMacroSavedAsFromFile;
    /// <summary>
    /// Changing a loaded file macro's file name changes the file it reads after a save and reload.  The new
    /// name went to <c>FormFile</c> and the old <c>FromFile</c> stayed, so the reload read the old file.
    /// </summary>
    [ Test ]
    procedure TestChangedFileNameSurvivesReload;
    /// <summary>
    /// Turning a loaded file macro into a value macro removes its <c>FromFile</c>, <c>Line</c> and <c>RegEx</c>,
    /// so it reloads as a value macro.  Only <c>FormFile</c> was cleared, so it reloaded as the file macro.
    /// </summary>
    [ Test ]
    procedure TestFileMacroTurnedIntoValueSurvivesReload;
    /// <summary>
    /// A file an older build wrote still reads: a file macro it saved with only <c>FormFile</c> loads as that
    /// file macro, and the junk <c>FormFile</c> beside a real <c>FromFile</c> is dropped at the next save.
    /// </summary>
    [ Test ]
    procedure TestOlderBuildsFormFileStillReads;
    /// <summary>
    /// A node with both attributes was last saved by an older build ( this build drops <c>FormFile</c> when it saves ),
    /// which wrote a changed file name to <c>FormFile</c> and left the old <c>FromFile</c> beside it: the newer
    /// <c>FormFile</c> is read, not the stale <c>FromFile</c>.
    /// </summary>
    [ Test ]
    procedure TestOlderBuildsNewerFormFileWins;
    /// <summary>
    /// An older build that turned a file macro into text kept the stale <c>FormFile</c> beside the new text when the
    /// node had no <c>FromFile</c>: it loads as the value macro, without a load error, and is not revived as the old
    /// file macro.  An older build always saves a file macro with no text.
    /// </summary>
    [ Test ]
    procedure TestOlderBuildsStaleFormFileBesideTextIsAValue;
    /// <summary>
    /// A parameter's resolved value follows the file its macro reads: after the file changes, the next
    /// <c>ResolvedValue</c> gives the new content.  It was cached at first use and never refreshed.
    /// </summary>
    [ Test ]
    procedure TestResolvedValueFollowsMacroFile;
    /// <summary>
    /// A parameter's resolved value follows its own <c>Value</c>: setting a new value changes the next
    /// <c>ResolvedValue</c>.  The cached first value was returned instead.
    /// </summary>
    [ Test ]
    procedure TestResolvedValueFollowsNewValue;
    /// <summary>
    /// A macro can be renamed when its value equals its old name.  <c>SetName</c> compared the value with the old
    /// name instead of the new name with it, so that rename was skipped.
    /// </summary>
    [ Test ]
    procedure TestRenameMacroWhoseValueIsItsName;
  end;

implementation

uses
  Winapi.ActiveX, System.SysUtils, System.Classes, System.IOUtils, StartParameterClasses;

procedure TTestStartParameterClasses.Setup;
begin
  CoInitializeEx( nil, COINIT_APARTMENTTHREADED );
  FFolder           := TPath.Combine( TPath.GetTempPath, 'DDevExtParamsTest-' + TGUID.NewGuid.ToString );
  TDirectory.CreateDirectory( FFolder );
  FFileName         := TPath.Combine( FFolder, 'Project.params' );
end;

procedure TTestStartParameterClasses.TearDown;
begin
  if TDirectory.Exists( FFolder ) then
    TDirectory.Delete( FFolder, True );
  CoUninitialize;
  // the fixture outlives the test: a string kept here counts as memory the test leaked
  FFolder           := '';
  FFileName         := '';
end;

procedure TTestStartParameterClasses.WriteParamsFile( const AItems: string );
begin
  TFile.WriteAllText( FFileName, '<?xml version="1.0" encoding="utf-8"?>'#13#10 + '<StartParameters>'#13#10 + AItems +
    #13#10'</StartParameters>'#13#10, TEncoding.UTF8 );
end;

function TTestStartParameterClasses.ParamsFileText: string;
begin
  Result            := TFile.ReadAllText( FFileName );
end;

procedure TTestStartParameterClasses.TestNewFileMacroSavedAsFromFile;
begin
  var List          := TStartParamList.Create( nil );
  try
    var Macro       := TStartParamMacro( List.Add( TStartParamMacro.Create( List ) ) );
    Macro.Name      := 'PW';
    Macro.Kind      := mkFile;
    Macro.FileName  := 'pw.txt';
    List.SaveToFile( FFileName );
  finally
    List.Free;
  end;

  Assert.Contains( ParamsFileText, 'FromFile="pw.txt"', False );
  Assert.DoesNotContain( ParamsFileText, 'FormFile', False );

  List              := TStartParamList.Create( nil );
  try
    List.LoadFromFile( FFileName );
    Assert.AreEqual( 1, List.Count );
    var Loaded      := List[ 0 ] as TStartParamMacro;
    Assert.AreEqual( mkFile, Loaded.Kind );
    Assert.AreEqual( 'pw.txt', Loaded.FileName, False );
  finally
    List.Free;
  end;
end;

procedure TTestStartParameterClasses.TestChangedFileNameSurvivesReload;
begin
  WriteParamsFile( '  <Macro Name="PW" FromFile="old.txt" Line="2"/>' );

  var List          := TStartParamList.Create( nil );
  try
    List.LoadFromFile( FFileName );
    ( List[ 0 ] as TStartParamMacro ).FileName := 'new.txt';
    List.Save;
  finally
    List.Free;
  end;

  List              := TStartParamList.Create( nil );
  try
    List.LoadFromFile( FFileName );
    var Macro       := List[ 0 ] as TStartParamMacro;
    Assert.AreEqual( 'new.txt', Macro.FileName, False );
    Assert.AreEqual( '2', Macro.Line, False );
  finally
    List.Free;
  end;
  Assert.DoesNotContain( ParamsFileText, 'old.txt', False );
end;

procedure TTestStartParameterClasses.TestFileMacroTurnedIntoValueSurvivesReload;
begin
  WriteParamsFile( '  <Macro Name="PW" FromFile="pw.txt" Line="4" RegEx="[A-Z]+"/>' );

  var List          := TStartParamList.Create( nil );
  try
    List.LoadFromFile( FFileName );
    var Macro       := List[ 0 ] as TStartParamMacro;
    Macro.FileName  := '';
    Macro.Kind      := mkValue;
    Macro.Value     := 'secret';
    List.Save;
  finally
    List.Free;
  end;

  List              := TStartParamList.Create( nil );
  try
    List.LoadFromFile( FFileName );
    var Loaded      := List[ 0 ] as TStartParamMacro;
    Assert.AreEqual( mkValue, Loaded.Kind );
    Assert.AreEqual( 'secret', Loaded.Value, False );
    Assert.AreEqual( '', Loaded.FileName, False );
  finally
    List.Free;
  end;
  Assert.DoesNotContain( ParamsFileText, 'pw.txt', False );
end;

procedure TTestStartParameterClasses.TestOlderBuildsFormFileStillReads;
begin
  WriteParamsFile( '  <Macro Name="A" FormFile="a.txt"/>'#13#10 + '  <Macro Name="B" FromFile="b.txt" FormFile="b.txt"/>' );

  var List          := TStartParamList.Create( nil );
  try
    List.LoadFromFile( FFileName );
    var MacroA      := List[ 0 ] as TStartParamMacro;
    Assert.AreEqual( mkFile, MacroA.Kind );
    Assert.AreEqual( 'a.txt', MacroA.FileName, False );
    var MacroB      := List[ 1 ] as TStartParamMacro;
    Assert.AreEqual( mkFile, MacroB.Kind );
    Assert.AreEqual( 'b.txt', MacroB.FileName, False );
    // Save rewrites every item's node, so both are written as the reader expects.
    List.Save;
  finally
    List.Free;
  end;

  Assert.DoesNotContain( ParamsFileText, 'FormFile', False );
  Assert.Contains( ParamsFileText, 'FromFile="a.txt"', False );
  Assert.Contains( ParamsFileText, 'FromFile="b.txt"', False );
end;

procedure TTestStartParameterClasses.TestOlderBuildsNewerFormFileWins;
begin
  WriteParamsFile( '  <Macro Name="B" FromFile="old.txt" FormFile="new.txt"/>' );

  var List          := TStartParamList.Create( nil );
  try
    List.LoadFromFile( FFileName );
    var Macro       := List[ 0 ] as TStartParamMacro;
    Assert.AreEqual( mkFile, Macro.Kind );
    Assert.AreEqual( 'new.txt', Macro.FileName, False );
  finally
    List.Free;
  end;
end;

procedure TTestStartParameterClasses.TestOlderBuildsStaleFormFileBesideTextIsAValue;
begin
  WriteParamsFile( '  <Macro Name="B" FormFile="old.txt">typed</Macro>' );

  var List          := TStartParamList.Create( nil );
  try
    List.LoadFromFile( FFileName );
    var Macro       := List[ 0 ] as TStartParamMacro;
    Assert.AreEqual( mkValue, Macro.Kind );
    Assert.AreEqual( 'typed', Macro.Value, False );
    Assert.AreEqual( '', Macro.FileName, False );
  finally
    List.Free;
  end;
end;

procedure TTestStartParameterClasses.TestResolvedValueFollowsMacroFile;
begin
  var ValueFile     := TPath.Combine( FFolder, 'value.txt' );
  TFile.WriteAllText( ValueFile, 'first'#13#10 );
  WriteParamsFile( '  <Macro Name="PW" FromFile="$(ParamFilePath)value.txt" Line="1"/>'#13#10 +
    '  <Param Name="P">-p $(PW)</Param>' );

  var List          := TStartParamList.Create( nil );
  try
    List.LoadFromFile( FFileName );
    var Param       := List.FindParam( 'P' );
    Assert.IsNotNull( Param );
    Assert.AreEqual( '-p first', Param.ResolvedValue, False );

    TFile.WriteAllText( ValueFile, 'second'#13#10 );
    Assert.AreEqual( '-p second', Param.ResolvedValue, False );
  finally
    List.Free;
  end;
end;

procedure TTestStartParameterClasses.TestResolvedValueFollowsNewValue;
begin
  WriteParamsFile( '  <Macro Name="DB">ProdDB</Macro>'#13#10 + '  <Param Name="P">-d $(DB)</Param>' );

  var List          := TStartParamList.Create( nil );
  try
    List.LoadFromFile( FFileName );
    var Param       := List.FindParam( 'P' );
    Assert.IsNotNull( Param );
    Assert.AreEqual( '-d ProdDB', Param.ResolvedValue, False );

    Param.Value     := '-x $(DB)';
    Assert.AreEqual( '-x ProdDB', Param.ResolvedValue, False );
  finally
    List.Free;
  end;
end;

procedure TTestStartParameterClasses.TestRenameMacroWhoseValueIsItsName;
begin
  var List          := TStartParamList.Create( nil );
  try
    var Macro       := TStartParamMacro( List.Add( TStartParamMacro.Create( List ) ) );
    Macro.Value     := 'Production';
    Macro.Name      := 'DB';
    Assert.AreEqual( 'DB', Macro.Name, False, 'the first name is taken' );
    Macro.Value     := 'DB';
    Macro.Name      := 'Database';
    Assert.AreEqual( 'Database', Macro.Name, False, 'renamed while the value equals the old name' );
  finally
    List.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture( TTestStartParameterClasses );

end.
