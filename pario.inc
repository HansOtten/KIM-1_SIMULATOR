{
  Last update Eduardo Casino March 2026

  MIT License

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
  }    {
  Parallel port protocol

  This is the header file for making applications
  compliant with The Remote Disk Protocol Guide which
  was on the Corsham Technologies web page somewhere,
  now at Hans Otten's site: retro.hansotten.nl

}

{ System constraints }
MAX_DISKS         = 4;

SECTOR_SIZE       = 256;

{ Commands }
CMD_GET_VERSION   = $01;
CMD_PING          = $05;
CMD_GET_CLOCK     = $07;
CMD_SET_CLOCK     = $08;
CMD_GET_DIR       = $10;
CMD_GET_MOUNTED   = $11;
CMD_MOUNT         = $12;
CMD_UNMOUNT       = $13;
CMD_GET_STATUS    = $14;
CMD_DONE          = $15;
CMD_READ_FILE     = $16;
CMD_READ_BYTES    = $17;
CMD_READ_SECTOR   = $18;
CMD_WRITE_SECTOR  = $19;
CMD_GET_MAX       = $1a;
CMD_WRITE_FILE    = $1b;
CMD_WRITE_BYTES   = $1c;
CMD_SAVE_CONFIG   = $1D;
CMD_FORMAT        = $21;
CMD_ERASE         = $22;
CMD_RENAME        = $23;
CMD_COPY          = $24;
CMD_PROTO_VERSION = $81;

{ Command responses }
RESP_VERSION      = $81;
RESP_ACK          = $82;
RESP_NAK          = $83;
RESP_PONG         = $85;
RESP_CLOCK_DATA   = $87;
RESP_DIR          = $90;
RESP_DIR_END      = $91;
RESP_FILE_DATA    = $92;
RESP_STATUS       = $93;
RESP_SECTOR_DATA  = $94;
RESP_MOUNTED      = $95;
RESP_MAX_DRIVES   = $86;

{ Error codes }
ERR_NONE               = 0;
ERR_FEATURE_DISABLED   = 8;
ERR_FILE_EXISTS        = 9;
ERR_NOT_MOUNTED        = 10;
ERR_MOUNTED            = 11;
ERR_FILE_NOT_FOUND     = 12;
ERR_READ_ONLY          = 13;
ERR_BAD_DRIVE          = 14;
ERR_BAD_TRACK          = 15;
ERR_BAD_SECTOR         = 16;
ERR_READ_ERROR         = 17;
ERR_WRITE_ERROR        = 18;
ERR_DEVICE_NOT_PRESENT = 19;
ERR_NOT_IMPLEMENTED    = 20;

{ Masks for control lines in PORTB }
CTRL_DIR_MASK    = $01;
CTRL_STROBE_MASK = $02;
CTRL_ACK_MASK    = $04;
