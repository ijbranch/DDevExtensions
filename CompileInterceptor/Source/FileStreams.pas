{******************************************************************************}
{*                                                                            *}
{* CompileInterceptor IDE Plugin                                              *}
{*                                                                            *}
{* (C) 2006-2011 Andreas Hausladen                                            *}
{*                                                                            *}
{******************************************************************************}

unit FileStreams;

/// <summary>
/// A <see cref="TStream"/> over a compiler file handle that calls the Delphi compiler's original file I/O
/// callbacks ( <see cref="TOrgStream"/> ).  The write pool, buffered writer, injecting stream, shared file cache and
/// whole-file readers that were here served only the C++ compiler path, which no build uses, and are removed.
/// </summary>

{$I CompileInterceptor.inc}

interface

uses
  Winapi.Windows, System.Classes;

type
{$IFNDEF UNICODE}
  /// <summary>Pre-Unicode alias for <c>AnsiString</c> with raw byte semantics.</summary>
  RawByteString = AnsiString;
  /// <summary>Pre-Unicode alias for the wide string type used for Unicode payloads.</summary>
  UnicodeString = WideString;
{$ENDIF UNICODE}

  /// <summary>Pointer to a <see cref="TOrgStreamData"/> record.</summary>
  POrgStreamData = ^TOrgStreamData;
  /// <summary>
  /// Snapshot of the original (pre-hook) Pascal compiler file I/O callbacks. Streams in
  /// this unit invoke these to perform the underlying disk operations.
  /// </summary>
  TOrgStreamData = record
    /// <summary>Original compiler file open callback.</summary>
    Open: function( const Filename: PAnsiChar ): THandle; pascal;
    /// <summary>Original compiler file seek callback.</summary>
    Seek: function( hFile: THandle; Offset, Origin: Integer ): Integer; pascal;
    /// <summary>Original compiler file read callback.</summary>
    Read: function( hFile: THandle; Buffer: PByte; Size: Cardinal ): Integer; pascal;
    /// <summary>Original compiler file write callback.</summary>
    Write: function( hFile: THandle; Buffer: PByte; Size: Cardinal ): Integer; pascal;
    /// <summary>Original compiler file status callback returning date and size.</summary>
    FileStatus: function( hFile: THandle; out FileDate: Integer; out FileSize: Integer ): Integer; pascal;
  end;

  /// <summary>
  /// VCL <see cref="TStream"/> facade over a compiler file handle that delegates each
  /// operation back to the IDE's original file I/O callbacks held in
  /// <see cref="TOrgStreamData"/>.
  /// </summary>
  TOrgStream = class( TStream )
  private
    /// <summary>Compiler-issued file handle.</summary>
    FHandle: THandle;
    /// <summary>Pointer to the original compiler I/O callbacks.</summary>
    FOrgStreamData: POrgStreamData;
  protected
    /// <summary>32-bit <c>SetSize</c>: routes through <c>Seek</c>.</summary>
    /// <param name="NewSize">Position to seek to.</param>
    procedure SetSize( NewSize: Longint ); override;
{$IFDEF COMPILER6_UP}
    /// <summary>64-bit <c>SetSize</c>: routes through <c>Seek</c>.</summary>
    /// <param name="NewSize">Position to seek to.</param>
    procedure SetSize( const NewSize: Int64 ); override;
{$ENDIF COMPILER6_UP}
  public
    /// <summary>Creates a stream over the compiler file handle <paramref name="AHandle"/> using the supplied callbacks.</summary>
    /// <param name="AHandle">File handle issued by the original compiler open callback.</param>
    /// <param name="AOrgStreamData">Original compiler I/O callbacks used for every operation.</param>
    constructor Create( AHandle: THandle; AOrgStreamData: POrgStreamData );

    /// <summary>Reads up to <paramref name="Count"/> bytes via the original compiler read callback.</summary>
    /// <param name="Buffer">Receives the bytes read.</param>
    /// <param name="Count">Maximum number of bytes to read.</param>
    /// <returns>Number of bytes read, or 0 when the handle is invalid.</returns>
    function Read( var Buffer; Count: Integer ): Integer; override;
    /// <summary>Writes up to <paramref name="Count"/> bytes via the original compiler write callback.</summary>
    /// <param name="Buffer">Bytes to write.</param>
    /// <param name="Count">Number of bytes to write.</param>
    /// <returns>Number of bytes written, or 0 when the handle is invalid.</returns>
    function Write( const Buffer; Count: Integer ): Integer; override;
{$IFDEF COMPILER6_UP}
    /// <summary>Repositions via the original compiler seek callback (64-bit overload).</summary>
    /// <param name="Offset">Distance to move, relative to <paramref name="Origin"/>.</param>
    /// <param name="Origin">Reference point: beginning, current position or end.</param>
    /// <returns>The original seek callback's result, or 0 when the handle is invalid.</returns>
    function Seek( const Offset: Int64; Origin: TSeekOrigin ): Int64; override;
{$ELSE}
    /// <summary>Repositions via the original compiler seek callback (32-bit overload).</summary>
    /// <param name="Offset">Distance to move, relative to <paramref name="Origin"/>.</param>
    /// <param name="Origin">Reference point: beginning, current position or end.</param>
    /// <returns>The original seek callback's result, or 0 when the handle is invalid.</returns>
    function Seek( Offset: Longint; Origin: Word ): Longint; override;
{$ENDIF COMPILER6_UP}

    /// <summary>Underlying compiler file handle.</summary>
    property Handle: THandle read FHandle;
  end;

implementation

{ TOrgStream }

constructor TOrgStream.Create( AHandle: THandle; AOrgStreamData: POrgStreamData );
begin
  inherited Create;
  FHandle           := AHandle;
  FOrgStreamData    := AOrgStreamData;
end;

procedure TOrgStream.SetSize( NewSize: Longint );
begin
{$IFDEF COMPILER6_UP}
  SetSize( Int64( NewSize ) );
{$ELSE}
  Seek( NewSize, soFromBeginning );
{$ENDIF COMPILER6_UP}
end;

{$IFDEF COMPILER6_UP}
procedure TOrgStream.SetSize( const NewSize: Int64 );
begin
  Seek( NewSize, soBeginning );
end;
{$ENDIF COMPILER6_UP}

function TOrgStream.Read( var Buffer; Count: Integer ): Integer;
begin
  if FHandle <> INVALID_HANDLE_VALUE then
    Result          := FOrgStreamData.Read( FHandle, PByte( @Buffer ), Count )
  else
    Result          := 0;
end;

function TOrgStream.Write( const Buffer; Count: Integer ): Integer;
begin
  if FHandle <> INVALID_HANDLE_VALUE then
    Result          := FOrgStreamData.Write( FHandle, PByte( @Buffer ), Count )
  else
    Result          := 0;
end;

{$IFDEF COMPILER6_UP}
function TOrgStream.Seek( const Offset: Int64; Origin: TSeekOrigin ): Int64;

{$ELSE}
function TOrgStream.Seek( Offset: Longint; Origin: Word ): Longint;
{$ENDIF COMPILER6_UP}
begin
  if FHandle <> INVALID_HANDLE_VALUE then
    Result          := FOrgStreamData.Seek( FHandle, Integer( Offset ), Integer( Origin ) )
  else
    Result          := 0;
end;

end.
