GB1024 Win 3.1 TIGA patch (205t)
Version 1.0, 2026, by skiretic
==============================================================================

WHAT THIS IS

This patch lets the Windows 3.1 TIGA display drivers run on a Hercules
Graphics Station Card GB1024 (and GB1024+2) with the Hercules TIGA 2.0
Utilities Release 1.20. Without it the Windows 3.1 drivers refuse to start,
because Release 1.20 reports TIGA version 2.01.03 and they want 2.05.

This is UNOFFICIAL. It is not Hercules software and not Texas Instruments
software, and neither company has anything to do with it. Use it at your
own risk. It comes with NO WARRANTY.

It has been tested ONLY in the 86Box emulator (skiretic/old9, build fa49dfe75
or later), NOT on real hardware. Older builds stop the board's video timing
when the VGA takes the screen on a GB1024+2, which can leave the screen black
when you leave a DOS prompt.

Two packages exist:

  gb1024-w31-tiga-205t-1.0-patcher.zip
      PATCH205.COM  DOS program that patches your own files
      PATCH205.ASM  its source (nasm), GPL-2.0-or-later
      README.TXT    this file

  gb1024-w31-tiga-205t-1.0-patched.zip
      TIGACD.EXE    already patched
      TIGAGM.OUT    already patched
      README.TXT    this file

The patcher is the preferred way. It contains no Hercules or TI code, only
the bytes that change, and it makes backups.


WHAT YOU NEED

- Your own copy of the Hercules TIGA 2.0 Utilities Release 1.20, installed
  and working (CHKTIGA says "TIGA is installed correctly"). PATCH205 accepts
  only these exact files:

    file        bytes  CRC32     MD5
    TIGACD.EXE  45168  2616D650  cb909f0d96f67d21e2d2535aa490a671
    TIGAGM.OUT  49949  FE516414  92f493beb35d6e6eed59e29e4ac56af6

  After patching they are:

    TIGACD.EXE  45168  4B0C49D9  1b01ff96e695851cd0f59da7dc173cb8
    TIGAGM.OUT  49977  C457E58C  77f87304d72d7dc0336c052c2a4fdb71

- The TIGA.CFG that STATION wrote for your board, in the same directory.
- Windows 3.1 with the TIGA driver (from the Microsoft disks) or the Hercules
  Windows 3.1 Drivers diskette (1992).


WHAT IS PATCHED, AND WHY

1. TIGACD.EXE, version byte. TIGACD now reports TIGA version 2.05 instead of
   2.01.03. The Microsoft and the Hercules 256-color TIGA.DRV both refuse to
   run below 2.05. Apart from item 3, no TIGACD function was found that
   the Windows 3.1 drivers need and Release 1.20 lacks.

2. TIGACD.EXE, A000 -> C700 transfers. Release 1.20 moves bulk data (the
   video memory fill, host-to-GSP and GSP-to-host block transfers) through
   the fast window at A000, with the VGA switched off (port 46E8h = 06h).
   Under Windows the TIGA virtual display driver (VDDTIGA.386) watches A000.
   With the VGA off it read FFh from every VGA register and, going by those
   values, cleared memory up to C7FFF, which includes the TIGA host register
   page. That stopped the 256-color drivers at start, and the 32,768-color
   driver hung with "Error in command number 7E14". These three routines now
   use the slow host data window at C700:0000 instead, and the VGA stays on.

3. TIGACD.EXE, function 43h "Thor". The Hercules 32,768-color driver
   (TIGA16.DRV) calls TIGACD function 43h with argument FF00h while it
   starts, and it gives up unless the answer is the 4 characters "Thor".
   TIGA 2.05 answers it; Release 1.20 returns 0, so Windows went straight
   back to DOS with no message. Function 43h now answers "Thor" for FF00h
   and works as before for every other argument.

4. TIGAGM.OUT, the _CursorOn symbol. The 32,768-color driver links against
   a Graphics Manager variable named _CursorOn, which only the 2.05 Graphics
   Manager has. The patch adds _CursorOn as one 32-bit variable at the end
   of the .bss section (28 more bytes: one symbol table entry and its name).
   No GSP code is changed. The 1.20 cursor code does not read the variable.

5. TIGA.CFG, bit 13 of AUX_CONFIG.alt_video (file offset 96h). The Hercules
   256-color TIGA.DRV tests this bit to know it runs on a Hercules board;
   with the bit clear it and VDDTIGA disagree, and switching from a
   full-screen DOS prompt back to Windows (Alt+Tab) hangs. No Release 1.20
   tool sets the bit. PATCH205 sets it in your existing TIGA.CFG in place
   and changes nothing else in that file.


INSTALL (PATCHER)

1. Make a copy of your C:\TIGA directory somewhere safe.
2. Copy PATCH205.COM into C:\TIGA.
3. At the DOS prompt (not in a DOS box under Windows):

     C:
     CD \TIGA
     PATCH205

   or give the directory: PATCH205 C:\TIGA

   PATCH205 checks every file first and changes nothing if one of them is
   not what it expects. It then writes TIGACD.BAK, TIGAGM.BAK and
   TIGACFG.BAK, patches the files and checks the CRC32 of each result.
   It ends with errorlevel 0 on success, nonzero on any failure.
   Running it again on patched files says "Already patched".
4. Restart the computer (TIGACD.EXE is loaded at boot by AUTOEXEC.BAT).
5. Add the Herc= line to SYSTEM.INI (see below).
6. Select the Windows driver (see below).

If you run STATION again later, it writes a new TIGA.CFG with bit 13
clear. Run PATCH205 again afterwards; it sees that TIGACD.EXE and
TIGAGM.OUT are already patched and only sets the bit.


INSTALL (PATCHED FILES)

1. Keep copies of your own TIGACD.EXE, TIGAGM.OUT and TIGA.CFG.
2. Copy TIGACD.EXE and TIGAGM.OUT from the zip over the ones in C:\TIGA.
3. The TIGA.CFG change (item 5 above) is not in this zip. Get PATCH205.COM
   from the patcher package and run it as above: it accepts the patched
   files as they are and only sets the bit in your TIGA.CFG.
4. Restart, then add the Herc= line and select the driver as below.


SYSTEM.INI

Add this line under [tiga.drv] in C:\WINDOWS\SYSTEM.INI:

  Herc=2     for a GB1024 (1 MB, shared VRAM)
  Herc=1     for a GB1024+2 (2 MB DRAM option)

The values are from the Hercules Windows 3.1 Drivers README. VDDTIGA.386
reads this line. Notes from the tests:

- Hercules 256-color TIGA.DRV: once bit 13 is set, it writes the Herc=
  line itself. In the GB1024+2 test it changed the line to Herc=2 and
  added a [HercTiga] section, and everything passed. That is expected.
- Microsoft TIGA.DRV: tested with the line added as above. Whether this
  driver rewrites the line was not checked. Keep the line.
- Hercules 32,768-color TIGA16.DRV: tested on the GB1024+2 with Herc=1
  added as above. It was not tested without the line.


WHICH WINDOWS DRIVER TO SELECT

In Windows Setup, Display:

- "TIGA (Large fonts)" from the Microsoft list (Microsoft TIGA.DRV,
  1024x768, 256 colors). Tested on both boards.
- Hercules diskette, "256 Colors (Large fonts)" (Hercules TIGA.DRV,
  1024x768, 256 colors). Tested on both boards.
- Hercules diskette, "32,768 Colors" (TIGA16.DRV, 640x480). Tested on the
  GB1024+2 only, with the TIGA.CFG that STATION writes for the memory
  option. Not tested on a 1 MB GB1024.

The "Small fonts" entries were not tested.


TESTED (86Box only)

Every Windows run went through: start Windows, Program Manager,
Paintbrush, Control Panel Color, a full-screen MS-DOS prompt with DIR, an
Alt+Tab round trip to Windows and back, EXIT, Exit Windows, DIR at DOS.
TIGA.CFG on the GB1024+2: TIGA16.DRV and the Windows 3.1 256-color runs
used the TIGA.CFG that STATION writes for the memory option; the Windows
3.11 256-color runs used the GB1024 (1 MB) TIGA.CFG. Bit 13 was set in all.

  Windows   Board      Driver                               Result
  -------   --------   ----------------------------------   ------
  3.1       GB1024     Microsoft TIGA.DRV, 256 colors       PASS
  3.1       GB1024     Hercules TIGA.DRV, 256 colors        PASS
  3.1       GB1024+2   Microsoft TIGA.DRV, 256 colors       PASS
  3.1       GB1024+2   Hercules TIGA.DRV, 256 colors        PASS
  3.1       GB1024+2   Hercules TIGA16.DRV, 32,768 colors   PASS (12 of 12)
  3.11      GB1024     Microsoft TIGA.DRV, 256 colors       PASS
  3.11      GB1024     Hercules TIGA.DRV, 256 colors        PASS
  3.11      GB1024+2   Microsoft TIGA.DRV, 256 colors       PASS (10 of 10)
  3.11      GB1024+2   Hercules TIGA.DRV, 256 colors        PASS
  3.11      GB1024+2   Hercules TIGA16.DRV, 32,768 colors   PASS
  WfW 3.11  GB1024     Microsoft TIGA.DRV, 256 colors       PASS
  WfW 3.11  GB1024     Hercules TIGA.DRV, 256 colors        PASS

Windows 3.11 ships the same Microsoft TIGA driver files as Windows 3.1.
Windows for Workgroups 3.11 has no TIGA driver on its disks; the Microsoft
driver files were copied from Windows 3.11.

The patched runtime was also run with the DOS software that already
worked with Release 1.20. Each gave the same screens as Release 1.20:

  GB1024, GB1024+2   Windows 3.0 with the Hercules TIGA48 driver
                     (full-screen and windowed DOS box, Alt+Enter,
                     Alt+Tab)                                     unchanged
  GB1024, GB1024+2   CHKTIGA ("TIGA is installed correctly")       unchanged
  GB1024+2           AutoCAD Release 11 386 with HGSADI            unchanged
  GB1024+2           AutoCAD Release 10 real mode with HGSADI.EXE  unchanged
  GB1024+2           AutoCAD Release 12 with HGSADI (ACAD -priv)  unchanged
  GB1024+2           3D Studio 1.0 with HGS3DS (renders,
                     Keyframer)                                   unchanged
  GB1024+2           TEST option 3 (all modes)                    unchanged

VERSIONS reports TIGACD 2.05 after the patch.

In 86Box the full-screen DOS text looks dim. It looks the same with
Release 1.20; the patch does not cause it.


KNOWN LIMITS

- Tested only in 86Box, never on a real GB1024.
- On 86Box builds older than fa49dfe75, a GB1024+2 can leave the screen
  black after Alt+Tab or EXIT in a full-screen DOS prompt (most often with
  the 32,768-color driver). That was an emulator fault, not this patch.
- Bulk transfers between the PC and the board go through the slow window
  at C700 instead of the fast one at A000, so they are slower. This affects
  every program that uses TIGA, also under DOS.
- The 32,768-color driver sets _CursorOn but the 1.20 cursor code ignores
  it, so the mouse cursor may flicker or leave marks while it draws.


UNINSTALL

1. At the DOS prompt, in C:\TIGA:

     PATCH205 /U

   This needs TIGACD.BAK and TIGAGM.BAK, which PATCH205 wrote. It checks
   that they are the Release 1.20 files, copies them back, and checks the
   result. TIGA.CFG is restored from TIGACFG.BAK if it exists; if it does
   not, PATCH205 did not change your TIGA.CFG and leaves it as it is.
   The .BAK files are kept.
2. Restart the computer.
3. Optionally remove the Herc= line from SYSTEM.INI and select a non-TIGA
   Windows driver; the Windows 3.1 TIGA drivers do not run on Release 1.20.

If you used the patched-files package, copy your own saved TIGACD.EXE,
TIGAGM.OUT and TIGA.CFG back instead.


PATCH205 ERRORLEVELS

  0  done, or nothing to do
  1  bad command line, or not enough memory (needs 128 KB free)
  2  a file is missing or not the expected version; nothing was changed
  3  a file could not be read or written
  4  a result did not check out


LICENSE

PATCH205.COM and PATCH205.ASM: Copyright 2026 skiretic, GPL-2.0-or-later.
TIGACD.EXE and TIGAGM.OUT remain the work of their original authors
(Texas Instruments, Hercules); this patch only changes them as described.
