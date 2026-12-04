{
  MIT License

  KIM-1 Simulator Copyright (c) 2019, 2026 Hans Otten
  This file Copyright (c) 2026 Eduardo Casino

  NEC uPD765 floppy disk controller definitions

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

{$ifndef UPD765_INC}
{$define UPD765_INC}

{ uPD765 command codes }
const
  CMD_READ_TRACK      = 2;
  CMD_SPECIFY         = 3;
  CMD_SENSE_DRIVE     = 4;
  CMD_WRITE           = 5;
  CMD_READ            = 6;
  CMD_RECALIBRATE     = 7;
  CMD_SENSE_INT       = 8;
  CMD_WRITE_DEL       = 9;
  CMD_READ_ID         = 10;
  CMD_READ_DEL        = 12;
  CMD_FORMAT          = 13;
  CMD_SEEK            = 15;

{ Command / result lengths }
const
  SPECIFY_CMD_LEN      = 3;
  SPECIFY_RES_LEN      = 0;
  SENSE_DRIVE_CMD_LEN  = 2;
  SENSE_DRIVE_RES_LEN  = 1;
  SENSE_INT_CMD_LEN    = 1;
  SENSE_INT_RES_LEN    = 2;
  READ_CMD_LEN         = 9;
  READ_RES_LEN         = 7;
  READ_ID_CMD_LEN      = 2;
  READ_ID_RES_LEN      = 7;
  SEEK_CMD_LEN         = 3;
  SEEK_RES_LEN         = 0;
  RECALIBRATE_CMD_LEN  = 2;
  RECALIBRATE_RES_LEN  = 0;
  FORMAT_CMD_LEN       = 6;
  FORMAT_RES_LEN       = 7;

{ Main Status Register bits }
const
  RQM_FLAG = $80;
  DIR_FLAG = $40;
  BSY_FLAG = $10;

{ Command byte bit masks }
const
  CMD_MASK     = $1F;
  CMD_OPT_MASK = $E0;
  CMD_MT_FLAG  = $80;  { Multitrack }
  CMD_MF_FLAG  = $40;  { FM=0 / MFM=1 }
  CMD_SK_FLAG  = $20;  { Skip deleted-data address marks }

{ Drive / Head select in command byte 1 }
const
  CMD1_DRIVE_NUMBER_MASK = $03;
  CMD1_HEAD_MASK         = $04;
  CMD1_HEAD_FLAG_POS     = 2;

{ ST0 bit masks }
const
  ST0_TERMINATION_MASK  = $C0;
  ST0_SEEK_END_MASK     = $20;
  ST0_EC_MASK           = $10;
  ST0_NOT_READY_MASK    = $08;
  ST0_HEAD_MASK         = $04;
  ST0_DRIVE_NUMBER_MASK = $03;

{ ST0 result values }
const
  ST0_NORMAL_TERM   = $00;
  ST0_ABNORMAL_TERM = $40;
  ST0_INVALID_CMD   = $80;
  ST0_SEEK_END      = $20;
  ST0_EC            = $10;  { Equipment Check }
  ST0_NOT_READY     = $08;

{ ST1 bits }
const
  ST1_EN = $80;  { End of Cylinder }
  ST1_DM = $40;  { DMA error (not a real-hardware flag, used internally) }
  ST1_DE = $20;  { Data Error (CRC) }
  ST1_ND = $04;  { No Data }
  ST1_NW = $02;  { Not Writable }
  ST1_MA = $01;  { Missing Address Mark }

{ ST2 bits }
const
  ST2_CM = $40;  { Control Mark (deleted vs normal data mismatch) }
  ST2_DD = $20;  { Data field CRC error }
  ST2_WC = $10;  { Wrong Cylinder }
  ST2_MD = $01;  { Missing Address Mark in Data field }

{ ST3 bits }
const
  ST3_FT               = $80;  { Fault }
  ST3_WP               = $40;  { Write Protected }
  ST3_RY               = $20;  { Ready }
  ST3_T0               = $10;  { Track 0 }
  ST3_TS               = $08;  { Two-Sided }
  ST3_HEAD_ADDRESS_MASK = $04;
  ST3_DRIVE_NUMBER_MASK = $03;

{ Extended command set (K-1013 specific) }
const
  CMD_EXTENDED   = $1F;   { Extended command opcode }
  EXT_CMD_DIR     = $00;
  EXT_CMD_NXT     = $04;
  EXT_CMD_MNTS    = $08;
  EXT_CMD_NXT_MNT = $0C;
  EXT_CMD_NEW     = $10;
  EXT_CMD_ERA     = $14;
  EXT_CMD_CPY     = $18;
  EXT_CMD_MOV     = $1C;
  EXT_CMD_MNT     = $20;
  EXT_CMD_UMNT    = $24;
  EXT_CMD_SAV     = $28;
  EXT_CMD_MASK    = $FC;
  EXT_DRIVE_MASK  = $03;
  EXT_CMD_LEN     = 2;
  EXT_RES_LEN     = 2;

{ Extended result status byte 4 (ST4) }
const
  ST4_NORMAL_TERM  = $00;
  ST4_NO_DATA      = $01;
  ST4_NOT_OPEN     = $02;
  ST4_INVLD_DRV    = $04;
  ST4_NOT_FOUND    = $08;
  ST4_BAD_PARAM    = $10;
  ST4_INVALID_CMD  = $20;
  ST4_ABNORMAL_TERM = $40;
  ST4_UNSUPPORTED  = $80;

{ Extended result status byte 5 (ST5) }
const
  ST5_DRV_MOUNTED     = $01;
  ST5_DRV_NOT_MOUNTED = $02;
  ST5_IMG_MOUNTED     = $04;
  ST5_IMG2_MOUNTED    = $08;
  ST5_IMG_NAME        = $10;
  ST5_IMG_INVALID     = $20;
  ST5_IMG_EXISTS      = $40;
  ST5_DISK_FULL       = $80;

{ Data mode for read/write operations }
type
  TDataMode = (dmNormal, dmDeleted);

{ Per-sector format descriptor sent by the host during FORMAT TRACK }
type
  TFormatBuf = packed record
    Cylinder : Byte;
    Head     : Byte;
    Sector   : Byte;
    NBytes   : Byte;
  end;

{$endif UPD765_INC}

