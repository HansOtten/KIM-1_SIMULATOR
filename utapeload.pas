unit utapeload ;
{ Last update Hans Otten, 15 november 2022 }
{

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

  Implements KIM-1 memory layout, RAM, ROMs 002 and 003, and I/O devices
  Extra is Boot ROM at F000 and ACIA I/O at 1620, 1621
 }

{
KIM tape format

Save 1800

17F9 ID
17F5, 6 SAL SAH
data
checksum

0000 at pointl, pointh

return to monitor via jmp 1c4f


Load 1873

read ID

compare request ID
00 : read anyway
FF : ignore start address, load to SAL, SAH

load ok:
0000 at pointl, pointh

load error
ffff at pointl, pointh

return to monitor via jmp 1c4f
}



{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, Buttons;

type

  { TFTapeLoad }

  TFTapeLoad = class(TForm)
    Btapeload: TButton;
    Btapetomemory: TButton;
    btapeloaddialog: TSpeedButton;
    BtapesaveExit: TButton;
    eTapeEndAddress: TEdit;
    eTapeEndAddresstape: TEdit;
    etapeID: TEdit;
    etapeIDtape: TEdit;
    eTapeLoadName: TEdit;
    eTapeStartAddress: TEdit;
    eTapeStartAddresstape: TEdit;
    lfromkim: TLabel;
    lfromtape1: TLabel;
    LtapeEnd1: TLabel;
    ltapeID1: TLabel;
    Ltapestart: TLabel;
    LtapeEnd: TLabel;
    ltapeID: TLabel;
    Ltapeloadname: TLabel;
    Ltapestart1: TLabel;
    TapeLoadDialog: TOpenDialog;
    procedure BtapeloadClick(Sender: TObject);
    procedure btapeloaddialogClick(Sender: TObject);
    procedure BtapesaveExitClick(Sender: TObject);
    procedure BtapetomemoryClick(Sender: TObject);
    procedure FormActivate(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private

  public

  end;

var
  FTapeLoad: TFTapeLoad;

implementation

{$R *.lfm}




uses ukim1, uk1008 ;

{ TFTapeLoad }
var
  ID, startaddress, endaddress : integer ;
  IDtape, startaddresstape, endaddresstape : integer ;
  chktape, checksum : integer ;
  tapeloadfileopen : boolean ;
  tapeloadfile : file of byte ;
  tapebuffer   : array[0..65535] of byte ;

procedure ReportTapeStatus ;
begin
  { report status to KIM-1 }
  if tapeOK
    then
      begin
        memory[$FA] := $00 ;
        memory[$FB] := $00 ;
      end
    else
      begin
        memory[$FA] := $FF ;
        memory[$FB] := $FF ;
      end ;
  memory[$17F4] := $FF ;
  FTapeLoad.visible := false ;
end ;


procedure TFTapeLoad.BtapeloadClick(Sender: TObject);
var
  databyte : byte ;
  cnt : integer ;

begin
  tapeOK := false ;

 { save memory to tape }
  if tapeLoadfileOpen
    then
      begin
        tapeLoadfileopen := false ;
        {$I-}
        closefile(tapeloadfile) ;
        {$I-}
      end;
  try
    assignfile(tapeloadfile ,TapeLoadDialog.filename) ;
  except
    on E: EInOutError do
      begin
        ShowMessage('Error opening '
                     + TapeLoadDialog.filename + ' '
                     + ' ' + E.Message);
        exit ;
      end
  end;
  {$I-}
  reset(tapeloadfile) ;
  {$I+}
  if IOresult <> 0
    then
      begin
        ShowMessage('Error opening '
                    + eTapeLoadName.text);
        exit ;

      end;
  tapeLoadfileOpen := true ;
  { load binary tape file }
  { tape binary file 2A ID SAL SAH EAL EAH <data> 2F CHKL CHKH 04 }

  checksum := 0 ;
  read(tapeloadfile, databyte) ;
  if databyte <> $2A
    then
      begin
        ShowMessage('Not a KIM-1 tape file') ;
        exit ;
      end;
  read(tapeloadfile, databyte) ;
  IDtape := databyte ;
  read(tapeloadfile, databyte) ;
  startaddresstape := databyte ;
  checksum := checksum + databyte ;
  read(tapeloadfile, databyte) ;
  startaddresstape := startaddresstape   +  256 * databyte ;
  checksum := checksum + databyte ;
  read(tapeloadfile, databyte) ;
  endaddresstape :=  databyte ;
  checksum := checksum + databyte ;
  read(tapeloadfile, databyte) ;
  endaddresstape := endaddresstape +  256*databyte ;
  checksum := checksum + databyte ;
  databyte := 0 ;
  cnt := 0;
  while cnt < (endaddresstape - startaddresstape + 1) do
    begin
    read(tapeloadfile, databyte) ;
    checksum := checksum + databyte ;
    tapebuffer[startaddresstape + cnt] := databyte ;
    cnt := cnt + 1 ;
    end;
  read(tapeloadfile, databyte) ;
  if databyte <> $2F
    then
      begin
        ShowMessage('Not a KIM-1 tape file') ;
        exit ;
      end;
  read(tapeloadfile, databyte) ;
  chktape := databyte  ;
  read(tapeloadfile, databyte) ;
  chktape := chktape + databyte * 256 ;
  checksum := checksum and $FFFF ;
  if checksum <> chktape
    then
      begin
        ShowMessage('Error in checksum') ;
        exit
      end
  else if not eof(tapeloadfile)
    then
      begin
        tapeOK := true ;
        etapeIDtape.text := inttohex(IDtape, 2) ;
        eTapeStartAddresstape.text := inttohex(startaddresstape, 4) ;
        eTapeEndAddresstape.text := inttohex(endaddresstape,4) ;
      end ;
  CloseFile(tapeloadfile) ;
  tapeLoadfileOpen := false ;
  RefreshK1008 ;

end;

procedure TFTapeLoad.btapeloaddialogClick(Sender: TObject);
begin
    if eTapeLoadName.text <> ''
    then
      TapeLoadDialog.filename :=  eTapeLoadName.text ;
  if TapeLoadDialog.execute
    then
      eTapeLoadName.text := ExtractFilename(TapeLoadDialog.filename) ;
end;

procedure TFTapeLoad.BtapesaveExitClick(Sender: TObject);
begin
  begin
  FTapeLoad.visible := false ;
  ReportTapeStatus ;
end;
end;


procedure TFTapeLoad.BtapetomemoryClick(Sender: TObject);
var
  cnt, size, start : integer ;
begin
  if tapeOK
    then
      begin
        if (ID = 0) or (ID = IDtape)
          then
            start := startaddresstape
        else if ID = $FF
          then
            start := startaddress
        else
           begin
             ShowMessage('Tape ID not requested ID, change to other file or ID') ;
             exit ;
           end ;
        size :=  endaddresstape - startaddresstape + 1 ;
        { tapebuffer to memory }
        for cnt := 0 to size do
          memory[start + cnt] := tapebuffer[startaddresstape + cnt] ;
      end ;
  FTapeLoad.visible := false ;
  ReportTapeStatus ;

end;

procedure TFTapeLoad.FormActivate(Sender: TObject);
begin
  tapeOK := false ;
  ID := memory[$17F9] ;
  startaddress := memory[$17F5] + (memory[$17F6]*256) ;
  endaddress   := memory[$17F7] + (memory[$17F8]*256) ;
  etapeID.text := inttohex(ID,2) ;
  eTapeStartAddress.text := inttohex(startaddress,4) ;
  eTapeEndAddress.text   := inttohex(endaddress,4) ;
  eTapeLoadName.text := '' ;
  if tapeloadfileopen
     then
       begin
         tapeloadfileopen := false ;
         {$I-}
         closefile(tapeloadfile) ;
         {$I-}
       end;

end;

procedure TFTapeLoad.FormCreate(Sender: TObject);
begin
  ShowInTaskBar := stAlways ;
  tapeLoadfileOpen := false ;
  borderIcons := [biSystemMenu,biMaximize] ;
end;

end.

