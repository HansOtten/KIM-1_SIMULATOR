unit uk1008;

{
   Last update Eduardo Casino, May 2026

   MIT License

   Copyright (c) 2019, 2026 Hans Otten

   Permission is hereby granted, free of charge, to any person obtaining a copy
   of this software and associated documentation files (the "Software"), to deal
   in the Software without restriction, including without limitation the rights
   to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
   copies of the Software, and to permit persons to whom the Software is
   furnished to do so, subject to the following conditions:

   The above copyright notice and this permission notice shall be included in all
   copies or substantial portions of the Software.

   THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
   IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
   FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
   AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
   LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
   OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
   SOFTWARE.
}

{
  K-1008 MTU Visible Memory

  Possible base addresses:
    $2000-$3FFF
    $4000-$5FFF
    $6000-$7FFF
    $8000-$9FFF
    $A000-$BFFF  (used: $A000-$BF3F)
    $C000-$DFFF

  The MTU K-1008 display is a 320x200 monochrome dot matrix.
  Dots are numbered 0..63999, left-to-right, top-to-bottom.
  Dot 0 is the upper-left corner; dot 63999 the lower-right.

  Eight horizontally adjacent dots occupy one byte of video RAM.
  Within a byte, bit 7 (MSB) corresponds to the leftmost dot.
  Byte 0 therefore starts at the configured base address.

  Hardware write semantics (when the card is enabled):
    dotAddress := (memAddress - baseVideoAddress) * 8
    for bitIndex := 0 to 7 do
      videoPixel  := highBit(dataByte)
      dataByte  <<= 1
      write videoPixel to dotAddress
      inc dotAddress

  Rendering architecture:
    BK1008 (TBGRABitmap, off-screen back-buffer)
      |
      | BK1008.Draw(PB1008.Canvas, ...)
      v
    PB1008 (TPaintBox, window DC)
      |
      | OS compositor
      v
    screen
}

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, ExtCtrls,
  BGRABitmap, BGRABitmapTypes;

const
  { K-1008 hardware geometry
    320 x 200 pixels = 64 000 dots
    8 pixels per byte => 40 bytes per scan line => 8 000 bytes total }
  DefK1008BaseAddress = $A000;

  K1008BitsPerByte  = 8;
  K1008VideoWidth   = 320;
  K1008VideoHeight  = 200;
  K1008BytesPerLine = K1008VideoWidth div K1008BitsPerByte;

  { Total size of video RAM in bytes }
  MaxK1008Address = (K1008VideoWidth * K1008VideoHeight) div K1008BitsPerByte;

  { Default pixel-block scale multiplier }
  DefK1008Multiple = 2;

  { Padding (in pixels) added to each dimension of the display window }
  K1008WindowPadding = 20;

  { When the multiplier reaches this threshold, switch from square pixel
    blocks to a 3-wide x 4-tall block so the window keeps a more natural
    aspect ratio on typical crt monitors. }
  K1008AspectThreshold = 4;
  K1008AspectBlockW    = 3;
  K1008AspectBlockH    = 4;

  { Timer interval in milliseconds: 40 ms => 25 fps }
  K1008TimerInterval = 40;

  { Bit mask to test the most-significant bit of a byte }
  K1008HighBitMask = $80;

type
  { TFK1008 }
  TFK1008 = class(TForm)
    PB1008  : TPaintBox;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    { OnPaint handler for PB1008: the single place where BK1008 reaches the
      screen.  Called by the OS whenever the control needs repainting and also
      after every Invalidate triggered by the 25 fps timer. }
    procedure PB1008Paint(Sender: TObject);

  private
    Timer1 : TTimer;
    procedure Timer1Timer(Sender: TObject);

  public
  end;

var
  FK1008 : TFK1008;

  K1008Enabled     : Boolean;
  K1008BaseAddress : Integer;

procedure InitK1008;
procedure ApplyK1008Config;
procedure DrawPixelByte(Address, PixelByte: Integer);
procedure RefreshK1008;

implementation

{$R *.lfm}

uses ukim1, uconfig;

{ TFK1008 }

var
  BK1008           : TBGRABitmap;
  K1008Multiple    : Integer;
  K1008PixelColor  : TBGRAPixel;
  K1008BackColor   : TBGRAPixel;
  DisplayDirty     : Boolean;

{ Returns the pixel-block dimensions for the current zoom level.

  For K1008Multiple < K1008AspectThreshold, each logical pixel maps to a
  square block of (K1008Multiple x K1008Multiple) screen pixels.
  For higher multipliers a rectangular 3 x 4 block is used instead so the
  overall window proportions stay close to a 4:3 display. }
procedure GetBlockDimensions(out BlockW, BlockH: Integer); inline;
begin
  if K1008Multiple < K1008AspectThreshold then
  begin
    BlockW := K1008Multiple;
    BlockH := K1008Multiple;
  end
  else
  begin
    BlockW := K1008AspectBlockW;
    BlockH := K1008AspectBlockH;
  end;
end;

{ Creates (or re-creates) the back-buffer bitmap and sizes the host window
  according to the current zoom multiplier.  Call ApplyK1008Config first }
procedure InitK1008;
var
  ScaledW, ScaledH : Integer;
  BlockW, BlockH   : Integer;
begin
  FreeAndNil(BK1008);
  ApplyK1008Config;

  GetBlockDimensions(BlockW, BlockH);

  ScaledW := K1008VideoWidth  * BlockW;
  ScaledH := K1008VideoHeight * BlockH;

  FK1008.Width        := ScaledW + K1008WindowPadding;
  FK1008.Height       := ScaledH + K1008WindowPadding;
  FK1008.PB1008.Width  := ScaledW;
  FK1008.PB1008.Height := ScaledH;

  BK1008 := TBGRABitmap.Create(ScaledW, ScaledH, K1008BackColor);

  { Signal the timer to perform the initial blit to the screen }
  DisplayDirty := True;
end;

{ Incrementally paints one video memory byte onto the BGRA back-buffer.
  This is the procedure called for every emulated memory write that falls
  inside the K-1008 address range.

  The K-1008 stores pixels MSB-first: bit 7 of the byte is the leftmost
  dot of the group of eight.  Each logical dot is expanded to a
  (BlockW x BlockH) screen-pixel rectangle.

  Parameters:
    Address   - absolute emulator memory address (offset by K1008BaseAddress
                internally; no adjustment needed by the caller)
    PixelByte - the 8-pixel pattern to render (may be 0 to erase) }
procedure DrawPixelByte(Address, PixelByte: Integer);
var
  Line, Row, BitIdx        : Integer;
  BaseX, BaseY             : Integer;
  Dst, RowPtr              : PBGRAPixel;
  ScaledW, BlockW, BlockH  : Integer;
  dx, dy                   : Integer;
  Colors                   : array[0..K1008BitsPerByte - 1] of TBGRAPixel;
begin
  if not K1008Enabled     then Exit;
  if not Assigned(BK1008) then Exit;

  { Map absolute address to a video-relative byte offset }
  Address := Address - K1008BaseAddress;
  if (Address < 0) or (Address >= MaxK1008Address) then Exit;

  { Decompose byte offset into scan-line row (Y) and byte column (X) }
  Line := Address mod K1008BytesPerLine;   { byte column, 0..39  }
  Row  := Address div K1008BytesPerLine;   { scan line,   0..199 }

  GetBlockDimensions(BlockW, BlockH);
  ScaledW := BK1008.Width;

  BaseX := Line * K1008BitsPerByte * BlockW;
  BaseY := Row  * BlockH;

  { Phase 1: expand the 8 bits into a color table once.
    This avoids branching on the main loop for better optimization.
    PixelByte is a value parameter so shifting it directly is safe. }
  for BitIdx := 0 to K1008BitsPerByte - 1 do
  begin
    if (PixelByte and K1008HighBitMask) <> 0 then
      Colors[BitIdx] := K1008PixelColor
    else
      Colors[BitIdx] := K1008BackColor;
    PixelByte := PixelByte shl 1;
  end;

  { Phase 2: paint (BlockH x 8 x BlockW) pixels with zero branches.
    Outer loop over rows keeps the scanline stride multiply out of the
    inner loops; RowPtr advances by BlockW each bit-column. }
  Dst := @BK1008.Data[BaseY * ScaledW + BaseX];
  for dy := 0 to BlockH - 1 do
  begin
    RowPtr := Dst;
    for BitIdx := 0 to K1008BitsPerByte - 1 do
    begin
      for dx := 0 to BlockW - 1 do
        RowPtr[dx] := Colors[BitIdx];
      Inc(RowPtr, BlockW);
    end;
    Inc(Dst, ScaledW);
  end;

  DisplayDirty := True;
end;

{ Schedules a repaint of the TPaintBox.  The actual pixel transfer happens
  in PB1008Paint when the OS delivers the WM_PAINT / expose event. }
procedure BlitBackBufferToScreen;
begin
  FK1008.PB1008.Invalidate;
  DisplayDirty := False;
end;

{ Performs a full redraw of the back-buffer by reading every byte of the
  emulated video RAM.  Called when the display is first enabled or after
  a configuration change; normal per-write updates go through DrawPixelByte
  instead.

  Efficiency notes:
    - The back-buffer is cleared to black once; only lit (non-zero) bytes
      trigger additional drawing, so screens with sparse content are fast.
    - Row and Line are tracked incrementally to avoid 8000 integer
      div/mod operations inside the main loop.
    - The inner scanline pointer is advanced with Inc(Dst, ScaledW) rather
      than recomputing the full offset on every row. }
procedure RefreshK1008;
var
  Addr, Line, Row, BitIdx  : Integer;
  B                        : Byte;
  Dst                      : PBGRAPixel;
  ScaledW, BlockW, BlockH  : Integer;
  BaseX, BaseY             : Integer;
  ByteGroupStride          : Integer;  { K1008BitsPerByte * BlockW: X step per byte group }
  dx, dy                   : Integer;
begin
  if not K1008Enabled     then Exit;
  if not Assigned(BK1008) then Exit;

  GetBlockDimensions(BlockW, BlockH);
  ScaledW         := BK1008.Width;
  ByteGroupStride := K1008BitsPerByte * BlockW;  { constant for this refresh pass }

  BK1008.Fill(K1008BackColor);

  { Incremental row/column counters }
  Line := 0;
  Row  := 0;

  for Addr := 0 to MaxK1008Address - 1 do
  begin
    B := memory[K1008BaseAddress + Addr];

    { Skip zero bytes: the buffer was already filled with the background colour above }
    if B <> 0 then
    begin
      BaseX := Line * ByteGroupStride;
      BaseY := Row  * BlockH;

      { Expand 8 bits MSB-first; only foreground (set) pixels need to be drawn }
      for BitIdx := 0 to K1008BitsPerByte - 1 do
      begin
        if (B and K1008HighBitMask) <> 0 then
        begin
          Dst := @BK1008.Data[BaseY * ScaledW + BaseX + BitIdx * BlockW];
          for dy := 0 to BlockH - 1 do
          begin
            for dx := 0 to BlockW - 1 do
              Dst[dx] := K1008PixelColor;
            Inc(Dst, ScaledW);
          end;
        end;
        B := B shl 1;
      end;
    end;

    { Advance column; wrap to next scan line at the end of a row }
    Inc(Line);
    if Line = K1008BytesPerLine then
    begin
      Line := 0;
      Inc(Row);
    end;
  end;

  BlitBackBufferToScreen;
end;

{ Fired whenever PB1008 needs repainting (expose event / WM_PAINT)
  and also after every Invalidate call from BlitBackBufferToScreen. }
procedure TFK1008.PB1008Paint(Sender: TObject);
var
  DestRect: TRect;
begin
  if not Assigned(BK1008) then Exit;

  { BK1008 is a top-down bitmap (origin at the top-left corner).
    On Windows, GDI's default StretchDIBits convention expects bottom-up
    data, which would render the image upside down.  Swapping the top and
    bottom Y coordinates of the destination TRect instructs GDI to reverse
    the row order during the blit without any extra buffer copy.
    On UNIX (GTK/Qt) the native convention is top-down, so the standard
    rectangle is used instead. }

  {$IFDEF UNIX}
  DestRect := Rect(0, 0, BK1008.Width, BK1008.Height);
  {$ELSE}
  DestRect := Rect(0, BK1008.Height, BK1008.Width, 0);
  {$ENDIF}
  BK1008.Draw(PB1008.Canvas, DestRect, True);

end;

{ Fires every K1008TimerInterval ms (25 fps).  Schedules a repaint only when
  the back-buffer has been marked dirty by DrawPixelByte or InitK1008. }
procedure TFK1008.Timer1Timer(Sender: TObject);
begin
  if DisplayDirty and Assigned(BK1008) then
    BlitBackBufferToScreen;
end;

{ Initialises the display window: configures window chrome, creates the 25 fps
  repaint timer and calls InitK1008 to allocate the back-buffer. }
procedure TFK1008.FormCreate(Sender: TObject);
begin
  ShowInTaskBar := stAlways;
  BorderIcons   := [biSystemMenu];

  Timer1          := TTimer.Create(Self);
  Timer1.OnTimer  := @Timer1Timer;
  Timer1.Interval := K1008TimerInterval;
  Timer1.Enabled  := True;

  InitK1008;
end;

procedure TFK1008.FormDestroy(Sender: TObject);
begin
  FreeAndNil(BK1008);
end;

{ Reads the current base address, zoom multiplier and colour scheme from the
  global configuration and stores them in the module-level variables.
  If the back-buffer already exists (runtime config change), a full repaint
  is triggered immediately. }
procedure ApplyK1008Config;
var
  ActiveScheme: TSchemeType;
begin
  K1008BaseAddress := GetK1008BaseAddress;
  K1008Multiple    := GetK1008Multiple;
  if GetK1008UseConsoleColors then
  begin
    ActiveScheme    := GetActiveScheme;
    K1008PixelColor := GetSchemeFontColor(ActiveScheme);
    K1008BackColor  := GetSchemeBkColor(ActiveScheme);
  end
  else
  begin
    K1008PixelColor := BGRAWhite;
    K1008BackColor  := BGRABlack;
  end;

  { If the bitmap already exists (config changed at runtime), repaint with
    the new colours so the screen updates immediately. During InitK1008 this
    guard is false because BK1008 has already been freed before we get here. }
  if Assigned(BK1008) then
    RefreshK1008;
end;

end.
