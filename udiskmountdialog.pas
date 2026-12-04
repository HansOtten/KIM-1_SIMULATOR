unit udiskmountdialog;

{
  MIT License

  KIM-1 Simulator Copyright (c) 2019, 2026 Hans Otten
  This file Copyright (c) 2026 Eduardo Casino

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
  ExtCtrls, usdcard;

type
  TDiskMountDialogResult = (dmrNone, dmrMount, dmrUnmount, dmrApply, dmrCancel);

  TfDiskMountDialog = class(TForm)
    lblTitle: TLabel;
    lblFilename: TLabel;
    edtFilename: TEdit;
    btnSelectFile: TButton;
    cbReadOnly: TCheckBox;
    btnMount: TButton;
    btnUnmount: TButton;
    btnApply: TButton;
    btnCancel: TButton;
    procedure btnSelectFileClick(Sender: TObject);
    procedure btnMountClick(Sender: TObject);
    procedure btnUnmountClick(Sender: TObject);
    procedure btnApplyClick(Sender: TObject);
    procedure btnCancelClick(Sender: TObject);
    procedure cbReadOnlyChange(Sender: TObject);
  private
    FResult: TDiskMountDialogResult;
    FOriginalReadOnly: Boolean;
    FDefaultDir: string;
    FDisks: TDisks;
  public
    function Execute(DriveName: string; CurrentFilename: string; IsMounted: Boolean;
                     IsReadOnly: Boolean; DefaultDir: string; Disks: TDisks = nil): TDiskMountDialogResult;
  end;

var
  fDiskMountDialog: TfDiskMountDialog;

implementation

{$R *.lfm}

uses uFileSelector;


procedure TfDiskMountDialog.btnSelectFileClick(Sender: TObject);
var
  SelectedFile: string;
begin
  SelectedFile := FileSelector.Execute(FDefaultDir, FDisks);
  if SelectedFile <> '' then
  begin
    edtFilename.Text  := SelectedFile;
    btnMount.Enabled  := True;
  end;
end;

procedure TfDiskMountDialog.btnMountClick(Sender: TObject);
begin
  FResult     := dmrMount;
  ModalResult := mrOk;
end;

procedure TfDiskMountDialog.btnUnmountClick(Sender: TObject);
begin
  FResult     := dmrUnmount;
  ModalResult := mrOk;
end;

procedure TfDiskMountDialog.btnApplyClick(Sender: TObject);
begin
  FResult     := dmrApply;
  ModalResult := mrOk;
end;

procedure TfDiskMountDialog.btnCancelClick(Sender: TObject);
begin
  FResult     := dmrCancel;
  ModalResult := mrCancel;
end;

procedure TfDiskMountDialog.cbReadOnlyChange(Sender: TObject);
begin
  btnApply.Enabled := cbReadOnly.Checked <> FOriginalReadOnly;
end;

function TfDiskMountDialog.Execute(DriveName: string; CurrentFilename: string;
                                   IsMounted: Boolean; IsReadOnly: Boolean;
                                   DefaultDir: string; Disks: TDisks = nil): TDiskMountDialogResult;
begin
  FResult           := dmrNone;
  FOriginalReadOnly := IsReadOnly;
  FDefaultDir       := DefaultDir;
  FDisks            := Disks;

  lblTitle.Caption  := DriveName;

  { Controls common to both states }
  cbReadOnly.Enabled  := True;
  btnCancel.Visible   := True;

  if not IsMounted then
  begin
    edtFilename.Text      := '';
    edtFilename.Enabled   := True;
    btnSelectFile.Enabled := True;
    cbReadOnly.Checked    := False;
    btnMount.Caption      := 'Mount';
    btnMount.Enabled      := False;
    btnMount.Visible      := True;
    btnUnmount.Visible    := False;
    btnApply.Visible      := False;
  end
  else
  begin
    edtFilename.Text      := CurrentFilename;
    edtFilename.Enabled   := False;
    btnSelectFile.Enabled := False;
    cbReadOnly.Checked    := IsReadOnly;
    btnMount.Visible      := False;
    btnUnmount.Caption    := 'Unmount';
    btnUnmount.Visible    := True;
    btnApply.Enabled      := False;
    btnApply.Visible      := True;
  end;

  ShowModal;
  Result := FResult;
end;

end.
