{******************************************************************************}
{*                                                                            *}
{* DDevExtensions                                                             *}
{*                                                                            *}
{* (C) 2006-2024 Andreas Hausladen                                            *}
{* (C) 2026 Ian Branch                                                        *}
{*                                                                            *}
{******************************************************************************}

unit CodeQualityAnalyzer;

/// <summary>
/// DDevExtensions plugin that lexes Pascal sources and detects common code-quality issues —
/// magic numbers, hardcoded strings, commented-out code, suspicious exception handlers, and
/// constructor calls without matching try/finally protection. Results are surfaced via a
/// dedicated form and persisted via <see cref="TPluginConfig"/>.
/// </summary>

{$I ..\DelphiExtension.inc}

interface

uses
  System.SysUtils, System.Classes, Vcl.Menus, ToolsAPI, PluginConfig, FrmTreePages,
  System.Generics.Collections, CodeQualityCore;

type
  /// <summary>
  /// Plugin host integrating the Code Quality Analyser into the DDevExtensions menu and storing
  /// its persistent configuration. Provides the static <see cref="AnalyzeUnit"/> entry point.
  /// </summary>
  TCodeQualityAnalyzerPlugin = class( TPluginConfig )
  private
    /// <summary>Menu item added to the DDevExtensions submenu.</summary>
    FMenuItem: TMenuItem;
    /// <summary>Master enable flag for the plugin.</summary>
    FEnabled: Boolean;

    // Magic Numbers
    /// <summary>Whether magic-number detection is active.</summary>
    FCheckMagicNumbers: Boolean;
    /// <summary>Comma-separated list of literal values exempt from the magic-number check.</summary>
    FMagicNumberWhitelist: string;
    /// <summary>When set, numeric literals used as array indices are exempt.</summary>
    FAllowMagicInArrayIndex: Boolean;

    // Hardcoded Strings
    /// <summary>Whether hardcoded-string detection is active.</summary>
    FCheckHardcodedStrings: Boolean;
    /// <summary>Minimum string length that triggers a finding.</summary>
    FMinStringLength: Integer;
    /// <summary>When set, format strings (containing <c>%s</c>, <c>%d</c>, ...) are exempt.</summary>
    FExcludeFormatStrings: Boolean;
    /// <summary>When set, strings containing SQL keywords are exempt.</summary>
    FExcludeSQLKeywords: Boolean;

    // Commented-Out Code
    /// <summary>Whether commented-out-code detection is active.</summary>
    FCheckCommentedCode: Boolean;
    /// <summary>Heuristic score threshold above which a comment is reported.</summary>
    FCommentCodeThreshold: Integer;

    // Exception Handling
    /// <summary>Whether empty-except detection is active.</summary>
    FCheckEmptyExcept: Boolean;
    /// <summary>Whether catch-all-exception detection is active.</summary>
    FCheckCatchAllException: Boolean;

    // Memory Management
    /// <summary>Whether constructor-without-try/finally detection is active.</summary>
    FCheckMissingTryFinally: Boolean;
    /// <summary>Whether memory-leak detection is active (reserved).</summary>
    FCheckMemoryLeaks: Boolean;
    /// <summary>Comma-separated patterns excluded from the memory-leak check.</summary>
    FMemoryLeakIgnorePatterns: string;

    /// <summary>Menu OnClick handler that launches the analyser form.</summary>
    /// <param name="Sender">The menu item clicked.</param>
    procedure MenuItemClick( Sender: TObject );
  protected
    /// <summary>Returns the option page representing this plugin in the IDE options dialog.</summary>
    /// <returns>A new page for the options dialog, which owns it.</returns>
    function GetOptionPages: TTreePage; override;
    /// <summary>Initialises configuration to its built-in defaults.</summary>
    procedure Init; override;
  public
    /// <summary>Creates the plugin and registers its menu item.</summary>
    constructor Create;
    /// <summary>Removes the menu item and releases the plugin.</summary>
    destructor Destroy; override;

    /// <summary>
    /// Tokenises <paramref name="Source"/> with the Delphi lexer and returns every issue detected
    /// according to the configuration in <paramref name="Plugin"/>.
    /// </summary>
    /// <param name="Source">UTF-8 source text to analyse.</param>
    /// <param name="FileName">Absolute path of the source file (used for report metadata).</param>
    /// <param name="Plugin">Configuration container that controls which checks run.</param>
    /// <returns>Array of <see cref="TCodeQualityIssue"/> values; empty when no issues are found.</returns>
    class function AnalyzeUnit( const Source: UTF8String; const FileName: string;
      Plugin: TCodeQualityAnalyzerPlugin ): TArray<TCodeQualityIssue>;

    /// <summary>Splits <see cref="MagicNumberWhitelist"/> into its individual values.</summary>
    /// <returns>The comma-separated values, each trimmed.</returns>
    function GetMagicNumberWhitelistArray: TArray<string>;
    /// <summary>Splits <see cref="MemoryLeakIgnorePatterns"/> into its individual values.</summary>
    /// <returns>The comma-separated patterns, each trimmed.</returns>
    function GetMemoryLeakIgnorePatternsArray: TArray<string>;
  published
    /// <summary>Persisted master enable flag.</summary>
    property Enabled: Boolean read FEnabled write FEnabled;

    /// <summary>Persisted state of the magic-number check.</summary>
    property CheckMagicNumbers: Boolean read FCheckMagicNumbers write FCheckMagicNumbers;
    /// <summary>Persisted comma-separated whitelist of allowed literals.</summary>
    property MagicNumberWhitelist: string read FMagicNumberWhitelist write FMagicNumberWhitelist;
    /// <summary>Persisted toggle exempting array-index literals.</summary>
    property AllowMagicInArrayIndex: Boolean read FAllowMagicInArrayIndex write FAllowMagicInArrayIndex;

    /// <summary>Persisted state of the hardcoded-string check.</summary>
    property CheckHardcodedStrings: Boolean read FCheckHardcodedStrings write FCheckHardcodedStrings;
    /// <summary>Persisted minimum reportable string length.</summary>
    property MinStringLength: Integer read FMinStringLength write FMinStringLength;
    /// <summary>Persisted toggle exempting format strings.</summary>
    property ExcludeFormatStrings: Boolean read FExcludeFormatStrings write FExcludeFormatStrings;
    /// <summary>Persisted toggle exempting strings containing SQL keywords.</summary>
    property ExcludeSQLKeywords: Boolean read FExcludeSQLKeywords write FExcludeSQLKeywords;

    /// <summary>Persisted state of the commented-out-code check.</summary>
    property CheckCommentedCode: Boolean read FCheckCommentedCode write FCheckCommentedCode;
    /// <summary>Persisted heuristic threshold for commented-out-code detection.</summary>
    property CommentCodeThreshold: Integer read FCommentCodeThreshold write FCommentCodeThreshold;

    /// <summary>Persisted state of the empty-except check.</summary>
    property CheckEmptyExcept: Boolean read FCheckEmptyExcept write FCheckEmptyExcept;
    /// <summary>Persisted state of the catch-all-exception check.</summary>
    property CheckCatchAllException: Boolean read FCheckCatchAllException write FCheckCatchAllException;

    /// <summary>Persisted state of the missing-try/finally check.</summary>
    property CheckMissingTryFinally: Boolean read FCheckMissingTryFinally write FCheckMissingTryFinally;
    /// <summary>Persisted state of the memory-leak check.</summary>
    property CheckMemoryLeaks: Boolean read FCheckMemoryLeaks write FCheckMemoryLeaks;
    /// <summary>Persisted comma-separated patterns excluded from memory-leak detection.</summary>
    property MemoryLeakIgnorePatterns: string read FMemoryLeakIgnorePatterns write FMemoryLeakIgnorePatterns;
  end;

var
  /// <summary>Singleton plugin instance accessed by the result form and option page.</summary>
  CodeQualityAnalyzerPlugin: TCodeQualityAnalyzerPlugin;

/// <summary>
/// Plugin lifecycle entry point — creates or releases <see cref="CodeQualityAnalyzerPlugin"/>.
/// </summary>
/// <param name="Unload"><c>True</c> to release the plugin, <c>False</c> to create it.</param>
procedure InitPlugin( Unload: Boolean );

implementation

uses
  Winapi.Windows, Vcl.Forms, Vcl.Dialogs, Main, IDENotifiers, ToolsAPIHelpers,
  FrmCodeQualityAnalyzer, FrmeOptionPageCodeQuality;

procedure InitPlugin( Unload: Boolean );
begin
  if not Unload then
    CodeQualityAnalyzerPlugin := TCodeQualityAnalyzerPlugin.Create
  else
  begin
    { Close the form first: it is modeless and owned by the IDE's Application, so it would
      otherwise outlive the code that implements it. }
    TFormCodeQualityAnalyzer.CloseInstance;
    FreeAndNil( CodeQualityAnalyzerPlugin );
  end;
end;

{ TCodeQualityAnalyzerPlugin }

constructor TCodeQualityAnalyzerPlugin.Create;
begin
  inherited Create( AppDataDirectory + '\CodeQualityAnalyzer.xml', 'CodeQualityAnalyzer' );

  // Add menu item under DDevExtensions submenu
  if DDevExtensionsMenu <> nil then
  begin
    FMenuItem       := TMenuItem.Create( DDevExtensionsMenu );
    FMenuItem.Caption := 'Code &Quality Analyser...';
    FMenuItem.OnClick := MenuItemClick;
    DDevExtensionsMenu.Add( FMenuItem );
  end;
end;

destructor TCodeQualityAnalyzerPlugin.Destroy;
begin
  FreeAndNil( FMenuItem );
  inherited Destroy;
end;

function TCodeQualityAnalyzerPlugin.GetOptionPages: TTreePage;
begin
  Result            := TTreePage.Create( 'Code Quality Analyser', TFrameOptionPageCodeQuality, Self );
end;

procedure TCodeQualityAnalyzerPlugin.Init;
begin
  inherited Init;

  FEnabled          := True;

  // Magic Numbers - defaults
  FCheckMagicNumbers := True;
  FMagicNumberWhitelist := '0,1,-1,2,10,100,1000';
  FAllowMagicInArrayIndex := True;

  // Hardcoded Strings - defaults
  FCheckHardcodedStrings := True;
  FMinStringLength  := 3;
  FExcludeFormatStrings := True;
  FExcludeSQLKeywords := True;

  // Commented-Out Code - defaults
  FCheckCommentedCode := True;
  FCommentCodeThreshold := 3;

  // Exception Handling - defaults
  FCheckEmptyExcept := True;
  FCheckCatchAllException := True;

  // Memory Management - defaults
  FCheckMissingTryFinally := True;
  // Leak detection is not yet implemented; default off so persisted settings do
  // not imply a check is running.
  FCheckMemoryLeaks := False;
  FMemoryLeakIgnorePatterns := '';
end;

procedure TCodeQualityAnalyzerPlugin.MenuItemClick( Sender: TObject );
begin
  if not Enabled then
  begin
    ShowMessage( 'Code Quality Analyser is disabled. Enable it in DDevExtensions options.' );
    Exit;
  end;

  TFormCodeQualityAnalyzer.Execute;
end;

function TCodeQualityAnalyzerPlugin.GetMagicNumberWhitelistArray: TArray<string>;
var
  SL                : TStringList;
  I                 : Integer;
begin
  SL                := TStringList.Create;
  try
    SL.Delimiter    := ',';
    SL.StrictDelimiter := True;
    SL.DelimitedText := FMagicNumberWhitelist;

    SetLength( Result, SL.Count );
    for I := 0 to SL.Count - 1 do
      Result[ I ]   := Trim( SL[ I ] );
  finally
    SL.Free;
  end;
end;

function TCodeQualityAnalyzerPlugin.GetMemoryLeakIgnorePatternsArray: TArray<string>;
var
  SL                : TStringList;
  I                 : Integer;
begin
  SL                := TStringList.Create;
  try
    SL.Delimiter    := ',';
    SL.StrictDelimiter := True;
    SL.DelimitedText := FMemoryLeakIgnorePatterns;

    SetLength( Result, SL.Count );
    for I := 0 to SL.Count - 1 do
      Result[ I ]   := Trim( SL[ I ] );
  finally
    SL.Free;
  end;
end;

class function TCodeQualityAnalyzerPlugin.AnalyzeUnit( const Source: UTF8String;
  const FileName: string; Plugin: TCodeQualityAnalyzerPlugin ): TArray<TCodeQualityIssue>;
begin
  if Plugin = nil then
    Exit( nil );

  var Options       := Default( TCodeQualityOptions );
  Options.CheckMagicNumbers := Plugin.CheckMagicNumbers;
  Options.MagicNumberWhitelist := Plugin.GetMagicNumberWhitelistArray;
  Options.AllowMagicInArrayIndex := Plugin.AllowMagicInArrayIndex;
  Options.CheckHardcodedStrings := Plugin.CheckHardcodedStrings;
  Options.MinStringLength := Plugin.MinStringLength;
  Options.ExcludeFormatStrings := Plugin.ExcludeFormatStrings;
  Options.ExcludeSQLKeywords := Plugin.ExcludeSQLKeywords;
  Options.CheckCommentedCode := Plugin.CheckCommentedCode;
  Options.CommentCodeThreshold := Plugin.CommentCodeThreshold;
  Options.CheckEmptyExcept := Plugin.CheckEmptyExcept;
  Options.CheckCatchAllException := Plugin.CheckCatchAllException;
  Options.CheckMissingTryFinally := Plugin.CheckMissingTryFinally;
  Result            := AnalyzeCodeQuality( Source, FileName, Options );
end;

end.

