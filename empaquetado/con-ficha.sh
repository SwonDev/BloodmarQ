#!/bin/sh
# Hace de `clang` para Blood (BLOOD_CC): al enlazar, mete dentro del programa el Info.plist que diga FICHA, que Blood no deja pasar por su cuenta.
case " $* " in *" -c "*|*" -### "*|*" --version "*|*" -print"*) exec /usr/bin/clang "$@";; esac
exec /usr/bin/clang "$@" "-Wl,-sectcreate,__TEXT,__info_plist,$FICHA"
