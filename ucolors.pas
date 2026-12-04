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

unit ucolors;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls,
  Buttons, uconfig;

type
  TApplySchemeEvent = procedure(AScheme: TSchemeType;
    AFontColor, ABkColor: TColor; const AName: string;
    ACheckAndApply: Boolean) of object;

  { Tfcolors }

  Tfcolors = class(TForm)
    btDefaultScheme: TButton;
    btSwapColors: TButton;
    btSchemeApply: TButton;
    btSchemeOK: TButton;
    btSchemeCancel: TButton;
    cbFontColor: TColorButton;
    cbBackgroundColor: TColorButton;
    Label1: TLabel;
    Label2: TLabel;
    leSchemeName: TLabeledEdit;
    lblShowColorScheme: TLabel;
    procedure btSchemeOKClick(Sender: TObject);
    procedure btDefaultSchemeClick(Sender: TObject);
    procedure btSwapColorsClick(Sender: TObject);
    procedure btSchemeApplyClick(Sender: TObject);
    procedure btSchemeCancelClick(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure UpdatePreview(Sender: TObject);
  private
    FScheme: TSchemeType;
    FOnApplyScheme: TApplySchemeEvent;
  public
    procedure SetScheme(AScheme: TSchemeType; const AName: string;
      AFontColor, ABkColor: TColor);
    property OnApplyScheme: TApplySchemeEvent read FOnApplyScheme write FOnApplyScheme;
  end;

var
  fcolors: Tfcolors;

implementation

{$R *.lfm}

{ Tfcolors }

procedure Tfcolors.SetScheme(AScheme: TSchemeType; const AName: string;
  AFontColor, ABkColor: TColor);
begin
  FScheme := AScheme;
  leSchemeName.Text := AName;
  cbFontColor.ButtonColor := AFontColor;
  cbBackgroundColor.ButtonColor := ABkColor;
  UpdatePreview(nil);
end;

procedure Tfcolors.UpdatePreview(Sender: TObject);
begin
  lblShowColorScheme.Font.Color := cbFontColor.ButtonColor;
  lblShowColorScheme.Color := cbBackgroundColor.ButtonColor;
end;

procedure Tfcolors.btSwapColorsClick(Sender: TObject);
var
  Temp: TColor;
begin
  Temp := cbFontColor.ButtonColor;
  cbFontColor.ButtonColor := cbBackgroundColor.ButtonColor;
  cbBackgroundColor.ButtonColor := Temp;
  UpdatePreview(nil);
end;

procedure Tfcolors.btDefaultSchemeClick(Sender: TObject);
begin
  cbFontColor.ButtonColor       := GetDefaultSchemeFontColor(FScheme);
  cbBackgroundColor.ButtonColor := GetDefaultSchemeBkColor(FScheme);
  leSchemeName.Text             := GetDefaultSchemeName(FScheme);
  UpdatePreview(nil);
end;

procedure Tfcolors.btSchemeApplyClick(Sender: TObject);
begin
  if Assigned(FOnApplyScheme) then
    FOnApplyScheme(FScheme, cbFontColor.ButtonColor,
      cbBackgroundColor.ButtonColor, leSchemeName.Text, True);
end;

procedure Tfcolors.btSchemeOKClick(Sender: TObject);
begin
  if Assigned(FOnApplyScheme) then
    FOnApplyScheme(FScheme, cbFontColor.ButtonColor,
      cbBackgroundColor.ButtonColor, leSchemeName.Text, False);
  Close;
end;

procedure Tfcolors.btSchemeCancelClick(Sender: TObject);
begin
  Close;
end;

procedure Tfcolors.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  CloseAction := caFree;
end;

end.
