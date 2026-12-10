{******************************************************************************}
{*                                                                            *}
{* CompileInterceptor IDE Plugin                                              *}
{*                                                                            *}
{* (C) 2006-2011 Andreas Hausladen                                            *}
{*                                                                            *}
{******************************************************************************}

unit CompilerHooks;

/// <summary>
/// Hooks the running Delphi IDE's Pascal compiler I/O callbacks so registered
/// CompileInterceptor plug-ins can intercept file open/create/read/write/seek operations
/// and compiler messages. <see cref="InitCompileInterceptor"/> patches the IDE's
/// compiler callback table at startup; <see cref="FiniCompileInterceptor"/> tears it
/// down at shutdown.
/// </summary>

{$I CompileInterceptor.inc}

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Contnrs, FileStreams, System.Variants;

var
  /// <summary>When True, the C++ compiler write path uses a buffered write stream (legacy option, kept for symmetry).</summary>
  OptUseWriteCache  : Boolean = True;
  //LogFile: TextFile;

type
  /// <summary>Pointer to a UTF-8 encoded null-terminated character buffer.</summary>
  PUtf8Char = PAnsiChar;
{$IFNDEF UNICODE}
  /// <summary>Pre-Unicode alias used so non-Unicode Delphi versions get a <c>RawByteString</c> type.</summary>
  RawByteString = AnsiString;
{$ENDIF UNICODE}

/// <summary>
/// Resolves and patches the IDE's Pascal compiler callback table so subsequent file I/O
/// and message calls flow through the interceptor. Idempotent.
/// </summary>
procedure InitCompileInterceptor;
/// <summary>Releases interceptor resources and removes the IDE notifier registered by <see cref="InitCompileInterceptor"/>.</summary>
procedure FiniCompileInterceptor;

{function StrIsAscii(P: PAnsiChar): Boolean;
function StrAnsiToUtf8(P: PAnsiChar): PUtf8Char;
function StrUtf8ToAnsi(P: PUtf8Char): PAnsiChar;}
/// <summary>
/// Converts a null-terminated wide string to UTF-8 as a <c>RawByteString</c>.
/// </summary>
/// <param name="US">Source null-terminated UTF-16 string.</param>
/// <returns>The UTF-8 encoded bytes as a <c>RawByteString</c> (empty when the input is empty).</returns>
function UTF8Encode( US: PWideChar ): RawByteString; overload;

/// <summary>
/// Reads <paramref name="Filename"/> through the IDE's original Pascal compiler open/read/close
/// callbacks and returns its content as an in-memory stream.
/// </summary>
/// <param name="Filename">Path of the file to read.</param>
/// <returns>A new <see cref="TMemoryStream"/>, or <c>nil</c> if the file could not be opened.</returns>
function ReadFileContent( const Filename: string ): TMemoryStream;

implementation

uses
  InterceptImpl, InterceptIntf, InterceptDispatch, IdeDllNames, ToolsAPIIntf;

type
  TIDENotifier = class( TComponent, IOTANotifier, IOTAIDENotifier, IOTAIDENotifier50 )
  public
    procedure AfterSave;
    procedure BeforeSave;
    procedure Destroyed;
    procedure Modified;
    procedure FileNotification( NotifyCode: TOTAFileNotification; const FileName: string; var Cancel: Boolean );
    procedure AfterCompile( Succeeded: Boolean ); overload;
    procedure AfterCompile( Succeeded: Boolean; IsCodeInsight: Boolean ); overload;
    procedure BeforeCompile( const Project: IInterface; var Cancel: Boolean ); overload;
    procedure BeforeCompile( const Project: IInterface; IsCodeInsight: Boolean; var Cancel: Boolean ); overload;
  end;

var
  NotifierId        : Integer;
  IDENotifier       : TIDENotifier;
  MyHandles         : TBucketList;

type
  TOpenFile = class( TObject )
  private
    FOwnsStream: Boolean;
    FFilename: UTF8String;
    FVirtualStream: IVirtualStream;
    FStream: TStream;
    FHandle: THandle;
  public
    constructor Create( const AFilename: UTF8String; AHandle: THandle; AStream: TStream; AOwnsStream: Boolean = True ); overload;
    constructor Create( const AFilename: UTF8String; AHandle: THandle; AVirtualStream: IVirtualStream ); overload;
    //constructor Create(const AFilename: UTF8String; AHandle: THandle; AVirtualOutStream: IVirtualOutStream); overload;
    destructor Destroy; override;

    property Filename: UTF8String read FFilename;
    property Handle: THandle read FHandle;
    property Stream: TStream read FStream;
    property VirtualStream: IVirtualStream read FVirtualStream;
  end;

  TCachedOrgStream = class( TMemoryStream )
  public
    constructor Create( hFile: THandle; AOrgStreamData: POrgStreamData; ASize: Integer = -1 );
  end;

  TCompilerFileInfo = class( TObject ) // actually a TCppProjFile but it is user data
  end;

  TMessageLine = class( TObject ) // actually a TCppCompilerMessageLine
  end;

  //TMsgKind = (mkHint, mkWarning, mkError, mkFatal, mkInfo);
  TProgKind = ( pkUnknown, pkCompiler, pkLinker );

  {PComInOut = ^TComInOut;
  TComInOut = packed record
    Open: function(const Filename: PAnsiChar): THandle; pascal;
    Create: function(const Filename: PAnsiChar): THandle; pascal;
    Close: procedure(hFile: THandle); pascal; // WARNING: CppCompile calls this with handles <= 11 (stdin, stdout, stderr)
    Seek: function(hFile: THandle; Offset, Origin: Integer): Integer; pascal;
    Read: function(hFile: THandle; Buffer: PByte; Size: Cardinal): Integer; pascal;
    Write: function(hFile: THandle; Buffer: PByte; Size: Cardinal): Integer; pascal;
    FileNameDate: function(const Filename: PAnsiChar): Integer; pascal;
    FileStatus: function(hFile: THandle; out FileDate: Integer; out FileSize: Integer): Integer; pascal;

    LinkerSetErrorCount: procedure(Count: Cardinal); pascal;
    LinkerIdle: procedure; pascal;

    GetCurTime: function: Integer; pascal;
    BMessage: procedure(MsgKind: TMsgKind; Code: Integer; const Filename: PAnsiChar; Line, StartColumn, EndColumn: Integer; const Msg: PAnsiChar); pascal;
    Progress: function(Kind: TProgKind; const Filename: PAnsiChar; CurLines, TotalLines: Integer): Integer; pascal;
    PostDependentFilename: function(const Filename, DepFilename: PAnsiChar; Age: Integer; AFileInfo: TCompilerFileInfo): Boolean; pascal;
    IdeEnableBrowser: procedure; pascal;
    IdeEnableKibitzing: procedure(p1: PAnsiChar); pascal;
    KibizProgress: function: Boolean; pascal;
    MultiLineMessage: function(MsgKind: TMsgKind; Code: Integer; const Filename: PAnsiChar; Line, StartColumn, EndColumn: Integer;
      const Msg: PAnsiChar; ParentMessageLine: TMessageLine): TMessageLine; pascal;
    FileFlush: procedure(hFile: THandle); pascal; // C++Builder XE+
  end;}

  PPascalComInOut = ^TPascalComInOut;
  TPascalComInOut = packed record
    Open: function( const Filename: PAnsiChar ): THandle; pascal;
    Create: function( const Filename: PAnsiChar ): THandle; pascal;
    CreateV: function( const Filename: PAnsiChar ): THandle; pascal;
    Close: procedure( hFile: THandle ); pascal;
    Flush: procedure( hFile: THandle ); pascal;
    Seek: function( hFile: THandle; Offset, Origin: Integer ): Integer; pascal;
    Read: function( hFile: THandle; Buffer: PByte; Size: Cardinal ): Integer; pascal;
    Write: function( hFile: THandle; Buffer: PByte; Size: Cardinal ): Integer; pascal;
    FileNameDate: function( const Filename: PAnsiChar ): Integer; pascal;
    FileStatus: function( hFile: THandle; out FileDate: Integer; out FileSize: Integer ): Integer; pascal;

    GetCurTime: function: Integer; pascal;
    BMessage: procedure( MsgKind: TMsgKind; Code: Integer; const Filename: PAnsiChar; Line, StartColumn, EndColumn: Integer; const Msg: PAnsiChar ); pascal;
    Progress: function( Kind: TProgKind; const Filename: PAnsiChar; CurLines, TotalLines: Integer ): Integer; pascal;

    Empty1: function( p1, p2, p3: Integer ): Integer; pascal;
    Empty2: function( p1, p2, p3: Integer ): Integer; pascal;
    Empty3: function: Integer; pascal;
    Empty4: function: Integer; pascal;
    Empty5: procedure; pascal;
    Empty6: function( p1: Integer ): Integer; pascal;
    Empty7: function( p1: Integer ): Integer; pascal;
    Empty8: function( p1: Integer ): Integer; pascal;
    Empty9: function( p1: Integer ): Integer; pascal;
    Empty10: function( p1: Integer ): Integer; pascal;
    Empty11: function( p1: Integer ): Integer; pascal;
    Empty12: function( p1: Integer ): Integer; pascal;

    MultiLineMessage: function( MsgKind: TMsgKind; Code: Integer; const Filename: PAnsiChar; Line, StartColumn, EndColumn: Integer; const Msg: PAnsiChar;
      ParentMessageLine: TMessageLine ): TMessageLine; pascal;
  end;

  {
    TPathTimestampCallback = procedure(UserData: Pointer; Path: PAnsiChar; Timestamp: Longint); pascal;

    PPascalComInOut160 = ^TPascalComInOut160;
    TPascalComInOut160 = packed record
      Open: function(const Filename: PAnsiChar): THandle; pascal;
      Create: function(const Filename: PAnsiChar): THandle; pascal;
      CreateV: function(const Filename: PAnsiChar): THandle; pascal;
      Close: procedure(hFile: THandle); pascal;
      Flush: procedure(hFile: THandle); pascal;
      Seek: function(hFile: THandle; Offset, Origin: Integer): Integer; pascal;
      Read: function(hFile: THandle; Buffer: PByte; Size: Cardinal): Integer; pascal;
      Write: function(hFile: THandle; Buffer: PByte; Size: Cardinal): Integer; pascal;
      FileNameDate: function(const Filename: PAnsiChar): Integer; pascal;
      FileStatus: function(hFile: THandle; out FileDate: Integer; out FileSize: Integer): Integer; pascal;

      GetCurTime: function: Integer; pascal;
      BMessage: procedure(MsgKind: TMsgKind; Code: Integer; const Filename: PAnsiChar; Line, StartColumn, EndColumn: Integer; const Msg: PAnsiChar); pascal;
      Progress: function(Kind: TProgKind; const Filename: PAnsiChar; CurLines, TotalLines: Integer): Integer; pascal;

      Empty1: function(p1, p2, p3: Integer): Integer; pascal;
      Empty2: function(p1, p2, p3: Integer): Integer; pascal;
      Empty3: function: Integer; pascal;
      Empty4: function: Integer; pascal;
      Empty5: procedure; pascal;
      Empty6: function(p1: Integer): Integer; pascal;
      Empty7: function(p1: Integer): Integer; pascal;
      Empty8: function(p1: Integer): Integer; pascal;
      Empty9: function(p1: Integer): Integer; pascal;
      Empty10: function(p1: Integer): Integer; pascal;
      Empty11: function(p1: Integer): Integer; pascal;
      Empty12: function(p1: Integer): Integer; pascal;

      MultiLineMessage: function(MsgKind: TMsgKind; Code: Integer; const Filename: PAnsiChar; Line, StartColumn, EndColumn: Integer;
        const Msg: PAnsiChar; ParentMessageLine: TMessageLine): TMessageLine; pascal;
      EnumPathTimestamps: procedure(CallCount: Integer; UserData: Pointer; Path: PAnsiChar; Callback: TPathTimestampCallback); pascal;
    end;
  }

  {procedure CppInitialize(const ComInOut: TComInOut); stdcall;
    external 'bccide.dll' name 'CppInitialize';}

var
  //  ComInOut: TComInOut;
  //  OrgComInOut: PComInOut;
  //  OrgCppStreamData: TOrgStreamData;
  //  OrgRcComInOut: PComInOut;
  PascalComInOut    : PPascalComInOut;
  OrgPascalComInOut : TPascalComInOut;
  OrgPascalStreamData: TOrgStreamData;
  /// <summary>Set by <see cref="FiniCompileInterceptor"/>: the interceptor never initialises (or patches) again.</summary>
  InterceptorFinalized: Boolean = False;

function StrFileExt( P: PAnsiChar ): PAnsiChar;
begin
  Result            := nil;
  if P <> nil then
    while ( P^ <> #0 ) do
    begin
      if ( P^ = '.' ) then
        Result      := P
      else if ( P^ = '\' ) or ( P^ = '/' ) then
        Result      := nil;
      Inc( P );
    end;
  if Result = nil then
    Result          := P; // points to #0
end;
{
function StrIsAscii(P: PAnsiChar): Boolean;
begin
  if P <> nil then
  begin
    while (P^ <> #0) and (Byte(P^) and $80 = 0) do
      Inc(P);
    Result := P^ = #0;
  end
  else
    Result := False;
end;

function StrAnsiToUtf8(P: PAnsiChar): PUtf8Char;
var
  W: PWideChar;
  AnsiLen, WideLen, Utf8Len: Integer;
begin
  AnsiLen := StrLen(P);
  WideLen := MultiByteToWideChar(CP_ACP, 0, P, AnsiLen, nil, 0);
  GetMem(W, (WideLen + 1) * SizeOf(WideChar));
  W[WideLen] := #0;
  MultiByteToWideChar(CP_ACP, 0, P, AnsiLen, W, WideLen);

  Utf8Len := WideCharToMultiByte(CP_UTF8, 0, W, WideLen, nil, 0, nil, nil);
  GetMem(Result, (Utf8Len + 1) * SizeOf(AnsiChar));
  Result[Utf8Len] := #0;
  WideCharToMultiByte(CP_UTF8, 0, W, WideLen, Result, Utf8Len, nil, nil);
end;

function StrUtf8ToAnsi(P: PUtf8Char): PAnsiChar;
var
  W: PWideChar;
  AnsiLen, WideLen, Utf8Len: Integer;
begin
  Utf8Len := StrLen(P);
  WideLen := MultiByteToWideChar(CP_UTF8, 0, P, Utf8Len, nil, 0);
  GetMem(W, (WideLen + 1) * SizeOf(WideChar));
  W[WideLen] := #0;
  MultiByteToWideChar(CP_UTF8, 0, P, Utf8Len, W, WideLen);

  AnsiLen := WideCharToMultiByte(CP_ACP, 0, W, WideLen, nil, 0, nil, nil);
  GetMem(Result, (AnsiLen + 1) * SizeOf(AnsiChar));
  Result[AnsiLen] := #0;
  WideCharToMultiByte(CP_ACP, 0, W, WideLen, Result, AnsiLen, nil, nil);
end;
}

function UTF8Encode( US: PWideChar ): RawByteString;
var
  L                 : Integer;
  Temp              : UTF8String;
begin
  Result            := '';
  if US = '' then Exit;
  L                 := lstrlenW( US );
  SetLength( Temp, L * 3 ); // SetLength includes space for null terminator

  L                 := UnicodeToUtf8( PAnsiChar( Temp ), Length( Temp ) + 1, US, L );
  if L > 0 then
    SetLength( Temp, L - 1 )
  else
    Temp            := '';
  Result            := Temp;
  if Result <> '' then
    SetCodePage( Result, CP_UTF8, False );
end;

{ TOpenFile }

constructor TOpenFile.Create( const AFilename: UTF8String; AHandle: THandle;
  AStream: TStream; AOwnsStream: Boolean );
begin
  inherited Create;
  FFilename         := AFilename;
  FHandle           := AHandle;
  FOwnsStream       := AOwnsStream;
  FStream           := AStream;
end;

constructor TOpenFile.Create( const AFilename: UTF8String; AHandle: THandle;
  AVirtualStream: IVirtualStream );
begin
  inherited Create;
  FFilename         := AFilename;
  FHandle           := AHandle;
  FOwnsStream       := False;
  FVirtualStream    := AVirtualStream;
end;

destructor TOpenFile.Destroy;
begin
  if FOwnsStream then
    FStream.Free;
  inherited Destroy;
end;

{ TCachedOrgStream }

constructor TCachedOrgStream.Create( hFile: THandle; AOrgStreamData: POrgStreamData; ASize: Integer );
var
  Buf               : array[ 0..4096 - 1 ] of Byte; // Compiler reads with 4096 bytes and the org-callback returns corrupt data with other values
  BufRead           : Integer;
  FileDate          : Integer;
begin
  if ASize = -1 then
    AOrgStreamData.FileStatus( hFile, FileDate, ASize );
  if ASize > 0 then
    Capacity        := ASize;
  repeat
    BufRead         := AOrgStreamData.Read( hFile, @Buf[ 0 ], SizeOf( Buf ) );
    if BufRead > 0 then
      Write( Buf[ 0 ], BufRead );
  until BufRead <= 0;
  Position          := 0;
end;

function ReadFileContent( const Filename: string ): TMemoryStream;
var
  h                 : THandle;
  S                 : UTF8String;
begin
  // No compiler table ( not found, or refused by OrgSlotsAreCode ): there is nothing to read through
  if not Assigned( OrgPascalComInOut.Open ) or not Assigned( OrgPascalComInOut.Close ) then
    Exit( nil );
  S                 := UTF8Encode( Filename );

  h                 := OrgPascalComInOut.Open( PAnsiChar( S ) );
  if h <> INVALID_HANDLE_VALUE then
  begin
    try
      Result        := TCachedOrgStream.Create( h, @OrgPascalStreamData, 0 );
    finally
      OrgPascalComInOut.Close( h );
    end;
  end
  else
    Result          := nil;
end;

function OpenCompilerFile( const Filename: PAnsiChar; OrgStreamData: POrgStreamData ): TOpenFile;
var
  Stream            : TStream;
  hFile             : THandle;
  VirtualStream     : IVirtualStream;
  Services          : TCompileInterceptorServices;
begin
  hFile             := INVALID_HANDLE_VALUE;
  Result            := TOpenFile( INVALID_HANDLE_VALUE );
  Stream            := nil;
  // Read the services once: FiniCompileInterceptor may clear the global while the compiler is in this call
  Services          := CompileInterceptorServices;
  try
    if ( Services <> nil ) and Services.HasInspectFilename then
      Services.InspectFilename( Filename, ifmOpen );
    if ( Services <> nil ) and Services.HasVirtualFiles then
      if Services.OpenVirtualFile( Filename, VirtualStream ) then
        if VirtualStream = nil then
          Exit;
    if VirtualStream = nil then
    begin
      hFile         := OrgStreamData.Open( Filename );
      if hFile <> INVALID_HANDLE_VALUE then
      begin
        if ( Services <> nil ) and Services.HasAlterFile then
        begin
          Stream    := TCachedOrgStream.Create( hFile, OrgStreamData, 0 );
          VirtualStream := Services.AlterFile( Filename, TCachedOrgStream( Stream ).Memory, 0, Stream.Size );
          if VirtualStream <> nil then
            FreeAndNil( Stream );
        end
        else
        begin
          {if StrIComp(StrFileExt(Filename), '.inc') = 0 then
            Stream := TCachedOrgStream.Create(hFile, OrgStreamData)
          else}
          Stream    := TOrgStream.Create( hFile, OrgStreamData );
        end;
      end
      else
      begin
        Result      := TOpenFile( INVALID_HANDLE_VALUE );
        Exit;
      end;
    end
    else
      hFile         := INVALID_HANDLE_VALUE;

    if VirtualStream <> nil then
      Result        := TOpenFile.Create( Filename, hFile, VirtualStream )
    else
      Result        := TOpenFile.Create( Filename, hFile, Stream, True );
  except
    // Bare except: an object raised by another module's RTL misses "on E: Exception" and would otherwise
    // escape into the compiler
    begin
      OrgPascalComInOut.BMessage( mkWarning, 0, Filename, 0, 0, 0,
        PAnsiChar( UTF8Encode( 'CompilerInterceptor: ' + ExceptObjectText( ExceptObject ) ) ) );

      if ( Result <> nil ) and ( Result <> TOpenFile( INVALID_HANDLE_VALUE ) ) then
        Result.Free
      else
        Stream.Free;

      if hFile <> INVALID_HANDLE_VALUE then
      begin
        // TCachedOrgStream may already have read the file to its end ( AlterFile is called after it ): rewind,
        // or the compiler reads the unit from where that read stopped and compiles it truncated or empty.
        // Seek goes through the compiler's own callback, which the compiler itself calls on this handle.
        OrgStreamData.Seek( hFile, 0, 0 );
        Result      := TOpenFile.Create( Filename, hFile, TOrgStream.Create( hFile, OrgStreamData ), True );
      end
      else
        Result      := TOpenFile( INVALID_HANDLE_VALUE );
    end;
  end;
end;

(*
{------------------------------------------------------------------------------}
{------------------------------------------------------------------------------}
{ C++ Compiler Callbacks                                                       }
{------------------------------------------------------------------------------}
function Compiler_Open(const Filename: PAnsiChar): THandle; pascal;
begin
  Result := THandle(OpenCompilerFile(Filename, @OrgCppStreamData));
end;

function Compiler_Create(const Filename: PAnsiChar): THandle; pascal;

  procedure FileCreateError(Filename: PAnsiChar);
  begin
    { Show the user what file could not be created. }
//    MessagePane.CompilerMessage(CompileInfo, mkError, -1, -1, 1013,
//      CompileInfo.CurrentSourceFilename, 'F1013 ' + Format(RsCannotCreateFile, [string(Filename)]));
  end;

var
  hFile: THandle;
begin
  hFile := THandle(OrgComInOut.Create(Filename));
  if (hFile = 0) or (hFile = INVALID_HANDLE_VALUE) then
  begin
    FileCreateError(Filename);
    Result := hFile;
  end
  else
  begin
    if OptUseWriteCache then
      Result := THandle(TOpenFile.Create(Filename, hFile, TBufferedWriteStream.Create(hFile, @OrgCppStreamData), True))
    else
      Result := THandle(TOpenFile.Create(Filename, hFile, TOrgStream.Create(hFile, @OrgCppStreamData), True));
  end;
end;

procedure Compiler_Close(hFile: THandle); pascal;
var
  h: THandle;
begin
  if hFile > 11 then // do not close standard handles
  begin
    h := TOpenFile(hFile).Handle;
    TOpenFile(hFile).Free;
    if h <> INVALID_HANDLE_VALUE then
      OrgComInOut.Close(h);
  end;
end;

function Compiler_Seek(hFile: THandle; Offset, Origin: Integer): Integer; pascal;
begin
  Result := TOpenFile(hFile).Stream.Seek(Offset, Origin);
end;

function Compiler_Read(hFile: THandle; Buffer: PByte; Size: Cardinal): Integer; pascal;
begin
  Result := TOpenFile(hFile).Stream.Read(Buffer^, Size);
end;

function Compiler_Write(hFile: THandle; Buffer: PByte; Size: Cardinal): Integer; pascal;
begin
  Result := TOpenFile(hFile).Stream.Write(Buffer^, Size);
end;

function Compiler_FileNameDate(const Filename: PAnsiChar): Integer; pascal;
begin
  Result := OrgComInOut.FileNameDate(Filename);
end;

function Compiler_FileStatus(hFile: THandle; out FileDate: Integer; out FileSize: Integer): Integer; pascal;
var
  Size: Integer;
begin
  if TOpenFile(hFile).Handle <> INVALID_HANDLE_VALUE then
    Result := OrgComInOut.FileStatus(TOpenFile(hFile).Handle, FileDate, FileSize)
  else
  begin
    FileDate := Compiler_FileNameDate(PAnsiChar(TOpenFile(hFile).Filename));
    Result := 0;
  end;
  if TOpenFile(hFile).Stream.ClassType <> TOrgStream then
  begin
    Size := TOpenFile(hFile).Stream.Size;
    if Size > 1 then Result := 0 else Result := -1;
    FileSize := Size;
  end;
end;

procedure Compiler_BMessage(MsgKind: TMsgKind; Code: Integer; const Filename: PAnsiChar; Line, StartColumn, EndColumn: Integer; const Msg: PAnsiChar); pascal;
begin
  OrgComInOut.BMessage(MsgKind, Code, Filename, Line, StartColumn, EndColumn, Msg);
end;

function Compiler_MultiLineMessage(MsgKind: TMsgKind; Code: Integer; const Filename: PAnsiChar; Line, StartColumn, EndColumn: Integer;
  const Msg: PAnsiChar; ParentMessageLine: TMessageLine): TMessageLine; pascal;
begin
  Result := OrgComInOut.CompilerMessage(MsgKind, Code, Filename, Line, StartColumn, EndColumn, Msg, ParentMessageLine);
end;

function Compiler_PostDependentFilename(const Filename, DepFilename: PAnsiChar; Age: Integer; AFileInfo: TCompilerFileInfo): Boolean; pascal;
begin
  Result := OrgComInOut.PostDependentFilename(Filename, DepFilename, Age, AFileInfo);
end;

procedure Compiler_FileFlush(hFile: THandle); pascal;
var
  h: THandle;
begin
  if hFile > 11 then // do not close standard handles
  begin
    h := TOpenFile(hFile).Handle;
    if h <> INVALID_HANDLE_VALUE then
      OrgComInOut.FileFlush(h);
  end;
end;
*)
{------------------------------------------------------------------------------}
{ Pascal Compiler Callbacks                                                    }
{------------------------------------------------------------------------------}

function OpenPascalFile( const Filename: PAnsiChar ): THandle; pascal;
begin
  Result            := THandle( OpenCompilerFile( Filename, @OrgPascalStreamData ) );
  if Result <> INVALID_HANDLE_VALUE then
    MyHandles.Add( Pointer( Result ), Pointer( 1 ) );
  //WriteLn(LogFile, 'OpenFile(', Filename, ') = ', IntToHex(Result, 8));
end;

function CreatePascalFile( const Filename: PAnsiChar ): THandle; pascal;
var
  hFile             : THandle;
  VirtualStream     : IVirtualOutStream;
  Services          : TCompileInterceptorServices;
begin
  Result            := INVALID_HANDLE_VALUE;
  Services          := CompileInterceptorServices; // read once, see OpenCompilerFile
  { WriteCache is not possible because Compiler calls SeekPascalFile() }
  if ( Services <> nil ) and Services.HasInspectFilename then
    Services.InspectFilename( Filename, ifmCreate );
  if ( Services <> nil ) and Services.HasVirtualOutFiles then
    if Services.CreateVirtualFile( Filename, {out} VirtualStream ) then
      if VirtualStream = nil then
        Exit;
  if VirtualStream <> nil then
  begin
    Result          := THandle( TOpenFile.Create( Filename, INVALID_HANDLE_VALUE, VirtualStream ) );
    MyHandles.Add( Pointer( Result ), Pointer( 1 ) );
  end
  else
  begin
    hFile           := OrgPascalComInOut.Create( Filename );
    if hFile <> INVALID_HANDLE_VALUE then
    begin
      Result        := THandle( TOpenFile.Create( Filename, hFile, TOrgStream.Create( hFile, @OrgPascalStreamData ), True ) );
      MyHandles.Add( Pointer( Result ), Pointer( 1 ) );
    end;
  end;
  //WriteLn(LogFile, 'CreateFile(', Filename, ') = ', IntToHex(Result, 8));
end;

function CreateVPascalFile( const Filename: PAnsiChar ): THandle; pascal;
var
  hFile             : THandle;
  VirtualStream     : IVirtualOutStream;
  Services          : TCompileInterceptorServices;
begin
  Result            := INVALID_HANDLE_VALUE;
  Services          := CompileInterceptorServices; // read once, see OpenCompilerFile
  { WriteCache is not possible because Compiler calls SeekPascalFile() }
  if ( Services <> nil ) and Services.HasInspectFilename then
    Services.InspectFilename( Filename, ifmCreate );
  if ( Services <> nil ) and Services.HasVirtualOutFiles then
    if Services.CreateVirtualFile( Filename, {out} VirtualStream ) then
      if VirtualStream = nil then
        Exit;
  if VirtualStream <> nil then
  begin
    Result          := THandle( TOpenFile.Create( Filename, INVALID_HANDLE_VALUE, VirtualStream ) );
    MyHandles.Add( Pointer( Result ), Pointer( 1 ) );
  end
  else
  begin
    hFile           := OrgPascalComInOut.CreateV( Filename );
    if hFile <> INVALID_HANDLE_VALUE then
    begin
      Result        := THandle( TOpenFile.Create( Filename, hFile, TOrgStream.Create( hFile, @OrgPascalStreamData ), True ) );
      MyHandles.Add( Pointer( Result ), Pointer( 1 ) );
    end;
  end;
  //WriteLn(LogFile, 'CreateFileV(', Filename, ') = ', IntToHex(Result, 8));
end;

procedure ClosePascalFile( hFile: THandle ); pascal;
var
  h                 : THandle;
begin
  if ( hFile > 11 ) and ( hFile <> INVALID_HANDLE_VALUE ) then // do not close standard handles
  begin
    if MyHandles.Remove( Pointer( hFile ) ) <> nil then
    begin
      h             := TOpenFile( hFile ).Handle;
      //WriteLn(LogFile, 'CloseFile(', TOpenFile(hFile).Filename, ')');
      TOpenFile( hFile ).Free;
    end
    else
      h             := hFile;
    if h <> INVALID_HANDLE_VALUE then
      OrgPascalComInOut.Close( h );
  end;
end;

procedure FlushPascalFile( hFile: THandle ); pascal;
begin
  if ( hFile > 11 ) and ( hFile <> INVALID_HANDLE_VALUE ) and MyHandles.Exists( Pointer( hFile ) ) then
  begin
    if TOpenFile( hFile ).Handle <> INVALID_HANDLE_VALUE then
      OrgPascalComInOut.Flush( TOpenFile( hFile ).Handle );
  end
  else
    OrgPascalComInOut.Flush( hFile );
end;

function SeekPascalFile( hFile: THandle; Offset, Origin: Integer ): Integer; pascal;
begin
  //WriteLn(LogFile, 'SeekFile(', TOpenFile(hFile).Filename, ', ', Offset, ', ', Origin, ')');
  if ( hFile <> INVALID_HANDLE_VALUE ) and MyHandles.Exists( Pointer( hFile ) ) then
  begin
    if TOpenFile( hFile ).Stream <> nil then
      Result        := TOpenFile( hFile ).Stream.Seek( Offset, Origin )
    else
      Result        := TOpenFile( hFile ).VirtualStream.Seek( Offset, Origin );
  end
  else
    Result          := OrgPascalComInOut.Seek( hFile, Offset, Origin );
end;

function ReadPascalFile( hFile: THandle; Buffer: PByte; Size: Cardinal ): Integer; pascal;
begin
  //WriteLn(LogFile, 'ReadFile(', TOpenFile(hFile).Filename, ', ', Size, ')');
  if ( hFile <> INVALID_HANDLE_VALUE ) and MyHandles.Exists( Pointer( hFile ) ) then
  begin
    if TOpenFile( hFile ).Stream <> nil then
      Result        := TOpenFile( hFile ).Stream.Read( Buffer^, Size )
    else
      Result        := TOpenFile( hFile ).VirtualStream.Read( Buffer^, Size );
  end
  else
    Result          := OrgPascalComInOut.Read( hFile, Buffer, Size );
end;

function WritePascalFile( hFile: THandle; Buffer: PByte; Size: Cardinal ): Integer; pascal;
begin
  //WriteLn(LogFile, 'WriteFile(', TOpenFile(hFile).Filename, ', ', Size, ')');
  if ( hFile <> INVALID_HANDLE_VALUE ) and MyHandles.Exists( Pointer( hFile ) ) then
  begin
    if TOpenFile( hFile ).Stream <> nil then
      Result        := TOpenFile( hFile ).Stream.Write( Buffer^, Size )
    else
      Result        := IVirtualOutStream( TOpenFile( hFile ).VirtualStream ).Write( Buffer^, Size );
  end
  else
    Result          := OrgPascalComInOut.Write( hFile, Buffer, Size );
end;

function FileStatusPascalFile( hFile: THandle; out FileDate: Integer; out FileSize: Integer ): Integer; pascal;
begin
  if ( hFile <> INVALID_HANDLE_VALUE ) and MyHandles.Exists( Pointer( hFile ) ) then
  begin
    if TOpenFile( hFile ).Stream <> nil then
      Result        := OrgPascalComInOut.FileStatus( TOpenFile( hFile ).Handle, FileDate, FileSize )
    else
    begin
      TOpenFile( hFile ).VirtualStream.FileStatus( FileDate, FileSize );
      if FileDate = 0 then
        OrgPascalComInOut.FileStatus( TOpenFile( hFile ).Handle, FileDate, Result );
      if FileSize > 1 then
        Result      := 0
      else
        Result      := -1;
    end;
  end
  else
    Result          := OrgPascalComInOut.FileStatus( hFile, FileDate, FileSize );
  //WriteLn(LogFile, 'FileStatus(', TOpenFile(hFile).Filename, ', ', FileDate, ', ', FileSize, ')');
end;

function FileNameDate( const Filename: PAnsiChar ): Integer; pascal;
begin
  var Services      := CompileInterceptorServices; // read once, see OpenCompilerFile
  if ( Services <> nil ) and Services.HasFileNameDate then
    if Services.FileNameDate( FileName, {out} Result ) then
      Exit;
  Result            := OrgPascalComInOut.FileNameDate( FileName );
end;

procedure BMessagePascal( MsgKind: TMsgKind; Code: Integer; const Filename: PAnsiChar;
  Line, StartColumn, EndColumn: Integer; const Msg: PAnsiChar ); pascal;

  procedure AlterMessage( Services: TCompileInterceptorServices );
  var
    FilenameS, MsgS : UTF8String;
  begin
    FilenameS       := Filename;
    MsgS            := Msg;
    if Services.AlterMessage( False, MsgKind, Code, FilenameS, Line, StartColumn, MsgS ) then
    begin
      if MsgS <> '' then
        OrgPascalComInOut.BMessage( MsgKind, Code, PAnsiChar( FilenameS ), Line, StartColumn, EndColumn, PAnsiChar( MsgS ) );
    end
    else
      OrgPascalComInOut.BMessage( MsgKind, Code, Filename, Line, StartColumn, EndColumn, Msg );
  end;

begin
  var Services      := CompileInterceptorServices; // read once, see OpenCompilerFile
  if ( Services <> nil ) and Services.HasAlterMessage then
    AlterMessage( Services )
  else
    OrgPascalComInOut.BMessage( MsgKind, Code, Filename, Line, StartColumn, EndColumn, Msg );
end;

function MultiLineMessagePascal( MsgKind: TMsgKind; Code: Integer; const Filename: PAnsiChar;
  Line, StartColumn, EndColumn: Integer; const Msg: PAnsiChar; ParentMessageLine: TMessageLine ): TMessageLine; pascal;

  procedure AlterMessage( Services: TCompileInterceptorServices );
  var
    FilenameS, MsgS : UTF8String;
  begin
    FilenameS       := Filename;
    MsgS            := Msg;
    if Services.AlterMessage( True, MsgKind, Code, FilenameS, Line, StartColumn, MsgS ) then
    begin
      if MsgS <> '' then
        Result              := OrgPascalComInOut.MultiLineMessage( MsgKind, Code, PAnsiChar( FilenameS ), Line, StartColumn, EndColumn, PAnsiChar( MsgS ),
          ParentMessageLine )
      else
        Result      := nil;
    end
    else
      Result        := OrgPascalComInOut.MultiLineMessage( MsgKind, Code, Filename, Line, StartColumn, EndColumn, Msg, ParentMessageLine );
  end;

begin
  var Services      := CompileInterceptorServices; // read once, see OpenCompilerFile
  if ( Services <> nil ) and Services.HasAlterMessage then
    AlterMessage( Services )
  else
    Result          := OrgPascalComInOut.MultiLineMessage( MsgKind, Code, Filename, Line, StartColumn, EndColumn, Msg, ParentMessageLine );
end;

{------------------------------------------------------------------------------}

procedure SetPascalComInOut;
begin
  PascalComInOut.Open := OpenPascalFile;
  PascalComInOut.Read := ReadPascalFile;
  PascalComInOut.CreateV := CreateVPascalFile;
  PascalComInOut.Create := CreatePascalFile;
  PascalComInOut.Flush := FlushPascalFile;
  PascalComInOut.Write := WritePascalFile;
  PascalComInOut.Seek := SeekPascalFile;
  PascalComInOut.FileStatus := FileStatusPascalFile;
  PascalComInOut.Close := ClosePascalFile;
  PascalComInOut.FileNameDate := FileNameDate;

  PascalComInOut.BMessage := BMessagePascal;
  PascalComInOut.MultiLineMessage := MultiLineMessagePascal;
end;

procedure UpdateOrgStreamFunctions;
begin
  //  OrgCppStreamData.Open := OrgComInOut.Open;
  //  OrgCppStreamData.Seek := OrgComInOut.Seek;
  //  OrgCppStreamData.Read := OrgComInOut.Read;
  //  OrgCppStreamData.Write := OrgComInOut.Write;
  //  OrgCppStreamData.FileStatus := OrgCppStreamData.FileStatus;

  OrgPascalStreamData.Open := OrgPascalComInOut.Open;
  OrgPascalStreamData.Seek := OrgPascalComInOut.Seek;
  OrgPascalStreamData.Read := OrgPascalComInOut.Read;
  OrgPascalStreamData.Write := OrgPascalComInOut.Write;
  OrgPascalStreamData.FileStatus := OrgPascalComInOut.FileStatus;
end;

/// <summary>
/// True when every slot <see cref="SetPascalComInOut"/> replaces holds an address in committed, executable
/// memory, as a function pointer must.  The <c>TPascalComInOut</c> layout is assumed, not read from the IDE: an
/// update that moved its fields would put data where a function pointer is expected, and patching then would
/// overwrite the wrong fields of the compiler's table.  Not a proof of the layout, only a cheap refusal of a
/// table that is plainly not one.
/// </summary>
/// <returns>True when all twelve original slots point into executable memory.</returns>
function OrgSlotsAreCode: Boolean;

  function IsCode( P: Pointer ): Boolean;
  const
    cExecute        = PAGE_EXECUTE or PAGE_EXECUTE_READ or PAGE_EXECUTE_READWRITE or PAGE_EXECUTE_WRITECOPY;
  var
    MemInfo         : TMemoryBasicInformation;
  begin
    Result          := ( P <> nil ) and ( VirtualQuery( P, MemInfo, SizeOf( MemInfo ) ) = SizeOf( MemInfo ) ) and
      ( MemInfo.State = MEM_COMMIT ) and ( MemInfo.Protect and cExecute <> 0 );
  end;

begin
  Result            := IsCode( @OrgPascalComInOut.Open ) and IsCode( @OrgPascalComInOut.Read ) and
    IsCode( @OrgPascalComInOut.CreateV ) and IsCode( @OrgPascalComInOut.Create ) and
    IsCode( @OrgPascalComInOut.Flush ) and IsCode( @OrgPascalComInOut.Write ) and
    IsCode( @OrgPascalComInOut.Seek ) and IsCode( @OrgPascalComInOut.FileStatus ) and
    IsCode( @OrgPascalComInOut.Close ) and IsCode( @OrgPascalComInOut.FileNameDate ) and
    IsCode( @OrgPascalComInOut.BMessage ) and IsCode( @OrgPascalComInOut.MultiLineMessage );
end;

/// <summary>
/// Patches the compiler's table when its original slots look like code ( <see cref="OrgSlotsAreCode"/> );
/// otherwise leaves it untouched, forgets it and its original slots, and says once that compile interception is off.
/// </summary>
procedure SetPascalComInOutIfSane;
begin
  if OrgSlotsAreCode then
    SetPascalComInOut
  else
  begin
    PascalComInOut  := nil;
    // Forget the rejected slots too: they are copied on into OrgPascalStreamData, and a plug-in's GetFileContent or the
    // notifier's error path would call through them.  Zero slots are what a table that was never found leaves; the
    // compiler never calls our hooks then, and ReadFileContent and the notifier test for them.
    FillChar( OrgPascalComInOut, SizeOf( OrgPascalComInOut ), 0 );
    MessageBox( 0, 'The compiler callback table of this IDE does not have the expected layout: compile interception ' +
      'is off.', 'CompileInterceptor', MB_OK or MB_ICONWARNING );
  end;
end;

procedure InitCompileInterceptor;
const
  // = 9
//  CPPCompilerInitSymbol9 = '@Pascppcominout@CPPCompilerInit$qqrpqqsr28Pascppcominout@TCppCallbacks$v';
  PascalWin32CompilerInitSymbol9 = '@Pascppcominout@PascalCompilerInit$qqrpqqsr25Pascppcominout@TCallbacks$v';

  // >= 10
//  CPPCompilerInitSymbol10 = '@Pascppcominout@CPPCompilerInit$qqrpqqsr28Pascppcominout@TCppCallbacks$v';
  PascalWin32CompilerInitSymbol10 = '@Pascppcominout@PascalWin32CompilerInit$qqrpqqsr25Pascppcominout@TCallbacks$v';
  AnsiCompilerInitSymbol10 = '@Pascppcominout@AnsiCompilerInit$qqrpqqsr28Pascppcominout@TCppCallbacks$v'; {RcCompiler}

  // >= 15
//  sGetCppCallbacks = '@Pascppcominout@GetCppCallbacks$qqrv';
  sGetDccCallbacks  = '@Pascppcominout@GetDccCallbacks$qqrv';

  // in [5, 6, 7]
//  CPPCompilerInitSymbol5 = '@Cominout@CPPCompilerInit$qqrpqqsr22Cominout@TCppCallbacks$v';
  PascalWin32CompilerInitSymbol5 = '@Cominout@PascalCompilerInit$qqrpqqsr19Cominout@TCallbacks$v';

var
  PascalWin32CompilerInitSymbol: PAnsiChar;
  //  CPPCompilerInitSymbol: PAnsiChar;
  //  AnsiCompilerInitSymbol: PAnsiChar;

  //  GetCppCallbacks: function: PComInOut;
  GetDccCallbacks   : function: PPascalComInOut;

  //  Proc: ^PComInOut;
  PascalProc        : ^PPascalComInOut;
  Services          : IOTAServices50;
begin
  if Assigned( CompileInterceptorServices ) or InterceptorFinalized then
    Exit;

  CompileInterceptorServices := TCompileInterceptorServices.Create( nil );

  // No supported IDE was found by IdeDllNames' initialization, which could not say so inside DllMain: say it
  // here, outside the loader lock, and patch nothing ( the services stay, so RegisterInterceptor still works ).
  if IdeVersionError <> '' then
  begin
    MessageBox( 0, PChar( IdeVersionError + ': compile interception is off.' ), 'CompileInterceptor', MB_OK or MB_ICONERROR );
    Exit;
  end;

{$IFDEF WIN64}
  // Win64: SetPascalComInOut rewrites the Pascal compiler's I/O callback table by
  // pointer arithmetic into delphicoreide_bpl's TPascalComInOut record. The record
  // layout (8-byte function pointers, no 'pascal' calling convention) differs on x64,
  // so patching it stomps unrelated bytes and produces a deterministic AV in the
  // compiler during dependency check. CompileInterceptorServices is still created
  // so RegisterInterceptor works; the actual file/message interception is inactive.
  // No IDE notifier either: its only job is CompileProject dispatch, which is inactive
  // here too, and an IDE notifier registered from a DLL is the shape behind the
  // v3.17.6 Win64 teardown crash.
  Exit;
{$ENDIF}

  if DelphiVer < 15 then
  begin
    if DelphiVer = 9 then
    begin
      //    CPPCompilerInitSymbol := CPPCompilerInitSymbol9;
      PascalWin32CompilerInitSymbol := PascalWin32CompilerInitSymbol9;
      //    AnsiCompilerInitSymbol := CPPCompilerInitSymbol9;
    end
    else if DelphiVer >= 10 then
    begin
      //    CPPCompilerInitSymbol := CPPCompilerInitSymbol10;
      PascalWin32CompilerInitSymbol := PascalWin32CompilerInitSymbol10;
      //    AnsiCompilerInitSymbol := AnsiCompilerInitSymbol10;
    end
    else
    begin
      //    CPPCompilerInitSymbol := CPPCompilerInitSymbol5;
      PascalWin32CompilerInitSymbol := PascalWin32CompilerInitSymbol5;
      //    AnsiCompilerInitSymbol := CPPCompilerInitSymbol5;
    end;

    //  Proc := GetProcAddress(GetModuleHandle(delphicoreide_bpl), CPPCompilerInitSymbol);
    //  if Proc <> nil then
    //  begin
    //    Proc := Pointer(Cardinal(Proc) + 1);
    //    OrgComInOut := Proc^;
    //    ComInOut := OrgComInOut^;
    //
    //{    ComInOut.Open := Compiler_Open;
    //    ComInOut.Create := Compiler_Create;
    //    ComInOut.Close := Compiler_Close;
    //    ComInOut.Seek := Compiler_Seek;
    //    ComInOut.Read := Compiler_Read;
    //    ComInOut.Write := Compiler_Write;
    //    ComInOut.FileNameDate := Compiler_FileNameDate;
    //    ComInOut.FileStatus := Compiler_FileStatus;
    //
    //    ComInOut.PostDependentFilename := Compiler_PostDependentFilename;
    //    ComInOut.BMessage := Compiler_BMessage;
    //    ComInOut.CompilerMessage := Compiler_MultiLineMessage;
    //    if DelphiVer >= 15 then
    //      ComInOut.FileFlush := Compiler_FileFlush;
    //}
    //
    //    //CppInitialize(ComInOut);
    //  end;

    //  if DelphiVer >= 10 then
    //  begin
    //    Proc := GetProcAddress(GetModuleHandle(delphicoreide_bpl), AnsiCompilerInitSymbol);
    //    if Proc <> nil then
    //    begin
    //      Proc := Pointer(Cardinal(Proc) + 1);
    //      OrgRcComInOut := Proc^;
    //    end;
    //  end
    //  else
    //    OrgRcComInOut := OrgComInOut;

    PascalProc      := GetProcAddress( GetModuleHandle( delphicoreide_bpl ), PascalWin32CompilerInitSymbol );
    if PascalProc <> nil then
    begin
      if DelphiVer >= 10 then
        PascalProc  := Pointer( Cardinal( PascalProc ) + 10 )
      else
        PascalProc  := Pointer( Cardinal( PascalProc ) + 1 );
      PascalComInOut := PascalProc^;
      OrgPascalComInOut := PascalComInOut^;

      SetPascalComInOutIfSane;
    end;

  end
  else
  begin
    // Delphi XE+
    GetDccCallbacks := GetProcAddress( GetModuleHandle( delphicoreide_bpl ), sGetDccCallbacks );
    if Assigned( GetDccCallbacks ) then
    begin
      PascalComInOut := GetDccCallbacks( );
      OrgPascalComInOut := PascalComInOut^;

      SetPascalComInOutIfSane;
    end;
  end;

  UpdateOrgStreamFunctions;
  //AssignFile(LogFile, 'C:\Debug.txt');
  //Rewrite(LogFile);

  IDENotifier       := TIDENotifier.Create( nil );
  if SupportsIDEServices( Services ) then
    NotifierId      := Services.AddNotifier( IDENotifier );
end;

/// <summary>
/// Puts back each compiler callback this unit replaced, but only where the slot still holds our function: another
/// expert may have hooked a slot after us, and overwriting the whole record would drop its hook.
/// </summary>
procedure RestoreHookedSlots;
begin
  if @PascalComInOut.Open = @OpenPascalFile then
    PascalComInOut.Open := OrgPascalComInOut.Open;
  if @PascalComInOut.Read = @ReadPascalFile then
    PascalComInOut.Read := OrgPascalComInOut.Read;
  if @PascalComInOut.CreateV = @CreateVPascalFile then
    PascalComInOut.CreateV := OrgPascalComInOut.CreateV;
  if @PascalComInOut.Create = @CreatePascalFile then
    PascalComInOut.Create := OrgPascalComInOut.Create;
  if @PascalComInOut.Flush = @FlushPascalFile then
    PascalComInOut.Flush := OrgPascalComInOut.Flush;
  if @PascalComInOut.Write = @WritePascalFile then
    PascalComInOut.Write := OrgPascalComInOut.Write;
  if @PascalComInOut.Seek = @SeekPascalFile then
    PascalComInOut.Seek := OrgPascalComInOut.Seek;
  if @PascalComInOut.FileStatus = @FileStatusPascalFile then
    PascalComInOut.FileStatus := OrgPascalComInOut.FileStatus;
  if @PascalComInOut.Close = @ClosePascalFile then
    PascalComInOut.Close := OrgPascalComInOut.Close;
  if @PascalComInOut.FileNameDate = @FileNameDate then
    PascalComInOut.FileNameDate := OrgPascalComInOut.FileNameDate;
  if @PascalComInOut.BMessage = @BMessagePascal then
    PascalComInOut.BMessage := OrgPascalComInOut.BMessage;
  if @PascalComInOut.MultiLineMessage = @MultiLineMessagePascal then
    PascalComInOut.MultiLineMessage := OrgPascalComInOut.MultiLineMessage;
end;

procedure FiniCompileInterceptor;
var
  Services          : IOTAServices50;
begin
  if not Assigned( CompileInterceptorServices ) then
    Exit;
  // From here on GetCompileInterceptorServices returns nil instead of re-initialising and re-patching
  InterceptorFinalized := True;
  // Unhook first: put the compiler's own callbacks back, so no compiler call can reach this DLL's hooks
  // once the services are gone (or once the DLL is unloaded)
  if PascalComInOut <> nil then
  begin
    RestoreHookedSlots;
    PascalComInOut  := nil;
  end;

  if ( NotifierId <> 0 ) and SupportsIDEServices( Services ) then
    Services.RemoveNotifier( NotifierId );
  NotifierId        := 0;
  FreeAndNil( IDENotifier );

  // Clear the global before freeing, so a hook already running on the compiler thread sees nil
  var OldServices   := CompileInterceptorServices;
  CompileInterceptorServices := nil;
  OldServices.Free;
end;

{ TIDENotifier }

procedure TIDENotifier.AfterSave;
begin
end;

procedure TIDENotifier.BeforeSave;
begin
end;

procedure TIDENotifier.Modified;
begin
end;

procedure TIDENotifier.Destroyed;
begin
end;

procedure TIDENotifier.FileNotification( NotifyCode: TOTAFileNotification; const FileName: string;
  var Cancel: Boolean );
begin
end;

procedure TIDENotifier.AfterCompile( Succeeded: Boolean );
begin
end;

procedure TIDENotifier.AfterCompile( Succeeded, IsCodeInsight: Boolean );
begin
end;

procedure TIDENotifier.BeforeCompile( const Project: IInterface; var Cancel: Boolean );
begin
end;

function ReplaceMacros( const S: string; IgnoreList: TStrings = nil ): string;
var
  I, K              : Integer;
  Len               : Integer;
  MacroName, MacroValue: string;
  MyIgnoreList      : Boolean;
begin
  Result            := S;
  Len               := Length( S );
  I                 := Pos( '$(', S );
  if I = 0 then
    Exit; // nothing to do

  MyIgnoreList      := False;
  try
    while I <= Len do
    begin
      if ( I < Len ) and ( Result[ I ] = '$' ) and ( Result[ I + 1 ] = '(' ) then
      begin
        K           := I + 2;
        while ( K <= Len ) and ( Result[ K ] <> ')' ) do
          Inc( K );
        MacroName   := Copy( Result, I + 2, K - I - 2 );
        if ( IgnoreList = nil ) or ( IgnoreList.IndexOf( MacroName ) = -1 ) then
        begin
          Delete( Result, I, K - I + 1 );
          if MacroName <> '' then
          begin
            if IgnoreList = nil then
            begin
              IgnoreList := TStringList.Create;
              MyIgnoreList := True;
            end;
            K       := IgnoreList.Add( MacroName );
            try
              { The IDE puts all macros to the Environment Variables list }
              MacroValue := ReplaceMacros( GetEnvironmentVariable( MacroName ), IgnoreList );
            finally
              IgnoreList.Delete( K );
            end;
            Insert( MacroValue, Result, I );
            Inc( I, Length( MacroValue ) );
          end;
          Len       := Length( Result );
          Dec( I );
        end;
      end;
      Inc( I );
    end;
  finally
    if MyIgnoreList then
      IgnoreList.Free;
  end;
end;

function GetGlobalLibraryPath: string;
var
  Services          : IOTAServices50;
begin
  if SupportsIDEServices( Services ) then
    { VarToStr makes the string unique in our memory manager }
    Result          := VarToStr( Services.GetEnvironmentOptions.Values[ 'LibraryPath' ] )
  else
    Result          := '';
end;

procedure TIDENotifier.BeforeCompile( const Project: IInterface; IsCodeInsight: Boolean;
  var Cancel: Boolean );
var
  {  Names: TOTAOptionNameArray;
    I: Integer;
    f: TextFile;}
  Options           : IOTAOptions;
  ProjectFilename   : string;
  SourcePaths, UnitPaths, DcuOutputDir: string;
  Prj               : IOTAProject;
  Services          : TCompileInterceptorServices;
begin
  // Every compile ( Code Insight ones too ) arrives here: do the option and path work only when an
  // interceptor asked for CompileProject
  Services          := CompileInterceptorServices;
  if ( Services = nil ) or not Services.HasCompileProjects then
    Exit;
  try
    ProjectFilename := '';
    if Project <> nil then
    begin
      { Project Options }
      Options       := nil;
      case DelphiVer of
        1..4: raise Exception.Create( 'Delphi version is not supported' );
        5: Options  := IOTAProject_50( Project ).ProjectOptions;
        6: Options  := IOTAProject_60( Project ).ProjectOptions;
        7: Options  := IOTAProject_70( Project ).ProjectOptions;
        9..14:
          begin
            if Supports( Project, IOTAProject90_140, Prj ) then
            begin
              if ( IOTAProject90_140( Prj ).Personality = sDelphiPersonality ) or
                ( IOTAProject90_140( Prj ).Personality = sDelphiDotNetPersonality ) then
                Options := IOTAProject90_140( Prj ).ProjectOptions
              else
                Exit; // nothing to do
            end;
          end;
      else
        if Supports( Project, IOTAProject, Prj ) then
        begin
          if ( Prj.Personality = sDelphiPersonality ) or
            ( Prj.Personality = sDelphiDotNetPersonality ) then
            Options := Prj.ProjectOptions
          else
            Exit; // nothing to do
        end;
      end;
      if Options <> nil then
      begin
        { VarToStr makes the string unique in our memory manager }
        DcuOutputDir := ReplaceMacros( VarToStr( Options.Values[ 'UnitOutputDir' ] ) );
        UnitPaths   := VarToStr( Options.Values[ 'UnitDir' ] );
        Options     := nil;
      end;
      ProjectFilename := IOTAModule40( Project ).FileName;
    end;

    { Environment Options }

    UnitPaths       := ReplaceMacros( CombineSearchPaths( UnitPaths, GetGlobalLibraryPath( ) ) );

    SourcePaths     := UnitPaths;
    Services.CompileProject( ProjectFilename, UnitPaths, SourcePaths, DcuOutputDir,
      IsCodeInsight, Cancel );

    {  Names := Options.GetOptionNames;
      AssignFile(f, 'C:\EnvNames.txt');
      Rewrite(f);
      for I := 0 to High(Names) do
        WriteLn(f, Names[I].Name, ' = ', VarToStr(Options.Values[Names[I].Name]));
      CloseFile(f);}
  except
    // Bare except: an object raised by another module's RTL misses "on E: Exception"
    if Assigned( OrgPascalComInOut.BMessage ) then
      OrgPascalComInOut.BMessage( mkWarning, 0, '', 0, 0, 0,
        PAnsiChar( UTF8Encode( 'CompilerInterceptor: ' + ExceptObjectText( ExceptObject ) ) ) );
  end;
end;

initialization
  MyHandles         := TBucketList.Create( bl64 );

finalization
  FiniCompileInterceptor;
  FreeAndNil( MyHandles );

end.

