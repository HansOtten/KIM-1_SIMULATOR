unit umainkim1sim;
{
  Last update Eduardo Casino, Hans Otten March 2026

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


{ Handle KIM keyboard and LED display and PA and PB ports }

{$mode objfpc}{$H+}                                                

interface

uses
   Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, Buttons,
   ExtCtrls, LCLtype, Menus, FileUtil, LCLIntf, LazSerial,
   {$IFDEF Windows}
     Windows
   {$ENDIF}
   {$IFDEF UNIX}
     BaseUnix
   {$ENDIF}
   ;

{ you can add units after this }
                                                   

  const
    version = 'KIM-1 Simulator V2.4.0 Hans Otten, Eduardo Casino 2019-2026' ;
    HighVersion = 2 ; { as shown on LED 5 and 6 at startup }
    Lowversion  = 4 ;

    maxbuf  = 64 ; {maximum number of multiparts in file }
 type
   Tleds = array[1 .. 7] of boolean ;   { LED segments a -g }
  { TfKIM1SIM }
  TfKIM1SIM = class(TForm)
    ImgMOS: TImage;
    istop: TImage;
    Irun: TImage;
    ImagePB7on: TImage;
    ImagePA5off: TImage;
    ImagePB0off: TImage;
    ImagePB4SwOn: TImage;
    ImagePB0SwOff: TImage;
    ImagePB1SwOn: TImage;
    ImagePB2SwOff: TImage;
    ImagePB2SwOn: TImage;
    ImagePB1SwOff: TImage;
    ImagePB0SwOn: TImage;
    ImagePB3SwOff: TImage;
    ImagePB4SwOff: TImage;
    ImagePB6SwOff: TImage;
    ImagePB5SwOff: TImage;
    ImagePB7SwOff: TImage;
    ImagePB4off: TImage;
    ImagePB3on: TImage;
    ImagePB5on: TImage;
    ImagePB1off: TImage;
    ImagePB2off: TImage;
    ImagePB6on: TImage;
    ImagePB3off: TImage;
    ImagePB5off: TImage;
    ImagePB6off: TImage;
    ImagePB7off: TImage;
    ImagePB1on: TImage;
    ImagePB0on: TImage;
    ImagePB2on: TImage;
    ImagePB7SwOn: TImage;
    ImagePB5SwOn: TImage;
    ImagePB6SwOn: TImage;
    ImagePB3SwOn: TImage;
    ImagePB4on: TImage;
    ImagePA6SwOn: TImage;
    ImagePA2SwOn: TImage;
    ImagePA7SwOn: TImage;
    ImagePA5SwOn: TImage;
    ImagePA4SwOff: TImage;
    ImagePA7SwOff: TImage;
    ImagePA5SwOff: TImage;
    ImagePA6SwOff: TImage;
    ImagePA5on: TImage;
    ImagePA3SwOff: TImage;
    ImagePA0on: TImage;
    ImagePA3off: TImage;
    ImagePA2on: TImage;
    ImagePA2off: TImage;
    ImagePA6on: TImage;
    ImagePA4off: TImage;
    ImagePA0SwOn: TImage;
    ImagePA7off: TImage;
    ImagePA1off: TImage;
    ImagePA0off: TImage;
    ImagePA6off: TImage;
    ImagePA7on: TImage;
    ImagePA1on: TImage;
    ImagePA3on: TImage;
    ImagePA4on: TImage;
    Imagekim1: TImage;
    ImagePA0SwOff: TImage;
    ImagePA1SwOn: TImage;
    ImagePA2SwOff: TImage;
    ImagePA4SwOn: TImage;
    ImagePA1SwOff: TImage;
    ImagePA3SwOn: TImage;
    lpanumber1: TStaticText;
    lpanumber2: TStaticText;
    lpanumber3: TStaticText;
    lpanumber4: TStaticText;
    lpanumber5: TStaticText;
    lpanumber6: TStaticText;
    lpanumber7: TStaticText;
    lpbnumber0: TStaticText;
    lpbnumber1: TStaticText;
    lpbnumber2: TStaticText;
    lpbnumber3: TStaticText;
    lpbnumber4: TStaticText;
    lpbnumber5: TStaticText;
    lpbnumber6: TStaticText;
    lpbnumber7: TStaticText;
    lpanumber0: TStaticText;
    SerialPort: TLazSerial;
    LPB: TStaticText;
    MainMenu: TMainMenu;
    MenuAbout: TMenuItem;
    MenuFile: TMenuItem;
    menuHelp: TMenuItem;
    MDebugger: TMenuItem;
    MStop: TMenuItem;
    MRun: TMenuItem;
    MLoadK1008: TMenuItem;
    MWsettings: TMenuItem;
    MenuWindows: TMenuItem;
    MCheckforUpdate: TMenuItem;
    mSettings: TMenuItem;
    MKIM1manual: TMenuItem;
    mtapeload: TMenuItem;
    mtapesave: TMenuItem;
    mwconsole: TMenuItem;
    mwfilesave: TMenuItem;
    mwfileload: TMenuItem;
    Mwsymboltable: TMenuItem;
    mrriot: TMenuItem;
    mprofiler: TMenuItem;
    Mwwatch: TMenuItem;
    Mwdebugger: TMenuItem;
    mHelpfile: TMenuItem;
    MTTYConsoleOff: TMenuItem;
    mloadtext: TMenuItem;
    msavetext: TMenuItem;
    mstopsavetext: TMenuItem;
    mTTYConsoleOn: TMenuItem;
    MFileLoad: TMenuItem;
    MFileSave: TMenuItem;
    MenuSimulator: TMenuItem;
    MExit: TMenuItem;
    MReset: TMenuItem;
    DialogOpenTextfile: TOpenDialog;
    OpenDialogBin: TOpenDialog;
    OpenDialogHEX: TOpenDialog;
    OpenDialog3Papertape: TOpenDialog;
    DialogSaveText: TSaveDialog;
    SaveDialogBIN: TSaveDialog;
    SaveDialogHEX: TSaveDialog;
    SaveDialogPapertape: TSaveDialog;
    Mdebug: TMenuItem;
    LPA: TStaticText;
    SelectDefaultDirectoryDialog: TSelectDirectoryDialog;
    tty_status: TStaticText;
    lrunstop: TStaticText;
    tty_switch: TSpeedButton;
    TTY_switch_on: TImage;
    keyboardbackgroundSSTon: TImage;
    keyDA: TSpeedButton;
    key8: TSpeedButton;
    key1: TSpeedButton;
    key2: TSpeedButton;
    key3: TSpeedButton;
    keySST: TSpeedButton;
    keyGO: TSpeedButton;
    keyST: TSpeedButton;
    keyRS: TSpeedButton;
    key9: TSpeedButton;
    keyA: TSpeedButton;
    keyB: TSpeedButton;
    key4: TSpeedButton;
    key5: TSpeedButton;
    key6: TSpeedButton;
    key7: TSpeedButton;
    key0: TSpeedButton;
    keyPC: TSpeedButton;
    keyPLUS: TSpeedButton;
    keyC: TSpeedButton;
    keyD: TSpeedButton;
    keyE: TSpeedButton;
    keyF: TSpeedButton;
    keyboardbackgroundSSToff: TImage;
    led1b: TImage;
    led1c: TImage;
    led1d: TImage;
    led1e: TImage;
    led1f: TImage;
    led6f: TImage;
    led5f: TImage;
    led4f: TImage;
    led3f: TImage;
    led2f: TImage;
    led6e: TImage;
    led5e: TImage;
    led4e: TImage;
    led3e: TImage;
    led2e: TImage;
    led6d: TImage;
    led5d: TImage;
    led4d: TImage;
    led3d: TImage;
    led2d: TImage;
    led6c: TImage;
    led5c: TImage;
    led4c: TImage;
    led3c: TImage;
    led2c: TImage;
    led6b: TImage;
    led5b: TImage;
    led4b: TImage;
    led3b: TImage;
    led2b: TImage;
    led6a: TImage;
    led5a: TImage;
    led4a: TImage;
    led3a: TImage;
    led2a: TImage;
    led2g: TImage;
    LED2: TImage;
    led1a: TImage;
    led6g: TImage;
    led5g: TImage;
    led4g: TImage;
    led3g: TImage;
    LED3: TImage;
    LED4: TImage;
    LED5: TImage;
    LED1: TImage;
    LED6: TImage;
    led1g: TImage;
    keyAD: TSpeedButton;
    TTY_switch_off: TImage;
    procedure AboutClick(Sender: TObject);
    procedure btty_switchONClick(Sender: TObject);
    procedure FormActivate(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure FormKeyPress(Sender: TObject; var Key: char);
    procedure Imagekim1Click(Sender: TObject);
    procedure ImagePA0SwOffClick(Sender: TObject);
    procedure ImagePA0SwOnClick(Sender: TObject);
    procedure ImagePA1SwOffClick(Sender: TObject);
    procedure ImagePA1SwOnClick(Sender: TObject);
    procedure ImagePA2SwOffClick(Sender: TObject);
    procedure ImagePA2SwOnClick(Sender: TObject);
    procedure ImagePA3SwOffClick(Sender: TObject);
    procedure ImagePA3SwOnClick(Sender: TObject);
    procedure ImagePA4SwOffClick(Sender: TObject);
    procedure ImagePA4SwOnClick(Sender: TObject);
    procedure ImagePA5SwOffClick(Sender: TObject);
    procedure ImagePA5SwOnClick(Sender: TObject);
    procedure ImagePA6SwOffClick(Sender: TObject);
    procedure ImagePA6SwOnClick(Sender: TObject);
    procedure ImagePA7SwOffClick(Sender: TObject);
    procedure ImagePA7SwOnClick(Sender: TObject);
    procedure ImagePB0SwOffClick(Sender: TObject);
    procedure ImagePB0SwOnClick(Sender: TObject);
    procedure ImagePB1SwOffClick(Sender: TObject);
    procedure ImagePB1SwOnClick(Sender: TObject);
    procedure ImagePB2SwOffClick(Sender: TObject);
    procedure ImagePB2SwOnClick(Sender: TObject);
    procedure ImagePB3SwOffClick(Sender: TObject);
    procedure ImagePB3SwOnClick(Sender: TObject);
    procedure ImagePB4SwOffClick(Sender: TObject);
    procedure ImagePB4SwOnClick(Sender: TObject);
    procedure ImagePB5SwOffClick(Sender: TObject);
    procedure ImagePB5SwOnClick(Sender: TObject);
    procedure ImagePB6SwOffClick(Sender: TObject);
    procedure ImagePB6SwOnClick(Sender: TObject);
    procedure ImagePB7SwOffClick(Sender: TObject);
    procedure ImagePB7SwOnClick(Sender: TObject);
    procedure ImgMOSClick(Sender: TObject);
    procedure IrunClick(Sender: TObject);
    procedure istopClick(Sender: TObject);
    procedure key0Click(Sender: TObject);
    procedure key1Click(Sender: TObject);
    procedure key2Click(Sender: TObject);
    procedure key3Click(Sender: TObject);
    procedure key4Click(Sender: TObject);
    procedure key5Click(Sender: TObject);
    procedure key6Click(Sender: TObject);
    procedure key7Click(Sender: TObject);
    procedure key8Click(Sender: TObject);
    procedure key9Click(Sender: TObject);
    procedure keyAClick(Sender: TObject);
    procedure keyADClick(Sender: TObject);
    procedure keyBClick(Sender: TObject);
    procedure keyCClick(Sender: TObject);
    procedure keyDAClick(Sender: TObject);
    procedure keyDClick(Sender: TObject);
    procedure keyEClick(Sender: TObject);
    procedure keyFClick(Sender: TObject);
    procedure keyGOClick(Sender: TObject);
    procedure keyPCClick(Sender: TObject);
    procedure keyPLUSClick(Sender: TObject);
    procedure keyRSClick(Sender: TObject);
    procedure keySSTClick(Sender: TObject);
    procedure keySTClick(Sender: TObject);
    procedure MCheckforUpdateClick(Sender: TObject);
    procedure MDebuggerClick(Sender: TObject);
    procedure MdefaultworkdirectoryClick(Sender: TObject);
    procedure menuAboutClick(Sender: TObject);
    procedure MExitClick(Sender: TObject);
    procedure MdebugClick(Sender: TObject);
    procedure MFileLoadClick(Sender: TObject);
    procedure MFileSaveClick(Sender: TObject);
    procedure mHelpfileClick(Sender: TObject);
    procedure MKIM1manualClick(Sender: TObject);
    procedure mloadfromtapeClick(Sender: TObject);
    procedure MLoadK1008Click(Sender: TObject);
    procedure mloadtextClick(Sender: TObject);
    procedure mprofilerClick(Sender: TObject);
    procedure MResetClick(Sender: TObject);
    procedure mrriotClick(Sender: TObject);
    procedure MRunClick(Sender: TObject);
    procedure msavetextClick(Sender: TObject);
    procedure mSettingsClick(Sender: TObject);
    procedure MStopClick(Sender: TObject);
    procedure mstopsavetextClick(Sender: TObject);
    procedure mtapeloadClick(Sender: TObject);
    procedure mtapesaveClick(Sender: TObject);
    procedure MTTYConsoleOffClick(Sender: TObject);
    procedure mTTYConsoleOnClick(Sender: TObject);
    procedure mwconsoleClick(Sender: TObject);
    procedure MwdebuggerClick(Sender: TObject);
    procedure mwfileloadClick(Sender: TObject);
    procedure mwfilesaveClick(Sender: TObject);
    procedure MWsettingsClick(Sender: TObject);
    procedure MwsymboltableClick(Sender: TObject);
    procedure MwwatchClick(Sender: TObject);
    procedure SerialPortRxData(Sender: TObject);
    procedure TTY_switch_offClick(Sender: TObject);
    procedure TTY_switch_onClick(Sender: TObject);

  private

  public
    procedure ApplySerialPortConfig;
    procedure SaveSerialPortConfig;
    procedure ApplySlowDownSetting;

  end;


const

{ KIM keypad keys 0 - $14  }
 KIMkeyAD   = $10 ; { address mode }
 KIMkeyDA   = $11 ; { data mode    }
 KIMkeyplus = $12 ; { step         }
 KIMkeyGO   = $13 ; { GO execute   }
 KIMkeyPC   = $14 ; { PC mode      }

 { not handled by KIM-1 ROM }
 KIMkeyST   = $15 ; { ST key -> NMI }
 KIMkeyRS   = $16 ; { RS key -> Reset }

type
  tbreaksetting = (normal,focal) ;

var
  fKIM1SIM: TfKIM1SIM ;

  SerialOut   : boolean ; {if false console used }
  first_run_TTY,
  TTY_on      : boolean ;   { equal to TTYorKeypad }
  SSTon       : boolean ;
  Addressmode : boolean ;
  SlowDown    : boolean ;

  SaveTextFile     : file of byte ;
  LoadTextFilename,
  SaveTExtFilename : string ;
  SaveTextOpen     : boolean ;
  KIMkeypressed    : boolean ;
  KIMkeynumber     : integer ;
  ResetKeyPressed  : boolean ;
  NMIKeyPressed    : boolean ;
  Stoprunkey       : boolean ;
  breaksetting     : tbreaksetting ;
  TapeHookEnabled : boolean ; {true if KIM tape routines 1800/1873 are trapped}

  procedure ShowLEDoff(lednumber : integer) ;
  procedure ShowHEXonLED(value, lednumber : integer) ;
  procedure ShowLED(lednumber : integer; segments : integer) ;
  procedure LED0toF(lednumber : integer; pattern : Tleds) ;

  procedure ShowPAleds(PAledstatus : integer) ;
  procedure ShowPBleds(PBledstatus : integer) ;

  function GetPAswitches : integer ;
  function GetPBswitches : integer ;
  procedure SwitchTTYon ;
  procedure SwitchTTYoff ;
  procedure DoMessages ;

implementation
{$R *.lfm}

uses
   uconsole, u6502CPU, udebugwindow, urriot, uwatchbreak,uprofiler,
   usymboltable, ukim1, ufilesave, ufileload, utapesave, utapeload, usettings,
   uk1008, uloadK1008, uconfig ;

procedure ShowPAleds(PAledstatus : integer) ;

begin
  with fKIM1SIM do
    begin
      if (PAledstatus AND $01) <> 0
        then
          begin
            ImagePA0On.visible  := true ;
            ImagePA0Off.visible := false ;
          end
        else
          begin
            ImagePA0On.visible :=  false;
            ImagePA0Off.visible:=  true ;
          end ;
      if (PAledstatus AND $02) <> 0
        then
          begin
            ImagePA1On.visible  := true ;
            ImagePA1Off.visible := false ;
          end
        else
          begin
            ImagePA1On.visible :=  false;
            ImagePA1Off.visible:=  true ;
          end ;
      if (PAledstatus AND $04) <> 0
        then
          begin
            ImagePA2On.visible  := true ;
            ImagePA2Off.visible := false ;
          end
        else
          begin
            ImagePA2On.visible :=  false;
            ImagePA2Off.visible:=  true ;
          end ;
      if (PAledstatus AND $08) <> 0
        then
          begin
            ImagePA3On.visible  := true ;
            ImagePA3Off.visible := false ;
          end
        else
          begin
            ImagePA3On.visible :=  false;
            ImagePA3Off.visible:=  true ;
          end ;
      if (PAledstatus AND $10) <> 0
        then
          begin
            ImagePA4On.visible  := true ;
            ImagePA4Off.visible := false ;
          end
        else
          begin
            ImagePA4On.visible :=  false;
            ImagePA4Off.visible:=  true ;
          end ;
      if (PAledstatus AND $20) <> 0
        then
          begin
            ImagePA5On.visible  := true ;
            ImagePA5Off.visible := false ;
          end
        else
          begin
            ImagePA5On.visible :=  false;
            ImagePA5Off.visible:=  true ;
          end ;
      if (PAledstatus AND $40) <> 0
        then
          begin
            ImagePA6On.visible  := true ;
            ImagePA6Off.visible := false ;
          end
        else
          begin
            ImagePA6On.visible :=  false;
            ImagePA6Off.visible:=  true ;
          end ;
      if (PAledstatus AND $80) <> 0
        then
          begin
            ImagePA7On.visible  := true ;
            ImagePA7Off.visible := false ;
          end
        else
          begin
            ImagePA7On.visible :=  false;
            ImagePA7Off.visible:=  true ;
          end ;
    end ;
end ;


procedure ShowPBleds(PBledstatus : integer) ;

begin
  with fKIM1SIM do
    begin
      if (PBledstatus AND $01) <> 0
        then
          begin
            ImagePB0On.visible  := true ;
            ImagePB0Off.visible := false ;
          end
        else
          begin
            ImagePB0On.visible :=  false;
            ImagePB0Off.visible:=  true ;
          end ;
      if (PBledstatus AND $02) <> 0
        then
          begin
            ImagePB1On.visible  := true ;
            ImagePB1Off.visible := false ;
          end
        else
          begin
            ImagePB1On.visible :=  false;
            ImagePB1Off.visible:=  true ;
          end ;
      if (PBledstatus AND $04) <> 0
        then
          begin
            ImagePB2On.visible  := true ;
            ImagePB2Off.visible := false ;
          end
        else
          begin
            ImagePB2On.visible :=  false;
            ImagePB2Off.visible:=  true ;
          end ;
      if (PBledstatus AND $08) <> 0
        then
          begin
            ImagePB3On.visible  := true ;
            ImagePB3Off.visible := false ;
          end
        else
          begin
            ImagePB3On.visible :=  false;
            ImagePB3Off.visible:=  true ;
          end ;
      if (PBledstatus AND $10) <> 0
        then
          begin
            ImagePB4On.visible  := true ;
            ImagePB4Off.visible := false ;
          end
        else
          begin
            ImagePB4On.visible :=  false;
            ImagePB4Off.visible:=  true ;
          end ;
      if (PBledstatus AND $20) <> 0
        then
          begin
            ImagePB5On.visible  := true ;
            ImagePB5Off.visible := false ;
          end
        else
          begin
            ImagePB5On.visible :=  false;
            ImagePB5Off.visible:=  true ;
          end ;
      if (PBledstatus AND $40) <> 0
        then
          begin
            ImagePB6On.visible  := true ;
            ImagePB6Off.visible := false ;
          end
        else
          begin
            ImagePB6On.visible :=  false;
            ImagePB6Off.visible:=  true ;
          end ;
      if (PBledstatus AND $80) <> 0
        then
          begin
            ImagePB7On.visible  := true ;
            ImagePB7Off.visible := false ;
          end
        else
          begin
            ImagePB7On.visible :=  false;
            ImagePB7Off.visible:=  true ;
          end ;
    end ;
end ;

function GetPAswitches : integer ;
var
  stat : integer ;

begin
  with fKIM1SIM do
    begin
      stat := 0 ;
      if ImagePA0SwOn.visible
        then
          stat := stat + $01 ;
      if ImagePA1SwOn.visible
        then
          stat := stat + $02 ;
      if ImagePA2SwOn.visible
        then
          stat := stat + $04 ;
      if ImagePA3SwOn.visible
        then
          stat := stat + $08 ;
      if ImagePA4SwOn.visible
        then
          stat := stat + $10 ;
      if ImagePA5SwOn.visible
        then
          stat := stat + $20 ;
      if ImagePA6SwOn.visible
        then
          stat := stat + $40 ;
      if ImagePA7SwOn.visible
        then
          stat := stat + $80 ;
    end ;
   GetPAswitches := stat ;
end ;

function GetPBswitches : integer ;

var
  stat : integer ;

begin
  with fKIM1SIM do
    begin
      stat := 0 ;
      if ImagePB0SwOn.visible
        then
          stat := stat + $01 ;
      if ImagePB1SwOn.visible
        then
          stat := stat + $02 ;
      if ImagePB2SwOn.visible
        then
          stat := stat + $04 ;
      if ImagePB3SwOn.visible
        then
          stat := stat + $08 ;
      if ImagePB4SwOn.visible
        then
          stat := stat + $10 ;
      if ImagePB5SwOn.visible
        then
          stat := stat + $20 ;
      if ImagePB6SwOn.visible
        then
          stat := stat + $40 ;
      if ImagePB7SwOn.visible
        then
          stat := stat + $80 ;
    end ;
  GetPBswitches := stat ;
end;

procedure PAPABledswitchesOff ;

begin
  with fKIM1SIM do
    begin
      ImagePA0SwOff.visible := true ;
      ImagePA1SwOff.visible := true ;
      ImagePA2SwOff.visible := true ;
      ImagePA3SwOff.visible := true ;
      ImagePA4SwOff.visible := true ;
      ImagePA5SwOff.visible := true ;
      ImagePA6SwOff.visible := true ;
      ImagePA7SwOff.visible := true ;
      ImagePA0SwOn.visible := false ;
      ImagePA1SwOn.visible := false ;
      ImagePA2SwOn.visible := false ;
      ImagePA3SwOn.visible := false ;
      ImagePA4SwOn.visible := false ;
      ImagePA5SwOn.visible := false ;
      ImagePA6SwOn.visible := false ;
      ImagePA7SwOn.visible := false ;
      ImagePA0off.visible := true ;
      ImagePA1off.visible := true ;
      ImagePA2off.visible := true ;
      ImagePA3off.visible := true ;
      ImagePA4off.visible := true ;
      ImagePA5off.visible := true ;
      ImagePA6off.visible := true ;
      ImagePA7off.visible := true ;
      ImagePA0on.visible := false ;
      ImagePA1on.visible := false ;
      ImagePA2on.visible := false ;
      ImagePA3on.visible := false ;
      ImagePA4on.visible := false ;
      ImagePA5on.visible := false ;
      ImagePA6on.visible := false ;
      ImagePA7on.visible := false ;
      ImagePB0SwOff.visible := true ;
      ImagePB1SwOff.visible := true ;
      ImagePB2SwOff.visible := true ;
      ImagePB3SwOff.visible := true ;
      ImagePB4SwOff.visible := true ;
      ImagePB5SwOff.visible := true ;
      ImagePB6SwOff.visible := true ;
      ImagePB7SwOff.visible := true ;
      ImagePB0SwOn.visible := false ;
      ImagePB1SwOn.visible := false ;
      ImagePB2SwOn.visible := false ;
      ImagePB3SwOn.visible := false ;
      ImagePB4SwOn.visible := false ;
      ImagePB5SwOn.visible := false ;
      ImagePB6SwOn.visible := false ;
      ImagePB7SwOn.visible := false ;
      ImagePB0off.visible := true ;
      ImagePB1off.visible := true ;
      ImagePB2off.visible := true ;
      ImagePB3off.visible := true ;
      ImagePB4off.visible := true ;
      ImagePB5off.visible := true ;
      ImagePB6off.visible := true ;
      ImagePB7off.visible := true ;
      ImagePB0on.visible := false ;
      ImagePB1on.visible := false ;
      ImagePB2on.visible := false ;
      ImagePB3on.visible := false ;
      ImagePB4on.visible := false ;
      ImagePB5on.visible := false ;
      ImagePB6on.visible := false ;
      ImagePB7on.visible := false ;

   end ;

 end ;

procedure ShowLED(lednumber : integer; segments : integer) ;
var
  pattern : Tleds ;

begin
  { convert segments ( bit 0-7 to pattern array 1..7 of boolean }
  pattern[1] := (segments and $01 <> 0) ;
  pattern[2] := (segments and $02 <> 0) ;
  pattern[3] := (segments and $04 <> 0) ;
  pattern[4] := (segments and $08 <> 0) ;
  pattern[5] := (segments and $10 <> 0) ;
  pattern[6] := (segments and $20 <> 0) ;
  pattern[7] := (segments and $40 <> 0) ;

  Led0toF(lednumber,pattern) ;


end;

procedure LED0toF(lednumber : integer; pattern : Tleds) ;
begin

with fKIM1SIM do
  case lednumber of
    1: begin
         led1a.visible := pattern[1] ;
         led1b.visible := pattern[2] ;
         led1c.visible := pattern[3] ;
         led1d.visible := pattern[4] ;
         led1e.visible := pattern[5] ;
         led1f.visible := pattern[6] ;
         led1g.visible := pattern[7] ;
       end ;
    2: begin
         led2a.visible := pattern[1] ;
         led2b.visible := pattern[2] ;
         led2c.visible := pattern[3] ;
         led2d.visible := pattern[4] ;
         led2e.visible := pattern[5] ;
         led2f.visible := pattern[6] ;
         led2g.visible := pattern[7] ;
       end ;
    3: begin
         led3a.visible := pattern[1] ;
         led3b.visible := pattern[2] ;
         led3c.visible := pattern[3] ;
         led3d.visible := pattern[4] ;
         led3e.visible := pattern[5] ;
         led3f.visible := pattern[6] ;
         led3g.visible := pattern[7] ;
        end ;
     4: begin
          led4a.visible := pattern[1] ;
          led4b.visible := pattern[2] ;
          led4c.visible := pattern[3] ;
          led4d.visible := pattern[4] ;
          led4e.visible := pattern[5] ;
          led4f.visible := pattern[6] ;
          led4g.visible := pattern[7] ;
        end ;
     5: begin
          led5a.visible := pattern[1] ;
          led5b.visible := pattern[2] ;
          led5c.visible := pattern[3] ;
          led5d.visible := pattern[4] ;
          led5e.visible := pattern[5] ;
          led5f.visible := pattern[6] ;
          led5g.visible := pattern[7] ;
        end ;
     6: begin
          led6a.visible := pattern[1] ;
          led6b.visible := pattern[2] ;
          led6c.visible := pattern[3] ;
          led6d.visible := pattern[4] ;
          led6e.visible := pattern[5] ;
          led6f.visible := pattern[6] ;
          led6g.visible := pattern[7] ;
        end ;
     end ;

end ;

procedure ShowLEDoff(lednumber : integer) ;

var
  leds : Tleds ;

begin
  leds[1] := false ;
  leds[2] := false ;
  leds[3] := false ;
  leds[4] := false ;
  leds[5] := false ;
  leds[6] := false ;
  leds[7] := false ;
  LED0toF(lednumber, leds) ;
end;



procedure ShowLED0(lednumber : integer) ;

{0 = a b c d e f }

var
  leds : Tleds ;

begin
  leds[1] := true  ;
  leds[2] := true  ;
  leds[3] := true  ;
  leds[4] := true  ;
  leds[5] := true  ;
  leds[6] := true  ;
  leds[7] := false ;
  LED0toF(lednumber, leds) ;
end;

procedure ShowLED1(lednumber : integer) ;

{ 1 = b c  }

var
  leds : Tleds ;

begin
  leds[1] := false  ;
  leds[2] := true  ;
  leds[3] := true  ;
  leds[4] := false  ;
  leds[5] := false  ;
  leds[6] := false  ;
  leds[7] := false ;
  LED0toF(lednumber, leds) ;
end;

procedure ShowLED2(lednumber : integer) ;

{ 2 = a b d e g }

var
  leds : Tleds ;

begin
  leds[1] := true ;
  leds[2] := true ;
  leds[3] := false ;
  leds[4] := true ;
  leds[5] := true ;
  leds[6] := false ;
  leds[7] := true ;
  LED0toF(lednumber, leds) ;
end;

procedure ShowLED3(lednumber : integer) ;

{ 3 = a b c d g }

var
  leds : Tleds ;

begin
  leds[1] := true ;
  leds[2] := true ;
  leds[3] := true ;
  leds[4] := true ;
  leds[5] := false ;
  leds[6] := false ;
  leds[7] := true ;
  LED0toF(lednumber, leds) ;
end;

procedure ShowLED4(lednumber : integer) ;

{ 4 = b c f g }


var
  leds : Tleds ;

begin
  leds[1] := false ;
  leds[2] := true ;
  leds[3] := true ;
  leds[4] := false ;
  leds[5] := false ;
  leds[6] := true ;
  leds[7] := true ;
  LED0toF(lednumber, leds) ;
end;

procedure ShowLED5(lednumber : integer) ;

{ 5 = a c d f g }

var
  leds : Tleds ;

begin
  leds[1] := true ;
  leds[2] := false ;
  leds[3] := true ;
  leds[4] := true ;
  leds[5] := false ;
  leds[6] := true ;
  leds[7] := true ;
  LED0toF(lednumber, leds) ;
end;

procedure ShowLED6(lednumber : integer) ;

{ 6 = a c d e f g }

var
  leds : Tleds ;

begin
  leds[1] := true ;
  leds[2] := false ;
  leds[3] := true ;
  leds[4] := true ;
  leds[5] := true ;
  leds[6] := true ;
  leds[7] := true ;
  LED0toF(lednumber, leds) ;
end;

procedure ShowLED7(lednumber : integer) ;

{ 7 = a b c  }

var
  leds : Tleds ;

begin
  leds[1] := true ;
  leds[2] := true ;
  leds[3] := true ;
  leds[4] := false ;
  leds[5] := false ;
  leds[6] := false ;
  leds[7] := false ;
  LED0toF(lednumber, leds) ;
end;


procedure ShowLED8(lednumber : integer) ;

{ 8 = a b c d e f g  }

var
  leds : Tleds ;

begin
  leds[1] := true ;
  leds[2] := true ;
  leds[3] := true ;
  leds[4] := true ;
  leds[5] := true ;
  leds[6] := true ;
  leds[7] := true ;
  LED0toF(lednumber, leds) ;
end;

procedure ShowLED9(lednumber : integer) ;

{ 9 = a b c d f g }

var
  leds : Tleds ;

begin
  leds[1] := true ;
  leds[2] := true ;
  leds[3] := true ;
  leds[4] := true ;
  leds[5] := false ;
  leds[6] := true ;
  leds[7] := true ;
  LED0toF(lednumber, leds) ;
end;

procedure ShowLEDA(lednumber : integer) ;

{ a = a b c e f g }

var
  leds : Tleds ;

begin
  leds[1] := true ;
  leds[2] := true ;
  leds[3] := true ;
  leds[4] := false ;
  leds[5] := true ;
  leds[6] := true ;
  leds[7] := true ;
  LED0toF(lednumber, leds) ;
end;

procedure ShowLEDB(lednumber : integer) ;

{  b = c d e f g }

var
  leds : Tleds ;

begin
  leds[1] := false ;
  leds[2] := false ;
  leds[3] := true ;
  leds[4] := true ;
  leds[5] := true ;
  leds[6] := true ;
  leds[7] := true ;
  LED0toF(lednumber, leds) ;
end;

procedure ShowLEDC(lednumber : integer) ;

{  c = a d e f }

var
  leds : Tleds ;

begin
  leds[1] := true ;
  leds[2] := false ;
  leds[3] := false ;
  leds[4] := true ;
  leds[5] := true ;
  leds[6] := true ;
  leds[7] := false ;
  LED0toF(lednumber, leds) ;
end;
procedure ShowLEDD(lednumber : integer) ;

{ d = b c d e g }

var
  leds : Tleds ;

begin
  leds[1] := false ;
  leds[2] := true ;
  leds[3] := true ;
  leds[4] := true ;
  leds[5] := true ;
  leds[6] := false ;
  leds[7] := true ;
  LED0toF(lednumber, leds) ;
end;

procedure ShowLEDE(lednumber : integer) ;

{ e = a d e f g }

var
  leds : Tleds ;

begin
  leds[1] := true ;
  leds[2] := false ;
  leds[3] := false ;
  leds[4] := true ;
  leds[5] := true ;
  leds[6] := true ;
  leds[7] := true ;
  LED0toF(lednumber, leds) ;
end;

procedure ShowLEDF(lednumber : integer) ;

{ f = a e f g }

var
  leds : Tleds ;

begin
  leds[1] := true ;
  leds[2] := false ;
  leds[3] := false ;
  leds[4] := false ;
  leds[5] := true ;
  leds[6] := true ;
  leds[7] := true ;
  LED0toF(lednumber, leds) ;
end;


procedure ShowHEXonLED(value, lednumber : integer) ;

begin

  case value of
     0  : ShowLED0(lednumber) ;
     1  : ShowLED1(lednumber) ;
     2  : ShowLED2(lednumber) ;
     3  : ShowLED3(lednumber) ;
     4  : ShowLED4(lednumber) ;
     5  : ShowLED5(lednumber) ;
     6  : ShowLED6(lednumber) ;
     7  : ShowLED7(lednumber) ;
     8  : ShowLED8(lednumber) ;
     9  : ShowLED9(lednumber) ;
     10 : ShowLEDA(lednumber) ;
     11 : ShowLEDB(lednumber) ;
     12 : ShowLEDC(lednumber) ;
     13 : ShowLEDD(lednumber) ;
     14 : ShowLEDE(lednumber) ;
     15 : ShowLEDF(lednumber) ;
    end ;
  Application.ProcessMessages ;

end;

procedure ShowAddressOnlED(PC : integer) ;

{ show addres in hex on led 1 (MSB) to 4 (LSB) }
{
var cnt, R, L : integer ;
}
begin
{
  L := PC ;
  for cnt := 4 downto 1 do
    begin
      R := L mod 16 ;
      L := L DIV 16 ;
      ShowHexOnlED(R,cnt) ;
    end;
}
pc := pc ;
end;

Procedure ShowDataonLED(data : integer) ;

{ Show Data on led 5 (MSB) and 6 (LSB) }
{
var
  leddata : integer ;
}
begin
  {

  leddata := (data div 16) ;

  ShowHexOnlED(leddata,5) ;
  leddata := (data mod 16) ;
  ShowHexOnlED(leddata, 6) ;
  }
  data := data ;
end ;

procedure ResetKIMPressed ;
begin

  Resetkeypressed := true ;
  { RS KIM-1 = RESET }
end;

procedure NMIKIMPressed ;
begin

  NMIkeypressed := true ;
  { ST KIM-1 = NMI }
end;

procedure STTKIMPressed ;

begin
  { ST KIM-1 = NMI  }
end;

procedure DoMessages ;
begin
  Application.ProcessMessages ;
end;

procedure KIMkeyboardCommand(KIMKey : integer) ;
begin
  KIMKeyPressed := false ;
  if KIMkey < $15
    then
      begin
        KIMKeyPressed := true ;
        KIMkeynumber  := kimkey ;
      end
   else if KIMkey = KIMkeyRS
     then
       ResetKIMPressed
   else if KIMkey = KIMkeyST
     then
       NMIKIMPressed ;
end ;

{ perform KIM keyboard commands

              [0] to [F]  -   Sixteen keys used to define the hex code
                        of address or data

              [AD]  -   selects the address entry mode

              [DA]  -   selects the data entry mode

              [+]   -   increments the address by +1 but does
                        not change theJY5HN-BVFDE-R45T6-YUJHN-BFVDE entry mode

              [PC]  -   recalls the address stored in the Program
                        Counter locations (PCH, PCL) to the display

              [RS]  -   causes a total system reset and a return to
                        the control of the operating program

              [GO]  -   causes program execution to begin starting
                        at the address shown on the display

              [ST]  -   terminates the execution of  a program and
                        causes a return to the control of the
                        operating program
}
{
var

  data : integer ;

begin

  case KIMKeyPressed of
     0 ..15   : begin
                   if Addressmode
                     then                   SetZero((A = 0) ;

                       begin
                         PC := (PC * 16 + KimKeyPressed) and $FFFF ;
                       end
                     else
                       begin
                         data := (ReadMem(PC) * 16 + KimKeyPressed) and $FF ;
                         WriteMem(PC,data) ;
                       end;
                  ShowAddressOnlED(PC) ;
                  data := ReadMem(PC) ;
                  ShowDataOnLED(data) ;
                end;
     KIMKeyAD :
                begin
                  ShowAddressOnlED(PC) ;
                  Addressmode := true
                end;
      KIMKeyDA :
                begin
                  data := ReadMem(PC) ;
                  Addressmode := false ;
                  ShowDataOnLED(data) ;
                end;
     KIMKeyPlus:
                begin
                  PC := PC + 1 ;
                  ShowAddressOnlED(PC) ;
                  data := ReadMem(PC) ;
                  ShowDataOnLED(data) ;
                end ;

  end;
end ;
}


procedure TfKIM1SIM.keySSTClick(Sender: TObject);

begin
  if SSTon
    then
      begin
        SSton := false ;
        keyboardbackgroundSSton.visible := false ;
        keyboardbackgroundSStoff.visible := true ;
      end
    else
      begin
        SSton := true ;
        keyboardbackgroundSSton.visible := true ;
        keyboardbackgroundSStoff.visible := false ;
        ShowMessage('SST key not emulated, use the debugger') ;
        Fdebugwindow.visible := true ;
      end ;
end;


procedure TfKIM1SIM.FormActivate(Sender: TObject);
  { form gets focus again }

begin
  { with the serial port in use only the TTY switch sets the TTY mode }
  if SerialOut
    then
      exit ;
  if not Fconsole.visible
    then
      begin
        TTY_on := false ;
        first_run_TTY := true ;
        tty_switch_on.visible  := false ;
        tty_switch_off.visible := true ;
       end
  else
    begin
      TTY_on := true ;
      tty_switch_on.visible  := true ;
      tty_switch_off.visible := false ;
    end
end;

procedure TfKIM1SIM.FormClose(Sender: TObject;
  var CloseAction: TCloseAction);
begin
  CloseAction := caFree ;
  stoprun := true ;
  stoprunkey := true ;
end;

procedure TfKIM1SIM.AboutClick(Sender: TObject);
begin
  ShowMessage(version) ;
end;

procedure TfKIM1SIM.btty_switchONClick(Sender: TObject);
begin
  SwitchTTYon
end;

procedure LEDdisplayOff ;

begin
  { cleardisplay }


end;

procedure WelcomeMessage ;

begin
  { show message }
  ShowHEXonLED(6, 1) ;
  ShowHEXonLED(5, 2) ;
  ShowHEXonLED(0, 3) ;
  ShowHEXonLED(2, 4) ;

  ShowHEXonLED(Highversion, 5) ;
  ShowHEXonLED(LowVersion, 6) ;

end;

procedure TfKIM1SIM.FormCreate(Sender: TObject);
begin
  LoadSimulatorConfig ;
  SetCurrentDir(GetDefaultDirectory) ;
  ApplySerialPortConfig;
  borderIcons := [biSystemMenu,biMaximize] ;
  ResetKIM1 ;
  ApplyK1008Config ;
  PAPABledswitchesOff ;
  Addressmode := true ;
  SSTon := false ;
  TTY_on := false ;
  TapeHookEnabled := GetTapeEnabled ;
  loadtextopen := false ;
  savetextopen := false ;
  keyboardbackgroundSStoff.visible := true ;
  keyboardbackgroundSSton.visible := false ;
  tty_switch_off.visible := false ;
  tty_switch_on.visible := true ;
  ResetKeypressed := false ;
  NMIKeypressed := false ;
  Irun.visible := true ;
  Istop.visible := false ;
  WelcomeMessage ;
  fKIM1SIM.caption := version ;
  SerialOut := false ;
  keyDA.sendtoback ;
  key8.sendtoback ;
  key1.sendtoback ;
  key2.sendtoback ;
  key3.sendtoback ;
  keySST.sendtoback ;
  keyGO.sendtoback ;
  keyST.sendtoback ;
  keyRS.sendtoback ;
  key9.sendtoback ;
  keyA.sendtoback ;
  keyB.sendtoback ;
  key4.sendtoback ;
  key5.sendtoback ;
  key6.sendtoback ;
  key7.sendtoback ;
  key0.sendtoback ;
  keyPC.sendtoback ;
  keyPLUS.sendtoback ;
  keyC.sendtoback ;
  keyD.sendtoback ;
  keyE.sendtoback ;
  keyF.sendtoback ;

  k1008enabled := false ;
  ApplySlowDownSetting ;

end;

procedure TfKIM1SIM.ApplySlowDownSetting;
begin
  SlowDown := GetSlowDown ;
end;

procedure TfKIM1SIM.ApplySerialPortConfig;
begin
  with SerialPort do
  begin
    Device      := GetSerialPort;
    BaudRate    := GetSerialBaudRate;
    DataBits    := GetSerialDataBits;
    StopBits    := GetSerialStopBits;
    Parity      := GetSerialParity;
    FlowControl := GetSerialFlowControl;
  end;
end;

procedure TfKIM1SIM.SaveSerialPortConfig;
begin
  with SerialPort do
  begin
    SetSerialPort(Device);
    SetSerialBaudRate(BaudRate);
    SetSerialDataBits(DataBits);
    SetSerialStopBits(StopBits);
    SetSerialParity(Parity);
    SetSerialFlowControl(FlowControl);
  end;
end;

procedure TfKIM1SIM.FormKeyPress(Sender: TObject; var Key: char);

 {
 0-9 : key 0 - 9
 a-f : key A - F
 A-F : key A - F
 +   : +
 <   : AD
 >   : DA
 P   : PC
 G   : GO
 S   : ST
 R   : RS
 G   : GO
 S   : ST
 R   : RS
 }

var
  KIMkey : integer ;

begin
  KIMkeypressed := false ;

  KIMkey := -1 ;
  if key in ['0' ..'9'] then
    KIMkey := ord(key) - ord('0')
  else if key in ['A' ..'F'] then
    KIMkey := ord(key)-ord('A') + 10
  else if  key in ['a' ..'f'] then
    KIMkey := ord(key) - ord('a')  + 10
  else if key = '<' then
    KIMkey := KIMkeyAD
  else if key = '>' then
    KIMkey := KIMkeyDA
  else if ((key = 'P') or (key ='p')) then
    KIMkey := KIMkeyPC
  else if key = '+' then
    KIMkey := KIMkeyplus
  else if ((key = 'G') or (key ='g')) then
    KIMkey := KIMkeyGO
  else if ((key = 'S') or (key ='s')) then
    KIMkey := KIMkeyST
  else if ((key = 'R') or (key ='r')) then
    KIMkey := KIMkeyRS ;
 { ignore other keys }
 if KIMKey = KIMkeyRS then
   ResetKIMPressed
 else if KIMKey = KIMkeyST then
   STTKIMPressed
 else if (KIMkey > -1)
   then
     begin
       KIMkeypressed := true ;
       KIMkeynumber := KIMkey
     end;
end;

procedure TfKIM1SIM.Imagekim1Click(Sender: TObject);
begin
  ShowMessage('My first KIM-1, 1978') ;
end;

procedure TfKIM1SIM.ImagePA0SwOffClick(Sender: TObject);
begin
  ImagePA0SwOff.visible := false ;
  ImagePA0SwOn.visible := true ;
end;

procedure TfKIM1SIM.ImagePA0SwOnClick(Sender: TObject);
begin
  ImagePA0SwOff.visible := true ;
  ImagePA0SwOn.visible := false  ;
end;

procedure TfKIM1SIM.ImagePA1SwOffClick(Sender: TObject);
begin
  ImagePA1SwOff.visible := false ;
  ImagePA1SwOn.visible := true ;
end;

procedure TfKIM1SIM.ImagePA1SwOnClick(Sender: TObject);
begin
  ImagePA1SwOff.visible := true ;
  ImagePA1SwOn.visible := false  ;
end;

procedure TfKIM1SIM.ImagePA2SwOffClick(Sender: TObject);
begin
  ImagePA2SwOff.visible := false ;
  ImagePA2SwOn.visible := true ;
end;

procedure TfKIM1SIM.ImagePA2SwOnClick(Sender: TObject);
begin
  ImagePA2SwOff.visible := true ;
  ImagePA2SwOn.visible := false  ;
end;

procedure TfKIM1SIM.ImagePA3SwOffClick(Sender: TObject);
begin
  ImagePA3SwOff.visible := false ;
  ImagePA3SwOn.visible := true ;
end;

procedure TfKIM1SIM.ImagePA3SwOnClick(Sender: TObject);
begin
  ImagePA3SwOff.visible := true ;
  ImagePA3SwOn.visible := false  ;
end;

procedure TfKIM1SIM.ImagePA4SwOffClick(Sender: TObject);
begin
  ImagePA4SwOff.visible := false ;
  ImagePA4SwOn.visible := true ;
end;

procedure TfKIM1SIM.ImagePA4SwOnClick(Sender: TObject);
begin
  ImagePA4SwOff.visible := true ;
  ImagePA4SwOn.visible := false
end;

procedure TfKIM1SIM.ImagePA5SwOffClick(Sender: TObject);
begin
  ImagePA5SwOff.visible := false ;
  ImagePA5SwOn.visible := true ;
end;

procedure TfKIM1SIM.ImagePA5SwOnClick(Sender: TObject);
begin
  ImagePA5SwOff.visible := true ;
  ImagePA5SwOn.visible := false  ;
end;

procedure TfKIM1SIM.ImagePA6SwOffClick(Sender: TObject);
begin
  ImagePA6SwOff.visible := false ;
  ImagePA6SwOn.visible := true ;
end;

procedure TfKIM1SIM.ImagePA6SwOnClick(Sender: TObject);
begin
  ImagePA6SwOff.visible := true ;
  ImagePA6SwOn.visible := false  ;
end;

procedure TfKIM1SIM.ImagePA7SwOffClick(Sender: TObject);
begin
  ImagePA7SwOff.visible := false ;
  ImagePA7SwOn.visible := true ;
end;

procedure TfKIM1SIM.ImagePA7SwOnClick(Sender: TObject);
begin
  ImagePA7SwOff.visible := true ;
  ImagePA7SwOn.visible := false  ;
end;

procedure TfKIM1SIM.ImagePB0SwOffClick(Sender: TObject);
begin
  ImagePB0SwOff.visible := false ;
  ImagePB0SwOn.visible := true ;
end;

procedure TfKIM1SIM.ImagePB0SwOnClick(Sender: TObject);
begin
  ImagePB0SwOff.visible := true ;
  ImagePB0SwOn.visible := false
end;

procedure TfKIM1SIM.ImagePB1SwOffClick(Sender: TObject);
begin
  ImagePB1SwOff.visible := false ;
  ImagePB1SwOn.visible := true
end;

procedure TfKIM1SIM.ImagePB1SwOnClick(Sender: TObject);
begin
  ImagePB1SwOff.visible := true ;
  ImagePB1SwOn.visible := false
end;

procedure TfKIM1SIM.ImagePB2SwOffClick(Sender: TObject);
begin
  ImagePB2SwOff.visible := false ;
  ImagePB2SwOn.visible := true ;
end;

procedure TfKIM1SIM.ImagePB2SwOnClick(Sender: TObject);
begin
  ImagePB2SwOff.visible := true ;
  ImagePB2SwOn.visible := false
end;

procedure TfKIM1SIM.ImagePB3SwOffClick(Sender: TObject);
begin
  ImagePB3SwOff.visible := false ;
  ImagePB3SwOn.visible := true ;
end;

procedure TfKIM1SIM.ImagePB3SwOnClick(Sender: TObject);
begin
  ImagePB3SwOff.visible := true ;
  ImagePB3SwOn.visible := false
end;

procedure TfKIM1SIM.ImagePB4SwOffClick(Sender: TObject);
begin
 ImagePB4SwOff.visible := false ;
 ImagePB4SwOn.visible := true ;
end;

procedure TfKIM1SIM.ImagePB4SwOnClick(Sender: TObject);
begin
  ImagePB4SwOff.visible := true ;
  ImagePB4SwOn.visible := false
end;

procedure TfKIM1SIM.ImagePB5SwOffClick(Sender: TObject);
begin
 ImagePB5SwOff.visible := false ;
 ImagePB5SwOn.visible := true ;
end;

procedure TfKIM1SIM.ImagePB5SwOnClick(Sender: TObject);
begin
  ImagePB5SwOff.visible := true ;
  ImagePB5SwOn.visible := false
end;

procedure TfKIM1SIM.ImagePB6SwOffClick(Sender: TObject);
begin
  ImagePB6SwOff.visible := false ;
  ImagePB6SwOn.visible := true ;
end;

procedure TfKIM1SIM.ImagePB6SwOnClick(Sender: TObject);
begin
  ImagePB6SwOff.visible := true ;
  ImagePB6SwOn.visible := false
end;

procedure TfKIM1SIM.ImagePB7SwOffClick(Sender: TObject);
begin
 ImagePB7SwOff.visible := false ;
 ImagePB7SwOn.visible := true ;
end;

procedure TfKIM1SIM.ImagePB7SwOnClick(Sender: TObject);
begin
  ImagePB7SwOff.visible := true ;
  ImagePB7SwOn.visible := false

end;

procedure TfKIM1SIM.ImgMOSClick(Sender: TObject);
var
  helpurl : string ;

begin
  helpurl := 'http://retro.hansotten.nl/6502-sbc/kim-1-manuals-and-software/' ;
  {$IFDEF macos}
    OpenURL('file://' + StringReplace(helpurl, ' ', '%20', [rfReplaceAll])) ;
  {$ELSE}
    OpenURL(helpurl) ;
  {$ENDIF}
end ;

procedure DoRun ;
var
  runcnt  : integer ;
  OldTotalcycles: int64 ;

  {$IFDEF UNIX}
  procedure DelayMicroseconds(us: LongInt);
  var
    ts: TTimespec;
  begin
    ts.tv_sec := us div 1000000;
    ts.tv_nsec := (us mod 1000000) * 1000;
    fpNanoSleep(@ts, nil);
  end;
  {$ENDIF}
  {$IFDEF WINDOWS}
  procedure DelayMicroseconds(us: Int64);
  var
    freq, startt, current: Int64;
  begin
    QueryPerformanceFrequency(freq);
    QueryPerformanceCounter(startt);

    repeat
      QueryPerformanceCounter(current);
    until ((current - startt) * 1000000 div freq) >= us;
  end ;
  {$ENDIF}


begin
  with fKIM1SIM do
  begin
  Irun.visible := false ;
  Istop.visible:= true ;
  stoprunkey := false ;
  Fdebugwindow.trun.visible := true ;
  PC := $1C4F ;
  WaitingForInterrupt := false ;
  while not stoprunkey do
    begin
      if SlowDown
        then
          oldTotalCycles := TotalCycles ;
      for runcnt := 1 to 1000 do
        begin
          Onestep ;
          if Resetkeypressed
            then
              begin
                Resetkeypressed := false ;
                ResetKeyKIM1 ;
              end;
          if NMIkeypressed
            then
              begin
                NMIkeypressed := false ;
                NMI6502 ;
              end;
        end;
      if SlowDown
        then
          begin
            DelayMicroseconds((TotalCycles - OldTotalcycles) - 1000) ;
          end ;
      Application.ProcessMessages ;
    end;
  Irun.visible := true ;
  Istop.visible:= false ;
  Fdebugwindow.trun.visible := false ;
  end ;
end;

procedure TfKIM1SIM.IrunClick(Sender: TObject);
begin
 DoRun ;
end;

procedure TfKIM1SIM.istopClick(Sender: TObject);
begin
  Irun.visible := true ;
  Istop.visible:= false ;
  stoprunkey := true ;
end;

procedure TfKIM1SIM.key0Click(Sender: TObject);
begin
  KIMkeyboardCommand(0) ;
end;

procedure TfKIM1SIM.key1Click(Sender: TObject);
begin
  KIMkeyboardCommand(1) ;
end;

procedure TfKIM1SIM.key2Click(Sender: TObject);
begin
  KIMkeyboardCommand(2) ;
end;

procedure TfKIM1SIM.key3Click(Sender: TObject);
begin
  KIMkeyboardCommand(3) ;
end;

procedure TfKIM1SIM.key4Click(Sender: TObject);
begin
  KIMkeyboardCommand(4) ;
end;

procedure TfKIM1SIM.key5Click(Sender: TObject);
begin
  KIMkeyboardCommand(5) ;
end;

procedure TfKIM1SIM.key6Click(Sender: TObject);
begin
   KIMkeyboardCommand(6) ;
end;

procedure TfKIM1SIM.key7Click(Sender: TObject);
begin
   KIMkeyboardCommand(7) ;
end;

procedure TfKIM1SIM.key8Click(Sender: TObject);
begin
   KIMkeyboardCommand(8)  ;
end;

procedure TfKIM1SIM.key9Click(Sender: TObject);
begin
   KIMkeyboardCommand(9)  ;
end;

procedure TfKIM1SIM.keyAClick(Sender: TObject);
begin
  KIMkeyboardCommand(10)  ;
end;

procedure TfKIM1SIM.keyBClick(Sender: TObject);
begin
  KIMkeyboardCommand(11)  ;
end;

procedure TfKIM1SIM.keyCClick(Sender: TObject);
begin
  KIMkeyboardCommand(12)  ;
end;

procedure TfKIM1SIM.keyDClick(Sender: TObject);
begin
   KIMkeyboardCommand(13)  ;
end;


procedure TfKIM1SIM.keyEClick(Sender: TObject);
begin
  KIMkeyboardCommand(14)  ;
end;

procedure TfKIM1SIM.keyFClick(Sender: TObject);
begin
  KIMkeyboardCommand(15)  ;
end;

procedure TfKIM1SIM.keyADClick(Sender: TObject);
begin
  KIMkeyboardCommand(KIMkeyAD)  ;
end;

procedure TfKIM1SIM.keyDAClick(Sender: TObject);
begin
  KIMkeyboardCommand(KIMkeyDA)  ;
end;
procedure TfKIM1SIM.keyPCClick(Sender: TObject);
begin
  KIMkeyboardCommand(KIMkeyPC)  ;
end;

procedure TfKIM1SIM.keyPLUSClick(Sender: TObject);
begin
  KIMkeyboardCommand(KIMkeyPlus)  ;
end;

procedure TfKIM1SIM.keyGOClick(Sender: TObject);
begin
  KIMkeyboardCommand(KIMkeyGO)  ;
end;

procedure TfKIM1SIM.keySTClick(Sender: TObject);
begin
  KIMkeyboardCommand(KIMkeyST)  ;
end;

procedure TfKIM1SIM.MCheckforUpdateClick(Sender: TObject);
var
  helpurl : string ;

begin
  helpurl := 'http://retro.hansotten.nl/6502-sbc/kim-1-manuals-and-software/kim-1-simulator/' ;
  {$IFDEF macos}
    OpenURL('file://' + StringReplace(helpurl, ' ', '%20', [rfReplaceAll])) ;
  {$ELSE}
    OpenURL(helpurl) ;
  {$ENDIF}
end;

procedure TfKIM1SIM.MDebuggerClick(Sender: TObject);
begin
  Fdebugwindow.visible := true ;
  Fdebugwindow.BringToFront ;
end;

procedure TfKIM1SIM.MdefaultworkdirectoryClick(Sender: TObject);
begin
  if SelectDefaultDirectoryDialog.execute
    then
      begin
        ShowMessage('Default work folder set to '
                    + SelectDefaultDirectoryDialog.filename) ;
        SetCurrentDir( SelectDefaultDirectoryDialog.filename) ;
        SetDefaultDirectory( SelectDefaultDirectoryDialog.filename) ;
      end ;
end;

procedure TfKIM1SIM.menuAboutClick(Sender: TObject);
begin
      ShowMessage(version)
end;


procedure TfKIM1SIM.MExitClick(Sender: TObject);
begin
  stoprunkey := true ;
  stoprun := true ;
  Close ;
end;
procedure TfKIM1SIM.MdebugClick(Sender: TObject);
begin
  Fdebugwindow.visible := true ;
  Fdebugwindow.BringToFront ;
end;

procedure TfKIM1SIM.MFileLoadClick(Sender: TObject);
begin
  FFileLoad.visible := true ;
  FFileLoad.BringToFront ;
end;

procedure TfKIM1SIM.MFileSaveClick(Sender: TObject);
begin
  FFileSave.visible := true ;
  FFileSave.BringToFront ;
end;

procedure TfKIM1SIM.mHelpfileClick(Sender: TObject);

var
  helpurl : string ;

  begin
    helpurl := 'http://retro.hansotten.nl/6502-sbc/kim-1-manuals-and-software/kim-1-simulator/kim-1-simulator-doc/' ;
    {$IFDEF macos}
      OpenURL('file://' + StringReplace(helpurl, ' ', '%20', [rfReplaceAll])) ;
    {$ELSE}
      OpenURL(helpurl) ;
    {$ENDIF}
   end;

procedure TfKIM1SIM.MKIM1manualClick(Sender: TObject);
var
  helpurl : string ;

begin
  helpurl := 'http://retro.hansotten.nl/6502-sbc/kim-1-manuals-and-software/kim-1-manuals-and-software/' ;
  {$IFDEF macos}
    OpenURL('file://' + StringReplace(helpurl, ' ', '%20', [rfReplaceAll])) ;
  {$ELSE}
    OpenURL(helpurl) ;
  {$ENDIF}
 end;

procedure TfKIM1SIM.mloadfromtapeClick(Sender: TObject);
begin

end;

procedure TfKIM1SIM.MLoadK1008Click(Sender: TObject);
begin
  Floadk1008.visible := true ;
  Floadk1008.BringToFront ;
end;

procedure TfKIM1SIM.mloadtextClick(Sender: TObject);
begin
  if LoadTextOpen
    then
      CloseFile(LoadTextfile) ;
  if DialogOpenTextfile.execute
    then
      begin
        LoadTextFilename := DialogOpenTextfile.filename ;
        try
          assignfile(LoadTextfile,LoadTextFilename) ;
        except
         on E: EInOutError do
           begin
             ShowMessage('Error opening '
                         + LoadTextFilename + ' '
                         + ' ' + E.Message);
             exit ;
           end
        end;
        reset(LoadTextfile) ;
        LoadTextOpen := true ;
        CRfound := false ;
        KeyAvailable := true ;
      end ;
end;

procedure TfKIM1SIM.mprofilerClick(Sender: TObject);
begin
  Fprofiler.visible := true ;
  Fprofiler.setfocus ;
  windowstate := wsNormal ;
end;

procedure TfKIM1SIM.MResetClick(Sender: TObject);
begin
  ResetKIM1 ;
  ResetSimulator ;
end;

procedure TfKIM1SIM.mrriotClick(Sender: TObject);
begin
  frriot.visible := true ;
  frriot.setfocus ;
  windowstate := wsNormal ;
end;

procedure TfKIM1SIM.MRunClick(Sender: TObject);
begin
  DoRun ;
end;

procedure TfKIM1SIM.msavetextClick(Sender: TObject);
var
  boxstyle,
  reply : integer ;
  question : Pchar ;

begin
    if SaveTextOpen
    then
      CloseFile(SaveTextfile) ;

    if DialogSaveText.execute
      then
        begin
          SaveTextFilename := DialogSaveText.filename ;
          if fileExists(SaveTextFilename)
            then
              begin
                BoxStyle := MB_ICONQUESTION + MB_YESNO;
                question := Pchar('Overwrite existing file ' +
                             SaveTextFilename + ' ?') ;
                Reply := Application.MessageBox(question, 'File exists',BoxStyle);
                if reply <> IDYES
                  then
                    exit
              end ;

          try
            assignfile(SaveTextfile,SaveTextFilename) ;
          except
           on E: EInOutError do
             begin
               ShowMessage('Error opening '
                           + SaveTextFilename + ' '
                           + ' ' + E.Message);
               exit ;
             end
          end;
          rewrite(SaveTextfile) ;
          SaveTextOpen := true ;
        end ;
 end;

procedure TfKIM1SIM.mSettingsClick(Sender: TObject);
begin
  fsettings.visible := true ;
  fsettings.setfocus ;
end;

procedure TfKIM1SIM.MStopClick(Sender: TObject);
begin
  Irun.visible := true ;
  Istop.visible:= false ;
  stoprunkey := true ;
end;

procedure TfKIM1SIM.mstopsavetextClick(Sender: TObject);
begin
  if SaveTextOpen
    then
      begin
        closefile(Savetextfile) ;
        SaveTextOpen := false ;
      end;
end;

procedure TfKIM1SIM.mtapeloadClick(Sender: TObject);
begin
  FTapeLoad.visible := true ;
  FTapeLoad.setfocus ;
  windowstate := wsNormal ;
end;

procedure TfKIM1SIM.mtapesaveClick(Sender: TObject);
begin
  FTapeSave.visible := true ;
  FTapeSave.setfocus ;
  windowstate := wsNormal ;
end;

procedure TfKIM1SIM.MTTYConsoleOffClick(Sender: TObject);
begin
    SwitchTTYoff ;
end;

procedure TfKIM1SIM.mTTYConsoleOnClick(Sender: TObject);
begin
  SwitchTTYon
end;

procedure TfKIM1SIM.mwconsoleClick(Sender: TObject);
begin
  Fconsole.visible := true ;
  Fconsole.setfocus ;
  WindowState := wsNormal ;
end;

procedure TfKIM1SIM.MwdebuggerClick(Sender: TObject);
begin
  Fdebugwindow.visible := true ;
  Fdebugwindow.setfocus ;
  WindowState := wsNormal ;
end;

procedure TfKIM1SIM.mwfileloadClick(Sender: TObject);
begin
  ffileload.visible := true ;
  ffileload.setfocus ;
  WindowState := wsNormal ;
end;

procedure TfKIM1SIM.mwfilesaveClick(Sender: TObject);
begin
  ffilesave.visible := true ;
  ffilesave.setfocus ;
  WindowState := wsNormal ;
end;

procedure TfKIM1SIM.MWsettingsClick(Sender: TObject);
begin
  fsettings.visible := true ;
  fsettings.setfocus ;
  WindowState := wsNormal ;
end;


procedure TfKIM1SIM.MwsymboltableClick(Sender: TObject);
begin
  Fsymboltable.visible := true ;
  Fsymboltable.setfocus ;
  WindowState := wsNormal ;
end;

procedure TfKIM1SIM.MwwatchClick(Sender: TObject);
begin
  FwatchBreak.visible := true ;
  FwatchBreak.setfocus ;
  WindowState := wsNormal ;
end;

procedure TfKIM1SIM.SerialPortRxData(Sender: TObject);
begin
  VT_QueueText(SerialPort.ReadData) ;
end;

procedure TfKIM1SIM.TTY_switch_offClick(Sender: TObject);
var
  lednr : integer ;
begin
  SwitchTTYon ;
  for lednr := 1 to 6 do
    ShowLEDoff(lednr)  ;
end;

procedure TfKIM1SIM.TTY_switch_onClick(Sender: TObject);
begin
   SwitchTTYoff  ;
   ShowHEXonLED((memory[$FB] shr 4)  ,1) ;
   ShowHEXonLED((memory[$FB] and $0F),2) ;
   ShowHEXonLED((memory[$FA] shr 4)  ,3) ;
   ShowHEXonLED((memory[$FA] and $0F),4) ;
   ShowHEXonLED((memory[$F9] shr 4)  ,5) ;
   ShowHEXonLED((memory[$F9] and $0F) ,6) ;

end;

procedure ShowConsole ;
 { ignored while the serial port is in use, the terminal is there }
begin
  if not SerialOut
    then
      begin
        Fconsole.visible := true ;
        FConsole.BringToFront ;
        FConsole.SetFocus ;
      end ;
end ;

procedure SwitchTTYon ;
 { if not already switched on, Reset VT and make visible
   else ignore}
var
  cnt : integer ;
begin
   if not TTY_On
     then
       begin
         TTY_on := true ;
         fKIM1SIM.tty_switch_on.visible  := true ;
         fKIM1SIM.tty_switch_off.visible := false ;
         ShowConsole ;
         OutChar(chr($0D)) ;
         OutChar(Chr($0A)) ;
         if first_run_TTY
           then
             begin
               first_run_TTY := false ;
               Reset_VT ;
               VT_ShowChar(chr(27)) ;
               VT_ShowChar('[') ;
               VT_ShowChar('1') ;
               VT_ShowChar(';') ;
               VT_ShowChar('7') ;
               VT_ShowChar('m') ;
               for cnt := 1 to length(version) do
                 VT_ShowChar(version[cnt]) ;
                 VT_ShowChar(chr(27)) ;
                 VT_ShowChar('[') ;
                 VT_ShowChar('0') ;
                 VT_ShowChar('m') ;
             end;
        end
     else
       ShowConsole ;
 end ;

procedure SwitchTTYoff ;

 { switch TTY off, ignore if not switched on }

begin
  if TTY_on
    then
      begin
        TTY_on:= false ;
        fKIM1SIM.tty_switch_on.visible  := false ;
        fKIM1SIM.tty_switch_off.visible := true ;
{        Fconsole.visible := false ; }
      end
end ;


procedure TfKIM1SIM.keyRSClick(Sender: TObject);
begin
  KIMkeyboardCommand(KIMkeyRS)  ;
end;

end.

