unit utapesave;
{
  Last update Hans Otten, August 1 2023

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
KIM tape format

Save 1800

17F9 ID
17F5, 6 SAL SAH
data
checksum word, sum of all databytes  and address bytes

0000 at pointl, pointh

return to monitor via jmp 1c4f


Load 1873

read ID

compare request ID
00 : read anyway
FF : ignore start address, load to SAL, SAH

load startaddress SAL, SAH
load data
load checksum word

load ok:
0000 at pointl, pointh

load error
ffff at pointl, pointh

return to monitor via jmp 1c4f
}


{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, Buttons,
  ExtCtrls, LCLtype, Menus, FileUtil, LCLIntf  ;
type

  { TFTapeSave }

  TFTapeSave = class(TForm)
    btapesavedialog: TSpeedButton;
    Btapesave: TButton;
    BtapesaveExit: TButton;
    eTapeSaveName: TEdit;
    eTapeEndAddress: TEdit;
    etapeID: TEdit;
    eTapeStartAddress: TEdit;
    Label1: TLabel;
    Label2: TLabel;
    Ltapesavename: TLabel;
    ltapeID: TLabel;
    TapeSaveDialog: TSaveDialog;
    procedure BtapesaveClick(Sender: TObject);
    procedure btapesavedialogClick(Sender: TObject);
    procedure BtapesaveExitClick(Sender: TObject);
    procedure FormActivate(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private

  public

  end;

var
  FTapeSave: TFTapeSave;


implementation

uses ukim1 ;

var
  tapesavefileopen : boolean ;
  tapesavefile : file of byte ;
  ID, startaddress, endaddress : integer ;

{$R *.lfm}

{ TFTapeSave }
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
  FTapeSave.visible := false ;
end ;


procedure TFTapeSave.FormActivate(Sender: TObject);
begin
  tapeOK := false ;
  ID := memory[$17F9] ;
  startaddress := memory[$17F5] + (memory[$17F6]*256) ;
  endaddress   := memory[$17F7] + (memory[$17F8]*256) ;
  etapeID.text := inttohex(ID,2) ;
  eTapeStartAddress.text := inttohex(startaddress,4) ;
  eTapeEndAddress.text   := inttohex(endaddress,4) ;
  eTapeSaveName.text := '' ;
  if tapesavefileopen
     then
       begin
         tapesavefileopen := false ;
         {$I-}
         closefile(tapesavefile) ;
         {$I-}
       end;
end;

procedure TFTapeSave.FormCreate(Sender: TObject);
begin
  ShowInTaskBar := stAlways ;
  tapesavefileopen := false ;
  borderIcons := [biSystemMenu,biMaximize] ;
end;

procedure TFTapeSave.BtapesaveClick(Sender: TObject);
var
  boxstyle,
  reply      : integer ;
  question   : Pchar ;
  cnt        : integer ;
  checksum   : integer ;
  mbyte      : byte ;

begin
  tapeOK := false ;

  { save memory to tape }
  if tapesavefileOpen
    then
      begin
        tapesavefileopen := false ;
        {$I-}
        closefile(tapesavefile) ;
        {$I-}
      end;

  if fileExists(TapeSaveDialog.filename)
      then
        begin
          BoxStyle := MB_ICONQUESTION + MB_YESNO;
          question := Pchar('Overwrite existing file ' +
                             TapeSaveDialog.filename + ' ?') ;
          Reply := Application.MessageBox(question, 'File exists',BoxStyle);
          if reply <> IDYES
            then
              exit
        end ;
  try
    assignfile(tapesavefile ,TapeSaveDialog.filename) ;
  except
    on E: EInOutError do
      begin
        ShowMessage('Error opening '
                     + TapeSaveDialog.filename + ' '
                     + ' ' + E.Message);
        exit ;
      end
  end;
  {$I-}
  rewrite(tapesavefile) ;
  {$I+}
  tapesavefileOpen := true ;
  if endaddress <= startaddress
    then
      begin
        ShowMessage('End address should be higher than start address') ;
        ReportTapeStatus ;
        exit ;
      end ;
  { tape binary file 2A ID SAL SAH EAL EAH <data> 2F CHKL CHKH }
  { dump ID and start and end adddress }
  checksum := 0 ;
  { Start character }
  write(tapesavefile, $2A) ;
  write(tapesavefile, ID) ;
  checksum := checksum
              + startaddress mod 256 + startaddress div 256
              + endaddress mod 256 + endaddress div 256 ;
  write(tapesavefile, startaddress mod 256) ;
  write(tapesavefile, startaddress div 256) ;
  write(tapesavefile, endaddress mod 256) ;
  write(tapesavefile, endaddress div 256) ;
  for cnt := startaddress to endaddress do
    begin
      mbyte := memory[cnt] ;
      write(tapesavefile, mbyte) ;
      checksum := checksum + mbyte ;
    end ;
  write(tapesavefile, $2F) ;
  { checksum low, high }
  checksum := checksum and $FFFF ;
  write(tapesavefile, checksum mod 256 ) ;
  write(tapesavefile, checksum div 256 ) ;
  { end of tape character }
  for cnt := 1 to 2 do
    write(tapesavefile, $04) ;
  { close file }
  tapesavefileopen := false ;
  {$I-}
  closefile(tapesavefile) ;
  {$I-}
  tapeOK := true ;
  ReportTapeStatus ;
end;

procedure TFTapeSave.btapesavedialogClick(Sender: TObject);

begin
  if eTapeSaveName.text <> ''
    then
      TapeSaveDialog.filename :=  eTapeSaveName.text ;
  if TapeSaveDialog.execute
    then
      eTapeSaveName.text := ExtractFilename(TapeSaveDialog.filename) ;
end;



procedure TFTapeSave.BtapesaveExitClick(Sender: TObject);
begin
  FTapeSave.visible := false ;
  ReportTapeStatus ;
end;



end.

