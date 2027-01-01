program KIM1SIM;

{
  Last update Hans Otten, October 2024

  MIT License

  Copyright (c) 2019, 2024 Hans Otten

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
  SOFTWARE

  }

{ KIM-1 Simulator change log

V 0.9 October 2021 First public beta
V 0.9.1 November 2021 Fixed key 0 bug (Thanks Liu!)
V 0.9.2 November 2021 Scrollbars in Load/Save dialog boxes added, Linux tests
V 0.9.3 November 2021 Added CC65 format symboltable load, added search in symbol table, fixed label display error in disassembly
V 0.9.4 December 2021 emulated getch in kimsinrom.asm now returns with Y=$FF
V 0.10.0 January 2022 Added 10 breakpoints and 10 watch points in debugger
V 0.10.1 January 2022 Save memory bug solved
V 0.10.2 January 2022 Watchpoints on registers and Stackpointer added
V 0.11.0 January 2022 Profiler (coLevel 600unt how much an opcode is executed) added, Windows main menu to get fast to one of the forms
V 0.12.0 February 2022 Console cursor control (not finished yet)
V 0.13.0 February 2022 Main screen updated, more help entries. Console updates (on screen menu for colors) and KIM-1 tape load and save emulation
V 0.13.1 February 2022 Tested on Ubuntu, small updates and bugs fixed
V 0.13.2 February 2022 Settings for work directory, KIM tape load/save added to Save/Load memory
V1.0 February 2022, all planned funLevel 600ctionally implemented (the console is now ANSI color enabled)
V1.0.0.1 February 2022, NumLock numeric keypad added, request for keyboard layout tests: testkeydown program added
V1.1.1 March 2022 KIMDLE works: free running timer at $1704 and KIM keyboard fixes (no key returns $15)
V1.1.2 March 2022 Settings for keyboard layout (US International and German for now), key handling KIM keypad and keyboard/console improved, free running timer
V1.1.4 April 2022 Improved design, use of debugger Run buttions stops main Run/Stop run state
V1.1.5 August 2022 Save to Define Byte file added, Belgium(french) keyboard layout (tnx Pascal Duquenoy )
V1.1.5 September 2022 Compiled app for MacOS added (user hobo from https://groups.google.com/g/pal6502/ )
V1.1.6 September 2022 Suppress echo on console like the KIM-1, Focal V3D supported
V1.1.7 15 November 2022 Tape load/save checksum overflow fixed
V1.1.8 25 january 2023 Windows 11 keypad shows white image when key pressed, now nothing seen when pressed.

Retracted version V1.2.X

V1.2.0 30 april 2023 MTU K-1008 Visible Memory implemented
V1.2.1 19 may 2023 Raspberry Pi added again, compile options optimization high, no debugging
V1.2.2 30 may 2023 Cleanup all targets and docs (except macOS), Example programs like MS Basic added
V1.2.3 6 June 2023 Stricter RAM boundaries in Read memory. MacOS version included, thanks Michael Doornbos
V1.2.4 25 June 2023 Auto scroll bars added for larger forms like debugger. profiler

V 1.3.0 August 1 2023, V1.1.8 and changes from V1.2.4 merged
 Auto scroll bars added to larger forms
 Example programs added
 Save and load to file formats bugfixes
 Convert 8 bit Hex format program included in release
 SST switch on keypad shows debugger window
 MTU K-1008 Visible Memory implemented with example programs
V 1.3.1 August 4 K-1008 display update added to File/tapeload and Debugger refresh
V 1.3.2 August 4 Load K-1008 image from C Header file added to File menus
V 1.3.3 August 26 Show K-1008 image with correct aspect ratio and make loading more robust
V 1.3.4 August 31 Read text file to console improved, improved K-1008 settings
V 1.3.5 October 2 2023 Read text file to console for UNIX and DOS line endings. K-1008 form has borders
            Search in Memory, Fill memory and Move/copy memory added to Debugger menu
V 1.3.6 October 10 Added Commodore PRG formatted files (binary, starts with load address low byte, high byte
V 1.3.7 October 10 Added Commodore PRG formatted files (binary, starts with load address low byte, high byte
V 1.3.8 November 29 Console accepts only ASCII 32-126 printable characters, multiple part file load first parts end address fixed
                    Forms now shown on taskbar
V1.3.9  December 2023  Bugfixes, images in setup
V1.4.0  February 2024. Fixes to console escape handling. Improved documentation on ESC sequences , wozmon in settings
        Console LF add to CR menu in console
V 1.5.0 Moved support ROM to 1500, freeing RAM to F7FF. Allows KIM-5 Assembler/Editor to load and run
V 1.5.1 Bug CRLF in console fixed
V 1.5.2 KIM1SIM ROM moved to $1500
V 1.5.3 Stripped KIM1SIM ROM to fit in 1500-1600
V 1.5.4 Tape emulation is a setting now
        Console windows stays open, LED display off
V 1.6.0 Serial port input/output added
V2.0.0 March 2026 SD Card/RTC Shield emulation with CP/M-65 and xKIM added by Eduardo Casino.
    Universal keyboard driver, no more language keyboard settings
V2.1.0 April 2026 K-1013 CP/M-65 and CODOS emulation by Eduardo Casino
V2.3.0 June 2026 update by Eduardo Casino
    - Console has cut and paste facilities for text
    - Console is now a complete VT100 emulator with color.
    - K-1008 improved speed.
    - Settings now persistent to all settings.
    - Color picker for console in settings with 4 schemes
V2.3.1 July 2026  Text in Setting for Focal break to generic
V2.4.0 Nov 2026 fixes save/load hex formats, VT100 fixes
V2.5.0 CPU emulation perfected (Klaus Dormann), cycle counts fixes
       geckos support by Eduardo:
       - irq/timer support 6532
       - tty serial fix
       - type ahead buffer
}

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}{$IFDEF UseCThreads}
  cthreads,
  {$ENDIF}{$ENDIF}
  Interfaces, // this includes the LCL widgetset
  Forms, LazSerialPort,
  { you can add units after this }
  umainkim1sim, u6502cpu, uconsole, udebugwindow, udisassemble6502, ukim1imd, ukim1,
  ufileload, ufilesave, savehexformats, loadhexformats, usymboltable, urriot,
  uwatchbreak, uprofiler, utapeload, utapesave, usettings, uk1008, uloadK1008,
  UHexSearch, umovecopymemory, ufillmemory, usdcard, udiskmountdialog,
  udiskmountdialogk1013,   ufileselector, ufileselectork1013, uNewDiskImage,
  unewdiskimagek1013, ucolors, uconfig;

{$R *.res}

begin
  RequireDerivedFormResource:=True;
  Application.Scaled:=True;
  Application.Initialize;
  Application.CreateForm(TfKIM1SIM, fKIM1SIM);
  Application.CreateForm(TFconsole, Fconsole);
  Application.CreateForm(TFdebugwindow, Fdebugwindow);
  Application.CreateForm(Tffileload, ffileload);
  Application.CreateForm(Tffilesave, ffilesave);
  Application.CreateForm(TFsymboltable, Fsymboltable);
  Application.CreateForm(Tfrriot, frriot);
  Application.CreateForm(TFwatchBreak, FwatchBreak);
  Application.CreateForm(TFprofiler, Fprofiler);
  Application.CreateForm(TFTapeLoad, FTapeLoad);
  Application.CreateForm(TFTapeSave, FTapeSave);
  Application.CreateForm(Tfsettings, fsettings);
  Application.CreateForm(TFK1008, FK1008);
  Application.CreateForm(TFloadk1008, Floadk1008);
  Application.CreateForm(TFHexSearch, FHexSearch);
  Application.CreateForm(TFMoveCopyMemory, FMoveCopyMemory);
  Application.CreateForm(TFFillmemory, FFillmemory);
  Application.CreateForm(TfDiskMountDialog, fDiskMountDialog);
  Application.CreateForm(TfDiskMountDialogK1013, fDiskMountDialogK1013);
  Application.CreateForm(TfFileSelector, fFileSelector);
  Reset_VT;
  Application.Run;
end.

