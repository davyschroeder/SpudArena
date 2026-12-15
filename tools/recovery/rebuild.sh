#!/bin/sh
# regenerate recovered source into $1 and verify it
S=/tmp/claude-0/-home-claude/9353f71b-84b0-51f2-b71b-4e222c8029c8/scratchpad; R=$S/recover; B=$1
cd $R && python3 emit2.py /home/claude/spudarena/rom/SpudArena.smc $B && python3 emit_data.py /home/claude/spudarena/rom/SpudArena.smc $B >/dev/null || exit 1
cd $B && rm -f main.o out.smc && $S/cc65/bin/ca65 --cpu 65816 -o main.o main.s -l main.lst 2>&1 | head -20 && $S/cc65/bin/ld65 -C lorom.cfg -o out.smc main.o -m out.map 2>&1 | head
[ -f out.smc ] && (cmp out.smc /home/claude/spudarena/rom/SpudArena.smc && echo IDENTICAL || echo "DIFF $(cmp -l out.smc /home/claude/spudarena/rom/SpudArena.smc | wc -l) bytes")
