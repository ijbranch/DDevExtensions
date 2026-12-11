{******************************************************************************}
{*                                                                            *}
{* DDevExtensions                                                             *}
{*                                                                            *}
{* (C) 2006-2024 Andreas Hausladen                                            *}
{* (C) 2021-2025 DelphiPraxis                                                 *}
{* (C) 2026 Ian Branch, Claude code                                           *}
{*                                                                            *}
{******************************************************************************}

unit FrmProjectSettingsSetVersioninfo;

/// <summary>
/// Hosts the multi-page "Set Version Info" dialog used to view, set, increment and bulk-apply
/// version-resource fields and the main icon across the projects of the active project group.
/// </summary>

{$I ..\DelphiExtension.inc}

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Classes, Vcl.Graphics, Vcl.Controls, Vcl.Forms,
  Vcl.Dialogs, ToolsAPI, Vcl.ComCtrls, Vcl.StdCtrls, Vcl.ExtCtrls, FrmBase, Vcl.Buttons, Vcl.ExtDlgs,
  ProjectResource;

type
  /// <summary>Open-array alias of IOTAProject used to pass several projects through "for in" loops.</summary>
  IOTAProjectArray = array of IOTAProject;

  /// <summary>
  /// Modal dialog used to view, set, increment and bulk-apply VersionInfo string and numeric fields
  /// (and the main icon) across one or more projects.
  /// </summary>
  TFormProjectSettingsSetVersioninfo = class( TFormBase )
    /// <summary>Caption label for the Major file version field.</summary>
    lblFileVersionMajor: TLabel;
    /// <summary>Caption label for the Minor file version field.</summary>
    lblFileVersionMinor: TLabel;
    /// <summary>Caption label for the Release file version field.</summary>
    lblFileVersionRelease: TLabel;
    /// <summary>Edit box bound to udMajor for the file version major component.</summary>
    edtMajor: TEdit;
    /// <summary>Up/down spinner for the file version major component.</summary>
    udMajor: TUpDown;
    /// <summary>Edit box bound to udMinor for the file version minor component.</summary>
    edtMinor: TEdit;
    /// <summary>Up/down spinner for the file version minor component.</summary>
    udMinor: TUpDown;
    /// <summary>Edit box bound to udRelease for the file version release component.</summary>
    edtRelease: TEdit;
    /// <summary>Up/down spinner for the file version release component.</summary>
    udRelease: TUpDown;
    /// <summary>Caption label for the Product Version field.</summary>
    lblProductVersion: TLabel;
    /// <summary>Edit box for the free-text Product Version string.</summary>
    edtProductVersion: TEdit;
    /// <summary>Caption label for the file version block.</summary>
    lblFileVersion: TLabel;
    /// <summary>Container panel for the projects list.</summary>
    pnlProjects: TPanel;
    /// <summary>Caption label for the projects list.</summary>
    lblProjects: TLabel;
    /// <summary>List view of projects; checkbox column drives apply-to-selected behaviour.</summary>
    lvwProjects: TListView;
    /// <summary>Applies the Product Version string to the eligible projects.</summary>
    btnApplyProductVersion: TBitBtn;
    /// <summary>Applies the Major/Minor/Release file version to the eligible projects.</summary>
    btnApplyFileVersion: TBitBtn;
    /// <summary>Caption label for the Product Name field.</summary>
    lblProductName: TLabel;
    /// <summary>Edit box for the free-text Product Name string.</summary>
    edtProductName: TEdit;
    /// <summary>Applies the Product Name string to the eligible projects.</summary>
    btnApplyProductName: TBitBtn;
    /// <summary>Caption label for the Build file version field.</summary>
    lblFileVersionBuild: TLabel;
    /// <summary>Edit box bound to udBuild for the file version build component.</summary>
    edtBuild: TEdit;
    /// <summary>Up/down spinner for the file version build component.</summary>
    udBuild: TUpDown;
    /// <summary>Applies the Build file version to the eligible projects.</summary>
    btnApplyBuild: TBitBtn;
    /// <summary>Date picker for the project's build start date (used by btnDaysbetween).</summary>
    dtpStartDay: TDateTimePicker;
    /// <summary>Computes the number of days between dtpStartDay and today.</summary>
    btnDaysbetween: TBitBtn;
    /// <summary>Read-only edit displaying the days-between result.</summary>
    edtDaysBetween: TEdit;
    /// <summary>Timer that hides the "applied" notification label after a short delay.</summary>
    TimerAppliedHide: TTimer;
    /// <summary>Caption label for dtpStartDay.</summary>
    lblStartDay: TLabel;
    /// <summary>Page control hosting the Set, Increment and Main Icon tabs.</summary>
    pgcPages: TPageControl;
    /// <summary>Tab page for the "Set Version Info" UI.</summary>
    tsSetVersionInfo: TTabSheet;
    /// <summary>Left container panel hosting the projects list.</summary>
    pnlLeft: TPanel;
    /// <summary>Bottom strip panel hosting the close button and applied notification.</summary>
    pnlBottom: TPanel;
    /// <summary>Visual divider above the bottom strip.</summary>
    bvlDivider: TBevel;
    /// <summary>Transient label that confirms an Apply has just succeeded.</summary>
    lblApplied: TLabel;
    /// <summary>Close button for the dialog.</summary>
    btnClose: TBitBtn;
    /// <summary>Tab page for the "Increment Version Info" UI.</summary>
    tsIncrementVersionInfo: TTabSheet;
    /// <summary>Main client panel for the Increment tab.</summary>
    pnlClient: TPanel;
    /// <summary>Increment Major component on Execute.</summary>
    cbxIncMajor: TCheckBox;
    /// <summary>Increment Minor component on Execute.</summary>
    cbxIncMinor: TCheckBox;
    /// <summary>Increment Release component on Execute.</summary>
    cbxIncRelease: TCheckBox;
    /// <summary>Increment Build component on Execute.</summary>
    cbxIncBuild: TCheckBox;
    /// <summary>Reset Minor to zero when Major is incremented.</summary>
    cbxZeroMinor: TCheckBox;
    /// <summary>Reset Release to zero when Major is incremented.</summary>
    cbxZeroRelease: TCheckBox;
    /// <summary>Reset Release to zero when Minor is incremented.</summary>
    cbxZeroRelease2: TCheckBox;
    /// <summary>Performs the configured version increment on the eligible projects.</summary>
    btnExecuteIncrement: TBitBtn;
    /// <summary>If checked, Apply only affects projects whose row is checked.</summary>
    cbxApplyToSelectedOnly: TCheckBox;
    /// <summary>Edit box bound to udIncMajor (increment-by amount for Major).</summary>
    edtIncMajor: TEdit;
    /// <summary>Up/down spinner for the increment-by amount for Major.</summary>
    udIncMajor: TUpDown;
    /// <summary>Edit box bound to udIncMinor (increment-by amount for Minor).</summary>
    edtIncMinor: TEdit;
    /// <summary>Up/down spinner for the increment-by amount for Minor.</summary>
    udIncMinor: TUpDown;
    /// <summary>Edit box bound to udIncRelease (increment-by amount for Release).</summary>
    edtIncRelease: TEdit;
    /// <summary>Up/down spinner for the increment-by amount for Release.</summary>
    udIncRelease: TUpDown;
    /// <summary>Edit box bound to udIncBuild (increment-by amount for Build).</summary>
    edtIncBuild: TEdit;
    /// <summary>Up/down spinner for the increment-by amount for Build.</summary>
    udIncBuild: TUpDown;
    /// <summary>Caption label for the Company Name field.</summary>
    lblCompanyName: TLabel;
    /// <summary>Edit box for the free-text Company Name string.</summary>
    edtCompanyName: TEdit;
    /// <summary>Applies the Company Name string to the eligible projects.</summary>
    btnApplyCompanyName: TBitBtn;
    /// <summary>Caption label for the Legal Copyright field.</summary>
    lblLegalCopyright: TLabel;
    /// <summary>Edit box for the free-text Legal Copyright string.</summary>
    edtLegalCopyright: TEdit;
    /// <summary>Applies the Legal Copyright string to the eligible projects.</summary>
    btnApplyLegalCopyright: TBitBtn;
    /// <summary>Tab page for the "Main Icon" UI.</summary>
    tsMainIcon: TTabSheet;
    /// <summary>Caption label for the icon images list.</summary>
    lblMainIcons: TLabel;
    /// <summary>Saves the loaded icon to the eligible projects' main icon resource.</summary>
    btnApplyMainIcon: TBitBtn;
    /// <summary>Loads a new icon from a file into FIcon.</summary>
    btnLoadMainIcon: TBitBtn;
    /// <summary>Common Open dialog used to pick an icon file.</summary>
    dlgOpenMainIcon: TOpenPictureDialog;
    /// <summary>Paint box that previews the currently selected icon image.</summary>
    pbxMainIcon: TPaintBox;
    /// <summary>List of images contained in the loaded icon (size/colour-depth).</summary>
    lbxMainIcons: TListBox;
    /// <summary>Clears the loaded icon (FIcon).</summary>
    btnRemoveMainIcon: TBitBtn;
    /// <summary>Help text describing how to change the main icon.</summary>
    lblChangeMainIcon: TLabel;
    /// <summary>If checked, version writes apply to all build configurations/platforms.</summary>
    cbxApplyToAllPlatforms: TCheckBox;
    /// <summary>Caption label for the Legal Trademarks field.</summary>
    lblLegalTrademarks: TLabel;
    /// <summary>Edit box for the free-text Legal Trademarks string.</summary>
    edtLegalTrademarks: TEdit;
    /// <summary>Applies the Legal Trademarks string to the eligible projects.</summary>
    btnApplyLegalTrademarks: TBitBtn;
    /// <summary>Caption label for the File Description field.</summary>
    LblFileDescription: TLabel;
    /// <summary>Edit box for the free-text File Description string.</summary>
    edtFileDescription: TEdit;
    /// <summary>Applies the File Description string to the eligible projects.</summary>
    btnApplyFileDescription: TBitBtn;
    /// <summary>Caption label for the Internal Name field.</summary>
    LblInternalName: TLabel;
    /// <summary>Edit box for the free-text Internal Name string.</summary>
    edtInternalName: TEdit;
    /// <summary>Applies the Internal Name string to the eligible projects.</summary>
    btnApplyInternalName: TBitBtn;
    /// <summary>Caption label for the Original Filename field.</summary>
    LblOriginalFilename: TLabel;
    /// <summary>Edit box for the free-text Original Filename string.</summary>
    edtOriginalFilename: TEdit;
    /// <summary>Applies the Original Filename string to the eligible projects.</summary>
    btnApplyOriginalFilename: TBitBtn;
    /// <summary>Caption label for the Comments field.</summary>
    LblComment: TLabel;
    /// <summary>Edit box for the free-text Comments string.</summary>
    edtComments: TEdit;
    /// <summary>Applies the Comments string to the eligible projects.</summary>
    btnApplyComments: TBitBtn;
    /// <summary>Sets each project's Original Filename to its target output file name.</summary>
    btnApplyAutoSetOriginalFilename: TBitBtn;
    /// <summary>Reflects the OnExit of an edit field into its corresponding TUpDown spinner.</summary>
    /// <param name="Sender">The version edit box being left.</param>
    procedure edtFileVersionExit( Sender: TObject );
    /// <summary>Loads the version-info fields for the newly selected project.</summary>
    /// <param name="Sender">The projects list view.</param>
    /// <param name="Item">The item whose selection changed.</param>
    /// <param name="Selected">True when Item became selected, False when it lost the selection.</param>
    procedure lvwProjectsSelectItem( Sender: TObject; Item: TListItem; Selected: Boolean );
    /// <summary>Greys out projects without a valid VersionInfo resource on non-icon tabs.</summary>
    /// <param name="Sender">The projects list view.</param>
    /// <param name="Item">The item about to be drawn.</param>
    /// <param name="State">The item's draw state (not used).</param>
    /// <param name="DefaultDraw">Always set True so the list view draws the item itself.</param>
    procedure lvwProjectsCustomDrawItem( Sender: TCustomListView;
      Item: TListItem; State: TCustomDrawState; var DefaultDraw: Boolean );
    /// <summary>Generic Apply handler that writes the corresponding string field to the projects.</summary>
    /// <param name="Sender">The Apply button clicked; it selects which version string is written.</param>
    /// <exception cref="Exception">Sender is not one of the known string Apply buttons (a programming error).</exception>
    procedure btnApplyStringClick( Sender: TObject );
    /// <summary>Applies the file version triplet (Major/Minor/Release) to the projects.</summary>
    /// <param name="Sender">The Apply File Version button.</param>
    procedure btnApplyFileVersionClick( Sender: TObject );
    /// <summary>Computes today minus the start day and writes the value to edtDaysBetween.</summary>
    /// <param name="Sender">The Days Between button.</param>
    procedure btnDaysbetweenClick( Sender: TObject );
    /// <summary>Hides the "applied" notification when the timer elapses.</summary>
    /// <param name="Sender">The hide timer.</param>
    procedure TimerAppliedHideTimer( Sender: TObject );
    /// <summary>Applies the Build component of the file version to the projects.</summary>
    /// <param name="Sender">The Apply Build button.</param>
    procedure btnApplyBuildClick( Sender: TObject );
    /// <summary>Initialises FIcon, sets default tab and adjusts platform check visibility.</summary>
    /// <param name="Sender">The form being created.</param>
    procedure FormCreate( Sender: TObject );
    /// <summary>Enables/disables Major-related sub-options based on cbxIncMajor.</summary>
    /// <param name="Sender">The Increment Major checkbox.</param>
    procedure cbxIncMajorClick( Sender: TObject );
    /// <summary>Enables/disables Minor-related sub-options based on cbxIncMinor.</summary>
    /// <param name="Sender">The Increment Minor checkbox.</param>
    procedure cbxIncMinorClick( Sender: TObject );
    /// <summary>Performs the configured version increment across the eligible projects.</summary>
    /// <param name="Sender">The Execute Increment button.</param>
    procedure btnExecuteIncrementClick( Sender: TObject );
    /// <summary>Toggles the apply-to-selected-only mode and updates UI accordingly.</summary>
    /// <param name="Sender">The Apply to Selected Only checkbox.</param>
    procedure cbxApplyToSelectedOnlyClick( Sender: TObject );
    /// <summary>Enables/disables Release-related sub-options based on cbxIncRelease.</summary>
    /// <param name="Sender">The Increment Release checkbox.</param>
    procedure cbxIncReleaseClick( Sender: TObject );
    /// <summary>Enables/disables Build-related sub-options based on cbxIncBuild.</summary>
    /// <param name="Sender">The Increment Build checkbox.</param>
    procedure cbxIncBuildClick( Sender: TObject );
    /// <summary>Re-evaluates the increment options when a "set to zero" box changes.</summary>
    /// <param name="Sender">The check box clicked.</param>
    procedure cbxZeroClick( Sender: TObject );
    /// <summary>Loads a new icon from disk into FIcon.</summary>
    /// <param name="Sender">The Load Icon button.</param>
    procedure btnLoadMainIconClick( Sender: TObject );
    /// <summary>Writes the loaded icon to the eligible projects' main icon resource.</summary>
    /// <param name="Sender">The Apply Icon button.</param>
    procedure btnApplyMainIconClick( Sender: TObject );
    /// <summary>Refreshes the icon preview when a different icon image is selected.</summary>
    /// <param name="Sender">The icon-images list box.</param>
    procedure lbxMainIconsClick( Sender: TObject );
    /// <summary>Frees FIcon when the form is destroyed.</summary>
    /// <param name="Sender">The form being destroyed.</param>
    procedure FormDestroy( Sender: TObject );
    /// <summary>Renders the currently selected icon image inside pbxMainIcon.</summary>
    /// <param name="Sender">The icon preview paint box.</param>
    procedure pbxMainIconPaint( Sender: TObject );
    /// <summary>Clears the loaded icon and updates the preview.</summary>
    /// <param name="Sender">The Remove Icon button.</param>
    procedure btnRemoveMainIconClick( Sender: TObject );
    /// <summary>Triggers a redraw of lvwProjects when the active page changes.</summary>
    /// <param name="Sender">The page control.</param>
    procedure pgcPagesChange( Sender: TObject );
    /// <summary>Sets each project's Original Filename to ExtractFileName(TargetName).</summary>
    /// <param name="Sender">The Auto-set Original Filename button.</param>
    procedure btnApplyAutoSetOriginalFilenameClick( Sender: TObject );
  private
    /// <summary>Working icon resource used by the Main Icon tab.</summary>
    FIcon: TIconResource;
    /// <summary>True while UpdateIncrementControls runs, whose own changes to Checked click the boxes again.</summary>
    FUpdatingIncrement: Boolean;
    /// <summary>Populates the projects list, runs the dialog and persists settings on close.</summary>
    /// <param name="Projects">The projects to list (IOTAProject references).</param>
    /// <returns>True if the user closed the dialog with OK.</returns>
    function DoExecute( Projects: TInterfaceList ): Boolean; virtual;
    /// <summary>Returns the file creation date/time of the project's main file.</summary>
    /// <param name="Project">The project whose main file is examined; may be nil.</param>
    /// <returns>The local creation date and time of the project file, or today's date when Project is nil or its file is not found.</returns>
    function GetStartDateTimeOf( const Project: IOTAProject ): TDateTime;
    /// <summary>Loads persisted dialog settings (apply-to-selected and platform flags).</summary>
    procedure LoadSettings;
    /// <summary>Saves persisted dialog settings (apply-to-selected and platform flags).</summary>
    procedure SaveSettings;
    /// <summary>Returns the projects eligible for the current Apply (respecting the checkbox filter).</summary>
    /// <returns>
    /// The projects with a valid VersionInfo resource: only the checked ones in apply-to-selected mode,
    /// falling back to the selected project when none is checked.  May be empty.
    /// </returns>
    function GetValidApplyProjects: IOTAProjectArray;
    /// <summary>Returns True if at least one project is eligible for the current Apply.</summary>
    /// <returns>True when GetValidApplyProjects would return at least one project.</returns>
    function HasValidProjects: Boolean;
    /// <summary>Returns the currently selected project if it has a valid VersionInfo resource.</summary>
    /// <returns>The selected project, or nil when nothing is selected or it has no valid VersionInfo resource.</returns>
    function GetSelectedApplyProject: IOTAProject;
    /// <summary>Enables the increment options and clears those the "set to zero" choices rule out.</summary>
    procedure UpdateIncrementControls;
  protected
    /// <summary>Refreshes the Main Icon preview and the icon-images list.</summary>
    procedure UpdateMainIconPreview;
    /// <summary>Recomputes which Apply buttons are enabled based on the current state.</summary>
    procedure UpdateActions; override;
    /// <summary>Shows the transient "applied" notification with the supplied (or default) text.</summary>
    /// <param name="Text">The message to show; empty shows "Versioninfo updated.".</param>
    procedure ApplyFinished( const Text: string = '' );
  public
    /// <summary>Creates the form, runs the dialog over the supplied projects and frees the form.</summary>
    /// <param name="Projects">Projects whose version info should be edited.</param>
    /// <returns>True if the user confirmed with OK.</returns>
    class function Execute( Projects: TInterfaceList ): Boolean;
  end;

/// <summary>Plugin entry point that creates or frees the global TVersionInfoHandler.</summary>
/// <param name="Unload">False to create the plugin object at start-up; True to free it at shutdown.</param>
procedure InitPlugin( Unload: Boolean );

implementation

uses
  IDEUtils, IDEHooks, Hooking, DtmImages,
  Vcl.ActnList, Vcl.Menus, AppConsts, ToolsAPIHelpers, System.DateUtils, System.Math, PluginConfig, SimpleXmlIntf;

{$R *.dfm}

type
  TVersionInfoHandler = class( TComponent )
  private
    FMenuItemSetVersionInfo: TMenuItem;
    FActionSetVersionInfo: TAction;
    FActionList: TActionList;
  public
    constructor Create( AOwner: TComponent ); override;

    procedure DoUpdateSetVersionInfo( Sender: TObject = nil );
    procedure DoSetVersionInfo( Sender: TObject = nil );
  end;

var
  VersionInfoHandler: TVersionInfoHandler;

procedure InitPlugin( Unload: Boolean );
begin
  if not Unload then
    VersionInfoHandler := TVersionInfoHandler.Create( nil )
  else
    FreeAndNil( VersionInfoHandler );
end;

{ TVersionInfoHandler }

constructor TVersionInfoHandler.Create( AOwner: TComponent );
var
  ProjectMenu       : TMenuItem;
begin
  inherited Create( AOwner );
  FActionList       := TActionList.Create( Self );
  FActionList.Images := DataModuleImages.imlIcons;

  ProjectMenu       := FindMenuItem( 'ProjectMenu' );
  if ProjectMenu <> nil then
  begin
    { "Set Versioninfo..." }
    FActionSetVersionInfo := TAction.Create( Self );
    FActionSetVersionInfo.ActionList := FActionList;
    FActionSetVersionInfo.Caption := sMenuItemSetVersionInfo;
    FActionSetVersionInfo.OnUpdate := DoUpdateSetVersionInfo;
    FActionSetVersionInfo.OnExecute := DoSetVersionInfo;
    FActionSetVersionInfo.ImageIndex := 7;

    FMenuItemSetVersionInfo := TMenuItem.Create( Self );
    FMenuItemSetVersionInfo.Name := 'ProjectSetVersionInfoItem';
    FMenuItemSetVersionInfo.Action := FActionSetVersionInfo;

    { add menu items }
    ProjectMenu.Add( FMenuItemSetVersionInfo );
  end;
end;

procedure TVersionInfoHandler.DoUpdateSetVersionInfo( Sender: TObject );
var
  Group             : IOTAProjectGroup;
begin
  Group             := GetActiveProjectGroup;
  FActionSetVersionInfo.Enabled := ( Group <> nil ) and ( Group.ProjectCount > 0 )
    and ( GetActiveProject <> nil )
    and ( ( GetActiveProject.GetPersonality = sDelphiPersonality ) or
    ( GetActiveProject.GetPersonality = sCBuilderPersonality ) );
end;

procedure TVersionInfoHandler.DoSetVersionInfo( Sender: TObject );
var
  I                 : Integer;
  List              : TInterfaceList;
  Group             : IOTAProjectGroup;
begin
  Group             := GetActiveProjectGroup;
  if Assigned( Group ) then
  begin
    List            := TInterfaceList.Create;
    try
      for I := 0 to Group.ProjectCount - 1 do
        List.Add( Group.Projects[ I ] );
      TFormProjectSettingsSetVersioninfo.Execute( List );
    finally
      List.Free;
    end;
  end;
end;

{ TFormProjectSettingsSetVersioninfo }

class function TFormProjectSettingsSetVersioninfo.Execute( Projects: TInterfaceList ): Boolean;
begin
  with Self.Create( nil ) do
    try
      Result        := DoExecute( Projects );
    finally
      Free;
    end;
end;

function TFormProjectSettingsSetVersioninfo.DoExecute( Projects: TInterfaceList ): Boolean;
var
  I                 : Integer;
  Version           : TProjectVersion;
  Item              : TListItem;
  Project           : IOTAProject;
begin
  LoadSettings;

  lvwProjects.Items.BeginUpdate;
  try
    lvwProjects.Items.Clear;
    for I := 0 to Projects.Count - 1 do
    begin
      Project       := IOTAProject( Projects[ I ] );
      Item          := lvwProjects.Items.Add;
      Item.Caption  := ExtractFileName( Project.FileName );
      Item.Data     := Pointer( Project );
      Version       := GetProjectVersion( Project );
      if Version.Valid then
      begin
        Item.SubItems.Add( '' );
        Item.ImageIndex := 4;
      end
      else
      begin
        Item.SubItems.Add( 'no resource' );
        Item.ImageIndex := 8;
      end;
    end;
    if lvwProjects.Items.Count > 0 then
      lvwProjects.Selected := lvwProjects.Items[ 0 ];
  finally
    lvwProjects.Items.EndUpdate;
  end;
  Result            := ShowModal = mrOk;

  SaveSettings;
end;

procedure TFormProjectSettingsSetVersioninfo.SaveSettings;
var
  Node              : IXmlNode;
begin
  Node              := Configuration.GetNode( 'ProjectSetVersionInfo' );
  Node.Attributes[ 'ApplyToSelected' ] := cbxApplyToSelectedOnly.Checked;
  Node.Attributes[ 'ApplyToAllPlatforms' ] := cbxApplyToAllPlatforms.Checked;
  Configuration.Modified( 'ProjectSetVersionInfo' );
end;

procedure TFormProjectSettingsSetVersioninfo.LoadSettings;
var
  Node              : IXmlNode;
begin
  Node              := Configuration.FindNode( 'ProjectSetVersionInfo' );
  if Node <> nil then
  begin
    cbxApplyToSelectedOnly.Checked := VarToBoolDef( Node.Attributes[ 'ApplyToSelected' ], False );
    cbxApplyToAllPlatforms.Checked := VarToBoolDef( Node.Attributes[ 'ApplyToAllPlatforms' ], False );
  end;

  cbxApplyToSelectedOnlyClick( cbxApplyToSelectedOnly );
end;

function TFormProjectSettingsSetVersioninfo.GetSelectedApplyProject: IOTAProject;
var
  Item              : TListItem;
begin
  Result            := nil;
  Item              := lvwProjects.Selected;
  if ( Item <> nil ) then
    if ( Item.SubItems.Count = 0 ) or ( Item.SubItems[ 0 ] = '' ) then // Has valid version resource then
      Result        := IOTAProject( Item.Data );
end;

function TFormProjectSettingsSetVersioninfo.GetValidApplyProjects: IOTAProjectArray;
var
  I, Count          : Integer;
  ApplyToSelectedOnly: Boolean;
  Item              : TListItem;
  SelProject        : IOTAProject;
begin
  ApplyToSelectedOnly := cbxApplyToSelectedOnly.Checked;
  SetLength( Result, lvwProjects.Items.Count ); // worst case

  Count             := 0;
  for I := 0 to lvwProjects.Items.Count - 1 do
  begin
    Item            := lvwProjects.Items[ I ];
    if ( Item.SubItems.Count = 0 ) or ( Item.SubItems[ 0 ] = '' ) then // Has valid version resource
    begin
      if not ApplyToSelectedOnly or lvwProjects.Items[ I ].Checked then
      begin
        Result[ Count ] := IOTAProject( lvwProjects.Items[ I ].Data );
        Inc( Count );
      end;
    end;
  end;

  if ( Count = 0 ) and ApplyToSelectedOnly then
  begin
    SelProject      := GetSelectedApplyProject;
    if SelProject <> nil then
    begin
      Result[ 0 ]   := SelProject;
      Count         := 1;
    end;
  end;

  SetLength( Result, Count );
end;

function TFormProjectSettingsSetVersioninfo.HasValidProjects: Boolean;
var
  I                 : Integer;
  ApplyToSelectedOnly: Boolean;
  Item              : TListItem;
begin
  ApplyToSelectedOnly := cbxApplyToSelectedOnly.Checked;
  Result            := True;
  for I := 0 to lvwProjects.Items.Count - 1 do
  begin
    Item            := lvwProjects.Items[ I ];
    if ( Item.SubItems.Count = 0 ) or ( Item.SubItems[ 0 ] = '' ) then // Has valid version resource
      if not ApplyToSelectedOnly or lvwProjects.Items[ I ].Checked then
        Exit;
  end;

  if ApplyToSelectedOnly and ( GetSelectedApplyProject <> nil ) then
    Exit;

  Result            := False;
end;

function TFormProjectSettingsSetVersioninfo.GetStartDateTimeOf( const Project: IOTAProject ): TDateTime;
var
  sh                : THandle;
  Data              : TWin32FindData;
  LocalFileTime     : TFileTime;
  SystemTime        : TSystemTime;
begin
  Result            := Date;
  if Project <> nil then
  begin
    { Get file creation time }
    sh              := FindFirstFile( PChar( Project.FileName ), Data );
    if sh <> INVALID_HANDLE_VALUE then
    begin
      Winapi.Windows.FindClose( sh );
      FileTimeToLocalFileTime( Data.ftCreationTime, LocalFileTime );
      FileTimeToSystemTime( LocalFileTime, SystemTime );
      with SystemTime do
        Result := EncodeDate( wYear, wMonth, wDay ) +
          EncodeTime( wHour, wMinute, wSecond, wMilliSeconds );
    end
  end;
end;

procedure TFormProjectSettingsSetVersioninfo.lvwProjectsSelectItem(
  Sender: TObject; Item: TListItem; Selected: Boolean );
var
  Version           : TProjectVersion;
begin
  if csDestroying in ComponentState then
    Exit;
  // Deselection keeps what the fields show: they were reset to 1.0.0.0 and empty texts, which Apply to all, pressed
  // with nothing selected, then wrote to every project
  if not Selected then
    Exit;

  Version           := GetProjectVersion( IOTAProject( Item.Data ) );
  if Version.Valid then
  begin
    udMajor.Position := Version.FileVersion.Major;
    udMinor.Position := Version.FileVersion.Minor;
    udRelease.Position := Version.FileVersion.Release;
    udBuild.Position := Version.FileVersion.Build;
    edtProductVersion.Text := Version.ProductVersionStr;
    edtProductName.Text := Version.ProductName;
    edtCompanyName.Text := Version.CompanyName;
    edtLegalCopyright.Text := Version.LegalCopyright;
    edtLegalTrademarks.Text := Version.LegalTrademarks;
    edtFileDescription.Text := Version.FileDescription;
    edtInternalName.Text := Version.InternalName;
    edtOriginalFilename.Text := Version.OriginalFilename;
    edtComments.Text := Version.Comments;

    dtpStartDay.Date := GetStartDateTimeOf( IOTAProject( Item.Data ) );
  end
  else
  begin
    udMajor.Position := 1;
    udMinor.Position := 0;
    udRelease.Position := 0;
    udBuild.Position := 0;
    edtProductVersion.Text := '';
    edtProductName.Text := '';
    edtCompanyName.Text := '';
    edtLegalCopyright.Text := '';
    edtLegalTrademarks.Text := '';
    edtFileDescription.Text := '';
    edtInternalName.Text := '';
    edtOriginalFilename.Text := '';
    edtComments.Text := '';
  end;
  FIcon.LoadFromProjectResource( IOTAProject( Item.Data ) );
  UpdateMainIconPreview;
end;

procedure TFormProjectSettingsSetVersioninfo.pbxMainIconPaint( Sender: TObject );
var
  Ico               : HICON;
  Index             : Integer;
  Item              : TIconResourceItem;
  R                 : TRect;
begin
  Index             := lbxMainIcons.ItemIndex;
  if Index = -1 then
    Index           := 0;
  if Index >= FIcon.Count then
    Exit;
  Ico               := FIcon.GetPaintIcon( Index );
  if Ico = 0 then
    Exit;

  Item              := FIcon.Images[ Index ];

  R                 := Rect( 0, 0, Max( 48, Item.Width ), Max( 48, Item.Height ) );
  InflateRect( R, 4, 4 );
  OffsetRect( R, -R.Left, -R.Top );

  if Ico <> 0 then
    DrawIconEx(
      pbxMainIcon.Canvas.Handle,
      R.Left + ( R.Right - R.Left - Item.Width ) div 2,
      R.Top + ( R.Bottom - R.Top - Item.Height ) div 2,
      Ico, Item.Width, Item.Height, 0, 0, DI_NORMAL
      );

  { Border }
  Inc( R.Right );
  Inc( R.Bottom );
  pbxMainIcon.Canvas.Brush.Style := bsClear;
  pbxMainIcon.Canvas.Pen.Color := $FF9933;
  pbxMainIcon.Canvas.Pen.Width := 2;
  pbxMainIcon.Canvas.RoundRect( R, 8, 8 );
  pbxMainIcon.Canvas.Pen.Width := 1;
  InflateRect( R, -1, -1 );
  pbxMainIcon.Canvas.RoundRect( R, 7, 7 );
end;

procedure TFormProjectSettingsSetVersioninfo.pgcPagesChange( Sender: TObject );
begin
  lvwProjects.Invalidate;
end;

procedure TFormProjectSettingsSetVersioninfo.lbxMainIconsClick( Sender: TObject );
begin
  pbxMainIcon.Invalidate;
end;

procedure TFormProjectSettingsSetVersioninfo.lvwProjectsCustomDrawItem(
  Sender: TCustomListView; Item: TListItem; State: TCustomDrawState;
  var DefaultDraw: Boolean );
begin
  DefaultDraw       := True;
  if ( Item.SubItems.Count > 0 ) and ( Item.SubItems[ 0 ] <> '' ) and ( pgcPages.ActivePage <> tsMainIcon ) then
    Sender.Canvas.Font.Color := clSilver;
end;

procedure TFormProjectSettingsSetVersioninfo.btnApplyStringClick( Sender: TObject );

  function GetVersionPString( var {ref} Version: TProjectVersion; out AField: TProjectVersionField ): PString;
  begin
    if Sender = btnApplyProductName then
    begin
      Result        := @Version.ProductName;
      AField        := pvfProductName;
    end
    else if Sender = btnApplyProductVersion then
    begin
      Result        := @Version.ProductVersionStr;
      AField        := pvfProductVersion;
    end
    else if Sender = btnApplyCompanyName then
    begin
      Result        := @Version.CompanyName;
      AField        := pvfCompanyName;
    end
    else if Sender = btnApplyLegalCopyright then
    begin
      Result        := @Version.LegalCopyright;
      AField        := pvfLegalCopyright;
    end
    else if Sender = btnApplyLegalTrademarks then
    begin
      Result        := @Version.LegalTrademarks;
      AField        := pvfLegalTrademarks;
    end
    else if Sender = btnApplyFileDescription then
    begin
      Result        := @Version.FileDescription;
      AField        := pvfFileDescription;
    end
    else if Sender = btnApplyInternalName then
    begin
      Result        := @Version.InternalName;
      AField        := pvfInternalName;
    end
    else if Sender = btnApplyComments then
    begin
      Result        := @Version.Comments;
      AField        := pvfComments;
    end
    else if Sender = btnApplyOriginalFilename then
    begin
      Result        := @Version.OriginalFilename;
      AField        := pvfOriginalFilename;
    end
    else
      raise Exception.CreateFmt( 'Unhandled Apply button: %s', [ ( Sender as TComponent ).Name ] );
  end;

var
  Version           : TProjectVersion;
  Value             : string;
  Edit              : TEdit;
  EditName          : string;
  P                 : PString;
  Field             : TProjectVersionField;
  Project           : IOTAProject;
  Projects          : IOTAProjectArray;
begin
  EditName          := 'edt' + Copy( ( Sender as TComponent ).Name, Length( 'btnApply' ) + 1, MaxInt );
  Edit              := FindComponent( EditName ) as TEdit;
  // Assertions are off in release builds; without a runtime guard a naming
  // mismatch would AV on Edit.Text below.
  if Edit = nil then
    Exit;

  Value             := Trim( Edit.Text );
  if Sender = btnApplyOriginalFilename then // Apply to this
  begin
    Project         := GetSelectedApplyProject( );
    if Project <> nil then
      Projects      := IOTAProjectArray.Create( Project )
    else
      Projects      := nil;
  end
  else
    Projects        := GetValidApplyProjects( );

  for Project in Projects do
  begin
    Version := GetProjectVersion( Project );
    if Version.Valid then
    begin
      P             := GetVersionPString( Version, Field );
      // No test against the active configuration's value: another configuration may differ, and SetProjectVersion
      // writes only the configurations whose value differs.
      P^            := Value;
      SetProjectVersion( Project, Version, cbxApplyToAllPlatforms.Checked, [ Field ] );
    end;
  end;
  ApplyFinished;
end;

procedure TFormProjectSettingsSetVersioninfo.btnLoadMainIconClick( Sender: TObject );
begin
  if dlgOpenMainIcon.Execute then
  begin
    // The file dialog filter does not guarantee a valid .ico; guard the load so a
    // corrupt file shows a friendly message and leaves FIcon unchanged.
    try
      FIcon.LoadFromIconFile( dlgOpenMainIcon.FileName );
    except
      on E: Exception do
      begin
        ShowMessage( 'Could not load icon:'#13#10 + E.Message );
        Exit;
      end;
    end;
    UpdateMainIconPreview;
  end;
end;

procedure TFormProjectSettingsSetVersioninfo.btnRemoveMainIconClick( Sender: TObject );
begin
  FIcon.Clear;
  UpdateMainIconPreview;
end;

procedure TFormProjectSettingsSetVersioninfo.btnApplyFileVersionClick( Sender: TObject );
var
  Project           : IOTAProject;
  Version           : TProjectVersion;
begin
  for Project in GetValidApplyProjects( ) do
  begin
    Version         := GetProjectVersion( Project );
    if Version.Valid then
    begin
      Version.FileVersion.Major := udMajor.Position;
      Version.FileVersion.Minor := udMinor.Position;
      Version.FileVersion.Release := udRelease.Position;
      with Version.FileVersion do
        Version.FileVersionStr := Format( '%d.%d.%d.%d', [ Major, Minor, Release, Build ] );
      // The build number has its own Apply: each configuration keeps its own.
      SetProjectVersion( Project, Version, cbxApplyToAllPlatforms.Checked, [ pvfMajor, pvfMinor, pvfRelease ] );
    end;
  end;
  ApplyFinished;
end;

procedure TFormProjectSettingsSetVersioninfo.btnApplyMainIconClick( Sender: TObject );
var
  Project           : IOTAProject;
begin
  for Project in GetValidApplyProjects( ) do
    FIcon.SaveToProjectResource( Project );
  ApplyFinished( 'Main Icons replaced.' );
end;

procedure TFormProjectSettingsSetVersioninfo.btnApplyAutoSetOriginalFilenameClick( Sender: TObject );
var
  Project           : IOTAProject;
  Version           : TProjectVersion;
  Value             : string;
begin
  for Project in GetValidApplyProjects( ) do
  begin
    Version         := GetProjectVersion( Project );
    if Version.Valid then
    begin
      Value         := ExtractFileName( Project.ProjectOptions.TargetName );
      Version.OriginalFilename := Value;
      SetProjectVersion( Project, Version, cbxApplyToAllPlatforms.Checked, [ pvfOriginalFilename ] );
    end;
  end;
  // Update selected version info
  if GetSelectedApplyProject <> nil then
  begin
    Version         := GetProjectVersion( GetSelectedApplyProject );
    edtOriginalFilename.Text := Version.OriginalFilename;
  end;
  ApplyFinished;
end;

procedure TFormProjectSettingsSetVersioninfo.btnApplyBuildClick( Sender: TObject );
var
  Project           : IOTAProject;
  Version           : TProjectVersion;
  Value             : Integer;
begin
  Value             := udBuild.Position;
  for Project in GetValidApplyProjects( ) do
  begin
    Version         := GetProjectVersion( Project );
    if Version.Valid then
    begin
      Version.FileVersion.Build := Value;
      with Version.FileVersion do
        Version.FileVersionStr := Format( '%d.%d.%d.%d', [ Major, Minor, Release, Build ] );
      SetProjectVersion( Project, Version, cbxApplyToAllPlatforms.Checked, [ pvfBuild ] );
    end;
  end;
  ApplyFinished;
end;

procedure TFormProjectSettingsSetVersioninfo.UpdateActions;
var
  ValidProjectsAvailable: Boolean;
begin
  inherited UpdateActions;

  { Check if there is at least one project that has a VersionInfo resource }
  ValidProjectsAvailable := HasValidProjects( );

  { Enable the Apply buttons }
  btnApplyProductVersion.Enabled := ( Trim( edtProductVersion.Text ) <> '' ) and ValidProjectsAvailable;
  btnApplyProductName.Enabled := {(Trim(edtProductName.Text) <> '') and} ValidProjectsAvailable;
  btnApplyCompanyName.Enabled := {(Trim(edtCompanyName.Text) <> '') and} ValidProjectsAvailable;
  btnApplyLegalCopyright.Enabled := {(Trim(edtLegalCopyright.Text) <> '') and} ValidProjectsAvailable;
  btnApplyLegalTrademarks.Enabled := {(Trim(edtLegalTrademarks.Text) <> '') and} ValidProjectsAvailable;
  btnApplyFileDescription.Enabled := {(Trim(edtFileDescription.Text) <> '') and} ValidProjectsAvailable;
  btnApplyInternalName.Enabled := {(Trim(edtInternalName.Text) <> '') and} ValidProjectsAvailable;
  btnApplyComments.Enabled := {(Trim(edtComments.Text) <> '') and} ValidProjectsAvailable;
  btnApplyOriginalFilename.Enabled := GetSelectedApplyProject <> nil;
  btnApplyAutoSetOriginalFilename.Enabled := ValidProjectsAvailable;

  btnApplyBuild.Enabled := ( Trim( edtBuild.Text ) <> '' ) and ValidProjectsAvailable;
  btnApplyFileVersion.Enabled := ( Trim( edtMajor.Text ) <> '' ) and
    ( Trim( edtMinor.Text ) <> '' ) and
    ( Trim( edtRelease.Text ) <> '' ) and
    ValidProjectsAvailable;

  if pgcPages.ActivePage = tsIncrementVersionInfo then
  begin
    btnExecuteIncrement.Enabled := ValidProjectsAvailable and
      ( cbxIncMajor.Checked or cbxIncMinor.Checked or
      cbxIncRelease.Checked or cbxIncBuild.Checked );

  end;
  // The increment check boxes are set by UpdateIncrementControls, from their own clicks: done here, every idle
  // tick changed Checked and ran four click handlers
end;

procedure TFormProjectSettingsSetVersioninfo.UpdateIncrementControls;
begin
  if FUpdatingIncrement then
    Exit; // setting Checked below clicks the box again
  FUpdatingIncrement := True;
  try
    cbxIncMinor.Enabled := not cbxIncMajor.Checked or not cbxZeroMinor.Checked;
    if not cbxIncMinor.Enabled then
      cbxIncMinor.Checked := False;
    cbxIncRelease.Enabled := ( not cbxIncMajor.Checked or not cbxZeroRelease.Checked ) and
      ( not cbxIncMinor.Checked or not cbxZeroRelease2.Checked );
    if not cbxIncRelease.Enabled then
      cbxIncRelease.Checked := False;

    cbxZeroMinor.Enabled := cbxIncMajor.Checked;
    cbxZeroRelease.Enabled := cbxIncMajor.Checked;
    edtIncMajor.Enabled := cbxIncMajor.Checked;
    udIncMajor.Enabled := cbxIncMajor.Checked;
    cbxZeroRelease2.Enabled := cbxIncMinor.Checked;
    edtIncMinor.Enabled := cbxIncMinor.Checked;
    udIncMinor.Enabled := cbxIncMinor.Checked;
    edtIncRelease.Enabled := cbxIncRelease.Checked;
    udIncRelease.Enabled := cbxIncRelease.Checked;
    edtIncBuild.Enabled := cbxIncBuild.Checked;
    udIncBuild.Enabled := cbxIncBuild.Checked;
  finally
    FUpdatingIncrement := False;
  end;
end;

procedure TFormProjectSettingsSetVersioninfo.cbxZeroClick( Sender: TObject );
begin
  UpdateIncrementControls;
end;

procedure TFormProjectSettingsSetVersioninfo.UpdateMainIconPreview;
var
  I                 : Integer;
  Item              : TIconResourceItem;
begin
  lbxMainIcons.Items.BeginUpdate;
  try
    lbxMainIcons.Items.Clear;
    for I := 0 to FIcon.Count - 1 do
    begin
      Item          := FIcon.Images[ I ];
      lbxMainIcons.AddItem( Format( '%dx%d - %d', [ Item.Width, Item.Height, Item.BitCount ] ), TObject( I ) );
    end;
  finally
    lbxMainIcons.Items.EndUpdate;
  end;
  if lbxMainIcons.Items.Count > 0 then
    lbxMainIcons.ItemIndex := 0;
  pbxMainIcon.Invalidate;
end;

procedure TFormProjectSettingsSetVersioninfo.ApplyFinished( const Text: string );
begin
  if Text = '' then
    lblApplied.Caption := 'Versioninfo updated.'
  else
    lblApplied.Caption := Text;
  lblApplied.Visible := True;
  TimerAppliedHide.Enabled := False; // reset timer
  TimerAppliedHide.Enabled := True;
end;

procedure TFormProjectSettingsSetVersioninfo.btnDaysbetweenClick(
  Sender: TObject );
begin
  edtDaysBetween.Text := IntToStr( Trunc( Date ) - Trunc( dtpStartDay.Date ) );
end;

procedure TFormProjectSettingsSetVersioninfo.TimerAppliedHideTimer( Sender: TObject );
begin
  TimerAppliedHide.Enabled := False;
  lblApplied.Visible := False;
end;

procedure TFormProjectSettingsSetVersioninfo.edtFileVersionExit( Sender: TObject );
var
  Value             : Integer;
begin
  if TryStrToInt( ( Sender as TEdit ).Text, Value ) then
    ( FindComponent( 'ud' + Copy( TComponent( Sender ).Name, 4, MaxInt ) ) as TUpDown ).Position := Value;
end;

procedure TFormProjectSettingsSetVersioninfo.FormCreate( Sender: TObject );
begin
  FIcon             := TIconResource.Create;
  dtpStartDay.Date  := Date;
  pgcPages.ActivePageIndex := 0;
  btnClose.Anchors  := [ akTop, akRight ];
  UpdateIncrementControls;
{$IF CompilerVersion >= 23.0} // Delphi XE2+
{$ELSE}
  cbxApplyToAllPlatforms.Visible := False;
{$IFEND}
end;

procedure TFormProjectSettingsSetVersioninfo.FormDestroy( Sender: TObject );
begin
  inherited;
  FIcon.Free;
end;

procedure TFormProjectSettingsSetVersioninfo.cbxIncMajorClick( Sender: TObject );
begin
  UpdateIncrementControls;
end;

procedure TFormProjectSettingsSetVersioninfo.cbxIncMinorClick( Sender: TObject );
begin
  UpdateIncrementControls;
end;

procedure TFormProjectSettingsSetVersioninfo.btnExecuteIncrementClick( Sender: TObject );
var
  Project           : IOTAProject;
  Increment         : TVersionIncrement;
begin
  Increment         := Default( TVersionIncrement );
  Increment.IncBuild := cbxIncBuild.Checked;
  Increment.BuildBy := udIncBuild.Position;
  Increment.IncRelease := cbxIncRelease.Checked;
  Increment.ReleaseBy := udIncRelease.Position;
  Increment.IncMinor := cbxIncMinor.Checked;
  Increment.MinorBy := udIncMinor.Position;
  Increment.ZeroReleaseOnMinor := cbxZeroRelease2.Checked;
  Increment.IncMajor := cbxIncMajor.Checked;
  Increment.MajorBy := udIncMajor.Position;
  Increment.ZeroMinorOnMajor := cbxZeroMinor.Checked;
  Increment.ZeroReleaseOnMajor := cbxZeroRelease.Checked;

  var Skipped       := '';
  for Project in GetValidApplyProjects( ) do
    // Each configuration goes up from its own numbers, not from the active configuration's.
    if GetProjectVersion( Project ).Valid and
      not IncrementProjectVersion( Project, Increment, cbxApplyToAllPlatforms.Checked ) then
      Skipped       := Skipped + #13#10 + '    ' + ExtractFileName( Project.FileName );
  ApplyFinished;
  if ( Skipped <> '' ) then
    MessageDlg( 'These projects were left unchanged, because the increment would take a version part past ' +
      '65535:' + Skipped, mtWarning, [ mbOK ], 0 );
end;

procedure TFormProjectSettingsSetVersioninfo.cbxApplyToSelectedOnlyClick( Sender: TObject );
var
  ApplyStr          : string;
begin
  if cbxApplyToSelectedOnly.Checked then
    ApplyStr        := 'Apply'
  else
    ApplyStr        := 'Apply to all';
  btnApplyProductVersion.Caption := ApplyStr;
  btnApplyFileVersion.Caption := ApplyStr;
  btnApplyProductName.Caption := ApplyStr;
  btnApplyCompanyName.Caption := ApplyStr;
  btnApplyLegalCopyright.Caption := ApplyStr;
  btnApplyLegalTrademarks.Caption := ApplyStr;
  btnApplyFileDescription.Caption := ApplyStr;
  btnApplyInternalName.Caption := ApplyStr;
  btnApplyComments.Caption := ApplyStr;
  //btnApplyOriginalFilename.Caption := do not change;
  if cbxApplyToSelectedOnly.Checked then
    btnApplyAutoSetOriginalFilename.Caption := 'Auto set'
  else
    btnApplyAutoSetOriginalFilename.Caption := 'Auto set to all';

  btnApplyBuild.Caption := ApplyStr;
  btnApplyMainIcon.Caption := ApplyStr;

  lvwProjects.Checkboxes := cbxApplyToSelectedOnly.Checked;
end;

procedure TFormProjectSettingsSetVersioninfo.cbxIncReleaseClick( Sender: TObject );
begin
  UpdateIncrementControls;
end;

procedure TFormProjectSettingsSetVersioninfo.cbxIncBuildClick( Sender: TObject );
begin
  UpdateIncrementControls;
end;

end.

