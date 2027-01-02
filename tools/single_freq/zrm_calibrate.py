import argparse
import glob
import re
from collections import Counter, defaultdict
from pathlib import Path

import zrm_single_freq as z

PAT = re.compile(rb"([a-z']{0,8}) \t((?:[\xe4-\xe9][\x80-\xbf]{2})+).{1,16}?c=(\d+) d=([\d.]+) t=(\d+)", re.S)
MANUAL_ONE = set("啊不次的而非个和出及可了没你哦片去人四他是着我小一在")


def load_userdb(pattern):
    rec = {}
    for path in sorted(glob.glob(pattern)):
        data = Path(path).read_bytes()
        for m in PAT.finditer(data):
            code = m.group(1).decode("ascii")
            text = m.group(2).decode("utf-8")
            c = int(m.group(3))
            k = (code, text)
            if c > rec.get(k, 0):
                rec[k] = c
    return rec


def map_reading(code, ch, char_codes, main_code):
    if len(ch) != 1:
        return None
    c2 = code[:2]
    if len(c2) == 2 and c2 in char_codes.get(ch, set()):
        return c2
    if len(code) == 1 and ch in MANUAL_ONE:
        return main_code.get(ch)
    return None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dict", default=str(Path(__file__).parent / "rime" / "zrm-rime.dict.yaml"))
    ap.add_argument("--freq", default="zrm_v3_reading_freq.tsv")
    ap.add_argument("--userdb", default="udb_*")
    ap.add_argument("--boost", type=int, default=4000)
    ap.add_argument("--out", default="zrm_v3_calibrated")
    args = ap.parse_args()

    char_codes, code_weight = z.load_readings(args.dict)
    word_codes, main_code = z.load_word_readings(args.dict)
    rec = load_userdb(args.userdb)
    real = Counter()
    inputs = defaultdict(Counter)
    for (code, text), c in rec.items():
        if len(text) == 1:
            r = map_reading(code, text, char_codes, main_code)
            if r:
                real[(text, r)] += c
                inputs[(text, r)][code] += c

    old_max = defaultdict(int)
    with open(args.dict, encoding="utf-8") as f:
        for line in f:
            p = line.rstrip("\n").split("\t")
            if len(p) >= 3 and len(p[0]) == 1 and len(p[1]) >= 2:
                try:
                    w = int(p[2])
                except ValueError:
                    continue
                k = (p[0], p[1][:2])
                if w > old_max[k]:
                    old_max[k] = w

    with open(args.freq, encoding="utf-8") as f:
        next(f)
        v3 = {}
        for line in f:
            p = line.rstrip("\n").split("\t")
            if len(p) >= 8:
                v3[(p[0], p[1])] = (int(p[4]), int(p[5]) + int(p[7]), int(p[2]))

    with open(args.out + "_userdb_freq.tsv", "w", encoding="utf-8") as f:
        f.write("char\tcode2\treal_count\tinput_codes\n")
        for (ch, code), c in real.most_common():
            codes = " ".join(f"{k}:{v}" for k, v in inputs[(ch, code)].most_common(3))
            f.write(f"{ch}\t{code}\t{c}\t{codes}\n")

    rows = []
    for k, (old, base, st) in v3.items():
        final = old if old in z.MANUAL_WEIGHTS else base + real.get(k, 0) * args.boost
        rows.append((k, old, base, real.get(k, 0), final))
    with open(args.out + "_reading_freq.tsv", "w", encoding="utf-8") as f:
        f.write("char\tcode\told_weight\tbase_weight\treal_count\tfinal_weight\n")
        for k, old, base, rc, final in sorted(rows, key=lambda x: -x[4]):
            f.write(f"{k[0]}\t{k[1]}\t{old}\t{base}\t{rc}\t{final}\n")

    changed = 0
    with open(args.out + "_weight_patch.tsv", "w", encoding="utf-8") as f:
        f.write("char\tcode2\told_weight\tnew_weight\treal_count\n")
        for k, old, base, rc, final in sorted(rows, key=lambda x: (x[0][1], x[0][0])):
            if final != old_max.get(k, 0) and final != old:
                f.write(f"{k[0]}\t{k[1]}\t{old_max.get(k, 0)}\t{final}\t{rc}\n")
                changed += 1

    print("userdb records", len(rec), "mapped single readings", len(real), "real single hits", sum(real.values()))
    print("top real", real.most_common(25))
    print("patch rows", changed)
    print("wrote", args.out)


if __name__ == "__main__":
    main()
