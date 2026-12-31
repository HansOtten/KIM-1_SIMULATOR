unit u6530timer;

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

{ MOS 6530 RRIOT interval timer

  Registers, by the low digit of the address (A2 = 1 selects the timer):

  Write  4..7 / C..F  load counter, A1 A0 select divide by 1, 8, 64, 1024,
                      A3 = 1 enables the timer interrupt
  Read   4, 6 / C, E  read counter and clear the timeout flag,
                      A3 = 1 enables the timer interrupt
  Read   5, 7 / D, F  bit 7 = timeout flag

  After a timeout the counter keeps decrementing at the divide by 1 rate.
  Reading the counter after a timeout restores the programmed divider.
  The timer never stops: it also counts from reset, before the first write. }

{$mode objfpc}{$H+}

interface

uses
  uirqbus;

type
  T6530Timer = class
  private
    FIrqBus: TIrqBus;
    FIrqLine: Integer;
    FCounter: Byte;
    FDivider: Integer;
    FPrescaler: Integer;  { cycles since the last decrement }
    FTimedOut: Boolean;
    FIrqEnabled: Boolean;

    procedure UpdateIrq;
  public
    constructor Create(AIrqBus: TIrqBus);
    procedure Reset;
    procedure WriteRegister(AAddress: Word; AData: Byte);
    function ReadRegister(AAddress: Word): Byte;
    procedure Tick(ACycles: Integer); inline;

    property IrqLine: Integer read FIrqLine;
    property Counter: Byte read FCounter;
  end;

implementation

constructor T6530Timer.Create(AIrqBus: TIrqBus);
begin
  inherited Create;
  FIrqBus  := AIrqBus;
  FIrqLine := FIrqBus.AddLine;
  Reset;
end;

procedure T6530Timer.UpdateIrq;
begin
  FIrqBus.SetLine(FIrqLine, FTimedOut and FIrqEnabled);
end;

procedure T6530Timer.Reset;
begin
  FCounter    := 0;
  FDivider    := 1;
  FPrescaler  := 0;
  FTimedOut   := False;
  FIrqEnabled := False;
  UpdateIrq;
end;

procedure T6530Timer.WriteRegister(AAddress: Word; AData: Byte);
const
  Dividers: array[0..3] of Integer = (1, 8, 64, 1024);
begin
  FDivider    := Dividers[AAddress and $03];
  FIrqEnabled := (AAddress and $08) <> 0;
  FCounter    := AData;
  FPrescaler  := FDivider - 1;  { the first decrement comes one cycle after the write }
  FTimedOut   := False;
  UpdateIrq;
end;

function T6530Timer.ReadRegister(AAddress: Word): Byte;
begin
  if (AAddress and $01) = 0 then
  begin
    FTimedOut   := False;
    FIrqEnabled := (AAddress and $08) <> 0;
    UpdateIrq;
    Result := FCounter;
  end
  else if FTimedOut then
    Result := $80
  else
    Result := $00;
end;

procedure T6530Timer.Tick(ACycles: Integer);
begin
  Inc(FPrescaler, ACycles);
  while (FPrescaler >= FDivider) and not FTimedOut do
  begin
    Dec(FPrescaler, FDivider);
    FTimedOut := FCounter = 0;
    FCounter  := (FCounter - 1) and $FF;
    UpdateIrq;
  end;
  if FTimedOut then
  begin
    { After a timeout the counter runs at the divide by 1 rate }
    FCounter   := (FCounter - FPrescaler) and $FF;
    FPrescaler := 0;
  end;
end;

end.
