{******************************************************************************}
{*                                                                            *}
{* DDevExtensions                                                             *}
{*                                                                            *}
{* (C) 2026 Ian Branch, Claude Code                                           *}
{*                                                                            *}
{******************************************************************************}

unit DesignerSizeGuides;

/// <summary>
/// Window size guides: dotted outlines of standard window sizes ( VGA, SVGA, XGA ... ) drawn on the IDE's design
/// surface around a VCL form or frame being designed, each captioned with its size.  The idea is XE Plus Pack's
/// Resolution Selector ( JED Software ), re-implemented.
/// </summary>
/// <remarks>
/// The guides are painted by one unnamed, disabled graphic control per designer, placed on the IDE's design surface
/// behind the designed window.  It belongs to the IDE's surface, never to the designed form, so it cannot be
/// streamed into a DFM, and being disabled it lets every mouse click through to the surface.  As in the original, a
/// guide shows where it extends beyond the designed window; inside the window it is covered by the window itself.
/// </remarks>

{$I ..\DelphiExtension.inc}

interface

type
  /// <summary>A standard window size offered as a guide.</summary>
  TSizeGuide = record
    /// <summary>The short name the setting stores, such as VGA.</summary>
    Name: string;
    /// <summary>The width in pixels.</summary>
    Width: Integer;
    /// <summary>The height in pixels.</summary>
    Height: Integer;
  end;

const
  /// <summary>The window sizes offered as guides, smallest first.</summary>
  cSizeGuides: array[ 0..14 ] of TSizeGuide = (
    ( Name: 'QVGA'; Width: 320; Height: 240 ),
    ( Name: 'VGA'; Width: 640; Height: 480 ),
    ( Name: 'WGA'; Width: 800; Height: 480 ),
    ( Name: 'SVGA'; Width: 800; Height: 600 ),
    ( Name: 'XGA'; Width: 1024; Height: 768 ),
    ( Name: 'XGA+'; Width: 1152; Height: 864 ),
    ( Name: 'WXGA'; Width: 1280; Height: 800 ),
    ( Name: 'HD'; Width: 1366; Height: 768 ),
    ( Name: 'SXGA+'; Width: 1400; Height: 1050 ),
    ( Name: 'WXGA+'; Width: 1440; Height: 900 ),
    ( Name: 'UXGA'; Width: 1600; Height: 1200 ),
    ( Name: 'WSXGA+'; Width: 1680; Height: 1050 ),
    ( Name: 'FHD'; Width: 1920; Height: 1080 ),
    ( Name: 'WUXGA'; Width: 1920; Height: 1200 ),
    ( Name: 'QHD'; Width: 2560; Height: 1440 )
  );

  /// <summary>The guides shown until the user chooses others: those XE Plus Pack showed by default.</summary>
  cDefaultSizeGuideNames = 'VGA;SVGA;XGA;WXGA';

/// <summary>Returns a guide's text for the options page, such as 'SVGA  800 x 600'.</summary>
/// <param name="AGuide">The guide.</param>
/// <returns>The guide's name and size.</returns>
function SizeGuideCaption( const AGuide: TSizeGuide ): string;

/// <summary>
/// Shows or hides the size guides on every form designer, and sets which guides are shown.  Showing starts with the
/// next designer activity ( opening a form, selecting or changing a component ); hiding removes every guide at once.
/// </summary>
/// <param name="AActive">True to show the guides, False to remove them and stop watching the designers.</param>
/// <param name="AGuideNames">The names of the guides to show, separated by semicolons; unknown names are ignored.</param>
procedure SetSizeGuidesActive( const AActive: Boolean; const AGuideNames: string );

implementation

uses
  Winapi.Windows, Winapi.Messages,
  System.SysUtils, System.Classes, System.Types, System.Generics.Collections,
  Vcl.Graphics, Vcl.Controls,
  DesignIntf;

const
  /// <summary>The gap in pixels between a guide's corner and its caption.</summary>
  cCaptionGap = 3;
  /// <summary>Room in pixels kept right of and below the largest guide for its caption.</summary>
  cCaptionRoom = 24;
  /// <summary>The colour of the guides and their captions.</summary>
  cGuideColor = clGray;

type
  /// <summary>Paints the enabled guides for one designed window, from that window's top-left corner.</summary>
  TSizeGuideOverlay = class( TGraphicControl )
  private
    /// <summary>The designer root ( form or frame ) this overlay serves; identifies the overlay.</summary>
    FRoot: TComponent;
    /// <summary>The window being designed: the root form, or the IDE's window around a root frame.</summary>
    FAnchor: TWinControl;
    /// <summary>FAnchor's window handle when the overlay was made: tells whether FAnchor still lives.</summary>
    FAnchorWnd: HWND;
    /// <summary>Answers "not here", so the overlay is never the control under the mouse ( clicks, drags, hints ).</summary>
    /// <param name="Message">The hit-test message; its result stays 0.</param>
    procedure CMHitTest( var Message: TCMHitTest ); message CM_HITTEST;
  protected
    /// <summary>Draws each enabled guide's right and bottom edges, dotted, and its caption.</summary>
    procedure Paint; override;
  public
    /// <summary>Creates the overlay on the design surface that holds the designed window.</summary>
    /// <param name="ARoot">The designer root the overlay serves.</param>
    /// <param name="AAnchor">The designed window.</param>
    /// <param name="ASurface">The IDE's design surface holding AAnchor.</param>
    constructor CreateFor( const ARoot: TComponent; const AAnchor, ASurface: TWinControl );
    /// <summary>Removes the overlay from the list of live overlays.</summary>
    destructor Destroy; override;
    /// <summary>Moves the overlay to the designed window's top-left corner and keeps it behind that window.</summary>
    procedure Reposition;
    /// <summary>
    /// True while the designed window still exists: its handle is a window and still belongs to the same control.  The
    /// IDE can report designer activity after DesignerClosed, so an overlay can outlive its window.
    /// </summary>
    /// <returns>True when FAnchor may be used.</returns>
    function AnchorAlive: Boolean;
    /// <summary>The designer root the overlay serves.</summary>
    property Root: TComponent read FRoot;
  end;

  /// <summary>Follows the form designers: adds an overlay when one shows a VCL form or frame, frees it on close.</summary>
  TSizeGuideNotifier = class( TInterfacedObject, IDesignNotification )
  private
    /// <summary>Finds or creates the overlay for a designer's root and moves it into place.</summary>
    /// <param name="ADesigner">The designer that reported activity.</param>
    procedure Attach( const ADesigner: IDesigner );
  public
    /// <summary>Frees the overlay of a designer that closes.</summary>
    /// <param name="ADesigner">The closing designer.</param>
    /// <param name="AGoingDormant">True when the designer is only going dormant; it is detached either way.</param>
    procedure DesignerClosed( const ADesigner: IDesigner; AGoingDormant: Boolean );
    /// <summary>Adds an overlay to a designer that opens.</summary>
    /// <param name="ADesigner">The opening designer.</param>
    /// <param name="AResurrecting">True when a dormant designer comes back.</param>
    procedure DesignerOpened( const ADesigner: IDesigner; AResurrecting: Boolean );
    /// <summary>Ignored: deleting a component moves no guide.</summary>
    /// <param name="ADesigner">The designer.</param>
    /// <param name="AItem">The deleted item.</param>
    procedure ItemDeleted( const ADesigner: IDesigner; AItem: TPersistent );
    /// <summary>Ignored: inserting a component moves no guide.</summary>
    /// <param name="ADesigner">The designer.</param>
    /// <param name="AItem">The inserted item.</param>
    procedure ItemInserted( const ADesigner: IDesigner; AItem: TPersistent );
    /// <summary>Keeps the overlay in place after a change, such as the designed window being resized.</summary>
    /// <param name="ADesigner">The designer.</param>
    procedure ItemsModified( const ADesigner: IDesigner );
    /// <summary>Adds the overlay to a designer that has none yet, such as one open before the guides were switched on.</summary>
    /// <param name="ADesigner">The designer.</param>
    /// <param name="ASelection">The new selection; not used.</param>
    procedure SelectionChanged( const ADesigner: IDesigner; const ASelection: IDesignerSelections );
  end;

var
  /// <summary>The registered designer notifier while the guides are shown; nil otherwise.</summary>
  GNotifier: IDesignNotification;
  /// <summary>Every live overlay.  An overlay removes itself when freed, also when the IDE frees its surface.</summary>
  GOverlays: TList<TSizeGuideOverlay>;
  /// <summary>The guides to draw, smallest first.</summary>
  GGuides: TArray<TSizeGuide>;

function SizeGuideCaption( const AGuide: TSizeGuide ): string;
begin
  Result := Format( '%s  %d x %d', [ AGuide.Name, AGuide.Width, AGuide.Height ] );
end;

/// <summary>Returns the guides a setting names, in the order of cSizeGuides.</summary>
/// <param name="AGuideNames">Guide names separated by semicolons.</param>
/// <returns>The named guides; unknown names are left out.</returns>
function ParseGuides( const AGuideNames: string ): TArray<TSizeGuide>;
begin
  Result := nil;
  var LNames := AGuideNames.Split( [ ';' ] );
  for var LGuide in cSizeGuides do
    for var LName in LNames do
      if SameText( Trim( LName ), LGuide.Name ) then
      begin
        Result := Result + [ LGuide ];
        Break;
      end;
end;

/// <summary>Returns the overlay serving a designer root.</summary>
/// <param name="ARoot">The designer root.</param>
/// <returns>Its overlay, or nil when it has none.</returns>
function FindOverlay( const ARoot: TComponent ): TSizeGuideOverlay;
begin
  for var LOverlay in GOverlays do
    if LOverlay.Root = ARoot then
      Exit( LOverlay );
  Result := nil;
end;

/// <summary>Frees every overlay whose designed window has gone, before any overlay is looked up or used.</summary>
procedure FreeStaleOverlays;
begin
  for var I := GOverlays.Count - 1 downto 0 do
    if not GOverlays[ I ].AnchorAlive then
      GOverlays[ I ].Free;
end;

/// <summary>Frees every overlay.</summary>
procedure FreeAllOverlays;
begin
  // Each overlay removes itself from GOverlays in its destructor
  while GOverlays.Count > 0 do
    GOverlays.Last.Free;
end;

{ TSizeGuideOverlay }

constructor TSizeGuideOverlay.CreateFor( const ARoot: TComponent; const AAnchor, ASurface: TWinControl );
begin
  inherited Create( nil );
  FRoot := ARoot;
  FAnchor := AAnchor;
  FAnchorWnd := AAnchor.Handle;
  // Disabled, so the surface's mouse handling never finds this control under the cursor
  Enabled := False;
  Parent := ASurface;
  GOverlays.Add( Self );
end;

destructor TSizeGuideOverlay.Destroy;
begin
  GOverlays.Remove( Self );
  inherited Destroy;
end;

function TSizeGuideOverlay.AnchorAlive: Boolean;
begin
  // FindControl reads the handle's own window property, so a freed FAnchor is never dereferenced
  Result := IsWindow( FAnchorWnd ) and ( FindControl( FAnchorWnd ) = FAnchor );
end;

procedure TSizeGuideOverlay.CMHitTest( var Message: TCMHitTest );
begin
  Message.Result := 0;
end;

procedure TSizeGuideOverlay.Reposition;
begin
  if not FAnchor.HandleAllocated or not Parent.HandleAllocated then
    Exit;
  // The designed window's outer top-left corner, in the surface's client coordinates
  var LWindow: TRect;
  Winapi.Windows.GetWindowRect( FAnchor.Handle, LWindow );
  MapWindowPoints( 0, Parent.Handle, LWindow, 2 );
  var LWidth := 0;
  var LHeight := 0;
  for var LGuide in GGuides do
  begin
    if LGuide.Width > LWidth then
      LWidth := LGuide.Width;
    if LGuide.Height > LHeight then
      LHeight := LGuide.Height;
  end;
  var LBounds := Rect( LWindow.Left, LWindow.Top, LWindow.Left + LWidth + cCaptionRoom, LWindow.Top + LHeight + cCaptionRoom );
  if LBounds <> BoundsRect then
    BoundsRect := LBounds;
  SendToBack;
end;

procedure TSizeGuideOverlay.Paint;
begin
  Canvas.Font := Font;
  Canvas.Font.Color := cGuideColor;
  Canvas.Brush.Style := bsClear;
  Canvas.Pen.Color := cGuideColor;
  Canvas.Pen.Style := psDot;
  Canvas.Pen.Width := 1;
  for var LGuide in GGuides do
  begin
    // The right and bottom edges; the top and left ones lie along the designed window's own edges
    Canvas.MoveTo( LGuide.Width, 0 );
    Canvas.LineTo( LGuide.Width, LGuide.Height );
    Canvas.LineTo( -1, LGuide.Height );
    var LCaption := Format( '%d x %d', [ LGuide.Width, LGuide.Height ] );
    Canvas.TextOut( LGuide.Width - Canvas.TextWidth( LCaption ) - cCaptionGap, LGuide.Height + cCaptionGap, LCaption );
  end;
end;

{ TSizeGuideNotifier }

procedure TSizeGuideNotifier.Attach( const ADesigner: IDesigner );
begin
  // A data module has no window, and a root that is not a VCL control ( none should be ) gets no guides
  var LRoot := ADesigner.Root;
  if not ( LRoot is TWinControl ) then
    Exit;
  FreeStaleOverlays;
  var LOverlay := FindOverlay( LRoot );
  if LOverlay = nil then
  begin
    // A frame is designed inside a window of the IDE's own; that window is the one the guides measure
    var LAnchor := TWinControl( LRoot );
    if ( LAnchor.Parent <> nil ) and ( LAnchor.Parent.ClassName = 'TWinControlForm' ) then
      LAnchor := LAnchor.Parent;
    // The window is not on a design surface yet ( the designer is still being built ): try again on its next activity
    if not LAnchor.HandleAllocated then
      Exit;
    var LSurface := LAnchor.Parent;
    // A designed form is parented by window only.  GetParent would return a top-level window's OWNER ( the IDE's
    // main form ), so the true parent is taken, and only for a child window.
    if ( LSurface = nil ) and ( GetWindowLong( LAnchor.Handle, GWL_STYLE ) and WS_CHILD <> 0 ) then
      LSurface := FindControl( GetAncestor( LAnchor.Handle, GA_PARENT ) );
    if LSurface = nil then
      Exit;
    LOverlay := TSizeGuideOverlay.CreateFor( LRoot, LAnchor, LSurface );
  end;
  LOverlay.Reposition;
end;

procedure TSizeGuideNotifier.DesignerClosed( const ADesigner: IDesigner; AGoingDormant: Boolean );
begin
  FreeStaleOverlays;
  FindOverlay( ADesigner.Root ).Free;
end;

procedure TSizeGuideNotifier.DesignerOpened( const ADesigner: IDesigner; AResurrecting: Boolean );
begin
  Attach( ADesigner );
end;

procedure TSizeGuideNotifier.ItemDeleted( const ADesigner: IDesigner; AItem: TPersistent );
begin
end;

procedure TSizeGuideNotifier.ItemInserted( const ADesigner: IDesigner; AItem: TPersistent );
begin
end;

procedure TSizeGuideNotifier.ItemsModified( const ADesigner: IDesigner );
begin
  Attach( ADesigner );
end;

procedure TSizeGuideNotifier.SelectionChanged( const ADesigner: IDesigner; const ASelection: IDesignerSelections );
begin
  Attach( ADesigner );
end;

procedure SetSizeGuidesActive( const AActive: Boolean; const AGuideNames: string );
begin
  if AActive then
  begin
    GGuides := ParseGuides( AGuideNames );
    if GNotifier = nil then
    begin
      GNotifier := TSizeGuideNotifier.Create;
      RegisterDesignNotification( GNotifier );
    end;
    // The chosen guides may have changed: resize and repaint every overlay
    FreeStaleOverlays;
    for var LOverlay in GOverlays do
    begin
      LOverlay.Reposition;
      LOverlay.Invalidate;
    end;
  end
  else
  begin
    if GNotifier <> nil then
    begin
      UnregisterDesignNotification( GNotifier );
      GNotifier := nil;
    end;
    FreeAllOverlays;
  end;
end;

initialization
  GOverlays := TList<TSizeGuideOverlay>.Create;

finalization
  // The form designer plug-in switches the guides off when it unloads; this is the last line of defence, as every
  // overlay's class lives in this DLL
  SetSizeGuidesActive( False, '' );
  FreeAndNil( GOverlays );

end.
