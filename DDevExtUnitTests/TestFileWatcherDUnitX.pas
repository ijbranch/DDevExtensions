unit TestFileWatcherDUnitX;

/// <summary>
/// DUnitX test fixture for <c>FileWatcher</c>, the directory watcher behind External Mod Monitor.
/// Uses real folders under %TEMP% and pumps <c>CheckSynchronize</c>, because the change callback
/// is queued to the main thread.
/// </summary>

interface

uses
  System.SysUtils, DUnitX.TestFramework;

type
  /// <summary>DUnitX test fixture exercising <c>TFileWatcher</c>.</summary>
  [ TestFixture ]
  TTestFileWatcher = class
  private
    /// <summary>Root scratch folder for the test, deleted in TearDown.</summary>
    FRoot: string;
    /// <summary>Full path of the last matching file reported by the watcher.</summary>
    FChanged: string;
    /// <summary>When set, only a report of this file is recorded in FChanged.</summary>
    FExpected: string;
    /// <summary>Directory of the last overflow reported by the watcher.</summary>
    FOverflowDir: string;
    /// <summary>Records Directory as the last overflow reported.</summary>
    /// <param name="Directory">The directory whose changes overflowed.</param>
    procedure HandleOverflow( const Directory: string );
    /// <summary>Records FileName as the last change reported.</summary>
    /// <param name="FileName">Full path of the modified file.</param>
    procedure HandleChange( const FileName: string );
    /// <summary>Pumps queued main-thread calls until a change is reported or ATimeoutMs passes.</summary>
    /// <param name="ATimeoutMs">Maximum wait in milliseconds.</param>
    /// <returns>True when a change was reported in time.</returns>
    function WaitForChange( ATimeoutMs: Cardinal ): Boolean;
    /// <summary>
    /// Repeats AAction until the watcher reports AExpected or ATimeoutMs passes.  Replaces a fixed
    /// start-up sleep: the worker issues its first read asynchronously, so a change made before
    /// that is not seen, and repeating the change is the only portable readiness test.
    /// </summary>
    /// <param name="AAction">Makes one change to the watched folder.</param>
    /// <param name="AExpected">Full path the watcher must report.</param>
    /// <param name="ATimeoutMs">Overall time limit in milliseconds.</param>
    /// <returns>True when AExpected was reported in time.</returns>
    function RepeatUntilReported( const AAction: TProc; const AExpected: string; ATimeoutMs: Cardinal ): Boolean;
  public
    /// <summary>Creates the scratch root folder.</summary>
    [ Setup ]
    procedure Setup;
    /// <summary>Deletes the scratch root folder and everything below it.</summary>
    [ TearDown ]
    procedure TearDown;
    /// <summary>Proves a modification in a single watched folder is reported with its full path.</summary>
    [ Test ]
    procedure TestReportsModification;
    /// <summary>
    /// Proves more than 62 watched folders still work: a change in the last folder is reported
    /// and ClearWatches returns promptly.  The old WaitForMultipleObjects loop failed past 64
    /// handles and reported nothing from any folder.
    /// </summary>
    [ Test ]
    procedure TestMoreThan62FoldersAndPromptStop;
    /// <summary>
    /// Proves a save made by renaming a temporary file over the original (delete, then rename) is
    /// reported under the original name.  Only in-place writes were reported before.
    /// </summary>
    [ Test ]
    procedure TestReportsRenameIntoPlace;
    /// <summary>
    /// Proves a burst of changes larger than the notification buffer is reported as an overflow of
    /// its directory.  Windows completes such a read with no records, and the watcher dropped it,
    /// so every change in the burst went unseen.
    /// </summary>
    [ Test ]
    procedure TestReportsOverflow;
  end;

implementation

uses
  Winapi.Windows, Winapi.TlHelp32, System.Classes, System.IOUtils, System.Generics.Collections, FileWatcher;

procedure TTestFileWatcher.Setup;
begin
  FRoot             := TPath.Combine( TPath.GetTempPath, 'DDevExtWatchTest' + IntToStr( GetCurrentProcessId ) );
  TDirectory.CreateDirectory( FRoot );
  FChanged          := '';
end;

procedure TTestFileWatcher.TearDown;
begin
  TDirectory.Delete( FRoot, True );
  // the fixture outlives the test: a string kept here counts as memory the test leaked
  FRoot             := '';
  FChanged          := '';
  FExpected         := '';
  FOverflowDir      := '';
end;

procedure TTestFileWatcher.HandleOverflow( const Directory: string );
begin
  FOverflowDir      := Directory;
end;

procedure TTestFileWatcher.HandleChange( const FileName: string );
begin
  if ( FExpected = '' ) or SameText( FileName, FExpected ) then
    FChanged        := FileName;
end;

function TTestFileWatcher.RepeatUntilReported( const AAction: TProc; const AExpected: string; ATimeoutMs: Cardinal ): Boolean;
begin
  FExpected         := AExpected;
  FChanged          := '';
  var iStart        := GetTickCount64;
  repeat
    AAction( );
    if WaitForChange( 500 ) then
      Exit( True );
  until GetTickCount64 - iStart >= ATimeoutMs;
  Result            := False;
end;

function TTestFileWatcher.WaitForChange( ATimeoutMs: Cardinal ): Boolean;
begin
  var iStart        := GetTickCount64;
  while ( FChanged = '' ) and ( GetTickCount64 - iStart < ATimeoutMs ) do
  begin
    CheckSynchronize( 20 );
    Sleep( 10 );
  end;
  Result            := FChanged <> '';
end;

/// <summary>Creates AFile with a little initial content, so a later append is a modification.</summary>
/// <param name="AFile">Full path of the file to create.</param>
procedure CreateFileQuietly( const AFile: string );
begin
  TFile.WriteAllText( AFile, 'one' );
end;

procedure TTestFileWatcher.TestReportsModification;
begin
  var sDir          := TPath.Combine( FRoot, 'single' );
  TDirectory.CreateDirectory( sDir );
  var sFile         := TPath.Combine( sDir, 'Unit1.pas' );
  CreateFileQuietly( sFile );

  var oWatcher      := TFileWatcher.Create;
  try
    oWatcher.OnFileChanged := HandleChange;
    oWatcher.AddWatch( sDir );
    Assert.IsTrue( RepeatUntilReported(
        procedure
        begin
          TFile.AppendAllText( sFile, 'two' );
        end, sFile, 10000 ), 'No change reported' );
    Assert.AreEqual( sFile, FChanged, True );
  finally
    oWatcher.Free;
  end;
end;

procedure TTestFileWatcher.TestMoreThan62FoldersAndPromptStop;
const
  cFolders          = 70;
begin
  var sLastFile     := '';
  var oWatcher      := TFileWatcher.Create;
  oWatcher.OnFileChanged := HandleChange;
  for var iIndex: Integer := 1 to cFolders do
  begin
    var sDir        := TPath.Combine( FRoot, 'D' + IntToStr( iIndex ) );
    TDirectory.CreateDirectory( sDir );
    sLastFile       := TPath.Combine( sDir, 'Unit1.pas' );
    CreateFileQuietly( sLastFile );
    oWatcher.AddWatch( sDir );
  end;

  var sTarget       := sLastFile;
  var bChanged      := RepeatUntilReported(
    procedure
    begin
      TFile.AppendAllText( sTarget, 'two' );
    end, sTarget, 10000 );

  var oStopper      := TThread.CreateAnonymousThread(
    procedure
    begin
      oWatcher.ClearWatches;
    end );
  oStopper.FreeOnTerminate := False;
  oStopper.Start;
  var bStopped      := WaitForSingleObject( oStopper.Handle, 5000 ) = WAIT_OBJECT_0;
  if bStopped then
  begin
    oStopper.Free;
    oWatcher.Free;
  end; // else both are leaked on purpose: freeing them would hang the test run

  Assert.IsTrue( bStopped, 'ClearWatches did not return within 5 s' );
  Assert.IsTrue( bChanged, 'No change reported from folder ' + IntToStr( cFolders ) );
  Assert.AreEqual( sLastFile, FChanged, True );
end;

procedure TTestFileWatcher.TestReportsRenameIntoPlace;
begin
  var sDir          := TPath.Combine( FRoot, 'rename' );
  TDirectory.CreateDirectory( sDir );
  var sFile         := TPath.Combine( sDir, 'Unit1.pas' );
  var sTemp         := TPath.Combine( sDir, 'Unit1.pas.tmp' );
  CreateFileQuietly( sFile );

  var oWatcher      := TFileWatcher.Create;
  try
    oWatcher.OnFileChanged := HandleChange;
    oWatcher.AddWatch( sDir );
    Assert.IsTrue( RepeatUntilReported(
        procedure
        begin
          CreateFileQuietly( sTemp );
          TFile.Delete( sFile );
          TFile.Move( sTemp, sFile );
        end, sFile, 10000 ), 'No change reported' );
    Assert.AreEqual( sFile, FChanged, True );
  finally
    oWatcher.Free;
  end;
end;

const
  /// <summary>Access right to suspend and resume a thread ( winnt.h ).</summary>
  cThreadSuspendResume = $0002;

/// <summary>Opens a thread by id; Winapi.Windows does not declare it.</summary>
/// <param name="dwDesiredAccess">Access rights requested.</param>
/// <param name="bInheritHandle">Whether child processes inherit the handle.</param>
/// <param name="dwThreadId">The thread's id.</param>
/// <returns>The thread handle, or 0 on failure.</returns>
function OpenThread( dwDesiredAccess: DWORD; bInheritHandle: BOOL; dwThreadId: DWORD ): THandle; stdcall;
  external kernel32 name 'OpenThread';

/// <summary>Lists the ids of this process's threads.</summary>
/// <returns>The thread ids.</returns>
function ProcessThreadIds: TList<DWORD>;
begin
  Result            := TList<DWORD>.Create;
  var hSnap         := CreateToolhelp32Snapshot( TH32CS_SNAPTHREAD, 0 );
  if hSnap = INVALID_HANDLE_VALUE then
    RaiseLastOSError;
  try
    var rEntry      : TThreadEntry32;
    rEntry.dwSize   := SizeOf( rEntry );
    if Thread32First( hSnap, rEntry ) then
      repeat
        if rEntry.th32OwnerProcessID = GetCurrentProcessId then
          Result.Add( rEntry.th32ThreadID );
      until not Thread32Next( hSnap, rEntry );
  finally
    CloseHandle( hSnap );
  end;
end;

procedure TTestFileWatcher.TestReportsOverflow;
const
  cFiles            = 200;
begin
  var sDir          := TPath.Combine( FRoot, 'burst' );
  TDirectory.CreateDirectory( sDir );
  // Long names: each record is about 400 bytes, so ten changes fill the 4 KB buffer.
  var aFiles        : TArray<string>;
  SetLength( aFiles, cFiles );
  for var iFile := 0 to cFiles - 1 do
  begin
    aFiles[ iFile ] := TPath.Combine( sDir, Format( '%.3d', [ iFile ] ) + StringOfChar( 'x', 180 ) + '.pas' );
    CreateFileQuietly( aFiles[ iFile ] );
  end;

  var oBefore       := ProcessThreadIds;
  var oWatcher      := TFileWatcher.Create;
  try
    oWatcher.OnFileChanged := HandleChange;
    oWatcher.OnOverflow := HandleOverflow;
    oWatcher.AddWatch( sDir );
    Assert.IsTrue( RepeatUntilReported(
        procedure
        begin
          TFile.AppendAllText( aFiles[ 0 ], 'two' );
        end, aFiles[ 0 ], 10000 ), 'The watcher never started' );

    // The worker re-arms its read faster than files can be written, so hold it still: the
    // changes then pile up in Windows' own buffer, which overflows.
    var oAfter      := ProcessThreadIds;
    var hWorker     : THandle := 0;
    try
      for var iId in oAfter do
        if not oBefore.Contains( iId ) then
        begin
          Assert.AreEqual( THandle( 0 ), hWorker, 'More than one new thread' );
          hWorker   := OpenThread( cThreadSuspendResume, False, iId );
        end;
    finally
      oAfter.Free;
    end;
    Assert.AreNotEqual( THandle( 0 ), hWorker, 'Worker thread not found' );
    try
      Assert.AreNotEqual( DWORD( -1 ), SuspendThread( hWorker ), 'SuspendThread' );
      try
        for var sFile in aFiles do
          TFile.AppendAllText( sFile, 'more' );
      finally
        ResumeThread( hWorker );
      end;
    finally
      CloseHandle( hWorker );
    end;

    var iStart      := GetTickCount64;
    while ( FOverflowDir = '' ) and ( GetTickCount64 - iStart < 10000 ) do
      CheckSynchronize( 20 );
    Assert.AreEqual( IncludeTrailingPathDelimiter( sDir ), FOverflowDir, 'No overflow reported' );

    // The watch survives the overflow: a later change is still reported.
    Assert.IsTrue( RepeatUntilReported(
        procedure
        begin
          TFile.AppendAllText( aFiles[ 1 ], 'after' );
        end, aFiles[ 1 ], 10000 ), 'The watch stopped after the overflow' );
  finally
    oWatcher.Free;
    oBefore.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture( TTestFileWatcher );

end.

