unit TestPluginConfigCoreDUnitX;

/// <summary>
/// DUnitX tests for <c>PluginConfigCore</c>: how DDevExtensions keeps its one settings file (every feature's
/// options) from being truncated by a crash or overwritten after a failed read.
/// </summary>

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>Fixture for the settings-file safety helpers.</summary>
  [ TestFixture ]
  TTestPluginConfigCore = class
  private
    /// <summary>A fresh folder for one test, under the temp folder.</summary>
    FFolder: string;
    /// <summary>Writes <paramref name="Text"/> to <paramref name="FileName"/> as UTF-8.</summary>
    /// <param name="FileName">Target file.</param>
    /// <param name="Text">Content.</param>
    procedure WriteText( const FileName, Text: string );
    /// <summary>Reads a UTF-8 file written by <see cref="WriteText"/>.</summary>
    /// <param name="FileName">Source file.</param>
    /// <returns>Its content.</returns>
    function ReadText( const FileName: string ): string;
  public
    /// <summary>Creates the per-test folder.</summary>
    [ Setup ]
    procedure Setup;
    /// <summary>Deletes the per-test folder.</summary>
    [ TearDown ]
    procedure TearDown;
    /// <summary>
    /// A missing attribute (the XML wrapper returns '' for it), Null and Unassigned carry no value; real values
    /// do.  The old test <c>Value &lt;&gt; Null</c> took '' for a value, and SetOrdProp('') raised.
    /// </summary>
    [ Test ]
    procedure TestXmlValuePresent;
    /// <summary>The quarantine name keeps the original name and appends the date and time.</summary>
    [ Test ]
    procedure TestQuarantineFileName;
    /// <summary>An unreadable settings file is moved aside with its bytes intact, so a later save cannot overwrite it.</summary>
    [ Test ]
    procedure TestQuarantineMovesFileIntact;
    /// <summary>A second quarantine in the same second does not overwrite the first one.</summary>
    [ Test ]
    procedure TestQuarantineNeverOverwritesEarlierQuarantine;
    /// <summary>The atomic replace swaps in the new content and leaves no temporary file behind.</summary>
    [ Test ]
    procedure TestReplaceFileAtomicallySwapsContent;
    /// <summary>A failed replace raises EInOutError, keeps the original content and removes the temporary file.</summary>
    [ Test ]
    procedure TestReplaceFileAtomicallyFailureKeepsOriginal;
    /// <summary>
    /// Every save gets its own temporary file beside the settings file: the 32-bit and 64-bit IDE share the settings
    /// file, and a fixed temporary name let one IDE's save replace the other's half-written one.
    /// </summary>
    [ Test ]
    procedure TestTempFileNamesAreUniqueAndBesideTheFile;
    /// <summary>
    /// A file that cannot be opened ( held exclusively by another process ) is reported as locked, not damaged, and
    /// the parser is never run, so the file is left alone instead of being moved aside.
    /// </summary>
    [ Test ]
    procedure TestLockedFileIsReportedLockedNotUnreadable;
    /// <summary>Content that never parses is reported unreadable after every attempt has been made.</summary>
    /// <exception cref="EParserError">Raised by the test's loader on purpose to simulate damaged content; the routine under test absorbs it.</exception>
    [ Test ]
    procedure TestBadContentIsUnreadableAfterAllAttempts;
    /// <summary>A file caught mid-write on the first attempt loads on a retry.</summary>
    /// <exception cref="EParserError">Raised by the test's loader on purpose to simulate a transient parse failure;
    /// the routine under test absorbs it.</exception>
    [ Test ]
    procedure TestRetryLoadsAfterTransientFailure;
    /// <summary>An empty file is unreadable, and the parser is not run on it.</summary>
    [ Test ]
    procedure TestEmptyFileIsUnreadable;
    /// <summary>
    /// With both IDEs open, the node this IDE changed is written from its document and every other node from the
    /// disk copy, so the other IDE's change to another feature survives this save ( it was reverted: the whole
    /// in-memory document was written ).  The changed name matches without regard to case.
    /// </summary>
    [ Test ]
    procedure TestMergeKeepsOtherIdesChangeToAnotherNode;
    /// <summary>A node only the disk copy has ( a feature first saved by the other IDE ) is kept, after ours.</summary>
    [ Test ]
    procedure TestMergeKeepsNodeOnlyOnDisk;
    /// <summary>A node only this IDE has is written even though it is not marked changed: nothing on disk replaces it.</summary>
    [ Test ]
    procedure TestMergeKeepsOurNodeAbsentFromDisk;
    /// <summary>
    /// The scanner finds a node's end past a quoted <c>&gt;</c>, a comment and a CDATA section that hold the node's own
    /// closing tag, and past nested and self-closing children, so the disk node is copied whole.
    /// </summary>
    [ Test ]
    procedure TestMergeCopiesDiskNodeWithNestedMarkupWhole;
    /// <summary>An empty, truncated or rootless disk copy leaves our document exactly as it is, so no setting is lost.</summary>
    [ Test ]
    procedure TestMergeWithUnreadableDiskKeepsOurs;
    /// <summary>
    /// Two documents written by the real XML backend ( indented, as the settings file is ) merge, and the result
    /// loads back with our changed node's value and the disk copy's value for the other node: the scanner reads
    /// what <c>SaveToFile</c> writes, and the merged text is a document the loader accepts.
    /// </summary>
    [ Test ]
    procedure TestMergeRoundTripsThroughXmlBackend;
    /// <summary>
    /// A root child whose name begins another's ( <c>Key</c> and <c>KeyBindings</c> ) is matched by its whole name: the
    /// changed <c>Key</c> comes from ours and the unchanged <c>KeyBindings</c> from the disk copy, each once.
    /// </summary>
    [ Test ]
    procedure TestMergeMatchesWholeNamesNotPrefixes;
    /// <summary>
    /// A disk node whose name differs only in case is the same node ( the loader's <c>FindNode</c> ignores case ), so
    /// it replaces ours once and is not appended as a second copy.
    /// </summary>
    [ Test ]
    procedure TestMergeMatchesDiskNodeIgnoringCase;
    /// <summary>
    /// A node an options page's OK marked changed but whose text is what this IDE last loaded or saved is dropped,
    /// so that OK no longer replaces the other IDE's newer copy; the node really changed is kept.
    /// </summary>
    [ Test ]
    procedure TestChangedNodesDropsANodeEqualToTheBaseline;
    /// <summary>A marked node the baseline lacks is new in this IDE, so it counts as changed.</summary>
    [ Test ]
    procedure TestChangedNodesKeepsANodeTheBaselineLacks;
    /// <summary>A second copy of a node, added since the baseline, is a change even though the first copy is equal.</summary>
    [ Test ]
    procedure TestChangedNodesCountsRepeatedNodes;
    /// <summary>
    /// With no usable baseline ( empty, or cut short ) every marked node counts as changed, which is the old
    /// behaviour of writing ours, so an unknown baseline never loses this IDE's change.
    /// </summary>
    [ Test ]
    procedure TestChangedNodesWithUnknownBaselineKeepsAll;
    /// <summary>
    /// A node an options page rebuilt and the XML backend re-indented ( spaces where the loaded file had tabs ) is not a
    /// change: only whitespace between tags differs.  Found live on 2026-12-10, when viewing a page reverted the
    /// other IDE's change to it.  A changed value inside the same re-indented node is still a change.
    /// </summary>
    [ Test ]
    procedure TestChangedNodesIgnoresIndentation;
  end;

implementation

uses
  System.SysUtils, System.Classes, System.IOUtils, System.Variants, System.DateUtils, SimpleXmlIntf, SimpleXmlDoc, PluginConfigCore;

procedure TTestPluginConfigCore.Setup;
begin
  FFolder           := TPath.Combine( TPath.GetTempPath, 'DDevExtTest-' + TGUID.NewGuid.ToString );
  ForceDirectories( FFolder );
end;

procedure TTestPluginConfigCore.TearDown;
begin
  if DirectoryExists( FFolder ) then
    TDirectory.Delete( FFolder, True );
  // the fixture outlives the test: a string kept here counts as memory the test leaked
  FFolder           := '';
end;

procedure TTestPluginConfigCore.WriteText( const FileName, Text: string );
begin
  TFile.WriteAllText( FileName, Text, TEncoding.UTF8 );
end;

function TTestPluginConfigCore.ReadText( const FileName: string ): string;
begin
  Result            := TFile.ReadAllText( FileName, TEncoding.UTF8 );
end;

procedure TTestPluginConfigCore.TestXmlValuePresent;
begin
  Assert.IsFalse( XmlValuePresent( '' ), 'a missing attribute reads as an empty string' );
  Assert.IsFalse( XmlValuePresent( Null ) );
  Assert.IsFalse( XmlValuePresent( Unassigned ) );
  Assert.IsTrue( XmlValuePresent( '0' ) );
  Assert.IsTrue( XmlValuePresent( 5 ) );
  Assert.IsTrue( XmlValuePresent( 'True' ) );
end;

procedure TTestPluginConfigCore.TestQuarantineFileName;
begin
  var Stamp         := EncodeDateTime( 2026, 11, 9, 7, 5, 3, 0 );
  Assert.AreEqual( 'C:\Cfg\DDevExtensionsD130.xml.corrupt-20261109-070503',
    QuarantineFileName( 'C:\Cfg\DDevExtensionsD130.xml', Stamp ) );
end;

procedure TTestPluginConfigCore.TestQuarantineMovesFileIntact;
begin
  var FileName      := TPath.Combine( FFolder, 'Settings.xml' );
  WriteText( FileName, '<DDevExtensions><Trunc' );
  var NewName: string;
  Assert.IsTrue( QuarantineFile( FileName, Now, NewName ) );
  Assert.IsFalse( FileExists( FileName ), 'the original name is free for a fresh file' );
  Assert.IsTrue( FileExists( NewName ) );
  Assert.AreEqual( '<DDevExtensions><Trunc', ReadText( NewName ) );
end;

procedure TTestPluginConfigCore.TestQuarantineNeverOverwritesEarlierQuarantine;
begin
  var FileName      := TPath.Combine( FFolder, 'Settings.xml' );
  var Stamp         := EncodeDateTime( 2026, 11, 9, 7, 5, 3, 0 );
  WriteText( FileName, 'first' );
  var First: string;
  Assert.IsTrue( QuarantineFile( FileName, Stamp, First ) );
  WriteText( FileName, 'second' );
  var Second: string;
  Assert.IsTrue( QuarantineFile( FileName, Stamp, Second ) );
  Assert.AreNotEqual( First, Second );
  Assert.AreEqual( 'first', ReadText( First ) );
  Assert.AreEqual( 'second', ReadText( Second ) );
end;

procedure TTestPluginConfigCore.TestReplaceFileAtomicallySwapsContent;
begin
  var FileName      := TPath.Combine( FFolder, 'Settings.xml' );
  WriteText( FileName, 'old settings' );
  var TempName      := TempFileNameFor( FileName );
  WriteText( TempName, 'new settings' );
  ReplaceFileAtomically( TempName, FileName );
  Assert.AreEqual( 'new settings', ReadText( FileName ) );
  Assert.IsFalse( FileExists( TempName ), 'no temporary file is left behind' );
end;

procedure TTestPluginConfigCore.TestReplaceFileAtomicallyFailureKeepsOriginal;
begin
  var FileName      := TPath.Combine( FFolder, 'Settings.xml' );
  WriteText( FileName, 'old settings' );
  var TempName      := TempFileNameFor( FileName );
  WriteText( TempName, 'new settings' );
  // An open handle that denies delete makes the replace fail, as an antivirus scanner or backup tool can
  var Lock          := TFileStream.Create( FileName, fmOpenRead or fmShareDenyNone );
  try
    Assert.WillRaise(
      procedure
      begin
        ReplaceFileAtomically( TempName, FileName );
      end, EInOutError );
  finally
    Lock.Free;
  end;
  Assert.AreEqual( 'old settings', ReadText( FileName ) );
  Assert.IsFalse( FileExists( TempName ), 'the temporary file is cleaned up' );
end;

procedure TTestPluginConfigCore.TestTempFileNamesAreUniqueAndBesideTheFile;
begin
  var FileName      := TPath.Combine( FFolder, 'Settings.xml' );
  var First         := TempFileNameFor( FileName );
  var Second        := TempFileNameFor( FileName );
  Assert.AreNotEqual( First, Second );
  Assert.AreEqual( FFolder, ExtractFileDir( First ), 'beside the settings file, so the replace stays on one volume' );
  Assert.IsTrue( First.EndsWith( '.tmp' ) );
end;

procedure TTestPluginConfigCore.TestLockedFileIsReportedLockedNotUnreadable;
begin
  var FileName      := TPath.Combine( FFolder, 'Settings.xml' );
  WriteText( FileName, '<DDevExtensions/>' );
  var Parsed        := 0;
  var Lock          := TFileStream.Create( FileName, fmOpenReadWrite or fmShareExclusive );
  try
    var Reason: string;
    var Outcome     := LoadSettingsWithRetry( FileName,
      procedure( Name: string )
      begin
        Inc( Parsed );
      end, 3, 1, Reason );
    Assert.AreEqual( Ord( sloLocked ), Ord( Outcome ) );
    Assert.AreEqual( 0, Parsed, 'nothing is parsed from a file that could not be opened' );
    Assert.IsNotEmpty( Reason );
  finally
    Lock.Free;
  end;
end;

procedure TTestPluginConfigCore.TestBadContentIsUnreadableAfterAllAttempts;
begin
  var FileName      := TPath.Combine( FFolder, 'Settings.xml' );
  WriteText( FileName, '<DDevExtensions><Trunc' );
  var Parsed        := 0;
  var Reason: string;
  var Outcome       := LoadSettingsWithRetry( FileName,
    procedure( Name: string )
    begin
      Inc( Parsed );
      raise EParserError.Create( 'unexpected end of file' );
    end, 3, 1, Reason );
  Assert.AreEqual( Ord( sloUnreadable ), Ord( Outcome ) );
  Assert.AreEqual( 3, Parsed );
  Assert.Contains( Reason, 'unexpected end of file' );
end;

procedure TTestPluginConfigCore.TestRetryLoadsAfterTransientFailure;
begin
  var FileName      := TPath.Combine( FFolder, 'Settings.xml' );
  WriteText( FileName, '<DDevExtensions/>' );
  var Parsed        := 0;
  var Reason: string;
  var Outcome       := LoadSettingsWithRetry( FileName,
    procedure( Name: string )
    begin
      Inc( Parsed );
      if Parsed = 1 then
        raise EParserError.Create( 'caught mid-write' );
    end, 4, 1, Reason );
  Assert.AreEqual( Ord( sloLoaded ), Ord( Outcome ) );
  Assert.AreEqual( 2, Parsed );
  Assert.IsEmpty( Reason );
end;

procedure TTestPluginConfigCore.TestEmptyFileIsUnreadable;
begin
  var FileName      := TPath.Combine( FFolder, 'Settings.xml' );
  TFile.WriteAllBytes( FileName, [ ] );
  var Parsed        := 0;
  var Reason: string;
  var Outcome       := LoadSettingsWithRetry( FileName,
    procedure( Name: string )
    begin
      Inc( Parsed );
    end, 2, 1, Reason );
  Assert.AreEqual( Ord( sloUnreadable ), Ord( Outcome ) );
  Assert.AreEqual( 0, Parsed );
end;

/// <summary>A settings document as the XML wrapper writes it: prolog, root, one tab-indented line per child.</summary>
/// <param name="Children">Outer XML of each child of the root.</param>
/// <returns>The document text.</returns>
function SettingsDoc( const Children: array of string ): string;
begin
  Result            := '<?xml version="1.0" encoding="UTF-8"?>'#13#10'<DDevExtensions>';
  for var Child in Children do
    Result          := Result + #13#10#9 + Child;
  Result            := Result + #13#10'</DDevExtensions>'#13#10;
end;

procedure TTestPluginConfigCore.TestMergeKeepsOtherIdesChangeToAnotherNode;
begin
  var Ours          := SettingsDoc( [ '<Keybindings Active="True">'#13#10#9#9'<X Value="3"/>'#13#10#9'</Keybindings>',
    '<FormDesigner>'#13#10#9#9'<Y Value="1"/>'#13#10#9'</FormDesigner>' ] );
  var Disk          := SettingsDoc( [ '<Keybindings Active="True">'#13#10#9#9'<X Value="1"/>'#13#10#9'</Keybindings>',
    '<FormDesigner>'#13#10#9#9'<Y Value="2"/>'#13#10#9'</FormDesigner>' ] );
  var Expected      := SettingsDoc( [ '<Keybindings Active="True">'#13#10#9#9'<X Value="3"/>'#13#10#9'</Keybindings>',
    '<FormDesigner>'#13#10#9#9'<Y Value="2"/>'#13#10#9'</FormDesigner>' ] );
  Assert.AreEqual( Expected, MergeSettingsXml( Ours, Disk, [ 'KEYBINDINGS' ] ), False );
end;

procedure TTestPluginConfigCore.TestMergeKeepsNodeOnlyOnDisk;
begin
  var Ours          := SettingsDoc( [ '<A><X Value="2"/></A>' ] );
  var Disk          := SettingsDoc( [ '<A><X Value="1"/></A>', '<C Active="False"/>' ] );
  Assert.AreEqual( SettingsDoc( [ '<A><X Value="2"/></A>', '<C Active="False"/>' ] ), MergeSettingsXml( Ours, Disk, [ 'A' ] ),
    False );
end;

procedure TTestPluginConfigCore.TestMergeKeepsOurNodeAbsentFromDisk;
begin
  var Ours          := SettingsDoc( [ '<A><X Value="2"/></A>', '<E><Z Value="5"/></E>' ] );
  var Disk          := SettingsDoc( [ '<A><X Value="1"/></A>' ] );
  // Nothing marked changed: A comes from disk, and E, which the disk lacks, still from ours
  Assert.AreEqual( SettingsDoc( [ '<A><X Value="1"/></A>', '<E><Z Value="5"/></E>' ] ), MergeSettingsXml( Ours, Disk, [ ] ),
    False );
end;

procedure TTestPluginConfigCore.TestMergeCopiesDiskNodeWithNestedMarkupWhole;
begin
  var DiskB         := '<B Note="a > b" Other=''</B>''><!-- </B> --><Y/><Z>t &amp; </Z><![CDATA[</B>]]><B><W/></B></B>';
  var Ours          := SettingsDoc( [ '<A><X Value="2"/></A>', '<B/>', '<C/>' ] );
  var Disk          := SettingsDoc( [ '<A><X Value="1"/></A>', DiskB, '<C Value="9"/>' ] );
  Assert.AreEqual( SettingsDoc( [ '<A><X Value="2"/></A>', DiskB, '<C Value="9"/>' ] ), MergeSettingsXml( Ours, Disk, [ 'A' ] ),
    False );
end;

procedure TTestPluginConfigCore.TestMergeWithUnreadableDiskKeepsOurs;
begin
  var Ours          := SettingsDoc( [ '<A><X Value="2"/></A>', '<B/>' ] );
  Assert.AreEqual( Ours, MergeSettingsXml( Ours, '', [ 'A' ] ), False, 'empty' );
  Assert.AreEqual( Ours, MergeSettingsXml( Ours, '<?xml version="1.0"?>'#13#10'<DDevExtensions>'#13#10#9'<B><Y', [ 'A' ] ),
    False, 'truncated' );
  Assert.AreEqual( Ours, MergeSettingsXml( Ours, '<?xml version="1.0"?>', [ 'A' ] ), False, 'no root element' );
end;

procedure TTestPluginConfigCore.TestMergeRoundTripsThroughXmlBackend;

  function WriteSettings( const Name, KeyValue, FormValue: string ): string;
  begin
    var Doc         := NewXmlDocument;
    Doc.DocumentElement := Doc.CreateElement( 'DDevExtensions', '' );
    Doc.Options     := Doc.Options + [ doNodeAutoIndent ];
    Doc.DocumentElement.AddChild( 'Keybindings' ).AddChild( 'X' ).Attributes[ 'Value' ] := KeyValue;
    Doc.DocumentElement.AddChild( 'FormDesigner' ).AddChild( 'Y' ).Attributes[ 'Value' ] := FormValue;
    Result          := TPath.Combine( FFolder, Name );
    Doc.SaveToFile( Result );
  end;

begin
  var Ours          := ReadText( WriteSettings( 'Ours.xml', 'Ours', 'Stale' ) );
  var Disk          := ReadText( WriteSettings( 'Disk.xml', 'Old', 'Other' ) );
  var MergedName    := TPath.Combine( FFolder, 'Merged.xml' );
  WriteText( MergedName, MergeSettingsXml( Ours, Disk, [ 'Keybindings' ] ) );
  var Merged        := LoadXmlDocument( MergedName );
  Assert.AreEqual( 'Ours', VarToStr( Merged.DocumentElement.ChildNodes.FindNode( 'Keybindings' ).ChildNodes.FindNode( 'X' ).Attributes[ 'Value' ] ),
    False );
  Assert.AreEqual( 'Other', VarToStr( Merged.DocumentElement.ChildNodes.FindNode( 'FormDesigner' ).ChildNodes.FindNode( 'Y' ).Attributes[ 'Value' ] ),
    False );
end;

procedure TTestPluginConfigCore.TestMergeMatchesWholeNamesNotPrefixes;
begin
  var Ours          := SettingsDoc( [ '<Key Value="ours"/>', '<KeyBindings Value="stale"/>' ] );
  var Disk          := SettingsDoc( [ '<KeyBindings Value="other"/>', '<Key Value="old"/>' ] );
  Assert.AreEqual( SettingsDoc( [ '<Key Value="ours"/>', '<KeyBindings Value="other"/>' ] ), MergeSettingsXml( Ours, Disk, [ 'Key' ] ),
    False );
end;

procedure TTestPluginConfigCore.TestMergeMatchesDiskNodeIgnoringCase;
begin
  var Ours          := SettingsDoc( [ '<Keybindings Value="stale"/>' ] );
  var Disk          := SettingsDoc( [ '<keybindings Value="other"/>' ] );
  Assert.AreEqual( SettingsDoc( [ '<keybindings Value="other"/>' ] ), MergeSettingsXml( Ours, Disk, [ ] ), False );
end;

/// <summary>Joins names with commas, for comparing a name list in one assertion.</summary>
/// <param name="Names">The names.</param>
/// <returns>The names, comma-separated, in their order.</returns>
function JoinNames( const Names: TArray<string> ): string;
begin
  Result            := string.Join( ',', Names );
end;

procedure TTestPluginConfigCore.TestChangedNodesDropsANodeEqualToTheBaseline;
begin
  var Baseline      := SettingsDoc( [ '<A><X Value="1"/></A>', '<B><Y Value="1"/></B>' ] );
  var Ours          := SettingsDoc( [ '<A><X Value="2"/></A>', '<B><Y Value="1"/></B>' ] );
  Assert.AreEqual( 'A', JoinNames( ChangedSettingsNodes( Ours, Baseline, [ 'A', 'B' ] ) ) );
end;

procedure TTestPluginConfigCore.TestChangedNodesKeepsANodeTheBaselineLacks;
begin
  var Baseline      := SettingsDoc( [ '<A><X Value="1"/></A>' ] );
  var Ours          := SettingsDoc( [ '<A><X Value="1"/></A>', '<C Value="new"/>' ] );
  Assert.AreEqual( 'C', JoinNames( ChangedSettingsNodes( Ours, Baseline, [ 'A', 'C' ] ) ) );
end;

procedure TTestPluginConfigCore.TestChangedNodesCountsRepeatedNodes;
begin
  var Baseline      := SettingsDoc( [ '<A Value="1"/>', '<B Value="1"/>' ] );
  var Ours          := SettingsDoc( [ '<A Value="1"/>', '<A Value="1"/>', '<B Value="1"/>' ] );
  Assert.AreEqual( 'A', JoinNames( ChangedSettingsNodes( Ours, Baseline, [ 'A', 'B' ] ) ) );
end;

procedure TTestPluginConfigCore.TestChangedNodesWithUnknownBaselineKeepsAll;
begin
  var Ours          := SettingsDoc( [ '<A Value="1"/>', '<B Value="1"/>' ] );
  Assert.AreEqual( 'A,B', JoinNames( ChangedSettingsNodes( Ours, '', [ 'A', 'B' ] ) ), 'empty' );
  Assert.AreEqual( 'A,B', JoinNames( ChangedSettingsNodes( Ours, '<?xml version="1.0"?>'#13#10'<DDevExtensions>'#13#10#9'<A', [ 'A', 'B' ] ) ),
    'cut short' );
end;

procedure TTestPluginConfigCore.TestChangedNodesIgnoresIndentation;
begin
  var Baseline      := SettingsDoc( [ '<A>'#13#10#9#9'<X Value="1"/>'#13#10#9#9'<Y Value="a b"/>'#13#10#9'</A>' ] );
  var Ours          := SettingsDoc( [ '<A>'#13#10'    <X Value="1"/>'#13#10'    <Y Value="a b"/>'#13#10'  </A>' ] );
  Assert.AreEqual( '', JoinNames( ChangedSettingsNodes( Ours, Baseline, [ 'A' ] ) ), 'indentation only' );
  var Changed       := SettingsDoc( [ '<A>'#13#10'    <X Value="2"/>'#13#10'    <Y Value="a b"/>'#13#10'  </A>' ] );
  Assert.AreEqual( 'A', JoinNames( ChangedSettingsNodes( Changed, Baseline, [ 'A' ] ) ), 'value changed' );
  var Spaced        := SettingsDoc( [ '<A>'#13#10'    <X Value="1"/>'#13#10'    <Y Value="a  b"/>'#13#10'  </A>' ] );
  Assert.AreEqual( 'A', JoinNames( ChangedSettingsNodes( Spaced, Baseline, [ 'A' ] ) ), 'space inside a value' );
end;

initialization
  TDUnitX.RegisterTestFixture( TTestPluginConfigCore );

end.

