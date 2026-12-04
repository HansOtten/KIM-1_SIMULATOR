{
  MIT License

  KIM-1 Simulator Copyright (c) 2019, 2026 Hans Otten
  This file Copyright (c) 2026 Eduardo Casino

  IMD disk image format definitions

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

{$ifndef IMD_INC}
{$define IMD_INC}

{ IMD file signature: 'IMD ' in little-endian }
const
  IMD_SIGNATURE = LongWord($20444D49);

{ Sector type codes in IMD format }
const
  IMD_UNAVAILABLE        = $00;
  IMD_NORMAL             = $01;
  IMD_COMPRESSED         = $02;
  IMD_NORMAL_DEL         = $03;
  IMD_COMPRESSED_DEL     = $04;
  IMD_NORMAL_ERR         = $05;
  IMD_COMPRESSED_ERR     = $06;
  IMD_NORMAL_DEL_ERR     = $07;
  IMD_COMPRESSED_DEL_ERR = $08;
  { Odd sector types are normal (non-compressed) }
  IMD_TYPE_NORMAL_MASK   = $01;

{ Disk geometry limits }
const
  MAX_HEADS             = 2;
  MAX_CYLINDERS         = 80;
  MAX_SECTORS_PER_TRACK = 32;   { covers all 5.25" and 8" formats }
  MAX_SECTOR_SIZE       = 8192;
  MAX_FILE_NAME_LEN     = 63;
  MAX_DRIVES            = 4;
  IMD_COPY_BUFFER_SIZE  = 4096; { I/O buffer for image copy }

{ Error codes for IMD operations }
const
  IMD_ERR_NONE             = 0;
  IMD_ERR_FEATURE_DISABLED = 8;
  IMD_ERR_FILE_EXISTS      = 9;
  IMD_ERR_NOT_MOUNTED      = 10;
  IMD_ERR_MOUNTED          = 11;
  IMD_ERR_FILE_NOT_FOUND   = 12;
  IMD_ERR_READ_ONLY        = 13;
  IMD_ERR_BAD_DRIVE        = 14;
  IMD_ERR_WRITE_ERROR      = 18;
  IMD_ERR_INVALID_IMAGE    = 19;

{ Sector sizes indexed by IMD size code (0..6) }
const
  SECTOR_SIZES: array[0..6] of Word = (128, 256, 512, 1024, 2048, 4096, 8192);
  NUM_SECTOR_SIZES = 7;

type
  { Sector: type byte + file offset of the type byte }
  PImdSector = ^TImdSector;
  TImdSector = record
    SType : Byte;
    Index : LongWord;  { file offset of the sector type byte }
  end;

  { On-disk track header (5 bytes, matches the IMD binary layout) }
  PImdData = ^TImdData;
  TImdData = packed record
    Mode     : Byte;
    Cylinder : Byte;
    Head     : Byte;   { high bits may carry sect_cyl_map / sect_head_map flags }
    Sectors  : Byte;
    Size     : Byte;
  end;

  { In-memory track descriptor }
  PImdTrack = ^TImdTrack;
  TImdTrack = record
    Data      : TImdData;
    SectorMap  : array[0..MAX_SECTORS_PER_TRACK - 1] of Byte;
    SectorInfo : array[0..MAX_SECTORS_PER_TRACK - 1] of TImdSector;
  end;

  { Current track loaded into RAM }
  TImdCurrentTrack = record
    Imd        : TImdTrack;
    TrackIndex : LongWord;  { file offset of the track header }
    DataIndex  : LongWord;  { file offset of the first sector type byte }
  end;

  { Per-drive state }
  PImdDisk = ^TImdDisk;
  TImdDisk = record
    FileHandle   : THandle;
    ImageName    : string;
    ReadOnly     : Boolean;
    Cylinders    : Byte;
    Heads        : Byte;
    TrackMap     : array[0..MAX_HEADS - 1, 0..MAX_CYLINDERS - 1] of LongWord;
    CurrentTrack : TImdCurrentTrack;
    Status       : Byte;
  end;

  { Directory listing iterator }
  TDirListing = record
    SearchRec : TSearchRec;
    IsActive  : Boolean;
  end;

  { Top-level controller state }
  PImdDiskInfo = ^TImdDiskInfo;
  TImdDiskInfo = record
    Disks      : array[0..MAX_DRIVES - 1] of TImdDisk;
    DirListing : TDirListing;
  end;

{$endif IMD_INC}

