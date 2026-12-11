{******************************************************************************}
{*                                                                            *}
{* DDevExtensions                                                             *}
{*                                                                            *}
{* (C) 2007 Andreas Hausladen                                                 *}
{*                                                                            *}
{******************************************************************************}

unit LabelMarginHelper;

/// <summary>
/// Patches TLabel so that, in the form designer, the default value for its bottom margin is zero
/// rather than the VCL default. This stops streaming the property out into DFMs unless explicitly
/// changed and keeps generated DFMs cleaner. Toggle the behaviour via SetLabelMarginActive.
/// </summary>
/// <remarks>
/// Turning the option off restores the VMT, but labels already created keep their TLabelMargins,
/// a class that lives in this DLL.  The DLL is unloaded only when the IDE closes ( its designer
/// forms are gone by then ) or when the expert is removed by hand with a designer form open; in that
/// last case freeing such a label would run code from the unloaded module.  Close designer forms
/// before removing the expert.
/// </remarks>

{$I ..\DelphiExtension.inc}

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, Vcl.Forms, Vcl.Controls, IDEHooks, Hooking, Vcl.StdCtrls;

/// <summary>
/// Activates or deactivates the TLabel margin override by replacing the VMT entry for
/// AfterConstruction with a hook that initialises Margins.Bottom to zero at design time.
/// </summary>
/// <param name="Active">True to install the hook, False to restore the original VMT entry.</param>
procedure SetLabelMarginActive( Active: Boolean );

implementation

type
  TLabelMargins = class( TMargins )
  protected
    class procedure InitDefaults( Margins: TMargins ); override;
  published
    property Bottom default 0;
  end;

class procedure TLabelMargins.InitDefaults( Margins: TMargins );
begin
  inherited InitDefaults( Margins );
  Margins.Bottom    := 0;
end;

procedure Label_AfterConstruction( Self: TLabel );
type
  TAfterConstructionProc = procedure( Self: TLabel );
var
  P                 : ^TMargins;
  ChangeEvent       : TNotifyEvent;
begin
  if csDesigning in Self.ComponentState then
  begin
    P               := @Self.Margins;
    ChangeEvent     := Self.Margins.OnChange;
    P^.Free;
    P^              := TLabelMargins.Create( Self );
    P^.OnChange     := ChangeEvent;
  end;
  TAfterConstructionProc( @TLabel.AfterConstruction )( Self );
end;

var
  IsActive          : Boolean;

procedure SetLabelMarginActive( Active: Boolean );
var
  Patched           : Boolean;
begin
  if Active <> IsActive then
  begin
    IsActive        := Active;
    if Active then
      Patched       := ReplaceVmtField( TLabel, @TLabel.AfterConstruction, @Label_AfterConstruction )
    else
      Patched       := ReplaceVmtField( TLabel, @Label_AfterConstruction, @TLabel.AfterConstruction );

    // ReplaceVmtField returns False when the VMT slot is not found (e.g. an RTL
    // layout change). Log so a silently failed patch surfaces in testing rather
    // than presenting as a working option.
    if not Patched then
      OutputDebugString( 'LabelMarginHelper: ReplaceVmtField(TLabel.AfterConstruction) failed.' );
  end;
end;

end.

