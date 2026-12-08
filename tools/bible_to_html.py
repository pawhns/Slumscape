#!/usr/bin/env python3
"""Bible markdown -> one offline mobile HTML file. Stdlib + Pillow."""
import base64, glob, html, io, os, re, sys
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "docs")
BIB = os.path.join(ROOT, "bible")
OUT = os.path.join(ROOT, "bible_mobile.html")
stats = {"images": 0, "missing": []}
cache = {}

def img_uri(rel):
    p = os.path.normpath(os.path.join(BIB, rel))
    if p in cache: return cache[p]
    try:
        im = Image.open(p).convert("RGB")
    except Exception:
        stats["missing"].append(rel); return None
    if im.width > 900:
        im = im.resize((900, round(im.height * 900 / im.width)), Image.LANCZOS)
    b = io.BytesIO(); im.save(b, "JPEG", quality=70, optimize=True)
    cache[p] = "data:image/jpeg;base64," + base64.b64encode(b.getvalue()).decode()
    stats["images"] += 1
    return cache[p]

def chap_id(name): return "ch-" + name[:2]

def link(text, url):
    m = re.match(r"^(\d\d)_[\w]+\.md(#.*)?$", url)
    if m: return f'<a href="#ch-{m.group(1)}">{text}</a>'
    if url.startswith(("http://", "https://")):
        return f'<a href="{url}" rel="noopener">{text}</a>'
    return f'<a href="{url}">{text}</a>'

def inline(s):
    codes = []
    def stash(m):
        codes.append(f"<code>{html.escape(m.group(1))}</code>"); return f"\0{len(codes)-1}\0"
    s = re.sub(r"`([^`]+)`", stash, s)
    s = html.escape(s, quote=False)
    def im(m):
        u = img_uri(m.group(2))
        return f'<img src="{u}" alt="{html.escape(m.group(1))}">' if u else f"[image missing: {m.group(1)}]"
    s = re.sub(r"!\[([^\]]*)\]\(([^)\s]+)\)", im, s)
    s = re.sub(r"\[([^\]]+)\]\(([^)\s]+)\)", lambda m: link(m.group(1), html.unescape(m.group(2)).replace('"', "%22")), s)
    s = re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", s)
    s = re.sub(r"(?<![\w*])\*(?!\s)(.+?)(?<!\s)\*(?![\w*])", r"<em>\1</em>", s)
    s = re.sub(r"(?<!\w)_(?!\s)(.+?)(?<!\s)_(?!\w)", r"<em>\1</em>", s)
    s = re.sub(r"~~(.+?)~~", r"<del>\1</del>", s)
    return re.sub(r"\0(\d+)\0", lambda m: codes[int(m.group(1))], s)

LI = re.compile(r"^(\s*)([-*+]|\d+[.)])\s+(.*)")

def cells(l): return [c.strip() for c in re.sub(r"^\||\|$", "", l.strip()).split("|")]

def render_list(lines, i):
    """Render list starting at lines[i]; returns (html, next_i). Nesting by indent."""
    def build(i, indent):
        m = LI.match(lines[i]); tag = "ol" if m.group(2)[0].isdigit() else "ul"
        out = [f"<{tag}>"]
        while i < len(lines):
            m = LI.match(lines[i])
            if not m or len(m.group(1).expandtabs(4)) < indent: break
            if len(m.group(1).expandtabs(4)) > indent:  # nested under previous item
                sub, i = build(i, len(m.group(1).expandtabs(4)))
                out[-1] = out[-1][:-5] + sub + "</li>" if out[-1].endswith("</li>") else out[-1] + sub
                continue
            t = m.group(3); cls = ""
            cb = re.match(r"\[( |x|X)\]\s+(.*)", t)
            if cb:
                t = ("&#9745; " if cb.group(1) != " " else "&#9744; ") + inline(cb.group(2))
            else: t = inline(t)
            i += 1
            # continuation lines (indented, non-list)
            while i < len(lines) and lines[i].strip() and not LI.match(lines[i]) and lines[i].startswith(" "):
                t += " " + inline(lines[i].strip()); i += 1
            out.append(f"<li>{t}</li>")
        out.append(f"</{tag}>")
        return "".join(out), i
    return build(i, len(lines[i].expandtabs(4)) - len(lines[i].expandtabs(4).lstrip()))

def render(md):
    L = md.splitlines(); i = 0; out = []
    while i < len(L):
        l = L[i]
        if l.startswith("```"):
            buf = []; i += 1
            while i < len(L) and not L[i].startswith("```"): buf.append(L[i]); i += 1
            i += 1; out.append("<pre><code>" + html.escape("\n".join(buf)) + "</code></pre>"); continue
        if not l.strip(): i += 1; continue
        if re.match(r"^\s*([-*_])(\s*\1){2,}\s*$", l): out.append("<hr>"); i += 1; continue
        m = re.match(r"^(#{1,6})\s+(.*)", l)
        if m:
            n = min(len(m.group(1)) + 1, 6)  # chapter title is h2 (page title is h1)
            out.append(f"<h{n}>{inline(m.group(2))}</h{n}>"); i += 1; continue
        if l.lstrip().startswith("|") and i + 1 < len(L) and re.match(r"^\s*\|?[\s:|-]+\|[\s:|-]*$", L[i+1]):
            h = cells(l); i += 2; rows = []
            while i < len(L) and L[i].lstrip().startswith("|"): rows.append(cells(L[i])); i += 1
            t = "<div class=tw><table><thead><tr>" + "".join(f"<th>{inline(c)}</th>" for c in h) + "</tr></thead><tbody>"
            for r in rows: t += "<tr>" + "".join(f"<td>{inline(c)}</td>" for c in r) + "</tr>"
            out.append(t + "</tbody></table></div>"); continue
        if l.startswith(">"):
            buf = []
            while i < len(L) and L[i].startswith(">"): buf.append(re.sub(r"^>\s?", "", L[i])); i += 1
            out.append("<blockquote>" + render("\n".join(buf)) + "</blockquote>"); continue
        if LI.match(l):
            h, i = render_list(L, i); out.append(h); continue
        buf = []
        while i < len(L) and L[i].strip() and not L[i].startswith(("```", "#", ">")) and not LI.match(L[i]) \
              and not L[i].lstrip().startswith("|") and not re.match(r"^\s*([-*_])(\s*\1){2,}\s*$", L[i]):
            buf.append(L[i].strip()); i += 1
        if not buf: buf = [L[i].strip()]; i += 1
        out.append("<p>" + inline(" ".join(buf)) + "</p>")
    return "\n".join(out)

CSS = """:root{color-scheme:light dark;--bg:#fff;--fg:#1c1c1c;--mut:#666;--ln:#ddd;--cb:#f4f4f4;--a:#0b5cad}
@media(prefers-color-scheme:dark){:root{--bg:#161616;--fg:#e4e4e4;--mut:#999;--ln:#333;--cb:#222;--a:#6cb2ff}}
body{margin:0;background:var(--bg);color:var(--fg);font:17px/1.6 -apple-system,system-ui,Segoe UI,Roboto,sans-serif;-webkit-text-size-adjust:100%}
main{max-width:720px;margin:0 auto;padding:16px}a{color:var(--a)}
h1,h2,h3,h4,h5{line-height:1.25}h2{border-top:2px solid var(--ln);padding-top:1rem;margin-top:2.5rem}
img{max-width:100%;height:auto}.tw{overflow-x:auto;margin:1em 0}table{border-collapse:collapse;font-size:15px}
th,td{border:1px solid var(--ln);padding:6px 10px;text-align:left;vertical-align:top}th{background:var(--cb)}
pre{overflow-x:auto;background:var(--cb);padding:12px;border-radius:6px;font-size:14px}code{background:var(--cb);padding:1px 4px;border-radius:3px;font-size:.9em}pre code{padding:0;background:none}
blockquote{margin:1em 0;padding:0 1em;border-left:4px solid var(--ln);color:var(--mut)}hr{border:0;border-top:1px solid var(--ln)}
.back{font-size:14px;margin:2em 0}li{margin:.2em 0}nav li{margin:.4em 0}"""

def main():
    files = sorted(f for f in glob.glob(os.path.join(BIB, "[0-9][0-9]_*.md")))
    toc, body = [], []
    for f in files:
        name = os.path.basename(f); md = open(f, encoding="utf-8").read()
        title = next((re.sub(r"^#+\s*", "", x) for x in md.splitlines() if x.startswith("# ")), name)
        cid = chap_id(name)
        toc.append(f'<li><a href="#{cid}">{html.escape(title)}</a></li>')
        body.append(f'<section id="{cid}">\n{render(md)}\n<p class=back><a href="#top">&uarr; Back to contents</a></p></section>')
    doc = (f'<!DOCTYPE html><html lang=en><head><meta charset=utf-8>'
           f'<meta name=viewport content="width=device-width,initial-scale=1"><title>Slumscape Design Bible</title>'
           f'<style>{CSS}</style></head><body><main id=top><h1>Slumscape Design Bible</h1><nav><ul style="list-style:none;padding-left:0">'
           + "".join(toc) + "</ul></nav>\n" + "\n".join(body) + "</main></body></html>")
    open(OUT, "w", encoding="utf-8").write(doc)
    print(f"{OUT}: {os.path.getsize(OUT)/1e6:.2f} MB, {len(files)} chapters, {stats['images']} images, missing: {stats['missing']}")

if __name__ == "__main__": main()
