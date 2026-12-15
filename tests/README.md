# zrm2000 mira 自动测试

用 [rimeinn/mira](https://github.com/rimeinn/mira) 在 Rime 引擎层（schema / Lua / 词表）跑回归。

## 运行（WSL / Linux）

1. 下载 mira（wsl 或 Linux 上，选 librime 1.13.1 + Lua 5.4 版）：

```bash
curl -fsSL -o ~/bin/mira-rime1.13.1-lua5.4 \
  https://github.com/rimeinn/mira/releases/download/latest/mira-rime1.13.1-lua5.4
chmod +x ~/bin/mira-rime1.13.1-lua5.4
```

2. 在仓库根目录：

```bash
MIRA=~/bin/mira-rime1.13.1-lua5.4 bash tests/run-tests.sh
```

也可用 `MIRA_CACHE=...` 指定缓存目录（默认 `tests/.cache`）。

## 文件

- `zrm2000.test.yaml` —— 完整词典方案的回归（26 个一级简码 + 形码/整句冒烟）
- `zrm2000_lite.test.yaml` —— 精简词典方案的同款回归
- `fixture/default.yaml` —— 测试夹具用最小 `default.yaml`（schema_list + recognizer）。发布 dist 里没有 default.yaml（只有 default.custom.yaml）；mira 需要它在 source_dir 里，所以 runner 会把夹具拼进临时目录。

## 注意

- mira 测试只覆盖 Rime 引擎层。TSF 菜单、自动更新、安装器等仍要手工/其他脚本验证。
- 一批 tests 共享一个 userdb，可能有顺序副作用；需要调频记忆的用例请单独 deploy 或用 patch 隔离。
- 不要提交 `tests/.cache`。
