{******************************************************************************}
{*                                                                            *}
{* DDevExtensions                                                             *}
{*                                                                            *}
{* (C) 2026 Ian Branch, Claude code                                           *}
{*                                                                            *}
{******************************************************************************}

unit PluginConfigCore;

/// <summary>
/// IDE-free helpers behind <c>PluginConfig</c>: crash-safe replacement of the settings file, quarantine of a
/// settings file that cannot be read, and the test for "this XML attribute carries a value".
/// </summary>

interface

uses
  System.SysUtils, System.Variants;

type
  /// <summary>Outcome of <see cref="LoadSettingsWithRetry"/>.</summary>
  TSettingsLoadOutcome = (
    /// <summary>The file was opened and parsed.</summary>
    sloLoaded,
    /// <summary>
    /// The file opened but its content could not be parsed (or it was empty) on every attempt: it is damaged,
    /// and may be moved aside.
    /// </summary>
    sloUnreadable,
    /// <summary>
    /// The file could not be opened on any attempt (locked by another process, access denied): its content is
    /// unknown and may be perfectly good, so it must be left where it is.
    /// </summary>
    sloLocked );

/// <summary>
/// True when an XML attribute or node value read through <c>SimpleXmlIntf</c> carries a value.  The wrapper
/// returns <c>''</c> (not <c>Null</c>) for a missing attribute, so <c>Value &lt;&gt; Null</c> is no test.
/// </summary>
/// <param name="Value">The value read.</param>
/// <returns>False for Null, Unassigned and the empty string; True otherwise.</returns>
function XmlValuePresent( const Value: Variant ): Boolean;

/// <summary>The name a settings file is moved to when it cannot be read: <c>&lt;file&gt;.corrupt-yyyymmdd-hhnnss</c>.</summary>
/// <param name="FileName">The settings file.</param>
/// <param name="Stamp">The time to put in the name.</param>
/// <returns>The quarantine name (not checked for existence).</returns>
function QuarantineFileName( const FileName: string; Stamp: TDateTime ): string;

/// <summary>
/// Moves an unreadable settings file aside, so the next save cannot overwrite it.  A name already taken gets
/// a <c>-1</c>, <c>-2</c>, ... suffix.
/// </summary>
/// <param name="FileName">The settings file.</param>
/// <param name="Stamp">The time to put in the name.</param>
/// <param name="NewName">Where the file now is (empty on failure).</param>
/// <returns>True when the file was moved; False when it could not be (it is then left where it was).</returns>
function QuarantineFile( const FileName: string; Stamp: TDateTime; out NewName: string ): Boolean;

/// <summary>
/// A unique temporary file, beside the settings file, for a save to write before it replaces the real file.
/// Unique per call, because the 32-bit and 64-bit IDE share one settings file and may save at the same time.
/// </summary>
/// <param name="FileName">The settings file.</param>
/// <returns><paramref name="FileName"/> followed by <c>.&lt;GUID&gt;.tmp</c>.</returns>
function TempFileNameFor( const FileName: string ): string;

/// <summary>
/// Opens and parses a settings file, retrying briefly (the other-bitness IDE may be saving it at that moment), and
/// tells a file that could not be opened apart from one that opened but would not parse.
/// </summary>
/// <param name="FileName">The settings file (it must exist).</param>
/// <param name="Parse">Parses the file; raises when the content is not valid.  Called only once the file has
/// been opened for reading and found not empty.</param>
/// <param name="Attempts">How many times to try (at least 1).</param>
/// <param name="DelayMs">Pause between attempts, in milliseconds.</param>
/// <param name="LastError">Why the last attempt failed (empty on success).</param>
/// <returns>The outcome of the last attempt.</returns>
function LoadSettingsWithRetry( const FileName: string; const Parse: TProc<string>; Attempts: Integer;
  DelayMs: Cardinal; out LastError: string ): TSettingsLoadOutcome;

/// <summary>
/// Replaces <paramref name="FileName"/> with the fully written <paramref name="TempName"/> in one step
/// (<c>MoveFileEx</c> with <c>MOVEFILE_REPLACE_EXISTING or MOVEFILE_WRITE_THROUGH</c>), so a crash leaves
/// either the old file or the new one, never a truncated one.
/// </summary>
/// <param name="TempName">The newly written content.</param>
/// <param name="FileName">The file to replace (it need not exist yet).</param>
/// <exception cref="EInOutError">The replacement failed; <paramref name="FileName"/> is unchanged and
/// <paramref name="TempName"/> has been deleted.</exception>
procedure ReplaceFileAtomically( const TempName, FileName: string );

/// <summary>
/// Merges this IDE's settings document with the copy now on disk, one child of the root element at a time, so the
/// 32-bit and 64-bit IDE, which share one settings file, do not revert each other's changes.  A child named in
/// <paramref name="Changed"/>, or absent from the disk copy, comes from <paramref name="Ours"/>; every other child
/// comes from <paramref name="Disk"/>, and a child only the disk copy has is kept, after ours.  The merge is done on
/// the text, so each child keeps its exact bytes; names are matched without regard to case, as
/// <c>IXmlChildNodes.FindNode</c> matches them.
/// </summary>
/// <param name="Ours">This IDE's whole document, as it would be saved.</param>
/// <param name="Disk">The document read from the settings file now.</param>
/// <param name="Changed">Names of the root's children this IDE changed since its last save.</param>
/// <returns>The merged document, with the prolog, root tag and closing tag of <paramref name="Ours"/>; or
/// <paramref name="Ours"/> unchanged when either text cannot be split into a root and its children ( an empty or
/// damaged disk copy then never costs this IDE its settings ).</returns>
function MergeSettingsXml( const Ours, Disk: string; const Changed: array of string ): string;

/// <summary>
/// Which of <paramref name="Candidates"/> really changed: a name is kept when its children in
/// <paramref name="Ours"/> differ from those in <paramref name="Baseline"/> ( their text, or how many there are ).
/// An options page's OK saves every page it showed, so a name alone does not prove a change; without this, that OK
/// would replace the other IDE's newer copy of a node this IDE never altered.
/// </summary>
/// <param name="Ours">This IDE's whole document, as it would be saved now.</param>
/// <param name="Baseline">The same IDE's document as it was last loaded or saved; empty when unknown.</param>
/// <param name="Candidates">Names of the root's children this IDE marked as changed.</param>
/// <returns>The candidates that changed; all of them when either text cannot be split into a root and its
/// children, so an unknown baseline keeps the old behaviour of writing ours.</returns>
function ChangedSettingsNodes( const Ours, Baseline: string; const Candidates: array of string ): TArray<string>;

implementation

uses
  Winapi.Windows, System.Classes, System.StrUtils;

function XmlValuePresent( const Value: Variant ): Boolean;
begin
  Result            := not ( VarIsNull( Value ) or VarIsEmpty( Value ) ) and ( VarToStr( Value ) <> '' );
end;

function QuarantineFileName( const FileName: string; Stamp: TDateTime ): string;
begin
  Result            := FileName + '.corrupt-' + FormatDateTime( 'yyyymmdd"-"hhnnss', Stamp );
end;

function QuarantineFile( const FileName: string; Stamp: TDateTime; out NewName: string ): Boolean;
begin
  NewName           := '';
  var Base          := QuarantineFileName( FileName, Stamp );
  var Candidate     := Base;
  var Suffix        := 0;
  while FileExists( Candidate ) or DirectoryExists( Candidate ) do
  begin
    Inc( Suffix );
    Candidate       := Base + '-' + IntToStr( Suffix );
  end;
  Result            := MoveFileEx( PChar( FileName ), PChar( Candidate ), MOVEFILE_WRITE_THROUGH );
  if Result then
    NewName         := Candidate;
end;

function TempFileNameFor( const FileName: string ): string;
begin
  Result            := FileName + '.' + TGUID.NewGuid.ToString.Trim( [ '{', '}' ] ) + '.tmp';
end;

function LoadSettingsWithRetry( const FileName: string; const Parse: TProc<string>; Attempts: Integer;
  DelayMs: Cardinal; out LastError: string ): TSettingsLoadOutcome;
begin
  Result            := sloLocked;
  LastError         := '';
  if Attempts < 1 then
    Attempts        := 1;
  for var Attempt := 1 to Attempts do
  begin
    if Attempt > 1 then
      Sleep( DelayMs );
    var Size: Int64;
    try
      var Probe     := TFileStream.Create( FileName, fmOpenRead or fmShareDenyNone );
      try
        Size        := Probe.Size;
      finally
        Probe.Free;
      end;
    except
      on E: Exception do
      begin
        // Could not open it at all: locked or denied, content unknown
        Result      := sloLocked;
        LastError   := E.ClassName + ': ' + E.Message;
        Continue;
      end;
    end;
    if Size = 0 then
    begin
      Result        := sloUnreadable;
      LastError     := 'The file is empty';
      Continue;
    end;
    try
      Parse( FileName );
      LastError     := '';
      Exit( sloLoaded );
    except
      on E: Exception do
      begin
        Result      := sloUnreadable;
        LastError   := E.ClassName + ': ' + E.Message;
      end;
    end;
  end;
end;

procedure ReplaceFileAtomically( const TempName, FileName: string );
begin
  if not MoveFileEx( PChar( TempName ), PChar( FileName ), MOVEFILE_REPLACE_EXISTING or MOVEFILE_WRITE_THROUGH ) then
  begin
    var LastError   := Winapi.Windows.GetLastError;
    System.SysUtils.DeleteFile( TempName );
    raise EInOutError.CreateFmt( 'Cannot replace "%s": %s', [ FileName, SysErrorMessage( LastError ) ] );
  end;
end;

type
  /// <summary>One child of the root element: its name and its text, with the whitespace and comments before it.</summary>
  TXmlChunk = record
    /// <summary>Element name.</summary>
    Name: string;
    /// <summary>The text from the end of the previous child to the end of this one.</summary>
    Text: string;
  end;

/// <summary>True when <paramref name="Sub"/> starts at position <paramref name="P"/> of <paramref name="S"/>.</summary>
/// <param name="S">Text.</param>
/// <param name="P">One-based position.</param>
/// <param name="Sub">Text to look for.</param>
/// <returns>True on a match.</returns>
function StartsAt( const S: string; P: Integer; const Sub: string ): Boolean;
begin
  Result            := ( P + Length( Sub ) - 1 <= Length( S ) ) and CompareMem( @S[ P ], Pointer( Sub ), Length( Sub ) * SizeOf( Char ) );
end;

/// <summary>Moves <paramref name="P"/> past the next <paramref name="Terminator"/>.</summary>
/// <param name="S">Text.</param>
/// <param name="Terminator">Text that ends the construct.</param>
/// <param name="P">Position to search from; past the terminator on return.</param>
/// <returns>False when the terminator is missing ( truncated text ).</returns>
function SkipPast( const S, Terminator: string; var P: Integer ): Boolean;
begin
  var Found         := Pos( Terminator, S, P );
  Result            := Found > 0;
  if Result then
    P               := Found + Length( Terminator );
end;

/// <summary>Moves <paramref name="P"/>, on a <c>&lt;</c>, past the tag's <c>&gt;</c>, ignoring one inside quotes.</summary>
/// <param name="S">Text.</param>
/// <param name="P">Position of the tag's <c>&lt;</c>; past its <c>&gt;</c> on return.</param>
/// <param name="SelfClosing">True for a <c>/&gt;</c> tag.</param>
/// <returns>False when the tag is not closed ( truncated text ).</returns>
function SkipTag( const S: string; var P: Integer; out SelfClosing: Boolean ): Boolean;
begin
  SelfClosing       := False;
  var Quote         := #0;
  Inc( P );
  while P <= Length( S ) do
  begin
    var C           := S[ P ];
    if Quote <> #0 then
    begin
      if C = Quote then
        Quote       := #0;
    end
    else if ( C = '"' ) or ( C = '''' ) then
      Quote         := C
    else if C = '>' then
    begin
      SelfClosing   := S[ P - 1 ] = '/';
      Inc( P );
      Exit( True );
    end;
    Inc( P );
  end;
  Result            := False;
end;

/// <summary>Moves <paramref name="P"/>, on a <c>&lt;</c>, past a comment, CDATA section, processing instruction or declaration.</summary>
/// <param name="S">Text.</param>
/// <param name="P">Position of the <c>&lt;</c>; past the construct on return when it was one.</param>
/// <param name="Skipped">True when <paramref name="P"/> was on such a construct; False for an element tag.</param>
/// <returns>False when the construct is not closed ( truncated text ).</returns>
function SkipMarkup( const S: string; var P: Integer; out Skipped: Boolean ): Boolean;
begin
  Skipped           := True;
  if StartsAt( S, P, '<!--' ) then
    Exit( SkipPast( S, '-->', P ) );
  if StartsAt( S, P, '<![CDATA[' ) then
    Exit( SkipPast( S, ']]>', P ) );
  if StartsAt( S, P, '<?' ) then
    Exit( SkipPast( S, '?>', P ) );
  if StartsAt( S, P, '<!' ) then
    Exit( SkipPast( S, '>', P ) );
  Skipped           := False;
  Result            := True;
end;

/// <summary>Moves <paramref name="P"/> to the next element tag, past any comment, CDATA, instruction or text.</summary>
/// <param name="S">Text.</param>
/// <param name="P">Position to search from; on the tag's <c>&lt;</c> on return.</param>
/// <returns>False when no tag follows ( truncated text ).</returns>
function NextTag( const S: string; var P: Integer ): Boolean;
begin
  repeat
    var Next        := Pos( '<', S, P );
    if Next = 0 then
      Exit( False );
    P               := Next;
    var Skipped: Boolean;
    if not SkipMarkup( S, P, Skipped ) then
      Exit( False );
    if not Skipped then
      Exit( True );
  until False;
end;

/// <summary>Moves <paramref name="P"/>, on an element's start tag, past that element's end tag.</summary>
/// <param name="S">Text.</param>
/// <param name="P">Position of the start tag's <c>&lt;</c>; past the element on return.</param>
/// <returns>False when the element is not closed ( truncated text ).</returns>
function SkipElement( const S: string; var P: Integer ): Boolean;
begin
  var SelfClosing: Boolean;
  if not SkipTag( S, P, SelfClosing ) then
    Exit( False );
  var Depth         := Ord( not SelfClosing );
  while Depth > 0 do
  begin
    if not NextTag( S, P ) then
      Exit( False );
    var EndTag      := StartsAt( S, P, '</' );
    if not SkipTag( S, P, SelfClosing ) then
      Exit( False );
    if EndTag then
      Dec( Depth )
    else if not SelfClosing then
      Inc( Depth );
  end;
  Result            := True;
end;

/// <summary>The name of the element whose start tag begins at <paramref name="P"/>.</summary>
/// <param name="S">Text.</param>
/// <param name="P">Position of the tag's <c>&lt;</c>.</param>
/// <returns>The element name.</returns>
function ElementName( const S: string; P: Integer ): string;
begin
  var Start         := P + 1;
  var Stop          := Start;
  while ( Stop <= Length( S ) ) and not CharInSet( S[ Stop ], [ ' ', #9, #13, #10, '/', '>' ] ) do
    Inc( Stop );
  Result            := Copy( S, Start, Stop - Start );
end;

/// <summary>Splits a document into the text up to the root's start tag, the root's children and the rest.</summary>
/// <param name="S">The document.</param>
/// <param name="Head">The prolog and the root's start tag.</param>
/// <param name="Children">Each child of the root, with the text before it.</param>
/// <param name="Tail">The text after the last child: the root's end tag and what follows it.</param>
/// <returns>False when the text has no root element with an end tag, or is cut short.</returns>
function SplitSettingsXml( const S: string; out Head: string; out Children: TArray<TXmlChunk>; out Tail: string ): Boolean;
begin
  Head              := '';
  Tail              := '';
  Children          := nil;
  var P             := 1;
  if not NextTag( S, P ) or StartsAt( S, P, '</' ) then
    Exit( False );
  var SelfClosing: Boolean;
  if not SkipTag( S, P, SelfClosing ) or SelfClosing then
    Exit( False );
  Head              := Copy( S, 1, P - 1 );
  repeat
    var ChunkStart  := P;
    if not NextTag( S, P ) then
      Exit( False );
    if StartsAt( S, P, '</' ) then
    begin
      if not SkipTag( S, P, SelfClosing ) then
        Exit( False );
      Tail          := Copy( S, ChunkStart, MaxInt );
      Exit( True );
    end;
    var Chunk: TXmlChunk;
    Chunk.Name      := ElementName( S, P );
    if not SkipElement( S, P ) then
      Exit( False );
    Chunk.Text      := Copy( S, ChunkStart, P - ChunkStart );
    Children        := Children + [ Chunk ];
  until False;
end;

function MergeSettingsXml( const Ours, Disk: string; const Changed: array of string ): string;
begin
  var OurHead, OurTail, DiskHead, DiskTail: string;
  var OurNodes, DiskNodes: TArray<TXmlChunk>;
  if not SplitSettingsXml( Ours, OurHead, OurNodes, OurTail ) or not SplitSettingsXml( Disk, DiskHead, DiskNodes, DiskTail ) then
    Exit( Ours );

  var Taken: TArray<Boolean>;
  SetLength( Taken, Length( DiskNodes ) );
  var Builder       := TStringBuilder.Create( OurHead );
  try
    for var Node in OurNodes do
    begin
      // The disk copy of the same occurrence of this name ( names repeat only if the file was edited by hand )
      var DiskIndex := -1;
      for var I := 0 to High( DiskNodes ) do
        if not Taken[ I ] and SameText( DiskNodes[ I ].Name, Node.Name ) then
        begin
          DiskIndex := I;
          Taken[ I ] := True;
          Break;
        end;
      if ( DiskIndex >= 0 ) and not MatchText( Node.Name, Changed ) then
        Builder.Append( DiskNodes[ DiskIndex ].Text )
      else
        Builder.Append( Node.Text );
    end;
    for var I := 0 to High( DiskNodes ) do
      if not Taken[ I ] then
        Builder.Append( DiskNodes[ I ].Text );
    Builder.Append( OurTail );
    Result          := Builder.ToString;
  finally
    Builder.Free;
  end;
end;

function ChangedSettingsNodes( const Ours, Baseline: string; const Candidates: array of string ): TArray<string>;

  /// <summary>
  /// <paramref name="Text"/> without its indentation: whitespace that runs from a <c>&gt;</c> to the next
  /// <c>&lt;</c>, or that leads the text, is dropped.  It cannot be part of a value, because a value holds no bare
  /// <c>&lt;</c>; the backend writes a rebuilt node with spaces where the loaded file had tabs.
  /// </summary>
  function WithoutIndentation( const Text: string ): string;
  begin
    var Builder     := TStringBuilder.Create( Length( Text ) );
    try
      var I         := 1;
      var AfterTag  := True;
      while I <= Length( Text ) do
      begin
        var Ch      := Text[ I ];
        if AfterTag and CharInSet( Ch, [ ' ', #9, #13, #10 ] ) then
        begin
          var J     := I;
          while ( J <= Length( Text ) ) and CharInSet( Text[ J ], [ ' ', #9, #13, #10 ] ) do
            Inc( J );
          if ( J > Length( Text ) ) or ( Text[ J ] = '<' ) then
            I       := J
          else
          begin
            Builder.Append( Text, I - 1, J - I );
            I       := J;
          end;
          AfterTag  := False;
          Continue;
        end;
        Builder.Append( Ch );
        AfterTag    := Ch = '>';
        Inc( I );
      end;
      Result        := Builder.ToString;
    finally
      Builder.Free;
    end;
  end;

  /// <summary>The text of each child named <paramref name="Name"/>, in order, without its indentation.</summary>
  function NodesNamed( const Nodes: TArray<TXmlChunk>; const Name: string ): TArray<string>;
  begin
    Result          := nil;
    for var Node in Nodes do
      if SameText( Node.Name, Name ) then
        Result      := Result + [ WithoutIndentation( Node.Text ) ];
  end;

begin
  Result            := nil;
  var OurHead, OurTail, BaseHead, BaseTail: string;
  var OurNodes, BaseNodes: TArray<TXmlChunk>;
  var Known         := SplitSettingsXml( Ours, OurHead, OurNodes, OurTail ) and
    SplitSettingsXml( Baseline, BaseHead, BaseNodes, BaseTail );
  for var Name in Candidates do
  begin
    var Changed     := not Known;
    if Known then
    begin
      var Now       := NodesNamed( OurNodes, Name );
      var Before    := NodesNamed( BaseNodes, Name );
      Changed       := Length( Now ) <> Length( Before );
      for var I := 0 to High( Now ) do
        if not Changed and ( Now[ I ] <> Before[ I ] ) then
          Changed   := True;
    end;
    if Changed then
      Result        := Result + [ Name ];
  end;
end;

end.
