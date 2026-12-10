{******************************************************************************}
{*                                                                            *}
{* DDevExtensions                                                             *}
{*                                                                            *}
{* (C) 2006-2011 Andreas Hausladen                                            *}
{*                                                                            *}
{******************************************************************************}

unit ProjectResource;

/// <summary>
/// Read/write access to a project's icon and version-info resources. On XE2+ the version data
/// lives in IOTABuildConfiguration options; on earlier versions the data is patched directly in
/// the IDE's TResFile structure via imported coreide bpl symbols.
/// </summary>

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Contnrs, ToolsAPI, System.TypInfo;

type
  /// <summary>Decoded metadata for a single image inside an icon resource.</summary>
  TIconResourceItem = record
    /// <summary>Image width and height in pixels (zero in the directory means 256).</summary>
    Width, Height: Integer;
    /// <summary>Number of colours in the palette (0 means truecolour).</summary>
    Colors: Integer;
    /// <summary>Bitplane count.</summary>
    Planes: Integer;
    /// <summary>Bits per pixel.</summary>
    BitCount: Integer;
    /// <summary>True when the image payload is PNG/MNG rather than DIB.</summary>
    IsPng: Boolean;
    /// <summary>Size in bytes of the image payload.</summary>
    ImageDataSize: LongInt;
    /// <summary>Pointer into the icon stream where the image payload begins.</summary>
    ImageData: Pointer;
  end;

  /// <summary>
  /// In-memory representation of a Win32 icon group resource (.ico file). Supports loading from
  /// disk or from a project's MAINICON resource and saving back via SaveToProjectResource.
  /// </summary>
  TIconResource = class( TObject )
  private
    /// <summary>Owned TMemoryStream holding the raw .ico bytes.</summary>
    FStream: TStream;
    /// <summary>Cached HICON returned by GetPaintIcon; freed lazily.</summary>
    FPaintIcon: HICON;
    /// <summary>Image index that FPaintIcon was created for; -1 when invalid.</summary>
    FPaintIconIndex: Integer;
    /// <summary>Last loaded source filename (used by SaveToProjectResource on XE2+).</summary>
    FFileName: string;
    /// <summary>Returns the number of images in the icon directory.</summary>
    /// <returns>Number of images the icon directory declares; 0 when the stream is shorter than the header.</returns>
    function GetCount: Integer;
    /// <summary>Returns the start pointer of the underlying memory buffer.</summary>
    /// <returns>Start of the icon bytes, or nil when the stream is empty.</returns>
    function GetData: Pointer; {$IFDEF SUPPORTS_INLINE} inline; {$ENDIF}
    /// <summary>Decodes the icon directory entry at Index.</summary>
    /// <param name="Index">Image index within the icon directory.</param>
    /// <returns>The decoded metadata, with ImageData pointing into the stream.</returns>
    /// <exception cref="EListError">Raised when Index is outside 0..Count-1.</exception>
    /// <exception cref="EReadError">Raised when the entry or its image lies outside the icon data.</exception>
    function GetImage( Index: Integer ): TIconResourceItem;
    /// <summary>Releases the cached HICON and resets FPaintIconIndex to -1.</summary>
    procedure DestroyPaintIcon;
  protected
    /// <summary>Direct access to the underlying memory buffer.</summary>
    property Data: Pointer read GetData;
  public
    /// <summary>Initialises an empty icon resource.</summary>
    constructor Create;
    /// <summary>Releases the cached HICON and the backing stream.</summary>
    destructor Destroy; override;

    /// <summary>Returns (and caches) an HICON for the image at Index.</summary>
    /// <param name="Index">Image index within the icon directory.</param>
    /// <returns>The icon handle (owned by this object; 0 when the image could not be converted).</returns>
    function GetPaintIcon( Index: Integer ): HICON;

    //procedure LoadFromMemory(P: PByte; Size: Integer);
    /// <summary>Replaces the contents with the bytes of an .ico file on disk.</summary>
    /// <param name="FileName">Path of the .ico file.</param>
    procedure LoadFromIconFile( const FileName: string );
    /// <summary>Loads the project's MAINICON resource into this object.</summary>
    /// <param name="AProject">Project whose MainIcon option names the icon file.</param>
    procedure LoadFromProjectResource( AProject: IOTAProject );
    /// <summary>Writes this icon back into the project as MAINICON, updating IDE settings as needed.</summary>
    /// <param name="AProject">Project whose MainIcon option is updated.</param>
    procedure SaveToProjectResource( AProject: IOTAProject );
    /// <summary>Empties the buffer and releases the cached HICON.</summary>
    procedure Clear;

    /// <summary>Number of images in the icon directory.</summary>
    property Count: Integer read GetCount;
    /// <summary>Indexed accessor for decoded image metadata.</summary>
    property Images[ Index: Integer ]: TIconResourceItem read GetImage;
    /// <summary>Underlying memory stream containing the .ico bytes.</summary>
    property Stream: TStream read FStream;
  end;

type
  /// <summary>Four-component VS_VERSION_INFO file/product version.</summary>
  TVersion = record
    /// <summary>Major.Minor.Release.Build version components.</summary>
    Major, Minor, Release, Build: Word;
  end;

  /// <summary>
  /// Snapshot of a project's version-info block. Valid is False when the project does not include
  /// version information; populate it via GetProjectVersion and persist via SetProjectVersion.
  /// </summary>
  TProjectVersion = record
    /// <summary>True when the data was successfully read from the project.</summary>
    Valid: Boolean;

    //ProductVersion: TVersion;
    /// <summary>File version components.</summary>
    FileVersion: TVersion;
    /// <summary>FileVersion as a free-form string (typically "Major.Minor.Release.Build").</summary>
    FileVersionStr: string;
    /// <summary>ProductVersion as a free-form string.</summary>
    ProductVersionStr: string;
    /// <summary>StringFileInfo ProductName field.</summary>
    ProductName: string;
    /// <summary>StringFileInfo CompanyName field.</summary>
    CompanyName: string;
    /// <summary>StringFileInfo FileDescription field.</summary>
    FileDescription: string;
    /// <summary>StringFileInfo LegalCopyright field.</summary>
    LegalCopyright: string;
    /// <summary>StringFileInfo LegalTrademarks field.</summary>
    LegalTrademarks: string;
    /// <summary>StringFileInfo InternalName field.</summary>
    InternalName: string;
    /// <summary>StringFileInfo OriginalFilename field.</summary>
    OriginalFilename: string;
    /// <summary>StringFileInfo Comments field.</summary>
    Comments: string;
  end;

  /// <summary>
  /// One part of a TProjectVersion that SetProjectVersion may write.  The four numbers also rewrite the
  /// configuration's FileVersion key, from that configuration's own numbers.
  /// </summary>
  TProjectVersionField = ( pvfMajor, pvfMinor, pvfRelease, pvfBuild, pvfProductVersion, pvfProductName, pvfCompanyName,
    pvfFileDescription, pvfLegalCopyright, pvfLegalTrademarks, pvfInternalName, pvfOriginalFilename, pvfComments );
  /// <summary>The parts of a TProjectVersion that SetProjectVersion writes; every other part is left as it is.</summary>
  TProjectVersionFields = set of TProjectVersionField;

const
  /// <summary>The four file-version numbers.</summary>
  pvfFileVersionNumbers = [ pvfMajor, pvfMinor, pvfRelease, pvfBuild ];

type
  /// <summary>
  /// What IncrementProjectVersion adds to each configuration's own file version, and which parts it then resets.
  /// </summary>
  TVersionIncrement = record
    /// <summary>True to add MajorBy to the major number.</summary>
    IncMajor: Boolean;
    /// <summary>Amount added to the major number when IncMajor is True.</summary>
    MajorBy: Integer;
    /// <summary>True to reset the minor number to 0 when the major number is incremented.</summary>
    ZeroMinorOnMajor: Boolean;
    /// <summary>True to reset the release number to 0 when the major number is incremented.</summary>
    ZeroReleaseOnMajor: Boolean;
    /// <summary>True to add MinorBy to the minor number.</summary>
    IncMinor: Boolean;
    /// <summary>Amount added to the minor number when IncMinor is True.</summary>
    MinorBy: Integer;
    /// <summary>True to reset the release number to 0 when the minor number is incremented.</summary>
    ZeroReleaseOnMinor: Boolean;
    /// <summary>True to add ReleaseBy to the release number.</summary>
    IncRelease: Boolean;
    /// <summary>Amount added to the release number when IncRelease is True.</summary>
    ReleaseBy: Integer;
    /// <summary>True to add BuildBy to the build number.</summary>
    IncBuild: Boolean;
    /// <summary>Amount added to the build number when IncBuild is True.</summary>
    BuildBy: Integer;
  end;

/// <summary>Reads the version-info block from Project's options or .res file (depending on Delphi version).</summary>
/// <param name="Project">Project to read.</param>
/// <returns>The version data; Valid is False when the project has no version information.</returns>
function GetProjectVersion( Project: IOTAProject ): TProjectVersion;
/// <summary>
/// Writes the named parts of Version into every configuration of Project that includes version information, on
/// the active platform or on all of them.  Only those parts are written: a configuration keeps its own value of
/// every other part ( a Release configuration's own description or version is not replaced by the active one's ).
/// </summary>
/// <returns>True when at least one configuration includes version information.</returns>
/// <param name="Project">Project to update.</param>
/// <param name="Version">Data to write; nothing is written unless Valid is True.</param>
/// <param name="UpdateAllPlatforms">True to write every platform, False for the active platform only.</param>
/// <param name="Fields">The parts of Version to write.</param>
function SetProjectVersion( Project: IOTAProject; const Version: TProjectVersion; UpdateAllPlatforms: Boolean;
  Fields: TProjectVersionFields ): Boolean;
/// <summary>
/// Increments the file version of every configuration of Project that includes version information, on the active
/// platform or on all of them, each from its own numbers: a Release configuration's own build number goes up from its
/// own value, not from the active configuration's.  Nothing is written when any configuration's result would pass
/// 65535.
/// </summary>
/// <returns>False when nothing was written because a part would pass 65535; True otherwise.</returns>
/// <param name="Project">Project to update.</param>
/// <param name="Increment">What to add and what to reset.</param>
/// <param name="UpdateAllPlatforms">True to change every platform, False for the active platform only.</param>
function IncrementProjectVersion( Project: IOTAProject; const Increment: TVersionIncrement;
  UpdateAllPlatforms: Boolean ): Boolean;
/// <summary>Increments the build number of every configuration of Project, on all platforms, each from its own.</summary>
/// <param name="Project">Project to update; nil is ignored.</param>
procedure IncrementBuildVersion( Project: IOTAProject );
/// <summary>Adds or updates an extra StringFileInfo key (such as a custom field) across every configuration.</summary>
/// <returns>True when at least one configuration accepted the change.</returns>
/// <param name="AProject">Project to update.</param>
/// <param name="AKey">Key name.</param>
/// <param name="AValue">New value; may be empty.</param>
function SetVersionInfoExtraKey( AProject: IOTAProject; const AKey, AValue: string ): Boolean;

implementation

uses
  System.Variants, CommonOptionStrs, Vcl.Consts, System.RTLConsts, System.IOUtils, IDEUtils, IDEHooks, VersionInfoKeys;

procedure IncrementBuildVersion( Project: IOTAProject );
var
  Increment         : TVersionIncrement;
begin
  if Project <> nil then
  begin
    Increment       := Default( TVersionIncrement );
    Increment.IncBuild := True;
    Increment.BuildBy := 1;
    IncrementProjectVersion( Project, Increment, True );
  end;
end;

function GetAllConfigurations( Project: IOTAProject ): TArray<IOTABuildConfiguration>;

  procedure AddChildren( var A: TArray<IOTABuildConfiguration>; var Index: Integer );
  var
    I               : Integer;
    Config          : IOTABuildConfiguration;
    Platforms       : TArray<string>;
  begin
    Config          := A[ Index - 1 ];
    Platforms       := Config.Platforms;

    SetLength( A, Length( A ) + Config.ChildCount + Length( Platforms ) );
    for I := 0 to Config.ChildCount - 1 do
    begin
      A[ Index ]    := Config.Children[ I ];
      Inc( Index );
      AddChildren( A, Index );
    end;

    for I := 0 to High( Platforms ) do
    begin
      A[ Index ]    := Config.PlatformConfiguration[ Platforms[ I ] ];
      Inc( Index );
      AddChildren( A, Index );
    end;
  end;

var
  Configurations    : IOTAProjectOptionsConfigurations;
  I, Index          : Integer;
begin
  Result            := nil;
  if Supports( Project.ProjectOptions, IOTAProjectOptionsConfigurations, Configurations ) then
  begin
    SetLength( Result, Configurations.ConfigurationCount );
    Index           := 0;
    for I := 0 to Configurations.ConfigurationCount - 1 do
    begin
      Result[ Index ] := Configurations.Configurations[ I ];
      Inc( Index );
      AddChildren( Result, Index );
    end;
  end;
end;

function GetProjectVersion( Project: IOTAProject ): TProjectVersion;
var
  Configurations    : IOTAProjectOptionsConfigurations;
  BuildConfig       : IOTABuildConfiguration;
  VerInfoKeys       : TStrings;
begin
  Result.Valid      := False;

  if Supports( Project.ProjectOptions, IOTAProjectOptionsConfigurations, Configurations ) then
  begin
    if Configurations.BaseConfiguration.AsBoolean[ sVerInfo_IncludeVerInfo ] and ( Length( Configurations.BaseConfiguration.Value[ sVerInfo_Keys ] ) > Length(
      Configurations.ActiveConfiguration.Value[ sVerInfo_Keys ] ) ) then
      BuildConfig   := Configurations.BaseConfiguration // this happens when a project was migrated
    else
      BuildConfig   := Configurations.ActiveConfiguration;
    if ( BuildConfig <> nil ) and BuildConfig.AsBoolean[ sVerInfo_IncludeVerInfo ] then
    begin
      Result.Valid  := True;
      Result.FileVersion.Major := BuildConfig.AsInteger[ sVerInfo_MajorVer ];
      Result.FileVersion.Minor := BuildConfig.AsInteger[ sVerInfo_MinorVer ];
      Result.FileVersion.Release := BuildConfig.AsInteger[ sVerInfo_Release ];
      Result.FileVersion.Build := BuildConfig.AsInteger[ sVerInfo_Build ];

      VerInfoKeys   := TStringList.Create;
      try
        SplitVersionInfoKeys( BuildConfig.Value[ sVerInfo_Keys ], VerInfoKeys );
        Result.FileVersionStr := VerInfoKeys.Values[ 'FileVersion' ];
        Result.ProductVersionStr := VerInfoKeys.Values[ 'ProductVersion' ];
        Result.ProductName := VerInfoKeys.Values[ 'ProductName' ];
        Result.CompanyName := VerInfoKeys.Values[ 'CompanyName' ];
        Result.FileDescription := VerInfoKeys.Values[ 'FileDescription' ];
        Result.LegalCopyright := VerInfoKeys.Values[ 'LegalCopyright' ];
        Result.LegalTrademarks := VerInfoKeys.Values[ 'LegalTrademarks' ];
        Result.InternalName := VerInfoKeys.Values[ 'InternalName' ];
        Result.OriginalFilename := VerInfoKeys.Values[ 'OriginalFilename' ];
        Result.Comments := VerInfoKeys.Values[ 'Comments' ];
      finally
        VerInfoKeys.Free;
      end;
    end;
  end;
end;

function SetProjectVersion( Project: IOTAProject; const Version: TProjectVersion; UpdateAllPlatforms: Boolean;
  Fields: TProjectVersionFields ): Boolean;
var
  Configurations    : IOTAProjectOptionsConfigurations;
  BuildConfig       : IOTABuildConfiguration;
  VerInfoKeys       : TStrings;
  OrgKeys, Keys     : string;
  Modified          : Boolean;

  procedure SetBuildConfigInt( AField: TProjectVersionField; const Option: string; Value: Integer );
  begin
    if ( AField in Fields ) and ( BuildConfig.AsInteger[ Option ] <> Value ) then
    begin
      BuildConfig.AsInteger[ Option ] := Value;
      Modified      := True;
    end;
  end;

  procedure SetKey( AField: TProjectVersionField; const AKey, AValue: string );
  begin
    if AField in Fields then
      SetVersionInfoKey( VerInfoKeys, AKey, AValue );
  end;

begin
  Result            := False;
  if Version.Valid and Supports( Project.ProjectOptions, IOTAProjectOptionsConfigurations, Configurations ) then
  begin
    // Write it to all BuildConfigurations that have VersionInfos
    Modified        := False;
    for BuildConfig in GetAllConfigurations( Project ) do
    begin
      if BuildConfig.AsBoolean[ sVerInfo_IncludeVerInfo ]
        {and BuildConfig.PropertyExists(sVerInfo_Keys)} then // XE3: Exists(sVerInfo_Keys)=False but, Value[sVerInfo_Keys] returns value
      begin
        if UpdateAllPlatforms or SameText( BuildConfig.Platform, Configurations.ActivePlatformName ) then
        begin
          // Only the parts asked for: writing every part from the active configuration flattened each other
          // configuration's own version and keys into the active one's.
          SetBuildConfigInt( pvfMajor, sVerInfo_MajorVer, Version.FileVersion.Major );
          SetBuildConfigInt( pvfMinor, sVerInfo_MinorVer, Version.FileVersion.Minor );
          SetBuildConfigInt( pvfRelease, sVerInfo_Release, Version.FileVersion.Release );
          SetBuildConfigInt( pvfBuild, sVerInfo_Build, Version.FileVersion.Build );

          VerInfoKeys := TStringList.Create;
          try
            OrgKeys := BuildConfig.Value[ sVerInfo_Keys ];
            SplitVersionInfoKeys( OrgKeys, VerInfoKeys );

            // SetVersionInfoKey keeps a key whose value is empty; TStrings.Values deleted it.
            // The FileVersion key follows this configuration's own numbers, of which only some may have changed.
            if Fields * pvfFileVersionNumbers <> [] then
              SetVersionInfoKey( VerInfoKeys, 'FileVersion', Format( '%d.%d.%d.%d', [ BuildConfig.AsInteger[ sVerInfo_MajorVer ],
                BuildConfig.AsInteger[ sVerInfo_MinorVer ], BuildConfig.AsInteger[ sVerInfo_Release ],
                BuildConfig.AsInteger[ sVerInfo_Build ] ] ) );
            SetKey( pvfProductVersion, 'ProductVersion', Version.ProductVersionStr );
            SetKey( pvfProductName, 'ProductName', Version.ProductName );
            SetKey( pvfCompanyName, 'CompanyName', Version.CompanyName );
            SetKey( pvfFileDescription, 'FileDescription', Version.FileDescription );
            SetKey( pvfLegalCopyright, 'LegalCopyright', Version.LegalCopyright );
            SetKey( pvfLegalTrademarks, 'LegalTrademarks', Version.LegalTrademarks );
            SetKey( pvfInternalName, 'InternalName', Version.InternalName );
            SetKey( pvfOriginalFilename, 'OriginalFilename', Version.OriginalFilename );
            SetKey( pvfComments, 'Comments', Version.Comments );

            Keys    := JoinVersionInfoKeys( VerInfoKeys );

            if Keys <> OrgKeys then
            begin
              BuildConfig.Value[ sVerInfo_Keys ] := Keys;
              Modified := True;
            end;
          finally
            VerInfoKeys.Free;
          end;
        end;
        Result      := True;
      end;
    end;
    if Modified then
      Project.MarkModified;
  end;
end;

function IncrementProjectVersion( Project: IOTAProject; const Increment: TVersionIncrement;
  UpdateAllPlatforms: Boolean ): Boolean;
type
  TNumbers = array[ 0..3 ] of Integer; // major, minor, release, build
const
  NumberOptions     : array[ 0..3 ] of string = ( sVerInfo_MajorVer, sVerInfo_MinorVer, sVerInfo_Release, sVerInfo_Build );
var
  Configurations    : IOTAProjectOptionsConfigurations;
  Targets           : TArray<IOTABuildConfiguration>;
  NewNumbers        : TArray<TNumbers>;
  BuildConfig       : IOTABuildConfiguration;
  VerInfoKeys       : TStrings;
  OrgKeys, Keys     : string;
  I, Part           : Integer;
  Modified          : Boolean;
begin
  Result            := True;
  if not Supports( Project.ProjectOptions, IOTAProjectOptionsConfigurations, Configurations ) then
    Exit;

  // Work out every configuration's new numbers before writing any: a child configuration that inherits a number
  // from its parent would otherwise read the parent's already-incremented value and be incremented twice.
  for BuildConfig in GetAllConfigurations( Project ) do
    if BuildConfig.AsBoolean[ sVerInfo_IncludeVerInfo ] and
      ( UpdateAllPlatforms or SameText( BuildConfig.Platform, Configurations.ActivePlatformName ) ) then
    begin
      var Numbers   : TNumbers;
      for Part := 0 to 3 do
        Numbers[ Part ] := BuildConfig.AsInteger[ NumberOptions[ Part ] ];
      // Same order and resets as the dialog always used; worked out in Integer so a part past 65535 is caught,
      // not wrapped.
      if Increment.IncBuild then
        Inc( Numbers[ 3 ], Increment.BuildBy );
      if Increment.IncRelease then
        Inc( Numbers[ 2 ], Increment.ReleaseBy );
      if Increment.IncMinor then
      begin
        Inc( Numbers[ 1 ], Increment.MinorBy );
        if Increment.ZeroReleaseOnMinor then
          Numbers[ 2 ] := 0;
      end;
      if Increment.IncMajor then
      begin
        Inc( Numbers[ 0 ], Increment.MajorBy );
        if Increment.ZeroMinorOnMajor then
          Numbers[ 1 ] := 0;
        if Increment.ZeroReleaseOnMajor then
          Numbers[ 2 ] := 0;
      end;
      for Part := 0 to 3 do
        if ( Numbers[ Part ] < 0 ) or ( Numbers[ Part ] > High( Word ) ) then
          Exit( False );
      Targets       := Targets + [ BuildConfig ];
      NewNumbers    := NewNumbers + [ Numbers ];
    end;

  Modified          := False;
  for I := 0 to High( Targets ) do
  begin
    BuildConfig     := Targets[ I ];
    for Part := 0 to 3 do
      if BuildConfig.AsInteger[ NumberOptions[ Part ] ] <> NewNumbers[ I ][ Part ] then
      begin
        BuildConfig.AsInteger[ NumberOptions[ Part ] ] := NewNumbers[ I ][ Part ];
        Modified    := True;
      end;

    VerInfoKeys     := TStringList.Create;
    try
      OrgKeys       := BuildConfig.Value[ sVerInfo_Keys ];
      SplitVersionInfoKeys( OrgKeys, VerInfoKeys );
      SetVersionInfoKey( VerInfoKeys, 'FileVersion', Format( '%d.%d.%d.%d', [ NewNumbers[ I ][ 0 ], NewNumbers[ I ][ 1 ],
        NewNumbers[ I ][ 2 ], NewNumbers[ I ][ 3 ] ] ) );
      Keys          := JoinVersionInfoKeys( VerInfoKeys );
      if Keys <> OrgKeys then
      begin
        BuildConfig.Value[ sVerInfo_Keys ] := Keys;
        Modified    := True;
      end;
    finally
      VerInfoKeys.Free;
    end;
  end;
  if Modified then
    Project.MarkModified;
end;

function SetVersionInfoExtraKey( AProject: IOTAProject; const AKey, AValue: string ): Boolean;
var
  BuildConfig       : IOTABuildConfiguration;
  OrgKeys, Keys     : string;
  Modified          : Boolean;
begin
  Result            := False;
  Modified          := False;
  for BuildConfig in GetAllConfigurations( AProject ) do
  begin
    if BuildConfig.AsBoolean[ sVerInfo_IncludeVerInfo ]
      {and BuildConfig.PropertyExists(sVerInfo_Keys)} then // XE3: Exists(sVerInfo_Keys)=False but, Value[sVerInfo_Keys] returns value
    begin
      OrgKeys       := BuildConfig.Value[ sVerInfo_Keys ];
      // Split on ';' only: ExtractStrings treated an apostrophe in any value as a quote, merged
      // every later key into it and so appended another AKey entry on each call.
      Keys          := UpdateVersionInfoKey( OrgKeys, AKey, AValue );
      if Keys <> OrgKeys then
      begin
        BuildConfig.Value[ sVerInfo_Keys ] := Keys;
        Modified    := True;
      end;
      Result        := True;
    end;
  end;
  if Modified then
    AProject.MarkModified;
end;

type
{$ALIGN 2}
  PIconHeader = ^TIconHeader;
  TIconHeader = record
    wReserved: Word;
    wType: Word;
    cwCount: Word;
  end;

  PIconResDirectory = ^TIconResDirectory;
  TIconResDirectory = packed record
    bWidth: Byte;
    bHeight: Byte;
    bColorCount: Byte;
    bReserved: Byte;
    wPlanes: Word;
    wBitCount: Word;
    lBytesInRes: LongInt;
    wNameOrdinal: Word;
  end;

  PIconDirectory = ^TIconDirectory;
  TIconDirectory = record
    bWidth: Byte;
    bHeight: Byte;
    wColors: Word;
    lReserved: LongInt;
    lDIBSize: LongInt;
    lDIBOffset: LongInt;
  end;
{$ALIGN 8}

  { TIconResource }

constructor TIconResource.Create;
begin
  inherited Create;
  FStream           := TMemoryStream.Create;
end;

destructor TIconResource.Destroy;
begin
  DestroyPaintIcon;
  FStream.Free;
  inherited Destroy;
end;

procedure TIconResource.DestroyPaintIcon;
begin
  if FPaintIcon <> 0 then
    DestroyIcon( FPaintIcon );
  FPaintIconIndex   := -1;
  FPaintIcon        := 0;
end;

procedure TIconResource.Clear;
begin
  DestroyPaintIcon;
  Stream.Size       := 0;
  FFileName         := '';
end;

function TIconResource.GetCount: Integer;
begin
  if ( Data = nil ) or ( Stream.Size < SizeOf( TIconHeader ) ) then
    Result          := 0
  else
    Result          := PIconHeader( Data ).cwCount;
end;

function TIconResource.GetData: Pointer;
begin
  if Stream.Size = 0 then
    Result          := nil
  else
    Result          := TMemoryStream( Stream ).Memory;
end;

function TIconResource.GetImage( Index: Integer ): TIconResourceItem;
type
  PInt64 = ^Int64;
  TPngHeader = array[ 0..7 ] of AnsiChar;
const
  PNGHeader         : TPngHeader = #137'PNG'#13#10#26#10;
  MNGHeader         : TPngHeader = #138'MNG'#13#10#26#10;
var
  Directory         : PIconHeader;
  P                 : PIconDirectory;
begin
  if ( Data <> nil ) and ( Index >= 0 ) and ( Index < Count ) then
  begin
    Directory       := Data;
    Inc( Directory );
    P               := PIconDirectory( Directory );
    Inc( P, Index );

    // The directory entry and the image it points to come from the .ico file: check both lie
    // inside the stream before anything is read through them.
    if ( SizeOf( TIconHeader ) + Int64( Index + 1 ) * SizeOf( TIconDirectory ) > Stream.Size ) or
      ( P.lDIBOffset < 0 ) or ( P.lDIBSize <= 0 ) or
      ( Int64( P.lDIBOffset ) + P.lDIBSize > Stream.Size ) or
      ( P.lDIBSize < SizeOf( TBitmapInfoHeader ) ) then
      raise EReadError.CreateFmt( 'Icon image %d lies outside the icon data (corrupt icon file)', [ Index ] );

    Result.Width    := P.bWidth;
    if Result.Width = 0 then
      Result.Width  := 256;
    Result.Height   := P.bHeight;
    if Result.Height = 0 then
      Result.Height := 256;

    Result.Colors   := P.wColors;
    Result.ImageDataSize := P.lDIBSize;
    Result.ImageData := PAnsiChar( Data ) + P.lDIBOffset;

    { Handle BMP and PNG icons }
    Result.IsPng    := ( Result.ImageDataSize > SizeOf( Int64 ) ) and
      ( ( PInt64( Result.ImageData )^ = PInt64( @PngHeader )^ ) or
      ( PInt64( Result.ImageData )^ = PInt64( @MngHeader )^ ) );
    if Result.IsPng then
    begin
      Result.Planes := 1;
      Result.BitCount := 32;
    end
    else
    begin
      Result.Planes := PBitmapInfoHeader( Result.ImageData ).biPlanes;
      Result.BitCount := PBitmapInfoHeader( Result.ImageData ).biBitCount;
    end;
  end
  else
    raise EListError.CreateFmt( SListIndexError, [ Index ] );
end;

function TIconResource.GetPaintIcon( Index: Integer ): HICON;
var
  Item              : TIconResourceItem;
begin
  if FPaintIconIndex <> Index then
  begin
    DestroyPaintIcon;
    Item            := Images[ Index ];
    FPaintIcon      := CreateIconFromResourceEx( Item.ImageData, Item.ImageDataSize, True, $00030000,
      Item.Width, Item.Height, 0 );
    FPaintIconIndex := Index;
  end;
  Result            := FPaintIcon;
end;

procedure TIconResource.LoadFromIconFile( const FileName: string );
begin
  Clear;
  FFileName         := FileName;
  TMemoryStream( Stream ).LoadFromFile( FileName );
end;

{procedure TIconResource.LoadFromMemory(P: PByte; Size: Integer);
begin
  Clear;
  if (P <> nil) and (Size > 0) then
  begin
    Stream.Write(P^, Size);
    Stream.Position := 0;
  end;
end;}

function ExpandRootMacro( const InString: string; const AdditionalVars: TObject = nil ): string;
  external coreide_bpl name '@Uiutils@ExpandRootMacro$qqrx20System@UnicodeString' + _xp_ + '22Codemgr@TNameValueHash'{$IFDEF WIN64} delayed{$ENDIF};

procedure TIconResource.LoadFromProjectResource( AProject: IOTAProject );
var
  Configurations    : IOTAProjectOptionsConfigurations;
  BuildConfig       : IOTABuildConfiguration;
  IconFileName      : string;
begin
  Clear;
  if Supports( AProject.ProjectOptions, IOTAProjectOptionsConfigurations, Configurations ) then
  begin
    IconFileName    := '';
    BuildConfig     := Configurations.BaseConfiguration;
    if ( BuildConfig <> nil ) and ( BuildConfig.Value[ sIcon_MainIcon ] <> '' ) then
      IconFileName  := BuildConfig.Value[ sIcon_MainIcon ]
    else
    begin
      BuildConfig   := Configurations.ActiveConfiguration;
      if ( BuildConfig <> nil ) and ( BuildConfig.Value[ sIcon_MainIcon ] <> '' ) then
        IconFileName := BuildConfig.Value[ sIcon_MainIcon ]
    end;
    if IconFileName <> '' then
    begin
{$IFDEF CPUX64}
      // The 64-bit coreide does not export ExpandRootMacro: the delayed import fails when it is called
      // ( Set Versioninfo then failed on selecting any project with an icon ).  Expand with our own macros.
      IconFileName  := ExpandDirMacros( IconFileName, AProject );
{$ELSE}
      IconFileName  := ExpandRootMacro( IconFileName );
{$ENDIF CPUX64}
      // Resolve a relative path against the project folder without changing the process-wide
      // current directory, which every other IDE thread shares.
      if not TPath.IsPathRooted( IconFileName ) then
        IconFileName := ExpandFileName( IncludeTrailingPathDelimiter( ExtractFilePath( AProject.FileName ) ) + IconFileName );
      LoadFromIconFile( IconFileName );
    end;
  end;
end;

procedure TIconResource.SaveToProjectResource( AProject: IOTAProject );
var
  Configurations    : IOTAProjectOptionsConfigurations;
  BuildConfig       : IOTABuildConfiguration;
  IconFileName      : string;
  Modified          : Boolean;
begin
  if Supports( AProject.ProjectOptions, IOTAProjectOptionsConfigurations, Configurations ) then
  begin
    Modified        := False;
    BuildConfig     := Configurations.BaseConfiguration;
    if ( BuildConfig <> nil ) {and (BuildConfig.Value[sIcon_MainIcon] <> '')} then
    begin
      if FFileName = '' then
        IconFileName := ''
      else if AnsiSameText( ExtractFilePath( FFileName ), ( BorlandIDEServices as IOTAServices ).GetBinDirectory ) then
        IconFileName := '$(BDS)\bin\' + ExtractFileName( FFileName )
      else
        IconFileName := ExtractRelativePath( ExtractFileDir( AProject.FileName ), FFileName );

      if ( Configurations.ActiveConfiguration <> BuildConfig ) and ( Configurations.ActiveConfiguration.Value[ sIcon_MainIcon ] <> '' ) then
      begin
        Configurations.ActiveConfiguration.Value[ sIcon_MainIcon ] := '';
        Modified    := True;
      end;
      if BuildConfig.Value[ sIcon_MainIcon ] <> IconFileName then
      begin
        BuildConfig.Value[ sIcon_MainIcon ] := IconFileName;
        Modified    := True;
      end;
      if Modified then
        AProject.MarkModified;
    end;
  end;
end;

end.

