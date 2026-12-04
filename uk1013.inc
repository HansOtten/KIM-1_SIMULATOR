{
  MIT License

  KIM-1 Simulator Copyright (c) 2019, 2026 Hans Otten
  This file Copyright (c) 2026 Eduardo Casino

  K-1013 FDC Controller definitions
  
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

{$ifndef KFDC1001_INC}
{$define KFDC1001_INC}

{ K-1013 FDC register offsets (relative to system block) }
const
  FDC_HSR_OFF = $1FE8; { Hardware Status Register (read/write logic handled by emulator) }
  FDC_DAR_OFF = $1FEA; { DMA Address Register (read/write) }
  FDC_DBR_OFF = $1FEC; { Debug Register (read/write) }
  FDC_MSR_OFF = $1FEE; { Main Status Register (read) }
  FDC_UDR_OFF = $1FEF; { Data Register (uPD765) (read/write) }

{ Number of registers }
const
  FDC_NUM_REGISTERS = 8;

{ HSR (Hardware Status Register) bits }
const
  FDC_IRQREQ_FLAG = $80;
  FDC_OPTSWT_FLAG = $40;

{ HCR (Hardware Control Register) bits - written to HSR }
const
  FDC_DMADIR_FLAG = $01;
  FDC_WRPROT_FLAG = $02;
  FDC_IRQENA_FLAG = $04;

{ DAR (DMA Address Register) bits }
const
  FDC_SYSTEM_FLAG = $80;
  FDC_ODD_FLAG = $40;
  FDC_ADDR_MASK = $7F;

{ Maximum command/result sizes }
const
  FDC_MAX_CMD_LEN = 9;
  FDC_MAX_RES_LEN = 7;

{ FDC state machine }
type
  TFDCState = (fdcIdle, fdcCommand, fdcStatus);

{ FDC command record }
type
  TFDCCommand = record
    Cmd: array[0..FDC_MAX_CMD_LEN-1] of Byte;
    CmdLen: Byte;
    ResLen: Byte;
    CmdPos: Byte;
    ResPos: Byte;
    FunctionCode: Byte;
  end;

{$endif KFDC1001_INC}
