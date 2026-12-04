unit udiskmountdialogk1013;

{
  MIT License

  KIM-1 Simulator Copyright (c) 2019, 2026 Hans Otten
  This file Copyright (c) 2026 Eduardo Casino

  Mount dialog for K-1013 (IMD images only)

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
  ExtCtrls, udiskmountdialog, ufileselectork1013;

type
  TfDiskMountDialogK1013 = class(TForm)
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
    FImdController: TObject;
  public
    function Execute(DriveName: string; CurrentFilename: string; IsMounted: Boolean;
                     IsReadOnly: Boolean; DefaultDir: string; ImdController: TObject = nil): TDiskMountDialogResult;
  end;

var
  fDiskMountDialogK1013: TfDiskMountDialogK1013;

implementation

{$R *.lfm}

procedure TfDiskMountDialogK1013.btnSelectFileClick(Sender: TObject);
var
  SelectedFile: string;
begin
  SelectedFile := FileSelectorK1013.Execute(FDefaultDir, FImdController);
  if SelectedFile <> '' then
  begin
    edtFilename.Text := SelectedFile;
    btnMount.Enabled := True;
  end;
end;

procedure TfDiskMountDialogK1013.btnMountClick(Sender: TObject);
begin
  FResult     := dmrMount;
  ModalResult := mrOk;
end;

procedure TfDiskMountDialogK1013.btnUnmountClick(Sender: TObject);
begin
  FResult     := dmrUnmount;
  ModalResult := mrOk;
end;

procedure TfDiskMountDialogK1013.btnApplyClick(Sender: TObject);
begin
  FResult     := dmrApply;
  ModalResult := mrOk;
end;

procedure TfDiskMountDialogK1013.btnCancelClick(Sender: TObject);
begin
  FResult     := dmrCancel;
  ModalResult := mrCancel;
end;

procedure TfDiskMountDialogK1013.cbReadOnlyChange(Sender: TObject);
begin
  btnApply.Enabled := cbReadOnly.Checked <> FOriginalReadOnly;
end;

function TfDiskMountDialogK1013.Execute(DriveName: string; CurrentFilename: string;
                                        IsMounted: Boolean; IsReadOnly: Boolean;
                                        DefaultDir: string; ImdController: TObject = nil): TDiskMountDialogResult;
begin
  FResult           := dmrNone;
  FOriginalReadOnly := IsReadOnly;
  FDefaultDir       := DefaultDir;
  FImdController    := ImdController;

  lblTitle.Caption := DriveName;
  cbReadOnly.Enabled := True;
  btnCancel.Visible  := True;

  if not IsMounted then
  begin
    edtFilename.Text      := '';
    edtFilename.Enabled   := True;
    btnSelectFile.Enabled := True;
    cbReadOnly.Checked    := False;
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
    btnUnmount.Visible    := True;
    btnApply.Enabled      := False;
    btnApply.Visible      := True;
  end;

  ShowModal;
  Result := FResult;
end;

end.
