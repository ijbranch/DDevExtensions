{******************************************************************************}
{*                                                                            *}
{* DDevExtensions                                                             *}
{*                                                                            *}
{* (C) 2026 Ian Branch, Claude Code                                           *}
{*                                                                            *}
{* DirMacros - $(Name) expansion for search and output paths                  *}
{*                                                                            *}
{******************************************************************************}

unit DirMacros;

/// <summary>
/// Expands <c>$(Name)</c> macros in a path through a caller-supplied resolver.  Free of the IDE,
/// so the scanning rules are testable on their own; IDEUtils.ExpandDirMacros supplies the IDE's
/// values ( project platform and configuration, environment, BDS folders ).
/// </summary>

interface

uses
  System.SysUtils;

type
  /// <summary>Answers the value of one macro.</summary>
  /// <param name="Name">The macro's name, upper-cased, without <c>$(</c> and <c>)</c>.</param>
  /// <param name="Value">Receives the value when the macro is known.</param>
  /// <returns>True when the macro is known; False leaves it as written.</returns>
  TDirMacroResolver = reference to function( const Name: string; out Value: string ): Boolean;

/// <summary>
/// Replaces every <c>$(Name)</c> in Path with the value Resolve gives it.  An unknown macro, or an
/// unterminated <c>$(</c>, is left as written: deleting it would turn <c>$(Unknown)\Source</c> into
/// <c>\Source</c>, a real folder at the root of the current drive.  A value is not scanned again.
/// </summary>
/// <param name="Path">Text to expand.</param>
/// <param name="Resolve">Answers each macro's value.</param>
/// <returns>Path with every known macro replaced.</returns>
function ExpandDirMacroText( const Path: string; const Resolve: TDirMacroResolver ): string;

implementation

function ExpandDirMacroText( const Path: string; const Resolve: TDirMacroResolver ): string;
begin
  var oResult       := TStringBuilder.Create( Length( Path ) );
  try
    var iPos        := 1;
    while iPos <= Length( Path ) do
    begin
      if ( Path[ iPos ] = '$' ) and ( iPos < Length( Path ) ) and ( Path[ iPos + 1 ] = '(' ) then
      begin
        var iClose  := Pos( ')', Path, iPos + 2 );
        if iClose = 0 then
        begin
          oResult.Append( Path, iPos - 1, Length( Path ) - iPos + 1 );
          Break;
        end;
        var sValue  : string;
        if Resolve( AnsiUpperCase( Copy( Path, iPos + 2, iClose - iPos - 2 ) ), sValue ) then
          oResult.Append( sValue )
        else
          oResult.Append( Path, iPos - 1, iClose - iPos + 1 );
        iPos        := iClose + 1;
      end
      else
      begin
        oResult.Append( Path[ iPos ] );
        Inc( iPos );
      end;
    end;
    Result          := oResult.ToString;
  finally
    oResult.Free;
  end;
end;

end.
