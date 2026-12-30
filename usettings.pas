unit usettings;

{ Last update Eduardo Casino, 22 march 2026 }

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

  }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, Buttons, umainkim1sim, uk1008, usdcard, ucolors, uconfig;

type

  { Tfsettings }

  Tfsettings = class(TForm)
    bResetDefaults: TButton;
    bSetupSerialPort: TButton;
    bTapeHookEnabled: TButton;
    Bsetdefaultworkingdir: TButton;
    bexit: TButton;
    BK1008Enabled: TButton;
    BRefreshK1008: TButton;
    btnConfigAmberScheme: TButton;
    btnConfigGreenScheme: TButton;
    btnConfigWhiteScheme: TButton;
    btnSaveConfigK1013: TButton;
    btnSaveConfigSDShield: TButton;
    btnSelectK1013DiskImagesDir: TButton;
    btnConfigCustomScheme: TButton;
    bUseSerialPort: TButton;
    BSlowDown: TButton;
    cbK1008UseConsoleColors: TCheckBox;
    cmbUserBlock: TComboBox;
    cmbSystemBlock: TComboBox;
    edtK1013DiskImagesDir: TEdit;
    edtSDShieldDiskImagesDir: TEdit;
    gbBaseK1013Adresses: TGroupBox;
    gbDiskMounts1: TGroupBox;
    gbConsoleColorScheme: TGroupBox;
    lblWhiteScheme: TLabel;
    lblGreenScheme: TLabel;
    lblAmberScheme: TLabel;
    lblSDShieldDiskImagesDir: TLabel;
    lblUserRam: TLabel;
    lblSystemRam: TLabel;
    lblK1013DiskImagesDir: TLabel;
    lblK1013Disk0Name: TLabel;
    lblK1013Disk1Name: TLabel;
    lblK1013Disk2Name: TLabel;
    lblK1013Disk3Name: TLabel;
    lblK1013Disk0: TLabel;
    lblK1013Disk1: TLabel;
    lblK1013Disk2: TLabel;
    lblK1013Disk3: TLabel;
    cbOptionSwitch: TCheckBox;
    gbRRIOTIrq: TGroupBox;
    cbRRIOT002Irq: TCheckBox;
    cbRRIOT003Irq: TCheckBox;
    rbAmberScheme: TRadioButton;
    lblCustomScheme: TLabel;
    rbCustomScheme: TRadioButton;
    rbWhiteScheme: TRadioButton;
    rbGreenScheme: TRadioButton;
    SDShieldEnableButton: TButton;
    Bwozmon: TButton;
    RadioGroup1: TRadioGroup;
    rgBaseVideoAddress: TRadioGroup;
    rgStretch: TRadioGroup;
    rbfocal: TRadioButton;
    cbTypeAhead: TCheckBox;
    rbnormal: TRadioButton;
    BK1013enabled: TButton;
    SelectDefaultDirectoryDialog: TSelectDirectoryDialog;
    gbDiskMounts: TGroupBox;
    lblSDShieldDisk0: TLabel;
    lblSDShieldDisk1: TLabel;
    lblSDShieldDisk2: TLabel;
    lblSDShieldDisk3: TLabel;
    lblSDShieldDisk0Name: TLabel;
    lblSDShieldDisk1Name: TLabel;
    lblSDShieldDisk2Name: TLabel;
    lblSDShieldDisk3Name: TLabel;
    btnSDShieldDisk0: TButton;
    btnSDShieldDisk1: TButton;
    btnSDShieldDisk2: TButton;
    btnSDShieldDisk3: TButton;
    lblSaveConfig: TLabel;
    btnSelectSDShieldDiskImagesDir: TButton;
    btnK1013Disk0: TButton;
    btnK1013Disk1: TButton;
    btnK1013Disk2: TButton;
    btnK1013Disk3: TButton;
    procedure bexitClick(Sender: TObject);
    procedure bResetDefaultsClick(Sender: TObject);
    procedure BK1008EnabledClick(Sender: TObject);
    procedure BSlowDownClick(Sender: TObject);
    procedure BRefreshK1008Click(Sender: TObject);
    procedure BsetdefaultworkingdirClick(Sender: TObject);
    procedure bSetupSerialPortClick(Sender: TObject);
    procedure bTapeHookEnabledClick(Sender: TObject);
    procedure bUseSerialPortClick(Sender: TObject);
    procedure RadioGroup1Click(Sender: TObject);
    procedure rbSchemeChange(Sender: TObject);
    procedure btnConfigGreenSchemeClick(Sender: TObject);
    procedure btnConfigAmberSchemeClick(Sender: TObject);
    procedure btnConfigWhiteSchemeClick(Sender: TObject);
    procedure btnConfigCustomSchemeClick(Sender: TObject);
    procedure SDShieldEnableButtonClick(Sender: TObject);
    procedure BK1013enabledClick(Sender: TObject);
    procedure BwozmonClick(Sender: TObject);

    procedure FormActivate(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure rbfocalClick(Sender: TObject);
    procedure rbnormalClick(Sender: TObject);
    procedure cbTypeAheadClick(Sender: TObject);
    procedure rgBaseVideoAddressClick(Sender: TObject);
    procedure rgStretchClick(Sender: TObject);
    procedure cbOptionSwitchClick(Sender: TObject);
    procedure cbRRIOT002IrqClick(Sender: TObject);
    procedure cbRRIOT003IrqClick(Sender: TObject);
    procedure cbK1008UseConsoleColorsClick(Sender: TObject);

    procedure btnSDShieldDisk0Click(Sender: TObject);
    procedure btnSDShieldDisk1Click(Sender: TObject);
    procedure btnSDShieldDisk2Click(Sender: TObject);
    procedure btnSDShieldDisk3Click(Sender: TObject);
    procedure btnK1013Disk0Click(Sender: TObject);
    procedure btnK1013Disk1Click(Sender: TObject);
    procedure btnK1013Disk2Click(Sender: TObject);
    procedure btnK1013Disk3Click(Sender: TObject);

    procedure btnSaveConfigSDShieldClick(Sender: TObject);
    procedure btnSaveConfigK1013Click(Sender: TObject);

    procedure btnSelectSDShieldDiskImagesDirClick(Sender: TObject);
    procedure btnSelectK1013DiskImagesDirClick(Sender: TObject);

    procedure edtSDShieldDiskImagesDirChange(Sender: TObject);
    procedure edtK1013DiskImagesDirChange(Sender: TObject);

    procedure cmbUserBlockChange(Sender: TObject);
    procedure cmbSystemBlockChange(Sender: TObject);
    procedure cmbUserBlockEnter(Sender: TObject);
    procedure cmbSystemBlockEnter(Sender: TObject);

    procedure UpdateDiskUI(Drive: Byte);
    procedure UpdateDiskUIK1013(Drive: Byte);
  private
    FSDShieldDiskButtons: array[0..MAX_DISKS-1] of TButton;
    FSDShieldDiskLabels:  array[0..MAX_DISKS-1] of TLabel;
    FK1013DiskButtons: array[0..MAX_DISKS-1] of TButton;
    FK1013DiskLabels:  array[0..MAX_DISKS-1] of TLabel;
    FUserBlockOldIndex: Integer;
    FSystemBlockOldIndex: Integer;

    procedure DiskChanged(Sender: TObject);
    procedure DiskChangedK1013(Sender: TObject);
    procedure UpdateAllDisks;
    procedure UpdateAllK1013Disks;
    procedure HandleDiskClick(Drive: Byte);
    procedure HandleDiskClickK1013(Drive: Byte);
    procedure SetShieldControlsEnabled(AEnabled: Boolean);
    procedure SetK1013ControlsEnabled(AEnabled: Boolean);
    procedure ApplySchemeFromColors(AScheme: TSchemeType;
      AFontColor, ABkColor: TColor; const AName: string;
      ACheckAndApply: Boolean);
    procedure UpdateSlowDownCaption;
    procedure SetK1013EnabledCaption(AEnabled: Boolean);
    procedure SetSDShieldEnabledCaption(AEnabled: Boolean);
    procedure SetTapeEnabledCaption(AEnabled: Boolean);
    procedure LoadConsoleSchemesUI;
    procedure ApplyRRIOTIrqConfig;
    procedure LoadRRIOTIrqUI;
    procedure ConfigSchemeClick(AScheme: TSchemeType; ALabel: TLabel; ARadioButton: TRadioButton);

  public

  end;


const
  txtUSinternational = 'US International' ;
  txtGerman          = 'German' ;
  txtBelgiumFrench   = 'Belgium France' ;

var
  fsettings: Tfsettings;
  SDShieldEnabled: Boolean;
  K1013Enabled: Boolean;
  Disks: TDisks;

implementation

{$R *.lfm}

uses uconsole, ukim1, uSDShield, udiskmountdialog, udiskmountdialogk1013, ukim1imd, uk1013 ;

var
  fDiskMountDialogK1013: TfDiskMountDialogK1013;

const
{$I wozmon.inc }
{ Tfsettings }

procedure Tfsettings.BsetdefaultworkingdirClick(Sender: TObject);
begin
  if SelectDefaultDirectoryDialog.execute
    then
      begin
        ShowMessage('Default work folder set to '
                    + SelectDefaultDirectoryDialog.filename) ;
        SetCurrentDir( SelectDefaultDirectoryDialog.filename) ;
        SetDefaultDirectory( SelectDefaultDirectoryDialog.filename) ;
      end ;
end ;

procedure Tfsettings.bSetupSerialPortClick(Sender: TObject);
begin
  fKIM1SIM.SerialPort.ShowSetupDialog ;
  fKIM1SIM.SaveSerialPortConfig;
end;

procedure Tfsettings.bResetDefaultsClick(Sender: TObject);
var
  i: Byte;
  WasK1013Enabled, WasSDShieldEnabled: Boolean;
begin
  WasK1013Enabled := K1013Enabled;
  WasSDShieldEnabled := SDShieldEnabled;

  ResetAllToDefaults;

  LoadConsoleSchemesUI;

  if breaksetting = normal
    then
      rbnormal.Checked := True
  else if breaksetting = focal
    then
      rbfocal.Checked := True;
  cbTypeAhead.Checked := GetConsoleTypeAhead;

  rgBaseVideoAddress.ItemIndex := 4;          { $A000 }
  rgStretch.ItemIndex := GetK1008Multiple - 1;
  if k1008enabled then
  begin
    InitK1008;
    RefreshK1008;
  end;

  if WasK1013Enabled then
  begin
    K1013FDC.SetEnabled(False);
    for i := 0 to MAX_DISKS - 1 do
    begin
      ImdController.Unmount(i);
      FK1013DiskButtons[i].Caption := 'Mount';
      FK1013DiskLabels[i].Caption := '__';
    end;
  end;
  K1013Enabled := False;
  SetK1013ControlsEnabled(False);
  SetK1013EnabledCaption(False);
  cmbUserBlock.ItemIndex := cmbUserBlock.Items.IndexOf('$' + IntToHex(GetK1013Usrram, 4));
  cmbSystemBlock.ItemIndex := cmbSystemBlock.Items.IndexOf('$' + IntToHex(GetK1013Sysram, 4));
  edtK1013DiskImagesDir.Text := GetK1013Images;
  cbOptionSwitch.Checked := False;
  cbK1008UseConsoleColors.Checked := False;
  LoadRRIOTIrqUI;

  if WasSDShieldEnabled then
  begin
    SDShield.SetEnabled(False);
    for i := 0 to MAX_DISKS - 1 do
    begin
      Disks.Unmount(i);
      FSDShieldDiskButtons[i].Caption := 'Mount';
      FSDShieldDiskLabels[i].Caption := '__';
    end;
  end;
  SDShieldEnabled := False;
  SetShieldControlsEnabled(False);
  SetSDShieldEnabledCaption(False);
  edtSDShieldDiskImagesDir.Text := GetSDShieldImages;

  TapeHookEnabled := GetTapeEnabled;
  SetTapeEnabledCaption(TapeHookEnabled);

  UpdateSlowDownCaption;

  fKIM1SIM.ApplySerialPortConfig;
end;

procedure Tfsettings.bTapeHookEnabledClick(Sender: TObject);
begin
  TapeHookEnabled := not TapeHookEnabled;
  SetTapeEnabled(TapeHookEnabled);
  SetTapeEnabledCaption(TapeHookEnabled);
end;

procedure Tfsettings.bUseSerialPortClick(Sender: TObject);
begin
if SerialOut
  then
    begin
      fKIM1SIM.SerialPort.Close ;
      SerialOut := false ;
      Fconsole.visible := true ;
      BUseSerialPort.caption := 'Use Serial Port'
    end
  else
    begin
      fKIM1SIM.SerialPort.Open ;
      SerialOut := true ;
      Fconsole.visible := false ;
      BUseSerialPort.caption := 'Use Console' ;
      SwitchTTYon ;
    end;
end ;

procedure Tfsettings.RadioGroup1Click(Sender: TObject);
begin

end;

procedure Tfsettings.rbSchemeChange(Sender: TObject);
begin
  if rbGreenScheme.Checked then
  begin
    SetActiveScheme(stGreen);
    SetConsoleConfig(lblGreenScheme.Font.Color, lblGreenScheme.Color)
  end
  else if rbAmberScheme.Checked then
  begin
    SetActiveScheme(stAmber);
    SetConsoleConfig(lblAmberScheme.Font.Color, lblAmberScheme.Color)
  end
  else if rbWhiteScheme.Checked then
  begin
    SetActiveScheme(stWhite);
    SetConsoleConfig(lblWhiteScheme.Font.Color, lblWhiteScheme.Color)
  end
  else if rbCustomScheme.Checked then
  begin
    SetActiveScheme(stCustom);
    SetConsoleConfig(lblCustomScheme.Font.Color, lblCustomScheme.Color);
  end;
  if cbK1008UseConsoleColors.Checked then
    ApplyK1008Config;
end;

procedure Tfsettings.ApplySchemeFromColors(AScheme: TSchemeType;
  AFontColor, ABkColor: TColor; const AName: string;
  ACheckAndApply: Boolean);

  { Updates one scheme slot's preview label and radio button caption, then
    triggers the active-scheme handler when required.
  
    When ACheckAndApply is True and the radio button is not yet checked,
    setting Checked := True fires OnChange (rbSchemeChange) automatically,
    so we must NOT call it again to avoid applying the config twice.
    When the button is already checked, OnChange does not fire, so we call
    rbSchemeChange manually to ensure the console is kept in sync. }
  procedure UpdateSlot(ALabel: TLabel; ARadio: TRadioButton);
  begin
    ALabel.Font.Color := AFontColor;
    ALabel.Color      := ABkColor;
    ARadio.Caption    := AName;
    if ACheckAndApply then
    begin
      if not ARadio.Checked then
        ARadio.Checked := True        { OnChange fires rbSchemeChange automatically }
      else
        rbSchemeChange(nil);          { Already checked; fire the handler manually }
    end
    else if ARadio.Checked then
      rbSchemeChange(nil);            { Not applying, but refresh if this is the active slot }
  end;

begin
  SetSchemeColors(AScheme, AFontColor, ABkColor);
  SetSchemeName(AScheme, AName);
  case AScheme of
    stGreen:  UpdateSlot(lblGreenScheme,  rbGreenScheme);
    stAmber:  UpdateSlot(lblAmberScheme,  rbAmberScheme);
    stWhite:  UpdateSlot(lblWhiteScheme,  rbWhiteScheme);
    stCustom: UpdateSlot(lblCustomScheme, rbCustomScheme);
  end;
end;

procedure Tfsettings.LoadConsoleSchemesUI;

  { Applies stored colors and name for one scheme slot to its UI controls. }
  procedure LoadSchemeUI(AScheme: TSchemeType; ALabel: TLabel; ARadio: TRadioButton);
  begin
    ALabel.Font.Color := GetSchemeFontColor(AScheme);
    ALabel.Color      := GetSchemeBkColor(AScheme);
    ARadio.Caption    := GetSchemeName(AScheme);
  end;

begin
  LoadSchemeUI(stGreen,  lblGreenScheme,  rbGreenScheme);
  LoadSchemeUI(stAmber,  lblAmberScheme,  rbAmberScheme);
  LoadSchemeUI(stWhite,  lblWhiteScheme,  rbWhiteScheme);
  LoadSchemeUI(stCustom, lblCustomScheme, rbCustomScheme);

  { Select the radio button that matches the currently active scheme. }
  case GetActiveScheme of
    stGreen:  rbGreenScheme.Checked := True;
    stAmber:  rbAmberScheme.Checked := True;
    stWhite:  rbWhiteScheme.Checked := True;
    stCustom: rbCustomScheme.Checked := True;
  end;

  { Propagate the active scheme to the console (OnChange may not fire if the
   radio button was already in the checked state before this call). }
  rbSchemeChange(nil);
end;

procedure Tfsettings.ConfigSchemeClick(AScheme: TSchemeType; ALabel: TLabel; ARadioButton: TRadioButton);
begin
  fcolors := Tfcolors.Create(Application);
  fcolors.OnApplyScheme := @ApplySchemeFromColors;
  fcolors.SetScheme(AScheme, ARadioButton.Caption, ALabel.Font.Color, ALabel.Color);
  fcolors.Show;
end;

procedure Tfsettings.btnConfigGreenSchemeClick(Sender: TObject);
begin
  ConfigSchemeClick(stGreen, lblGreenScheme, rbGreenScheme);
end;

procedure Tfsettings.btnConfigAmberSchemeClick(Sender: TObject);
begin
  ConfigSchemeClick(stAmber, lblAmberScheme, rbAmberScheme);
end;

procedure Tfsettings.btnConfigWhiteSchemeClick(Sender: TObject);
begin
  ConfigSchemeClick(stWhite, lblWhiteScheme, rbWhiteScheme);
end;

procedure Tfsettings.btnConfigCustomSchemeClick(Sender: TObject);
begin
  ConfigSchemeClick(stCustom, lblCustomScheme, rbCustomScheme);
end;

procedure Tfsettings.SDShieldEnableButtonClick(Sender: TObject);
var
  i: Byte;
begin
  SDShieldEnabled := not SDShieldEnabled;
  SetSDShieldEnabled(SDShieldEnabled);

  if SDShieldEnabled then
  begin
    SDShield.SetEnabled(True);
    SDShield.SetDiskImagesDir(edtSDShieldDiskImagesDir.Text);
    SetSDShieldEnabledCaption(True);
    SetShieldControlsEnabled(True);
    Disks.SetDiskImagesDir(edtSDShieldDiskImagesDir.Text);
    Disks.LoadConfig;
    UpdateAllDisks;
  end
  else
  begin
    SDShield.SetEnabled(False);
    SetSDShieldEnabledCaption(False);
    SetShieldControlsEnabled(False);
    for i := 0 to MAX_DISKS - 1 do
    begin
      Disks.Unmount(i);
      FSDShieldDiskButtons[i].Caption := 'Mount';
      FSDShieldDiskLabels[i].Caption  := '__';
    end;
  end;
end;

procedure Tfsettings.BK1013enabledClick(Sender: TObject);
var
  i: Byte;
begin
  K1013Enabled := not K1013Enabled;
  SetK1013Enabled(K1013Enabled);

  if K1013Enabled then
  begin
    K1013FDC.SetUserBlock(StrToInt(cmbUserBlock.Text));
    K1013FDC.SetSystemBlock(StrToInt(cmbSystemBlock.Text));
    K1013FDC.SetEnabled(True);
    K1013FDC.SetImdController(ImdController);
    K1013FDC.SetOptionSwitch(cbOptionSwitch.Checked);
    ImdController.SetDiskImagesDir(edtK1013DiskImagesDir.Text);
    ImdController.LoadConfig;
    SetK1013EnabledCaption(True);
    SetK1013ControlsEnabled(True);
    UpdateAllK1013Disks;
  end
  else
  begin
    K1013FDC.SetEnabled(False);
    SetK1013EnabledCaption(False);
    SetK1013ControlsEnabled(False);
    for i := 0 to MAX_DISKS - 1 do
    begin
      ImdController.Unmount(i);
      FK1013DiskButtons[i].Caption := 'Mount';
      FK1013DiskLabels[i].Caption  := '__';
    end;
  end;
end;

procedure Tfsettings.BwozmonClick(Sender: TObject);
var
   cnt : integer ;

begin
   { load wozmon }
   for cnt := 0 to wozmonsize - 1 do
     begin
       memory[wozmonload + cnt] := wozmon[cnt] ;
     end ;

   ShowMessage('Wozmon loaded, start at $1AA0, X for KIM-1') ;
end;

procedure Tfsettings.FormActivate(Sender: TObject);
begin
    if breaksetting = normal
    then
      rbnormal.checked := true
    else if breaksetting = focal
    then
      rbfocal.checked := true ;

  case GetK1008BaseAddress of
    $2000: rgBaseVideoAddress.ItemIndex := 0;
    $4000: rgBaseVideoAddress.ItemIndex := 1;
    $6000: rgBaseVideoAddress.ItemIndex := 2;
    $8000: rgBaseVideoAddress.ItemIndex := 3;
    $A000: rgBaseVideoAddress.ItemIndex := 4;
    $C000: rgBaseVideoAddress.ItemIndex := 5;
  end;
  rgStretch.ItemIndex := GetK1008Multiple - 1;
end;

procedure Tfsettings.FormCreate(Sender: TObject);
begin
  ShowInTaskBar := stAlways ;
  borderIcons := [biSystemMenu,biMaximize] ;

  if breaksetting = normal
    then
      rbnormal.checked := true
  else if breaksetting = focal
    then
      rbfocal.checked := true ;
  cbTypeAhead.Checked := GetConsoleTypeAhead;

  UpdateSlowDownCaption;

  SetSDShieldEnabledCaption(GetSDShieldEnabled);
  SetK1013EnabledCaption(GetK1013Enabled);
  SetTapeEnabledCaption(GetTapeEnabled);

  { Build SDShield drive control arrays for indexed access in UpdateDiskUI }
  FSDShieldDiskButtons[0] := btnSDShieldDisk0;
  FSDShieldDiskButtons[1] := btnSDShieldDisk1;
  FSDShieldDiskButtons[2] := btnSDShieldDisk2;
  FSDShieldDiskButtons[3] := btnSDShieldDisk3;
  FSDShieldDiskLabels[0]  := lblSDShieldDisk0;
  FSDShieldDiskLabels[1]  := lblSDShieldDisk1;
  FSDShieldDiskLabels[2]  := lblSDShieldDisk2;
  FSDShieldDiskLabels[3]  := lblSDShieldDisk3;

  { Build K-1013 drive control arrays for indexed access in UpdateDiskUIK1013 }
  FK1013DiskButtons[0] := btnK1013Disk0;
  FK1013DiskButtons[1] := btnK1013Disk1;
  FK1013DiskButtons[2] := btnK1013Disk2;
  FK1013DiskButtons[3] := btnK1013Disk3;
  FK1013DiskLabels[0]  := lblK1013Disk0;
  FK1013DiskLabels[1]  := lblK1013Disk1;
  FK1013DiskLabels[2]  := lblK1013Disk2;
  FK1013DiskLabels[3]  := lblK1013Disk3;

  { Initialize SDShield UI (SDShieldEnabled global still False, so OnChange handlers exit early) }
  Disks := SDShield.FDisks;
  Disks.OnDiskChanged := @DiskChanged;
  edtSDShieldDiskImagesDir.Text := GetSDShieldImages;
  Disks.SetDiskImagesDir(edtSDShieldDiskImagesDir.Text);

  { Initialize K-1013 UI (K1013Enabled global still False, so OnChange handlers exit early) }
  ImdController.OnDiskChanged := @DiskChangedK1013;
  Application.CreateForm(TfDiskMountDialogK1013, fDiskMountDialogK1013);
  edtK1013DiskImagesDir.Text := GetK1013Images;
  ImdController.SetDiskImagesDir(edtK1013DiskImagesDir.Text);
  cbOptionSwitch.Checked := GetK1013OptionSwitch;
  cbK1008UseConsoleColors.Checked := GetK1008UseConsoleColors;
  LoadRRIOTIrqUI;

  { Initialize ComboBoxes with valid addresses }
  cmbUserBlock.Items.Text := '$2000' + LineEnding + '$4000' + LineEnding + '$6000' + LineEnding + '$8000' + LineEnding + '$A000' + LineEnding + '$C000' + LineEnding + '$E000';
  cmbSystemBlock.Items.Text := '$2000' + LineEnding + '$4000' + LineEnding + '$6000' + LineEnding + '$8000' + LineEnding + '$A000' + LineEnding + '$C000' + LineEnding + '$E000';
  cmbUserBlock.ItemIndex := cmbUserBlock.Items.IndexOf('$' + IntToHex(GetK1013Usrram, 4));
  cmbSystemBlock.ItemIndex := cmbSystemBlock.Items.IndexOf('$' + IntToHex(GetK1013Sysram, 4));
  if cmbUserBlock.ItemIndex < 0 then cmbUserBlock.ItemIndex := 5;
  if cmbSystemBlock.ItemIndex < 0 then cmbSystemBlock.ItemIndex := 6;
  FUserBlockOldIndex := cmbUserBlock.ItemIndex;
  FSystemBlockOldIndex := cmbSystemBlock.ItemIndex;

  K1013FDC.SetUserBlock(StrToInt(cmbUserBlock.Text));
  K1013FDC.SetSystemBlock(StrToInt(cmbSystemBlock.Text));

  { Load K1013 enabled state and update UI }
  K1013Enabled := GetK1013Enabled;
  K1013FDC.SetEnabled(K1013Enabled);
  SetK1013ControlsEnabled(K1013Enabled);
  if K1013Enabled then
  begin
    K1013FDC.SetUserBlock(StrToInt(cmbUserBlock.Text));
    K1013FDC.SetSystemBlock(StrToInt(cmbSystemBlock.Text));
    K1013FDC.SetEnabled(True);
    K1013FDC.SetImdController(ImdController);
    K1013FDC.SetOptionSwitch(cbOptionSwitch.Checked);
    ImdController.SetDiskImagesDir(edtK1013DiskImagesDir.Text);
    ImdController.LoadConfig;
    SetK1013EnabledCaption(True);
    SetK1013ControlsEnabled(True);
    UpdateAllK1013Disks;
  end;

  { Load console colour schemes into the UI (colours, names, active selection) }
  LoadConsoleSchemesUI;

  { Load SDShield enabled state and update UI }
  SDShieldEnabled := GetSDShieldEnabled;
  SDShield.SetEnabled(SDShieldEnabled);
  SetShieldControlsEnabled(SDShieldEnabled);
  if SDShieldEnabled then
  begin
    SDShield.SetEnabled(True);
    SDShield.SetDiskImagesDir(edtSDShieldDiskImagesDir.Text);
    SetSDShieldEnabledCaption(True);
    SetShieldControlsEnabled(True);
    Disks.SetDiskImagesDir(edtSDShieldDiskImagesDir.Text);
    Disks.LoadConfig;
    UpdateAllDisks;
  end;

  fKIM1SIM.ApplySerialPortConfig;
end;

procedure Tfsettings.DiskChanged(Sender: TObject);
begin
  UpdateAllDisks;
end;

procedure Tfsettings.DiskChangedK1013(Sender: TObject);
begin
  UpdateAllK1013Disks;
end;

procedure Tfsettings.FormDestroy(Sender: TObject);
begin
  if Disks <> nil then
    Disks.OnDiskChanged := nil;
end;

procedure Tfsettings.rbfocalClick(Sender: TObject);
begin
  breaksetting := focal ;

end;

procedure Tfsettings.rbnormalClick(Sender: TObject);
begin
  breaksetting := normal ;
end;

procedure Tfsettings.cbTypeAheadClick(Sender: TObject);
begin
  SetConsoleTypeAhead(cbTypeAhead.Checked);
end;

procedure Tfsettings.cbOptionSwitchClick(Sender: TObject);
begin
  SetK1013OptionSwitch(cbOptionSwitch.Checked);
  if K1013Enabled then
    K1013FDC.SetOptionSwitch(cbOptionSwitch.Checked);
end;

procedure Tfsettings.ApplyRRIOTIrqConfig;
begin
  IrqBus.SetConnected(Timer002.IrqLine, GetRRIOT002Irq);
  IrqBus.SetConnected(Timer003.IrqLine, GetRRIOT003Irq);
end;

procedure Tfsettings.LoadRRIOTIrqUI;
begin
  cbRRIOT002Irq.Checked := GetRRIOT002Irq;
  cbRRIOT003Irq.Checked := GetRRIOT003Irq;
  ApplyRRIOTIrqConfig;
end;

procedure Tfsettings.cbRRIOT002IrqClick(Sender: TObject);
begin
  SetRRIOT002Irq(cbRRIOT002Irq.Checked);
  ApplyRRIOTIrqConfig;
end;

procedure Tfsettings.cbRRIOT003IrqClick(Sender: TObject);
begin
  SetRRIOT003Irq(cbRRIOT003Irq.Checked);
  ApplyRRIOTIrqConfig;
end;

procedure Tfsettings.cbK1008UseConsoleColorsClick(Sender: TObject);
begin
  SetK1008UseConsoleColors(cbK1008UseConsoleColors.Checked);
  ApplyK1008Config;
end;

procedure Tfsettings.rgBaseVideoAddressClick(Sender: TObject);
begin
  case rgBaseVideoAddress.ItemIndex of
    0: SetK1008BaseAddress($2000);
    1: SetK1008BaseAddress($4000);
    2: SetK1008BaseAddress($6000);
    3: SetK1008BaseAddress($8000);
    4: SetK1008BaseAddress($A000);
    5: SetK1008BaseAddress($C000);
  end;
  ApplyK1008Config;
end;

procedure Tfsettings.rgStretchClick(Sender: TObject);
begin
  SetK1008Multiple(rgStretch.ItemIndex + 1);
  if K1008Enabled then
  begin
    InitK1008;
    RefreshK1008;
  end;
end;

procedure Tfsettings.bexitClick(Sender: TObject);
begin
  fsettings.visible := false ;
end;

procedure Tfsettings.BK1008EnabledClick(Sender: TObject);
begin
  K1008Enabled := not K1008Enabled;
  FK1008.Visible := K1008Enabled;
  if K1008Enabled then
  begin
    BK1008Enabled.Caption := 'Disable MTU K-1008 Visible Memory';
    ApplyK1008Config;
    RefreshK1008;
  end
  else
    BK1008Enabled.Caption := 'Enable MTU K-1008 Visible Memory';
end;

procedure Tfsettings.UpdateSlowDownCaption;
begin
  if GetSlowDown then
    BSlowdown.caption := 'Full speed'
  else
    BSlowdown.caption := 'Slow down to 1 MHz';
end;

procedure Tfsettings.SetK1013EnabledCaption(AEnabled: Boolean);
begin
  if AEnabled then
    BK1013enabled.Caption := 'Disable MTU K-1013 emulation'
  else
    BK1013enabled.Caption := 'Enable MTU K-1013 emulation';
end;

procedure Tfsettings.SetSDShieldEnabledCaption(AEnabled: Boolean);
begin
  if AEnabled then
    SDShieldEnableButton.Caption := 'Disable Corsham SDShield emulation'
  else
    SDShieldEnableButton.Caption := 'Enable Corsham SDShield emulation';
end;

procedure Tfsettings.SetTapeEnabledCaption(AEnabled: Boolean);
begin
  if AEnabled then
    bTapeHookEnabled.Caption := 'Disable KIM Tape emulation'
  else
    bTapeHookEnabled.Caption := 'Enable KIM Tape emulation';
end;

procedure Tfsettings.BSlowDownClick(Sender: TObject);
begin
  SetSlowDown(not GetSlowDown);
  fKIM1SIM.ApplySlowDownSetting;
  UpdateSlowDownCaption;
end;

procedure Tfsettings.BRefreshK1008Click(Sender: TObject);
begin
  if K1008Enabled then
    RefreshK1008;
end;

procedure Tfsettings.cmbUserBlockChange(Sender: TObject);
var
  Addr: Word;
  OtherAddr: Word;
begin
  if not K1013Enabled then
    Exit;

  try
    Addr := StrToInt(cmbUserBlock.Text);
    try
      OtherAddr := StrToInt(cmbSystemBlock.Text);
      if Addr = OtherAddr then
      begin
        ShowMessage('User RAM and System RAM addresses must be different.');
        cmbUserBlock.ItemIndex := FUserBlockOldIndex;
        Exit;
      end;
    except
      OtherAddr := 0;
    end;
    K1013FDC.SetUserBlock(Addr);
    SetK1013Usrram(Addr);
  except
    cmbUserBlock.ItemIndex := FUserBlockOldIndex;
  end;
end;

procedure Tfsettings.cmbSystemBlockChange(Sender: TObject);
var
  Addr: Word;
  OtherAddr: Word;
begin
  if not K1013Enabled then
    Exit;

  try
    Addr := StrToInt(cmbSystemBlock.Text);
    try
      OtherAddr := StrToInt(cmbUserBlock.Text);
      if Addr = OtherAddr then
      begin
        ShowMessage('User RAM and System RAM addresses must be different.');
        cmbSystemBlock.ItemIndex := FSystemBlockOldIndex;
        Exit;
      end;
    except
      OtherAddr := 0;
    end;
    K1013FDC.SetSystemBlock(Addr);
    SetK1013Sysram(Addr);
  except
    cmbSystemBlock.ItemIndex := FSystemBlockOldIndex;
  end;
end;

procedure Tfsettings.cmbUserBlockEnter(Sender: TObject);
begin
  FUserBlockOldIndex := cmbUserBlock.ItemIndex;
end;

procedure Tfsettings.cmbSystemBlockEnter(Sender: TObject);
begin
  FSystemBlockOldIndex := cmbSystemBlock.ItemIndex;
end;

procedure Tfsettings.UpdateDiskUI(Drive: Byte);
var
  IsMounted: Boolean;
begin
  if (Disks = nil) or not SDShieldEnabled then
    Exit;

  IsMounted := Disks.isMounted(Drive);

  if IsMounted then
  begin
    FSDShieldDiskButtons[Drive].Caption := Disks.GetFilename(Drive);
    if Disks.isReadOnly(Drive) then
      FSDShieldDiskLabels[Drive].Caption := 'RO'
    else
      FSDShieldDiskLabels[Drive].Caption := 'WR';
  end
  else
  begin
    FSDShieldDiskButtons[Drive].Caption := 'Mount';
    FSDShieldDiskLabels[Drive].Caption  := '__';
  end;
end;

procedure Tfsettings.UpdateDiskUIK1013(Drive: Byte);
var
  IsMounted: Boolean;
begin
  if (ImdController = nil) or not K1013Enabled then
    Exit;

  IsMounted := ImdController.IsMounted(Drive);

  if IsMounted then
  begin
    FK1013DiskButtons[Drive].Caption := ImdController.GetImageName(Drive);
    if ImdController.IsReadOnly(Drive) then
      FK1013DiskLabels[Drive].Caption := 'RO'
    else
      FK1013DiskLabels[Drive].Caption := 'WR';
  end
  else
  begin
    FK1013DiskButtons[Drive].Caption := 'Mount';
    FK1013DiskLabels[Drive].Caption  := '__';
  end;
end;

procedure Tfsettings.HandleDiskClick(Drive: Byte);
var
  MountResult: TDiskMountDialogResult;
begin
  if (Disks = nil) or not SDShieldEnabled then
    Exit;

  MountResult := fDiskMountDialog.Execute(
                   'Disk ' + IntToStr(Drive),
                   Disks.GetFilename(Drive),
                   Disks.isMounted(Drive),
                   Disks.isReadOnly(Drive),
                   edtSDShieldDiskImagesDir.Text,
                   Disks);

  case MountResult of
    dmrMount:
      if not Disks.Mount(Drive, fDiskMountDialog.edtFilename.Text,
                         fDiskMountDialog.cbReadOnly.Checked) then
        ShowMessage('Error mounting disk: ' +
                    GetErrorDescription(Disks.GetErrorCode));
    dmrUnmount:
      Disks.Unmount(Drive);
    dmrApply:
      begin
        Disks.Unmount(Drive);
        if not Disks.Mount(Drive, Disks.GetFilename(Drive),
                           fDiskMountDialog.cbReadOnly.Checked) then
          ShowMessage('Error re-mounting disk: ' +
                      GetErrorDescription(Disks.GetErrorCode));
      end;
  end;

  UpdateDiskUI(Drive);
end;

procedure Tfsettings.HandleDiskClickK1013(Drive: Byte);
var
  MountResult: TDiskMountDialogResult;
  Status: array of Byte;
begin
  Status := nil;
  if (ImdController = nil) or not K1013Enabled then
    Exit;

  MountResult := fDiskMountDialogK1013.Execute(
                   'Disk ' + IntToStr(Drive),
                   ImdController.GetImageName(Drive),
                   ImdController.IsMounted(Drive),
                   ImdController.IsReadOnly(Drive),
                   edtK1013DiskImagesDir.Text,
                   ImdController);

  case MountResult of
    dmrMount:
      if not ImdController.Mount(Drive, fDiskMountDialogK1013.edtFilename.Text,
                                 fDiskMountDialogK1013.cbReadOnly.Checked,
                                 Status) then
        ShowMessage('Error mounting disk: ' +
                    ImdController.GetErrorDescription);
    dmrUnmount:
      ImdController.Unmount(Drive);
    dmrApply:
      begin
        ImdController.Unmount(Drive);
        if not ImdController.Mount(Drive, ImdController.GetImageName(Drive),
                                   fDiskMountDialogK1013.cbReadOnly.Checked,
                                   Status) then
          ShowMessage('Error re-mounting disk: ' +
                      ImdController.GetErrorDescription);
      end;
  end;

  UpdateDiskUIK1013(Drive);
end;

procedure Tfsettings.btnSDShieldDisk0Click(Sender: TObject); begin HandleDiskClick(0); end;
procedure Tfsettings.btnSDShieldDisk1Click(Sender: TObject); begin HandleDiskClick(1); end;
procedure Tfsettings.btnSDShieldDisk2Click(Sender: TObject); begin HandleDiskClick(2); end;
procedure Tfsettings.btnSDShieldDisk3Click(Sender: TObject); begin HandleDiskClick(3); end;

procedure Tfsettings.btnK1013Disk0Click(Sender: TObject); begin HandleDiskClickK1013(0); end;
procedure Tfsettings.btnK1013Disk1Click(Sender: TObject); begin HandleDiskClickK1013(1); end;
procedure Tfsettings.btnK1013Disk2Click(Sender: TObject); begin HandleDiskClickK1013(2); end;
procedure Tfsettings.btnK1013Disk3Click(Sender: TObject); begin HandleDiskClickK1013(3); end;

procedure Tfsettings.btnSaveConfigSDShieldClick(Sender: TObject);
begin
  if (Disks = nil) or not SDShieldEnabled then
    Exit;

  if Disks.SaveConfig then
    ShowMessage('Configuration saved successfully')
  else
    ShowMessage('Error saving configuration: ' + GetErrorDescription(Disks.GetErrorCode));
end;

procedure Tfsettings.btnSaveConfigK1013Click(Sender: TObject);
begin
  if (ImdController = nil) or not K1013Enabled then
    Exit;

  if ImdController.SaveConfig then
    ShowMessage('Configuration saved successfully')
  else
    ShowMessage('Error saving configuration');
end;

procedure Tfsettings.btnSelectSDShieldDiskImagesDirClick(Sender: TObject);
var
  SelectedDir: string;
begin
  if (Disks = nil) or not SDShieldEnabled then
    Exit;

  if Disks.isMounted(0) or Disks.isMounted(1) or Disks.isMounted(2) or Disks.isMounted(3) then
  begin
    ShowMessage('Cannot change disk images directory while a disk is mounted. Unmount all disks first.');
    Exit;
  end;

  SelectedDir := GetSDShieldImages;
  ForceDirectories(SelectedDir);

  SelectDefaultDirectoryDialog.InitialDir := ExtractFilePath(SelectedDir);
  SelectDefaultDirectoryDialog.FileName   := SelectedDir;

  if not SelectDefaultDirectoryDialog.Execute then
    Exit;

  SelectedDir := SelectDefaultDirectoryDialog.FileName;
  if not DirectoryExists(SelectedDir) then
  begin
    if MessageDlg('Directory does not exist. Create it?', mtConfirmation, mbYesNo, 0) = mrYes then
      ForceDirectories(SelectedDir)
    else
      Exit;
  end;
  edtSDShieldDiskImagesDir.Text := CleanDirPath(SelectedDir);
end;

procedure Tfsettings.btnSelectK1013DiskImagesDirClick(Sender: TObject);
var
  SelectedDir: string;
begin
  if (ImdController = nil) or not K1013Enabled then
    Exit;

  if ImdController.IsMounted(0) or ImdController.IsMounted(1) or ImdController.IsMounted(2) or ImdController.IsMounted(3) then
  begin
    ShowMessage('Cannot change disk images directory while a disk is mounted. Unmount all disks first.');
    Exit;
  end;

  SelectedDir := GetAppConfigDir(False) + DirectorySeparator + 'k1013';
  ForceDirectories(SelectedDir);

  SelectDefaultDirectoryDialog.InitialDir := ExtractFilePath(SelectedDir);
  SelectDefaultDirectoryDialog.FileName   := SelectedDir;

  if not SelectDefaultDirectoryDialog.Execute then
    Exit;

  SelectedDir := SelectDefaultDirectoryDialog.FileName;
  if not DirectoryExists(SelectedDir) then
  begin
    if MessageDlg('Directory does not exist. Create it?', mtConfirmation, mbYesNo, 0) = mrYes then
      ForceDirectories(SelectedDir)
    else
      Exit;
  end;
  edtK1013DiskImagesDir.Text := CleanDirPath(SelectedDir);
end;

procedure Tfsettings.edtSDShieldDiskImagesDirChange(Sender: TObject);
begin
  if (Disks = nil) or not SDShieldEnabled then
    Exit;

  if Disks.isMounted(0) or Disks.isMounted(1) or Disks.isMounted(2) or Disks.isMounted(3) then
  begin
    ShowMessage('Cannot change disk images directory while a disk is mounted. Unmount all disks first.');
    edtSDShieldDiskImagesDir.Text := Disks.GetDiskImagesDir;
    Exit;
  end;

  Disks.SetDiskImagesDir(edtSDShieldDiskImagesDir.Text);
  Disks.LoadConfig;
  UpdateAllDisks;
  SetSDShieldImages(edtSDShieldDiskImagesDir.Text);
end;

procedure Tfsettings.edtK1013DiskImagesDirChange(Sender: TObject);
begin
  if (ImdController = nil) or not K1013Enabled then
    Exit;

  if ImdController.IsMounted(0) or ImdController.IsMounted(1) or ImdController.IsMounted(2) or ImdController.IsMounted(3) then
  begin
    ShowMessage('Cannot change disk images directory while a disk is mounted. Unmount all disks first.');
    edtK1013DiskImagesDir.Text := ImdController.GetDiskImagesDir;
    Exit;
  end;

  ImdController.SetDiskImagesDir(edtK1013DiskImagesDir.Text);
  ImdController.LoadConfig;
  UpdateAllK1013Disks;
  SetK1013Images(edtK1013DiskImagesDir.Text);
end;

procedure Tfsettings.SetShieldControlsEnabled(AEnabled: Boolean);
begin
  gbDiskMounts.Enabled                   := AEnabled;
  edtSDShieldDiskImagesDir.Enabled       := AEnabled;
  btnSelectSDShieldDiskImagesDir.Enabled := AEnabled;
  btnSaveConfigSDShield.Enabled          := AEnabled;
  lblSDShieldDiskImagesDir.Enabled       := AEnabled;
end;

procedure Tfsettings.SetK1013ControlsEnabled(AEnabled: Boolean);
begin
  gbBaseK1013Adresses.Enabled := AEnabled;
  cbOptionSwitch.Enabled := AEnabled;
  edtK1013DiskImagesDir.Enabled := AEnabled;
  btnSelectK1013DiskImagesDir.Enabled := AEnabled;
  lblK1013DiskImagesDir.Enabled := AEnabled;
  gbDiskMounts1.Enabled := AEnabled;
  btnSaveConfigK1013.Enabled := AEnabled;
end;

procedure Tfsettings.UpdateAllDisks;
var
  i: Byte;
begin
  for i := 0 to MAX_DISKS - 1 do
    UpdateDiskUI(i);
end;

procedure Tfsettings.UpdateAllK1013Disks;
var
  i: Byte;
begin
  for i := 0 to MAX_DISKS - 1 do
    UpdateDiskUIK1013(i);
end;

end.
