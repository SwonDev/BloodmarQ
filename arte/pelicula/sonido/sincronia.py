#!/usr/bin/env python3
"""Resume la sincronía medida al rodar los efectos: ataque de los golpes (capas sumadas) y cima de energía de los soplos."""
import json, sys
t = {}
for m in json.load(open(sys.argv[1])):
    e = m['error_ms']; print(f"{m['t']:6.2f}  {m['tipo']:8s} {'gradual' if e is None else f'{e:+.1f} ms':>9s}  {m['que']}")
    if e is not None: t.setdefault(m['tipo'], []).append(abs(e))
for k, v in t.items(): print(f'{k}: {len(v)} · peor {max(v):.1f} ms · media {sum(v) / len(v):.1f} ms')
