import argparse
import concurrent.futures
import json
import math
import os
import re
import sys
import time
import urllib.request
from collections import Counter, defaultdict
from pathlib import Path

HAN = re.compile(r"[\u3400-\u9fff]+")
TAG = re.compile(r"^([\u3400-\u9fff])=([a-zv]+)$")
MAX_WORD = 20
MANUAL_WEIGHTS = {9000000, 12345678, 19260817}
SHENGMU = {"zh": "v", "ch": "i", "sh": "u"}
YUNMU = {
    "a": "a", "ia": "w", "ua": "w", "o": "o", "uo": "o", "e": "e", "ie": "x",
    "i": "i", "u": "u", "v": "v", "ui": "v", "ue": "t", "ve": "t", "uan": "r",
    "un": "p", "vn": "p", "uai": "y", "ing": "y", "iong": "s", "ong": "s",
    "iang": "d", "uang": "d", "en": "f", "eng": "g", "ang": "h", "an": "j",
    "ao": "k", "ai": "l", "ei": "z", "iao": "c", "ou": "b", "in": "n", "ian": "m",
}
ZERO_ONE = {"a": "aa", "o": "oo", "e": "ee", "ang": "ah", "eng": "eg"}
LLM_PROMPT = """把下面的中文按「输入法实际输入单位」切分，用 / 分隔。
规则：
1. 只有用户会作为一个整体输入的固定词才合为一段，如 今天、学校、朋友、人工智能、中华人民共和国。
2. 助词、介词、代词、副词、量词单字必须独立成段，如 我/把/门/关上/以后、买/了/一/本/书、你/不用/太/着急。
3. 临时组合不要合并，如 见/朋友、这个/事情、很/容易、买了 应作 买/了。
4. 多音字单字必须标出本句读音，写作 字=拼音，如 的=de、第=di、给=ji、重=zhong、重=chong、区=ou；非多音字不必标。
5. 每行与输入一一对应，以 1. 2. 3. 编号开头，只输出切分结果，不附加任何解释。
文本：
"""


def pinyin_to_code(py):
    py = py.lower().strip().replace("ü", "v")
    if not py:
        return ""
    if py in ZERO_ONE:
        return ZERO_ONE[py]
    if py in ("ai", "an", "ao", "ei", "en", "er", "ou"):
        return py
    sm = ""
    for k in ("zh", "ch", "sh"):
        if py.startswith(k):
            sm = SHENGMU[k]
            py = py[len(k):]
            break
    if not sm:
        if py and py[0] in "bpmfdtnlgkhjqxrzcsyw":
            sm = py[0]
            py = py[1:]
        elif py:
            sm = py[0]
    return sm + YUNMU.get(py, py)


def load_readings(path):
    char_codes = defaultdict(set)
    code_weight = {}
    with open(path, encoding="utf-8") as f:
        for line in f:
            if not line or line[0] in "#-.":
                continue
            p = line.rstrip("\n").split("\t")
            if len(p) < 3 or len(p[0]) != 1 or len(p[1]) < 2 or not HAN.fullmatch(p[0]):
                continue
            ch, code = p[0], p[1][:2]
            try:
                w = int(p[2])
            except ValueError:
                continue
            char_codes[ch].add(code)
            if (ch, code) not in code_weight or w > code_weight[(ch, code)]:
                code_weight[(ch, code)] = w
    return char_codes, code_weight


def load_word_readings(path):
    word_codes = defaultdict(list)
    char_weight = defaultdict(Counter)
    with open(path, encoding="utf-8") as f:
        for line in f:
            if not line or line[0] in "#-.":
                continue
            p = line.rstrip("\n").split("\t")
            if len(p) < 3 or not HAN.fullmatch(p[0]):
                continue
            text, code = p[0], p[1]
            if len(code) < 2 * len(text):
                continue
            try:
                w = int(p[2])
            except ValueError:
                continue
            codes = tuple(code[2 * i:2 * i + 2] for i in range(len(text)))
            word_codes[text].append((codes, w))
            if len(text) == 1:
                char_weight[text][codes[0]] += max(w, 1)
    main_code = {ch: c.most_common(1)[0][0] for ch, c in char_weight.items()}
    return word_codes, main_code


def load_reading_prior(path):
    score = defaultdict(lambda: defaultdict(float))
    with open(path, encoding="utf-8") as f:
        for line in f:
            if not line or line[0] in "#-.":
                continue
            p = line.rstrip("\n").split("\t")
            if len(p) < 3 or len(p[0]) < 2 or not HAN.fullmatch(p[0]):
                continue
            text, code = p[0], p[1]
            if len(code) < 2 * len(text):
                continue
            try:
                w = int(p[2])
            except ValueError:
                continue
            lw = math.log1p(max(w, 0))
            for i, ch in enumerate(text):
                score[ch][code[2 * i:2 * i + 2]] += lw
    raw = {(ch, c): v for ch, d in score.items() for c, v in d.items()}
    mx = max(raw.values()) if raw else 1.0
    return {k: v / mx for k, v in raw.items()}


def load_dict(path, min_weight=0, max_len=MAX_WORD):
    by_first = defaultdict(dict)
    by_last = defaultdict(dict)
    singles = {}
    with open(path, encoding="utf-8") as f:
        for line in f:
            if not line or line[0] in "#-.":
                continue
            p = line.rstrip("\n").split("\t")
            if len(p) < 3:
                continue
            text, raw = p[0], p[2]
            if not HAN.fullmatch(text) or len(text) > max_len:
                continue
            try:
                w = int(raw)
            except ValueError:
                continue
            if len(text) == 1:
                if text not in singles or w > singles[text]:
                    singles[text] = w
            elif w >= min_weight:
                if w > by_first[text[0]].get(text, -1):
                    by_first[text[0]][text] = w
                    by_last[text[-1]][text] = w
    return by_first, by_last, singles


def fmm(s, by_first):
    out = []
    i = 0
    n = len(s)
    while i < n:
        bucket = by_first.get(s[i])
        hit = None
        if bucket:
            for j in range(min(n, i + MAX_WORD), i, -1):
                w = bucket.get(s[i:j])
                if w is not None:
                    hit = (s[i:j], w)
                    break
        if hit:
            out.append(hit)
            i += len(hit[0])
        else:
            out.append((s[i], 0))
            i += 1
    return out


def bmm(s, by_last):
    out = []
    i = len(s)
    while i > 0:
        bucket = by_last.get(s[i - 1])
        hit = None
        if bucket:
            for j in range(max(0, i - MAX_WORD), i - 1):
                w = bucket.get(s[j:i])
                if w is not None:
                    hit = (s[j:i], w)
                    break
        if hit:
            out.append(hit)
            i -= len(hit[0])
        else:
            out.append((s[i - 1], 0))
            i -= 1
    out.reverse()
    return out


def score(tokens):
    return sum(math.log1p(w) for _, w in tokens if w > 0)


def rule_segment(s, by_first, by_last):
    a = fmm(s, by_first)
    b = bmm(s, by_last)
    ta = [t for t, _ in a]
    tb = [t for t, _ in b]
    if ta == tb:
        return a, False
    if len(ta) != len(tb):
        return (a if len(ta) < len(tb) else b), True
    return (a if score(a) >= score(b) else b), True


def load_all_words(path):
    words = set()
    with open(path, encoding="utf-8") as f:
        for line in f:
            if not line or line[0] in "#-.":
                continue
            p = line.rstrip("\n").split("\t")
            if len(p) >= 3 and len(p[0]) >= 2 and HAN.fullmatch(p[0]):
                words.add(p[0])
    return words


def llm_segment(chunks, by_first, by_last, char_codes=None, batch=20, all_words=None):
    base = os.environ.get("ZRM_LLM_BASE", "").rstrip("/")
    key = os.environ.get("ZRM_LLM_KEY", "")
    model = os.environ.get("ZRM_LLM_MODEL", "")
    if not base or not model:
        raise RuntimeError("set ZRM_LLM_BASE, ZRM_LLM_MODEL, ZRM_LLM_KEY")
    unique = list(dict.fromkeys(chunks))
    groups = [unique[start:start + batch] for start in range(0, len(unique), batch)]

    def fetch(group):
        body = json.dumps({
            "model": model,
            "temperature": 0,
            "messages": [{"role": "user", "content": LLM_PROMPT + "\n".join(f"{i+1}. {c}" for i, c in enumerate(group))}],
        }).encode("utf-8")
        req = urllib.request.Request(
            base + "/chat/completions",
            data=body,
            headers={"Content-Type": "application/json", "Authorization": "Bearer " + key},
        )
        for attempt in range(3):
            try:
                with urllib.request.urlopen(req, timeout=120) as resp:
                    data = json.loads(resp.read().decode("utf-8"))
                return group, data["choices"][0]["message"]["content"]
            except Exception:
                if attempt == 2:
                    raise
                time.sleep(1 + attempt)

    def parse(group, content):
        lines = [ln.strip() for ln in content.splitlines() if ln.strip()]
        mapped = {}
        for ln in lines:
            m = re.match(r"^\s*(\d+)[.、)]\s*(.*)$", ln)
            if m:
                idx = int(m.group(1)) - 1
                if 0 <= idx < len(group):
                    mapped[idx] = m.group(2).strip()
        if len(mapped) < len(group) * 0.8:
            mapped = {i: ln for i, ln in enumerate(lines)}
        out = {}
        for i, c in enumerate(group):
            line = mapped.get(i, "")
            raw_toks = [x for t in line.split("/") for x in ([t] if TAG.match(t) else HAN.findall(t))]
            plain = []
            bad = False
            for t in raw_toks:
                m = TAG.match(t)
                if m:
                    ch, py = m.group(1), m.group(2)
                    plain.append(ch)
                    if char_codes is not None and pinyin_to_code(py) not in char_codes.get(ch, set()):
                        bad = True
                else:
                    plain.append(t)
                    if len(t) > 1:
                        if all_words is not None:
                            if t not in all_words:
                                bad = True
                        elif t not in by_first.get(t[0], {}):
                            bad = True
            if bad or "".join(plain) != "".join(HAN.findall(c)):
                out[c] = None
            else:
                out[c] = raw_toks
        return out

    result = {}
    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as pool:
        for group, content in pool.map(fetch, groups):
            result.update(parse(group, content))
    fails = [c for c, v in result.items() if v is None]
    if fails:
        print("llm_segment retry", len(fails), "of", len(unique), flush=True)
        with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool:
            for group, content in pool.map(fetch, [fails[i:i + 5] for i in range(0, len(fails), 5)]):
                result.update(parse(group, content))
    return result


def collect_tokens(text):
    chunks = []
    for line in text.splitlines():
        chunks.extend(HAN.findall(line))
    return chunks


def analyze(chunks, by_first, by_last, llm=False, ambiguities=None, limit_ambig=20000, char_codes=None, main_code=None, all_words=None):
    standalone = Counter()
    between = Counter()
    in_word = Counter()
    by_code = Counter()
    by_code_between = Counter()
    reading_errors = []
    reading_fallback = 0
    llm_ok = 0
    llm_fail = 0
    rule_ambig = 0
    llm_map = llm_segment(chunks, by_first, by_last, char_codes, all_words=all_words) if llm else {}
    for chunk in chunks:
        toks = llm_map.get(chunk)
        if llm:
            if toks is None:
                llm_fail += 1
                toks = [t for t, _ in rule_segment(chunk, by_first, by_last)[0]]
            else:
                llm_ok += 1
        else:
            r, ambig = rule_segment(chunk, by_first, by_last)
            toks = [t for t, _ in r]
            if ambig:
                rule_ambig += 1
                if ambiguities is not None and len(ambiguities) < limit_ambig:
                    ambiguities.append({"text": chunk, "fmm": [t for t, _ in fmm(chunk, by_first)], "bmm": [t for t, _ in bmm(chunk, by_last)]})
        pair = []
        for t in toks:
            m = TAG.match(t)
            pair.append((m.group(1), m.group(2)) if m else (t, None))
        for i, (tok, py) in enumerate(pair):
            if len(tok) == 1:
                standalone[tok] += 1
                bc = i > 0 and i + 1 < len(pair) and len(pair[i - 1][0]) >= 2 and len(pair[i + 1][0]) >= 2
                if bc:
                    between[tok] += 1
                if py:
                    code = pinyin_to_code(py)
                    if char_codes is not None and code not in char_codes.get(tok, set()):
                        reading_errors.append((tok, py, code))
                    else:
                        by_code[(tok, code)] += 1
                        if bc:
                            by_code_between[(tok, code)] += 1
                elif main_code and tok in main_code:
                    code = main_code[tok]
                    by_code[(tok, code)] += 1
                    reading_fallback += 1
                    if bc:
                        by_code_between[(tok, code)] += 1
            else:
                for ch in tok:
                    in_word[ch] += 1
    return {
        "standalone": standalone,
        "between": between,
        "in_word": in_word,
        "by_code": by_code,
        "by_code_between": by_code_between,
        "reading_errors": reading_errors,
        "reading_fallback": reading_fallback,
        "total_han": sum(len(c) for c in chunks),
        "total_standalone": sum(standalone.values()),
        "total_between": sum(between.values()),
        "total_sent": len(chunks),
        "llm_ok": llm_ok,
        "llm_fail": llm_fail,
        "rule_ambig": rule_ambig,
    }


def collect_tagged(text):
    out = []
    for line in text.splitlines():
        line = line.strip()
        if not line:
            continue
        toks = []
        for t in line.split("/"):
            t = t.strip()
            if TAG.match(t):
                toks.append(t)
            elif HAN.fullmatch(t):
                toks.append(t)
        if toks:
            out.append(toks)
    return out


def analyze_tagged(token_lists, char_codes=None, main_code=None):
    standalone = Counter()
    between = Counter()
    in_word = Counter()
    by_code = Counter()
    by_code_between = Counter()
    reading_errors = []
    reading_fallback = 0
    for toks in token_lists:
        pair = []
        for t in toks:
            m = TAG.match(t)
            pair.append((m.group(1), m.group(2)) if m else (t, None))
        for i, (tok, py) in enumerate(pair):
            if len(tok) == 1:
                standalone[tok] += 1
                bc = i > 0 and i + 1 < len(pair) and len(pair[i - 1][0]) >= 2 and len(pair[i + 1][0]) >= 2
                if bc:
                    between[tok] += 1
                if py:
                    code = pinyin_to_code(py)
                    if char_codes is not None and code not in char_codes.get(tok, set()):
                        reading_errors.append((tok, py, code))
                    else:
                        by_code[(tok, code)] += 1
                        if bc:
                            by_code_between[(tok, code)] += 1
                elif main_code and tok in main_code:
                    code = main_code[tok]
                    by_code[(tok, code)] += 1
                    reading_fallback += 1
                    if bc:
                        by_code_between[(tok, code)] += 1
            else:
                for ch in tok:
                    in_word[ch] += 1
    return {
        "standalone": standalone,
        "between": between,
        "in_word": in_word,
        "by_code": by_code,
        "by_code_between": by_code_between,
        "reading_errors": reading_errors,
        "reading_fallback": reading_fallback,
        "total_han": sum(len(t) for toks in token_lists for t in toks),
        "total_standalone": sum(standalone.values()),
        "total_between": sum(between.values()),
        "total_sent": len(token_lists),
        "llm_ok": 0,
        "llm_fail": 0,
        "rule_ambig": 0,
    }


def write_report(res, singles, out_prefix, scale):
    factor = scale / res["total_standalone"] if res["total_standalone"] else 0
    rows = set(res["standalone"]) | set(res["between"]) | set(res["in_word"]) | set(singles)
    with open(out_prefix + "_single_freq.tsv", "w", encoding="utf-8") as f:
        f.write("char\tstandalone\tbetween_two_words\tin_word\tindep_ratio\tsuggest_weight\told_weight\n")
        for ch in sorted(rows, key=lambda c: (-res["standalone"][c], -res["between"][c], c)):
            st = res["standalone"][ch]
            bt = res["between"][ch]
            iw = res["in_word"][ch]
            ratio = st / (st + iw) if st + iw else 0.0
            old = singles.get(ch, 0)
            new = old if old in MANUAL_WEIGHTS else int(round(st * factor))
            f.write(f"{ch}\t{st}\t{bt}\t{iw}\t{ratio:.4f}\t{new}\t{old}\n")
    print("chunks", res["total_sent"], "han", res["total_han"])
    print("standalone", res["total_standalone"], "between_two_words", res["total_between"])
    print("distinct standalone", len(res["standalone"]), "distinct between", len(res["between"]))
    if res["llm_ok"] or res["llm_fail"]:
        print("llm_ok", res["llm_ok"], "llm_fallback", res["llm_fail"])
    if res["rule_ambig"]:
        print("rule_ambiguous", res["rule_ambig"])
    print("top standalone", res["standalone"].most_common(30))
    print("top between", res["between"].most_common(30))
    print("wrote", out_prefix + "_single_freq.tsv")


def write_reading_report(res, code_weight, out_prefix, scale, prior_norm=None, prior_ratio=0.01):
    tagged_total = sum(res["by_code"].values())
    factor = scale / tagged_total if tagged_total else 0
    prior_scale = scale * prior_ratio
    rows = set(res["by_code"]) | set(prior_norm or {})
    def total_weight(k):
        old = code_weight.get(k, 0)
        if old in MANUAL_WEIGHTS:
            return old
        st = res["by_code"].get(k, 0)
        share = prior_norm.get(k, 0.0) if prior_norm else 0.0
        return int(round(st * factor)) + int(round(prior_scale * share))
    with open(out_prefix + "_reading_freq.tsv", "w", encoding="utf-8") as f:
        f.write("char\tcode\tstandalone\tbetween_two_words\told_code_weight\tsuggest_weight\tprior_share\tsmooth_weight\n")
        for k in sorted(rows, key=lambda x: (-total_weight(x), x)):
            ch, code = k
            st = res["by_code"].get(k, 0)
            bt = res["by_code_between"].get(k, 0)
            old = code_weight.get(k, 0)
            new = old if old in MANUAL_WEIGHTS else int(round(st * factor))
            share = prior_norm.get(k, 0.0) if prior_norm else 0.0
            smooth = old if old in MANUAL_WEIGHTS else int(round(prior_scale * share))
            f.write(f"{ch}\t{code}\t{st}\t{bt}\t{old}\t{new}\t{share:.5f}\t{smooth}\n")
    print("distinct readings", len(res["by_code"]), "total reading entries", len(rows))
    print("reading_errors", len(res["reading_errors"]), res["reading_errors"][:20])
    print("reading_fallback", res.get("reading_fallback", 0))
    print("top readings", res["by_code"].most_common(30))
    print("wrote", out_prefix + "_reading_freq.tsv")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dict", default=str(Path(__file__).parent / "rime" / "zrm-rime.dict.yaml"))
    ap.add_argument("--corpus")
    ap.add_argument("--out", default="zrm_single_freq")
    ap.add_argument("--scale", type=int, default=50000000)
    ap.add_argument("--prior-ratio", type=float, default=0.01)
    ap.add_argument("--min-weight", type=int, default=3000)
    ap.add_argument("--max-len", type=int, default=4)
    ap.add_argument("--llm", action="store_true")
    ap.add_argument("--tagged", action="store_true")
    ap.add_argument("--ambiguous", action="store_true")
    ap.add_argument("--sample", action="store_true")
    args = ap.parse_args()

    by_first, by_last, singles = load_dict(args.dict, args.min_weight, args.max_len)
    print("dict words", sum(len(v) for v in by_first.values()), "singles", len(singles))

    if args.sample:
        text = "\n".join([
            "我今天去学校见朋友，顺便买了一本书。",
            "这个事情很容易办，你不用太着急。",
            "他把门关上以后，屋里一下子安静下来。",
            "今天是星期三，天气不错，我们出去走走吧。",
            "公司已经决定扩大业务范围，同时降低运营成本。",
            "她喜欢喝茶，不喜欢喝咖啡，所以每次都点绿茶。",
            "这件事说起来简单，做起来却没那么容易。",
            "孩子在公园里玩得很开心，大人在旁边聊天。",
        ])
    elif args.corpus:
        text = Path(args.corpus).read_text(encoding="utf-8")
    else:
        text = sys.stdin.read()

    ambiguities = [] if args.ambiguous else None
    char_codes, code_weight = load_readings(args.dict)
    word_codes, main_code = load_word_readings(args.dict)
    if args.tagged:
        res = analyze_tagged(collect_tagged(text), char_codes, main_code)
    else:
        res = analyze(collect_tokens(text), by_first, by_last, args.llm, ambiguities, char_codes=char_codes,
                      main_code=main_code, all_words=load_all_words(args.dict) if args.llm else None)
    prior_norm = load_reading_prior(args.dict)
    write_report(res, singles, args.out, args.scale)
    write_reading_report(res, code_weight, args.out, args.scale, prior_norm, args.prior_ratio)
    if args.ambiguous and ambiguities:
        with open(args.out + "_ambiguous.jsonl", "w", encoding="utf-8") as f:
            for item in ambiguities:
                f.write(json.dumps(item, ensure_ascii=False) + "\n")
        print("ambiguous", len(ambiguities), "wrote", args.out + "_ambiguous.jsonl")


if __name__ == "__main__":
    main()
