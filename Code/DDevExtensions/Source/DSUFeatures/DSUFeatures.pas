{******************************************************************************}
{*                                                                            *}
{* DDevExtensions                                                             *}
{*                                                                            *}
{* (C) 2006-2009 Andreas Hausladen                                            *}
{*                                                                            *}
{******************************************************************************}

unit DSUFeatures;

/// <summary>
/// Implements the core "DSU" (Delphi Speed Up) IDE-feature hooks: the Ctrl+Close-and-kill
/// behaviour for the IDE main form, the package-cache disable patch, the package loading
/// progress cursor, the TMethodProperty "(nil)" override and the legacy KillAllDexplore
/// helper used on Delphi 2007-XE6 to terminate the DExplorer help viewer.
/// </summary>

interface

/// <summary>
/// Installs or removes the DSU feature hooks (form close, package cache disable, package
/// load cursor, etc.).
/// </summary>
/// <param name="Unload">True to remove all hooks, False to install them.</param>
procedure InitPlugin( Unload: Boolean );

{$IF CompilerVersion <= 28.0} // XE7-, XE8 replaced DExplorer with *.chm files
/// <summary>
/// Enumerates running processes and terminates every dexplore.exe instance. Used on Delphi
/// 2007-XE6 to clean up the orphaned MS Help 2 viewer when the IDE shuts down.
/// </summary>
procedure KillAllDexplore;
{$IFEND}

implementation

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Classes, System.Contnrs, Hooking, Vcl.Controls, Vcl.Forms, Vcl.Dialogs,
  IDEHooks, ToolsAPI, IDEUtils, AppConsts, ImportHooking, Winapi.PsAPI, DesignEditors, System.TypInfo, FeatureSwitches;

{-----------------------------------------------------------------------------}
{ Close all and Kill IDE                                                      }
{-----------------------------------------------------------------------------}
var
  /// <summary>
  /// The trampoline that runs the IDE's own <c>TCustomForm.Close</c> while it is hooked ( Win32 only; nil on
  /// Win64, where <c>RedirectOrgCall</c> hooks nothing, and when the hook could not be installed ).  Kept after
  /// an unload, so a reload re-points the jump without building a second trampoline.
  /// </summary>
  OrgTCustomFormClose: procedure( Self: TCustomForm );
  /// <summary>True while <c>TCustomForm.Close</c> jumps to <c>HookedTCustomFormClose</c>.</summary>
  TCustomFormCloseHooked: Boolean;
  APIHookList       : TJclPeMapImgHooks;

const
  // English
  sConfirmCloseAllAndKillException_Eng = 'An exception occurred while quitting. Do you want to kill Delphi/BCB now?';
  // German
  sConfirmCloseAllAndKillException_Ger = 'Es trat eine Exception während des Beendens auf. Soll der Prozess Delphi/BCB trotzdem beendet werden?';
  (* PrY - French Translation by Pierre Y. / pierre@levosgien.net *)
  sConfirmCloseAllAndKillException_Fre = 'Une erreur s''est produite pendant la fermeture de Delphi/BCB. Voulez-vous terminer le processus?';
  (* /PrY *)

function sConfirmCloseAllAndKillException: string;
begin
  case GetLang of
    LANG_GERMAN: Result := sConfirmCloseAllAndKillException_Ger;
    LANG_FRENCH: Result := sConfirmCloseAllAndKillException_Fre;
  else
    Result          := sConfirmCloseAllAndKillException_Eng;
  end;
end;

/// <summary>
/// Replaces <c>TCustomForm.Close</c> for the whole IDE ( Win32 only ).  Every form's close runs the IDE's own
/// <c>TCustomForm.Close</c> through <c>OrgTCustomFormClose</c>; the main form's close adds two things around it:
/// with Ctrl held, a close that went ahead kills the process at once ( no desktop, options or expert shutdown ),
/// and an exception from <c>OnCloseQuery</c> / <c>OnClose</c> offers to kill it.
/// </summary>
/// <param name="Self">The form being closed.</param>
procedure HookedTCustomFormClose( Self: TCustomForm );
var
  ForceClose        : Boolean;
begin
  if Self = Application.MainForm then
  begin
    ForceClose      := ssCtrl in KeyboardStateToShiftState;
    // The main form's close went ahead exactly when Close called Application.Terminate ( its action was not
    // caNone ).  Terminate only posts WM_QUIT; Terminated turns True when ProcessMessages takes it, so the
    // messages are processed first ( as this hook always did before the kill ).  A close made when Terminated
    // was already True says nothing, so it never kills.
    var bWasTerminated := Application.Terminated;
    try
      OrgTCustomFormClose( Self );
      if ForceClose and not bWasTerminated then
      begin
        Application.ProcessMessages;
        if Application.Terminated then
          TerminateProcess( GetCurrentProcess, 0 );
      end;
    except
      on E: EAbort do
        raise;
      on E: Exception do
      begin
        Application.HandleException( E );
        { The IDE cannot be terminated because OnCloseQuery/OnClose raises an exception.
          Let the user decide if he wants to kill the IDE. }
        if MessageDlg( sConfirmCloseAllAndKillException, mtConfirmation, [ mbYes, mbNo ], 0 ) = mrYes then
          TerminateProcess( GetCurrentProcess, 0 );
      end;
    end;
  end
  else
    OrgTCustomFormClose( Self );
end;

{------------------------------------------------------------------------------------}
{ Property Editor for Methods show "(nil)" if explicitly set to nil in derived class }
{------------------------------------------------------------------------------------}
type
  TMethodPropertyEx = class( TMethodProperty )
  public
    function GetValue: string; override;
  end;

  //  IUpdateManager = interface
  //    ['{7ED7BF35-E349-11D3-AB4A-00C04FB17A72}']
  //    function CanRevert(Instance: TPersistent; PropInfo: PPropInfo): Boolean;
  //    function GetComponent: TComponent;
  //    function GetAncestor: TComponent;
  //    function GetHasDescendents: Boolean;
  //    function GetIsDescendent: Boolean;
  //    procedure Modified;
  //    function NameExists(const Name: string): Boolean;
  //    procedure Notification(Component: TPersistent; Operation: TOperation);
  //    procedure RenameComponent(const CurrentName, NewName: string);
  //    procedure RenameDescendents(const CurrentName, NewName: string);
  //    procedure Revert(Instance: TPersistent; PropInfo: PPropInfo);
  //    procedure Update;
  //    property Component: TComponent read GetComponent;
  //    property Ancestor: TComponent read GetAncestor;
  //    property HasDescendents: Boolean read GetHasDescendents;
  //    property IsDescendent: Boolean read GetIsDescendent;
  //  end;
  //
  //  IInternalRoot = interface(IRoot)
  //    ['{7ED7BF2C-E349-11D3-AB4A-00C04FB17A72}']
  //    function CanRevert(Instance: TPersistent; PropInfo: PPropInfo): Boolean;
  //    procedure CancelModes;
  //    procedure CopySelectionToStream(S: TMemoryStream;
  //      UnitDependencies: TStrings);
  //    procedure DesignerHide;
  //    procedure DesignerShow;
  //    procedure Edit(const Component: TComponent);
  //    function GetCustomModuleClass: TCustomModuleClass;
  //    function GetRootBaseClass: string;
  //    function GetRootClass: TClass;
  //    function GetCustomModule: ICustomModule;
  //    function GetComponentDesigner: IInternalComponentDesigner;
  //    function GetUpdateManager: IUpdateManager;
  //    {...}
  //  end;

function TMethodPropertyEx.GetValue: string;
var
  M                 : TMethod;
  Ancestor          : TComponent;
  AncestorPropInfo  : PPropInfo;
  Comp              : TPersistent;
begin
  M                 := GetMethodValue;
  Result            := Designer.GetMethodName( M );
  Comp              := GetComponent( 0 );
  if ( Result = '' ) {(M.Code = nil) and (M.Data = nil)} and ( Comp is TComponent ) and ( TComponent( Comp ).Name <> '' ) then
  begin
    Ancestor        := nil;
    if Designer.AncestorDesigner <> nil then
      Ancestor      := Designer.AncestorDesigner.GetComponent( TComponent( Comp ).Name );
    if Ancestor = nil then
    begin
      // In a Frame?
//      Self.GetComponent()

// Idea: Aren't modified items painted with a "bold" font? See this code.

    end;

    if Ancestor <> nil then
    begin
      AncestorPropInfo := System.TypInfo.GetPropInfo( Ancestor, UTF8ToString( Self.GetPropInfo.Name ), [ tkMethod ] );
      if AncestorPropInfo <> nil then
      begin
        if System.TypInfo.GetMethodProp( Ancestor, AncestorPropInfo ).Code <> nil then
          Result    := '(nil)';
      end;
    end;
  end;
end;

function TMethodProperty_NewInstance( AClass: TClass ): TObject;
begin
  Result            := TMethodPropertyEx.NewInstance;
end;

{-----------------------------------------------------------------------------}
{ Package Loading changes mouse Cursor to crAppWait                           }
{-----------------------------------------------------------------------------}

function HookedLoadPackageEx( const Name: string; AValidatePackage: TValidatePackageProc ): HMODULE;
var
  LastCursor        : TCursor;
  MainCaption       : string;
  CursorChanged     : Boolean;
  CaptionChanged    : Boolean;
begin
  LastCursor        := crDefault;
  CursorChanged     := False;
  CaptionChanged    := False;
  if ( Application <> nil ) and ( Application.MainForm <> nil ) and
    Application.MainForm.Visible then
  begin
    MainCaption     := Application.MainForm.Caption;
    Application.MainForm.Caption := Format( '%s  [Loading %s]', [ MainCaption, ExtractFileName( Name ) ] );
    CaptionChanged  := True;
    { Change mouse cursor only when mainform is visible }
    LastCursor      := Screen.Cursor;
    if LastCursor = crDefault then
    begin
      CursorChanged := True;
      Screen.Cursor := crAppStart;
    end;
  end;

  try
    Result          := LoadPackage( Name, AValidatePackage );
  finally
    { Only restore the caption if we actually changed it. During early IDE
      startup (when many packages load) MainForm may be nil or hidden, so
      MainCaption was never captured and touching Application.MainForm.Caption
      here would blank the caption or AV in the finally. }
    if CaptionChanged and ( Application <> nil ) and ( Application.MainForm <> nil ) then
      Application.MainForm.Caption := MainCaption;
    if CursorChanged and ( Screen.Cursor = crAppStart ) then
      Screen.Cursor := LastCursor;
  end;
end;

{-----------------------------------------------------------------------------}
{ DisablePackageCache                                                         }
{-----------------------------------------------------------------------------}

procedure PreInit;
const
  sLoadPackageCache = '@Pascpppakmgr@TProfileData@LoadPackageCache$qqr' + _xp_ + System_Inifiles_TCustomIniFile;
  sSavePackageCache = '@Pascpppakmgr@TProfileData@SavePackageCache$qqr' + _xp_ + System_Inifiles_TCustomIniFile + 'o';

  sPaletteItemDelegateSaveData = '@Comppalmgr@TComponentPalettePageItemDelegate@SaveData$qqr' + _xp_ + System_Inifiles_TCustomIniFile;
  sPaletteItemDelegateLoadData = '@Comppalmgr@TComponentPalettePageItemDelegate@LoadData$qqr' + _xp_ + System_Inifiles_TCustomIniFile;

  RetCode           : Byte = $C3;
  CLogPrefix        = 'DDevExtensions: package cache left enabled: ';
var
  LibDelphiCoreide  : THandle;
  aNames            : array[ 0..3 ] of PAnsiChar;
  aProcs            : array[ 0..3 ] of Pointer;
begin
  { Disable Package and Palette cache }
  // This runs in the unit's initialization, before RegisterIDEPlugins reads the feature switch, and must: the
  // package cache is loaded at start-up.  So it asks the switch itself; DisabledFeatures=DSUFeatures stops it too.
  if IsFeatureSwitchedOff( GetEnvironmentVariable( CDisabledFeaturesVariable ), 'DSUFeatures' ) then Exit;
  if not ReadGlobalRegOption( 'DDevExDisablePackageCache', False ) then Exit;

  LibDelphiCoreide  := GetModuleHandle( delphicoreide_bpl );
  if LibDelphiCoreide = 0 then
  begin
    OutputDebugString( PChar( CLogPrefix + delphicoreide_bpl + ' is not loaded' ) );
    Exit;
  end;

  aNames[ 0 ]       := sLoadPackageCache;
  aNames[ 1 ]       := sSavePackageCache;
  aNames[ 2 ]       := sPaletteItemDelegateLoadData;
  aNames[ 3 ]       := sPaletteItemDelegateSaveData;
  // All four are found before any is patched: a cache that is still loaded but no longer saved ( or the reverse ) is
  // worse than either.  A write that then fails on a later one is only logged; the IDE has no way to undo the others.
  for var iI := 0 to High( aNames ) do
  begin
    aProcs[ iI ]    := DbgStrictGetProcAddress( LibDelphiCoreide, aNames[ iI ] );
    if aProcs[ iI ] = nil then
    begin
      OutputDebugString( PChar( CLogPrefix + string( AnsiString( aNames[ iI ] ) ) + ' not found in ' + delphicoreide_bpl ) );
      Exit;
    end;
  end;
  for var iI := 0 to High( aProcs ) do
    if not InjectCode( aProcs[ iI ], @RetCode, 1 ) then
    begin
      // Taken first: the string conversions below allocate, and may change it
      var nError    := Winapi.Windows.GetLastError;
      OutputDebugString( PChar( Format( 'DDevExtensions: could not patch %s ( error %d )',
            [ string( AnsiString( aNames[ iI ] ) ), nError ] ) ) );
    end;
end;

{-----------------------------------------------------------------------------}
{ InitPlugin                                                                  }
{-----------------------------------------------------------------------------}

procedure InitPlugin( Unload: Boolean );
const
  sLoadPackageEx    = Unit_System_SysUtils + '@LoadPackage$qqrx20System@UnicodeStringpqqrui$o';
var
  LibCoreide, LibRtl: THandle;
begin
  if not Unload then
  begin
    // Chain-back hook: the IDE's own TCustomForm.Close still does the work.  RedirectOrgCall returns nil on
    // Win64 ( nothing hooked ) and raises when Close's prologue holds an instruction it cannot move.
    try
      if not Assigned( OrgTCustomFormClose ) then
        @OrgTCustomFormClose := RedirectOrgCall( @TCustomForm.Close, @HookedTCustomFormClose )
      else
        RedirectOrg( @TCustomForm.Close, @HookedTCustomFormClose );
      TCustomFormCloseHooked := Assigned( OrgTCustomFormClose );
    except
      on E: Exception do
        OutputDebugString( PChar( 'DDevExtensions: TCustomForm.Close not hooked ( Ctrl+close kill off ): ' +
          E.ClassName + ': ' + E.Message ) );
    end;

    LibCoreide      := GetModuleHandle( coreide_bpl );
    LibRtl          := GetModuleHandle( rtl_bpl );

    APIHookList     := TJclPeMapImgHooks.Create;
    // HookImport records the hook in APIHookList, so freeing the list on unload restores coreide's
    // import; the class function ReplaceImport used before patched the slot without recording it,
    // leaving coreide calling into this DLL after it was unloaded.
    if ( LibCoreide = 0 ) or ( LibRtl = 0 ) then
      OutputDebugString( PChar( Format( 'DDevExtensions: package-load hook skipped: %s or %s is not loaded',
            [ coreide_bpl, rtl_bpl ] ) ) )
    else if not APIHookList.HookImport( Pointer( LibCoreide ), LibRtl, rtl_bpl, sLoadPackageEx, @HookedLoadPackageEx ) then
      OutputDebugString( PChar( Format( 'DDevExtensions: could not hook %s''s import of LoadPackage from %s (error %d)',
            [ coreide_bpl, rtl_bpl, GetLastError ] ) ) );

    //ReplaceVmtField(TMethodProperty, @TMethodProperty.NewInstance, @TMethodProperty_NewInstance);
  end
  else
  begin
    //ReplaceVmtField(TMethodProperty, @TMethodProperty_NewInstance, @TMethodProperty.NewInstance);
    if TCustomFormCloseHooked then
      RestoreOrgCall( @TCustomForm.Close, @OrgTCustomFormClose );
    TCustomFormCloseHooked := False;
    FreeAndNil( APIHookList );
  end;
end;

{--------------------------------------------------------------------------------------------------}

{$IF CompilerVersion <= 28.0} // XE7-, XE8 replaced DExplorer with *.chm files

function KillProcessFileName( const ProcessName: string; PID: DWORD ): Boolean;
var
  Handle            : THandle;
  S                 : string;
begin
  Result            := False;
  Handle            := OpenProcess( PROCESS_QUERY_INFORMATION or PROCESS_VM_READ or PROCESS_TERMINATE, False, PID );
  if Handle <> 0 then
  begin
    try
      SetLength( S, MAX_PATH );
      if GetModuleFileNameEx( Handle, 0, PChar( S ), MAX_PATH ) > 0 then
      begin
        SetLength( S, StrLen( PChar( S ) ) );
        if AnsiSameText( ExtractFileName( S ), ProcessName ) then
        begin
          TerminateProcess( Handle, 1 );
          Result    := True;
        end;
      end
      else
        Result      := False;
    finally
      CloseHandle( Handle );
    end;
  end;
end;

procedure KillAllDexplore;
const
  ProcessName       = 'dexplore.exe';
var
  PIDs              : array of DWORD;
  Needed            : DWORD;
  NeededCount       : Integer;
  I                 : Integer;
  Success           : Boolean;
begin
  SetLength( PIDs, 1024 );
  Success           := EnumProcesses( @PIDs[ 0 ], SizeOf( DWORD ) * Length( PIDs ), Needed );
  NeededCount       := ( Needed div SizeOf( DWORD ) );
  if NeededCount >= Length( PIDs ) then
  begin
    SetLength( PIDs, NeededCount );
    Success         := EnumProcesses( @PIDs[ 0 ], SizeOf( DWORD ) * Length( PIDs ), Needed );
  end;

  if Success then
    for I := 0 to NeededCount - 1 do
      KillProcessFileName( ProcessName, PIDs[ I ] );
end;
{$IFEND}

initialization
  PreInit;

end.

