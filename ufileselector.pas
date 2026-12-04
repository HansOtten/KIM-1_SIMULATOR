unit uFileSelector;

{
  Last update March 2026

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
  FileUtil, LazFileUtils, uNewDiskImage, usdcard;

type

  { TfFileSelector }

  TfFileSelector = class(TForm)
    btnNew: TButton;
    btnDelete: TButton;
    btnRename: TButton;
    cbFileFilter: TComboBox;
    lblTitle: TLabel;
    lbFiles: TListBox;
    btnOpen: TButton;
    btnCancel: TButton;
    procedure btnOpenClick(Sender: TObject);
    procedure lbFilesDblClick(Sender: TObject);
    procedure lbFilesClick(Sender: TObject);
    procedure cbFileFilterChange(Sender: TObject);
    procedure cbFileFilterSelect(Sender: TObject);
    procedure cbFileFilterDrawItem(Control: TWinControl; Index: Integer; ARect: TRect; State: TOwnerDrawState);
    procedure btnNewClick(Sender: TObject);
    procedure btnDeleteClick(Sender: TObject);
    procedure btnRenameClick(Sender: TObject);
  private
    FSelectedFile: string;
    FDirectory: string;
    FDisks: TDisks;
    function IsDiskImageFile(const FileName: string): Boolean;
    function IsFileMounted(const FileName: string): Boolean;
    procedure RefreshFileList;
  public
    function Execute(Directory: string; Disks: TDisks = nil): string;
  end;

var
  fFileSelector: TfFileSelector;

function FileSelector: TfFileSelector;

implementation

{$R *.lfm}

function FileSelector: TfFileSelector;
begin
  if fFileSelector = nil then
    fFileSelector := TfFileSelector.Create(Application);
  Result := fFileSelector;
end;

function TfFileSelector.IsDiskImageFile(const FileName: string): Boolean;
var
  Ext: string;
begin
  Ext    := LowerCase(ExtractFileExt(FileName));
  Result := (Ext = '.dsk') or (Ext = '.img') or (Ext = '.bin');
end;

function TfFileSelector.IsFileMounted(const FileName: string): Boolean;
var
  i: Integer;
begin
  Result := False;
  if FDisks = nil then
    Exit;

  for i := 0 to MAX_DISKS - 1 do
    if FDisks.isMounted(i) and SameText(FDisks.GetFilename(i), FileName) then
    begin
      Result := True;
      Exit;
    end;
end;

procedure TfFileSelector.RefreshFileList;
{ Populates lbFiles with the contents of FDirectory.
  cbFileFilter.ItemIndex = 0 → disk image extensions only (.dsk, .img, .bin)
  cbFileFilter.ItemIndex > 0 → all files (SD.cfg is always excluded) }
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
        if SameText(FileInfo.Name, 'SD.cfg') then
          Continue;
        if (cbFileFilter.ItemIndex = 0) and not IsDiskImageFile(FileInfo.Name) then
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

procedure TfFileSelector.lbFilesClick(Sender: TObject);
var
  HasSelection: Boolean;
begin
  HasSelection      := lbFiles.ItemIndex >= 0;
  btnOpen.Enabled   := HasSelection;
  btnDelete.Enabled := HasSelection;
  btnRename.Enabled := HasSelection;
end;

procedure TfFileSelector.lbFilesDblClick(Sender: TObject);
begin
  if lbFiles.ItemIndex >= 0 then
  begin
    FSelectedFile := lbFiles.Items[lbFiles.ItemIndex];
    ModalResult   := mrOk;
  end;
end;

procedure TfFileSelector.cbFileFilterChange(Sender: TObject);
begin
  RefreshFileList;
end;

procedure TfFileSelector.cbFileFilterSelect(Sender: TObject);
begin
  { Sync the edit portion of the owner-draw combobox with the selected item,
    since the draw callback handles painting but not text assignment. }
  cbFileFilter.Text := cbFileFilter.Items[cbFileFilter.ItemIndex];
end;

procedure TfFileSelector.cbFileFilterDrawItem(Control: TWinControl; Index: Integer;
                                              ARect: TRect; State: TOwnerDrawState);
begin
  cbFileFilter.Canvas.FillRect(ARect);
  cbFileFilter.Canvas.TextRect(ARect, ARect.Left + 2, ARect.Top + 2,
                                cbFileFilter.Items[Index]);
end;

procedure TfFileSelector.btnOpenClick(Sender: TObject);
begin
  { FSelectedFile is set here; ModalResult := mrOk is handled by the .lfm
    ModalResult property of btnOpen, which fires after this handler returns. }
  if lbFiles.ItemIndex >= 0 then
    FSelectedFile := lbFiles.Items[lbFiles.ItemIndex];
end;

procedure TfFileSelector.btnNewClick(Sender: TObject);
var
  NewDiskImage: TfNewDiskImage;
begin
  NewDiskImage := TfNewDiskImage.Create(Self);
  try
    if NewDiskImage.Execute(FDirectory) then
      RefreshFileList;
  finally
    NewDiskImage.Free;
  end;
end;

procedure TfFileSelector.btnDeleteClick(Sender: TObject);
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
    if DeleteFile(FDirectory + DirectorySeparator + FileName) then
      RefreshFileList
    else
      ShowMessage('Failed to delete file.');
  end;
end;

procedure TfFileSelector.btnRenameClick(Sender: TObject);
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

  if FileExists(FDirectory + DirectorySeparator + NewName) then
  begin
    ShowMessage('A file with that name already exists.');
    Exit;
  end;

  if RenameFile(FDirectory + DirectorySeparator + OldName,
                FDirectory + DirectorySeparator + NewName) then
    RefreshFileList
  else
    ShowMessage('Failed to rename file.');
end;


function TfFileSelector.Execute(Directory: string; Disks: TDisks = nil): string;
begin
  Result        := '';
  FSelectedFile := '';
  FDirectory    := Directory;
  FDisks        := Disks;

  if not DirectoryExists(Directory) then
    Exit;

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
