# GB1024 Win 3.1 TIGA patch (205t)

Unofficial patch that lets the Windows 3.1 TIGA display drivers run on a
Hercules Graphics Station Card GB1024 / GB1024+2 with the Hercules TIGA 2.0
Utilities Release 1.20.

Without it the Windows 3.1 drivers refuse to start, because Release 1.20
reports TIGA version 2.01.03 and they want 2.05. With it:

| Windows   | Board    | Driver                                      | Result |
|-----------|----------|---------------------------------------------|--------|
| 3.1, 3.11 | GB1024   | Microsoft TIGA.DRV, 1024x768, 256 colors    | works  |
| 3.1, 3.11 | GB1024   | Hercules TIGA.DRV, 1024x768, 256 colors     | works  |
| 3.1, 3.11 | GB1024+2 | Microsoft TIGA.DRV, 1024x768, 256 colors    | works  |
| 3.1, 3.11 | GB1024+2 | Hercules TIGA.DRV, 1024x768, 256 colors     | works  |
| 3.1, 3.11 | GB1024+2 | Hercules TIGA16.DRV, 640x480, 32,768 colors | works  |
| WfW 3.11  | GB1024   | Microsoft and Hercules TIGA.DRV             | works  |

Windows 3.0 (Hercules TIGA48), CHKTIGA, TEST, AutoCAD R10/R11/R12 with
HGSADI and 3D Studio 1.0 behave the same as with Release 1.20.

**Tested only in the 86Box emulator (skiretic/old9 build fa49dfe75 or later), never on real hardware.** Not Hercules
or Texas Instruments software; no warranty.

## Contents

- `patcher/PATCH205.COM` - DOS program that patches your own Release 1.20
  files in `C:\TIGA`, keeps backups, and undoes the patch with `/U`.
- `patcher/PATCH205.ASM` - its source (nasm, GPL-2.0-or-later).
- `patched/TIGACD.EXE`, `patched/TIGAGM.OUT` - the files already patched.
- `README.TXT` - the full instructions: what is patched and why, install,
  SYSTEM.INI settings, which Windows driver to pick, tested matrix, known
  limits, uninstall.
- `MD5SUMS`

Both packages are also attached to the release as zips.

## Quick start

1. Copy `PATCH205.COM` into `C:\TIGA` and run `PATCH205` at the DOS prompt.
2. Restart.
3. Add `Herc=2` (GB1024) or `Herc=1` (GB1024+2) under `[tiga.drv]` in
   `SYSTEM.INI`.
4. In Windows Setup pick "TIGA (Large fonts)" or the Hercules driver.

Read `README.TXT` before you start.

## License

PATCH205 is Copyright 2026 skiretic, GPL-2.0-or-later (see `LICENSE`).
TIGACD.EXE and TIGAGM.OUT remain the work of their original authors (Texas
Instruments, Hercules); this patch only changes them as described in
`README.TXT`.
