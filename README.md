# CNP Validator (8086 Assembly)

Small DOS console project written in x86 assembly for validating Romanian CNPs.

It supports two modes:
- `Interactive`: type one CNP at a time and get `valid/invalid`.
- `Batch`: process a whole file, tag each line with `V` or `N`, then append summary stats (valid/invalid, gender split, age groups).

## What is validated
- length is exactly 13
- all characters are digits
- birth date fields are valid (including leap-year handling)
- county code is valid
- checksum digit matches the weighted sum rule

## Files
- `src/main.asm` - program entry, mode flow, batch rename/delete flow
- `src/modules/valcnp.asm` - core validation logic (digits/date/county/checksum)
- `src/modules/auxcnp.asm` - menu, counters, status reset, age computation
- `src/modules/batcnp.asm` - file read/write loop and EOF summary output
- `src/include/macros.asm` - DOS/BIOS macros used by all modules
- `tools/` - local toolchain (`TASM.EXE`, `TLINK.EXE`)

## Structure
```text
.
├─ src/
│  ├─ main.asm
│  ├─ modules/
│  └─ include/
├─ tools/
├─ build/
├─ BUILD.BAT
└─ README.md
```

## Run
Use a DOS environment (real DOS, DOSBox, or compatible emulator), then:

```bat
build\bin\main.exe
```

## Rebuild (Turbo Assembler / TLINK)
`TASM.EXE` and `TLINK.EXE` are in `tools/`. If you want to rebuild:

```bat
BUILD
```

To clean generated files:

```bat
BUILD CLEAN
```

## Batch input format
- one CNP per line
- each line should contain only the 13-digit value

Note: the project was developed with Unix-style line endings (`LF`), and the source comments mention it does not handle Windows `CRLF` explicitly.
