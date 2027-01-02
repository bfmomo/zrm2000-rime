import argparse
import concurrent.futures
import json
import os
import random
import re
import time
import urllib.request
from pathlib import Path

HAN = re.compile(r"[\u3400-\u9fff]")

SCENES = [
    ("日常聊天", ["吃饭", "天气", "通勤", "购物", "家务", "逛街", "做饭", "点外卖", "快递", "修东西", "约饭", "散步", "宠物", "孩子", "邻居"]),
    ("日常聊天", ["起床", "睡觉", "熬夜", "喝水", "看病", "买药", "理发", "洗衣服", "打扫", "丢东西", "找钥匙", "充电", "手机", "网络"]),
    ("社交沟通", ["打招呼", "道谢", "道歉", "商量", "拒绝", "催促", "解释", "抱怨", "夸奖", "安慰", "邀请", "告别", "闲聊", "群聊"]),
    ("情感表达", ["开心", "难过", "生气", "担心", "喜欢", "讨厌", "紧张", "放松", "后悔", "期待", "感动", "累", "烦", "无聊"]),
    ("工作事务", ["开会", "汇报", "加班", "请假", "排期", "对接", "客户", "合同", "报价", "审批", "邮件", "群消息", "交接", "复盘"]),
    ("工作事务", ["老板", "同事", "部门", "项目", "进度", "需求", "测试", "上线", "故障", "预算", "面试", "入职", "离职", "培训"]),
    ("学习场景", ["上课", "作业", "考试", "复习", "背书", "论文", "查资料", "笔记", "老师", "同学", "图书馆", "报名", "成绩"]),
    ("家庭生活", ["父母", "伴侣", "兄弟姐妹", "婆媳", "亲戚", "生日", "过节", "团圆", "搬家", "装修", "买房", "租车", "存钱"]),
    ("餐饮", ["早餐", "午餐", "晚餐", "咖啡", "奶茶", "火锅", "烧烤", "面馆", "点菜", "买单", "打包", "口味", "辣", "甜"]),
    ("出行", ["地铁", "公交", "打车", "高铁", "飞机", "酒店", "导航", "堵车", "迟到", "换乘", "行李", "景区", "门票", "地图"]),
    ("健康", ["感冒", "发烧", "体检", "运动", "跑步", "健身", "饮食", "睡眠", "牙疼", "医院", "挂号", "药", "过敏", "休息"]),
    ("数码科技", ["手机", "电脑", "软件", "系统", "更新", "备份", "密码", "相册", "微信", "群", "文件", "打印", "扫码", "充电"]),
    ("编程技术", ["代码", "接口", "数据库", "服务器", "部署", "报错", "调试", "版本", "提交", "日志", "缓存", "性能", "脚本", "测试"]),
    ("网络用语", ["点赞", "转发", "评论", "热搜", "直播", "短视频", "购物车", "下单", "退款", "好评", "差评", "抢购", "弹幕"]),
    ("娱乐休闲", ["电影", "电视剧", "综艺", "音乐", "唱歌", "游戏", "读书", "画画", "拍照", "旅行", "露营", "钓鱼", "下棋", "逛街"]),
    ("体育", ["足球", "篮球", "羽毛球", "游泳", "比赛", "比分", "训练", "教练", "队员", "冠军", "输了", "赢了", "加油"]),
    ("财经", ["工资", "奖金", "房租", "水电", "转账", "发票", "报销", "理财", "存款", "贷款", "价格", "打折", "便宜", "贵"]),
    ("政务办事", ["身份证", "户口", "社保", "公积金", "医保", "驾照", "排队", "窗口", "表格", "盖章", "证明", "预约", "材料"]),
    ("书面叙述", ["最近", "因此", "然而", "虽然", "但是", "如果", "而且", "关于", "通过", "根据", "以及", "同时", "另外", "之后"]),
    ("新闻资讯", ["报道", "发布", "宣布", "表示", "回应", "调查", "发展", "增长", "下降", "影响", "政策", "市场", "企业", "城市"]),
    ("多音字场景", ["重庆", "银行", "音乐", "重量", "重复", "还是", "还给", "了解", "长大", "长短", "行走", "行业", "朝阳", "朝代", "藏书", "宝藏", "参加", "参差", "区分", "姓区", "快乐", "乐曲", "出血", "血液", "供给", "给予", "单于", "姓单", "仇人", "姓仇", "斗争", "抽烟"]),
    ("多音字独立", ["重", "行", "乐", "长", "还", "给", "了", "得", "的", "地", "着", "朝", "藏", "单", "解", "血", "差", "参", "朴", "仇", "区", "会", "和", "为", "少", "数", "干", "发", "觉", "教", "角", "色", "露", "薄", "削", "宿", "塞", "屏", "称", "禁", "尽", "便", "更", "只", "转", "卷", "落", "载", "攒", "调", "磨", "缝", "划", "剥", "圈", "兴", "盛", "传", "横", "倒", "漂", "泡", "背", "奔", "藏", "弹", "焊接"]),
]

STYLES = [
    "口语化短句，像微信聊天或当面说话，不要书面腔",
    "自然陈述句，带一点语气词和口语搭配",
    "一问一答或带指令的短句，像真实打字输入",
    "略带情绪的日常表达，句子长短交替",
    "平实的叙述或说明，避免堆砌成语",
]

PROMPT = """请生成 {n} 句自然、互不重复的中文句子，用于模拟真实输入法打字内容。
场景：{scene}；可用主题：{topics}。
风格：{style}。
要求：
1. 每句 8 到 28 个汉字，像真人随手打出来的，不要列表、不要编号、不要引号、不要解释。
2. 尽量使用不同的常用单字和搭配，避免每句都以同一个词开头。
3. 不要出现英文字母、数字、表情符号和生僻古文。
4. 一句一行，只输出句子本身。
"""


def api_chat(prompt, max_tokens=3000):
    base = os.environ.get("ZRM_LLM_BASE", "https://api.deepseek.com").rstrip("/")
    key = os.environ.get("ZRM_LLM_KEY", "")
    model = os.environ.get("ZRM_LLM_MODEL", "deepseek-chat")
    body = json.dumps({
        "model": model,
        "temperature": 0.95,
        "max_tokens": max_tokens,
        "messages": [{"role": "user", "content": prompt}],
    }).encode("utf-8")
    req = urllib.request.Request(
        base + "/chat/completions",
        data=body,
        headers={"Content-Type": "application/json", "Authorization": "Bearer " + key},
    )
    for attempt in range(3):
        try:
            with urllib.request.urlopen(req, timeout=180) as resp:
                data = json.loads(resp.read().decode("utf-8"))
            return data["choices"][0]["message"]["content"], data.get("usage", {})
        except Exception:
            if attempt == 2:
                raise
            time.sleep(1 + attempt)


def clean(line):
    line = re.sub(r"^\s*\d+[.、)]\s*", "", line).strip().strip("\"'“”《》 ")
    if not 5 <= len(HAN.findall(line)) <= 45:
        return ""
    if re.search(r"[A-Za-z0-9]", line):
        return ""
    return line


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="zrm_llm_corpus.txt")
    ap.add_argument("--batches", type=int, default=40)
    ap.add_argument("--per-batch", type=int, default=40)
    ap.add_argument("--workers", type=int, default=6)
    ap.add_argument("--seed", type=int, default=20270102)
    args = ap.parse_args()

    rng = random.Random(args.seed)
    out = Path(args.out)
    seen = set()
    if out.exists():
        for line in out.read_text(encoding="utf-8").splitlines():
            seen.add(line.strip())
    weights = [4, 4, 4, 4, 4, 4, 3, 3, 2, 2, 2, 2, 2, 2, 2, 1, 1, 1, 2, 1, 2, 2]
    jobs = []
    for b in range(args.batches):
        idx = rng.choices(range(len(SCENES)), weights=weights, k=1)[0]
        scene, topics = SCENES[idx]
        topic_list = rng.sample(topics, min(6, len(topics)))
        style = rng.choice(STYLES)
        prompt = PROMPT.format(n=args.per_batch, scene=scene, topics="、".join(topic_list), style=style)
        jobs.append((scene, prompt))
    total_new = 0
    total_tokens = 0

    def run(job):
        scene, prompt = job
        content, usage = api_chat(prompt, max_tokens=args.per_batch * 60)
        return scene, content, usage.get("total_tokens", 0)

    with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as pool:
        futures = [pool.submit(run, job) for job in jobs]
        for b, fut in enumerate(futures):
            scene, content, tokens = fut.result()
            total_tokens += tokens
            fresh = []
            for ln in content.splitlines():
                s = clean(ln)
                if s and s not in seen:
                    seen.add(s)
                    fresh.append(s)
            with out.open("a", encoding="utf-8") as f:
                for s in fresh:
                    f.write(s + "\n")
            total_new += len(fresh)
            if (b + 1) % 20 == 0 or b + 1 == len(jobs):
                print(f"batch {b+1}/{len(jobs)} scene={scene} new={total_new} unique={len(seen)} tokens={total_tokens}", flush=True)
    print("done new", total_new, "unique", len(seen), "tokens", total_tokens)


if __name__ == "__main__":
    main()
