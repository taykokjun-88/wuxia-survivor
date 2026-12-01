"""把 assets 下贴图的导入模式改为有损 WebP（压缩 pck 体积）。
用法: python3 tools/lossy_textures.py [质量0-1=0.85]   （改完需 godot --headless --import）

新放进来的图，Godot 默认按无损导入（JPG 转无损反而会膨胀好几倍），接完新美术记得跑一次。"""
import fnmatch, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
q = sys.argv[1] if len(sys.argv) > 1 else "0.85"
# 保持无损（有损会掉色 / 发糊）：小图标、细线条的界面图。路径相对仓库根目录
KEEP_LOSSLESS = (
    "assets/fonts/*", "assets/source/*", "assets/sprites/source/*",
    "assets/icons/*",                  # 招式 / 心法 / 天赋 / 装备图标
    "assets/ui/login/*",               # 登录页按钮、输入框（1 像素描边）
    "assets/ui/talent/*",              # 天赋页 64×64 小件
    "assets/ui/skin/*/card_frame.png",  # 天赋页细花边框
)
n = 0
for p in sorted((ROOT / "assets").rglob("*.import")):
    rel = p.relative_to(ROOT).as_posix()[:-len(".import")]
    if any(fnmatch.fnmatch(rel, k) for k in KEEP_LOSSLESS):
        continue
    t = p.read_bytes().decode("utf-8")
    if 'importer="texture"' not in t:
        continue
    t2 = re.sub(r"compress/mode=\d", "compress/mode=1", t)
    t2 = re.sub(r"compress/lossy_quality=[\d.]+", "compress/lossy_quality=" + q, t2)
    if t2 != t:
        p.write_bytes(t2.encode("utf-8"))      # 按字节写回，不改换行符
        n += 1
print("改了", n, "个")
