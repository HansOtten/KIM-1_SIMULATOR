unit ukim1;

{
  Last update Eduardo Casino, March 2026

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

{ break and watch added }


{$DEFINE KIM1}
{ not DEFINE KIM1 replaces ReadMem and WriteMem with no KIM-1 register version
  for testing with 6502 tests }

{$mode objfpc}{$H+}

interface

uses

  Classes, SysUtils, uSDShield, uk1013, ukim1imd, uirqbus, u6530timer;

const

{ first 6530 RRIOT 6530-002 used in KIM hardware}
aSAD       = $1740 ;
aPADD      = $1741 ;
aSBD       = $1742 ;
aPBDD      = $1743 ;
aCLK1T1    = $1744 ; { DIV BY 1 TIME }
aCLK8T1    = $1745 ; { DIV BY 8 TIME }
aCLK64T1   = $1746 ; { DIV BY 64 TIME }
aCLK1024T1 = $1747 ; { DIV BY 1024 TIME }
aCLKRDI1   = $1747 ; { READ TIME OUT BIT }
aCLKRDT1   = $1746 ; { Read time }
{ second 6530 RRIOT 6530-003 }
aSAD2      = $1700 ;
aPADD2     = $1701 ;
aSBD2      = $1702 ;
aPBDD2     = $1703 ;
aCLK1T2    = $1704 ; { DIV BY 1 TIME }
aCLK8T2    = $1705 ; { DIV BY 8 TIME }
aCLK64T2   = $1706 ; { DIV BY 64 TIME }
aCLK1024T2 = $1707 ; { DIV BY 1024 TIME }
aCLKRDI2   = $1707 ; { READ TIME OUT BIT }
aCLKRDT2   = $1706 ; { Read time }

ACIAbaseAddress = $1620 ; { 6850, equal to Corsham KIM Clone }

var
  memory : array[0.. $FFFF] of byte ;
  K1013FDC: TK1013FDC;
  IrqBus: TIrqBus;
  Timer002: T6530Timer;
  Timer003: T6530Timer;

  { second 6530 registers A, B Data direction, Data}

  SAD, PADD,
  SBD, PBDD,
  SAD2, PADD2,
  SBD2, PBDD2  : integer ;

  CLK1T1,
  CLK8T1,
  CLK64T1,
  CLK1024T1,
  CLKRDI1,
  CLKRDT1      : integer ;

  CLK1T2,
  CLK8T2,
  CLK64T2,
  CLK1024T2,
  CLKRDI2,
  CLKRDT2      : integer ;

{
Control of TTY

PB0 TTY out
PA7 TTY in

PB5 control  (used to suppress TTY/audio in)
(there is no PB6)
PB7   audio in/out

Display/keypad

PA0-PA6 output to keyboard/led segments a-g  PA0 = a .. PA6 = g
        (21 19 Y 22 20 18 W)
PA0-PA6 input key scanning
PA0 input TTY/Keypad switch, TTY = 0


PB1-4    to 74145 decoder ->

74145

O0 - 03 Keyboard KB Row 0-3, application connector 17 X X V
04 - O9 LED display 1 -6 on/off

Application connector 21-V = PA0 - O3 KB Row 3 connected via switch/jumper
}


  { special RRIOT variables }

  PA0TTYorKeypad  : integer ; {PA0 input TTY/Keypad flag, 0 means TTY 21-V }

  PA7TTYin        : integer ; { default high for no input }

  PB0TTYout       : integer ;

  PB5control      : integer ; { used to quiet TTY echo and audio input }
  PB7audio        : integer ; { audio  in/out }

  { PB1-PB4 input to 3 to 10 74145 decoder }

  { O4 - O9 LED display number 1-6 }
  LEDdisplayNumber      : integer ;

  { O0-O3 key scanning }
  Keyscans        : integer ;

  { tape handling }
  tapeOK : boolean ;

{ for CPU emulation }
function ReadMem(address : word) : byte ;
procedure writeMem(address : word ; data: byte) ;
procedure ResetKIM1 ;
procedure ResetKeyKIM1 ;
procedure Onestep ;
procedure OutChar(kar : char) ;

implementation

uses
  u6502cpu, uconsole, umainkim1sim, udebugwindow,
  utapeload, utapesave, uprofiler, uk1008, uttyrx  ;

const
  aCNTL30 = $17F2 ; { monitor TTY bit time count, low byte }
  aCNTH30 = $17F3 ; { monitor TTY bit time count, high byte }

  {$I 6530-002.inc }
  {$I 6530-003.inc }
  {$I kimsimrom.inc }

var
  TtyRx : TTtyRxLine ;

 { RAM ROM I/O

 OVERVIEW OF KIM-1 MEMORY MAP fully extended (A-K connected!)

 0000-1400 RAM
 1500 ACIA ROM routines
 1600-1700 free, used in simulator for ACIA I/O at $1620
 1700-173F I/O and timer of 6530-003
   1700 Port A,       used by SD-Shield
   1701 DDR Port A
   1702 Port B,
   1703 DDR Port B
   1704- timer
 1740-177F I/O and timer of 6530-002, used by  LED/Keyboard/tape
   1740 Port A,
   1741 DDR Port A
   1742 Port B,
   1743 DDR Port B
   1744- timer
 1780-17BF RAM from 6530-003  , free for user applications
 17C0-17FF RAM from 6530-002  , free for user except 0x17E7-0x17FF
 1800-1BFF ROM003
 1C00-1FFF ROM002
    emulator  mirrors last 6 bytes of ROM 002 to FFFB-FFFF:
 2000 - DFFF RAM in simulator

 F000-
 FFFA, FFFB - NMI Vector  copy of KIM-1 ROM ROM002
 FFFC, FFFD - RST Vector  copy of KIM-1 ROM ROM002
 FFFE, FFFF - IRQ Vector  copy of KIM-1 ROM ROM002


| ADDRESS |      AREA      | LABEL |              FUNCTION               |
|         |                |       |                                     |
|  00EF   |                | PCL   | Program Counter - Low Order Byte    |
|  00F0   |                | PGH   | Program Counter - High Order Byte   |
|  00F1   |     Machine    | P     | Status Register                     |
|  00F2   |     Register   | SF    | Stack Pointer                       |
|         |     Storage    |       |                                     |
|  00F3   |     Buffer     | A     | Accumulator                         |
|  00F4   |                | Y     | Y-Index Register                    |
|  00F5   |                | X     | X-Index Register                    |
|  1700   |                | PAD   | 6530-003 A Data Register            |
|  1701   |   Application  | PADD  | 6530-003 A Data Direction Register  |
|  1702   |        I/O     | PBD   | 6530-003 B Data Register            |
|  1703   |                | PBDD  | 6530-003 B Data Direction Register  |
|  1704   |                |       | 6530-003 Interval Timer             |
|         | Interval Timer |       |   (procedure OutChar(kar : char) ;  See Section 1.6 of               |
|         |                |       |    Hardware Manual)                 |
|  170F   |                |       |                                     |
|  17F5   |                | SAL   | Starting Address - Low Order Byte   |
|  17F6   |   Audio Tape   | SAH   | Starting Address - High Order Byte  |
|  17F7   |   Load & Dump  | EAL   | Ending Address - Low Order Byte     |
|  17F8   |                | EAH   | Ending Address - High Order Byte    |
|  17F9   |                | ID    | File Identification Number          |
|  l7FA   |                | NMIL  | NMI Vector - Low Order Byte         |
|  l7FB   |                | NMIH  | NMI Vector - High Order Byte        |
|  l7FC   |   Interrupt    | RSTL  | RST Vector - Low Order Byte         |
|         |    Vectors     |       |                                     |
|  17FD   |                | RSTH  | RST Vector - High Order Byte        |
|  l7FE   |                | IRQL  | IRQ Vector - Low Order Byte         |
|  17FF   |                | IRQH  | IRQ Vector - High Order Byte        |
|  1800   |                | DUMPT | Start Address - Audio Tape Dump     |
|         |  Audio Tape    |       |                                     |
|  1873   |                | LOADT | Start Address - Audio Tape Load     |
|  1C00   | STOP Key + SST |       | Start Address for NMI using KIM     |
|         |                |       | "Save Nachine" Routine (Load in     |
|         |                |       PB5control| 17FA & 17FB)                        |
|  17F7   |   Paper Tape   | EAL   | Ending Address - Low Order Byte     |
|  17F8   |    Dump (Q)    | EAH   | Ending Address - High Order Byte    |

 }

procedure OutChar(kar : char) ;

begin
  if SerialOut
    then
      begin
        fKIM1SIM.SerialPort.WriteData(kar) ;
      end
  else
    VT_ShowChar(kar) ;
end;

procedure AfterStep ;

begin
  TotalCycles := TotalCycles + cycles ;
  Timer002.Tick(cycles) ;
  Timer003.Tick(cycles) ;
  if TtyRx.Tick(cycles)
    then
      { the TTY interface echoes what it receives while PB0 is high }
      if (SBD and PBDD and $01) <> 0
        then
          OutChar(TtyRx.LastChar) ;
end;

procedure Onestep ;

var
  IrqMasked : boolean ;

begin
  IrqMasked := IsInterruptSet ;
  if WaitingForInterrupt
    then
      cycles := 3
    else
      begin
        Onestep65 ;
        { PLP, CLI and SEI change the I flag after the interrupt is sampled }
        if not (opcode in [$28, $58, $78])
          then
            IrqMasked := IsInterruptSet ;
        DoCheckProfiler(opcode) ;
      end ;
  AfterStep ;
  if IrqBus.Asserted
    then
      if IrqMasked
        then
          { a masked interrupt only ends WAI }
          WaitingForInterrupt := False
        else
          begin
            cycles := 0 ;
            IRQ ;
            AfterStep ;
          end ;
end ;

{$IFDEF KIM1}

{ Cycles of one bit in the monitor GETCH loop, which waits with DELAY }
function TtyBitTime : integer ;
const
  GetchCycles = 22 ;  { GETCH loop without DELAY }
  DelayCycles = 23 ;  { DELAY without its loop, JSR and RTS included }
  LoopCycles  = 14 ;  { one pass of the DELAY loop }
  HighCycles  =  5 ;  { extra for each decrement of the high byte }
var
  CountL, CountH : integer ;
begin
  CountL := memory[aCNTL30] ;
  CountH := memory[aCNTH30] ;
  TtyBitTime := GetchCycles + DelayCycles
                + LoopCycles * (256 * CountH + CountL + 1)
                + HighCycles * (CountH + 1) ;
end ;

{ PA7 in bit 7, when a program reads the port }
function ReadTtyLine : byte ;
begin
  if TTY_on
    then
      begin
        TtyRx.NoteRead ;
        if TtyRx.Listening and KeyAvailable and (not TtyRx.Active)
          then
            begin
              TtyRx.Start(VT_Readkey, TtyBitTime) ;
              { Ctrl-C is sent like any other key }
              VT_Break := false ;
            end ;
      end ;
  ReadTtyLine := TtyRx.Level ;
end ;

{ The ACIA gets the key that is being sent on the line, or else the next one }
function ReadAciaData : byte ;
begin
  if TtyRx.Active
    then
      ReadAciaData := ord(TtyRx.LastChar)
    else
      ReadAciaData := ord(VT_Readkey) ;
  { this program does not get its keys from the line }
  TtyRx.Reset ;
end ;

{ A2 selects the timer, which decodes A0, A1 and A3 itself }
function IsTimerRegister(address, base : word) : boolean ;
begin
  IsTimerRegister := (address and $FFF4) = base ;
end ;

function ReadMem(address : word) : byte ;
var
  tmp  : byte ;
  wcnt : integer ;
begin
  { map high 8K to lower 8K due to address mapping
  if address >= $E000
    then
      address := address and $7FFF ;
  }
  { RAM or ROM read }
     { add address to watches list }
  if watches_enabled
    then
      begin
        watch_accessed := false ;
        { look up in watch_list }
        wcnt := 1 ;
        while (wcnt < max_watch) and (not watch_accessed) do
          begin
            if (address = watches_list[wcnt])
               then
                 begin
                   watch_accessed := true ;
                   watch_address := address ;
                 end ;
            wcnt := wcnt + 1 ;
          end;
      end ;
  if (address < $1600) then
    begin
      ReadMem := memory[address] ;
      exit ;
    end ;
  if address < $1700 then
    begin
      { ACIA  Read
        ACIAbaseAddress        bit 0 : char received, bit 1 : ready for transmit
        ACIAbaseAddress + 1    received char }
      if address = ACIAbaseAddress
        then
          begin
            if KeyAvailable or TtyRx.Active
              then
               { Receiver Data Register Full and Transmit Data Register Empty }
                Readmem := 3
              else
                { Transmit Data Register Empty, always }
                Readmem := 2 ;
          end
      else if address = (ACIAbaseAddress + 1)
        then
          Readmem := ReadAciaData
      else
         ReadMem := memory[address] ;
      exit
    end ;

  { second 6530, application free, shown on simulator as
     single LEDs and switches display }
  if address < $1740 then
    begin
      if address = aSAD2
        then
          { return SAD2 and input pins according PADD2 }
          if SDShield.IsEnabled then
            Readmem := SDShield.SendData
          else
            Readmem := (GetPAswitches and (PADD2 XOR $FF)) OR (SAD2 and PADD2)
      else if address = aSBD2
        then
          { return input pins and SBD2 according PBDD2 }
          if SDShield.IsEnabled then
            Readmem := (SDShield.SendControl and $07)
          else
            Readmem := (GetPBswitches and (PBDD2 XOR $FF)) OR (SBD2 and PBDD2)
      else if address = aPADD2
        then
          Readmem := PADD2
      else if address = aPBDD2
         then
           Readmem := PBDD2
      else if IsTimerRegister(address, aCLK1T2)
        then
          Readmem := Timer003.ReadRegister(address)
       else
         ReadMem := memory[address] ;
       exit
     end ;

   if address < $1780 then
    begin
      { first 6530, in use as KIM-1 I/O }
      if address = aSAD
        then
          begin
            if breaksetting = normal
            then
              begin
                { return SAD and input pins according PADD }
                tmp := SAD and PADD ;
                {  PA0 made zero to indicate TTY key closed }
                if TTY_on
                  then
                    tmp := tmp and $FE
                  else
                    tmp := tmp or $01 ;
                { PA7 is the TTY receive line, low during a break }
                if VT_Break and (not TtyRx.Listening)
                  then
                    begin
                     Readmem := tmp and $7F ;
                     VT_break := false ;
                    end
               else
                 Readmem := (tmp and $7F) or ReadTtyLine ;
             end
          else if breaksetting = focal
            then
              begin
                { return SAD and input pins according PADD }
                tmp := SAD and PADD ;
                {  PA0 made zero to indicate TTY key closed }
                if TTY_on
                  then
                    tmp := tmp and $FE
                  else
                    tmp := tmp or $01 ;
                { PA0 made high if character available }
                 if KeyAvailable
                   then
                     begin
                       tmp := tmp or $80 ;
                       VT_break := false ;
                     end
                   else
                     tmp := tmp and $EF ;
                 Readmem := tmp ;
              end
         end
      else if address = aPADD
        then
          Readmem := PADD
      else if address = aSBD
        then
        { return input pins and SBD according PBDD}
        Readmem := SBD and PBDD
      else if address = aPBDD
        then
          Readmem := PBDD
      else if IsTimerRegister(address, aCLK1T1)
        then
          Readmem := Timer002.ReadRegister(address)
      else
        ReadMem := memory[address] ;
      exit
    end ;

  if address < $1800
    then
      begin
        { RRIOT RAM }
        ReadMem := memory[address] ;
        exit
      end ;

  if address < $2000 then
    { KIM ROMs, intercept routines }
    begin
      { scands }
      if address = $1F1F
        then
          begin
            { get six digits from $f9 to $FB and put them on leds }
            ShowHEXonLED((memory[$FB] shr 4)  ,1) ;
            ShowHEXonLED((memory[$FB] and $0F),2) ;
            ShowHEXonLED((memory[$FA] shr 4)  ,3) ;
            ShowHEXonLED((memory[$FA] and $0F),4) ;
            ShowHEXonLED((memory[$F9] shr 4)  ,5) ;
            ShowHEXonLED((memory[$F9] and $0F) ,6) ;
            Readmem := $EA { NOP} ;
            PC := $1F44 ;
          end
      else if address = $1EFE
        { intercept AK check for key pressed }
        then
          begin
             DoMessages ;
             if KIMkeypressed
              then
                A := $FF
              else
                A := 0 ;
            SetZero(A = 0) ;
            SetNegative((A and $80) <> 0);
            { return A = $FF if key pressed }
            Readmem := $EA { NOP} ;
            PC := $1F17 ;
          end
      else if address = $1F6A
        then
          begin
            DoMessages ;
            { return key pressed }
            if KIMkeypressed
              then
                A := KIMkeynumber
              else
                A := $15 ;
            SetZero(A = 0) ;
            SetNegative((A and $80) <> 0);
            Readmem := $EA { NOP} ;
            PC := $1F8F ;
            KIMkeypressed := false ;
          end
      else if (address = $1875) and TapeHookEnabled  { user starts load at 1873, follow it }
        then
          begin
            tapeOK := false  ;
            FTapeLoad.visible := true ;
            FTapeLoad.SetFocus ;
            { let 6502 loop via patch until tape processing finished }
            ReadMem := memory[address] ;
          end
      else if (address = $1802) and TapeHookEnabled   { user starts save at 1800, follow it }
        then
          begin
            tapeOK := false ;
            FTapeSave.visible := true ;
            FTapeSave.SetFocus  ;
            { let 6502 loop via patch until tape processing finished }
            ReadMem := memory[address] ;
          end
      else
        ReadMem := memory[address] ;
      exit
    end ;
  if K1013FDC.IsEnabled
    then
      begin
        if (address >= K1013FDC.GetSystemBlock + $1FE8) and
           (address <= K1013FDC.GetSystemBlock + $1FEF)
          then
            begin
              ReadMem := K1013FDC.ReadRegister(address);
              Exit;
            end;
      end;
   { other locations }
   ReadMem := memory[address] ;
end ;
{$ELSE}
{ for testing with large binary! }

function ReadMem(address : word) : byte ;

begin
  ReadMem := memory[address] ;
end ;

{$ENDIF }

{$IFDEF KIM1}

 procedure writeMem(address : word ; data: byte) ;
 { RAM ROM I/O }

 {
 var
   PB : integer ; used for writing led segemnets direct, nout used now
 }
 var
   wcnt : integer ;
 begin
   (*
   { KIM-1 RAM areas }
   if address <= upper0RAM then
      memory[address] := data
   { RAM 6530's }      SAD
   else if (address >= lower30RAM) and (address <= upper30RAM) then
     memory[address] := data
   { above $2000 to I/O area }
   else if (address >= lower2000RAM) and (address <= upper2000RAM) then
     memory[address] := data
   if in K-1008 range
     then
       writetoK1008 video form

   { I/O address ACIA }
   *)

   { 6530 data Peripheral Registers

     A 1 written to Data Direction register : correspending pin is output
       0 inhibits Output Data register to write to output pin
     Data written to Output Data register: only pins as output changed

     Reading data register:
     bits defined as output return Output Data register bits
     bits defined as input return input on pin
     So reading is combined Output Data register and input!
}
   if watches_enabled
     then
       begin
         watch_accessed := false ;
         { look up in watch_list }
         wcnt := 1 ;
         while (wcnt < max_watch) and (not watch_accessed) do
           begin
             if (address = watches_list[wcnt])
                then
                  begin
                    watch_accessed := true ;
                    watch_address := address ;
                  end ;
             wcnt := wcnt + 1 ;
           end;
       end ;
   if address < $1600
     then
       begin
         memory[address] := data ;
         exit ;
       end ;
   if address = ACIAbaseAddress then
     begin
       if data = $03
         then
           SwitchTTYon
     end
   else if address = ACIAbaseAddress + 1 then
     begin
        if data <> 0
          then
            { write to console text file if open }
            if SaveTextOpen
              then
                begin
                  {
                  if data > 31
                    then
                      write(SaveTextFile, chr(data))
                  else if data = $0D
                    then
                      writeln(SaveTextFile)
                  }
                   write(SaveTextFile, data)
                end;
            OutChar(chr(data)) ;
      end

   { first 6530-002 KIM-1 I/O }
   else if address = aPADD
     then
       PADD := data
   else if address = aPBDD
     then
       PBDD := data
   else if address = aSAD
     then
       begin
          SAD := data ;
         { do KIM-1 I/O
         ShowLED(LEDDisplayNumber, SAD) ;
         }
       end
   else if address = aSBD
     then
       begin
         SBD := data ;
         { do KIM-1 I/O
           PB1 to PB4 is LED address
          PB := (SBD shr 1) and $0F ;
          if (PB > 3) and (PB < 10)
            then
              PB := PB -3
            else
              PB := 0 ;
         LEDDisplayNumber := PB ;
         ShowLED(LEDDisplayNumber, SAD) ;
          PB0 bit determines echo }
       end
   else if IsTimerRegister(address, aCLK1T1)
     then
       begin
         Timer002.WriteRegister(address, data) ;
         { A3 only enables the interrupt }
         case address and $FFF7 of
           aCLK1T1    : CLK1T1    := data ;
           aCLK8T1    : CLK8T1    := data ;
           aCLK64T1   : CLK64T1   := data ;
           aCLK1024T1 : CLK1024T1 := data ;
         end ;
       end
   { second 6530-003 }
   else if address = aPADD2
     then
       PADD2 := data
   else if address = aPBDD2
     then
       PBDD2 := data
   else if address = aSAD2
     then
       begin
         SAD2 := data ;
         if SDShield.IsEnabled
           then
             SDShield.ReceiveData(data)
           else
             ShowPAleds(SAD2 AND PADD2)
       end
   else if address = aSBD2
     then
       begin
         SBD2 := data ;
         if SDShield.IsEnabled then
           SDShield.ReadControl(data)
         else
           ShowPBleds(SBD2 AND PBDD2 )
       end
   else if IsTimerRegister(address, aCLK1T2)
     then
       begin
         Timer003.WriteRegister(address, data) ;
         { A3 only enables the interrupt }
         case address and $FFF7 of
           aCLK1T2    : CLK1T2    := data ;
           aCLK8T2    : CLK8T2    := data ;
           aCLK64T2   : CLK64T2   := data ;
           aCLK1024T2 : CLK1024T2 := data ;
         end ;
       end

    else if K1013FDC.IsEnabled and
            (address >= K1013FDC.GetSystemBlock + $1FE8) and
            (address <= K1013FDC.GetSystemBlock + $1FEF)
      then
        K1013FDC.WriteRegister(address, data)

    else if address < $FF00
     then
       memory[address] := data ;

   if k1008enabled
     then
       { from base address 0 to $1B3F }
       if (address >= K1008BaseAddress) and
         (address < (K1008BaseAddress + maxK1008address ))
         then
           drawpixelbyte(address, data) ;
  end;

 {$ELSE}

 { for testing with large binary! }

  procedure writeMem(address : word ; data: byte) ;

    begin
         memory[address] := data ;
    end ;
 {$ENDIF}

 procedure ResetRRIOTs ;

 begin
 { default to inputs }
   SAD := 0 ;
   SBD := $01 ;            { default TTY PA0 high }
   PADD := 0 ;
   PBDD := $3F ;
   PA0TTYorKeypad := $01 ; { no activity at TTY in }
   PA7TTYin       := $EF ; { switch TTY or keypad, default to TTY }
   PB5Control     :=   0 ; { allow echo of TTY and audio in }
   { default to inputs }
   SAD2 := 0 ;
   SBD2 := 0 ;
   PADD2 := 0 ;
   PBDD2 := 0 ;
   ShowPAleds(0) ;
   ShowPBleds(0) ;
   CLK1T1  := 0 ;
   CLK8T1  := 0 ;
   CLK64T1 := 0 ;
   CLK1024T1  := 0 ;
   CLKRDI1 := 0 ;
   CLKRDT1 := 0 ;
   CLK1T2  := 0 ;
   CLK8T2  := 0 ;
   CLK64T2 := 0 ;
   CLK1024T2  := 0 ;
   CLKRDI2 := 0 ;
   CLKRDT2 := 0 ;
   Timer002.Reset ;
   Timer003.Reset ;
   TtyRx.Reset ;
 end;

 procedure PATCHKIMROM ;
{
  patch KIM I/O routines to ACIA
}
begin
  { DET1 baud rate generator patch }
  memory[$1C2F] := $4C ;
  memory[$1C30] := $4F ;
  memory[$1C31] := $1C ;
  { GETCH patch to serial ACIA }
  memory[$1E5A] := $4C ;
  memory[$1E5B] := $0C ;
  memory[$1E5C] := $15 ;
  { OUTCH to serial }
  memory[$1EA0] := $4C ;
  memory[$1EA1] := $09 ;
  memory[$1EA2] := $15 ;
  { DET1 is bypassed: preset the bit time it measures at about 9600 baud }
  memory[aCNTL30] := $03 ;
  memory[aCNTH30] := $00 ;
  { the reset routine leaves CNTH30 at $FF for DET1, store $00 instead }
  memory[$1C2B] := $00 ;
  { patch RUBOUT to DEL }
  memory[$1DE0] := $07 ;
  { patch tape routines }
  {0001   1805             .org $1805
   1805 A9 00       start   lda #$00        ; wait forever until
   1807 8D F4 17            sta $17f4
   180A AD F4 17    loop    lda $17F4       ; wait for tape save/load to tell to resume
   180D F0 FB               beq loop
   180F 4C 4F 1C            jmp $1C4F       ; back to monitor
   1812
   1878             .org $1878
   1878 4C 05 18            jmp start
   187B
   187B               .endtasm: Number of errors = 0 }

 { Save patch }
  memory[$1805] := $A9  ;
  memory[$1806] := $00  ;
  memory[$1807] := $8D  ;
  memory[$1808] := $F4  ;
  memory[$1809] := $17  ;
  memory[$180A] := $AD  ;
  memory[$180B] := $F4  ;
  memory[$180C] := $17  ;
  memory[$180D] := $F0  ;
  memory[$180E] := $FB  ;
  memory[$180F] := $4C  ;
  memory[$1810] := $4F  ;
  memory[$1811] := $1C  ;

  { load patch }
  memory[$1878] := $4C  ;
  memory[$1879] := $05  ;
  memory[$187A] := $18  ;

end ;

 procedure ResetKIM1 ;
 var
   cnt : word ;
 begin
  { clear RAM memory areas }
   for cnt := 0 to $FFFF do
      memory[cnt] := 0 ;
   { clear Processor state to known values }
   A := 0 ;
   X := 0 ;
   Y := 0 ;
   PC := $2000 ;
   SP := $FF ;
   Processor_Status := $00 ;
   Cycles := 0 ;
   { load KIM ROMs }
   for cnt := 0 to kimrom002size -1  do
     begin
       memory[kimrom002load + cnt] := kimrom002[cnt] ;
     end ;
   for cnt := 0 to kimrom003size -1  do
     begin
       memory[kimrom003load + cnt] := kimrom003[cnt] ;
     end ;
   { load ACIA ROM }
   for cnt := 0 to kimsimromsize - 1 do
     begin
       memory[kimsimromload + cnt] := kimsimrom[cnt] ;
     end ;
   { load KIM-1 vectors from KIM-1 ROMs }
   for cnt := 0 to 5 do
     memory[$FFFF - 5 + cnt] := memory[$1FFF - 5 + cnt] ;
   ResetRRIOTs ;
   PatchKIMROM ;
   StopRunkey := true ;
   stoprun := true ;
   breaksetting := normal ;
   Reset6502 ;
 end;

 procedure ResetKeyKIM1 ;
 begin
   ResetRRIOTs ;
   Reset6502 ;
 end;

  procedure ResetCPU ;
 begin
      ResetKIM1 ;
      Reset6502 ;
   end;

initialization
  IrqBus := TIrqBus.Create;
  Timer002 := T6530Timer.Create(IrqBus);
  Timer003 := T6530Timer.Create(IrqBus);
  TtyRx := TTtyRxLine.Create;
  SDShield := TSDShield.Create;
  K1013FDC := TK1013FDC.Create;
  K1013FDC.SetImdController(ImdController);
  K1013FDC.SetMemoryPointer(@memory[0]);
  K1013FDC.SetEnabled(False);

finalization
  SDShield.Free;
  K1013FDC.Free;
  TtyRx.Free;
  Timer003.Free;
  Timer002.Free;
  IrqBus.Free;

end.

