#!/bin/bash
# lv.sh <film dir> <cols> <scene...>: a contact sheet per scene, no strip frames
cd /home/user/supervillained-vg1-mod1/SV-Bowl/Run/p14/film; d=$1; c=$2; shift 2
f=""; for s in "$@"; do f="$f $(ls $d/$s/* | grep -vE 'strip|_notice')"; done
python3 -I ../measure/sheet.py c-$d-$1.png $c $f; echo c-$d-$1.png $(echo $f | wc -w)
