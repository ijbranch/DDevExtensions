{******************************************************************************}
{*                                                                            *}
{* DDevExtensions                                                             *}
{*                                                                            *}
{* (C) 2026 Ian Branch, Claude Code                                           *}
{*                                                                            *}
{******************************************************************************}

unit DfmLinkGuardCore;

/// <summary>
/// The decision behind the DFM Link Guard: given a form's <c>.dfm</c> text before and after an IDE
/// save, which links to a component of another module ( <c>DataSource = dmMain.dsCustomers</c> ) the
/// save dropped.  The IDE drops such a link, silently, when it saves a form while the other module
/// is not loaded; the next save makes the loss permanent.  Pure RTL plus the DFM parser and
/// <c>gllDfmCompare</c>, so the DUnitX suite tests it directly; <c>DfmLinkGuard</c> is the IDE side.
/// </summary>
/// <remarks>
/// Measured before it was built ( <c>Tools\DfmNoiseMeasure\Findings-2026-11-28.md</c> ): in 3,179
/// DBiWorkflow DFM commits, 26 such links were removed, 7 because their target was deleted ( a
/// deliberate edit ) and 19 lost and later restored by hand, one form's 11 bindings after a year.
/// </remarks>

interface

uses
  System.SysUtils;

type
  /// <summary>One link to another module's component that a save removed.</summary>
  TDfmLostLink = record
    /// <summary>Dotted path of the component that held the link, the root's name first ( <c>Form1.Grid1</c> ).</summary>
    Path: string;
    /// <summary>The property that held it ( <c>DataSource</c> ).</summary>
    PropName: string;
    /// <summary>The removed value, trimmed ( <c>dmMain.dsCustomers</c> ).</summary>
    Value: string;
    /// <summary>The linked module's root component name ( <c>dmMain</c> ).</summary>
    ModuleName: string;
    /// <summary>The linked component's name in that module ( <c>dsCustomers</c> ).</summary>
    ComponentName: string;
  end;

  /// <summary>Decides whether a linked component still exists, so a deliberate deletion is not reported.</summary>
  /// <param name="ModuleName">The linked module's root component name.</param>
  /// <param name="ComponentName">The component's name in that module.</param>
  /// <returns>True when the component is known to exist; False when it is gone or cannot be found.</returns>
  TDfmLinkTargetExists = reference to function( const ModuleName, ComponentName: string ): Boolean;

/// <summary>
/// Finds the links to another module's components that a save removed.  A link counts only when its
/// component is in both texts ( a deleted component takes its links with it ), its value no longer
/// appears anywhere in the new text ( a link moved to another property or component is not lost ),
/// and <paramref name="TargetExists"/> confirms the linked component still exists.
/// </summary>
/// <param name="OldText">The <c>.dfm</c> text before the save.</param>
/// <param name="NewText">The <c>.dfm</c> text after the save.</param>
/// <param name="TargetExists">Asked once per candidate; nil reports every candidate.</param>
/// <returns>The lost links in file order; empty when none.</returns>
function FindLostModuleLinks( const OldText, NewText: string; const TargetExists: TDfmLinkTargetExists ): TArray<TDfmLostLink>;

/// <summary>Returns the name of a <c>.dfm</c> text's root component ( the form or data module ).</summary>
/// <param name="DfmText">The <c>.dfm</c> text.</param>
/// <returns>The root's name; empty when it has none.</returns>
function DfmRootName( const DfmText: string ): string;

/// <summary>Whether a <c>.dfm</c> text declares a component of this name below its root, at any depth.</summary>
/// <param name="DfmText">The <c>.dfm</c> text.</param>
/// <param name="ComponentName">The name, compared case-insensitively.</param>
/// <returns>True when a component below the root has that name.</returns>
function DfmDeclaresComponent( const DfmText, ComponentName: string ): Boolean;

/// <summary>The warning written to the Messages pane for one lost link.</summary>
/// <param name="Link">The lost link.</param>
/// <returns>One line naming the component, the property, the removed value and what to do.</returns>
function FormatLostLinkMessage( const Link: TDfmLostLink ): string;

implementation

uses
  System.Generics.Collections, System.Generics.Defaults, gllDelphiDFMParser, gllDfmCompare;

/// <summary>Counts how often each trimmed raw value occurs in a component and its descendants.</summary>
/// <param name="Component">The component to walk.</param>
/// <param name="Counts">Value -> occurrences, case-insensitive; added to.</param>
procedure CountValues( Component: TDfmComponent; Counts: TDictionary<string, Integer> );
begin
  for var oProp in Component.Properties do
  begin
    var sValue      := Trim( oProp.RawValue );
    var iCount      : Integer;
    if not Counts.TryGetValue( sValue, iCount ) then iCount := 0;
    Counts.AddOrSetValue( sValue, iCount + 1 );
    // A collection's item values too, so a link moved from one item to another reads as moved, not lost.
    for var rInner in InnerAssignments( oProp.RawValue ) do
    begin
      if not Counts.TryGetValue( rInner.Value, iCount ) then iCount := 0;
      Counts.AddOrSetValue( rInner.Value, iCount + 1 );
    end;
  end;
  for var oChild in Component.Children do
    CountValues( oChild, Counts );
end;

/// <summary>Counts the values of a whole <c>.dfm</c> text.</summary>
/// <param name="DfmText">The text.</param>
/// <returns>Value -> occurrences, case-insensitive; the caller frees it.</returns>
function CountTextValues( const DfmText: string ): TDictionary<string, Integer>;
begin
  Result            := TDictionary<string, Integer>.Create( TIStringComparer.Ordinal );
  try
    var oDoc        := TDelphiDfmParser.Parse( DfmText );
    try
      CountValues( oDoc.Root, Result );
    finally
      oDoc.Free;
    end;
  except
    Result.Free;
    raise;
  end;
end;

/// <summary>Whether a component or one of its descendants has this name.</summary>
/// <param name="Component">The component whose children are searched.</param>
/// <param name="ComponentName">The name, compared case-insensitively.</param>
/// <returns>True when a descendant has that name.</returns>
function HasDescendant( Component: TDfmComponent; const ComponentName: string ): Boolean;
begin
  for var oChild in Component.Children do
    if SameText( oChild.Name, ComponentName ) or HasDescendant( oChild, ComponentName ) then Exit( True );
  Result            := False;
end;

/// <summary>A lost link from where it was and its <c>Module.Component</c> value.</summary>
/// <param name="Path">The dotted path of the component that held it.</param>
/// <param name="PropName">The property that held it; <c>Collection.Property</c> for a link inside a collection item.</param>
/// <param name="Value">The <c>Module.Component</c> value.</param>
/// <returns>The link.</returns>
function LostLink( const Path, PropName, Value: string ): TDfmLostLink;
begin
  var iDot          := Pos( '.', Value );
  Result.Path       := Path;
  Result.PropName   := PropName;
  Result.Value      := Value;
  Result.ModuleName := Copy( Value, 1, iDot - 1 );
  Result.ComponentName := Copy( Value, iDot + 1, MaxInt );
end;

/// <summary>How many <c>item</c> lines a multi-line value holds ( nested collections' items included ).</summary>
/// <param name="Value">The raw value.</param>
/// <returns>The count.</returns>
function ItemCount( const Value: string ): Integer;
begin
  Result            := 0;
  for var sLine in Value.Split( [ #13#10, #10, #13 ] ) do
    if SameText( Trim( sLine ), 'item' ) then Inc( Result );
end;

/// <summary>
/// The <c>Name = Module.Component</c> lines of a multi-line value that the new value holds fewer times: the links a
/// collection lost, which the compare sees only as one change of the whole value.
/// </summary>
/// <param name="OldValue">The value before the save.</param>
/// <param name="NewValue">The value after it; empty when the property was removed.</param>
/// <returns>Each lost line as property name and value.</returns>
function LostInnerLinks( const OldValue, NewValue: string ): TArray<TPair<string, string>>;
begin
  Result            := nil;
  var dNew          := TDictionary<string, Integer>.Create( TIStringComparer.Ordinal );
  try
    for var rPair in InnerAssignments( NewValue ) do
    begin
      var sKey      := rPair.Key + '=' + rPair.Value;
      var iCount    : Integer;
      if not dNew.TryGetValue( sKey, iCount ) then iCount := 0;
      dNew.AddOrSetValue( sKey, iCount + 1 );
    end;
    for var rPair in InnerAssignments( OldValue ) do
    begin
      if not IsOtherModuleReference( rPair.Value ) then Continue;
      var sKey      := rPair.Key + '=' + rPair.Value;
      var iCount    : Integer;
      if dNew.TryGetValue( sKey, iCount ) and ( iCount > 0 ) then
      begin
        dNew[ sKey ] := iCount - 1;
        Continue;
      end;
      Result        := Result + [ rPair ];
    end;
  finally
    dNew.Free;
  end;
end;

function FindLostModuleLinks( const OldText, NewText: string; const TargetExists: TDfmLinkTargetExists ): TArray<TDfmLostLink>;
begin
  Result            := nil;
  var aChanges      := CompareDfmText( OldText, NewText );

  // Candidates: a removed Module.Component property of a component still present ( a component removed whole is
  // one ncComponent change, so its links never get here ), and each Name = Module.Component line a collection or
  // other multi-line value lost while keeping its items.
  var aCandidates   : TArray<TDfmLostLink> := nil;
  for var rChange in aChanges do
    if rChange.Category = ncModuleLinkLost then
      aCandidates   := aCandidates + [ LostLink( rChange.Path, rChange.PropName, Trim( rChange.OldValue ) ) ]
    // Only with as many items as before: the IDE drops the link line and keeps its item, while a deleted item ( or a
    // collection removed whole ) is the user's own edit.
    else if ( rChange.Kind = dckPropertyChanged ) and ( ItemCount( rChange.OldValue ) = ItemCount( rChange.NewValue ) ) then
      for var rInner in LostInnerLinks( rChange.OldValue, rChange.NewValue ) do
        aCandidates := aCandidates + [ LostLink( rChange.Path, rChange.PropName + '.' + rInner.Key, rInner.Value ) ];
  if aCandidates = nil then
    Exit;

  // Value -> how many more removals of it may still be losses: its count in the old text less its count in the
  // new.  A value that appears as often as before was moved ( renamed property, another component ), not lost;
  // one that appears less often lost that many holders, even while another component still holds it.
  var dBudget       := CountTextValues( OldText );
  try
    var dNew        := CountTextValues( NewText );
    try
      for var rPair in dNew do
      begin
        var iOld    : Integer;
        if dBudget.TryGetValue( rPair.Key, iOld ) then dBudget[ rPair.Key ] := iOld - rPair.Value;
      end;
    finally
      dNew.Free;
    end;

    for var rLink in aCandidates do
    begin
      var iBudget   : Integer;
      if not dBudget.TryGetValue( rLink.Value, iBudget ) or ( iBudget <= 0 ) then Continue; // moved, not lost
      dBudget[ rLink.Value ] := iBudget - 1;
      if Assigned( TargetExists ) and not TargetExists( rLink.ModuleName, rLink.ComponentName ) then Continue;
      Result        := Result + [ rLink ];
    end;
  finally
    dBudget.Free;
  end;
end;

function DfmRootName( const DfmText: string ): string;
begin
  var oDoc          := TDelphiDfmParser.Parse( DfmText );
  try
    if oDoc.Root <> nil then
      Result        := oDoc.Root.Name
    else
      Result        := '';
  finally
    oDoc.Free;
  end;
end;

function DfmDeclaresComponent( const DfmText, ComponentName: string ): Boolean;
begin
  var oDoc          := TDelphiDfmParser.Parse( DfmText );
  try
    Result          := ( oDoc.Root <> nil ) and HasDescendant( oDoc.Root, ComponentName );
  finally
    oDoc.Free;
  end;
end;

function FormatLostLinkMessage( const Link: TDfmLostLink ): string;
begin
  Result            := Format( 'This save removed %s.%s = %s, but %s still exists in %s.  ' +
    'The IDE drops such a link when %s is not loaded: open it ( or Undo in the designer ), put the link back and save again.',
    [ Link.Path, Link.PropName, Link.Value, Link.ComponentName, Link.ModuleName, Link.ModuleName ] );
end;

end.
