unit uloadK1008;

{
  Last update Hans Otten, October 4 2023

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
{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, Buttons;

type

  { TFloadk1008 }

  TFloadk1008 = class(TForm)
    Bloadk1008: TButton;
    bintok1008: TButton;
    Button1: TButton;
    ECheaderfilename: TEdit;
    LK1008filename: TLabel;
    mk1008loadstatus: TMemo;
    OpenDialogK1008: TOpenDialog;
    procedure bintok1008Click(Sender: TObject);
    procedure Bloadk1008Click(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure FormClose(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private

  public

  end;

var
  Floadk1008: TFloadk1008;

implementation

{$R *.lfm}


{ TFloadk1008 }

uses ukim1, uk1008 ;
const
  maxbuf = 8000 ;

type
  pixelcolor = (black,white) ;

var
  k1008cheaderfile : file of byte ;
  bitcount,
  pixelcnt,
  cnt,
  countb,
  countw : integer ;
  pixel,
  pixelk : byte ;
  K1008LoadfileOpen : boolean ;

var
  buffer : array[0..maxbuf] of byte ;

procedure InitK1008load ;
begin
    K1008LoadfileOpen := false ;
    Floadk1008.mk1008loadstatus.Lines.clear ;
end;

procedure Addpixel(pixelc : pixelcolor) ;
begin
  pixelk := pixelk shl 1 ;
  if pixelc = white
    then
      pixelk := pixelk or $01 ;
  inc(bitcount) ;
  if bitcount = 8
    then
      begin
        bitcount := 0 ;
        buffer[pixelcnt] := pixelk ;
        inc(pixelcnt) ;
        pixelk := 0
      end ;
end ;



procedure TFloadk1008.bintok1008Click(Sender: TObject);
begin
  if pixelcnt = maxbuf
    then
      begin
        for cnt := 0 to maxbuf -1 do
          memory[K1008BaseAddress + cnt] := buffer[cnt] ;
        RefreshK1008 ;
        mk1008loadstatus.lines.add('Image loaded to memory and K-1008') ;
      end
    else
      mk1008loadstatus.lines.add('Not a valid C header file') ;

end;

procedure TFloadk1008.Bloadk1008Click(Sender: TObject);
begin

  if OpenDialogK1008.filename = ''
    then
      begin
         ShowMessage('Error opening file' + OpenDialogK1008.filename ) ;
         exit ;
       end  ;
   { save memory to tape }
  if K1008LoadfileOpen
    then
      begin
        K1008LoadfileOpen := false ;
        {$I-}
        closefile(k1008cheaderfile) ;
        {$I+}
      end;
  {$I-}
  assignfile(k1008cheaderfile ,OpenDialogK1008.filename) ;
  {$I+}
  if IOResult <> 0
    then
      begin
        ShowMessage('Error opening ' + OpenDialogK1008.filename ) ;
        exit ;
      end  ;
  {$I-}
  reset(k1008cheaderfile) ;
  {$I+}
  if IOResult <> 0
    then
      begin
        ShowMessage('Error opening ' + OpenDialogK1008.filename ) ;
        exit ;
      end ;
  K1008LoadfileOpen := true ;

  { load header file in buffer }
  mk1008loadstatus.lines.add('Reading C header file '+ ECheaderfilename.text) ;
  bitcount := 0 ;
  pixelk := 0 ;
  pixelcnt := 0 ;
  countb := 0 ;
  countw := 0 ;
   for cnt := 1 to 6 do
    begin
      pixel := 0 ;
      while pixel <> ord(';') do
        read(k1008cheaderfile, pixel) ;
    end;
  pixel := 0 ;
  pixelcnt := 0 ;
  while pixel <> ord(';') do
    begin
      {read RGBA }
      for cnt := 1 to 4 do
        begin
          read(k1008cheaderfile, pixel) ;
          if cnt = 1
           then
             if pixel = ord('!')
               then
                 begin
                   inc(countb) ;
                   Addpixel(black) ;
                 end
          else if pixel = ord('`')
            then
              begin
                inc(countw) ;
                Addpixel(white) ;
              end ;
          if pixelcnt > maxbuf
            then
              begin
                ShowMessage('Not a valid C Header image ' + OpenDialogK1008.filename ) ;
                exit ;
              end  ;
         end;
    end ;
 if pixelcnt <> maxbuf
   then
     mk1008loadstatus.lines.add('Invalid K-1008 C header file') ;

  mk1008loadstatus.lines.add('C header file read '
                              + inttostr(countw) + ' white pixels, '
                              + inttostr(countb) + ' black pixels') ;

end;

procedure TFloadk1008.Button1Click(Sender: TObject);
begin
  if ECheaderfilename.text <> ''
    then
      OpenDialogK1008.filename :=  ECheaderfilename.text ;
  if OpenDialogK1008.execute
    then
      ECheaderfilename.text := ExtractFilename(OpenDialogK1008.filename) ;
end;

procedure TFloadk1008.FormClose(Sender: TObject);
begin
  InitK1008load  ;
end;

procedure TFloadk1008.FormCreate(Sender: TObject);
begin
  ShowInTaskBar := stAlways ;
  borderIcons := [biSystemMenu,biMaximize] ;
  InitK1008load ;
end;


end.

