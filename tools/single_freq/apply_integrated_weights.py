# -*- coding: utf-8 -*-
"""把 integrated_weight_patch.tsv 应用到词典（只改单字权重列，保留 BOM/行序/原始换行）。"""
import argparse
from pathlib import Path


def load_patch(path):
    weights = {}
    with open(path, encoding='utf-8') as f:
        header = next(f).rstrip('\n').split('\t')
        ai = header.index('applied_weight')
        for line in f:
            p = line.rstrip('\n').split('\t')
            if len(p) > ai:
                weights[(p[0], p[1])] = p[ai]
    return weights


def apply_dict(path, weights):
    path = Path(path)
    raw = path.read_bytes()
    bom = raw.startswith(b'\xef\xbb\xbf')
    text = raw.decode('utf-8-sig')
    out = []
    in_head = True
    changed = 0
    for line in text.splitlines(True):
        if in_head:
            out.append(line)
            if line.lstrip('\ufeff').startswith('...'):
                in_head = False
            continue
        body = line.rstrip('\r\n')
        eol = line[len(body):]
        p = body.split('\t')
        if len(p) >= 3 and len(p[0]) == 1 and len(p[1]) >= 2 and p[2] != '9000000':
            nw = weights.get((p[0], p[1][:2]))
            if nw is not None and p[2] != nw:
                p[2] = nw
                out.append('\t'.join(p) + eol)
                changed += 1
                continue
        out.append(line)
    path.write_bytes((b'\xef\xbb\xbf' if bom else b'') + ''.join(out).encode('utf-8'))
    return changed


def main():
    here = Path(__file__).resolve().parent
    repo = here.parent.parent
    ap = argparse.ArgumentParser()
    ap.add_argument('--patch', default=str(here / 'integrated_weight_patch.tsv'))
    ap.add_argument('--dict', nargs='*', default=[str(repo / 'zrm-rime.dict.yaml'), str(repo / 'zrm-rime_lite.dict.yaml')])
    args = ap.parse_args()
    weights = load_patch(args.patch)
    for d in args.dict:
        print(d, 'changed', apply_dict(d, weights))


if __name__ == '__main__':
    main()
