{******************************************************************************}
{*                                                                            *}
{* DDevExtensions                                                             *}
{*                                                                            *}
{* (C) 2006-2011 Andreas Hausladen                                            *}
{*                                                                            *}
{******************************************************************************}

unit FrmeOptionPageDSUFeatures;

/// <summary>
/// Options page and configuration class for the "Extended IDE Settings" feature group.
/// Owns the persisted settings (TDSUFeaturesConfig), drives the editor double-click zoom
/// patches, source-formatter hotkey override, structure view search hotkey, project manager
/// "show file project" decoration, "don't break on spawned processes" debugger tweak, the
/// Ctrl+F1 confirmation dialog and several other low-level IDE behaviour switches.
/// </summary>

{$I ..\DelphiExtension.inc}

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Classes, Vcl.Graphics, Vcl.Controls, Vcl.Forms,
  Vcl.Dialogs, ToolsAPI,
{$IF CompilerVersion >= 23.0}
  PlatformAPI,
{$IFEND}
  DCCStrs, FrmTreePages, PluginConfig, Vcl.StdCtrls,
  ModuleData, FrmeBase, Vcl.ExtCtrls, Vcl.ActnList, Vcl.Menus, VirtTreeHandler, Vcl.ComCtrls;

type
  /// <summary>
  /// Action performed when the user double-clicks an editor tab: do nothing, zoom the
  /// editor or "super-zoom" (full-screen the editor pane).
  /// </summary>
  TEditorDblClickAction = ( ecaNone, ecaZoom, ecaSuperZoom );

  /// <summary>
  /// Persisted configuration and runtime hook controller for the Extended IDE Settings.
  /// Storage backs the DSUFeatures.xml file in the Application Data directory.
  /// </summary>
  TDSUFeaturesConfig = class( TPluginConfig )
  private
    /// <summary>Backing field for DisablePackageCache.</summary>
    FDisablePackageCache: Boolean;
    //FDisableEditorClearType: Boolean;
    /// <summary>Backing field for EditorDblClickAction.</summary>
    FEditorDblClickAction: TEditorDblClickAction;
    /// <summary>Cached byte offset of the IDE's tab-control zoom-mode flag, found by signature scan.</summary>
    FZoomModeOffset: Integer;
{$IF CompilerVersion = 21.0} // Delphi 2010
    /// <summary>Backing field for IncBuildNumOnBuildOnly (Delphi 2010 only).</summary>
    FIncBuildNumOnBuildOnly: Boolean;
{$IFEND}
{$IF CompilerVersion >= 21.0} // Delphi 2010+
    /// <summary>Backing field for DisableSourceFormatterHotkey.</summary>
    FDisableSourceFormatterHotkey: Boolean;
    /// <summary>Original Format-Source action shortcut, captured before disabling.</summary>
    FFormatSourceOrgShortCut: TShortCut;
{$ELSE}
    /// <summary>Backing field for DisableCodeFolding (Delphi 2009 and earlier).</summary>
    FDisableCodeFolding: Boolean;
    /// <summary>Backing field for ReplacePackageAddContain (Delphi 2009 and earlier).</summary>
    FReplacePackageAddContain: Boolean;
{$IFEND}
    /// <summary>Backing field for ShowFileProjectInPrjMgr.</summary>
    FShowFileProjectInPrjMgr: Boolean;
    /// <summary>Backing field for StructureViewSearchHotKey.</summary>
    FStructureViewSearchHotKey: TShortCut;
    /// <summary>Backing field for ReplaceOpenFileAtCursor.</summary>
    FReplaceOpenFileAtCursor: Boolean;
    /// <summary>Backing field for ShowAllFrames.</summary>
    FShowAllFrames: Boolean;
    /// <summary>Backing field for DontBreakOnSpawnedProcesses.</summary>
    FDontBreakOnSpawnedProcesses: Boolean;
    /// <summary>Backing field for KillDExplore.</summary>
    FKillDExplore: Boolean;
    /// <summary>Backing field for ConfirmDlgOnDebugCtrlF1.</summary>
    FConfirmDlgOnDebugCtrlF1: Boolean;
    /// <summary>Backing field for DisableAlphaSortClassCompletion.</summary>
    FDisableAlphaSortClassCompletion: Boolean;
    /// <summary>Backing field for TopSearchBar; mirrors the IDE's own Globals\TopSearchBar registry value.</summary>
    FTopSearchBar: Boolean;

    /// <summary>Setter for DisablePackageCache; writes the registry flag the IDE consults.</summary>
    /// <param name="Value">True to disable the IDE's package and palette caches.</param>
    procedure SetDisablePackageCache( Value: Boolean );
    /// <summary>Setter for EditorDblClickAction; installs/removes the desktop-load hook and patches the IDE.</summary>
    /// <param name="Value">What an editor tab double-click does: nothing, zoom or super-zoom.</param>
    procedure SetEditorDblClickAction( Value: TEditorDblClickAction );
{$IF CompilerVersion = 21.0} // Delphi 2010
    /// <summary>Setter for IncBuildNumOnBuildOnly; binary-patches AfterCompile to gate version increments.</summary>
    /// <param name="Value">True to increment the build number only on Build.</param>
    procedure SetIncBuildNumOnBuildOnly( const Value: Boolean );
{$IFEND}
{$IF CompilerVersion >= 21.0} // Delphi 2010+
    /// <summary>Setter for DisableSourceFormatterHotkey; removes the Ctrl+D hotkey from the source formatter action.</summary>
    /// <param name="Value">True to remove the source formatter's keyboard shortcut.</param>
    procedure SetDisableSourceFormatterHotkey( Value: Boolean );
{$ELSE}
    /// <summary>Setter for DisableCodeFolding; hooks TUnitManager.GetRegions to return nil.</summary>
    /// <param name="Value">True to disable the code-folding region calculation.</param>
    procedure SetDisableCodeFolding( const Value: Boolean );
    /// <summary>Setter for ReplacePackageAddContain; reroutes Add menu in package projects.</summary>
    /// <param name="Value">True to reroute the package "Add" command through the regular project Add.</param>
    procedure SetReplacePackageAddContain( const Value: Boolean );
{$IFEND}
    /// <summary>Setter for ShowFileProjectInPrjMgr; toggles project name suffix decoration.</summary>
    /// <param name="Value">True to append the owning project name to file nodes in the project manager.</param>
    procedure SetShowFileProjectInPrjMgr( const Value: Boolean );
    /// <summary>Setter for StructureViewSearchHotKey; updates the StructureViewSearch hotkey.</summary>
    /// <param name="Value">The new shortcut that opens the Structure View search.</param>
    procedure SetStructureViewSearchHotKey( const Value: TShortCut );
    /// <summary>Setter for ReplaceOpenFileAtCursor; hooks the IDE's OpenModuleFile routine.</summary>
    /// <param name="Value">True to replace the IDE's Open File at Cursor with the search-path-aware version.</param>
    procedure SetReplaceOpenFileAtCursor( const Value: Boolean );
    /// <summary>Setter for ShowAllFrames; hooks TDelphiProjectModuleHandler.GetFormList.</summary>
    /// <param name="Value">True to include frames from sibling package projects in the form list.</param>
    procedure SetShowAllFrames( const Value: Boolean );
    /// <summary>Setter for DontBreakOnSpawnedProcesses; redirects TProcess.stopOnFirstAddr.</summary>
    /// <param name="Value">True to suppress the debugger's stop on the first instruction of spawned processes.</param>
    procedure SetDontBreakOnSpawnedProcesses( const Value: Boolean );
    /// <summary>Setter for ConfirmDlgOnDebugCtrlF1; hooks TCustomEditControl.HelpKeyword.</summary>
    /// <param name="Value">True to prompt before Ctrl+F1 context help while debugging.</param>
    procedure SetConfirmDlgOnDebugCtrlF1( const Value: Boolean );
    //procedure SetDisableEditorClearType(Value: Boolean);
    /// <summary>Setter for DisableAlphaSortClassCompletion; installs or removes the class-completion order patches.</summary>
    /// <param name="Value">True to disable alphabetical sorting of methods generated by class completion.</param>
    procedure SetDisableAlphaSortClassCompletion( const Value: Boolean );
    /// <summary>Setter for TopSearchBar; writes or deletes the IDE's Globals\TopSearchBar registry value.</summary>
    /// <param name="Value">True to have the IDE show the code editor's search bar at the top.</param>
    procedure SetTopSearchBar( const Value: Boolean );
  protected
    /// <summary>Timer that polls the structure view to append parsing dots to its caption.</summary>
    FTimerStructureView: TTimer;
    /// <summary>Counter (0..3) used to animate the trailing dots on the structure view caption.</summary>
    FLastParsingDots: Integer;
    /// <summary>Cached pointer to the IDE's background parser thread.</summary>
    FParseThread: TThread;
    /// <summary>Wrapper around the project manager's virtual tree control.</summary>
    FPrjMgrTree: TIDEVirtualTreeHandler;
    /// <summary>Original OnGetText handler captured before installing PMGetText.</summary>
    FOrgPMGetTextEvent: TVSTGetTextEvent;

    /// <summary>OnGetText override that appends "(ProjectName)" to file nodes when ShowFileProjectInPrjMgr is on.</summary>
    /// <param name="Sender">The virtual tree raising the event.</param>
    /// <param name="Node">The node whose text is being requested.</param>
    /// <param name="Column">Column index of the cell.</param>
    /// <param name="TextType">Whether normal or static text is being requested.</param>
    /// <param name="CellText">Receives the text to display.</param>
    procedure PMGetText( Sender: TObject; Node: PVirtualNode; Column: Integer;
      TextType: TVSTTextType; var CellText: WideString );

    /// <summary>Helper that mirrors a boolean flag into a registry value under the IDE's Globals key.</summary>
    /// <param name="Value">Reference to the field to update.</param>
    /// <param name="NewValue">New value to assign.</param>
    /// <param name="ValueName">Registry value name under the Globals key.</param>
    procedure SetRegValue( var Value: Boolean; NewValue: Boolean; const ValueName: string );
    /// <summary>Returns the option page tree node for "Extended IDE Settings".</summary>
    /// <returns>A TTreePage instance owned by the configuration framework.</returns>
    function GetOptionPages: TTreePage; override;
    /// <summary>Sets default values for all options before the persisted XML is loaded.</summary>
    procedure Init; override;
    /// <summary>Loads registry-only flags (such as DisablePackageCache) overriding the XML defaults.</summary>
    procedure LoadFromRegistry;
    /// <summary>Re-applies registry overrides after the XML configuration has been loaded.</summary>
    procedure Loaded; override;

    /// <summary>Timer tick that animates parsing dots in the Structure View caption.</summary>
    /// <param name="Sender">The owning TTimer.</param>
    procedure StructureViewTimer( Sender: TObject );
    /// <summary>Returns True while the IDE's background parser thread is processing.</summary>
    /// <returns>True if parsing is in progress; False otherwise (or if the thread cannot be located).</returns>
    function IsBackgroundParsing: Boolean;

    /// <summary>Locates the editor zoom-mode byte and writes the requested value into the running IDE.</summary>
    procedure UpdateEditorDblClickAction;
    /// <summary>
    /// Removes every code redirect and IDE event handler this configuration installed
    /// (Open File At Cursor, Show All Frames, Don't Break on Spawned Processes, Ctrl+F1
    /// confirmation, alpha-sort class completion, editor-tab double-click, project-manager
    /// file text), so that no IDE code is left jumping into the plug-in after it unloads.
    /// </summary>
    procedure RemoveIdeHooks;
  public
    /// <summary>Creates the configuration object, locates the IDE registry key and starts the structure-view timer.</summary>
    constructor Create;
    /// <summary>Restores hooks, frees the timer, optionally kills DExplorer and saves settings.</summary>
    destructor Destroy; override;
  published
    /// <summary>When True, disables the IDE's package and palette caches.</summary>
    property DisablePackageCache: Boolean read FDisablePackageCache write SetDisablePackageCache;
    /// <summary>When True, replaces the IDE's "Open File at Cursor" with a search-path-aware version.</summary>
    property ReplaceOpenFileAtCursor: Boolean read FReplaceOpenFileAtCursor write SetReplaceOpenFileAtCursor;
    /// <summary>When True, includes frames from sibling package projects in the form list.</summary>
    property ShowAllFrames: Boolean read FShowAllFrames write SetShowAllFrames;
{$IF CompilerVersion = 21.0} // Delphi 2010
    /// <summary>When True, only increments the build number for full builds (Delphi 2010 only).</summary>
    property IncBuildNumOnBuildOnly: Boolean read FIncBuildNumOnBuildOnly write SetIncBuildNumOnBuildOnly;
{$IFEND}
{$IF CompilerVersion >= 21.0} // Delphi 2010+
    /// <summary>When True, suppresses the source formatter's keyboard shortcut.</summary>
    property DisableSourceFormatterHotkey: Boolean read FDisableSourceFormatterHotkey write SetDisableSourceFormatterHotkey;
{$ELSE}
    /// <summary>When True, disables the (slow) Delphi 2009 code-folding region calculation.</summary>
    property DisableCodeFolding: Boolean read FDisableCodeFolding write SetDisableCodeFolding;
    /// <summary>When True, reroutes the package "Add" command through the regular project Add (Delphi 2009 and earlier).</summary>
    property ReplacePackageAddContain: Boolean read FReplacePackageAddContain write SetReplacePackageAddContain;
{$IFEND}
    /// <summary>When True, appends the owning project name in parentheses to file nodes in the project manager.</summary>
    property ShowFileProjectInPrjMgr: Boolean read FShowFileProjectInPrjMgr write SetShowFileProjectInPrjMgr;
    /// <summary>Behaviour for editor tab double-click: none, zoom or super-zoom.</summary>
    property EditorDblClickAction: TEditorDblClickAction read FEditorDblClickAction write SetEditorDblClickAction;
    //property DisableEditorClearType: Boolean read FDisableEditorClearType write SetDisableEditorClearType;
    /// <summary>Hot-key that focuses the search box in the Structure View.</summary>
    property StructureViewSearchHotKey: TShortCut read FStructureViewSearchHotKey write SetStructureViewSearchHotKey;
    /// <summary>When True, suppresses the debugger's "stop on first instruction" for spawned processes.</summary>
    property DontBreakOnSpawnedProcesses: Boolean read FDontBreakOnSpawnedProcesses write SetDontBreakOnSpawnedProcesses;
    /// <summary>When True, terminates DExplorer (MS Help 2 viewer) processes on IDE shutdown.</summary>
    property KillDExplore: Boolean read FKillDExplore write FKillDExplore;
    /// <summary>When True, prompts before invoking context help with Ctrl+F1 during debugging.</summary>
    property ConfirmDlgOnDebugCtrlF1: Boolean read FConfirmDlgOnDebugCtrlF1 write SetConfirmDlgOnDebugCtrlF1;
    /// <summary>When True, disables alphabetical sorting of newly generated class-completion methods.</summary>
    property DisableAlphaSortClassCompletion: Boolean read FDisableAlphaSortClassCompletion write SetDisableAlphaSortClassCompletion;
    /// <summary>
    /// When True, the IDE shows the code editor's search bar ( Ctrl+F ) at the top of the editor instead of the bottom.
    /// The IDE's own undocumented setting, read when the IDE starts, so a change takes effect after a restart.
    /// </summary>
    property TopSearchBar: Boolean read FTopSearchBar write SetTopSearchBar;
  end;

  /// <summary>
  /// VCL frame that hosts the option-page UI for TDSUFeaturesConfig in the IDE Options
  /// dialog tree.
  /// </summary>
  TFrameOptionPageDSUFeatures = class( TFrameBase, ITreePageComponent )
    /// <summary>Check box for the DisablePackageCache option.</summary>
    chkDisablePackageCache: TCheckBox;
    /// <summary>Combo box selecting the editor tab double-click action.</summary>
    cbxEditorTabDblClickAction: TComboBox;
    /// <summary>Label for the editor tab double-click combo box.</summary>
    lblEditorTabDblClickAction: TLabel;
    /// <summary>Check box for the DisableSourceFormatterHotkey option.</summary>
    chkDisableSourceFormatterHotkey: TCheckBox;
    /// <summary>Check box for the ShowFileProjectInPrjMgr option.</summary>
    chkShowFileProjectInPrjMgr: TCheckBox;
    /// <summary>Hot-key editor for the Structure View search shortcut.</summary>
    HotKeyStructureViewSearch: THotKey;
    /// <summary>Label for the Structure View search hot-key editor.</summary>
    LabelStructureViewSearchHotkey: TLabel;
    /// <summary>Check box for the IncBuildNumOnBuildOnly option (Delphi 2010 only).</summary>
    chkIncBuildNumOnBuildOnly: TCheckBox;
    /// <summary>Check box for the DisableCodeFolding option (Delphi 2009 and earlier).</summary>
    chkDisableCodeFolding: TCheckBox;
    /// <summary>Check box for the ReplaceOpenFileAtCursor option.</summary>
    chkReplaceOpenFileAtCursor: TCheckBox;
    /// <summary>Check box for the ShowAllFrames option.</summary>
    chkShowAllFrames: TCheckBox;
    /// <summary>Check box for the DontBreakOnSpawnedProcesses option.</summary>
    chkDontBreakOnSpawnedProcesses: TCheckBox;
    /// <summary>Check box for the KillDExplore option.</summary>
    chkKillDExplore: TCheckBox;
    /// <summary>Check box for the ConfirmDlgOnDebugCtrlF1 option.</summary>
    chkConfirmDlgOnDebugCtrlF1: TCheckBox;
    /// <summary>Check box for the DisableAlphaSortClassCompletion option.</summary>
    chkDisableAlphaSortClassCompletion: TCheckBox;
    /// <summary>Check box for the TopSearchBar option.</summary>
    chkTopSearchBar: TCheckBox;
  private
    /// <summary>Backing configuration object supplied through SetUserData.</summary>
    FDSUFeatures: TDSUFeaturesConfig;
  public
    /// <summary>Stores the supplied configuration object for later Load/Save calls.</summary>
    /// <param name="UserData">Configuration object expected to be a TDSUFeaturesConfig.</param>
    procedure SetUserData( UserData: TObject );
    /// <summary>Loads the configuration into the frame controls and removes controls not relevant to this IDE version.</summary>
    procedure LoadData;
    /// <summary>Reads the controls back into the configuration object and persists it.</summary>
    procedure SaveData;
    /// <summary>Called by the framework when the page is shown; no-op.</summary>
    procedure Selected;
    /// <summary>Called by the framework when the page is hidden; no-op.</summary>
    procedure Unselected;
  end;

/// <summary>
/// Installs or removes the DSU features hook layer and creates/destroys the singleton
/// configuration object.
/// </summary>
/// <param name="Unload">True to shut down, False to start up.</param>
procedure InitPlugin( Unload: Boolean );

var
  /// <summary>Singleton configuration instance accessed by other plugin units.</summary>
  DSUFeaturesConfig : TDSUFeaturesConfig;

implementation

uses
  Main, DSUFeatures, System.StrUtils, IDEHooks, Hooking, IDEUtils, StrucViewSearch, ToolsAPIHelpers,
  AppConsts, DisableAlphaSortClassCompletion, PathCompactorCore;

{$R *.dfm}

var
  GlobalBaseRegKey  : string;
{$IF CompilerVersion < 21.0} // Delphi 2009-
  DisabledGetRegionsHook: TRedirectCode;

  ProcessAddCommandHook: TRedirectCode;
  Package_AddProjectModuleHook: TRedirectCode;
  TPascalProjectUpdater_AddProjectModule: procedure( Instance: TObject );
  TPascalPackageCodeUpdater_AddProjectModule: procedure( Instance: TObject );
  TStdPackageProjectContainer_ProcessAddCommand: procedure( Instance: TObject; Command: Integer );
  TStdProjectContainer_AddToProject: procedure( Instance: TObject );
{$IFEND}

procedure InitPlugin( Unload: Boolean );
begin
  DSUFeatures.InitPlugin( Unload );
  if not Unload then
    DSUFeaturesConfig := TDSUFeaturesConfig.Create
  else
    FreeAndNil( DSUFeaturesConfig );
end;

{ TFrameOptionPageDSUFeatures }

procedure TFrameOptionPageDSUFeatures.SetUserData( UserData: TObject );
begin
  // Validate the cast rather than letting a wrong/nil UserData AV inside LoadData.
  if ( UserData is TDSUFeaturesConfig ) then
    FDSUFeatures    := TDSUFeaturesConfig( UserData )
  else
    FDSUFeatures    := nil;
end;

procedure TFrameOptionPageDSUFeatures.LoadData;
begin
  if ( not Assigned( FDSUFeatures ) ) then
    Exit;

  chkDisablePackageCache.Checked := FDSUFeatures.DisablePackageCache;
{$IF CompilerVersion = 21.0} // Delphi 2010
  chkIncBuildNumOnBuildOnly.Checked := FDSUFeatures.IncBuildNumOnBuildOnly;
{$ELSE}
  chkIncBuildNumOnBuildOnly.Free;
{$IFEND}

{$IF CompilerVersion >= 21.0} // Delphi 2010+
  chkDisableSourceFormatterHotkey.Checked := FDSUFeatures.DisableSourceFormatterHotkey;

  chkDisableCodeFolding.Free;
{$ELSE}
  chkDisableCodeFolding.Top := chkDisableSourceFormatterHotkey.Top;
  chkDisableCodeFolding.Checked := FDSUFeatures.DisableCodeFolding;

  chkDisableSourceFormatterHotkey.Free;
  chkIncBuildNumOnBuildOnly.Free;
{$IFEND}
  chkShowFileProjectInPrjMgr.Checked := FDSUFeatures.ShowFileProjectInPrjMgr;
  cbxEditorTabDblClickAction.ItemIndex := Ord( FDSUFeatures.EditorDblClickAction );
  HotKeyStructureViewSearch.HotKey := FDSUFeatures.StructureViewSearchHotKey;
  chkReplaceOpenFileAtCursor.Checked := FDSUFeatures.ReplaceOpenFileAtCursor;
  chkShowAllFrames.Checked := FDSUFeatures.ShowAllFrames;
  chkDontBreakOnSpawnedProcesses.Checked := FDSUFeatures.DontBreakOnSpawnedProcesses;
{$IF CompilerVersion <= 28.0} // XE7-, XE8 replaced DExplorer with *.chm files
  chkKillDExplore.Checked := FDSUFeatures.KillDExplore;
{$ELSE}
  { Nothing to kill since XE8: the box goes, and the controls below it move up into its row. }
  var iRowHeight    := chkConfirmDlgOnDebugCtrlF1.Top - chkKillDExplore.Top;
  for var iI := 0 to chkKillDExplore.Parent.ControlCount - 1 do
    if chkKillDExplore.Parent.Controls[ iI ].Top > chkKillDExplore.Top then
      chkKillDExplore.Parent.Controls[ iI ].Top := chkKillDExplore.Parent.Controls[ iI ].Top - iRowHeight;
  FreeAndNil( chkKillDExplore );
{$IFEND}
  chkConfirmDlgOnDebugCtrlF1.Checked := FDSUFeatures.ConfirmDlgOnDebugCtrlF1;
  chkDisableAlphaSortClassCompletion.Checked := FDSUFeatures.DisableAlphaSortClassCompletion;
  chkTopSearchBar.Checked := FDSUFeatures.TopSearchBar;
{$IFDEF CPUX64}
  // These features hook IDE internals through code redirects, x86 byte signatures or the
  // IDE virtual-tree imports, none of which work on the 64-bit IDE.  Their settings are
  // kept for the 32-bit IDE that shares the configuration, but they cannot be changed here.
  for var LControl in TArray<TControl>.Create( lblEditorTabDblClickAction, cbxEditorTabDblClickAction,
    chkShowFileProjectInPrjMgr, LabelStructureViewSearchHotkey, HotKeyStructureViewSearch,
    chkReplaceOpenFileAtCursor, chkShowAllFrames, chkDontBreakOnSpawnedProcesses, chkConfirmDlgOnDebugCtrlF1,
    chkDisableAlphaSortClassCompletion ) do
  begin
    LControl.Enabled := False;
    LControl.Hint   := 'Not available on the 64-bit IDE';
    LControl.ShowHint := True;
  end;
{$ENDIF}
end;

procedure TFrameOptionPageDSUFeatures.SaveData;
begin
  if ( not Assigned( FDSUFeatures ) ) then
    Exit;

  FDSUFeatures.DisablePackageCache := chkDisablePackageCache.Checked;
{$IF CompilerVersion = 21.0} // Delphi 2010
  FDSUFeatures.IncBuildNumOnBuildOnly := chkIncBuildNumOnBuildOnly.Checked;
{$IFEND}

{$IF CompilerVersion >= 21.0} // Delphi 2010+
  FDSUFeatures.DisableSourceFormatterHotkey := chkDisableSourceFormatterHotkey.Checked;
{$ELSE}
  FDSUFeatures.DisableCodeFolding := chkDisableCodeFolding.Checked;
{$IFEND}
  FDSUFeatures.ShowFileProjectInPrjMgr := chkShowFileProjectInPrjMgr.Checked;
  FDSUFeatures.EditorDblClickAction := TEditorDblClickAction( cbxEditorTabDblClickAction.ItemIndex );
  FDSUFeatures.StructureViewSearchHotKey := HotKeyStructureViewSearch.HotKey;
  FDSUFeatures.ReplaceOpenFileAtCursor := chkReplaceOpenFileAtCursor.Checked;
  FDSUFeatures.ShowAllFrames := chkShowAllFrames.Checked;
  FDSUFeatures.DontBreakOnSpawnedProcesses := chkDontBreakOnSpawnedProcesses.Checked;
{$IF CompilerVersion <= 28.0} // XE7-, XE8 replaced DExplorer with *.chm files
  FDSUFeatures.KillDExplore := chkKillDExplore.Checked;
{$IFEND}
  FDSUFeatures.ConfirmDlgOnDebugCtrlF1 := chkConfirmDlgOnDebugCtrlF1.Checked;
  FDSUFeatures.DisableAlphaSortClassCompletion := chkDisableAlphaSortClassCompletion.Checked;
  FDSUFeatures.TopSearchBar := chkTopSearchBar.Checked;
  FDSUFeatures.Save;
end;

procedure TFrameOptionPageDSUFeatures.Selected;
begin
end;

procedure TFrameOptionPageDSUFeatures.Unselected;
begin
end;

{ TDSUFeaturesConfig }

type
  TOpenControl = class( TControl );

procedure OrgLoadRuntimeDesktop( Instance: TObject );
  external coreide_bpl name '@Desktop@TDesktopStates@LoadRuntimeDesktop$qqrv'{$IFDEF WIN64} delayed{$ENDIF};

var
  HookDesktopLoadRuntimeDesktop: TRedirectCode;

procedure UndoEditorZoom;
var
  I, Index          : Integer;
  EditWindow        : TCustomForm;
  EditorDockPanel   : TPanel;
  FoundVisible      : Boolean;
begin
  EditWindow        := FindForm( 'EditWindow_0', 'TEditWindow' );
  if EditWindow <> nil then
  begin
    { When the IDE switches to the Debug Desktop and then back, the
      zoomed editor can't be restored anymore. The following code
      restores the zoomed editor before the IDE switches to the Debug
      Desktop. }
    FoundVisible    := False;
    for I := 0 to EditWindow.ControlCount - 1 do
    begin
      if EditWindow.Controls[ I ].ClassName = 'TEditorDockPanel' then
      begin
        EditorDockPanel := TPanel( EditWindow.Controls[ I ] );
        for Index := 0 to EditorDockPanel.DockClientCount - 1 do
        begin
          if EditorDockPanel.DockClients[ Index ].Visible then
          begin
            FoundVisible := True;
            Break;
          end;
        end;
      end;
      if FoundVisible then
        Break;
    end;

    if not FoundVisible then
    begin
      // Called from inside the IDE's desktop switch: a renamed or missing tab control
      // must not raise there.
      var LTabControl := EditWindow.FindComponent( 'TabControl' );
      if ( LTabControl is TControl ) then
        TOpenControl( LTabControl ).DblClick;
    end;
  end;
end;

procedure DesktopLoadRuntimeDesktop( Instance: TObject );
begin
  { Runs inside the IDE's desktop switch: failing to undo the zoom must not stop the switch itself, so the
    failure goes to the debug output. }
  try
    UndoEditorZoom;
  except
    on E: Exception do
      OutputDebugString( PChar( 'DDevExtensions: could not undo the editor zoom before the desktop switch: ' + E.ClassName +
        ': ' + E.Message ) );
  end;
  CodeRestore( HookDesktopLoadRuntimeDesktop );
  try
    OrgLoadRuntimeDesktop( Instance );
  finally
    CodeRedirect( @OrgLoadRuntimeDesktop, @DesktopLoadRuntimeDesktop, HookDesktopLoadRuntimeDesktop );
  end;
end;

{
coreide140.@Editorform@TEditWindow@TabControlDblClick$qqrp14System@TObject:
2084FB10 55               push ebp
2084FB11 8BEC             mov ebp,esp
2084FB13 83C4F0           add esp,-$10
2084FB16 53               push ebx
2084FB17 56               push esi
2084FB18 57               push edi
2084FB19 8945FC           mov [ebp-$04],eax
2084FB1C 8B45FC           mov eax,[ebp-$04]
2084FB1F 80B85105000000   cmp byte ptr [eax+$00000551],$00  <<< we are interested in this variable
}

type
  PTabControlDblClickRec = ^TTabControlDblClickRec;
  TTabControlDblClickRec = packed record
    PushEbp: Byte;
    MovEbpEsp: Word;
    AddEsp_10: array[ 0..2 ] of Byte;
    PushEbx: Byte;
    PushEsi: Byte;
    PushEdi: Byte;
    MovMemEax: array[ 0..2 ] of Byte;
    MovEaxMem: array[ 0..2 ] of Byte;
    CmpMem0: packed record
      CmpEax: Word;
      Offset: Integer;
      Zero: Byte;
    end;
  end;

procedure TDSUFeaturesConfig.UpdateEditorDblClickAction;
const
  ZoomModes         : array[ TEditorDblClickAction ] of Byte = ( 0, 2, 3 );
var
{$IFNDEF CPUX64}
  LibHandle         : THandle;
  DblClick          : PTabControlDblClickRec;
{$ENDIF}
  EditWindow        : TCustomForm;
begin
{$IFNDEF CPUX64}
  // The zoom-mode field offset is discovered by matching a 32-bit x86 prologue
  // signature in coreide. On Win64 those opcodes do not exist, so the scan is
  // skipped and the feature stays inert (FZoomModeOffset remains 0).
  if FZoomModeOffset = 0 then
  begin
    LibHandle       := GetModuleHandle( coreide_bpl );
    if LibHandle <> 0 then
    begin
      DblClick      := DbgStrictGetProcAddress( LibHandle, '@Editorform@TEditWindow@TabControlDblClick$qqrp14System@TObject' );
      if DblClick <> nil then
      begin
        if ( DblClick.PushEbp = $55 ) and
          ( DblClick.MovEbpEsp = $EC8B ) and
          ( DblClick.AddEsp_10[ 0 ] = $83 ) and ( DblClick.AddEsp_10[ 1 ] = $C4 ) and ( DblClick.AddEsp_10[ 2 ] = $F0 ) and
          ( DblClick.PushEbx = $53 ) and
          ( DblClick.PushEsi = $56 ) and
          ( DblClick.PushEdi = $57 ) and
          ( DblClick.MovMemEax[ 0 ] = $89 ) and ( DblClick.MovMemEax[ 1 ] = $45 ) and ( DblClick.MovMemEax[ 2 ] = $FC ) and
          ( DblClick.MovEaxMem[ 0 ] = $8B ) and ( DblClick.MovEaxMem[ 1 ] = $45 ) and ( DblClick.MovEaxMem[ 2 ] = $FC ) and
          ( DblClick.CmpMem0.CmpEax = $B880 ) and ( DblClick.CmpMem0.Zero = $00 ) then
        begin
          FZoomModeOffset := DblClick.CmpMem0.Offset;
        end;
      end;
    end;
  end;
{$ENDIF}

  { Only for the main editor window }
  if FZoomModeOffset <> 0 then
  begin
    EditWindow      := FindForm( 'EditWindow_0', 'TEditWindow' );
    if EditWindow <> nil then
      PByte( PByte( EditWindow ) + FZoomModeOffset )^ := ZoomModes[ FEditorDblClickAction ];
  end;
end;

{$IF CompilerVersion = 21.0} // Delphi 2010
{
org
8B45F3           mov eax,[ebp-$0d]
803800           cmp byte ptr [eax],$00
740F             jz +$0F
8A45FB           mov al,[ebp-$05]
*2C02             sub al,$02
*7308             jnb +$08
8B45FC           mov eax,[ebp-$04]
E8C2FBFFFF       call $05a1e078

803E00           cmp byte ptr [esi],$00
*740C             jz $2190f0de
*80EB02           sub bl,$02
7307             jnb $2190f0de
8BC7             mov eax,edi
E86AD4FFFF       call $2190c548
33C0             xor eax,eax

patched:

8B45F3           mov eax,[ebp-$0d]
803800           cmp byte ptr [eax],$00
740F             jz +$0F
8A45FB           mov al,[ebp-$05]
*2C01             sub al,$01
*7508             jnz +$08
8B45FC           mov eax,[ebp-$04]
E8C2FBFFFF       call $05a1e078
}

const
  PascalProjectUpdaterBytesIdx = 7;
  PascalProjectUpdaterBytes: array[ 0..12 ] of SmallInt = (
    $80, $3F, $00, // cmp byte ptr [edi],$00
    $74, $0C, // jz +$0c
    $80, $EB, -1, // sub bl,$02   => sub bl,1
    -1, $07, // jnb +$07     => jnz +$07
    $8B, $C6, // mov eax,esi
    $E8 // call
    );

  PascalPackageCodeUpdaterBytesIdx = 7;
  PascalPackageCodeUpdaterBytes: array[ 0..18 ] of SmallInt = (
    $80, $3E, $00, // cmp byte ptr [esi],$00
    $74, $0C, // jz $+0c
    $80, $EB, -1, // sub bl,$02   => sub bl,$01
    -1, $07, // jnb +$07     => jnz $+07
    $8B, $C7, // mov eax,edi
    $E8, -1, -1, -1, -1, // call
    $33, $C0 // xor eax,eax
    );

  CppProjectUpdaterBytesIdx = 12;
  CppProjectUpdaterBytes: array[ 0..18 ] of SmallInt = (
    $8B, $45, $F3, // mov eax,[ebp-$0d]
    $80, $38, $00, // cmp byte ptr [eax],$00
    $74, $0F, // jz +$0f
    $8A, $45, $FB, // mov al,[ebp-$05]
    $2C, -1, // sub al,$02    => sub al,$01
    -1, $08, // jnb +$08      => jnz +$08
    $8B, $45, $FC, // mov eax,[ebp-$04]
    $E8 // call
    );

  CppPackageProjectUpdaterBytesIdx = 12;
  CppPackageProjectUpdaterBytes: array[ 0..18 ] of SmallInt = (
    $8B, $45, $F3, // mov eax,[ebp-$0d]
    $80, $38, $00, // cmp byte ptr [eax],$00
    $74, $0F, // jz +$0f
    $8A, $45, $FB, // mov al,[ebp-$05]
    $2C, -1, // sub al,$02    => sub al,$01
    -1, $08, // jnb +$08      => jnz +$08
    $8B, $45, $FC, // mov eax,[ebp-$04]
    $E8 // call
    );

procedure TDSUFeaturesConfig.SetIncBuildNumOnBuildOnly( const Value: Boolean );

  procedure Patch( ModuleName: PChar; ProcName: PAnsiChar; EnablePatch: Boolean;
    const Bytes: array of SmallInt; PatchIndex: Integer );
  type
    PPatchArray = ^TPatchArray;
    TPatchArray = array[ 0..1 ] of Byte;
  const
    EnableValue     : TPatchArray = ( $01, $75 );
    DisableValue    : TPatchArray = ( $02, $73 );
  var
    Value           : PPatchArray;
    Proc            : Pointer;
    P               : PByte;
    n               : SIZE_T;
  begin
    if EnablePatch then
      Value         := @EnableValue
    else
      Value         := @Disablevalue;

    Proc            := DbgStrictGetProcAddress( GetModuleHandle( ModuleName ), ProcName );
    if Proc <> nil then
    begin
      // Pass the pointer itself: a Cardinal cast truncates the address on Win64.
      P             := FindMethodPtr( Proc, Bytes, 256 );
      if P <> nil then
        WriteProcessMemory( GetCurrentProcess, @P[ PatchIndex ], Value, SizeOf( TPatchArray ), n );

      {if P = nil then
      asm
        call Proc
      end;}
    end;
  end;

begin
  if Value <> IncBuildNumOnBuildOnly then
  begin
    FIncBuildNumOnBuildOnly := Value;

    Patch( delphicoreide_bpl, '@Pasmgr@TPascalPackageCodeUpdater@AfterCompile$qqr21Compintf@TCompileModeroo',
      FIncBuildNumOnBuildOnly, PascalPackageCodeUpdaterBytes, PascalPackageCodeUpdaterBytesIdx );
    Patch( delphicoreide_bpl, '@Pasmgr@TPascalProjectUpdater@AfterCompile$qqr21Compintf@TCompileModeroo',
      FIncBuildNumOnBuildOnly, PascalProjectUpdaterBytes, PascalProjectUpdaterBytesIdx );

    if GetModuleHandle( bcbide_bpl ) <> 0 then
    begin
      Patch( bcbide_bpl, '@Cppmgr@TCppProjectUpdater@AfterCompile$qqr21Compintf@TCompileModeroo',
        FIncBuildNumOnBuildOnly, CppProjectUpdaterBytes, CppProjectUpdaterBytesIdx );
      Patch( bcbide_bpl, '@Cppmgr@TCppPackageProjectUpdater@AfterCompile$qqr21Compintf@TCompileModeroo',
        FIncBuildNumOnBuildOnly, CppPackageProjectUpdaterBytes, CppPackageProjectUpdaterBytesIdx );
    end;
  end;
end;
{$IFEND}

constructor TDSUFeaturesConfig.Create;
begin
  if BorlandIDEServices <> nil then
  begin
    GlobalBaseRegKey := ( BorlandIDEServices as IOTAServices ).GetBaseRegistryKey + '\Globals';
    if GlobalBaseRegKey[ 1 ] = '\' then
      GlobalBaseRegKey := Copy( GlobalBaseRegKey, 2, MaxInt );
  end;
  FTimerStructureView := TTimer.Create( nil );
  FTimerStructureView.Interval := 800;
  FTimerStructureView.OnTimer := StructureViewTimer;
  // The background-parsing probe cannot read the parser thread on the 64-bit IDE
  // (IsBackgroundParsing is always False there), so the timer would do nothing useful.
  FTimerStructureView.Enabled := {$IFDEF CPUX64}False{$ELSE}True{$ENDIF};

  inherited Create( AppDataDirectory + '\DSUFeatures.xml', 'DSUFeatures' );
end;

procedure TDSUFeaturesConfig.RemoveIdeHooks;
begin
  // The property setters restore the redirects they installed.  The fields change, but
  // nothing is saved after this point, so the persisted settings are unaffected.
  ReplaceOpenFileAtCursor := False;
  ShowAllFrames     := False;
  DontBreakOnSpawnedProcesses := False;
  ConfirmDlgOnDebugCtrlF1 := False;
  DisableAlphaSortClassCompletion := False;

  // Restore the desktop-load redirect directly: the ecaNone setter path would also
  // un-zoom the editor and rewrite the IDE's zoom mode, which is not wanted on unload.
  if ( FEditorDblClickAction <> ecaNone ) then
    CodeRestore( HookDesktopLoadRuntimeDesktop );

{$IFNDEF CPUX64}
  // Hand the project-manager tree its own OnGetText back, but only while that same tree
  // still exists: at IDE shutdown it may already have been destroyed.
  if ( Assigned( FPrjMgrTree ) ) then
  begin
    var LForm       := FindForm( 'ProjectManagerForm', '' );
    if ( Assigned( LForm ) ) and ( LForm.FindComponent( 'ProjectTree2' ) = FPrjMgrTree.Tree ) then
      FPrjMgrTree.OnGetText := FOrgPMGetTextEvent;
    FreeAndNil( FPrjMgrTree );
  end;
{$ENDIF}
end;

destructor TDSUFeaturesConfig.Destroy;
begin
  RemoveIdeHooks;
{$IF CompilerVersion < 21.0} // Delphi 2009
  UnhookFunction( DisabledGetRegionsHook );
  CodeRestore( ProcessAddCommandHook );
  CodeRestore( Package_AddProjectModuleHook );
{$IFEND}
  FTimerStructureView.Free;
{$IF CompilerVersion <= 28.0} // XE7-, XE8 replaced DExplorer with *.chm files
  if KillDExplore then
    KillAllDExplore;
{$IFEND}
  inherited Destroy;
end;

procedure TDSUFeaturesConfig.Init;
begin
  inherited Init;
  ShowFileProjectInPrjMgr := True;
  EditorDblClickAction := ecaZoom;

{$IF CompilerVersion = 21.0} // Delphi 2010
  IncBuildNumOnBuildOnly := True;
{$IFEND}

{$IF CompilerVersion >= 21.0} // Delphi 2010+
{$ELSE}
  FDisableCodeFolding := False;
  ReplacePackageAddContain := True;
{$IFEND}

  FKillDExplore     := True;
  ConfirmDlgOnDebugCtrlF1 := True;

  LoadFromRegistry;
end;

procedure TDSUFeaturesConfig.Loaded;
begin
  inherited Loaded;
  LoadFromRegistry; // overwrite the XML settings
end;

function TDSUFeaturesConfig.GetOptionPages: TTreePage;
begin
  Result            := TTreePage.Create( 'Extended IDE Settings', TFrameOptionPageDSUFeatures, Self );
end;

procedure TDSUFeaturesConfig.LoadFromRegistry;
begin
  if GlobalBaseRegKey <> '' then
  begin
    FDisablePackageCache := RegReadBoolDef( HKEY_CURRENT_USER, GlobalBaseRegKey, 'DDevExDisablePackageCache', False );
    // The IDE's own value, also set outside DDevExtensions: the registry, not the XML, is the truth
    FTopSearchBar   := RegReadBoolDef( HKEY_CURRENT_USER, GlobalBaseRegKey, 'TopSearchBar', False );
    //FDisableEditorClearType := RegReadBoolDef(HKEY_CURRENT_USER, GlobalBaseRegKey, 'DDevExDisableEditorClearType', False);
  end;
end;

procedure TDSUFeaturesConfig.SetRegValue( var Value: Boolean; NewValue: Boolean; const ValueName: string );
begin
  if NewValue <> Value then
  begin
    Value           := NewValue;
    if not Loading and ( GlobalBaseRegKey <> '' ) then
    begin
      if Value then
        RegWriteString( HKEY_CURRENT_USER, GlobalBaseRegKey, ValueName, '1' )
      else
        RegDeleteEntry( HKEY_CURRENT_USER, GlobalBaseRegKey, ValueName );
    end;
  end;
end;

procedure TDSUFeaturesConfig.SetDisablePackageCache( Value: Boolean );
begin
  SetRegValue( FDisablePackageCache, Value, 'DDevExDisablePackageCache' );
end;

procedure TDSUFeaturesConfig.SetTopSearchBar( const Value: Boolean );
begin
  SetRegValue( FTopSearchBar, Value, 'TopSearchBar' );
end;

var
  TProcess_stopOnFirstAddrHook: TRedirectCode;

const
{$IF CompilerVersion >= 28.0} // XE7+
  _IDbkThread_      = '41System@%DelphiInterface$14Dbk@IDbkThread%'; // XE7+
{$ELSE}
  _IDbkThread_      = '42System@%DelphiInterface$t14Dbk@IDbkThread%'; // 2007-XE6
{$IFEND}

function TProcess_stopOnFirstAddr( Process: TObject; Addr: Pointer; const Intf: IInterface; var ShouldStop: LongWord ): HRESULT; stdcall;
  external dbkdebugide_bpl name '@Debug@TProcess@stopOnFirstAddr$qqs' + _xp_ + '17Dbk@DbkProcAddr_tx' + _IDbkThread_ + 'rui'{$IFDEF WIN64} delayed{$ENDIF};

function DbgStopOnFirstAddr( Process: TObject; Addr: Pointer; const Intf: IInterface; var ShouldStop: LongWord ): HRESULT; stdcall;
begin
  if ( BorlandIDEServices as IOTADebuggerServices ).ProcessCount <= 1 then
    ShouldStop      := 1
  else
    ShouldStop      := 0;
  Result            := S_OK;
end;

procedure TDSUFeaturesConfig.SetDontBreakOnSpawnedProcesses( const Value: Boolean );
begin
  if Value <> FDontBreakOnSpawnedProcesses then
  begin
    if FDontBreakOnSpawnedProcesses then
      CodeRestore( TProcess_stopOnFirstAddrHook );
    FDontBreakOnSpawnedProcesses := Value;
    if FDontBreakOnSpawnedProcesses then
      CodeRedirect( @TProcess_stopOnFirstAddr, @DbgStopOnFirstAddr, TProcess_stopOnFirstAddrHook );
  end;
end;

{$IF CompilerVersion >= 21.0} // Delphi 2010+

procedure TDSUFeaturesConfig.SetDisableSourceFormatterHotkey( Value: Boolean );
var
  TogetherCommands  : TComponent;
  actnFormatSource  : TAction;
  MenuItem          : TMenuItem;
begin
  if Value <> FDisableSourceFormatterHotkey then
  begin
    FDisableSourceFormatterHotkey := Value;

    TogetherCommands := Application.FindComponent( 'TogetherCommands' );
    if TogetherCommands <> nil then
    begin
      actnFormatSource := TAction( TogetherCommands.FindComponent( 'actnFormatSource' ) );
      if actnFormatSource <> nil then
      begin
        if FFormatSourceOrgShortCut = 0 then
          FFormatSourceOrgShortCut := actnFormatSource.ShortCut;

        if FDisableSourceFormatterHotkey then
          actnFormatSource.ShortCut := 0
        else
          actnFormatSource.ShortCut := FFormatSourceOrgShortCut;

        // Application.MainForm can be nil if this applies before the IDE main
        // form is fully created; guard the dereference.
        if Application.MainForm <> nil then
        begin
          MenuItem  := TMenuItem( Application.MainForm.FindComponent( 'mnuFormatSource' ) );
          if ( MenuItem <> nil ) and ( MenuItem.Action <> nil ) then
            TAction( MenuItem.Action ).ShortCut := actnFormatSource.ShortCut;
        end;
      end;
    end;
  end;
end;
{$IFEND}

{$IF CompilerVersion < 21.0} // Delphi 2009

function DisabledGetRegions( Instance: TObject ): TOTARegions;
begin
  Result            := nil;
end;

procedure TDSUFeaturesConfig.SetDisableCodeFolding( const Value: Boolean );
{ In Delphi 2009 Code Folding is done in the main thread and it is very
  slow (much improved in Delphi 2010). }
const
  SGetRegions       = '@Pasmgr@TUnitManager@GetRegions$qqrv';
begin
  if Value <> FDisableCodeFolding then
  begin
    FDisableCodeFolding := Value;
    if FDisableCodeFolding then
      HookFunction( delphicoreide_bpl, SGetRegions, @DisabledGetRegions, DisabledGetRegionsHook )
    else
      UnhookFunction( DisabledGetRegionsHook );
  end;
end;

procedure HookedProcessAddCommand( Instance: TObject; Command: Integer );
begin
  CodeRestore( ProcessAddCommandHook );
  try
    if Command = 4 then
      TStdProjectContainer_AddToProject( Instance )
    else
      TStdPackageProjectContainer_ProcessAddCommand( Instance, Command );
  finally
    CodeRedirect( @TStdPackageProjectContainer_ProcessAddCommand, @HookedProcessAddCommand, ProcessAddCommandHook );
  end;
end;

procedure HookedPackage_AddProjectModule( Instance: TObject );
begin
  TPascalProjectUpdater_AddProjectModule( Instance );
end;

procedure TDSUFeaturesConfig.SetReplacePackageAddContain( const Value: Boolean );
const
  sAddProjectModule = '@Pasmgr@TPascalProjectUpdater@AddProjectModule$qqrv';
  sPackage_AddProjectModule = '@Pasmgr@TPascalPackageCodeUpdater@AddProjectModule$qqrv';

  sProcessAddCommand = '@Pkgcontainers@TStdPackageProjectContainer@ProcessAddCommand$qqrx27Containerintf@TLocalCommand';
  sAddToProject     = '@Containers@TStdProjectContainer@AddToProject$qqrv';
var
  Lib               : THandle;
begin
  if Value <> FReplacePackageAddContain then
  begin
    FReplacePackageAddContain := Value;

    if not Assigned( TStdPackageProjectContainer_ProcessAddCommand ) then
    begin
      Lib           := GetModuleHandle( delphicoreide_bpl );
      if Lib <> 0 then
      begin
        TStdPackageProjectContainer_ProcessAddCommand := DbgStrictGetProcAddress( Lib, PAnsiChar( sProcessAddCommand ) );
        TPascalProjectUpdater_AddProjectModule := DbgStrictGetProcAddress( Lib, PAnsiChar( sAddProjectModule ) );
        TPascalPackageCodeUpdater_AddProjectModule := DbgStrictGetProcAddress( Lib, PAnsiChar( sPackage_AddProjectModule ) );
      end;
    end;
    if not Assigned( TStdProjectContainer_AddToProject ) then
    begin
      Lib           := GetModuleHandle( coreide_bpl );
      if Lib <> 0 then
        TStdProjectContainer_AddToProject := DbgStrictGetProcAddress( Lib, PAnsiChar( sAddToProject ) );
    end;

    if Assigned( TStdPackageProjectContainer_ProcessAddCommand ) and Assigned( TStdProjectContainer_AddToProject ) and
      Assigned( TPascalPackageCodeUpdater_AddProjectModule ) and Assigned( TPascalProjectUpdater_AddProjectModule ) then
    begin
      if FReplacePackageAddContain then
      begin
        CodeRedirect( @TStdPackageProjectContainer_ProcessAddCommand, @HookedProcessAddCommand, ProcessAddCommandHook );
        CodeRedirect( @TPascalPackageCodeUpdater_AddProjectModule, @HookedPackage_AddProjectModule, Package_AddProjectModuleHook );
      end
      else
      begin
        CodeRestore( ProcessAddCommandHook );
        CodeRestore( Package_AddProjectModuleHook );
      end;
    end;
  end;
end;
{$IFEND}

type
  IBorlandIDE = interface
    [ '{94E8CFB7-D95E-11D1-AB02-00C04FB16FB3}' ]
    function CreateProjectGroup( const AProjectGroup, AFileSystem: string; Existing: Boolean ): Boolean;
    function OpenFile( const AFileName: string; MustExist, Show: Boolean ): TObject;
    function Compile( CompileMode: {TCompileMode}Integer; Wait: Boolean ): Boolean;
    procedure FileOpenDialog( const AFileName: string );
    function CloseProjectGroup: Boolean;
    function TerminateDebugging: Boolean;
    {...}
  end;

var
  OrgCallOpenModuleFile: procedure( const ModuleName, EditorFileName: string );

procedure OpenModuleFile( const ModuleName, EditorFileName: string );
  external delphicoreide_bpl name '@Commonpasreg@OpenModuleFile$qqrx20System@UnicodeStringt1'{$IFDEF WIN64} delayed{$ENDIF};

{$IF CompilerVersion >= 22.0} // Delphi XE+
function ExpandRootMacro( const InString: string; const AdditionalVars: TObject = nil ): string;
  external coreide_bpl name '@Uiutils@ExpandRootMacro$qqrx20System@UnicodeString' + _xp_ + '22Codemgr@TNameValueHash'{$IFDEF WIN64} delayed{$ENDIF};
{$ELSE}
function ExpandRootMacro( const Name: string ): string;
  external coreide_bpl name '@Uiutils@ExpandRootMacro$qqrx20System@UnicodeString'{$IFDEF WIN64} delayed{$ENDIF};
{$IFEND}

procedure VarBorlandIDE;
  external coreide_bpl name '@Ideintf@BorlandIDE'{$IFDEF WIN64} delayed{$ENDIF};

procedure HookedOpenModuleFile( const ModuleName, EditorFileName: string );
const
  InvalidNames      : array[ 0..9 ] of string = (
    'LPT1', 'LPT2', 'LPT3', 'COM1', 'COM2', 'COM3', 'COM4', 'CON', 'AUX', 'PRN'
    );

  cWin32Platform    = 'Win32';
  cWinNX32Platform  = 'WinNX32';
  cOSX32Platform    = 'OSX32';
  cWin64Platform    = 'Win64';
  cLinux32Platform  = 'Linux32';
  cAndroidPlatform  = 'Android';
  ciOSSimulatorPlatform = 'iOSSimulator';
  ciOSDevicePlatform = 'iOSDevice';

  function FindEditorFileProject( const FileName: string ): IOTAProject;
  var
    ProjectIndex, I : Integer;
    Group           : IOTAProjectGroup;
  begin
    Result          := GetActiveProject( );
    if Result <> nil then
      if Result.FindModuleInfo( FileName ) <> nil then
        Exit;

    Group           := GetActiveProjectGroup( );
    if Group <> nil then
    begin
      for ProjectIndex := 0 to Group.ProjectCount - 1 do
      begin
        Result      := Group.Projects[ ProjectIndex ];
        if AnsiSameText( FileName, Result.FileName ) or ( Result.FindModuleInfo( FileName ) <> nil ) then
          Exit;
        for I := 0 to Result.ModuleFileCount - 1 do
          if AnsiSameText( FileName, Result.ModuleFileEditors[ I ].FileName ) then
            Exit;
      end;
    end;
    Result          := GetActiveProject( );
  end;

  function FindProjectModuleInfo( const Project: IOTAProject; const ModuleFileName: string ): IOTAModuleInfo;
  var
    I               : Integer;
    FileName        : string;
  begin
    for I := 0 to Project.GetModuleCount - 1 do
    begin
      Result        := Project.GetModule( I );
      FileName      := ExtractFileName( Result.FileName );
      if FileName <> '' then
      begin
        if AnsiSameText( FileName, ModuleFileName ) or
          AnsiSameText( FileName, ModuleFileName + ExtractFileExt( FileName ) ) or
          ( AnsiSameText( ChangeFileExt( FileName, '.dfm' ), ModuleFileName )
          and FileExists( ChangeFileExt( Result.FileName, '.dfm' ) ) ) then
        begin
          Exit;
        end;
      end;
    end;
    for I := 0 to Project.ModuleFileCount - 1 do
    begin
      FileName      := Project.ModuleFileEditors[ I ].FileName;
      if AnsiSameText( FileName, ModuleFileName ) or
        AnsiSameText( FileName, ModuleFileName + ExtractFileExt( FileName ) ) then
        Exit;
    end;
    Result          := nil;
  end;

  procedure AppendPath( var Path: string; const AppendPath: string );
  begin
    if Path = '' then
      Path          := Trim( AppendPath )
    else
      Path          := Path + ';' + Trim( AppendPath );
  end;

  procedure AppendProjectSearchDirs( var SearchPaths: string; const Project: IOTAProject );
  var
    OptionConfig    : IOTAProjectOptionsConfigurations;
    BuildConfig     : IOTABuildConfiguration;
    Dirs            : TStrings;
    I               : Integer;
  begin
    AppendPath( SearchPaths, ExtractFileDir( Project.FileName ) );

    Dirs            := TStringList.Create;
    try
      if Supports( Project.ProjectOptions, IOTAProjectOptionsConfigurations, OptionConfig ) then
      begin
        BuildConfig := OptionConfig.ActiveConfiguration;
        if ( BuildConfig = nil ) and ( OptionConfig.ConfigurationCount > 0 ) then
          BuildConfig := OptionConfig.Configurations[ 0 ];

        if BuildConfig <> nil then
          BuildConfig.GetValues( DCCStrs.sUnitSearchPath, Dirs );
      end
      else
        SplitPaths( Dirs, VarToStrDef( Project.ProjectOptions.Values[ 'UnitDir' ], '' ) );

      { A relative entry is resolved against the project's folder by name: setting the process's current
        directory for it would change it under every other thread of the IDE. }
      for I := 0 to Dirs.Count - 1 do
        AppendPath( SearchPaths, AbsoluteDirList( ExpandRootMacro( Dirs[ I ] ), ExtractFileDir( Project.FileName ) ) );
    finally
      Dirs.Free;
    end;
  end;

  function FindInSearchPath( const FileName, SearchPath, BaseDir: string; Namespaces: TStrings ): string;
  var
    I, Count        : Integer;
    Name, Dir, BaseName: string;
  begin
    if Namespaces <> nil then
    begin
      Count         := Namespaces.Count;
      Dir           := ExtractFilePath( FileName );
      BaseName      := '.' + ExtractFileName( FileName );
    end
    else
      Count         := 1;

    for I := 0 to Count - 1 do
    begin
      if ( I = 0 ) and ( Namespaces = nil ) then
        Name        := FileName
      else
        Name        := Dir + Namespaces[ I ] + BaseName;

      Result        := FindFileInDirs( Name, SearchPath, BaseDir );
      if Result <> '' then
        Break;
      Result        := FindFileInDirs( Name + '.pas', SearchPath, BaseDir );
      if Result <> '' then
        Break;
      Result        := FindFileInDirs( Name + '.inc', SearchPath, BaseDir );
      if Result <> '' then
        Break;
      Result        := FindFileInDirs( Name + '.cpp', SearchPath, BaseDir );
      if Result <> '' then
        Break;
      Result        := FindFileInDirs( Name + '.h', SearchPath, BaseDir );
      if Result <> '' then
        Break;
      Result        := FindFileInDirs( Name + '.hpp', SearchPath, BaseDir );
      if Result <> '' then
        Break;
    end;
  end;

var
  I, ProjectIndex   : Integer;
  ModuleFileName    : string;
  EditorFileProject : IOTAProject;
  Group             : IOTAProjectGroup;
  ModuleInfo        : IOTAModuleInfo;
  Module            : IOTAModule;
  EnvOptions        : IOTAEnvironmentOptions;
  SearchPath, IDESearchPath: string;
  BaseDir, FoundFileName: string;
{$IF CompilerVersion >= 23.0} // Delphi XE2+
  Namespaces        : TStrings;
  PlatformName      : string;
  FrameworkType     : string;
  Configurations    : IOTAProjectOptionsConfigurations;
{$ELSE}
  BorlandIDE        : IBorlandIDE;
{$IFEND}
  OptionNames       : TOTAOptionNameArray;
  OptionNameList    : TStringList;
begin
  for I := 0 to High( InvalidNames ) do
    if SameText( ChangeFileExt( ModuleName, '' ), InvalidNames[ I ] ) then
      raise Exception.Create( 'Cannot open device name' );

  EditorFileProject := FindEditorFileProject( EditorFileName );

  ModuleFileName    := ExtractFileName( ModuleName );
  if ModuleFileName = ModuleName then // No path in the ModuleName => check the projects
  begin
    // Find the module in the active project
    ModuleInfo      := nil;
    if EditorFileProject <> nil then
      ModuleInfo    := FindProjectModuleInfo( EditorFileProject, ModuleFileName );
    if ModuleInfo = nil then
    begin
      Group         := GetActiveProjectGroup( );
      if Group <> nil then
      begin
        // Find the module in the project group
        for ProjectIndex := 0 to Group.ProjectCount - 1 do
        begin
          if Group.Projects[ ProjectIndex ] <> EditorFileProject then
          begin
            ModuleInfo := FindProjectModuleInfo( Group.Projects[ ProjectIndex ], ModuleFileName );
            if ModuleInfo <> nil then
              Break;
          end;
        end;
      end;
    end;

    if ModuleInfo <> nil then
    begin
      Module        := ModuleInfo.OpenModule;
      if Module <> nil then
      begin
        Module.ShowFilename( ModuleInfo.FileName );
        Exit;
      end;
    end;
  end;

  SearchPath        := '';
  if EditorFileName <> '' then
    AppendPath( SearchPath, ExtractFileDir( EditorFileName ) );
  AppendPath( SearchPath, GetCurrentDir );

  // Try to find the file in the project's search path
  if EditorFileProject <> nil then
    AppendProjectSearchDirs( SearchPath, EditorFileProject );
  if Group <> nil then
    for ProjectIndex := 0 to Group.ProjectCount - 1 do
      if Group.Projects[ ProjectIndex ] <> EditorFileProject then
        AppendProjectSearchDirs( SearchPath, Group.Projects[ ProjectIndex ] );

  // Try to find the file in the global search paths
  EnvOptions        := ( BorlandIDEServices as IOTAServices ).GetEnvironmentOptions;
  IDESearchPath     := '';

  // Don't access EnvOptions that don't exist (in the loaded personalities). The IDE will crash.
  OptionNames       := EnvOptions.GetOptionNames;
  OptionNameList    := TStringList.Create;
  try
    OptionNameList.Duplicates := dupIgnore; // OptionNames are duplicated for each Platform but there is no way to access them through EnvOptions
    OptionNameList.Sorted := True;

    for I := 0 to High( OptionNames ) do
      OptionNameList.Add( OptionNames[ I ].Name );
    OptionNames     := nil; // release memory

    if OptionNameList.IndexOf( 'LibraryPath' ) <> -1 then
      AppendPath( IDESearchPath, GetProjectEnvOptionPaths( EditorFileProject, 'LibraryPath' ) );
    if OptionNameList.IndexOf( 'BrowsingPath' ) <> -1 then
      AppendPath( IDESearchPath, GetProjectEnvOptionPaths( EditorFileProject, 'BrowsingPath' ) );
    if OptionNameList.IndexOf( 'CppLibraryPath' ) <> -1 then
      AppendPath( IDESearchPath, GetProjectEnvOptionPaths( EditorFileProject, 'CppLibraryPath' ) );
    if OptionNameList.IndexOf( 'CppIncludePath' ) <> -1 then
      AppendPath( IDESearchPath, GetProjectEnvOptionPaths( EditorFileProject, 'CppIncludePath' ) );
    if OptionNameList.IndexOf( 'CppSearchPath' ) <> -1 then
      AppendPath( IDESearchPath, GetProjectEnvOptionPaths( EditorFileProject, 'CppSearchPath' ) );
    if OptionNameList.IndexOf( 'CppBrowsingPath' ) <> -1 then
      AppendPath( IDESearchPath, GetProjectEnvOptionPaths( EditorFileProject, 'CppBrowsingPath' ) );
  finally
    OptionNameList.Free;
  end;
  EnvOptions        := nil;
  IDESearchPath     := ExpandRootMacro( IDESearchPath );

  FoundFileName     := '';
  AppendPath( SearchPath, IDESearchPath );
  SearchPath        := SplitAndConcatList( SearchPath, ';' ); // eliminates duplicates

  { The folder a relative name or search-path entry is taken from: the project's, as the IDE's own lookup does, or
    else the current one.  Read, never set: the current directory is shared by every thread of the IDE.  The
    search then gives a full file name, which IOTAActionServices.OpenFile needs. }
  BaseDir           := '';
  if EditorFileProject <> nil then
    BaseDir         := ExtractFileDir( EditorFileProject.FileName );
  if BaseDir = '' then
    BaseDir         := GetCurrentDir;
  SearchPath        := AbsoluteDirList( BaseDir + ';' + SearchPath, BaseDir );

  FoundFileName   := FindInSearchPath( ModuleName, SearchPath, BaseDir, nil );
  if ( FoundFileName = '' ) and ( ModuleName <> ModuleFileName ) then
    FoundFileName := FindInSearchPath( ModuleFileName, SearchPath, BaseDir, nil );

{$IF CompilerVersion >= 23.0} // Delphi XE2
  if FoundFileName = '' then
  begin
    Namespaces    := TStringList.Create;
    try
      if EditorFileProject <> nil then
      begin
        if Supports( EditorFileProject.ProjectOptions, IOTAProjectOptionsConfigurations, Configurations ) and
          ( Configurations.ActiveConfiguration <> nil ) then
          ExtractStrings( [ ';' ], [ ], PChar( Configurations.ActiveConfiguration.Value[ DCCStrs.sNamespace ] ), Namespaces );

        PlatformName := EditorFileProject.CurrentPlatform;
        FrameworkType := EditorFileProject.FrameworkType;
      end
      else
      begin
        PlatformName := cWin32Platform;
        FrameworkType := sFrameworkTypeVCL;
      end;

      // RTL
      ExtractStrings( [ ';' ], [ ], 'System;Xml;Data;Datasnap;Web;Soap', Namespaces );
      // Windows
      if ( PlatformName = cWin32Platform ) or ( PlatformName = cWin64Platform ) then
        ExtractStrings( [ ';' ], [ ], 'Winapi;System.Win;Data.Win;Datasnap.Win;Web.Win;Soap.Win;Xml.Win', Namespaces );
      // Win32
      if PlatformName = cWin32Platform then
        ExtractStrings( [ ';' ], [ ], 'Bde', Namespaces );
      // MacOS
      if ( PlatformName = cOSX32Platform ) or {(PlatformName = cOSX64Platform) or}
        ( PlatformName = ciOSSimulatorPlatform ) or ( PlatformName = ciOSDevicePlatform ) then
        ExtractStrings( [ ';' ], [ ], 'System.Mac;Macapi;Posix', Namespaces );

      // Framework
      if FrameworkType = sFrameworkTypeVCL then
        ExtractStrings( [ ';' ], [ ], 'Vcl;Vcl.Imaging;Vcl.Touch;Vcl.Samples;Vcl.Shell', Namespaces )
      else if FrameworkType = sFrameworkTypeFMX then
        ExtractStrings( [ ';' ], [ ], 'FMX', Namespaces )
      else if FrameworkType = sFrameworkTypeFMI then
        ExtractStrings( [ ';' ], [ ], 'FMI', Namespaces ); // FreePascal version used in XE2, XE3 dropped it

      // remove duplicates
      for I := Namespaces.Count - 1 downto 0 do
        if Namespaces.IndexOf( Namespaces[ I ] ) <> I then
          Namespaces.Delete( I );

      if Namespaces.Count > 0 then
      begin
        FoundFileName := FindInSearchPath( ModuleName, SearchPath, BaseDir, Namespaces );
        if ( FoundFileName = '' ) and ( ModuleName <> ModuleFileName ) then
          FoundFileName := FindInSearchPath( ModuleFileName, SearchPath, BaseDir, Namespaces );
      end;
    finally
      Namespaces.Free;
    end;
  end;
{$IFEND}

  if FoundFileName <> '' then
    ( BorlandIDEServices as IOTAActionServices ).OpenFile( FoundFileName )
  else
  begin
{$IF CompilerVersion >= 23.0} // Delphi XE2+
    OrgCallOpenModuleFile( ModuleName, EditorFileName );
{$ELSE}
    BorlandIDE      := IBorlandIDE( GetActualAddr( @VarBorlandIDE )^ );
    BorlandIDE.FileOpenDialog( ModuleName );
{$IFEND}
  end;
end;

procedure TDSUFeaturesConfig.SetReplaceOpenFileAtCursor( const Value: Boolean );
begin
  if Value <> FReplaceOpenFileAtCursor then
  begin
    FReplaceOpenFileAtCursor := Value;
    if FReplaceOpenFileAtCursor then
      @OrgCallOpenModuleFile := RedirectOrgCall( @OpenModuleFile, @HookedOpenModuleFile )
    else
      RestoreOrgCall( @OpenModuleFile, @OrgCallOpenModuleFile );
  end;
end;

{----------------------------------------------------------------------------------}

var
  TDelphiProjectModuleHandler_GetFormListHook: TRedirectCode;
  TDelphiProjectModuleHandler_GetFormList: procedure( Instance: TObject; List: TStrings );

procedure TPascalProjectUpdaterClass;
  external delphicoreide_bpl name '@Pasmgr@TPascalProjectUpdater@'{$IFDEF WIN64} delayed{$ENDIF};
procedure TPascalProjectUpdater_GetFormList( Instance: TObject; List: TStrings );
  external delphicoreide_bpl name
  '@Pasmgr@TPascalProjectUpdater@GetFormList$qqrp' + System_Classes_TStrings{$IFDEF WIN64} delayed{$ENDIF};

procedure HookedTDelphiProjectModuleHandler_GetFormList( Instance: TObject; List: TStrings );
const
  //IID_Project: TGUID = '{0BB18D53-B8C5-4909-A98A-DFD5D3C64336}';
  IID_ProjectUpdater: TGUID = '{291DE60F-6EB6-4A03-B594-52488D52C5E5}';
var
  Group             : IOTAProjectGroup;
  I                 : Integer;
  Prj, InstancePrj  : IInterface;
  PrjObj            : TObject;
  PascalProjectUpdaterClass: TClass;
begin
  CodeRestore( TDelphiProjectModuleHandler_GetFormListHook );
  try
    TDelphiProjectModuleHandler_GetFormList( Instance, List );

    Group           := GetActiveProjectGroup;
    if ( Group <> nil ) and Supports( Instance, IID_ProjectUpdater, InstancePrj ) then
    begin
      PascalProjectUpdaterClass := GetActualAddr( @TPascalProjectUpdaterClass );
      for I := 0 to Group.ProjectCount - 1 do
      begin
        if Group.Projects[ I ].ProjectType = sPackage then
        begin
          if Supports( Group.Projects[ I ], IID_ProjectUpdater, Prj ) and ( Prj <> InstancePrj ) then
          begin
            PrjObj  := DelphiInterfaceToObject( Prj );
            if ( PrjObj <> nil ) and PrjObj.InheritsFrom( PascalProjectUpdaterClass ) then // protect against new IDE code
              TPascalProjectUpdater_GetFormList( PrjObj, List );
          end;
        end;
      end;
    end;
  finally
    CodeRedirect( @TDelphiProjectModuleHandler_GetFormList, @HookedTDelphiProjectModuleHandler_GetFormList, TDelphiProjectModuleHandler_GetFormListHook );
  end;
end;

procedure TDSUFeaturesConfig.SetShowAllFrames( const Value: Boolean );
const
  sGetFormList      = '@Basedelphiproject@TDelphiProjectModuleHandler@GetFormList$qqrp' + System_Classes_TStrings;
begin
  if Value <> FShowAllFrames then
  begin
    FShowAllFrames  := Value;
    if not Assigned( TDelphiProjectModuleHandler_GetFormList ) then
      TDelphiProjectModuleHandler_GetFormList := DbgStrictGetProcAddress( GetModuleHandle( delphicoreide_bpl ), PAnsiChar( sGetFormList ) );

    if Assigned( TDelphiProjectModuleHandler_GetFormList ) then
    begin
      if FShowAllFrames then
        CodeRedirect( @TDelphiProjectModuleHandler_GetFormList, @HookedTDelphiProjectModuleHandler_GetFormList, TDelphiProjectModuleHandler_GetFormListHook )
      else
        CodeRestore( TDelphiProjectModuleHandler_GetFormListHook );
    end;
  end;
end;

{----------------------------------------------------------------------------------}

procedure TCustomEditControl_HelpKeyword( Editor: TControl );
  external coreide_bpl name '@Editorcontrol@TCustomEditControl@HelpKeyword$qqrv'{$IFDEF WIN64} delayed{$ENDIF};

var
  OrgEditorHelpKeyword: procedure( Editor: TControl );

procedure EditorHelpKeyword( Editor: TControl );
var
  DebuggerServices  : IOTADebuggerServices;
begin
  if Supports( BorlandIDEServices, IOTADebuggerServices, DebuggerServices ) and
    ( DebuggerServices.ProcessCount > 0 ) and ( GetKeyState( VK_CONTROL ) and $80 <> 0 ) then
  begin
    if MessageDlg( sDoYouWantToInvokeTheContextHelp, mtConfirmation, [ mbYes, mbNo ], 0 ) <> mrYes then
      Exit;
  end;
  OrgEditorHelpKeyword( Editor );
end;

procedure TDSUFeaturesConfig.SetConfirmDlgOnDebugCtrlF1( const Value: Boolean );
begin
  if Value <> FConfirmDlgOnDebugCtrlF1 then
  begin
    FConfirmDlgOnDebugCtrlF1 := Value;

    if FConfirmDlgOnDebugCtrlF1 then
    begin
      if Assigned( OrgEditorHelpKeyword ) then
        RedirectOrg( @TCustomEditControl_HelpKeyword, @EditorHelpKeyword )
      else
        @OrgEditorHelpKeyword := RedirectOrgCall( @TCustomEditControl_HelpKeyword, @EditorHelpKeyword );
    end
    else
      RestoreOrgCall( @TCustomEditControl_HelpKeyword, @OrgEditorHelpKeyword );
  end;
end;

{----------------------------------------------------------------------------------}

procedure TDSUFeaturesConfig.SetDisableAlphaSortClassCompletion( const Value: Boolean );
begin
  if Value <> FDisableAlphaSortClassCompletion then
  begin
    FDisableAlphaSortClassCompletion := Value;
    InstallDisableAlphaSortClassCompletion( FDisableAlphaSortClassCompletion );
  end;
end;

{----------------------------------------------------------------------------------}

{procedure TDSUFeaturesConfig.SetDisableEditorClearType(Value: Boolean);
begin
  SetRegValue(FDisableEditorClearType, Value, 'DDevExDisableEditorClearType');
end;}

procedure TDSUFeaturesConfig.PMGetText( Sender: TObject; Node: PVirtualNode; Column: Integer;
  TextType: TVSTTextType; var CellText: WideString );
type
  PNodeData = ^TNodeData;
  TNodeData = record
    Location: IInterface;
    GraphData: IInterface;
    Used: Boolean;
    OpenIndex, ClosedIndex: Integer;
  end;
var
  P                 : PVirtualNode;
  Data              : PNodeData;
  Obj               : TObject;
begin
  // The captured original handler may be nil (the IDE tree had no OnGetText);
  // calling through a nil method pointer would AV on every paint.
  if Assigned( FOrgPMGetTextEvent ) then
    FOrgPMGetTextEvent( Sender, Node, Column, TextType, CellText );
  if FPrjMgrTree.Selected[ Node ] and ( FPrjMgrTree.GetNodeLevel( Node ) > 1 ) then
  begin
    if FPrjMgrTree.GetNextSelected( FPrjMgrTree.GetFirstSelected ) = nil then // only one node is selected
    begin
      { It must be a file node }
      Data          := FPrjMgrTree.GetNodeData( Node );
{$IF CompilerVersion >= 21.0} // Delphi 2010+
      Obj           := Data.Location as TObject;
{$ELSE}
      Obj           := DelphiInterfaceToObject( Data.Location );
{$IFEND}
      if ( Obj = nil ) or FPrjMgrTree.IsEditing or
        not InheritsFromClassName( Obj, 'TStdFileContainer' ) or
        InheritsFromClassName( Obj, 'TStdDirectoryContainer' ) then
        Exit;
      { Do not show the module's project if there is only one project in the project group }
      if ( ( BorlandIDEServices as IOTAModuleServices ).MainProjectGroup <> nil ) and
        ( ( BorlandIDEServices as IOTAModuleServices ).MainProjectGroup.ProjectCount <= 1 ) then
        Exit;

      { Find the project node }
      P             := FPrjMgrTree.NodeParent[ Node ];
      while ( P <> nil ) and ( FPrjMgrTree.GetNodeLevel( P ) > 1 ) do
        P           := FPrjMgrTree.NodeParent[ P ];

      { Append the project's name }
      CellText      := CellText + '  (' + FPrjMgrTree.Text[ P, 0 ] + ')';
    end;
  end;
end;

procedure TDSUFeaturesConfig.SetShowFileProjectInPrjMgr( const Value: Boolean );
{$IFNDEF CPUX64}
var
  ProjectManagerForm: TCustomForm;
  TreeCtrl          : TCustomControl;
{$ENDIF}
begin
  if Value <> FShowFileProjectInPrjMgr then
  begin
{$IFDEF CPUX64}
    // Win64: TIDEVirtualTreeHandler's TreeImport lookups against the 64-bit
    // Idevirtualtrees BPL fail (different C++ name mangling), so any tree-touching
    // operation raises "Not Supported" on the IDE's paint cycle. Keep the setting
    // in XML for round-trip with the 32-bit IDE, but don't install the hook here.
    FShowFileProjectInPrjMgr := Value;
{$ELSE}
    { Find the tree and initialise the tree handler }
    if FPrjMgrTree = nil then
    begin
      ProjectManagerForm := FindForm( 'ProjectManagerForm', '' );
      if ProjectManagerForm <> nil then
      begin
        TreeCtrl    := ProjectManagerForm.FindComponent( 'ProjectTree2' ) as TCustomControl;
        if TreeCtrl <> nil then
        begin
          FPrjMgrTree := TIDEVirtualTreeHandler.Create( TreeCtrl );
          FOrgPMGetTextEvent := FPrjMgrTree.OnGetText;
        end;
      end;
    end;

    // Install or restore the OnGetText handler explicitly based on the new Value.
    // Previously both branches keyed off the stale field, which only worked by
    // accident and skipped the restore on re-entry.
    if FPrjMgrTree <> nil then
    begin
      if Value then
        FPrjMgrTree.OnGetText := PMGetText
      else
        FPrjMgrTree.OnGetText := FOrgPMGetTextEvent;
    end;

    FShowFileProjectInPrjMgr := Value;

    if FPrjMgrTree <> nil then
      FPrjMgrTree.Invalidate;
{$ENDIF}
  end;
end;

procedure TDSUFeaturesConfig.SetStructureViewSearchHotKey( const Value: TShortCut );
begin
  if Value <> FStructureViewSearchHotKey then
  begin
    FStructureViewSearchHotKey := Value;
    if StructureViewSearch <> nil then
      StructureViewSearch.SetHotkey( FStructureViewSearchHotKey );
  end;
end;

procedure TDSUFeaturesConfig.SetEditorDblClickAction( Value: TEditorDblClickAction );
begin
  if Value <> FEditorDblClickAction then
  begin
    if Value = ecaNone then
    begin
      UndoEditorZoom;
      CodeRestore( HookDesktopLoadRuntimeDesktop );
    end;

    if FEditorDblClickAction = ecaNone then
      CodeRedirect( @OrgLoadRuntimeDesktop, @DesktopLoadRuntimeDesktop, HookDesktopLoadRuntimeDesktop );

    FEditorDblClickAction := Value;
    UpdateEditorDblClickAction;
  end;
end;

function GetStructureView: TCustomForm;
begin
  Result            := TCustomForm( Application.FindComponent( 'StructureViewForm' ) );
end;

function TDSUFeaturesConfig.IsBackgroundParsing: Boolean;
begin
  try
    if FParseThread = nil then
    begin
      FParseThread  := DbgStrictGetProcAddress( GetModuleHandle( coreide_bpl ), '@Parserthread@ParseThread' );
      if FParseThread <> nil then
        FParseThread := TThread( Pointer( FParseThread )^ );
    end;
    if FParseThread <> nil then
    begin
{$IFDEF CPUX64}
      // The hard-coded +$28 field offset is a 32-bit layout assumption; the
      // 64-bit parser-thread layout differs, so do not read it on Win64.
      Result        := False;
{$ELSE}
      Result        := PBoolean( DWORD_PTR( FParseThread ) + DWORD( TThread.InstanceSize ) + $28 )^;
{$ENDIF}
    end
    else
      Result        := False;
  except
    on E: Exception do
    begin
      // Disable the polling timer (a layout change can fault repeatedly) but log
      // it so a genuine IDE-layout change is diagnosable rather than silent.
      FTimerStructureView.Enabled := False;
      OutputDebugString( PChar( 'DDevExtensions IsBackgroundParsing: ' + E.Message ) );
      Result        := False;
    end;
  end;
end;

procedure TDSUFeaturesConfig.StructureViewTimer( Sender: TObject );
var
  S                 : string;
  StructView        : TCustomForm;
begin
  StructView        := GetStructureView;
  if ( StructView <> nil ) and StructView.Visible and
    ( StructView.HandleAllocated and IsWindowVisible( StructView.Handle ) ) then
  begin
    // Strip only the dots this timer appended last time, so a caption that itself
    // contains a '.' is never truncated.
    S               := StructView.Caption;
    var LAddedDots  := DupeString( '.', FLastParsingDots );
    var LHadDots    := ( FLastParsingDots > 0 ) and S.EndsWith( LAddedDots );
    if ( LHadDots ) then
      S             := Copy( S, 1, Length( S ) - FLastParsingDots );
    if IsBackgroundParsing then
    begin
      FLastParsingDots := ( FLastParsingDots + 1 ) mod 4;
      StructView.Caption := S + DupeString( '.', FLastParsingDots );
    end
    else
    begin
      FLastParsingDots := 0;
      if ( LHadDots ) then
        StructView.Caption := S;
    end;
  end;
end;

end.

