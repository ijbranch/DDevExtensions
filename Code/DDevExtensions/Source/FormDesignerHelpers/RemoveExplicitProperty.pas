{******************************************************************************}
{*                                                                            *}
{* DDevExtensions                                                             *}
{*                                                                            *}
{* (C) 2006-2024 Andreas Hausladen                                            *}
{* (C) 2026 Ian Branch, Claude code                                           *}
{*                                                                            *}
{******************************************************************************}

unit RemoveExplicitProperty;

/// <summary>
/// Replaces TControl.DefineProperties so that the four ExplicitLeft/Top/Width/Height streaming
/// hooks become no-ops in the form designer. This stops the IDE from writing those properties
/// into the DFM, producing cleaner diffs for source-controlled forms.
/// </summary>

{$I ..\DelphiExtension.inc}

interface

uses
  System.SysUtils, System.Classes, Vcl.Forms, Vcl.Controls, IDEHooks, Hooking;

/// <summary>
/// Activates or deactivates the TControl.DefineProperties redirection that suppresses streaming
/// of the ExplicitLeft/Top/Width/Height properties.
/// </summary>
/// <param name="Active">True to install the redirect, False to restore the original method.</param>
procedure SetRemoveExplicitPropertyActive( Active: Boolean );

implementation

uses
  Winapi.Windows, IDEUtils;

{$IF CompilerVersion > 37}
{$MESSAGE WARN 'Re-verify TControl.DefineProperties against the VCL for this compiler version'}
{$IFEND}

var
  HookTControl_DefineProperties: TFullReplaceHook;

type
  TControlEx = class( TControl )
  protected
    procedure ReadIsControl( Reader: TReader );
    procedure WriteIsControl( Writer: TWriter );

    procedure WriteExplicitLeft( Writer: TWriter );
    procedure WriteExplicitTop( Writer: TWriter );
    procedure WriteExplicitWidth( Writer: TWriter );
    procedure WriteExplicitHeight( Writer: TWriter );

    procedure ReadExplicitLeft( Reader: TReader );
    procedure ReadExplicitTop( Reader: TReader );
    procedure ReadExplicitWidth( Reader: TReader );
    procedure ReadExplicitHeight( Reader: TReader );

    procedure IgnoreInteger( Reader: TReader );

    procedure DefineProperties( Filer: TFiler ); override;
  end;

  TOpenControl = class( TControl );

procedure TControlEx.ReadIsControl( Reader: TReader );
begin
  IsControl         := Reader.ReadBoolean;
end;

procedure TControlEx.WriteIsControl( Writer: TWriter );
begin
  Writer.WriteBoolean( IsControl );
end;

procedure TControlEx.WriteExplicitTop( Writer: TWriter );
begin
  Writer.WriteInteger( FExplicitTop );
end;

procedure TControlEx.WriteExplicitHeight( Writer: TWriter );
begin
  Writer.WriteInteger( FExplicitHeight );
end;

procedure TControlEx.WriteExplicitLeft( Writer: TWriter );
begin
  Writer.WriteInteger( FExplicitLeft );
end;

procedure TControlEx.ReadExplicitWidth( Reader: TReader );
begin
  FExplicitWidth    := Reader.ReadInteger;
end;

procedure TControlEx.WriteExplicitWidth( Writer: TWriter );
begin
  Writer.WriteInteger( FExplicitWidth );
end;

procedure TControlEx.ReadExplicitTop( Reader: TReader );
begin
  FExplicitTop      := Reader.ReadInteger;
end;

procedure TControlEx.ReadExplicitHeight( Reader: TReader );
begin
  FExplicitHeight   := Reader.ReadInteger;
end;

procedure TControlEx.ReadExplicitLeft( Reader: TReader );
begin
  FExplicitLeft     := Reader.ReadInteger;
end;

procedure TControlEx.IgnoreInteger( Reader: TReader );
begin
  Reader.ReadInteger;
end;

procedure TControlEx.DefineProperties( Filer: TFiler );
type
  TExplicitDimension = ( edLeft, edTop, edWidth, edHeight );

  function DoWriteIsControl: Boolean;
  begin
    if Filer.Ancestor <> nil then
      Result        := TControlEx( Filer.Ancestor ).IsControl <> IsControl
    else
      Result        := IsControl;
  end;

  // The D13 VCL ( 37.0 ) also has SkipInheritedExplicit here, which drops a stale Explicit* delta of an
  // inherited form whose root is a csDesignInstance.  It is deliberately not copied: this is reached only
  // outside the designer ( below ), where no root is a design instance, so it could never apply; in the
  // designer every Explicit* is dropped anyway.
  function DoWriteExplicit( Dim: TExplicitDimension ): Boolean;
  begin
    case Dim of
      edLeft: Result := ( ( Filer.Ancestor <> nil ) and ( TControl( Filer.Ancestor ).ExplicitLeft <> FExplicitLeft ) ) or
        ( ( Filer.Ancestor = nil ) and ( ( Align <> alNone ) or ( ( Anchors * [ akLeft ] ) = [ ] ) ) and ( FExplicitLeft <> Left ) );
      edTop: Result := ( ( Filer.Ancestor <> nil ) and ( TControl( Filer.Ancestor ).ExplicitTop <> FExplicitTop ) ) or
        ( ( Filer.Ancestor = nil ) and ( ( Align <> alNone ) or ( ( Anchors * [ akTop ] ) = [ ] ) ) and ( FExplicitTop <> Top ) );
      edWidth: Result := ( ( Filer.Ancestor <> nil ) and ( TControl( Filer.Ancestor ).ExplicitWidth <> FExplicitWidth ) ) or
        ( ( Filer.Ancestor = nil ) and ( ( Align <> alNone ) or ( ( Anchors * [ akLeft, akRight ] ) = [ akLeft, akRight ] ) ) and ( FExplicitWidth <> Width ) );
      edHeight: Result := ( ( Filer.Ancestor <> nil ) and ( TControl( Filer.Ancestor ).ExplicitHeight <> FExplicitHeight ) ) or
        ( ( Filer.Ancestor = nil ) and ( ( Align <> alNone ) or ( ( Anchors * [ akTop, akBottom ] ) = [ akTop, akBottom ] ) ) and ( FExplicitHeight <> Height ) );
    else
      Result        := False;
    end;
  end;

begin
  { The call to inherited DefinedProperties is omitted since the Left and
    Top special properties are redefined with real properties }
  Filer.DefineProperty( 'IsControl', ReadIsControl, WriteIsControl, DoWriteIsControl );

  if csDesigning in ComponentState then
  begin
    Filer.DefineProperty( 'ExplicitLeft', IgnoreInteger, nil, False );
    Filer.DefineProperty( 'ExplicitTop', IgnoreInteger, nil, False );
    Filer.DefineProperty( 'ExplicitWidth', IgnoreInteger, nil, False );
    Filer.DefineProperty( 'ExplicitHeight', IgnoreInteger, nil, False );
  end
  else
  begin
    Filer.DefineProperty( 'ExplicitLeft', ReadExplicitLeft, WriteExplicitLeft, not ( csReading in ComponentState ) and DoWriteExplicit( edLeft ) );
    Filer.DefineProperty( 'ExplicitTop', ReadExplicitTop, WriteExplicitTop, not ( csReading in ComponentState ) and DoWriteExplicit( edTop ) );
    Filer.DefineProperty( 'ExplicitWidth', ReadExplicitWidth, WriteExplicitWidth, not ( csReading in ComponentState ) and DoWriteExplicit( edWidth ) );
    Filer.DefineProperty( 'ExplicitHeight', ReadExplicitHeight, WriteExplicitHeight, not ( csReading in ComponentState ) and DoWriteExplicit( edHeight ) );
  end;
end;

var
  IsActive          : Boolean;

procedure SetRemoveExplicitPropertyActive( Active: Boolean );
begin
  if Active <> IsActive then
  begin
    IsActive        := Active;
    if Active then
    begin
      InstallFullReplaceHook( @TOpenControl.DefineProperties, @TControlEx.DefineProperties, HookTControl_DefineProperties );
      // A failed patch (memory protection refused) leaves the hook empty: do not report
      // the option as active, and log it so the failure is diagnosable.
      if ( {$IFDEF CPUX64}HookTControl_DefineProperties.RealProc{$ELSE}HookTControl_DefineProperties.Redir.RealProc{$ENDIF} = nil ) then
      begin
        IsActive    := False;
        OutputDebugString( 'DDevExtensions RemoveExplicitProperty: TControl.DefineProperties could not be patched.' );
      end;
    end
    else
      RemoveFullReplaceHook( HookTControl_DefineProperties );
  end;
end;

end.

