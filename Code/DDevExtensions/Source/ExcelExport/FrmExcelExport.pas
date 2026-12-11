{******************************************************************************}
{*                                                                            *}
{* DDevExtensions                                                             *}
{*                                                                            *}
{* (C) 2006-2024 Andreas Hausladen                                            *}
{* (C) 2026 Ian Branch, Claude code                                           *}
{*                                                                            *}
{******************************************************************************}

unit FrmExcelExport;

/// <summary>
/// Modal progress form and helper routine for exporting the contents of a TListView to a
/// new Excel workbook through OLE Automation. The form simply shows a progress bar while
/// the export runs; the underlying ExportListViewToExcel procedure can also be called
/// directly without showing the form.
/// </summary>

{$I ..\DelphiExtension.inc}

interface

uses
  System.Variants, Winapi.Windows, Winapi.Messages, System.SysUtils, System.Classes, Vcl.Graphics, Vcl.Controls, Vcl.Forms,
  Vcl.Dialogs, Vcl.ComCtrls, Vcl.StdCtrls, System.Win.ComObj, System.Math, System.RegularExpressions;

const
  /// <summary>Posted to the progress form once it is shown, to start the export outside any paint handler.</summary>
  WM_START_EXPORT   = WM_USER + 1;

type
  /// <summary>
  /// Progress form shown while ExportListViewToExcel runs. Created via the
  /// ExportListView class method.
  /// </summary>
  TFormExcelExport = class( TForm )
    /// <summary>Label displayed above the progress bar.</summary>
    LblExportText: TLabel;
    /// <summary>Progress bar updated during the export.</summary>
    ProgressBar: TProgressBar;
    /// <summary>Prevents the user from cancelling the dialog before the export completes.</summary>
    /// <param name="Sender">The control that raised the event.</param>
    /// <param name="CanClose">Set False while ModalResult is mrCancel, so the dialog cannot be cancelled.</param>
    procedure FormCloseQuery( Sender: TObject; var CanClose: Boolean );
  private
    /// <summary>Sheet name passed to Excel.</summary>
    FName: string;
    /// <summary>List view to export.</summary>
    FListView: TListView;
    /// <summary>True once the start message has been posted, so a second show does not export twice.</summary>
    FExportPosted: Boolean;
    /// <summary>Runs the export, then closes the dialog.</summary>
    /// <param name="Msg">The WM_START_EXPORT message.</param>
    procedure WMStartExport( var Msg: TMessage ); message WM_START_EXPORT;
  protected
    /// <summary>
    /// Posts WM_START_EXPORT when the dialog is first shown, so the export runs from the
    /// message loop once the dialog is visible rather than from inside a paint handler.
    /// </summary>
    procedure DoShow; override;
  public
    /// <summary>Shows the progress form and exports a list view to Excel.</summary>
    /// <param name="AName">Sheet name to use in the new workbook.</param>
    /// <param name="AListView">List view whose contents should be exported.</param>
    class procedure ExportListView( const AName: string; AListView: TListView );
  end;

/// <summary>
/// Returns the text to hand to Excel so that it is stored literally.  Excel treats a value
/// starting with '=', '+', '-' or '@' as a formula; such text gets a leading apostrophe
/// (Excel's text prefix, which it does not display).  A signed number ( "-5", "+1", "-0.3"
/// in invariant or current-locale notation ) is left as it is, so it stays numeric.
/// </summary>
/// <param name="AText">Cell text from the list view.</param>
/// <returns>AText, prefixed with an apostrophe when Excel would otherwise evaluate it.</returns>
function ExcelCellText( const AText: string ): string;

/// <summary>
/// A name Excel accepts for a worksheet: <c>[ ] : * ? / \</c> become <c>_</c>, apostrophes at either end are
/// removed, the result is cut to 31 characters, and an empty name becomes <c>Sheet1</c>.  Excel raises on any
/// other name, after the data is already in.
/// </summary>
/// <param name="AName">The requested sheet name.</param>
/// <returns>A valid sheet name.</returns>
function ExcelSheetName( const AName: string ): string;

/// <summary>
/// True when a column must be formatted as text before its values go in: some non-empty value is not a plain
/// decimal number.  Excel would otherwise turn "1/2" into a date, "1E5" into
/// 100000 and "00123" into 123; a column of numbers only stays numeric, so it still sorts and sums.
/// </summary>
/// <param name="AValues">The column's data values, header excluded.</param>
/// <returns>True when the column holds text.</returns>
function ExcelColumnNeedsText( const AValues: TArray<string> ): Boolean;

/// <summary>
/// Exports the rows and columns of a list view to a fresh Excel workbook via OLE.  All cells
/// are transferred in one variant-array assignment, not one OLE call per cell.
/// </summary>
/// <param name="Name">Sheet name to assign to the new sheet.</param>
/// <param name="ListView">List view to export.</param>
/// <param name="ProgressBar">Optional progress bar, advanced at each stage of the export.</param>
procedure ExportListViewToExcel( const Name: string; ListView: TListView; ProgressBar: TProgressBar = nil );

implementation

{$R *.dfm}

function ExcelCellText( const AText: string ): string;
var
  LNumber           : Double;
begin
  Result            := AText;
  if ( AText = '' ) or ( not CharInSet( AText[ 1 ], [ '=', '+', '-', '@' ] ) ) then
    Exit;
  // A signed number ( "-5", "+1", "-0.3" ) is a number, not a formula: leave it numeric.
  if ( CharInSet( AText[ 1 ], [ '+', '-' ] ) ) and
    ( TryStrToFloat( AText, LNumber, TFormatSettings.Invariant ) or TryStrToFloat( AText, LNumber, FormatSettings ) ) then
    Exit;
  Result            := '''' + AText;
end;

function ExcelSheetName( const AName: string ): string;
begin
  Result            := AName;
  for var I := 1 to Length( Result ) do
    if CharInSet( Result[ I ], [ '[', ']', ':', '*', '?', '/', '\' ] ) then
      Result[ I ]   := '_';
  Result            := Copy( Result, 1, 31 );
  while Result.StartsWith( #39 ) do
    Delete( Result, 1, 1 );
  while Result.EndsWith( #39 ) do
    SetLength( Result, Length( Result ) - 1 );
  if Result = '' then
    Result          := 'Sheet1';
end;

function ExcelColumnNeedsText( const AValues: TArray<string> ): Boolean;
begin
  Result            := False;
  // A plain decimal only: a leading zero ( "00123" ), an exponent ( "1E5" ) or a thousands separator would be
  // changed by Excel, so such a value is text.
  for var sValue in AValues do
    if ( sValue <> '' ) and not TRegEx.IsMatch( sValue, '^[+-]?(0|[1-9][0-9]*)([.,][0-9]+)?$' ) then
      Exit( True );
end;

procedure ExportListViewToExcel( const Name: string; ListView: TListView; ProgressBar: TProgressBar = nil );

  procedure SetProgress( APercent: Integer );
  begin
    if ( Assigned( ProgressBar ) ) then
    begin
      ProgressBar.Position := APercent;
      ProgressBar.Update;
    end;
  end;

var
  ExcelApp          : Variant;
  Workbook          : Variant;
  Sheet             : Variant;
begin
  if Assigned( ProgressBar ) then
  begin
    ProgressBar.Position := 0;
    ProgressBar.Max := 100;
  end;

  var LColCount     := ListView.Columns.Count;
  var LRowCount     := ListView.Items.Count;
  if ( LColCount = 0 ) then
    Exit;

  // Build every cell (header row + data rows) locally first: one OLE round trip for the
  // whole block instead of one per cell.
  var LData         := VarArrayCreate( [ 1, LRowCount + 1, 1, LColCount ], varVariant );
  for var LCol := 0 to LColCount - 1 do
    LData[ 1, LCol + 1 ] := ExcelCellText( ListView.Columns[ LCol ].Caption );
  for var LRow := 0 to LRowCount - 1 do
  begin
    var LItem       := ListView.Items[ LRow ];
    LData[ LRow + 2, 1 ] := ExcelCellText( LItem.Caption );
    for var LCol := 1 to LColCount - 1 do
    begin
      // An item may carry fewer sub-items than there are columns.
      if ( LCol - 1 < LItem.SubItems.Count ) then
        LData[ LRow + 2, LCol + 1 ] := ExcelCellText( LItem.SubItems[ LCol - 1 ] )
      else
        LData[ LRow + 2, LCol + 1 ] := '';
    end;
  end;
  SetProgress( 25 );

  try
    ExcelApp        := CreateOleObject( 'Excel.Application' );
  except
    on E: Exception do
    begin
      ShowMessage( 'Microsoft Excel is not installed or could not be started:'#13#10 + E.Message );
      Exit;
    end;
  end;

  Workbook          := Unassigned;
  Sheet             := Unassigned;
  try
    ExcelApp.ScreenUpdating := False;
    Workbook        := ExcelApp.Workbooks.Add;
    Sheet           := Workbook.Sheets.Add;
    Sheet.Name      := ExcelSheetName( Name );
    SetProgress( 40 );

    // Text format first, column by column ( ExcelColumnNeedsText ): a column of numbers stays numeric.
    for var LCol := 1 to LColCount do
    begin
      var LValues   : TArray<string>;
      SetLength( LValues, LRowCount );
      for var LRow := 1 to LRowCount do
        LValues[ LRow - 1 ] := VarToStr( LData[ LRow + 1, LCol ] );
      if ExcelColumnNeedsText( LValues ) then
        Sheet.Range[ Sheet.Cells[ 1, LCol ], Sheet.Cells[ LRowCount + 1, LCol ] ].NumberFormat := '@';
    end;
    Sheet.Range[ Sheet.Cells[ 1, 1 ], Sheet.Cells[ LRowCount + 1, LColCount ] ].Value := LData;
    Sheet.Range[ Sheet.Cells[ 1, 1 ], Sheet.Cells[ 1, LColCount ] ].Font.Bold := True;
    for var LCol := 0 to LColCount - 1 do
      Sheet.Columns[ LCol + 1 ].ColumnWidth := Min( ListView.Columns[ LCol ].Width / 6, 255.0 );
    SetProgress( 100 );
  except
    on E: Exception do
      ShowMessage( 'Excel export failed:'#13#10 + E.Message );
  end;

  // Best-effort cleanup: restore the UI and show Excel.  Wrapped so a cleanup failure cannot orphan a hidden
  // Excel process.  ( The headless save-to-file path was removed: nothing used it, and with alerts on, an
  // overwrite prompt in an invisible Excel would have hung the IDE in the OLE call; review 2026-12-10, paths L18. )
  try
    ExcelApp.ScreenUpdating := True;
    ExcelApp.Visible := True;
  except
    // ignore - best effort
  end;

  Sheet             := Unassigned;
  Workbook          := Unassigned;
  ExcelApp          := Unassigned;
end;

class procedure TFormExcelExport.ExportListView( const AName: string; AListView: TListView );
begin
  with TFormExcelExport.Create( Application ) do
    try
      FName         := AName;
      FListView     := AListView;
      ProgressBar.Position := 0;
      ProgressBar.Max := 100;
      ShowModal;
    finally
      Free;
    end;
end;

procedure TFormExcelExport.FormCloseQuery( Sender: TObject;
  var CanClose: Boolean );
begin
  CanClose          := ModalResult <> mrCancel;
end;

procedure TFormExcelExport.DoShow;
begin
  inherited DoShow;
  if ( not FExportPosted ) then
  begin
    FExportPosted   := True;
    PostMessage( Handle, WM_START_EXPORT, 0, 0 );
  end;
end;

procedure TFormExcelExport.WMStartExport( var Msg: TMessage );
begin
  // Let the dialog finish painting before the (blocking) OLE work starts.
  Update;
  try
    ExportListViewToExcel( FName, FListView, ProgressBar );
  finally
    ModalResult     := mrOk;
  end;
end;

end.

