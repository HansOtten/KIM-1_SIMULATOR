unit ufileselectork1013;

{
  MIT License

  KIM-1 Simulator Copyright (c) 2019, 2026 Hans Otten
  This file Copyright (c) 2026 Eduardo Casino

  File selector dialog for K-1013 (IMD images only)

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
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls;

type
  TfFileSelectorK1013 = class(TForm)
    lblTitle: TLabel;
    lbFiles: TListBox;
    btnOpen: TButton;
    btnCancel: TButton;
    cbFileFilter: TComboBox;
    btnNew: TButton;
    btnDelete: TButton;
    btnRename: TButton;
    procedure lbFilesClick(Sender: TObject);
    procedure lbFilesDblClick(Sender: TObject);
    procedure btnOpenClick(Sender: TObject);
    procedure cbFileFilterChange(Sender: TObject);
    procedure cbFileFilterDrawItem(Control: TWinControl; Index: Integer; ARect: TRect; State: TOwnerDrawState);
    procedure btnNewClick(Sender: TObject);
    procedure btnDeleteClick(Sender: TObject);
    procedure btnRenameClick(Sender: TObject);
  private
    FSelectedFile: string;
    FDirectory: string;
    FImdController: TObject;
    FCommand: array[0..1] of Byte;
    function IsImdFile(const FileName: string): Boolean;
    function IsFileMounted(const FileName: string): Boolean;
    procedure RefreshFileList;
  public
    function Execute(Directory: string; ImdController: TObject): string;
  end;

function FileSelectorK1013: TfFileSelectorK1013;

implementation

{$R *.lfm}

uses uimd, unewdiskimagek1013;

var
  fFileSelectorK1013: TfFileSelectorK1013;

function FileSelectorK1013: TfFileSelectorK1013;
begin
  if fFileSelectorK1013 = nil then
    fFileSelectorK1013 := TfFileSelectorK1013.Create(Application);
  Result := fFileSelectorK1013;
end;

function TfFileSelectorK1013.IsImdFile(const FileName: string): Boolean;
begin
  Result := LowerCase(ExtractFileExt(FileName)) = '.imd';
end;

function TfFileSelectorK1013.IsFileMounted(const FileName: string): Boolean;
var
  i: Integer;
begin
  Result := False;
  if FImdController = nil then
    Exit;

  for i := 0 to MAX_DRIVES - 1 do
    if TImdController(FImdController).IsMounted(i) and
       SameText(TImdController(FImdController).GetImageName(i), FileName) then
    begin
      Result := True;
      Exit;
    end;
end;

procedure TfFileSelectorK1013.RefreshFileList;
var
  FileInfo: TSearchRec;
  Files: TStringList;
begin
  lbFiles.Clear;
  Files := TStringList.Create;
  try
    if FindFirst(FDirectory + DirectorySeparator + '*', faAnyFile, FileInfo) = 0 then
    begin
      repeat
        if (FileInfo.Attr and faDirectory) <> 0 then
          Continue;
        if (cbFileFilter.ItemIndex = 0) and not IsImdFile(FileInfo.Name) then
          Continue;
        Files.Add(FileInfo.Name);
      until FindNext(FileInfo) <> 0;
      FindClose(FileInfo);
    end;

    Files.Sort;
    lbFiles.Items.Assign(Files);
  finally
    Files.Free;
  end;
end;

procedure TfFileSelectorK1013.lbFilesClick(Sender: TObject);
var
  HasSelection: Boolean;
begin
  HasSelection      := lbFiles.ItemIndex >= 0;
  btnOpen.Enabled   := HasSelection;
  btnDelete.Enabled := HasSelection;
  btnRename.Enabled := HasSelection;

  if HasSelection then
    FSelectedFile := lbFiles.Items[lbFiles.ItemIndex];
end;

procedure TfFileSelectorK1013.lbFilesDblClick(Sender: TObject);
begin
  if btnOpen.Enabled then
    ModalResult := mrOk;
end;

procedure TfFileSelectorK1013.btnOpenClick(Sender: TObject);
begin
  ModalResult := mrOk;
end;

procedure TfFileSelectorK1013.cbFileFilterChange(Sender: TObject);
begin
  RefreshFileList;
end;

procedure TfFileSelectorK1013.cbFileFilterDrawItem(Control: TWinControl; Index: Integer; ARect: TRect; State: TOwnerDrawState);
begin
  with Control as TComboBox do
  begin
    Canvas.FillRect(ARect);
    Canvas.TextRect(ARect, ARect.Left + 2, ARect.Top + 2, Items[Index]);
  end;
end;

procedure TfFileSelectorK1013.btnNewClick(Sender: TObject);
var
  NewImage: TfNewDiskImageK1013;
begin
  NewImage := TfNewDiskImageK1013.Create(Self);
  try
    if NewImage.Execute(FDirectory) then
      RefreshFileList;
  finally
    NewImage.Free;
  end;
end;

procedure TfFileSelectorK1013.btnDeleteClick(Sender: TObject);
var
  FileName: string;
begin
  if lbFiles.ItemIndex < 0 then
    Exit;

  FileName := lbFiles.Items[lbFiles.ItemIndex];

  if IsFileMounted(FileName) then
  begin
    ShowMessage('Cannot delete a file that is mounted on any disk. Unmount the disk first.');
    Exit;
  end;

  if MessageDlg('Delete File', 'Are you sure you want to delete "' + FileName + '"?',
                mtConfirmation, [mbYes, mbNo], 0, mbNo) = mrYes then
  begin
    if TImdController(FImdController).ImageErase(FileName, FCommand) then
      RefreshFileList
    else
      ShowMessage('Failed to delete file: ' + TImdController(FImdController).GetErrorDescription);
  end;
end;

procedure TfFileSelectorK1013.btnRenameClick(Sender: TObject);
var
  OldName, NewName: string;
begin
  if lbFiles.ItemIndex < 0 then
    Exit;

  OldName := lbFiles.Items[lbFiles.ItemIndex];

  if IsFileMounted(OldName) then
  begin
    ShowMessage('Cannot rename a file that is mounted on any disk. Unmount the disk first.');
    Exit;
  end;

  NewName := Trim(InputBox('Rename File', 'Enter new name:', OldName));

  if (NewName = '') or (NewName = OldName) then
    Exit;

  if (cbFileFilter.ItemIndex = 0) and (ExtractFileExt(NewName) = '') then
    NewName := NewName + '.imd';

  if FileExists(FDirectory + DirectorySeparator + NewName) then
  begin
    ShowMessage('A file with that name already exists.');
    Exit;
  end;

  if TImdController(FImdController).ImageRename(OldName, NewName, FCommand) then
    RefreshFileList
  else
    ShowMessage('Failed to rename file: ' + TImdController(FImdController).GetErrorDescription);
end;

function TfFileSelectorK1013.Execute(Directory: string; ImdController: TObject): string;
begin
  Result         := '';
  FSelectedFile  := '';
  FDirectory     := Directory;
  FImdController := ImdController;

  if not DirectoryExists(Directory) then
    Exit;

  if FImdController <> nil then
    TImdController(FImdController).SetDiskImagesDir(Directory);

  Caption := 'Select File - ' + Directory;
  RefreshFileList;

  btnOpen.Enabled   := False;
  btnDelete.Enabled := False;
  btnRename.Enabled := False;
  lbFiles.ItemIndex := -1;

  if ShowModal = mrOk then
    Result := FSelectedFile;
end;

end.
