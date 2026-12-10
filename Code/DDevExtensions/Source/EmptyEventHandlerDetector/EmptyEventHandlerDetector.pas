{******************************************************************************}
{*                                                                            *}
{* DDevExtensions                                                             *}
{*                                                                            *}
{* (C) 2006-2024 Andreas Hausladen                                            *}
{* (C) 2026 Ian Branch                                                        *}
{*                                                                            *}
{******************************************************************************}

unit EmptyEventHandlerDetector;

/// <summary>
/// DDevExtensions plugin that scans Pascal sources for VCL/FMX event-handler methods whose body
/// contains only <c>begin..end</c> with no real statements. Such handlers are typically left over
/// from form designer experiments and clutter the codebase.
/// </summary>

{$I ..\DelphiExtension.inc}

interface

uses
  System.SysUtils, System.Classes, Vcl.Menus, ToolsAPI, PluginConfig, FrmTreePages,
  FrmeOptionPageEmptyHandler, EmptyEventHandlerCore;

type
  /// <summary>Description of one empty event handler discovered during analysis ( declared in EmptyEventHandlerCore ).</summary>
  TEmptyHandlerInfo = EmptyEventHandlerCore.TEmptyHandlerInfo;

  /// <summary>
  /// Plugin host for the Empty Event Handler Detector. Adds a menu item to DDevExtensions and
  /// exposes the static <see cref="AnalyzeUnit"/> entry point used by the result form.
  /// </summary>
  TEmptyEventHandlerDetectorPlugin = class( TPluginConfig )
  private
    /// <summary>Menu item added to the DDevExtensions submenu.</summary>
    FMenuItem: TMenuItem;
    /// <summary>Master enable flag for the plugin.</summary>
    FEnabled: Boolean;
    /// <summary>Menu OnClick handler that opens the result form.</summary>
    /// <param name="Sender">The object that raised the event.</param>
    procedure MenuItemClick( Sender: TObject );
  protected
    /// <summary>Returns the option page used in the IDE options dialog.</summary>
    /// <returns>The page shown under this plugin in the DDevExtensions options.</returns>
    function GetOptionPages: TTreePage; override;
    /// <summary>Initialises configuration to its built-in defaults.</summary>
    procedure Init; override;
  public
    /// <summary>Creates the plugin and registers its menu item.</summary>
    constructor Create;
    /// <summary>Removes the menu item and releases the plugin.</summary>
    destructor Destroy; override;

    /// <summary>
    /// Lexes <paramref name="Source"/> looking for routines whose name matches a VCL/FMX event
    /// suffix (<c>Click</c>, <c>Change</c>, <c>Create</c>, ...) and whose body contains no real
    /// statements.
    /// </summary>
    /// <param name="Source">UTF-8 source text.</param>
    /// <param name="FileName">Absolute path of the source file (used for report metadata).</param>
    /// <returns>Array of <see cref="TEmptyHandlerInfo"/> values; empty when none are found.</returns>
    class function AnalyzeUnit( const Source: UTF8String; const FileName: string ): TArray<TEmptyHandlerInfo>;
  published
    /// <summary>Persisted master enable flag.</summary>
    property Enabled: Boolean read FEnabled write FEnabled;
  end;

var
  /// <summary>Singleton plugin instance.</summary>
  EmptyEventHandlerDetectorPlugin: TEmptyEventHandlerDetectorPlugin;

/// <summary>
/// Plugin lifecycle entry point — creates or releases <see cref="EmptyEventHandlerDetectorPlugin"/>.
/// </summary>
/// <param name="Unload"><c>True</c> to release the plugin, <c>False</c> to create it.</param>
procedure InitPlugin( Unload: Boolean );

implementation

uses
  Winapi.Windows, Vcl.Forms, Vcl.Dialogs, System.Generics.Collections, Main, IDENotifiers,
  ToolsAPIHelpers, FrmEmptyEventHandlerDetector;

procedure InitPlugin( Unload: Boolean );
begin
  if not Unload then
    EmptyEventHandlerDetectorPlugin := TEmptyEventHandlerDetectorPlugin.Create
  else
  begin
    // Close the form first: it is owned by the IDE's Application and would otherwise outlive the
    // plugin (and, on package unload, its own code).
    TFormEmptyEventHandlerDetector.CloseInstance;
    FreeAndNil( EmptyEventHandlerDetectorPlugin );
  end;
end;

{ TEmptyEventHandlerDetectorPlugin }

constructor TEmptyEventHandlerDetectorPlugin.Create;
begin
  inherited Create( AppDataDirectory + '\EmptyEventHandlerDetector.xml', 'EmptyEventHandlerDetector' );

  // Add menu item under DDevExtensions submenu
  if DDevExtensionsMenu <> nil then
  begin
    FMenuItem       := TMenuItem.Create( DDevExtensionsMenu );
    FMenuItem.Caption := 'Empty Event &Handler Detector...';
    FMenuItem.OnClick := MenuItemClick;
    DDevExtensionsMenu.Add( FMenuItem );
  end;
end;

destructor TEmptyEventHandlerDetectorPlugin.Destroy;
begin
  FreeAndNil( FMenuItem );
  inherited Destroy;
end;

function TEmptyEventHandlerDetectorPlugin.GetOptionPages: TTreePage;
begin
  Result            := TTreePage.Create( 'Empty Event Handler', TFrameOptionPageEmptyHandler, Self );
end;

procedure TEmptyEventHandlerDetectorPlugin.Init;
begin
  inherited Init;
  FEnabled          := True;
end;

procedure TEmptyEventHandlerDetectorPlugin.MenuItemClick( Sender: TObject );
begin
  if not Enabled then
  begin
    ShowMessage( 'Empty Event Handler Detector is disabled. Enable it in DDevExtensions options.' );
    Exit;
  end;

  TFormEmptyEventHandlerDetector.Execute;
end;

class function TEmptyEventHandlerDetectorPlugin.AnalyzeUnit( const Source: UTF8String;
  const FileName: string ): TArray<TEmptyHandlerInfo>;
begin
  Result            := TEmptyHandlerAnalyzer.AnalyzeUnit( Source, FileName );
end;

end.
