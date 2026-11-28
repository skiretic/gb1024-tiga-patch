; PATCH205.ASM - GB1024 Win 3.1 TIGA patch (205t), version 1.0
;
; Turns the Hercules GB1024 TIGA 2.0 Utilities R1.20 TIGACD.EXE and TIGAGM.OUT
; into the "205t" runtime that the Windows 3.1 TIGA drivers accept, and sets
; AUX_CONFIG.alt_video bit 13 in TIGA.CFG. PATCH205 /U restores the backups.
; Unofficial. Not Hercules or Texas Instruments software. No TI or Hercules
; code is included: the tables below hold only the changed bytes.
;
; Copyright 2026 skiretic.
; Authors: skiretic
; License: GPL-2.0-or-later. This program is free software; you can
; redistribute it and/or modify it under the terms of the GNU General Public
; License as published by the Free Software Foundation; either version 2 of
; the License, or (at your option) any later version.
;
; Build: nasm -f bin -o PATCH205.COM PATCH205.ASM
;
; Errorlevels: 0 done (or nothing to do), 1 bad command line or not enough
; memory, 2 a file is not the expected version, 3 a file could not be read or
; written, 4 a result did not verify.

        cpu     8086
        org     100h

struc DESC
.name   resw 1          ; ASCIIZ path of the file
.bak    resw 1          ; ASCIIZ path of its backup
.sizep  resw 1          ; R1.20 size
.crcp   resd 1          ; R1.20 CRC32
.sizet  resw 1          ; 205t size
.crct   resd 1          ; 205t CRC32
.ins    resw 1          ; bytes inserted at .insat (none if .inslen = 0)
.inslen resw 1
.insat  resw 1
.app    resw 1          ; bytes appended after the insert
.applen resw 1
.tab    resw 1          ; byte patch table, applied last
.tabend resw 1
.state  resb 1          ; 0 R1.20, 1 205t
endstruc

start:  cld
        mov     di, bss_start           ; DOS does not clear the .bss of a .COM
        mov     cx, bss_end - bss_start
        xor     al, al
        rep     stosb
        mov     ax, cs
        add     ax, 1000h
        mov     [bufseg], ax
        add     ax, 1000h
        cmp     ax, [2]                 ; PSP: first segment past our memory
        jbe     .memok
        mov     dx, m_banner
        call    puts
        mov     dx, m_nomem
        jmp     fail1
.memok: call    crc_init
        mov     dx, m_banner
        call    puts
        call    parse
        call    names
        cmp     byte [undo], 0
        je      do_patch
        jmp     do_undo

; ---------------------------------------------------------------- patch ---
do_patch:
        mov     byte [bad], 0
        mov     bx, d_cd
        call    check_bin
        mov     bx, d_gm
        call    check_bin
        call    check_cfg_file
        cmp     byte [bad], 0
        je      .ok
        mov     dx, m_refused
        mov     al, 2
        jmp     fail
.ok:    mov     al, [d_cd+DESC.state]
        and     al, [d_gm+DESC.state]
        and     al, [cfgbit]
        jz      .work
        mov     dx, m_already
        call    puts
        mov     al, 0
        jmp     exit
.work:  mov     dx, m_backup
        call    puts
        mov     bx, d_cd
        call    backup_bin
        mov     bx, d_gm
        call    backup_bin
        cmp     byte [cfgbit], 0
        jne     .apply
        mov     dx, n_cfg
        call    read_file
        jc      ioerr_r
        mov     dx, b_cfg
        call    write_file
        jc      ioerr_w
        mov     dx, b_cfg
        call    read_file
        jc      ioerr_r
        call    crc_buf
        cmp     ax, [cfgcrc]
        jne     verr
        cmp     dx, [cfgcrc+2]
        jne     verr
        mov     si, b_cfg
        call    putz
        mov     dx, m_written
        call    puts
.apply: mov     bx, d_cd
        call    apply_bin
        mov     bx, d_gm
        call    apply_bin
        cmp     byte [cfgbit], 0
        jne     .done
        mov     dx, n_cfg
        call    read_file
        jc      ioerr_r
        call    cfg_valid
        jc      verr
        mov     es, [bufseg]
        or      byte [es:97h], 20h      ; alt_video (file 96h) |= 2000h
        mov     [wlen], cx
        call    crc_buf
        mov     [cfgcrc], ax
        mov     [cfgcrc+2], dx
        mov     cx, [wlen]
        mov     dx, n_cfg
        call    write_file
        jc      ioerr_w
        mov     dx, n_cfg
        call    read_file
        jc      ioerr_r
        cmp     cx, [wlen]
        jne     verr
        call    crc_buf
        cmp     ax, [cfgcrc]
        jne     verr
        cmp     dx, [cfgcrc+2]
        jne     verr
        mov     si, n_cfg
        call    putz
        mov     dx, m_cfgset
        call    puts
.done:  mov     dx, m_pdone
        call    puts
        mov     al, 0
        jmp     exit

; check_bin: bx = DESC. Reads and classifies the file, prints its state.
check_bin:
        mov     si, [bx+DESC.name]
        call    putz
        mov     dx, [bx+DESC.name]
        call    classify
        jc      .rd
        cmp     al, 2
        je      .unk
        mov     [bx+DESC.state], al
        mov     dx, m_isorig
        or      al, al
        jz      .p
        mov     dx, m_ispatched
.p:     jmp     puts
.rd:    mov     dx, m_cantread
        jmp     .b
.unk:   mov     dx, m_unknown
.b:     mov     byte [bad], 1
        jmp     puts

; check_cfg_file: reads TIGA.CFG, checks it, notes bit 13 and the CRC32.
check_cfg_file:
        mov     si, n_cfg
        call    putz
        mov     dx, n_cfg
        call    read_file
        jc      check_bin.rd
        call    cfg_valid
        jnc     .ok
        mov     dx, m_notcfg
        jmp     check_bin.b
.ok:    call    crc_buf
        mov     [cfgcrc], ax
        mov     [cfgcrc+2], dx
        mov     es, [bufseg]
        mov     dx, m_bitclr
        test    byte [es:97h], 20h
        jz      .p
        mov     byte [cfgbit], 1
        mov     dx, m_bitset
.p:     jmp     puts

; backup_bin: bx = DESC. Copies an R1.20 file to its .BAK and verifies it.
backup_bin:
        cmp     byte [bx+DESC.state], 0
        jne     .r
        mov     dx, [bx+DESC.name]
        call    classify
        jc      ioerr_r
        or      al, al
        jnz     verr
        mov     dx, [bx+DESC.bak]
        call    write_file
        jc      ioerr_w
        mov     dx, [bx+DESC.bak]
        call    classify
        jc      ioerr_r
        or      al, al
        jnz     verr
        mov     si, [bx+DESC.bak]
        call    putz
        mov     dx, m_written
        call    puts
.r:     ret

; apply_bin: bx = DESC. Patches an R1.20 file and verifies the result.
apply_bin:
        cmp     byte [bx+DESC.state], 0
        jne     .r
        mov     dx, [bx+DESC.name]
        call    classify
        jc      ioerr_r
        or      al, al
        jnz     verr
        call    transform
        cmp     cx, [bx+DESC.sizet]
        jne     verr
        push    cx
        call    crc_buf
        pop     cx
        cmp     ax, [bx+DESC.crct]
        jne     verr
        cmp     dx, [bx+DESC.crct+2]
        jne     verr
        mov     dx, [bx+DESC.name]
        call    write_file
        jc      ioerr_w
        mov     dx, [bx+DESC.name]
        call    classify
        jc      ioerr_r
        cmp     al, 1
        jne     verr
        mov     si, [bx+DESC.name]
        call    putz
        mov     dx, m_patched
        call    puts
.r:     ret

; transform: bx = DESC, buffer = R1.20 file of .sizep bytes. Out: cx = new size.
transform:
        mov     es, [bufseg]
        mov     cx, [bx+DESC.inslen]
        jcxz    .app
        mov     si, [bx+DESC.sizep]
        dec     si
        mov     di, si
        add     di, cx
        mov     cx, [bx+DESC.sizep]
        sub     cx, [bx+DESC.insat]
        push    ds
        push    es
        pop     ds
        std
        rep     movsb                   ; open the gap at .insat
        cld
        pop     ds
        mov     si, [bx+DESC.ins]
        mov     di, [bx+DESC.insat]
        mov     cx, [bx+DESC.inslen]
        rep     movsb
.app:   mov     di, [bx+DESC.sizep]
        add     di, [bx+DESC.inslen]
        mov     si, [bx+DESC.app]
        mov     cx, [bx+DESC.applen]
        rep     movsb
        mov     [wlen], di
        mov     si, [bx+DESC.tab]
.t:     cmp     si, [bx+DESC.tabend]
        jae     .e
        lodsw
        mov     di, ax
        lodsb
        mov     [es:di], al
        jmp     .t
.e:     mov     cx, [wlen]
        ret

; ----------------------------------------------------------------- undo ---
do_undo:
        mov     byte [bad], 0
        mov     bx, d_cd
        call    check_bak
        mov     bx, d_gm
        call    check_bak
        mov     si, b_cfg
        call    putz
        mov     dx, b_cfg
        call    read_file
        jnc     .cv
        cmp     ax, 2                   ; file not found: CFG was not changed
        jne     .crd
        mov     dx, m_nocfgbak
        call    puts
        jmp     .chk
.crd:   mov     dx, m_cantread
        mov     byte [bad], 1
        call    puts
        jmp     .chk
.cv:    call    cfg_valid
        jnc     .cok
        mov     dx, m_notcfg
        mov     byte [bad], 1
        call    puts
        jmp     .chk
.cok:   mov     byte [cfgbak], 1
        mov     dx, m_bakok
        call    puts
.chk:   cmp     byte [bad], 0
        je      .go
        mov     dx, m_urefused
        mov     al, 2
        jmp     fail
.go:    mov     bx, d_cd
        call    restore_bin
        mov     bx, d_gm
        call    restore_bin
        cmp     byte [cfgbak], 0
        je      .done
        mov     dx, b_cfg
        call    read_file
        jc      ioerr_r
        mov     [wlen], cx
        call    crc_buf
        mov     [cfgcrc], ax
        mov     [cfgcrc+2], dx
        mov     cx, [wlen]
        mov     dx, n_cfg
        call    write_file
        jc      ioerr_w
        mov     dx, n_cfg
        call    read_file
        jc      ioerr_r
        cmp     cx, [wlen]
        jne     verr
        call    crc_buf
        cmp     ax, [cfgcrc]
        jne     verr
        cmp     dx, [cfgcrc+2]
        jne     verr
        mov     si, n_cfg
        call    putz
        mov     dx, m_restored
        call    puts
.done:  mov     dx, m_udone
        call    puts
        mov     al, 0
        jmp     exit

; check_bak: bx = DESC. The .BAK must exist and be the R1.20 file.
check_bak:
        mov     si, [bx+DESC.bak]
        call    putz
        mov     dx, [bx+DESC.bak]
        call    classify
        jc      .rd
        or      al, al
        jnz     .unk
        mov     dx, m_bakok
        jmp     puts
.rd:    mov     dx, m_cantread
        jmp     .b
.unk:   mov     dx, m_baknot
.b:     mov     byte [bad], 1
        jmp     puts

; restore_bin: bx = DESC. Copies the .BAK back over the file and verifies it.
restore_bin:
        mov     dx, [bx+DESC.bak]
        call    classify
        jc      ioerr_r
        or      al, al
        jnz     verr
        mov     dx, [bx+DESC.name]
        call    write_file
        jc      ioerr_w
        mov     dx, [bx+DESC.name]
        call    classify
        jc      ioerr_r
        or      al, al
        jnz     verr
        mov     si, [bx+DESC.name]
        call    putz
        mov     dx, m_restored
        jmp     puts

; --------------------------------------------------------------- errors ---
ioerr_r: mov    dx, m_ioread
        mov     al, 3
        jmp     fail
ioerr_w: mov    dx, m_iowrite
        mov     al, 3
        jmp     fail
verr:   mov     dx, m_verify
        mov     al, 4
        jmp     fail
fail1:  mov     al, 1
fail:   push    ax
        call    puts
        pop     ax
exit:   mov     ah, 4Ch
        int     21h

; --------------------------------------------------------------- checks ---
; classify: dx = file name, bx = DESC. Reads the file into the buffer.
; Out: CF on read error; else al = 0 R1.20, 1 205t, 2 neither; cx = size.
classify:
        call    read_file
        jc      .r
        push    cx
        call    crc_buf
        pop     cx
        cmp     cx, [bx+DESC.sizep]
        jne     .t
        cmp     ax, [bx+DESC.crcp]
        jne     .t
        cmp     dx, [bx+DESC.crcp+2]
        jne     .t
        mov     al, 0
        clc
        ret
.t:     cmp     cx, [bx+DESC.sizet]
        jne     .n
        cmp     ax, [bx+DESC.crct]
        jne     .n
        cmp     dx, [bx+DESC.crct+2]
        jne     .n
        mov     al, 1
        clc
        ret
.n:     mov     al, 2
        clc
.r:     ret

; cfg_valid: buffer = cx bytes. CF unless it looks like a GB1024 TIGA.CFG:
; first word 8200h, second word = file size, the AUX_CONFIG section at 86h
; (so alt_video is at file 96h) and the board name at 30h.
cfg_valid:
        cmp     cx, 0A0h
        jb      .bad
        cmp     cx, 4000h
        ja      .bad
        mov     es, [bufseg]
        cmp     word [es:0], 8200h
        jne     .bad
        cmp     [es:2], cx
        jne     .bad
        cmp     word [es:14h], 86h
        jne     .bad
        cmp     word [es:16h], 0
        jne     .bad
        push    cx
        mov     si, s_board
        mov     di, 30h
        mov     cx, s_board_end - s_board
        repe    cmpsb
        pop     cx
        jne     .bad
        clc
        ret
.bad:   stc
        ret

; ----------------------------------------------------------------- CRC32 ---
; Reflected CRC-32 (polynomial EDB88320h), as zlib and PKZIP.
crc_init:
        xor     cx, cx
        mov     di, crctab
.n:     mov     ax, cx
        xor     dx, dx
        mov     bx, 8
.b:     shr     dx, 1
        rcr     ax, 1
        jnc     .s
        xor     dx, 0EDB8h
        xor     ax, 8320h
.s:     dec     bx
        jnz     .b
        mov     [di], ax
        mov     [di+2], dx
        add     di, 4
        inc     cx
        cmp     cx, 256
        jb      .n
        ret

; crc_buf: CRC32 of the first cx bytes of the buffer in dx:ax.
crc_buf:
        push    bx
        push    si
        mov     es, [bufseg]
        xor     si, si
        mov     ax, 0FFFFh
        mov     dx, ax
        jcxz    .d
.l:     mov     bl, al
        xor     bl, [es:si]
        inc     si
        xor     bh, bh
        shl     bx, 1
        shl     bx, 1
        mov     al, ah
        mov     ah, dl
        mov     dl, dh
        xor     dh, dh
        xor     ax, [crctab+bx]
        xor     dx, [crctab+bx+2]
        loop    .l
.d:     not     ax
        not     dx
        pop     si
        pop     bx
        ret

; ------------------------------------------------------------- file I/O ---
; read_file: dx = ASCIIZ name. Reads the whole file into the buffer.
; Out: CF and ax = DOS error (0FFFFh = too big or short read), else cx = size.
read_file:
        push    bx
        mov     ax, 3D00h
        int     21h
        jc      .r
        mov     bx, ax
        mov     ax, 4202h
        xor     cx, cx
        xor     dx, dx
        int     21h
        jc      .e
        or      dx, dx
        jnz     .big
        cmp     ax, 0FF00h
        ja      .big
        mov     [rlen], ax
        mov     ax, 4200h
        xor     cx, cx
        xor     dx, dx
        int     21h
        jc      .e
        mov     cx, [rlen]
        mov     ax, [bufseg]
        push    ds
        mov     ds, ax
        xor     dx, dx
        mov     ah, 3Fh
        int     21h
        pop     ds
        jc      .e
        cmp     ax, [rlen]
        jne     .big
        mov     ah, 3Eh
        int     21h
        mov     cx, [rlen]
        clc
        jmp     .r
.big:   mov     ax, 0FFFFh
.e:     push    ax
        mov     ah, 3Eh
        int     21h
        pop     ax
        stc
.r:     pop     bx
        ret

; write_file: dx = ASCIIZ name, cx = size. Creates or truncates the file and
; writes the first cx bytes of the buffer. Out: CF on error.
write_file:
        push    bx
        mov     [wlen], cx
        mov     ah, 3Ch
        xor     cx, cx
        int     21h
        jc      .r
        mov     bx, ax
        mov     cx, [wlen]
        mov     ax, [bufseg]
        push    ds
        mov     ds, ax
        xor     dx, dx
        mov     ah, 40h
        int     21h
        pop     ds
        jc      .e
        cmp     ax, [wlen]
        jne     .s
        mov     ah, 3Eh
        int     21h
        jmp     .r
.s:     mov     ax, 0FFFFh
.e:     push    ax
        mov     ah, 3Eh
        int     21h
        pop     ax
        stc
.r:     pop     bx
        ret

; --------------------------------------------------------- command line ---
parse:  mov     si, 81h
        mov     bl, [80h]
        xor     bh, bh
        mov     byte [si+bx], 0
.sk:    lodsb
        cmp     al, ' '
        je      .sk
        cmp     al, 9
        je      .sk
        cmp     al, 0
        je      .r
        cmp     al, 0Dh
        je      .r
        cmp     al, '/'
        je      .sw
        cmp     byte [path], 0
        jne     .use
        mov     di, path
        mov     cx, 64
.cp:    stosb
        lodsb
        cmp     al, ' '
        jbe     .pe
        cmp     al, '/'
        je      .pe
        loop    .cp
        jmp     .use
.pe:    dec     si
        mov     byte [di], 0
        jmp     .sk
.sw:    lodsb
        and     al, 0DFh
        cmp     al, 'U'
        jne     .use
        cmp     byte [si], ' '
        ja      .use
        mov     byte [undo], 1
        jmp     .sk
.use:   mov     dx, m_usage
        jmp     fail1
.r:     ret

; names: builds the six file names from the path (none = current directory).
names:  mov     di, n_cd
        mov     dx, f_cd
        call    .one
        mov     di, n_gm
        mov     dx, f_gm
        call    .one
        mov     di, n_cfg
        mov     dx, f_cfg
        call    .one
        mov     di, b_cd
        mov     dx, f_bcd
        call    .one
        mov     di, b_gm
        mov     dx, f_bgm
        call    .one
        mov     di, b_cfg
        mov     dx, f_bcfg
.one:   push    ds
        pop     es
        mov     si, path
        xor     al, al
.c:     mov     ah, al
        lodsb
        or      al, al
        jz      .s
        stosb
        jmp     .c
.s:     or      ah, ah
        jz      .f
        cmp     ah, '\'
        je      .f
        cmp     ah, ':'
        je      .f
        mov     al, '\'
        stosb
.f:     mov     si, dx
.g:     lodsb
        stosb
        or      al, al
        jnz     .g
        ret

; ---------------------------------------------------------------- print ---
puts:   mov     ah, 9
        int     21h
        ret

putz:   lodsb
        or      al, al
        jz      .r
        mov     dl, al
        mov     ah, 2
        int     21h
        jmp     putz
.r:     ret

; ----------------------------------------------------------------- data ---
d_cd:   istruc DESC
        at DESC.name,   dw n_cd
        at DESC.bak,    dw b_cd
        at DESC.sizep,  dw CD_SIZE
        at DESC.crcp,   dd CD_CRC_P
        at DESC.sizet,  dw CD_SIZE
        at DESC.crct,   dd CD_CRC_T
        at DESC.ins,    dw 0
        at DESC.inslen, dw 0
        at DESC.insat,  dw 0
        at DESC.app,    dw 0
        at DESC.applen, dw 0
        at DESC.tab,    dw cd_tab
        at DESC.tabend, dw cd_tab_end
        at DESC.state,  db 0
        iend

d_gm:   istruc DESC
        at DESC.name,   dw n_gm
        at DESC.bak,    dw b_gm
        at DESC.sizep,  dw GM_SIZE_P
        at DESC.crcp,   dd GM_CRC_P
        at DESC.sizet,  dw GM_SIZE_T
        at DESC.crct,   dd GM_CRC_T
        at DESC.ins,    dw gm_ins
        at DESC.inslen, dw gm_ins_end - gm_ins
        at DESC.insat,  dw GM_INS_AT
        at DESC.app,    dw gm_app
        at DESC.applen, dw gm_app_end - gm_app
        at DESC.tab,    dw gm_tab
        at DESC.tabend, dw gm_tab_end
        at DESC.state,  db 0
        iend

f_cd    db 'TIGACD.EXE', 0
f_gm    db 'TIGAGM.OUT', 0
f_cfg   db 'TIGA.CFG', 0
f_bcd   db 'TIGACD.BAK', 0
f_bgm   db 'TIGAGM.BAK', 0
f_bcfg  db 'TIGACFG.BAK', 0
s_board db 'Hercules Graphics Station Card'
s_board_end:

m_banner db 'GB1024 Win 3.1 TIGA patch (205t) 1.0 - unofficial, not Hercules or TI software', 13, 10
        db 'Copyright 2026 skiretic. GPL-2.0-or-later. No warranty.', 13, 10, 13, 10, '$'
m_usage db 'Usage: PATCH205 [path]      patch TIGACD.EXE, TIGAGM.OUT and TIGA.CFG', 13, 10
        db '       PATCH205 [path] /U   restore them from the .BAK files', 13, 10
        db 'path = the TIGA directory (default: the current directory).', 13, 10, '$'
m_nomem db 'Not enough free memory (needs 128 KB).', 13, 10, '$'
m_isorig db ': R1.20 original.', 13, 10, '$'
m_ispatched db ': already patched (205t).', 13, 10, '$'
m_unknown db ': not the R1.20 file and not the 205t file (size or CRC32 differs).', 13, 10, '$'
m_cantread db ': cannot be read (missing?).', 13, 10, '$'
m_notcfg db ': not a GB1024 TIGA.CFG.', 13, 10, '$'
m_bitclr db ': GB1024 TIGA.CFG, alt_video bit 13 clear.', 13, 10, '$'
m_bitset db ': GB1024 TIGA.CFG, alt_video bit 13 already set.', 13, 10, '$'
m_refused db 13, 10, 'Nothing was changed.', 13, 10, '$'
m_already db 13, 10, 'Already patched. Nothing was changed.', 13, 10, '$'
m_backup db 13, 10, 'Writing backups:', 13, 10, '$'
m_written db ' written and verified.', 13, 10, '$'
m_patched db ' patched and verified.', 13, 10, '$'
m_cfgset db ': alt_video bit 13 set and verified.', 13, 10, '$'
m_pdone db 13, 10, 'Done. Restart the computer so that the new TIGACD.EXE is loaded.', 13, 10, '$'
m_bakok db ': backup OK.', 13, 10, '$'
m_baknot db ': not the R1.20 file (size or CRC32 differs).', 13, 10, '$'
m_nocfgbak db ': not found, TIGA.CFG will be left as it is.', 13, 10, '$'
m_urefused db 13, 10, 'Nothing was restored.', 13, 10, '$'
m_restored db ' restored and verified.', 13, 10, '$'
m_udone db 13, 10, 'Done. The .BAK files are kept. Restart the computer.', 13, 10, '$'
m_ioread db 13, 10, 'ERROR: a file could not be read. Stopped.', 13, 10, '$'
m_iowrite db 13, 10, 'ERROR: a file could not be written (disk full or read-only?).', 13, 10
        db 'Stopped. Run PATCH205 /U to restore the .BAK files.', 13, 10, '$'
m_verify db 13, 10, 'ERROR: a result did not verify. Stopped.', 13, 10
        db 'Run PATCH205 /U to restore the .BAK files.', 13, 10, '$'

; ------------------------------------------------------- patch tables ---
; generated by gen.py from the R1.20 files and the 205t targets; do not edit
CD_SIZE  equ 45168
CD_CRC_P equ 02616D650h
CD_CRC_T equ 04B0C49D9h
GM_SIZE_P equ 49949
GM_SIZE_T equ 49977
GM_CRC_P equ 0FE516414h
GM_CRC_T equ 0C457E58Ch
GM_INS_AT equ 0BAD8h
gm_ins:
        db 000h,000h,000h,000h,045h,008h,000h,000h,0A0h,04Ah,004h,000h,004h,000h,000h,000h
        db 002h,000h
gm_ins_end:
gm_app:
        db 05Fh,043h,075h,072h,073h,06Fh,072h,04Fh,06Eh,000h
gm_app_end:
cd_tab:  ; 124 entries: dw file offset, db new byte
        dw 00215h
        db 005h
        dw 073E8h
        db 090h
        dw 073E9h
        db 090h
        dw 073EAh
        db 090h
        dw 073EBh
        db 090h
        dw 073ECh
        db 090h
        dw 073EDh
        db 090h
        dw 073EEh
        db 090h
        dw 0745Ah
        db 0ADh
        dw 0745Bh
        db 026h
        dw 0745Ch
        db 0A3h
        dw 0745Dh
        db 000h
        dw 0745Eh
        db 000h
        dw 0745Fh
        db 0E2h
        dw 07460h
        db 0F9h
        dw 07461h
        db 0EBh
        dw 07462h
        db 016h
        dw 07463h
        db 090h
        dw 07464h
        db 090h
        dw 07465h
        db 090h
        dw 07466h
        db 090h
        dw 07467h
        db 090h
        dw 07468h
        db 090h
        dw 07469h
        db 090h
        dw 074BEh
        db 090h
        dw 074BFh
        db 090h
        dw 074C0h
        db 090h
        dw 074C1h
        db 090h
        dw 074C2h
        db 090h
        dw 074C3h
        db 090h
        dw 074C4h
        db 090h
        dw 0750Ah
        db 0A1h
        dw 0750Bh
        db 000h
        dw 0750Ch
        db 000h
        dw 0750Dh
        db 0ABh
        dw 0750Eh
        db 0E2h
        dw 0750Fh
        db 0FAh
        dw 07510h
        db 0EBh
        dw 07511h
        db 018h
        dw 07512h
        db 090h
        dw 07513h
        db 090h
        dw 07514h
        db 090h
        dw 07515h
        db 090h
        dw 07516h
        db 090h
        dw 07517h
        db 090h
        dw 07518h
        db 090h
        dw 07519h
        db 090h
        dw 0751Ah
        db 090h
        dw 0751Bh
        db 090h
        dw 08096h
        db 090h
        dw 08097h
        db 090h
        dw 08098h
        db 090h
        dw 08099h
        db 090h
        dw 0809Ah
        db 090h
        dw 0809Bh
        db 090h
        dw 0809Ch
        db 090h
        dw 0809Dh
        db 090h
        dw 0809Eh
        db 090h
        dw 0809Fh
        db 090h
        dw 080A0h
        db 090h
        dw 080A1h
        db 090h
        dw 080A2h
        db 090h
        dw 080A6h
        db 080h
        dw 080A7h
        db 006h
        dw 08203h
        db 028h
        dw 08204h
        db 001h
        dw 084DAh
        db 089h
        dw 084DBh
        db 0E5h
        dw 084E6h
        db 083h
        dw 084E7h
        db 0F8h
        dw 084E8h
        db 001h
        dw 084E9h
        db 077h
        dw 084EAh
        db 00Eh
        dw 084ECh
        db 005h
        dw 084EDh
        db 0B8h
        dw 084EEh
        db 0DEh
        dw 084EFh
        db 02Ah
        dw 084F0h
        db 0EBh
        dw 084F1h
        db 003h
        dw 084F2h
        db 0B8h
        dw 084F3h
        db 016h
        dw 084F4h
        db 02Ah
        dw 084F5h
        db 08Ch
        dw 084F6h
        db 0CAh
        dw 084F7h
        db 0EBh
        dw 084F8h
        db 021h
        dw 084F9h
        db 03Dh
        dw 084FAh
        db 000h
        dw 084FBh
        db 0FFh
        dw 084FCh
        db 075h
        dw 084FDh
        db 008h
        dw 084FEh
        db 0B8h
        dw 084FFh
        db 054h
        dw 08500h
        db 068h
        dw 08501h
        db 0BAh
        dw 08502h
        db 06Fh
        dw 08503h
        db 072h
        dw 08504h
        db 0EBh
        dw 08505h
        db 014h
        dw 08506h
        db 08Ch
        dw 08507h
        db 0DBh
        dw 08508h
        db 02Eh
        dw 08509h
        db 08Eh
        dw 0850Ah
        db 01Eh
        dw 0850Bh
        db 00Eh
        dw 0850Dh
        db 089h
        dw 0850Eh
        db 01Eh
        dw 0850Fh
        db 05Ch
        dw 08510h
        db 001h
        dw 08511h
        db 08Bh
        dw 08512h
        db 07Eh
        dw 08513h
        db 002h
        dw 08514h
        db 08Eh
        dw 08515h
        db 046h
        dw 08516h
        db 004h
        dw 08517h
        db 0E8h
        dw 08518h
        db 006h
        dw 08519h
        db 000h
        dw 0851Ah
        db 05Fh
        dw 0851Bh
        db 05Eh
        dw 0851Ch
        db 007h
        dw 0851Dh
        db 01Fh
        dw 0851Eh
        db 05Dh
        dw 0851Fh
        db 0CBh
cd_tab_end:
gm_tab:  ; 4 entries: dw file offset, db new byte
        dw 0000Ch
        db 0A8h
        dw 00020h
        db 0F0h
        dw 000B8h
        db 0F0h
        dw 0BAEAh
        db 04Fh
gm_tab_end:

        section .bss
bss_start:
bufseg  resw 1
rlen    resw 1
wlen    resw 1
cfgcrc  resd 1
undo    resb 1
bad     resb 1
cfgbit  resb 1
cfgbak  resb 1
path    resb 66
n_cd    resb 80
n_gm    resb 80
n_cfg   resb 80
b_cd    resb 80
b_gm    resb 80
b_cfg   resb 80
        alignb 2
crctab  resb 1024
bss_end:
