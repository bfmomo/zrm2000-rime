import argparse
from pathlib import Path

MANUAL_WEIGHTS = {9000000, 12345678, 19260817}


def load_weights(path):
    out = {}
    with open(path, encoding="utf-8") as f:
        header = next(f).rstrip("\n").split("\t")
        if "final_weight" in header:
            idx = header.index("final_weight")
            old_idx = header.index("old_weight")
        else:
            idx = None
        for line in f:
            p = line.rstrip("\n").split("\t")
            ch, code = p[0], p[1]
            try:
                old = int(p[old_idx])
                new = int(p[idx]) if idx is not None else int(p[5]) + int(p[7])
            except (ValueError, IndexError):
                continue
            out[(ch, code)] = old if old in MANUAL_WEIGHTS else new
    return out


def apply_dict(src, dst, weights):
    changed = 0
    kept = 0
    name = Path(dst).name.split(".")[0]
    in_head = True
    with open(src, encoding="utf-8") as fin, open(dst, "w", encoding="utf-8") as fout:
        for line in fin:
            if in_head:
                if line.startswith("..."):
                    in_head = False
                else:
                    line = line.replace("name: zrm-rime\n", "name: " + name + "\n", 1)
                fout.write(line)
                continue
            p = line.rstrip("\n").split("\t")
            if len(p) >= 3 and len(p[0]) == 1 and len(p[1]) >= 2:
                try:
                    old = int(p[2])
                except ValueError:
                    old = -1
                if old not in MANUAL_WEIGHTS:
                    key = (p[0], p[1][:2])
                    if key in weights:
                        p[2] = str(weights[key])
                        changed += 1
                        fout.write("\t".join(p) + "\n")
                        continue
            kept += 1
            fout.write(line)
    return changed, kept


def apply_schema(src, dst, schema_id, name, dictionary):
    text = Path(src).read_text(encoding="utf-8")
    text = text.replace("schema_id: zrm-rime\n", "schema_id: " + schema_id + "\n", 1)
    text = text.replace('name: "自然码Rime版（完整词典）"', 'name: "' + name + '"', 1)
    text = text.replace("dictionary: zrm-rime\n", "dictionary: " + dictionary + "\n", 1)
    text = text.replace("user_dict: zrm-rime.userdb", "user_dict: " + dictionary + ".userdb", 1)
    Path(dst).write_text(text, encoding="utf-8")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dict", default=str(Path(__file__).parent / "rime" / "zrm-rime.dict.yaml"))
    ap.add_argument("--schema", default=str(Path(__file__).parent / "rime" / "zrm-rime.schema.yaml"))
    ap.add_argument("--freq", required=True)
    ap.add_argument("--out", default=str(Path(__file__).parent / "rime" / "zrm-rime_pilot.dict.yaml"))
    args = ap.parse_args()

    weights = load_weights(args.freq)
    out = Path(args.out)
    name = out.name.split(".")[0]
    changed, kept = apply_dict(args.dict, out, weights)
    apply_schema(args.schema, out.with_name(name + ".schema.yaml"), name,
                 "自然码Rime版（独立单字权重重算）", name)
    custom = Path(args.dict).parent / ("default_" + name + ".custom.yaml")
    custom.write_text('patch:\n  schema_list:\n    - schema: ' + name + '\n    - schema: zrm-rime_lite\n    - schema: zrm-rime\n'
                      '  menu/page_size: 9\n  switcher/caption: "〔方案选单〕"\n', encoding="utf-8")
    print("reading weights", len(weights), "changed single entries", changed, "kept", kept)
    print("wrote", out)


if __name__ == "__main__":
    main()
