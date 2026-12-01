#!/usr/bin/env python3
"""音频版权与体积审计脚本（纳入 tools/run_all_tests.sh）。

检查 assets/bgm/ 与 assets/sfx/ 下的全部音频文件：
  1. 每个文件都必须在下方 MANIFEST 中登记来源与许可（未登记直接报错）；
  2. 存在 CC BY-NC（FORBIDDEN-NC）一律报错；
  3. 存在待确认商用授权的曲目（WARN-Commercial）默认给出告警；加 --strict（V1.0 出口门禁）时报错；
  4. 可加 --write-report 生成 docs/audio_audit_report.md
     （数量、体积、结论全部按扫描结果算出；BGM_PENDING 里的待确认事项会列进报告）。
"""
import argparse
import glob
import os
import pathlib
import sys
import wave

ROOT = pathlib.Path(__file__).resolve().parent.parent

# status: OK | WARN-Commercial | FORBIDDEN-NC
BGM_MANIFEST = {
    "login.ogg": ("Shane Ivers — Imperial China Cinematic", "CC BY 4.0", "OK", "保留，需署名"),
    "town.ogg": ("Kevin MacLeod — Guzheng City", "CC BY 4.0", "OK", "保留，需署名"),
    "black_wind.ogg": ("Kevin MacLeod — Asian Drums", "CC BY 4.0", "OK", "保留，需署名"),
    "guangming.ogg": ("PeriTune — Wuxia3", "CC BY 4.0", "WARN-Commercial", "老板确认换曲前保持告警；需署名；另见「待确认事项」"),
    "taohua.ogg": ("Kevin MacLeod — Eastern Thought", "CC BY 4.0", "OK", "保留，需署名"),
    "tongren.ogg": ("PeriTune — Wuxia2", "CC BY 4.0", "OK", "2018 年发布，CC BY 4.0 商用安全，需署名"),
    "yanmen.ogg": ("PeriTune — Wuxia", "CC BY 4.0", "OK", "2018 年发布，CC BY 4.0 商用安全，需署名"),
    "huashan.ogg": ("Shane Ivers — The Fall Of Heroes", "CC BY 4.0", "OK", "CC BY 4.0 商用安全，需署名"),
    "boss.ogg": ("Alexander Nakarada — Boss Fight", "CC BY 4.0", "OK", "保留，需署名"),
    "final_boss.ogg": ("Alexander Nakarada — The Great Battle", "CC BY 4.0", "OK", "已替换原 CC BY-SA 曲目，纯 CC BY 4.0 商用安全"),
}

# 已登记为可用、但还有事情没落实的曲目（只写进报告，不改变上面的状态和 --strict 结果）
BGM_PENDING = {
    "guangming.ogg": (
        "老板 2026-11-30 告知此曲已换，但仓库里的文件自 2026-11-22（提交 `9cd7489`）加入后没有改动过。"
        "许可记录也有出入：登记为 CC BY 4.0；11-22 查证记「若将来收费发售需对音频加密打包」，"
        "而 `export_presets.cfg` 三个导出预设均为 `encrypt_pck=false`。2026-12-01 未联网核对 PeriTune 官网条款。"
    ),
}

# Kenney RPG Audio (CC0): 仅剩这 6 个非 Gemini 音效，均为 CC0
KENNEY_CC0_SFX = {
    "card_pick_1.wav",
    "card_pick_2.wav",
    "footstep_1.wav",
    "footstep_2.wav",
    "footstep_3.wav",
    "footstep_4.wav",
}

# 项目原创程序合成音效（无第三方版权）
ORIGINAL_PROCEDURAL_SFX = {
    "pickup_heal.wav",
}

# 其余 116 个均为 Gemini SFX v2（2026-11-23 提交 a54026e 接入，双声道 44.1kHz WAV）
GEMINI_V2_PREFIXES = (
    "armor_break_", "bagua_bad_", "bagua_shift_", "bell_ring_",
    "bl_", "block_shield_", "block_staff_", "block_swing_",
    "boss_", "burst_", "card_pick", "chest_open", "dash_qg", "dugu_",
    "enemy_death_", "enemy_ranged", "fist_", "footstep", "gear_",
    "hit_blade_", "hit_crit_", "hit_fist_", "hit_sword_",
    "level_up", "lose_jingle", "palm_", "peach_petal_",
    "pickup_exp", "player_hurt_", "poison_dart_", "realm_ying",
    "sp_", "sw_", "ui_", "vuln_break_", "win_jingle", "xiao_note_",
)


def classify_sfx(fname: str, full_path: pathlib.Path):
    if fname in KENNEY_CC0_SFX:
        return ("Kenney — RPG Audio", "CC0", "OK", "免费商用，无需署名（已在致谢列出）")
    if fname in ORIGINAL_PROCEDURAL_SFX:
        return ("项目原创程序合成（五声玉磬）", "Original-CC0", "OK", "零版权风险")
    if fname.endswith(".wav"):
        with wave.open(str(full_path), "rb") as w:
            ch = w.getnchannels()
        if ch == 2 and any(fname.startswith(p) for p in GEMINI_V2_PREFIXES):
            return ("Google Gemini SFX v2（经 process_sfx_v2.py 处理）", "AI-Gemini", "OK", "致谢页与商店 AI 披露注明；待耳听验收")
    return None


def scan():
    bgm_rows, sfx_rows = [], []
    errors, warnings = [], []
    bgm_bytes = 0
    sfx_bytes = 0

    for p in sorted((ROOT / "assets" / "bgm").glob("*")):
        if p.suffix in (".import", ".json") or p.is_dir():
            continue
        sz = p.stat().st_size
        bgm_bytes += sz
        meta = BGM_MANIFEST.get(p.name)
        if not meta:
            errors.append(f"未登记 BGM: assets/bgm/{p.name}")
            bgm_rows.append((p.name, sz, "未知", "未知", "UNREGISTERED", "需补充来源与许可"))
        else:
            src, lic, st, note = meta
            if st == "FORBIDDEN-NC":
                errors.append(f"禁止的 NC BGM: assets/bgm/{p.name} ({src})")
            elif st == "WARN-Commercial":
                warnings.append(f"待处理商用风险 BGM: assets/bgm/{p.name} ({src} — {lic})")
            bgm_rows.append((p.name, sz, src, lic, st, note))

    for p in sorted((ROOT / "assets" / "sfx").glob("*")):
        if p.suffix in (".import", ".json") or p.is_dir():
            continue
        sz = p.stat().st_size
        sfx_bytes += sz
        meta = classify_sfx(p.name, p)
        if not meta:
            errors.append(f"未登记或未知来源 SFX: assets/sfx/{p.name}")
            sfx_rows.append((p.name, sz, "未知", "未知", "UNREGISTERED", "需核查来源并登记"))
        else:
            src, lic, st, note = meta
            if st == "FORBIDDEN-NC":
                errors.append(f"禁止的 NC SFX: assets/sfx/{p.name} ({src})")
            elif st == "WARN-Commercial":
                warnings.append(f"待处理 SFX: assets/sfx/{p.name} ({src})")
            sfx_rows.append((p.name, sz, src, lic, st, note))

    return bgm_rows, sfx_rows, bgm_bytes, sfx_bytes, errors, warnings


def _mb(n):
    return f"{n / 1024 / 1024:.2f} MB"


def _stereo_wav_count(sfx_rows):
    cnt = 0
    for r in sfx_rows:
        if r[0].endswith(".wav"):
            with wave.open(str(ROOT / "assets" / "sfx" / r[0]), "rb") as w:
                cnt += w.getnchannels() == 2
    return cnt


def write_report(bgm_rows, sfx_rows, bgm_bytes, sfx_bytes, errors, warnings):
    all_rows = bgm_rows + sfx_rows
    nc_cnt = sum(1 for r in all_rows if r[4] == "FORBIDDEN-NC")
    unreg_cnt = sum(1 for r in all_rows if r[4] == "UNREGISTERED")

    bgm_lic = {}
    for r in bgm_rows:
        bgm_lic[r[3]] = bgm_lic.get(r[3], 0) + 1
    bgm_risk = [r for r in bgm_rows if r[4] != "OK"]
    pending = [(r[0], BGM_PENDING[r[0]]) for r in bgm_rows if r[0] in BGM_PENDING]

    groups = {}  # (来源, 许可, 状态) -> [文件名]
    for r in sfx_rows:
        groups.setdefault((r[2], r[3], r[4]), []).append(r[0])
    ai_cnt = sum(1 for r in sfx_rows if r[3] == "AI-Gemini")

    lic_text = "、".join(f"{k} {v} 首" for k, v in sorted(bgm_lic.items()))
    risk_text = (
        "状态非 OK：" + "、".join(f"`{r[0]}`（{r[4]}）" for r in bgm_risk)
        if bgm_risk else "登记状态全部为 OK"
    )
    if pending:
        risk_text += f"；另有 **{len(pending)} 项待确认**（见第四节，`--strict` 通过不代表这些已落实）"
    src_text = "、".join(f"{src} {len(names)} 个（{lic}）" for (src, lic, _), names in sorted(groups.items(), key=lambda kv: -len(kv[1])))

    lines = [
        "# 音频版权与体积审计报告（C 线）",
        "",
        "> 由 `python3 tools/audit_audio.py --write-report` 自动生成，请勿手改；要改内容请改脚本里的清单。",
        "> 脚本只核对「文件是否登记、登记的许可状态」，不联网核对官网条款，也不试听。",
        "",
        "## 一、核心结论",
        f"- **BGM 共 {len(bgm_rows)} 首（{_mb(bgm_bytes)}）**：{lic_text}；{risk_text}。",
        f"- **SFX 共 {len(sfx_rows)} 个（{_mb(sfx_bytes)}）**：{src_text}。",
        f"- **门禁**：未登记文件 {unreg_cnt} 个、CC BY-NC 文件 {nc_cnt} 个、错误 {len(errors)} 条、告警 {len(warnings)} 条。",
        f"- **体积**：以上是仓库源文件大小（音效中双声道 WAV {_stereo_wav_count(sfx_rows)} 个）；导出包里实际占多少取决于 Godot 导入设置，以实际导出包为准。",
        "",
        f"## 二、BGM 逐首清单（{len(bgm_rows)} 首）",
        "| 文件 | 大小 | 来源 / 曲目 | 许可 | 状态 | 处理建议 |",
        "|---|---:|---|---|---|---|",
    ]
    for name, sz, src, lic, st, note in bgm_rows:
        lines.append(f"| `assets/bgm/{name}` | {_mb(sz)} | {src} | {lic} | **{st}** | {note} |")

    lines += [
        "",
        f"## 三、SFX 分类汇总（{len(sfx_rows)} 个）",
        "| 来源 | 数量 | 大小 | 许可 | 状态 | 文件 |",
        "|---|---:|---:|---|---|---|",
    ]
    sizes = {r[0]: r[1] for r in sfx_rows}
    for (src, lic, st), names in sorted(groups.items(), key=lambda kv: -len(kv[1])):
        files = "、".join(f"`{n}`" for n in names) if len(names) <= 10 else f"`{names[0]}` 等"
        lines.append(f"| {src} | {len(names)} | {_mb(sum(sizes[n] for n in names))} | {lic} | **{st}** | {files} |")

    lines += ["", "## 四、待确认事项与剩余动作"]
    todo = [f"`assets/bgm/{name}`：{text}" for name, text in pending]
    todo += [f"[错误] {e}" for e in errors]
    todo += [f"[告警] {w}" for w in warnings]
    if ai_cnt:
        todo.append(f"【老板】试听 {ai_cnt} 个 AI 生成音效，记下不满意的音效名（可按类型重做 / 调响度）。")
    todo.append("发版前跑 `python3 tools/audit_audio.py --strict`，确认 0 错误 0 告警。")
    lines += [f"{i}. {t}" for i, t in enumerate(todo, 1)]
    lines.append("")

    out = ROOT / "docs" / "audio_audit_report.md"
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))
    print(f"已写入 {out.relative_to(ROOT)}")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--strict", action="store_true", help="将商用风险告警也视为失败（V1.0 发布门禁）")
    ap.add_argument("--write-report", action="store_true", help="输出 docs/audio_audit_report.md")
    args = ap.parse_args()

    bgm_rows, sfx_rows, bgm_bytes, sfx_bytes, errors, warnings = scan()
    print(f"BGM: {len(bgm_rows)} 首 ({bgm_bytes / 1024 / 1024:.2f} MB) | SFX: {len(sfx_rows)} 个 ({sfx_bytes / 1024 / 1024:.2f} MB)")
    for w in warnings:
        print("  [WARN]", w)
    for e in errors:
        print("  [FAIL]", e)

    if args.write_report:
        write_report(bgm_rows, sfx_rows, bgm_bytes, sfx_bytes, errors, warnings)

    if errors or (args.strict and warnings):
        sys.exit(1)
    print("音频审计通过（无未登记文件、无 CC BY-NC 音效）")


if __name__ == "__main__":
    main()
