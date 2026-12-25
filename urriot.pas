unit urriot;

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

{ manage registers of RRIOTs 6530-002 (KIM hardware) and 6530-003 (user) }



{ Second 6530

|  1700   |                | PAD2   | 6530-003 A Data Register            |
|  1701   |   Application  | PADD2  | 6530-003 A Data Direction Register  |
|  1702   |        I/O     | PBD2   | 6530-003 B Data Register            |
|  1703   |                | PBDD2  | 6530-003 B Data Direction Register  |
|  1704   |                |        | 6530-003 Interval Timer             |
|         | Interval Timer |        |   (See Section 1.6 of               |
|         |                |        |    Hardware Manual)                 |
|  170F   |                |        |

First 6530-002 KIM-1 internal use

Control of TTY

PB0 TTY out
PA7 TTY in

PB5 control  (used to suppress TTY/audio in)
(there is no PB6)
PB7   audio in/out

Display/keypad

PA0-PA6  to keyboard/led segments a-g  PA0 = a .. PA6 = g
PB1-4    to 74145 decoder ->

74145

O0 - 03 Keyboard
04 - O9 LED display 1 -6 on/off
}


{$mode objfpc}{$H+}

interface

uses
  Classes, strutils, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls;

type

  { Tfrriot }

  Tfrriot = class(TForm)
    brefrashrriot: TButton;
    Cbsegmenta: TCheckBox;
    Cbsegmentb: TCheckBox;
    Cbsegmentc: TCheckBox;
    Cbsegmentd: TCheckBox;
    Cbsegmente: TCheckBox;
    Cbsegmentf: TCheckBox;
    Cbsegmentg: TCheckBox;
    cbPA7ttyin: TCheckBox;
    CbPB0TTYout: TCheckBox;
    cbPB5control: TCheckBox;
    Elednumber: TEdit;
    ePB1PB4: TEdit;
    eO0O3: TEdit;
    eLEDdisplay6: TEdit;
    lLEDnumber: TLabel;
    cbPB7audio: TCheckBox;
    eCLK1T1: TEdit;
    eCLK1T2: TEdit;
    eCLK64T2: TEdit;
    eCLK8T1: TEdit;
    eCLK64T1: TEdit;
    eCLK8T2: TEdit;
    eCLK1024T1: TEdit;
    eCLK1024T2: TEdit;
    eCLKRDI1: TEdit;
    eCLKRDI2: TEdit;
    eCLKRDT1: TEdit;
    eCLKRDT2: TEdit;
    eSAD2r: TEdit;
    eSADr: TEdit;
    eSBD2: TEdit;
    eSBDr: TEdit;
    l4: TLabel;
    L74145: TLabel;
    Label1: TLabel;
    l0003: TLabel;
    lCLK1T2: TLabel;
    lCLK64T2: TLabel;
    lCLK8T1: TLabel;
    lCLK64T1: TLabel;
    lCLK8T2: TLabel;
    lCLK1024T1: TLabel;
    lCLK1204T2: TLabel;
    lCLKRDI1: TLabel;
    lCLKRDI2: TLabel;
    lCLKRDT1: TLabel;
    lCLKRDT2: TLabel;
    lpadd2: TLabel;
    lCLK1T1: TLabel;
    lPBDD2: TLabel;
    eSAD: TEdit;
    ePADD: TEdit;
    eSBD: TEdit;
    ePBDD: TEdit;
    eSAD2: TEdit;
    ePADD2: TEdit;
    eSBD2r: TEdit;
    ePBDD2: TEdit;
    ls: TLabel;
    lSADr: TLabel;
    lSBD2: TLabel;
    lSBDr: TLabel;
    lSBD2r: TLabel;
    l6530002: TLabel;
    l6530003: TLabel;
    lSAD: TLabel;
    lPADD: TLabel;
    lSBD: TLabel;
    lPBDD: TLabel;
    lSAD2: TLabel;
    procedure brefrashrriotClick(Sender: TObject);
    procedure cbPA7ttyinClick(Sender: TObject);
    procedure CbPB0TTYoutClick(Sender: TObject);
    procedure cbPB5controlClick(Sender: TObject);
    procedure cbPB7audioClick(Sender: TObject);
    procedure eCLK1T2EditingDone(Sender: TObject);
    procedure eCLK1T1EditingDone(Sender: TObject);
    procedure eCLK64T2EditingDone(Sender: TObject);
    procedure eCLK8T2EditingDone(Sender: TObject);
    procedure eCLK8T1EditingDone(Sender: TObject);
    procedure eCLK64T1EditingDone(Sender: TObject);
    procedure eCLK1024T2EditingDone(Sender: TObject);
    procedure eCLK1024T1EditingDone(Sender: TObject);
    procedure ePADD2EditingDone(Sender: TObject);
    procedure ePADDEditingDone(Sender: TObject);
    procedure ePB1PB4EditingDone(Sender: TObject);
    procedure ePBDD2EditingDone(Sender: TObject);
    procedure ePBDDEditingDone(Sender: TObject);
    procedure eSAD2EditingDone(Sender: TObject);
    procedure eSADEditingDone(Sender: TObject);
    procedure eSBD2EditingDone(Sender: TObject);
    procedure eSBDEditingDone(Sender: TObject);
    procedure FormCreate(Sender: TObject);

  private

  public

  end;

var
  frriot: Tfrriot;

implementation

{$R *.lfm}

{ Tfrriot }

uses ukim1, udebugwindow ;

procedure  RefreshRRIOT ;
var
  PB, PBv : integer ;

begin

  with frriot do
    begin
      eSAD.text  := inttohex(SAD,2) ;
      eSADr.text := inttohex(Readmem(aSAD),2) ;
      ePADD.text := inttohex(PADD,2) ;
      eSBD.text  := inttohex(SBD,2) ;
      eSBDr.text := inttohex(Readmem(aSBD),2) ;
      ePBDD.text := inttohex(PBDD,2) ;

      eSAD2.text  := inttohex(SAD2,2) ;
      eSAD2r.text := inttohex(Readmem(aSAD2),2) ;
      ePADD2.text := inttohex(PADD2,2) ;
      eSBD2.text  := inttohex(SBD2,2) ;
      eSBD2r.text := inttohex(Readmem(aSBD2),2) ;
      ePBDD2.text := inttohex(PBDD2,2) ;

      { reading the counter register would clear the timeout flag }
      CLKRDI1 := Readmem(aCLKRDI1) ;
      CLKRDT1 := Timer002.Counter ;
      CLKRDI2 := Readmem(aCLKRDI2) ;
      CLKRDT2 := Timer003.Counter ;

      eCLK1T1.text  := inttohex(CLK1T1,2) ;
      eCLK8T1.text  := inttohex(CLK8T1,2) ;
      eCLK64T1.text := inttohex(CLK64T1,2) ;
      eCLK1024T1.text  := inttohex(CLK1024T1,2) ;
      eCLKRDI1.text := inttohex(CLKRDI1,2) ;
      eCLKRDT1.text := inttohex(CLKRDT1,2) ;

      eCLK1T2.text  := inttohex(CLK1T2,2) ;
      eCLK8T2.text  := inttohex(CLK8T2,2) ;
      eCLK64T2.text := inttohex(CLK64T2,2) ;
      eCLK1024T2.text  := inttohex(CLK1024T2,2) ;
      eCLKRDI2.text := inttohex(CLKRDI2,2) ;
      eCLKRDT2.text := inttohex(CLKRDT2,2) ;

      { 74145 outputs O0-O9 }

      { PB1 to PB4 }
      PB := (SBD shr 1) and $0F ;
      PBv := (1 shl PB) xor $FFFF  ;
      ePB1PB4.text := inttobin(PB,4,0)  ;

      eO0O3.text := inttobin(PBv,4,0) ;
      eLEDdisplay6.text := inttobin(PBv shr 4,6,0 ) ;
      if (PB > 3) and (PB < 10)
        then
          PB := PB -3
        else
          PB := 0 ;
      eLEDnumber.text := inttostr(PB) ;

      { LED segments PA0 - PA6 }
      Cbsegmenta.checked := (SAD and $01) <> 0 ;
      Cbsegmentb.checked := (SAD and $02) <> 0 ;
      Cbsegmentc.checked := (SAD and $04) <> 0 ;
      Cbsegmentd.checked := (SAD and $08) <> 0 ;
      Cbsegmente.checked := (SAD and $10) <> 0 ;
      Cbsegmentf.checked := (SAD and $20) <> 0 ;
      Cbsegmentg.checked := (SAD and $40) <> 0 ;

      { PA7 TTY in}
      cbPA7ttyin.checked := (SAD and $80) <> 0 ;

      { PB0 TTY out }
      CbPB0TTYout.checked  := (SBD and $01) <> 0 ;
      cbPB5control.checked := (SBD and $20) <> 0 ;
      cbPB7audio.checked   := (SBD and $80) <> 0 ;
    end;
end;

procedure Tfrriot.FormCreate(Sender: TObject);
begin
  ShowInTaskBar := stAlways ;
  borderIcons := [biSystemMenu,biMaximize] ;
  RefreshRRIOT ;
end;

procedure Tfrriot.brefrashrriotClick(Sender: TObject);
begin
    RefreshRRIOT ;
end;

procedure Tfrriot.cbPA7ttyinClick(Sender: TObject);
begin
  if cbPA7ttyin.checked
    then
      SAD := SAD or $80
    else
      SAD := SAD and $7F ;
end;

procedure Tfrriot.CbPB0TTYoutClick(Sender: TObject);
begin
    { set PB0 in SBD to checked value }
  if CbPB0TTYout.checked
    then
      SBD := SBD or $01
    else
      SBD := SBD and $FE ;
end;

procedure Tfrriot.cbPB5controlClick(Sender: TObject);
begin
    { set PB5 in SBD to checked value }
  if cbPB5control.checked
    then
      SBD := SBD or $20
    else
      SBD := SBD and $DF ;
end;

procedure Tfrriot.cbPB7audioClick(Sender: TObject);
begin
  if cbPB7audio.checked
    then
      SBD := SBD or $80
    else
      SBD := SBD and $7F ;
end;

procedure Tfrriot.eCLK1T2EditingDone(Sender: TObject);
var
  dbyte : integer = 0 ;

begin
    if ValidateHexByte(dbyte, eCLK1T2.text)
    then
      CLK1T2 := dbyte
    else
      eCLK1T2.text  := inttohex(CLK1T2,2) ;
end;

procedure Tfrriot.eCLK1T1EditingDone(Sender: TObject);
var
  dbyte : integer = 0 ;

begin
    if ValidateHexByte(dbyte, eCLK1T1.text)
    then
      CLK1T1 := dbyte
    else
      eCLK1T1.text  := inttohex(CLK1T1,2) ;
end;

procedure Tfrriot.eCLK64T2EditingDone(Sender: TObject);
var
  dbyte : integer = 0 ;

begin
    if ValidateHexByte(dbyte, eCLK64T2.text)
    then
      CLK64T2 := dbyte
    else
      eCLK64T2.text  := inttohex(CLK64T2,2) ;
end;

procedure Tfrriot.eCLK8T2EditingDone(Sender: TObject);
var
  dbyte : integer = 0 ;

begin
    if ValidateHexByte(dbyte, eCLK8T2.text)
    then
      CLK8T2 := dbyte
    else
      eCLK8T2.text  := inttohex(CLK8T2,2) ;
end;

procedure Tfrriot.eCLK8T1EditingDone(Sender: TObject);
var
  dbyte : integer = 0 ;

begin
    if ValidateHexByte(dbyte, eCLK8T1.text)
    then
      CLK8T1 := dbyte
    else
      eCLK8T1.text  := inttohex(CLK8T1,2) ;
end;

procedure Tfrriot.eCLK64T1EditingDone(Sender: TObject);
var
  dbyte : integer = 0 ;

begin
    if ValidateHexByte(dbyte, eCLK64T1.text)
    then
      CLK64T1 := dbyte
    else
      eCLK64T1.text  := inttohex(CLK64T1,2) ;
end;

procedure Tfrriot.eCLK1024T2EditingDone(Sender: TObject);
var
  dbyte : integer = 0 ;

begin
    if ValidateHexByte(dbyte, eCLK1024T2.text)
    then
      CLK1024T2 := dbyte
    else
      eCLK1024T2.text  := inttohex(CLK1024T2,2) ;
end ;

procedure Tfrriot.eCLK1024T1EditingDone(Sender: TObject);
var
  dbyte : integer = 0 ;

begin
    if ValidateHexByte(dbyte, eCLK1024T1.text)
    then
      CLK1024T1 := dbyte
    else
      eCLK1024T1.text  := inttohex(CLK1024T1,2) ;
end;

procedure Tfrriot.ePADD2EditingDone(Sender: TObject);
var
  dbyte : integer = 0 ;

begin
    if ValidateHexByte(dbyte, ePADD2.text)
    then
      PADD2 := dbyte
    else
      ePADD2.text  := inttohex(PADD2,2) ;
end;

procedure Tfrriot.ePADDEditingDone(Sender: TObject);
var
  dbyte : integer = 0 ;

begin
    if ValidateHexByte(dbyte, ePADD.text)
    then
      PADD := dbyte
    else
      ePADD.text  := inttohex(PADD,2) ;
end;

procedure Tfrriot.ePB1PB4EditingDone(Sender: TObject);
var
  dbyte : integer = 0 ;

begin
  if ValidateHexByte(dbyte, ePB1PB4.text)
    then
      begin
        { mask and shift PB1 top PB4 back to SBD }
        dbyte := dbyte shl 1 ;
        { mask out PB1 to PB4 in SBD }
        SBD := SBD and $E1 ;
        { and PB1 to PB4 in }
        SBD := SBD or dbyte ;
      end
    else
      ePB1PB4.text  := '0000' ;
end;

procedure Tfrriot.ePBDD2EditingDone(Sender: TObject);
var
  dbyte : integer = 0 ;

begin
    if ValidateHexByte(dbyte, ePBDD2.text)
    then
      PBDD2 := dbyte
    else
      ePBDD2.text  := inttohex(PBDD2,2) ;
end;

procedure Tfrriot.ePBDDEditingDone(Sender: TObject);
var
  dbyte : integer = 0 ;

begin
    if ValidateHexByte(dbyte, ePBDD.text)
    then
      PBDD := dbyte
    else
      ePBDD.text  := inttohex(PBDD,2) ;
end;

procedure Tfrriot.eSAD2EditingDone(Sender: TObject);
var
  dbyte : integer = 0 ;

begin
    if ValidateHexByte(dbyte, eSAD2.text)
    then
      SAD2 := dbyte
    else
      eSAD2.text  := inttohex(SAD2,2) ;
end;


procedure Tfrriot.eSADEditingDone(Sender: TObject);
var
  dbyte : integer = 0 ;

begin
    if ValidateHexByte(dbyte, eSAD.text)
    then
      SAD := dbyte
    else
      eSAD.text  := inttohex(SAD,2) ;
end;

procedure Tfrriot.eSBD2EditingDone(Sender: TObject);
var
  dbyte : integer = 0 ;

begin
    if ValidateHexByte(dbyte, eSBD2.text)
    then
      SBD2 := dbyte
    else
      eSBD2.text  := inttohex(SBD2,2) ;
end;

procedure Tfrriot.eSBDEditingDone(Sender: TObject);
var
  dbyte : integer = 0 ;

begin
    if ValidateHexByte(dbyte, eSBD.text)
    then
      SBD := dbyte
    else
      eSBD.text  := inttohex(SBD,2) ;
end;

end.

