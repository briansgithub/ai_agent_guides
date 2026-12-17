---
trigger: model_decision
description: Apply when running shell commands on Windows (PowerShell 5.1, Git Bash, quoting).
---

# Shell commands on Windows

- **Windows PowerShell 5.1 is the default:** no `&&`/`||` (use `; if ($?) { ... }`), heredocs, `export`, `2>/dev/null`, or `{a,b}`; quote globs (`rg -g '*.kt'`).
- **One shell per command.** Nested (`bash -c`, `python -c`, `cmd /c`, `wsl -c`), `ssh`, or multi-line commands go in a script file. Allowed: `powershell -NoProfile -EncodedCommand`. A quoting error or hook block means a file, not more escaping.
- **5.1 strips nested `"`** for `git`, `gh`, `adb`, `ssh`: use `git commit -F`, `gh --body-file`, or single quotes.
- **Git Bash** heredocs eat `\n`, `\r`, `\0`, `\\`: write those and Windows paths with the editor. Use `MSYS_NO_PATHCONV=1` for Unix paths given to an `.exe` (`/sdcard/...`). Run LF `.sh` files from a Linux checkout.
