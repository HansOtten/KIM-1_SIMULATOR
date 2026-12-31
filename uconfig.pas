{
  MIT License

  KIM-1 Simulator Copyright (c) 2019, 2026 Hans Otten
  This file Copyright (c) 2026 Eduardo Casino

  K-1013 Floppy Disk Controller emulation for KIM-1
  Based on fdc.c from kim-1-programmable-memory-card firmware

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

unit uconfig;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, IniFiles, Graphics, LazSerial ;

type
  TSchemeType = (stGreen, stAmber, stWhite, stCustom);

function GetDefaultDirectory: string;
procedure SetDefaultDirectory(const ADir: string);

function GetSchemeFontColor(AScheme: TSchemeType): TColor;
function GetSchemeBkColor(AScheme: TSchemeType): TColor;
function GetSchemeName(AScheme: TSchemeType): string;
procedure SetSchemeColors(AScheme: TSchemeType; AFontColor, ABkColor: TColor);
procedure SetSchemeName(AScheme: TSchemeType; const AName: string);
function GetDefaultSchemeFontColor(AScheme: TSchemeType): TColor;
function GetDefaultSchemeBkColor(AScheme: TSchemeType): TColor;
function GetDefaultSchemeName(AScheme: TSchemeType): string;
function GetActiveScheme: TSchemeType;
procedure SetActiveScheme(AScheme: TSchemeType);
function GetConsoleTypeAhead: Boolean;
procedure SetConsoleTypeAhead(AValue: Boolean);

function GetSerialPort: string;
function GetSerialBaudRate: TBaudRate; inline;
function GetSerialDataBits: TDataBits; inline;
function GetSerialStopBits: TStopBits; inline;
function GetSerialParity: TParity; inline;
function GetSerialFlowControl: TFlowControl; inline;
procedure SetSerialPort(const APort: string);
procedure SetSerialBaudRate(ABaud: TBaudRate);
procedure SetSerialDataBits(ABits: TDataBits);
procedure SetSerialStopBits(AStopBits: TStopBits);
procedure SetSerialParity(AParity: TParity);
procedure SetSerialFlowControl(AFlow: TFlowControl);

function GetSlowDown: Boolean;
procedure SetSlowDown(AValue: Boolean);

function GetK1008BaseAddress: Integer; inline;
procedure SetK1008BaseAddress(AValue: Integer);
function GetK1008Multiple: Integer; inline;
procedure SetK1008Multiple(AValue: Integer);
function GetK1008UseConsoleColors: Boolean;
procedure SetK1008UseConsoleColors(AValue: Boolean);

function GetK1013Enabled: Boolean; inline;
procedure SetK1013Enabled(AValue: Boolean);
function GetK1013Usrram: Integer; inline;
procedure SetK1013Usrram(AValue: Integer);
function GetK1013Sysram: Integer; inline;
procedure SetK1013Sysram(AValue: Integer);
function GetK1013Images: string;
procedure SetK1013Images(const ADir: string);
function GetK1013OptionSwitch: Boolean;
procedure SetK1013OptionSwitch(AValue: Boolean);

function GetSDShieldEnabled: Boolean;
procedure SetSDShieldEnabled(AValue: Boolean);
function GetSDShieldImages: string;
procedure SetSDShieldImages(const ADir: string);

function GetTapeEnabled: Boolean;
procedure SetTapeEnabled(AValue: Boolean);

function GetRRIOT002Irq: Boolean;
procedure SetRRIOT002Irq(AValue: Boolean);
function GetRRIOT003Irq: Boolean;
procedure SetRRIOT003Irq(AValue: Boolean);

procedure ResetAllToDefaults;
procedure LoadSimulatorConfig;

implementation

const
  { Console color scheme defaults indexed by TSchemeType. }
  DefaultSchemeFontColors: array[TSchemeType] of TColor = (
    $9afabb,  { Green }
    $008fff,  { Amber }
    $f0f7ee,  { White }
    $c8e1eb   { Custom (Night) }
  );
  DefaultSchemeBkColors: array[TSchemeType] of TColor = (
    clBlack, clBlack, clBlack, $21170f
  );
  DefaultSchemeNames: array[TSchemeType] of string = (
    'Green', 'Amber', 'White', 'Night'
  );
  { INI key prefixes per scheme; note 'Custom' diverges from the display name 'Night'. }
  SchemeKeyPrefixes: array[TSchemeType] of string = (
    'Green', 'Amber', 'White', 'Custom'
  );

  DefaultSerialPort        = 'COM3';
  DefaultSerialBaudRate    = br__9600;
  DefaultSerialDataBits    = db8bits;
  DefaultSerialStopBits    = sbOne;
  DefaultSerialParity      = pNone;
  DefaultSerialFlowControl = fcNone;

  DefaultSlowDown     = False;

  DefaultConsoleTypeAhead = False;

  DefaultK1008BaseAddress = $A000;
  DefaultK1008Multiple     = 2;
  K1008DefaultUseConsoleColors = False;

  DefaultK1013Enabled      = False;
  DefaultK1013Usrram       = $C000;
  DefaultK1013Sysram       = $E000;
  DefaultK1013OptionSwitch = False;

  DefaultSDShieldEnabled = False;

  DefaultTapeEnabled = True;

  DefaultRRIOT002Irq = False;
  DefaultRRIOT003Irq = False;

  DefaultDefaultDir = '';

var
  SchemeFontColors: array[TSchemeType] of TColor;
  SchemeBkColors: array[TSchemeType] of TColor;
  SchemeNames: array[TSchemeType] of string;
  ActiveScheme: TSchemeType = stGreen;

  SerialPortStr:   string      = DefaultSerialPort;
  SerialBaud:      TBaudRate   = DefaultSerialBaudRate;
  SerialBits:      TDataBits   = DefaultSerialDataBits;
  SerialStop:      TStopBits   = DefaultSerialStopBits;
  SerialParity:    TParity     = DefaultSerialParity;
  SerialFlow:   TFlowControl= DefaultSerialFlowControl;

  SlowDownVar:     Boolean = DefaultSlowDown;

  ConsoleTypeAheadVar: Boolean = DefaultConsoleTypeAhead;

  K1008BaseAddressVar: Integer = DefaultK1008BaseAddress;
  K1008MultipleVar:     Integer = DefaultK1008Multiple;
  K1008UseConsoleColorsVar: Boolean = K1008DefaultUseConsoleColors;

  K1013EnabledVar:      Boolean = DefaultK1013Enabled;
  K1013UsrramVar:       Integer = DefaultK1013Usrram;
  K1013SysramVar:       Integer = DefaultK1013Sysram;
  K1013ImagesVar:       string  = '';
  K1013OptionSwitchVar: Boolean = DefaultK1013OptionSwitch;

  SDShieldEnabledVar: Boolean = DefaultSDShieldEnabled;
  SDShieldImagesVar:  string  = '';

  TapeEnabledVar: Boolean = DefaultTapeEnabled;

  RRIOT002IrqVar: Boolean = DefaultRRIOT002Irq;
  RRIOT003IrqVar: Boolean = DefaultRRIOT003Irq;

  DefaultDir: string = DefaultDefaultDir;

function ConfigFilePath: string;
begin
  Result := GetAppConfigFile(False);
end;

{ Returns the path of a named subdirectory under the app config directory.
  Used as the default image directory for K1013 ('k1013') and SD Shield ('sdcard'). }
function AppConfigSubDir(const ASubDir: string): string;
begin
  Result := ExcludeTrailingPathDelimiter(GetAppConfigDir(False))
            + DirectorySeparator + ASubDir;
end;

{ The three procedures below follow a uniform policy: write the key only when
  the value differs from the default, and delete it otherwise. This keeps the
  INI file minimal and makes "factory reset" equivalent to deleting the file. }

procedure IniWriteOrDeleteString(const ASection, AKey, AValue, ADefault: string);
var
  Ini: TIniFile;
begin
  Ini := TIniFile.Create(ConfigFilePath);
  try
    if AValue = ADefault then
      Ini.DeleteKey(ASection, AKey)
    else
      Ini.WriteString(ASection, AKey, AValue);
  finally
    Ini.Free;
  end;
end;

procedure IniWriteOrDeleteInt(const ASection, AKey: string; AValue, ADefault: Integer);
var
  Ini: TIniFile;
begin
  Ini := TIniFile.Create(ConfigFilePath);
  try
    if AValue = ADefault then
      Ini.DeleteKey(ASection, AKey)
    else
      Ini.WriteInteger(ASection, AKey, AValue);
  finally
    Ini.Free;
  end;
end;

procedure IniWriteOrDeleteBool(const ASection, AKey: string; AValue, ADefault: Boolean);
var
  Ini: TIniFile;
begin
  Ini := TIniFile.Create(ConfigFilePath);
  try
    if AValue = ADefault then
      Ini.DeleteKey(ASection, AKey)
    else
      Ini.WriteBool(ASection, AKey, AValue);
  finally
    Ini.Free;
  end;
end;

procedure IniWriteOrDeleteHex(const ASection, AKey: string; AValue, ADefault: Integer);
var
  Ini: TIniFile;
begin
  Ini := TIniFile.Create(ConfigFilePath);
  try
    if AValue = ADefault then
      Ini.DeleteKey(ASection, AKey)
    else
      Ini.WriteString(ASection, AKey, Format('$%.4x', [AValue]));
  finally
    Ini.Free;
  end;
end;

function ReadHexFromIni(const Ini: TIniFile; const Section, Key: string; ADefault: Integer): Integer;
var
  S: string;
begin
  S := Ini.ReadString(Section, Key, '');
  if S = '' then
    Exit(ADefault);
  if not TryStrToInt(S, Result) then
    Result := ADefault;
end;

function GetDefaultDirectory: string;
begin
  Result := DefaultDir;
end;

procedure SetDefaultDirectory(const ADir: string);
begin
  DefaultDir := ADir;
  IniWriteOrDeleteString('Defaults', 'Defaultdir', ADir, DefaultDefaultDir);
end;

function GetSchemeFontColor(AScheme: TSchemeType): TColor;
begin
  Result := SchemeFontColors[AScheme];
end;

function GetSchemeBkColor(AScheme: TSchemeType): TColor;
begin
  Result := SchemeBkColors[AScheme];
end;

function GetSchemeName(AScheme: TSchemeType): string;
begin
  Result := SchemeNames[AScheme];
end;

function GetDefaultSchemeFontColor(AScheme: TSchemeType): TColor;
begin
  Result := DefaultSchemeFontColors[AScheme];
end;

function GetDefaultSchemeBkColor(AScheme: TSchemeType): TColor;
begin
  Result := DefaultSchemeBkColors[AScheme];
end;

function GetDefaultSchemeName(AScheme: TSchemeType): string;
begin
  Result := DefaultSchemeNames[AScheme];
end;

function GetActiveScheme: TSchemeType;
begin
  Result := ActiveScheme;
end;

procedure SetActiveScheme(AScheme: TSchemeType);
begin
  ActiveScheme := AScheme;
  IniWriteOrDeleteInt('Console', 'ActiveScheme', Ord(AScheme), Ord(stGreen));
end;

function GetConsoleTypeAhead: Boolean;
begin
  Result := ConsoleTypeAheadVar;
end;

procedure SetConsoleTypeAhead(AValue: Boolean);
begin
  ConsoleTypeAheadVar := AValue;
  IniWriteOrDeleteBool('Console', 'TypeAhead', AValue, DefaultConsoleTypeAhead);
end;

procedure SetSchemeColors(AScheme: TSchemeType; AFontColor, ABkColor: TColor);
var
  Prefix: string;
begin
  SchemeFontColors[AScheme] := AFontColor;
  SchemeBkColors[AScheme]   := ABkColor;
  Prefix := SchemeKeyPrefixes[AScheme];
  IniWriteOrDeleteInt('Console', Prefix + 'Font', AFontColor, DefaultSchemeFontColors[AScheme]);
  IniWriteOrDeleteInt('Console', Prefix + 'Bk',   ABkColor,   DefaultSchemeBkColors[AScheme]);
end;

procedure SetSchemeName(AScheme: TSchemeType; const AName: string);
begin
  SchemeNames[AScheme] := AName;
  IniWriteOrDeleteString('Console', SchemeKeyPrefixes[AScheme] + 'Name', AName,
    DefaultSchemeNames[AScheme]);
end;

function GetSerialPort: string;
begin
  Result := SerialPortStr;
end;

function GetSerialBaudRate: TBaudRate;
begin
  Result := SerialBaud;
end;

function GetSerialDataBits: TDataBits;
begin
  Result := SerialBits;
end;

function GetSerialStopBits: TStopBits;
begin
  Result := SerialStop;
end;

function GetSerialParity: TParity;
begin
  Result := SerialParity;
end;

function GetSerialFlowControl: TFlowControl;
begin
  Result := SerialFlow;
end;

procedure SetSerialPort(const APort: string);
begin
  SerialPortStr := APort;
  IniWriteOrDeleteString('SerialPort', 'Port', APort, DefaultSerialPort);
end;

procedure SetSerialBaudRate(ABaud: TBaudRate);
begin
  SerialBaud := ABaud;
  IniWriteOrDeleteInt('SerialPort', 'BaudRate', ConstsBaud[ABaud], ConstsBaud[DefaultSerialBaudRate]);
end;

procedure SetSerialDataBits(ABits: TDataBits);
begin
  SerialBits := ABits;
  IniWriteOrDeleteInt('SerialPort', 'DataBits', ConstsBits[ABits], ConstsBits[DefaultSerialDataBits]);
end;

procedure SetSerialStopBits(AStopBits: TStopBits);
var
  S, DefS: string;
begin
  SerialStop := AStopBits;
  case AStopBits of
    sbOne:        S := '1';
    sbOneAndHalf: S := '1.5';
    sbTwo:        S := '2';
    else          S := '1';
  end;
  case DefaultSerialStopBits of
    sbOne:        DefS := '1';
    sbOneAndHalf: DefS := '1.5';
    sbTwo:        DefS := '2';
    else          DefS := '1';
  end;
  IniWriteOrDeleteString('SerialPort', 'StopBits', S, DefS);
end;

procedure SetSerialParity(AParity: TParity);
var
  S, DefS: string;
begin
  SerialParity := AParity;
  case AParity of
    pNone:  S := 'None';
    pOdd:   S := 'Odd';
    pEven:  S := 'Even';
    pMark:  S := 'Mark';
    pSpace: S := 'Space';
    else S := 'None';
  end;
  case DefaultSerialParity of
    pNone:  DefS := 'None';
    pOdd:   DefS := 'Odd';
    pEven:  DefS := 'Even';
    pMark:  DefS := 'Mark';
    pSpace: DefS := 'Space';
    else DefS := 'None';
  end;
  IniWriteOrDeleteString('SerialPort', 'Parity', S, DefS);
end;

procedure SetSerialFlowControl(AFlow: TFlowControl);
var
  S, DefS: string;
begin
  SerialFlow := AFlow;
  case AFlow of
    fcNone:    S := 'None';
    fcXonXoff: S := 'XOnXOff';
    fcHardware: S := 'Hardware';
    else S := 'None';
  end;
  case DefaultSerialFlowControl of
    fcNone:    DefS := 'None';
    fcXonXoff: DefS := 'XOnXOff';
    fcHardware: DefS := 'Hardware';
    else DefS := 'None';
  end;
  IniWriteOrDeleteString('SerialPort', 'FlowControl', S, DefS);
end;

function GetSlowDown: Boolean;
begin
  Result := SlowDownVar;
end;

procedure SetSlowDown(AValue: Boolean);
begin
  SlowDownVar := AValue;
  IniWriteOrDeleteBool('System', 'SlowDown', AValue, DefaultSlowDown);
end;

function GetK1008BaseAddress: Integer;
begin
  Result := K1008BaseAddressVar;
end;

procedure SetK1008BaseAddress(AValue: Integer);
begin
  K1008BaseAddressVar := AValue;
  IniWriteOrDeleteHex('k1008', 'BaseAddress', AValue, DefaultK1008BaseAddress);
end;

function GetK1008Multiple: Integer;
begin
  Result := K1008MultipleVar;
end;

procedure SetK1008Multiple(AValue: Integer);
begin
  K1008MultipleVar := AValue;
  IniWriteOrDeleteInt('k1008', 'Multiple', AValue, DefaultK1008Multiple);
end;

function GetK1008UseConsoleColors: Boolean;
begin
  Result := K1008UseConsoleColorsVar;
end;

procedure SetK1008UseConsoleColors(AValue: Boolean);
begin
  K1008UseConsoleColorsVar := AValue;
  IniWriteOrDeleteBool('k1008', 'UseConsoleColors', AValue, K1008DefaultUseConsoleColors);
end;

function GetK1013Enabled: Boolean;
begin
  Result := K1013EnabledVar;
end;

procedure SetK1013Enabled(AValue: Boolean);
begin
  K1013EnabledVar := AValue;
  IniWriteOrDeleteBool('k1013', 'Enabled', AValue, DefaultK1013Enabled);
end;

function GetK1013Usrram: Integer;
begin
  Result := K1013UsrramVar;
end;

procedure SetK1013Usrram(AValue: Integer);
begin
  K1013UsrramVar := AValue;
  IniWriteOrDeleteHex('k1013', 'Usrram', AValue, DefaultK1013Usrram);
end;

function GetK1013Sysram: Integer;
begin
  Result := K1013SysramVar;
end;

procedure SetK1013Sysram(AValue: Integer);
begin
  K1013SysramVar := AValue;
  IniWriteOrDeleteHex('k1013', 'Sysram', AValue, DefaultK1013Sysram);
end;

{ An empty stored value means "use the default path under the app config dir". }
function GetK1013Images: string;
begin
  if K1013ImagesVar = '' then
    Result := AppConfigSubDir('k1013')
  else
    Result := K1013ImagesVar;
end;

procedure SetK1013Images(const ADir: string);
var
  Ini: TIniFile;
begin
  K1013ImagesVar := ADir;
  Ini := TIniFile.Create(ConfigFilePath);
  try
    if (ADir = '') or (ADir = AppConfigSubDir('k1013')) then
      Ini.DeleteKey('k1013', 'Images')
    else
      Ini.WriteString('k1013', 'Images', ADir);
  finally
    Ini.Free;
  end;
end;

function GetK1013OptionSwitch: Boolean;
begin
  Result := K1013OptionSwitchVar;
end;

procedure SetK1013OptionSwitch(AValue: Boolean);
begin
  K1013OptionSwitchVar := AValue;
  IniWriteOrDeleteBool('k1013', 'OptionSwitch', AValue, DefaultK1013OptionSwitch);
end;

function GetSDShieldEnabled: Boolean;
begin
  Result := SDShieldEnabledVar;
end;

procedure SetSDShieldEnabled(AValue: Boolean);
begin
  SDShieldEnabledVar := AValue;
  IniWriteOrDeleteBool('sdshield', 'Enabled', AValue, DefaultSDShieldEnabled);
end;

{ An empty stored value means "use the default path under the app config dir". }
function GetSDShieldImages: string;
begin
  if SDShieldImagesVar = '' then
    Result := AppConfigSubDir('sdcard')
  else
    Result := SDShieldImagesVar;
end;

procedure SetSDShieldImages(const ADir: string);
var
  Ini: TIniFile;
begin
  SDShieldImagesVar := ADir;
  Ini := TIniFile.Create(ConfigFilePath);
  try
    if (ADir = '') or (ADir = AppConfigSubDir('sdcard')) then
      Ini.DeleteKey('sdshield', 'Images')
    else
      Ini.WriteString('sdshield', 'Images', ADir);
  finally
    Ini.Free;
  end;
end;

function GetTapeEnabled: Boolean;
begin
  Result := TapeEnabledVar;
end;

procedure SetTapeEnabled(AValue: Boolean);
begin
  TapeEnabledVar := AValue;
  IniWriteOrDeleteBool('tape', 'Enabled', AValue, DefaultTapeEnabled);
end;

function GetRRIOT002Irq: Boolean;
begin
  Result := RRIOT002IrqVar;
end;

procedure SetRRIOT002Irq(AValue: Boolean);
begin
  RRIOT002IrqVar := AValue;
  IniWriteOrDeleteBool('rriot', 'Irq002', AValue, DefaultRRIOT002Irq);
end;

function GetRRIOT003Irq: Boolean;
begin
  Result := RRIOT003IrqVar;
end;

procedure SetRRIOT003Irq(AValue: Boolean);
begin
  RRIOT003IrqVar := AValue;
  IniWriteOrDeleteBool('rriot', 'Irq003', AValue, DefaultRRIOT003Irq);
end;

procedure LoadSimulatorConfig;
const
  ValidBaseAddresses: array[0..5] of Integer = ($2000, $4000, $6000, $8000, $A000, $C000);
  AddrValues: array[0..6] of Integer = ($2000, $4000, $6000, $8000, $A000, $C000, $E000);
  MinMultiple = 1;
  MaxMultiple = 4;

  function IsValidAddr(AAddr: Integer): Boolean;
  var
    J: Integer;
  begin
    Result := False;
    for J := Low(AddrValues) to High(AddrValues) do
      if AddrValues[J] = AAddr then
      begin
        Result := True;
        Break;
      end;
  end;

var
  Ini: TIniFile;
  S: TSchemeType;
  IBaud, IBits: Integer;
  SPar, SFlow, DefPar, DefFlow, SStop: string;
  br: TBaudRate;
  I: Integer;
  ValidBase: Boolean;
begin
  Ini := TIniFile.Create(ConfigFilePath);
  try
    { Console color schemes }
    for S := Low(TSchemeType) to High(TSchemeType) do
    begin
      SchemeFontColors[S] := Ini.ReadInteger('Console', SchemeKeyPrefixes[S] + 'Font',
        DefaultSchemeFontColors[S]);
      SchemeBkColors[S]   := Ini.ReadInteger('Console', SchemeKeyPrefixes[S] + 'Bk',
        DefaultSchemeBkColors[S]);
      SchemeNames[S]      := Ini.ReadString('Console',  SchemeKeyPrefixes[S] + 'Name',
        DefaultSchemeNames[S]);
    end;
    ActiveScheme := TSchemeType(Ini.ReadInteger('Console', 'ActiveScheme', Ord(stGreen)));
    ConsoleTypeAheadVar := Ini.ReadBool('Console', 'TypeAhead', DefaultConsoleTypeAhead);

    { Serial port }
    SerialPortStr   := Ini.ReadString('SerialPort',  'Port', DefaultSerialPort);

    IBaud := Ini.ReadInteger('SerialPort', 'BaudRate', ConstsBaud[DefaultSerialBaudRate]);
    for br := Low(TBaudRate) to High(TBaudRate) do
      if ConstsBaud[br] = IBaud then
      begin
        SerialBaud := br;
        Break;
      end;

    IBits := Ini.ReadInteger('SerialPort', 'DataBits', ConstsBits[DefaultSerialDataBits]);
    case IBits of
      5: SerialBits := db5bits;
      6: SerialBits := db6bits;
      7: SerialBits := db7bits;
      8: SerialBits := db8bits;
      else SerialBits := db8bits;
    end;

    case DefaultSerialStopBits of
      sbOne:        SStop := '1';
      sbOneAndHalf: SStop := '1.5';
      sbTwo:        SStop := '2';
      else          SStop := '1';
    end;
    SStop := Ini.ReadString('SerialPort', 'StopBits', SStop);
    if SStop = '1.5' then SerialStop := sbOneAndHalf
    else if SStop = '2' then SerialStop := sbTwo
    else SerialStop := sbOne;

    case DefaultSerialParity of
      pNone:  DefPar := 'None';
      pOdd:   DefPar := 'Odd';
      pEven:  DefPar := 'Even';
      pMark:  DefPar := 'Mark';
      pSpace: DefPar := 'Space';
      else DefPar := 'None';
    end;
    SPar := Ini.ReadString('SerialPort', 'Parity', DefPar);
    if SPar = 'Odd' then SerialParity := pOdd
    else if SPar = 'Even' then SerialParity := pEven
    else if SPar = 'Mark' then SerialParity := pMark
    else if SPar = 'Space' then SerialParity := pSpace
    else SerialParity := pNone;

    case DefaultSerialFlowControl of
      fcNone:    DefFlow := 'None';
      fcXonXoff: DefFlow := 'XOnXOff';
      fcHardware: DefFlow := 'Hardware';
      else DefFlow := 'None';
    end;
    SFlow := Ini.ReadString('SerialPort', 'FlowControl', DefFlow);
    if SFlow = 'XOnXOff' then SerialFlow := fcXOnXOff
    else if SFlow = 'Hardware' then SerialFlow := fcHardware
    else SerialFlow := fcNone;

    { System }
    SlowDownVar     := Ini.ReadBool('System',    'SlowDown', DefaultSlowDown);

    { K1008 }
    K1008BaseAddressVar := ReadHexFromIni(Ini, 'k1008', 'BaseAddress', DefaultK1008BaseAddress);
    K1008MultipleVar     := Ini.ReadInteger('k1008', 'Multiple',     DefaultK1008Multiple);
    K1008UseConsoleColorsVar := Ini.ReadBool('k1008', 'UseConsoleColors', K1008DefaultUseConsoleColors);

    { K1013 }
    K1013EnabledVar      := Ini.ReadBool('k1013',    'Enabled',      DefaultK1013Enabled);
    K1013UsrramVar       := ReadHexFromIni(Ini, 'k1013', 'Usrram',       DefaultK1013Usrram);
    K1013SysramVar       := ReadHexFromIni(Ini, 'k1013', 'Sysram',       DefaultK1013Sysram);
    K1013ImagesVar       := Ini.ReadString('k1013',  'Images',       '');
    K1013OptionSwitchVar := Ini.ReadBool('k1013',    'OptionSwitch', DefaultK1013OptionSwitch);

    { SD Shield }
    SDShieldEnabledVar := Ini.ReadBool('sdshield',   'Enabled', DefaultSDShieldEnabled);
    SDShieldImagesVar  := Ini.ReadString('sdshield', 'Images',  '');

    { Tape }
    TapeEnabledVar := Ini.ReadBool('tape', 'Enabled', DefaultTapeEnabled);

    { RRIOT timer interrupts }
    RRIOT002IrqVar := Ini.ReadBool('rriot', 'Irq002', DefaultRRIOT002Irq);
    RRIOT003IrqVar := Ini.ReadBool('rriot', 'Irq003', DefaultRRIOT003Irq);

    { Default directory }
    DefaultDir := Ini.ReadString('Defaults', 'Defaultdir', DefaultDefaultDir);
  finally
    Ini.Free;
  end;

  { Post-load validation }

  { K1008: validate base address }
  ValidBase := False;
  for I := Low(ValidBaseAddresses) to High(ValidBaseAddresses) do
    if ValidBaseAddresses[I] = K1008BaseAddressVar then
    begin
      ValidBase := True;
      Break;
    end;
  if not ValidBase then
    K1008BaseAddressVar := DefaultK1008BaseAddress;

  if (K1008MultipleVar < MinMultiple) or (K1008MultipleVar > MaxMultiple) then
    K1008MultipleVar := DefaultK1008Multiple;

  { K1013: validate addresses }
  if not IsValidAddr(K1013UsrramVar) then
    K1013UsrramVar := DefaultK1013Usrram;
  if not IsValidAddr(K1013SysramVar) then
    K1013SysramVar := DefaultK1013Sysram;

  { Resolve Usrram/Sysram collision }
  if K1013UsrramVar = K1013SysramVar then
    for I := Low(AddrValues) to High(AddrValues) do
      if AddrValues[I] = K1013SysramVar then
      begin
        if I < High(AddrValues) then
          K1013SysramVar := AddrValues[I + 1]
        else
          K1013UsrramVar := AddrValues[I - 1];
        Break;
      end;
end;

procedure ResetAllToDefaults;
begin
  if FileExists(ConfigFilePath) then
    DeleteFile(ConfigFilePath);
  LoadSimulatorConfig;
end;

end.
