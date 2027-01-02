#!/usr/bin/env python3
"""Lint inline SVG diagrams in an Obsidian note.

Usage:
  svgcheck.py [analyze] <note.md>    findings, one line each
  svgcheck.py render   <note.md>     findings, plus light/dark PNGs to inspect

stdout  one compact line per finding, then any PNG paths. Data only.
stderr  progress and counts.
exit    0 clean · 1 findings · 2 could not run

Catches diagrams that are valid SVG but wrong as pictures: connectors ending in
empty space, connectors crossing unrelated boxes, labels overflowing their box,
geometry escaping the viewBox, Obsidian-stripped `<style>`/`var(--...)`, and
inconsistent `<tspan>` parameter colors within or across diagrams in a note.

Known limits, which bound what a PASS means:
  - straight segments only (M/L/H/V); curves are not understood
  - `transform` is ignored, so coordinates must be literal
  - label width is estimated at 0.6em per char, monospace only, horizontal only
  - boxes are matched to connectors by label text, so duplicate labels over-excuse
  - endpoints within 7px of a box count as attached
  - cross-diagram check covers colored `<tspan>` params only, not box fills across notes
"""
import re
import sys
import os
import html
import tempfile
import subprocess
import traceback
import json

# Obsidian's own variable values, for rasterizing each theme.
LIGHT = {"--background-secondary": "#f2f3f5", "--background-modifier-border": "#dddddd",
         "--text-normal": "#222222", "--text-muted": "#6e6e6e", "--text-faint": "#999999",
         "--font-monospace": "monospace", "--background-primary": "#ffffff"}
DARK = {"--background-secondary": "#1e1e1e", "--background-modifier-border": "#333333",
        "--text-normal": "#dadada", "--text-muted": "#999999", "--text-faint": "#666666",
        "--font-monospace": "monospace", "--background-primary": "#121212"}

CHAR_ADVANCE = 0.6      # monospace advance as a fraction of font-size
ENDPOINT_TOL = 7        # px within which an endpoint counts as touching a box
CROSS_TOL = 2           # px inset before a segment counts as crossing a box


def paths_of(svg):
    """Connector paths, as (d, [points]). Geometry inside <defs> is not a connector."""
    svg = re.sub(r"<defs>.*?</defs>", "", svg, flags=re.S)
    out = []
    for d in re.findall(r'\sd="(M[^"]+)"', svg):
        pts, px, py = [], None, None
        for cmd, val in re.findall(r"([MLHV])\s*([-\d.\s]+)", d):
            v = [float(n) for n in val.split()]
            if cmd in ("M", "L"):
                px, py = v[0], v[1]
            elif cmd == "H":
                px = v[0]
            elif cmd == "V":
                py = v[0]
            pts.append((px, py))
        if len(pts) >= 2:
            out.append((d, pts))
    return out


def seg_hits_box(p, q, box):
    x0, y0, x1, y1, _ = box
    (ax, ay), (bx, by) = p, q
    t = CROSS_TOL
    if abs(ay - by) < 0.01:
        lo, hi = sorted([ax, bx])
        return y0 + t < ay < y1 - t and lo < x1 - t and hi > x0 + t
    if abs(ax - bx) < 0.01:
        lo, hi = sorted([ay, by])
        return x0 + t < ax < x1 - t and lo < y1 - t and hi > y0 + t
    return False


def plain_text(inner):
    """Strip nested SVG markup (such as <tspan>) and unescape entities."""
    return html.unescape(re.sub(r"<[^>]+>", "", inner)).strip()


def param_fills_of(svg):
    """Return {token: set(colors)} for explicitly colored <tspan> elements."""
    found = {}
    for m in re.finditer(r"<tspan([^>]*)>(.*?)</tspan>", svg, re.S):
        attrs, inner = m.group(1), m.group(2)
        fm = re.search(r'fill="([^"]+)"', attrs)
        if not fm:
            continue
        color = fm.group(1).strip().lower()
        if color in ("currentcolor", "none", "inherit"):
            continue
        tok = plain_text(inner)
        if tok:
            found.setdefault(tok, set()).add(color)
    return found


def check(svg, idx):
    """Return (errors, warnings, param_fills) for one <svg>."""
    errs, warns = [], []
    if re.search(r"<style\b", svg, re.I):
        errs.append(f"svg[{idx}] uses <style>, which Obsidian strips from inline SVG")
    if re.search(r"var\(\s*--", svg):
        errs.append(f"svg[{idx}] uses CSS var(--...), which Obsidian strips from inline SVG")
    vb = re.search(r'viewBox="0 0 ([\d.]+) ([\d.]+)"', svg)
    if not vb:
        return [f"svg[{idx}] no viewBox"], [], {}
    VW, VH = float(vb.group(1)), float(vb.group(2))

    rects = [tuple(float(n) for n in m) for m in re.findall(
        r'<rect[^>]*?x="([-\d.]+)"[^>]*?y="([-\d.]+)"'
        r'[^>]*?width="([\d.]+)"[^>]*?height="([\d.]+)"', svg)]

    texts = []
    for m in re.finditer(r"<text([^>]*)>(.*?)</text>", svg, re.S):
        attrs, body = m.group(1), plain_text(m.group(2))
        mx, my = re.search(r'x="([-\d.]+)"', attrs), re.search(r'y="([-\d.]+)"', attrs)
        if mx and my and 'data-role="section"' not in attrs:
            texts.append((float(mx.group(1)), float(my.group(1)), body))

    boxes = []
    for (x, y, w, h) in rects:
        if w >= VW - 1 and h >= VH - 1:
            continue                                  # full-bleed backdrop, not a node
        lab = [t for (tx, ty, t) in texts if x <= tx <= x + w and y <= ty <= y + h]
        boxes.append((x, y, x + w, y + h, lab[0] if lab else None))

    for b in boxes:
        if b[4] is None:
            warns.append(f"svg[{idx}] box at ({b[0]:g},{b[1]:g}) has no label inside it")
    for (tx, ty, t) in texts:
        if not any(x0 <= tx <= x1 and y0 <= ty <= y1 for (x0, y0, x1, y1, _) in boxes):
            warns.append(f'svg[{idx}] label "{t}" sits outside every box '
                         f'(tag it data-role="section" if that is deliberate)')

    def on_box(p):
        for (x0, y0, x1, y1, lab) in boxes:
            if (x0 - ENDPOINT_TOL <= p[0] <= x1 + ENDPOINT_TOL
                    and y0 - ENDPOINT_TOL <= p[1] <= y1 + ENDPOINT_TOL):
                return lab or "(unlabelled)"
        return None

    for (d, pts) in paths_of(svg):
        a, b = pts[0], pts[-1]
        fa, fb = on_box(a), on_box(b)
        if fa is None:
            errs.append(f"svg[{idx}] connector {d!r} STARTS in empty space at "
                        f"({a[0]:g},{a[1]:g})")
        if fb is None:
            errs.append(f"svg[{idx}] connector {d!r} ENDS in empty space at "
                        f"({b[0]:g},{b[1]:g})")
        for i in range(len(pts) - 1):
            for box in boxes:
                if box[4] is not None and box[4] in (fa, fb):
                    continue
                if seg_hits_box(pts[i], pts[i + 1], box):
                    errs.append(f"svg[{idx}] connector {d!r} crosses box {box[4]!r}")

    for m in re.finditer(r"<g([^>]*)>(.*?)</g>", svg, re.S):
        gattrs, body = m.group(1), m.group(2)
        gfs = re.search(r'font-size="([\d.]+)"', gattrs)
        if not gfs:
            continue
        base_fs = float(gfs.group(1))
        anchor = re.search(r'text-anchor="(\w+)"', gattrs)
        anchor = anchor.group(1) if anchor else "start"
        for tm in re.finditer(r"<text([^>]*)>(.*?)</text>", body, re.S):
            tattrs, raw = tm.group(1), plain_text(tm.group(2))
            mx, my = re.search(r'x="([-\d.]+)"', tattrs), re.search(r'y="([-\d.]+)"', tattrs)
            if not (mx and my):
                continue
            tfs = re.search(r'font-size="([\d.]+)"', tattrs)
            fs = float(tfs.group(1)) if tfs else base_fs
            tanchor = re.search(r'text-anchor="(\w+)"', tattrs)
            eff_anchor = tanchor.group(1) if tanchor else anchor
            tx, ty = float(mx.group(1)), float(my.group(1))
            tw = len(raw) * fs * CHAR_ADVANCE
            x0 = tx - tw / 2 if eff_anchor == "middle" else (tx - tw if eff_anchor == "end" else tx)
            x1 = x0 + tw
            if x0 < -0.5 or x1 > VW + 0.5:
                errs.append(f'svg[{idx}] label "{raw}" spans x {x0:.0f}..{x1:.0f}, '
                            f"outside viewBox width {VW:g}")
            if 'data-role="section"' in tattrs:
                continue
            for (bx0, by0, bx1, by1, _lab) in boxes:
                if bx0 <= tx <= bx1 and by0 <= ty <= by1:
                    if x0 < bx0 + 1 or x1 > bx1 - 1:
                        errs.append(f'svg[{idx}] label "{raw}" spans x {x0:.0f}..{x1:.0f}, '
                                    f"overflows its box {bx0:g}..{bx1:g}")
                    break

    p_fills = param_fills_of(svg)
    for tok, colors in sorted(p_fills.items()):
        if len(colors) > 1:
            errs.append(f'svg[{idx}] param "{tok}" uses inconsistent colors '
                        f'({", ".join(sorted(colors))}); use one color per param')

    for (x, y, w, h) in rects:
        if x < 0 or y < 0 or x + w > VW + 0.5 or y + h > VH + 0.5:
            errs.append(f"svg[{idx}] rect ({x:g},{y:g},{w:g},{h:g}) escapes "
                        f"viewBox {VW:g}x{VH:g}")
    for (_, pts) in paths_of(svg):
        for (px, py) in pts:
            if px < -0.5 or px > VW + 0.5 or py < -0.5 or py > VH + 0.5:
                errs.append(f"svg[{idx}] path point ({px:g},{py:g}) escapes "
                            f"viewBox {VW:g}x{VH:g}")
    return errs, warns, p_fills


def check_embedding(src):
    """Markdown faults that stop a diagram rendering, whatever the geometry says.

    `svg` is not a recognised block-level tag, so it opens a type-7 HTML block:
    the opening tag must be complete on one line and unindented, and the block
    ends at the first blank line. Live Preview tolerates violations, reading view
    does not — so these are invisible while editing and fatal when read.
    """
    errs = []
    lines = src.split("\n")
    for i, line in enumerate(lines):
        if not line.lstrip().startswith("<svg"):
            continue
        n = i + 1
        if line != line.lstrip():
            errs.append(f"line {n}: <svg> is indented; it must start at column 0 or "
                        f"Markdown reads the block as code")
        if not line.rstrip().endswith(">"):
            errs.append(f"line {n}: the <svg ...> opening tag spans more than one line, "
                        f"so the HTML block never opens — renders in edit mode, blank "
                        f"in reading view")
        if i > 0 and lines[i - 1].strip():
            errs.append(f"line {n}: no blank line before <svg>, so it is not a block")
        j = i
        while j < len(lines) and "</svg>" not in lines[j]:
            j += 1
        if j >= len(lines):
            errs.append(f"line {n}: no closing </svg>")
            continue
        for k in range(i + 1, j):
            if not lines[k].strip():
                errs.append(f"line {k + 1}: blank line inside the <svg> block ends the "
                            f"HTML block early; everything after it renders as Markdown")
                break
        if j + 1 < len(lines) and lines[j + 1].strip():
            errs.append(f"line {j + 1}: no blank line after </svg>")
    return errs


def render(svg, idx, stem, outdir):
    """Rasterize one diagram in both themes. Returns the PNG paths written."""
    made = []
    vb = re.search(r'viewBox="0 0 ([\d.]+) ([\d.]+)"', svg)
    VW, VH = (float(vb.group(1)), float(vb.group(2))) if vb else (760.0, 200.0)
    have_rsvg = subprocess.run(["which", "rsvg-convert"],
                               capture_output=True).returncode == 0
    for name, theme in (("light", LIGHT), ("dark", DARK)):
        s = svg
        for k, v in theme.items():
            s = re.sub(r"var\(\s*" + re.escape(k) + r"\s*(?:,[^)]*)?\)", v, s)
        s = s.replace("currentColor", theme["--text-normal"])
        backdrop = (f'<rect x="0" y="0" width="{VW:g}" height="{VH:g}" '
                    f'fill="{theme["--background-primary"]}"/>')
        s = re.sub(r"(<svg\b[^>]*>)", lambda m: m.group(1) + backdrop, s, count=1)
        f = os.path.join(outdir, f"{stem}.{idx}.{name}.svg")
        with open(f, "w", encoding="utf-8") as fh:
            fh.write(s)
        png = f[:-4] + ".png"
        if have_rsvg:
            subprocess.run(["rsvg-convert", "-w", "1140", f, "-o", png],
                           capture_output=True)
        else:
            subprocess.run(["qlmanage", "-t", "-s", "1140", "-o", outdir, f],
                           capture_output=True)
            if os.path.exists(f + ".png"):
                os.replace(f + ".png", png)
        if os.path.exists(png):
            made.append(png)
        else:
            print(f"could not rasterize {f}: install librsvg for rsvg-convert",
                  file=sys.stderr)
    return made


def fail(reason, remedy=None):
    """Structured failure on stdout, detail in a log. Never a stack trace."""
    log = os.path.join(tempfile.gettempdir(), "svgcheck-error.log")
    try:
        with open(log, "w", encoding="utf-8") as fh:
            fh.write(traceback.format_exc())
    except OSError:
        pass
    out = {"status": "error", "reason": reason, "log": log}
    if remedy:
        out["remedy"] = remedy
    print(json.dumps(out))
    return 2


def main(argv):
    args = [a for a in argv[1:] if not a.startswith("-")]
    mode = "analyze"
    if args and args[0] in ("analyze", "render"):
        mode, args = args[0], args[1:]
    if "--render" in argv[1:]:
        mode = "render"                                # tolerated legacy spelling
    if len(args) != 1:
        print(json.dumps({"status": "error",
                          "reason": "usage: svgcheck.py [analyze|render] <note.md>"}))
        return 2

    note = args[0]
    if not os.path.isfile(note):
        return fail(f"no such note: {note}")
    try:
        src = open(note, encoding="utf-8").read()
    except OSError as e:
        return fail(f"cannot read {note}: {e.strerror}")

    svgs = re.findall(r"<svg.*?</svg>", src, re.S)
    if not svgs:
        print(f"no inline SVG in {os.path.basename(note)}", file=sys.stderr)
        return 0

    outdir = None
    if mode == "render":
        outdir = tempfile.mkdtemp(prefix="svgcheck-")
    stem = os.path.splitext(os.path.basename(note))[0].replace(" ", "_")

    nerr = nwarn = 0
    note_param_colors = {}
    for e in check_embedding(src):          # will it render at all, before any geometry
        print(f"ERROR embed {e}")
        nerr += 1
    for i, svg in enumerate(svgs, 1):
        try:
            errs, warns, p_fills = check(svg, i)
        except Exception as e:                          # one bad diagram must not abort
            print(f"ERROR svg[{i}] could not be parsed: {e}")
            nerr += 1
            continue
        for tok, colors in p_fills.items():
            note_param_colors.setdefault(tok, {})
            for c in colors:
                note_param_colors[tok].setdefault(c, []).append(i)
        nerr += len(errs)
        nwarn += len(warns)
        for e in errs:
            print(f"ERROR {e}")
        for w in warns:
            print(f"warn  {w}")
        if mode == "render":
            for p in render(svg, i, stem, outdir):
                print(f"png   {p}")

    for tok, cmap in sorted(note_param_colors.items()):
        if len(cmap) > 1:
            all_svgs = {idx for idxs in cmap.values() for idx in idxs}
            if len(all_svgs) > 1:
                detail = ", ".join(f"{c} in svg{idxs}" for c, idxs in sorted(cmap.items()))
                print(f'ERROR note param "{tok}" changes color across diagrams ({detail}); '
                      f"keep one color per param across the note")
                nerr += 1

    print(f"{len(svgs)} diagram(s), {nerr} error(s), {nwarn} warning(s) "
          f"in {os.path.basename(note)}", file=sys.stderr)
    return 1 if nerr else 0


if __name__ == "__main__":
    try:
        sys.exit(main(sys.argv))
    except Exception as exc:                            # never surface a traceback
        sys.exit(fail(f"unexpected failure: {exc}"))
