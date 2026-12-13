#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""生成 FullWinRT 离线载荷清单（payload_urls.tsv）

为什么不能直接用 runtimes.pas 里的 URL：
  - aka.ms/dotnet-core/3.1/... 已改指向 cn.bing.com（3.1 已 EOL），抓下来是 HTML
  - dotnetfx35.exe、xnafx40.msi 直接 400（微软已下架）
  - fwlink/?linkid=780597 现在只给 1.4 MB 的**联网安装器**，不是离线包
所以 .NET 现代运行时改从官方 release-metadata 取归档地址（带真实大小），
.NET Framework / VC++ / DirectX / WebView2 用 download.microsoft.com 直链。

输出列：文件名 \t URL \t 精确字节数
"""
import io
import json
import re
import sys
import urllib.request
import concurrent.futures

UA = {"User-Agent": "curl/8"}
META = "https://dotnetcli.blob.core.windows.net/dotnet/release-metadata/%s/releases.json"

# 通道 -> (元数据通道名, 组件键)
CHANNELS = {
    "3.1": "3.1", "6.0": "6.0", "8.0": "8.0", "9.0": "9.0", "10.0": "10.0",
}

# 明确排除：均已被微软下架或根本不是离线包
EXCLUDE = {
    "dotnetfx35.exe": ".NET 3.5 是 Windows 可选功能，无独立离线安装包",
    "ndp462.exe": "微软现在只提供 1.4MB 联网安装器；4.7.2/4.8 已覆盖其兼容需求",
    "xnafx40.msi": "微软已下架该文件",
}


def meta_url(channel, component, suffix):
    """component: WindowsDesktop / Runtime"""
    with urllib.request.urlopen(META % channel, timeout=40) as r:
        j = json.load(r)
    key = "windowsdesktop" if component == "WindowsDesktop" else "runtime"
    for f in j["releases"][0][key]["files"]:
        if f["name"].endswith(suffix) and f["name"].startswith(("windowsdesktop-runtime", "dotnet-runtime")):
            return f["url"]
    return None


def head_size(url):
    """真实字节数；拿不到就返回 0"""
    try:
        req = urllib.request.Request(url, headers=UA, method="GET")
        with urllib.request.urlopen(req, timeout=40) as r:
            ct = (r.headers.get("Content-Type") or "").lower()
            cl = int(r.headers.get("Content-Length") or 0)
            if "html" in ct:
                return 0
            return cl
    except Exception:
        return 0


def main():
    src = "runtimes.pas"
    s = io.open(src, encoding="utf-8", errors="replace").read()
    urls = dict((int(i), u) for i, u in re.findall(r"Result\[(\d+)\]\.URL := '([^']*)';", s))
    files = dict((int(i), u) for i, u in re.findall(r"Result\[(\d+)\]\.FileName := '([^']*)';", s))
    cats = dict((int(i), u) for i, u in re.findall(r"Result\[(\d+)\]\.Category := '([^']*)';", s))

    # .NET 现代运行时：按名字映射到元数据通道
    modern = {
        "dotnet31-desktop-x64.exe": ("3.1", "WindowsDesktop", "win-x64.exe"),
        "dotnet31-desktop-x86.exe": ("3.1", "WindowsDesktop", "win-x86.exe"),
        "dotnet6-desktop-x64.exe": ("6.0", "WindowsDesktop", "win-x64.exe"),
        "dotnet6-desktop-x86.exe": ("6.0", "WindowsDesktop", "win-x86.exe"),
        "dotnet8-desktop-x64.exe": ("8.0", "WindowsDesktop", "win-x64.exe"),
        "dotnet8-desktop-x86.exe": ("8.0", "WindowsDesktop", "win-x86.exe"),
        "dotnet9-desktop-x64.exe": ("9.0", "WindowsDesktop", "win-x64.exe"),
        "dotnet9-desktop-x86.exe": ("9.0", "WindowsDesktop", "win-x86.exe"),
        "dotnet10-desktop-x64.exe": ("10.0", "WindowsDesktop", "win-x64.exe"),
        "dotnet10-desktop-x86.exe": ("10.0", "WindowsDesktop", "win-x86.exe"),
        "dotnet8-runtime-x64.exe": ("8.0", "Runtime", "win-x64.exe"),
        "dotnet9-runtime-x64.exe": ("9.0", "Runtime", "win-x64.exe"),
        "dotnet10-runtime-x64.exe": ("10.0", "Runtime", "win-x64.exe"),
    }

    rows = []
    dropped = []
    for i in sorted(files):
        name = files[i]
        if name in EXCLUDE:
            dropped.append((name, EXCLUDE[name]))
            continue
        url = urls[i]
        if name in modern:
            ch, comp, suf = modern[name]
            u = meta_url(ch, comp, suf)
            if not u:
                dropped.append((name, "元数据里找不到对应文件"))
                continue
            url = u
        rows.append([name, url, cats[i]])

    print("清单条目: %d，排除 %d" % (len(rows), len(dropped)))
    for n, why in dropped:
        print("  排除 %-26s %s" % (n, why))

    print("\n逐个校验大小（并发 6）…")
    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as ex:
        sizes = list(ex.map(lambda r: head_size(r[1]), rows))

    out = []
    for (name, url, cat), sz in zip(rows, sizes):
        if sz <= 500000:
            print("  !! %-26s 取不到有效文件（size=%d）" % (name, sz))
            continue
        out.append("%s\t%s\t%d" % (name, url, sz))

    io.open("payload_urls.tsv", "w", encoding="utf-8", newline="\n").write("\n".join(out) + "\n")
    total = sum(int(l.split("\t")[2]) for l in out)
    print("\n最终 %d 项，合计 %.0f MB -> payload_urls.tsv" % (len(out), total / 1048576.0))


if __name__ == "__main__":
    sys.exit(main())
