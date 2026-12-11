{******************************************************************************}
{*                                                                            *}
{* DDevExtensions                                                             *}
{*                                                                            *}
{* (C) 2006-2011 Andreas Hausladen                                            *}
{*                                                                            *}
{******************************************************************************}

unit CodeStyleChecker;

/// <summary>
/// DDevExtensions plugin that scans Pascal sources in the active project for naming-convention
/// violations (T/I/F/E/P prefixes, parameter and variable prefix rules, missing unit-scope prefixes)
/// and a configurable set of anti-patterns (empty finally, nested with, deep nesting, long methods,
/// long parameter lists). Reports violations through a dockable results form.
/// </summary>

{$I ..\DelphiExtension.inc}

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Generics.Collections, Vcl.Menus, System.Variants,
  ToolsAPI, FrmTreePages, PluginConfig, Main, CodeStyleCore;

type
  /// <summary>One style or anti-pattern violation ( declared in <c>CodeStyleCore</c> ).</summary>
  TStyleViolation = CodeStyleCore.TStyleViolation;
  /// <summary>A type-to-prefix rule ( declared in <c>CodeStyleCore</c> ).</summary>
  TTypePrefixRule = CodeStyleCore.TTypePrefixRule;

  /// <summary>
  /// Built-in style rule describing one naming-convention check (e.g. types must start with T).
  /// </summary>
  TStyleRule = class
  public
    /// <summary>Short identifier of the rule.</summary>
    Name: string;
    /// <summary>Human-readable description shown to the user.</summary>
    Description: string;
    /// <summary>Required prefix for matching identifiers.</summary>
    Prefix: string;
    /// <summary>Construct category the rule applies to (Types, Interfaces, Fields, ...).</summary>
    AppliesTo: string;
    /// <summary>Whether this rule is currently enabled.</summary>
    Enabled: Boolean;
    /// <summary>Severity reported when the rule is violated.</summary>
    Severity: string;
  end;

  /// <summary>
  /// Engine that lexes Pascal source files and accumulates <see cref="TStyleViolation"/> entries
  /// according to the configured naming and anti-pattern rules.
  /// </summary>
  TStyleChecker = class
  private
    /// <summary>Built-in default rule set (independent of the user's prefix map).</summary>
    FRules: TObjectList<TStyleRule>;
    /// <summary>File currently being analysed; surfaced via <see cref="ProgressFileName"/>.</summary>
    FProgressFileName: string;
    /// <summary>Populates <see cref="FRules"/> with the standard naming-convention rules.</summary>
    procedure InitDefaultRules;
  public
    /// <summary>Creates the checker and initialises the default rule set.</summary>
    constructor Create;
    /// <summary>Releases the internal rule list.</summary>
    destructor Destroy; override;
    /// <summary>
    /// Analyses a single Pascal unit and returns all violations encountered.  An open unit is read
    /// from its editor buffer, so unsaved changes count and lines match the buffer; any other from disk.
    /// </summary>
    /// <param name="FileName">Absolute path of the source file.</param>
    /// <param name="Violations">Receives the array of detected violations.</param>
    /// <returns><c>True</c> when the file was readable and processed.</returns>
    function CheckFile( const FileName: string; out Violations: TArray<TStyleViolation> ): Boolean;
    /// <summary>
    /// Iterates every <c>.pas</c> module in the supplied IDE project and aggregates the violations.
    /// </summary>
    /// <param name="Project">Active OTA project to scan.</param>
    /// <param name="AllViolations">Receives the combined violation list.</param>
    /// <param name="OnProgress">Optional callback invoked between files (use <see cref="ProgressFileName"/>).</param>
    /// <returns><c>True</c> when scanning completed.</returns>
    function CheckProject( const Project: IOTAProject; out AllViolations: TArray<TStyleViolation>;
      OnProgress: TNotifyEvent ): Boolean;
    /// <summary>Built-in style rules.</summary>
    property Rules: TObjectList<TStyleRule> read FRules;
    /// <summary>Name of the file currently being analysed (for progress reporting).</summary>
    property ProgressFileName: string read FProgressFileName;
  end;

  /// <summary>
  /// Plugin host integrating the Code Style Checker into the DDevExtensions menu and persisting
  /// its configuration via <see cref="TPluginConfig"/>.
  /// </summary>
  TCodeStyleCheckerPlugin = class( TPluginConfig )
  private
    /// <summary>Master enable flag for the entire plugin.</summary>
    FEnabled: Boolean;
    /// <summary>Whether type-name (T) prefix checks are active.</summary>
    FCheckTypes: Boolean;
    /// <summary>Whether interface-name (I) prefix checks are active.</summary>
    FCheckInterfaces: Boolean;
    /// <summary>Whether class field (F) prefix checks are active.</summary>
    FCheckFields: Boolean;
    /// <summary>Whether exception-class (E) prefix checks are active.</summary>
    FCheckExceptions: Boolean;
    /// <summary>Whether pointer-type (P) prefix checks are active.</summary>
    FCheckPointers: Boolean;
    /// <summary>Whether parameter-name (A) prefix checks are active.</summary>
    FCheckParameters: Boolean;
    /// <summary>Whether variable-prefix rules from the type-prefix map are applied.</summary>
    FCheckVariablePrefixes: Boolean;
    /// <summary>Whether identifiers in the uses clause are required to use the unit-scope prefix.</summary>
    FCheckUnitScopeNames: Boolean;
    /// <summary>User-defined type-prefix rules used for variable and field checks.</summary>
    FTypePrefixRules: TArray<TTypePrefixRule>;
    /// <summary>Menu item added to the DDevExtensions submenu.</summary>
    FMenuItem: TMenuItem;
    // Anti-pattern detection options
    /// <summary>Master enable flag for anti-pattern detection.</summary>
    FCheckAntiPatterns: Boolean;
    /// <summary>Detect <c>finally</c> blocks containing no statements.</summary>
    FCheckEmptyFinally: Boolean;
    /// <summary>Detect <c>with</c> statements nested within other <c>with</c> blocks.</summary>
    FCheckNestedWith: Boolean;
    /// <summary>Detect control-flow nesting beyond <see cref="FMaxNestingDepth"/>.</summary>
    FCheckDeepNesting: Boolean;
    /// <summary>Detect methods exceeding <see cref="FMaxMethodLines"/> lines.</summary>
    FCheckLongMethods: Boolean;
    /// <summary>Detect parameter lists longer than <see cref="FMaxParameters"/>.</summary>
    FCheckLongParamLists: Boolean;
    /// <summary>Threshold used by the deep-nesting check.</summary>
    FMaxNestingDepth: Integer;
    /// <summary>Threshold used by the long-method check.</summary>
    FMaxMethodLines: Integer;
    /// <summary>Threshold used by the long-parameter-list check.</summary>
    FMaxParameters: Integer;
    /// <summary>Menu OnClick handler that opens the checker form.</summary>
    /// <param name="Sender">The menu item clicked.</param>
    procedure MenuItemClick( Sender: TObject );
    /// <summary>Serialises the type-prefix rules to a single delimited string for persistence.</summary>
    /// <returns>TypePattern|Prefix|Enabled entries separated by ";", Enabled as 1 or 0.</returns>
    function GetTypePrefixRulesAsString: string;
    /// <summary>Restores the type-prefix rules from the delimited string written by the getter.</summary>
    /// <param name="Value">The persisted text: TypePattern|Prefix|Enabled entries separated by ";"; empty restores the built-in defaults.</param>
    procedure SetTypePrefixRulesFromString( const Value: string );
  protected
    /// <summary>Returns the option page used in the DDevExtensions options dialog.</summary>
    /// <returns>A new page for the options dialog, which owns it.</returns>
    function GetOptionPages: TTreePage; override;
    /// <summary>Initialises configuration to its built-in defaults.</summary>
    procedure Init; override;
  public
    /// <summary>Creates the plugin, loads its configuration, and registers the menu item.</summary>
    constructor Create;
    /// <summary>Removes the menu item and releases the plugin.</summary>
    destructor Destroy; override;
    /// <summary>Opens the Code Style Checker results form.</summary>
    procedure ShowChecker;
    /// <summary>
    /// Resets <see cref="TypePrefixRules"/> to the built-in defaults (s/i/l/r/f/v/c/r and array variants).
    /// </summary>
    procedure InitDefaultTypePrefixRules;
    /// <summary>The built-in type-prefix rules, without changing the plugin's own.</summary>
    /// <returns>The default rules, all enabled.</returns>
    class function DefaultTypePrefixRules: TArray<TTypePrefixRule>;
    /// <summary>User-defined type-prefix rules consulted when checking variables and fields.</summary>
    property TypePrefixRules: TArray<TTypePrefixRule> read FTypePrefixRules write FTypePrefixRules;
  published
    /// <summary>Master enable flag persisted in the configuration file.</summary>
    property Enabled: Boolean read FEnabled write FEnabled;
    /// <summary>Persisted state of the type-prefix check.</summary>
    property CheckTypes: Boolean read FCheckTypes write FCheckTypes;
    /// <summary>Persisted state of the interface-prefix check.</summary>
    property CheckInterfaces: Boolean read FCheckInterfaces write FCheckInterfaces;
    /// <summary>Persisted state of the field-prefix check.</summary>
    property CheckFields: Boolean read FCheckFields write FCheckFields;
    /// <summary>Persisted state of the exception-prefix check.</summary>
    property CheckExceptions: Boolean read FCheckExceptions write FCheckExceptions;
    /// <summary>Persisted state of the pointer-prefix check.</summary>
    property CheckPointers: Boolean read FCheckPointers write FCheckPointers;
    /// <summary>Persisted state of the parameter-prefix check.</summary>
    property CheckParameters: Boolean read FCheckParameters write FCheckParameters;
    /// <summary>Persisted state of the variable-prefix check.</summary>
    property CheckVariablePrefixes: Boolean read FCheckVariablePrefixes write FCheckVariablePrefixes;
    /// <summary>Persisted state of the unit-scope check.</summary>
    property CheckUnitScopeNames: Boolean read FCheckUnitScopeNames write FCheckUnitScopeNames;
    /// <summary>Serialised representation of <see cref="TypePrefixRules"/> for persistence.</summary>
    property TypePrefixRulesData: string read GetTypePrefixRulesAsString write SetTypePrefixRulesFromString;
    // Anti-pattern detection options
    /// <summary>Persisted master enable for anti-pattern detection.</summary>
    property CheckAntiPatterns: Boolean read FCheckAntiPatterns write FCheckAntiPatterns;
    /// <summary>Persisted state of the empty-finally check.</summary>
    property CheckEmptyFinally: Boolean read FCheckEmptyFinally write FCheckEmptyFinally;
    /// <summary>Persisted state of the nested-with check.</summary>
    property CheckNestedWith: Boolean read FCheckNestedWith write FCheckNestedWith;
    /// <summary>Persisted state of the deep-nesting check.</summary>
    property CheckDeepNesting: Boolean read FCheckDeepNesting write FCheckDeepNesting;
    /// <summary>Persisted state of the long-method check.</summary>
    property CheckLongMethods: Boolean read FCheckLongMethods write FCheckLongMethods;
    /// <summary>Persisted state of the long-parameter-list check.</summary>
    property CheckLongParamLists: Boolean read FCheckLongParamLists write FCheckLongParamLists;
    /// <summary>Persisted maximum control-flow nesting depth.</summary>
    property MaxNestingDepth: Integer read FMaxNestingDepth write FMaxNestingDepth;
    /// <summary>Persisted maximum method length, in lines.</summary>
    property MaxMethodLines: Integer read FMaxMethodLines write FMaxMethodLines;
    /// <summary>Persisted maximum number of parameters per method.</summary>
    property MaxParameters: Integer read FMaxParameters write FMaxParameters;
  end;

/// <summary>
/// Plugin lifecycle entry point — creates or releases <see cref="CodeStyleCheckerPlugin"/>.
/// </summary>
/// <param name="Unload"><c>True</c> to release the plugin, <c>False</c> to create it.</param>
procedure InitPlugin( Unload: Boolean );

var
  /// <summary>Singleton plugin instance accessed from elsewhere in the package.</summary>
  CodeStyleCheckerPlugin: TCodeStyleCheckerPlugin;

implementation

uses
  Vcl.Forms, Vcl.Controls, System.StrUtils, ToolsAPIHelpers, AppConsts, IdeUnitSource,
  FrmCodeStyleChecker, FrmeOptionPageCodeStyle;

{ TStyleChecker }

constructor TStyleChecker.Create;
begin

  inherited Create;
  FRules            := TObjectList<TStyleRule>.Create( True );
  InitDefaultRules;

end;

destructor TStyleChecker.Destroy;
begin

  FRules.Free;
  inherited Destroy;

end;

procedure TStyleChecker.InitDefaultRules;
var
  Rule              : TStyleRule;
begin

  FRules.Clear;

  // Type names must start with T
  Rule              := TStyleRule.Create;
  Rule.Name         := 'TypePrefix';
  Rule.Description  := 'Type names should start with T';
  Rule.Prefix       := 'T';
  Rule.AppliesTo    := 'Types';
  Rule.Enabled      := True;
  Rule.Severity     := 'Warning';
  FRules.Add( Rule );

  // Interface names must start with I
  Rule              := TStyleRule.Create;
  Rule.Name         := 'InterfacePrefix';
  Rule.Description  := 'Interface names should start with I';
  Rule.Prefix       := 'I';
  Rule.AppliesTo    := 'Interfaces';
  Rule.Enabled      := True;
  Rule.Severity     := 'Warning';
  FRules.Add( Rule );

  // Field names must start with F
  Rule              := TStyleRule.Create;
  Rule.Name         := 'FieldPrefix';
  Rule.Description  := 'Field names should start with F';
  Rule.Prefix       := 'F';
  Rule.AppliesTo    := 'Fields';
  Rule.Enabled      := True;
  Rule.Severity     := 'Warning';
  FRules.Add( Rule );

  // Exception types must start with E
  Rule              := TStyleRule.Create;
  Rule.Name         := 'ExceptionPrefix';
  Rule.Description  := 'Exception type names should start with E';
  Rule.Prefix       := 'E';
  Rule.AppliesTo    := 'Exceptions';
  Rule.Enabled      := True;
  Rule.Severity     := 'Warning';
  FRules.Add( Rule );

  // Pointer types must start with P
  Rule              := TStyleRule.Create;
  Rule.Name         := 'PointerPrefix';
  Rule.Description  := 'Pointer type names should start with P';
  Rule.Prefix       := 'P';
  Rule.AppliesTo    := 'Pointers';
  Rule.Enabled      := True;
  Rule.Severity     := 'Info';
  FRules.Add( Rule );

  // Parameter names should start with A
  Rule              := TStyleRule.Create;
  Rule.Name         := 'ParameterPrefix';
  Rule.Description  := 'Parameter names should start with A';
  Rule.Prefix       := 'A';
  Rule.AppliesTo    := 'Parameters';
  Rule.Enabled      := False; // Off by default - not universally followed
  Rule.Severity     := 'Info';
  FRules.Add( Rule );

end;

function TStyleChecker.CheckFile( const FileName: string;
  out Violations: TArray<TStyleViolation> ): Boolean;
var
  Content           : UTF8String;
  Options           : TStyleCheckOptions;
begin

  Result            := False;
  SetLength( Violations, 0 );

  Options           := TStyleCheckOptions.Defaults;
  if CodeStyleCheckerPlugin <> nil then
  begin
    Options.CheckTypes := CodeStyleCheckerPlugin.CheckTypes;
    Options.CheckInterfaces := CodeStyleCheckerPlugin.CheckInterfaces;
    Options.CheckFields := CodeStyleCheckerPlugin.CheckFields;
    Options.CheckExceptions := CodeStyleCheckerPlugin.CheckExceptions;
    Options.CheckPointers := CodeStyleCheckerPlugin.CheckPointers;
    Options.CheckParameters := CodeStyleCheckerPlugin.CheckParameters;
    Options.CheckVariablePrefixes := CodeStyleCheckerPlugin.CheckVariablePrefixes;
    Options.CheckUnitScopeNames := CodeStyleCheckerPlugin.CheckUnitScopeNames;
    Options.UseTypePrefixRules := True;
    Options.TypePrefixRules := CodeStyleCheckerPlugin.TypePrefixRules;
    Options.CheckAntiPatterns := CodeStyleCheckerPlugin.CheckAntiPatterns;
    Options.CheckEmptyFinally := CodeStyleCheckerPlugin.CheckEmptyFinally;
    Options.CheckNestedWith := CodeStyleCheckerPlugin.CheckNestedWith;
    Options.CheckDeepNesting := CodeStyleCheckerPlugin.CheckDeepNesting;
    Options.CheckLongMethods := CodeStyleCheckerPlugin.CheckLongMethods;
    Options.CheckLongParamLists := CodeStyleCheckerPlugin.CheckLongParamLists;
    Options.MaxNestingDepth := CodeStyleCheckerPlugin.MaxNestingDepth;
    Options.MaxMethodLines := CodeStyleCheckerPlugin.MaxMethodLines;
    Options.MaxParameters := CodeStyleCheckerPlugin.MaxParameters;
  end;

  try
    if ( not ReadUnitSource( FileName, Content ) ) then
      Exit;
  except
    // A locked or vanished file is skipped; the caller scans the rest of the project.
    on EFOpenError do
      Exit;
  end;

  Violations        := CheckStyleSource( FileName, Content, Options );
  Result            := True;

end;

function TStyleChecker.CheckProject( const Project: IOTAProject;
  out AllViolations: TArray<TStyleViolation>; OnProgress: TNotifyEvent ): Boolean;
var
  FileName          : string;
  Violations        : TArray<TStyleViolation>;
  AllViolationList  : TList<TStyleViolation>;
  Violation         : TStyleViolation;
begin

  Result            := False;
  SetLength( AllViolations, 0 );

  if Project = nil then
    Exit;

  AllViolationList  := TList<TStyleViolation>.Create;

  try
    { The file list is taken once: the progress callback pumps messages, and the project can change
      or close meanwhile - after each pump the scan stops if it is no longer the active project. }
    var Identity    := ProjectIdentity( Project );
    for FileName in ProjectPascalFiles( Project ) do
    begin
      begin

        if Assigned( OnProgress ) then
        begin
          FProgressFileName := ExtractFileName( FileName );
          OnProgress( Self );
          CheckProjectUnchanged( Identity );
        end;

        try
          if CheckFile( FileName, Violations ) then
          begin

            for Violation in Violations do
              AllViolationList.Add( Violation );
          end;
        except
          // A unit that cannot be read ( locked, gone, not decodable ) must not abort the scan.  Anything else is a
          // fault in the checker, left for EurekaLog to report.
          on EStreamError do
            Continue;
          on EOSError do
            Continue;
          on EEncodingError do
            Continue;
        end;
      end;
    end;

    AllViolations   := AllViolationList.ToArray;
    Result          := True;
  finally
    AllViolationList.Free;
  end;

end;

{ TCodeStyleCheckerPlugin }

constructor TCodeStyleCheckerPlugin.Create;
begin

  inherited Create( AppDataDirectory + '\CodeStyleChecker.xml', 'CodeStyleChecker' );

  // Add menu item under DDevExtensions submenu
  if DDevExtensionsMenu <> nil then
  begin
    FMenuItem       := TMenuItem.Create( DDevExtensionsMenu );
    FMenuItem.Caption := 'Code &Style Checker...';
    FMenuItem.OnClick := MenuItemClick;
    DDevExtensionsMenu.Add( FMenuItem );
  end;

end;

destructor TCodeStyleCheckerPlugin.Destroy;
begin

  FreeAndNil( FMenuItem );
  inherited Destroy;

end;

procedure TCodeStyleCheckerPlugin.Init;
begin

  FEnabled          := True;
  FCheckTypes       := True;
  FCheckInterfaces  := True;
  FCheckFields      := True;
  FCheckExceptions  := True;
  FCheckPointers    := True;
  FCheckParameters  := False;
  FCheckVariablePrefixes := False; // Off by default - user must enable
  FCheckUnitScopeNames := False; // Off by default - user must enable
  InitDefaultTypePrefixRules;

  // Anti-pattern detection defaults
  FCheckAntiPatterns := False; // Off by default - user must enable
  FCheckEmptyFinally := True;
  FCheckNestedWith  := True;
  FCheckDeepNesting := True;
  FCheckLongMethods := True;
  FCheckLongParamLists := True;
  FMaxNestingDepth  := 4;
  FMaxMethodLines   := 100;
  FMaxParameters    := 6;

end;

function TCodeStyleCheckerPlugin.GetOptionPages: TTreePage;
begin

  Result            := TTreePage.Create( 'Code Style Checker', TFrameOptionPageCodeStyle, Self );

end;

procedure TCodeStyleCheckerPlugin.MenuItemClick( Sender: TObject );
begin

  ShowChecker;

end;

procedure TCodeStyleCheckerPlugin.ShowChecker;
begin

  TFormCodeStyleChecker.Execute;

end;

function TCodeStyleCheckerPlugin.GetTypePrefixRulesAsString: string;
var
  I                 : Integer;
  SB                : TStringBuilder;
begin

  // Format: TypePattern|Prefix|Enabled;TypePattern|Prefix|Enabled;...
  SB                := TStringBuilder.Create;

  try
    for I := 0 to High( FTypePrefixRules ) do
    begin
      if I > 0 then
        SB.Append( ';' );

      SB.Append( FTypePrefixRules[ I ].TypePattern );
      SB.Append( '|' );
      SB.Append( FTypePrefixRules[ I ].Prefix );
      SB.Append( '|' );
      SB.Append( IfThen( FTypePrefixRules[ I ].Enabled, '1', '0' ) );
    end;

    Result          := SB.ToString;
  finally
    SB.Free;
  end;

end;

procedure TCodeStyleCheckerPlugin.SetTypePrefixRulesFromString( const Value: string );
var
  Rules             : TArray<string>;
  Parts             : TArray<string>;
  I                 : Integer;
begin

  if Value = '' then
  begin
    InitDefaultTypePrefixRules;
    Exit;
  end;

  Rules             := Value.Split( [ ';' ] );
  SetLength( FTypePrefixRules, Length( Rules ) );

  for I := 0 to High( Rules ) do
  begin
    Parts           := Rules[ I ].Split( [ '|' ] );

    if Length( Parts ) >= 2 then
    begin
      FTypePrefixRules[ I ].TypePattern := Parts[ 0 ];
      FTypePrefixRules[ I ].Prefix := Parts[ 1 ];
      FTypePrefixRules[ I ].Enabled := ( Length( Parts ) < 3 ) or ( Parts[ 2 ] = '1' );
    end;
  end;

end;

class function TCodeStyleCheckerPlugin.DefaultTypePrefixRules: TArray<TTypePrefixRule>;
begin

  SetLength( Result, 13 );

  // Simple types
  Result[ 0 ].TypePattern := 'String';
  Result[ 0 ].Prefix := 's';
  Result[ 0 ].Enabled := True;

  Result[ 1 ].TypePattern := 'Integer';
  Result[ 1 ].Prefix := 'i';
  Result[ 1 ].Enabled := True;

  Result[ 2 ].TypePattern := 'Boolean';
  Result[ 2 ].Prefix := 'l';
  Result[ 2 ].Enabled := True;

  Result[ 3 ].TypePattern := 'Real';
  Result[ 3 ].Prefix := 'r';
  Result[ 3 ].Enabled := True;

  Result[ 4 ].TypePattern := 'Double';
  Result[ 4 ].Prefix := 'f';
  Result[ 4 ].Enabled := True;

  Result[ 5 ].TypePattern := 'Single';
  Result[ 5 ].Prefix := 'f';
  Result[ 5 ].Enabled := True;

  Result[ 6 ].TypePattern := 'Variant';
  Result[ 6 ].Prefix := 'v';
  Result[ 6 ].Enabled := True;

  Result[ 7 ].TypePattern := 'Char';
  Result[ 7 ].Prefix := 'c';
  Result[ 7 ].Enabled := True;

  Result[ 8 ].TypePattern := 'Currency';
  Result[ 8 ].Prefix := 'r';
  Result[ 8 ].Enabled := True;

  // Array types
  Result[ 9 ].TypePattern := 'array of String';
  Result[ 9 ].Prefix := 'sa';
  Result[ 9 ].Enabled := True;

  Result[ 10 ].TypePattern := 'array of Integer';
  Result[ 10 ].Prefix := 'na';
  Result[ 10 ].Enabled := True;

  Result[ 11 ].TypePattern := 'array of Double';
  Result[ 11 ].Prefix := 'na';
  Result[ 11 ].Enabled := True;

  Result[ 12 ].TypePattern := 'array of Byte';
  Result[ 12 ].Prefix := 'na';
  Result[ 12 ].Enabled := True;

end;

procedure TCodeStyleCheckerPlugin.InitDefaultTypePrefixRules;
begin

  FTypePrefixRules  := DefaultTypePrefixRules;

end;

procedure InitPlugin( Unload: Boolean );
begin

  if not Unload then
    CodeStyleCheckerPlugin := TCodeStyleCheckerPlugin.Create
  else
  begin
    { Close the form first: it is modeless and owned by the IDE's Application, so it would
      otherwise outlive the code that implements it. }
    TFormCodeStyleChecker.CloseInstance;
    FreeAndNil( CodeStyleCheckerPlugin );
  end;

end;

end.

