unit uirqbus;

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

{ Wired-OR /IRQ line shared by any number of interrupt sources.
  A source only reaches the CPU when its line is connected. }

{$mode objfpc}{$H+}

interface

type
  TIrqBus = class
  private
    type
      TIrqLine = record
        Active: Boolean;
        Connected: Boolean;
      end;

  private
    FLines: array of TIrqLine;
    FAsserted: Boolean;

    procedure UpdateAsserted;
  public
    function AddLine: Integer;
    procedure SetLine(ALine: Integer; AActive: Boolean);
    procedure SetConnected(ALine: Integer; AConnected: Boolean);

    property Asserted: Boolean read FAsserted;
  end;

implementation

procedure TIrqBus.UpdateAsserted;
var
  i: Integer;
begin
  FAsserted := False;
  for i := 0 to High(FLines) do
    if FLines[i].Active and FLines[i].Connected then
      FAsserted := True;
end;

function TIrqBus.AddLine: Integer;
begin
  Result := Length(FLines);
  SetLength(FLines, Result + 1);
end;

procedure TIrqBus.SetLine(ALine: Integer; AActive: Boolean);
begin
  FLines[ALine].Active := AActive;
  UpdateAsserted;
end;

procedure TIrqBus.SetConnected(ALine: Integer; AConnected: Boolean);
begin
  FLines[ALine].Connected := AConnected;
  UpdateAsserted;
end;

end.
