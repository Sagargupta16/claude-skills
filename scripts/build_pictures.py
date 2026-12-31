#!/usr/bin/env python3
"""Draw the two animated pictures of the README, each as dark, light and phone files.

    python scripts/build_pictures.py

Plugin names, their number and their parts are read from marketplace.json and plugins/. What
the hook says comes from docs/demo/hooks-demo.json, which CI compares with the real hooks. The
script stops when a line it shows, or a count in the README, is no longer true. The terminal
lines are what `claude plugin install` (Claude Code 2.1.358) printed on 2026-12-31, shortened.
"""

from __future__ import annotations

import html
import json
from dataclasses import dataclass, field
from itertools import pairwise
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs" / "readme"

THEMES = {
    "dark": {
        "canvas": "#0b1012",
        "paper": "#12191d",
        "edge": "rgba(255,255,255,.13)",
        "bar": "rgba(255,255,255,.15)",
        "text": "#eef2f5",
        "dim": "#9ba8b2",
        "accent": "#60a5fa",
        "tint": "rgba(96,165,250,.14)",
        "done": "#4ade80",
        "bad": "#f87171",
    },
    "light": {
        "canvas": "#f4f6f8",
        "paper": "#ffffff",
        "edge": "rgba(11,16,18,.16)",
        "bar": "rgba(11,16,18,.13)",
        "text": "#10181d",
        "dim": "#56636d",
        "accent": "#2563eb",
        "tint": "rgba(37,99,235,.09)",
        "done": "#15803d",
        "bad": "#b91c1c",
    },
}

SANS = (
    "-apple-system,BlinkMacSystemFont,'Segoe UI','Noto Sans',Helvetica,Arial,sans-serif"
)
MONO = (
    "ui-monospace,SFMono-Regular,'SF Mono',Menlo,Consolas,'Liberation Mono',monospace"
)

Box = tuple[float, float, float, float]


# ------------------------------------------------------------------------ one picture


def num(value: float) -> str:
    return f"{value:.4f}".rstrip("0").rstrip(".")


def wrap(text: str, width: int) -> list[str]:
    lines = [""]
    for word in text.split():
        if lines[-1] and len(lines[-1]) + 1 + len(word) > width:
            lines.append("")
        lines[-1] = f"{lines[-1]} {word}".strip()
    return lines


def say(x: float, y: float, text: str, kind: str = "", anchor: str = "") -> str:
    """One text. kind: m mono, b bold, d dim, a accent, and the size classes of write()."""
    label = f' class="{kind}"' if kind else ""
    place = f' text-anchor="{anchor}"' if anchor else ""
    return f'<text{label} x="{num(x)}" y="{num(y)}"{place}>{html.escape(text)}</text>'


def pair(
    x: float, y: float, kind: str, first: str, second: str, kinds: tuple[str, str]
) -> str:
    """Two texts in one line, the second right behind the first in every font."""
    return (
        f'<text class="{kind}" x="{num(x)}" y="{num(y)}">'
        f'<tspan class="{kinds[0]}">{html.escape(first)}</tspan>'
        f'<tspan class="{kinds[1]}" dx="7">{html.escape(second)}</tspan></text>'
    )


class Picture:
    """Opens on its finished state, clears it, and builds it again on one clock."""

    def __init__(
        self, ident: str, theme: str, phone: bool, clock: float, clear: float
    ) -> None:
        self.ident = ident
        self.color = THEMES[theme]
        self.phone = phone
        self.file = f"-{theme}{'-phone' if phone else ''}"
        self.width = 340 if phone else 880
        self.clock = clock
        self.clear = clear
        self.parts: list[str] = []

    def add(self, *parts: str) -> None:
        self.parts.extend(parts)

    def track(self, name: str, points: list[tuple], jump: bool = False) -> str:
        """One attribute over the whole loop. It holds a value or eases to the next one."""
        points = [*points, (self.clock, points[-1][1])]
        times = ";".join(num(at / self.clock) for at, _ in points)
        values = ";".join(
            " ".join(map(num, value)) if isinstance(value, tuple) else num(value)
            for _, value in points
        )
        mode = 'calcMode="discrete"'
        if not jump:
            eases = [
                "0 0 1 1" if a[1] == b[1] else ".3 .7 .2 1" for a, b in pairwise(points)
            ]
            mode = f'calcMode="spline" keySplines="{";".join(eases)}"'
        return (
            f'<animate attributeName="{name}" dur="{num(self.clock)}s" '
            f'repeatCount="indefinite" keyTimes="{times}" values="{values}" {mode}/>'
        )

    def enter(
        self, at: float, content: str, back: tuple[float, float] | None = None
    ) -> str:
        """There at rest, gone at the clear, in again at its beat. `back` dims it."""
        points = [
            (0, 1),
            (self.clear, 1),
            (self.clear + 0.3, 0),
            (at, 0),
            (at + 0.3, 1),
        ]
        if back:
            start, end = back
            points += [(start, 1), (start + 0.3, 0.4), (end, 0.4), (end + 0.3, 1)]
        return f'<g opacity="1">{self.track("opacity", points)}{content}</g>'

    def carry(
        self, leave: float, start: Box, place: Box, content: str, late: float = 0
    ) -> str:
        """Like enter, but it travels with the frame from one box to its own place."""
        gone, way = self.clear + 0.3, (start[0] - place[0], start[1] - place[1])
        shown = [
            (0, 1),
            (self.clear, 1),
            (gone, 0),
            (leave + late, 0),
            (leave + 0.3 + late, 1),
        ]
        moves = [(0, (0, 0)), (gone, (0, 0)), (gone + 0.01, way), (leave, way)]
        moves.append((leave + 0.6, (0, 0)))
        slide = self.track("transform", moves).replace(
            "<animate ", '<animateTransform type="translate" ', 1
        )
        return f'<g opacity="1">{self.track("opacity", shown)}{slide}{content}</g>'

    def typed(
        self, name: str, box: Box, beat: Box, count: int, content: str, stays: bool
    ) -> str:
        """Uncovers a line character by character. beat: start, end, gone, back."""
        x, y, width, height = box
        start, end, gone, back = beat
        steps = [
            (start + (end - start) * i / count, width * i / count)
            for i in range(1, count + 1)
        ]
        clip = [(0, width), (back, 0), *steps] if stays else [(0, 0), *steps, (gone, 0)]
        shown = [(0, 1), (gone, 1), (gone + 0.3, 0), (back, 0), (back + 0.02, 1)]
        fade = self.track("opacity", shown) if stays else ""
        ident = f"{self.ident}-{name}"
        return (
            f'<clipPath id="{ident}"><rect x="{num(x)}" y="{num(y)}" '
            f'width="{num(clip[0][1])}" height="{num(height)}">'
            f"{self.track('width', clip, jump=True)}</rect></clipPath>"
            f'<g clip-path="url(#{ident})"><g opacity="1">{fade}{content}</g></g>'
        )

    def frame(self, stops: list[tuple[float, Box]]) -> str:
        """The one blue frame: it fades in at the first stop and moves to the others."""
        rest, gone = stops[-1][1], self.clear + 0.3
        shown = stops[0][0]
        moves = self.track(
            "opacity",
            [(0, 1), (self.clear, 1), (gone, 0), (shown - 0.3, 0), (shown, 1)],
        )
        for i, name in enumerate(("x", "y", "width", "height")):
            points = [(0, rest[i]), (gone, rest[i]), (gone + 0.01, stops[0][1][i])]
            for (_, before), (at, box) in pairwise(stops):
                points += [(at - 0.6, before[i]), (at, box[i])]
            if len({value for _, value in points}) > 1:
                moves += self.track(name, points)
        return self.box(
            rest, 6, "tint", f'{self.color["accent"]}" stroke-width="1.5', moves
        )

    def box(
        self, box: Box, radius: float, fill: str, stroke: str = "", inside: str = ""
    ) -> str:
        x, y, width, height = map(num, box)
        return (
            f'<rect x="{x}" y="{y}" width="{width}" height="{height}" '
            f'rx="{num(radius)}" fill="{self.color[fill]}" '
            f'stroke="{stroke or self.color["edge"]}"'
            f"{f'>{inside}</rect>' if inside else '/>'}"
        )

    def line(
        self, path: str, color: str = "edge", width: float = 1, fill: str = "none"
    ) -> str:
        return (
            f'<path d="{path}" fill="{self.color.get(fill, fill)}" '
            f'stroke="{self.color[color]}" stroke-width="{width}" '
            'stroke-linecap="round" stroke-linejoin="round"/>'
        )

    def check(self, x: float, y: float) -> str:
        return self.line(f"M{num(x)} {num(y)}l3.6 3.8 7-8", "done", 2.2)

    def cross(self, x: float, y: float) -> str:
        return self.line(f"M{num(x + 1)} {num(y - 4)}l8 8m0-8l-8 8", "bad", 2.2)

    def sheet(self, box: Box) -> str:
        """A page with its corner turned down."""
        x, y, width, height = box
        edge = (
            f"M{num(x)} {num(y)}h{num(width - 14)}l14 14v{num(height - 14)}"
            f"h-{num(width)}z"
        )
        fold = f"M{num(x + width - 14)} {num(y)}v14h14"
        return self.line(edge, fill="paper") + self.line(fold)

    def bars(self, x: float, y: float, *widths: float, gap: float = 9) -> str:
        """Lines of text too small to read."""
        return "".join(
            f'<rect x="{num(x)}" y="{num(y + i * gap)}" width="{num(width)}" '
            f'height="3" rx="1.5" fill="{self.color["bar"]}"/>'
            for i, width in enumerate(widths)
        )

    def panel(self, box: Box, head: float, pad: float, title: str, where: str) -> str:
        """A paper card with a title on the left and its place on the right."""
        x, y, width, _ = box
        low = y + head / 2 + 5
        return (
            self.box(box, 10, "paper")
            + self.line(f"M{num(x)} {num(y + head + 0.5)}h{num(width)}")
            + say(x + pad, low, title, "t b")
            + say(x + width - pad, low, where, "s d", "end")
        )

    def write(
        self, name: str, height: float, title: str, about: str, sizes: dict
    ) -> None:
        """sizes: class name to font size in px. about: the whole story in words."""
        width, color, ident = self.width, self.color, self.ident
        size = "".join(f".{key}{{font-size:{value}px}}" for key, value in sizes.items())
        body = "\n".join(self.parts)
        text = (
            f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" '
            f'height="{num(height)}" viewBox="0 0 {width} {num(height)}" role="img" '
            f'aria-labelledby="{ident}-t {ident}-d">\n'
            f'<title id="{ident}-t">{html.escape(title)}</title>\n'
            f'<desc id="{ident}-d">{html.escape(about)}</desc>\n'
            f"<style>text{{font-family:{SANS};fill:{color['text']}}}"
            f".m{{font-family:{MONO}}}.d{{fill:{color['dim']}}}"
            f".a{{fill:{color['accent']}}}.b{{font-weight:600}}{size}</style>\n"
            f"{self.box((0.5, 0.5, width - 1, height - 1), 14, 'canvas')}\n"
            f"{body}\n</svg>\n"
        )
        OUT.mkdir(parents=True, exist_ok=True)
        path = OUT / f"{name}{self.file}.svg"
        path.write_bytes(text.encode("utf-8"))
        print(f"{path.name}: {len(text.encode('utf-8')) / 1024:.1f} KB")


# ---------------------------------------------------------------------------- install


@dataclass
class Install:
    """Left: what is typed, what it prints, what is there now. Right: one ask."""

    lines: list[tuple[str, str]]  # ("run", command), ("ok", output), ("out", output)
    lands: str  # what the list below the output is
    items: list[tuple[str, str]]  # name, a few words
    pick: int  # the item that the ask uses
    request: str
    chip: str  # what happens to the picked item: "skill loaded", "tool called"
    answer: list[
        tuple[str, str]
    ]  # kind, text: "", b, d, m, ok, bad, gap; in, im: indented
    prompt: str = "$"
    title: str = "Install once"
    where: str = "your terminal"
    then: str = "Then just ask"
    agent: str = "your agent"
    about: str = field(default="", kw_only=True)


def install(data: Install, theme: str, phone: bool, name: str = "install") -> None:
    if phone:
        x, y, width, ax, awidth, pad = 10, 10, 320, 10, 320, 14
        head, mono, small, row, field_h, space, line = 36, 11, 11, 20, 32, 12, 18
        sizes = {"t": 14, "s": 11, "c": 11, "n": 11, "r": 12.5, "k": 11}
    else:
        x, y, width, ax, awidth, pad = 20, 20, 412, 446, 414, 16
        head, mono, small, row, field_h, space, line = 40, 13, 12, 23, 34, 16, 21
        sizes = {"t": 15, "s": 12.5, "c": 13, "n": 12, "r": 13.5, "k": 12.5}
    char = 0.6 * mono
    columns = int((width - 2 * pad - 2 * char) / char)

    # The beats: every line of the terminal, the list, the ask, the answer.
    rows, at = [], 1.4
    for kind, text in data.lines:
        parts = wrap(text, columns)
        if kind == "run":
            took = min(max(len(text) / 30, 0.8), 2.2)
            rows.append((kind, parts, at, at + took))
            at += took + 0.35
        else:
            rows.append((kind, parts, at, at))
            at += 0.35
    listed, picked = at + 0.1, at + 1.2
    ask = picked + 0.4
    sent = ask + min(max(len(data.request) / 26, 0.8), 1.6) + 0.2
    chosen, answered = sent + 0.9, sent + 1.3
    pic = Picture(name[:2], theme, phone, round(answered + 4, 1), 0.9)

    # The terminal.
    ink, low = x + pad, y + head + (24 if phone else 29)
    under, last = [], (0.0, 0.0, 0.0, 0.0)
    for i, (kind, parts, start, end) in enumerate(rows):
        if kind == "run":
            if i:
                low += 6
            under.append(say(ink, low, data.prompt, "m c a"))
            total = sum(map(len, parts))
            for j, part in enumerate(parts):
                took = (end - start) * len(part) / total
                under.append(
                    pic.typed(
                        f"c{i}{j}",
                        (ink + 2 * char - 1, low - mono - 2, len(part) * char + 14, 20),
                        (start, start + took, 0.9, 1.25),
                        len(part),
                        say(ink + 2 * char, low, part, "m c b"),
                        stays=True,
                    )
                )
                start += took
                low += row
        else:
            mark = pic.check(ink, low - 0.34 * mono) if kind == "ok" else ""
            texts = "".join(
                say(ink + 2 * char + 3, low + j * (row - 3), part, "m c d")
                for j, part in enumerate(parts)
            )
            under.append(pic.enter(start, mark + texts))
            last = (
                ink - 6,
                low - mono - 3,
                width - 2 * pad + 12,
                (row - 3) * len(parts) + 5,
            )
            low += (row - 3) * len(parts) + 4
    top = low - 4

    # The answer.
    ay = 0.0 if phone else y
    left, right = ax + pad - 2, ax + awidth - pad + 2
    wide = min(len(data.request) * (6.3 if phone else 6.9) + 28, right - left)
    pitch = 24 if phone else 27
    list_h = 30 + pitch * len(data.items)
    note_h = sum(8 if kind == "gap" else line for kind, _ in data.answer) + 18
    end = top + list_h + 12
    if phone:
        ay = end + 10
    bubble: Box = (right - wide, ay + head + space, wide, field_h)
    chip: Box = (left, bubble[1] + field_h + space, 0, field_h - 5)
    note_y = chip[1] + chip[3] + space
    done = note_y + note_h + space + field_h + 12
    if not phone:
        end = done = max(end, done)
    field_y = done - 12 - field_h
    note_h = field_y - space - note_y
    list_h = end - 12 - top
    pitch = min((list_h - 34) / len(data.items), pitch + 8)

    pic.add(
        pic.panel((x, y, width, end - y), head, pad, data.title, data.where),
        pic.panel((ax, ay, awidth, done - ay), head, pad, data.then, data.agent),
    )
    shelf: Box = (ink - 6, top, width - 2 * pad + 12, list_h)
    names = max(len(item) for item, _ in data.items) * 0.6 * small + 14
    spots = [
        (ink - 1, top + 27 + pitch * i, width - 2 * pad + 2, pitch - 2)
        for i in range(len(data.items))
    ]
    chip_w = (len(data.items[data.pick][0]) * 0.6 + len(data.chip) * 0.52) * small + 48
    chip = (*chip[:2], min(chip_w, right - left), chip[3])
    stops = [(rows[-1][3] + 0.3, last), (picked, spots[data.pick]), (chosen, chip)]
    cards = pic.box(shelf, 8, "canvas") + say(ink + 6, top + 18, data.lands, "s d")
    words = "".join(
        say(ink + 8, spot[1] + pitch / 2 + 3, item, "m n b")
        + say(ink + 8 + names, spot[1] + pitch / 2 + 3, text, "s d")
        for spot, (item, text) in zip(spots, data.items)
    )
    pic.add(pic.enter(listed, cards), pic.frame(stops), *under)
    pic.add(pic.enter(listed, words))

    base = field_y + field_h / 2 + 4.6
    hint = [(0, 1), (ask - 0.02, 1), (ask, 0), (sent, 0), (sent + 0.3, 1)]
    icon_x, icon_y = chip[0] + 11, chip[1] + chip[3] / 2
    icon = f"M{num(icon_x)} {num(icon_y - 6.5)}h6l4 4v9h-10zm6 0v4h4"
    pic.add(
        pic.box((left, field_y, right - left, field_h), field_h / 2, "canvas"),
        f'<g opacity="1">{pic.track("opacity", hint)}'
        f"{say(left + 16, base, 'Ask for anything', 'r d')}</g>",
        pic.typed(
            "ask",
            (left + 12, field_y + 2, right - left - 24, field_h - 4),
            (ask, sent - 0.2, sent, 0),
            len(data.request),
            say(left + 16, base, data.request, "r"),
            stays=False,
        ),
        pic.enter(
            sent,
            pic.box(bubble, 12, "canvas")
            + say(
                bubble[0] + bubble[2] / 2,
                bubble[1] + field_h / 2 + 4.6,
                data.request,
                "r",
                "middle",
            ),
        ),
        pic.carry(
            chosen - 0.6,
            (ink + 8, spots[data.pick][1] + pitch / 2 + 3, 0, 0),
            (icon_x + 18, icon_y + 4.4, 0, 0),
            pic.line(icon, "accent", 1.3)
            + pair(
                icon_x + 18,
                icon_y + 4.4,
                "k",
                data.items[data.pick][0],
                data.chip,
                ("m b", "d"),
            ),
        ),
    )
    reply, low = pic.box((left, note_y, right - left, note_h), 8, "canvas"), note_y + 24
    for kind, text in data.answer:
        if kind == "gap":
            low += 8
            continue
        mark = {"ok": pic.check, "bad": pic.cross}.get(kind)
        if mark:
            reply += mark(left + 13, low - 4)
        look = {"b": "k b", "d": "k d", "m": "m n", "bad": "k b", "im": "m n"}
        inside = mark or kind in ("in", "im")
        reply += say(left + (31 if inside else 13), low, text, look.get(kind, "k"))
        low += line
    pic.add(pic.enter(answered, reply))
    pic.write(
        name, done + (10 if phone else 20), f"{data.title}, then ask", data.about, sizes
    )


def draw(*pictures) -> None:
    """Every picture as dark, light, dark for phones and light for phones."""
    for theme in THEMES:
        for phone in (False, True):
            for picture in pictures:
                picture(theme, phone)


# ------------------------------------------------------------------------ this repo

MARKET = json.loads(
    (ROOT / ".claude-plugin" / "marketplace.json").read_text(encoding="utf-8")
)
# name: does it live in a repo of its own
SHELF = {
    entry["name"]: isinstance(entry["source"], dict) for entry in MARKET["plugins"]
}
OWN = sum(SHELF.values())
assert MARKET["name"] == "sagar-dev-skills"


def parts(plugin: str) -> dict[str, list[str]]:
    """What a plugin of this repo brings, by the moment at which it runs."""
    home = ROOT / "plugins" / plugin
    hooks = (
        (home / "hooks" / "hooks.json").read_text() if (home / "hooks").is_dir() else ""
    )
    found = {
        "skill": [path.parent.name for path in home.glob("skills/*/SKILL.md")],
        "command": [f"/{path.stem}" for path in home.glob("commands/*.md")],
        "agent": [path.stem for path in home.glob("agents/*.md")],
        "hook": [path.stem for path in home.glob("hooks/*.sh") if path.name in hooks],
    }
    return {kind: sorted(names) for kind, names in found.items()}


def said(command: str) -> str:
    """What the hooks print for a command, from the transcript that CI checks."""
    demo = (ROOT / "docs" / "demo" / "hooks-demo.json").read_text(encoding="utf-8")
    return "\n".join(
        next(
            line["out"] for line in json.loads(demo)["lines"] if line["cmd"] == command
        )
    )


# The README gives the same names and counts in words.
LOCAL = [parts(name) for name, own in SHELF.items() if not own]
README = (ROOT / "README.md").read_text(encoding="utf-8")
for words in (
    f"plugins-{len(LOCAL)}_%2B_{OWN}_external",
    f"lists {len(SHELF)} plugins, {OWN} of them",
    *(
        f"| **{kind.capitalize()}s** | {sum(len(found[kind]) for found in LOCAL)} |"
        for kind in LOCAL[0]
    ),
    *(f"claude plugin install {name}@{MARKET['name']}\n" for name in SHELF),
):
    assert words in README, f"README.md no longer says {words}"

# What the install picture says about each part of dev-rules.
RULES = {
    "secret-guard": "hook, before a commit",
    "no-force-push": "hook, before a push",
    "branch-guard": "hook, warns on main",
    "guardrail-checker": "agent, checks a change",
    "dev-rules": "skill, the written rules",
}
COMMIT = 'git commit -m "feat: add api client"'
BLOCK = [
    ("bad", "BLOCKED: Potential secrets detected"),
    ("in", "in the content this commit would include:"),
    ("im", "client.py (staged) matches:"),
    ("im", "sk-ant-[a-zA-Z0-9_-]{20,}"),
]
ADVICE = ["Remove secrets from these files", "before committing."]
brought = parts("dev-rules")
assert sorted(RULES) == sorted(name for names in brought.values() for name in names)
assert " ".join(text for _, text in BLOCK) in " ".join(said(COMMIT).split())
guard = ROOT / "plugins" / "dev-rules" / "hooks" / "secret-guard.sh"
assert " ".join(ADVICE) in guard.read_text(encoding="utf-8")

INSTALL = Install(
    lines=[
        (
            "run",
            "claude plugin install dev-rules --marketplace Sagargupta16/claude-skills",
        ),
        ("ok", "Added marketplace: sagar-dev-skills (declared in user settings)"),
        ("ok", "Installed plugin: dev-rules@sagar-dev-skills (scope: user)"),
    ],
    lands="It brought "
    + ", ".join(
        f"{len(names)} {kind}{'s' * (len(names) > 1)}"
        for kind, names in reversed(brought.items())
        if names
    ),
    items=list(RULES.items()),
    pick=0,
    title="Install one plugin",
    then="Then work as always",
    agent="Claude Code",
    request="commit the api client",
    chip="hook runs before the commit",
    answer=[
        ("m", COMMIT),
        ("gap", ""),
        *BLOCK,
        ("gap", ""),
        *(("in", text) for text in ADVICE),
    ],
    about="In a terminal, claude plugin install dev-rules --marketplace Sagargupta16/claude-skills "
    f"adds the marketplace and installs one plugin. It brought {', '.join(RULES)}. Later someone "
    "asks Claude Code to commit the api client. The secret-guard hook runs before the commit and "
    "blocks it: potential secrets detected in client.py. Remove secrets from these files before "
    "committing.",
)

PICKED = ["dev-workflow", "dev-rules", "debug-triage"]  # in the order of the shelf
# What happens in the session, the kind of part that answers, when that kind runs, and
# the part that does.
MOMENTS = [
    ("You paste a stack trace", "skill", "loads when a request fits", "debug-triage"),
    ("You type /dev-workflow:commit", "command", "runs when you type it", "/commit"),
    (
        "You ask: review the changes I made",
        "agent",
        "gets a job of its own",
        "code-reviewer",
    ),
    (
        "Claude tries a force push to main",
        "hook",
        "runs on the tool calls it watches",
        "no-force-push",
    ),
]
BROUGHT = {name: parts(name) for name in PICKED}
assert [name for name in SHELF if name in PICKED] == PICKED
for _, kind, _, name in MOMENTS:
    assert any(name in found[kind] for found in BROUGHT.values()), f"no {kind} {name}"
for path, quote in (
    ("debug-triage/skills/debug-triage/SKILL.md", "User pastes a stack trace"),
    ("dev-workflow/agents/code-reviewer.md", "Review the changes I made"),
):
    assert quote in (ROOT / "plugins" / path).read_text(encoding="utf-8"), quote
assert "BLOCKED: Force push to main" in said("git push --force origin main")


def how_it_works(theme: str, phone: bool) -> None:
    """The shelf, the plugins picked from it, and the moment at which each part runs."""
    picks, beats = [1.6, 2.7, 3.8], [5.3, 6.7, 8.1, 9.5]
    pic = Picture("how", theme, phone, clock=14, clear=0.9)
    if phone:
        x, width, pad, letter = 12, 316, 10, 6.6
        head, chip_h, pitch, inner, gap = 52, 20, 25, 7, 5
        sizes = {"t": 14, "s": 11, "n": 11, "r": 12.5, "k": 11}
    else:
        x, width, pad, letter = 24, 832, 14, 7.2
        head, chip_h, pitch, inner, gap = 38, 24, 31, 8, 6
        sizes = {"t": 15, "s": 12.5, "n": 12, "r": 13.5, "k": 12.5}

    # The shelf: every plugin of marketplace.json, the external ones with a dashed edge.
    chips: dict[str, Box] = {}
    at_x, at_y = x + pad, 20 + head + 12
    for name in SHELF:
        wide = len(name) * letter + 2 * inner + (15 if name in PICKED else 0)
        if at_x + wide > x + width - pad:
            at_x, at_y = x + pad, at_y + pitch
        chips[name] = (at_x, at_y, wide, chip_h)
        at_x += wide + gap
    shelf: Box = (x, 20, width, at_y + chip_h + 12 - 20)
    title = "One marketplace, added once"
    note = f"{len(SHELF)} plugins, {OWN} of them (dashed) in repos of their own"
    pic.add(pic.box(shelf, 10, "paper"), pic.line(f"M{x} {20 + head + 0.5}h{width}"))
    if phone:
        pic.add(say(x + pad, 41, title, "t b"), say(x + pad, 59, note, "s d"))
    else:
        pic.add(
            say(x + pad, 44, title, "t b"), say(x + width - pad, 44, note, "s d", "end")
        )
    dashed = f'{pic.color["edge"]}" stroke-dasharray="4 3'
    for name, own in SHELF.items():
        pic.add(pic.box(chips[name], 6, "canvas", dashed if own else ""))

    # The session: one row for each moment, one column for each plugin that was picked.
    top = shelf[1] + shelf[3] + (12 if phone else 16)
    rows: list[Box] = []
    under: list[str] = []
    if phone:
        heads, low = [], x + pad
        for name in PICKED:
            heads.append((low, top + 48))
            low += len(name) * letter + 12
        row_y = top + 60
        room = {
            "no-force-push": "no-force-push" + "~" * 11
        }  # its "blocked" comes behind it
        lines = {}
        for _, kind, *_ in MOMENTS:
            names = [part for name in PICKED for part in BROUGHT[name][kind]]
            lines[kind] = wrap(" ".join(room.get(name, name) for name in names), 42)
        for _, kind, *_ in MOMENTS:
            high = 46 + 17 * len(lines[kind])
            rows.append((x + 5, row_y, width - 10, high))
            row_y += high + 2
        end = row_y + 5
        pic.add(pic.box((x, top, width, end - top), 10, "paper"))
        pic.add(say(x + pad, top + 25, "Your session, with the three picked", "t b"))
    else:
        first, column = 290, (width - 290) / 3
        heads = [(x + first + column * i + 10, top + 25) for i in range(3)]
        for i in range(len(MOMENTS)):
            rows.append((x + 5, top + 42 + 62 * i, width - 10, 60))
        end = rows[-1][1] + 65
        pic.add(pic.box((x, top, width, end - top), 10, "paper"))
        pic.add(say(x + pad, top + 25, "Your session", "t b"))
        pic.add(
            *(pic.line(f"M{num(at - 10)} {num(top)}V{num(end)}") for at, _ in heads)
        )
    pic.add(*(pic.line(f"M{x} {num(row[1] - 1)}h{width}") for row in rows))
    stops = [(at, chips[name]) for at, name in zip(picks, PICKED)]
    pic.add(pic.frame([*stops, *zip(beats, rows)]))

    # The names on the shelf; a picked one gets its check and travels to its column.
    for name, (left, high, wide, _) in chips.items():
        base = high + chip_h / 2 + 4
        pic.add(say(left + inner, base, name, "m n" if name in PICKED else "m n d"))
    for at, name, (head_x, head_y) in zip(picks, PICKED, heads):
        left, high, wide, _ = chips[name]
        base = high + chip_h / 2 + 4
        pic.add(
            pic.enter(at, pic.check(left + wide - inner - 9, high + chip_h / 2)),
            pic.carry(
                at + 0.2,
                (left + inner, base, 0, 0),
                (head_x, head_y, 0, 0),
                say(head_x, head_y, name, "m n b"),
            ),
        )

    # The parts: there once their plugin is, in blue once their moment comes.
    def part(name: str, left: float, low: float, pick: float, beat: float) -> None:
        if name != used:
            under.append(
                pic.enter(pick, say(left, low, name, "m n d" if name == "-" else "m n"))
            )
            return
        shown = [(0, 0), (pick, 0), (pick + 0.3, 1), (beat, 1), (beat + 0.3, 0)]
        under.append(
            f'<g opacity="0">{pic.track("opacity", shown)}{say(left, low, name, "m n")}</g>'
        )
        blue = say(left, low, name, "m n b a")
        if name == "no-force-push":
            mark = left + len(name) * letter + 8
            blue += pic.cross(mark, low - 4) + say(mark + 15, low, "blocked", "k b")
        under.append(pic.enter(beat, blue))

    for (moment, kind, rule, used), beat, (_, row_y, _, high) in zip(
        MOMENTS, beats, rows
    ):
        label = f"{kind.capitalize()}: {rule}"
        if phone:
            pic.add(pic.enter(beat, say(x + pad, row_y + 17, moment, "r b")))
            pic.add(say(x + pad, row_y + 33, label, "s d"))
            origin = {
                part_: i
                for i, name in enumerate(PICKED)
                for part_ in BROUGHT[name][kind]
            }
            for i, line in enumerate(lines[kind]):
                left = x + pad
                for name in line.replace("~", "").split():
                    part(
                        name, left, row_y + 51 + 17 * i, picks[origin[name]] + 0.5, beat
                    )
                    left += (len(name) + 1) * letter
                    left += 11 * letter if name == "no-force-push" else 0
            continue
        pic.add(pic.enter(beat, say(x + pad, row_y + 26, moment, "r b")))
        pic.add(say(x + pad, row_y + 45, label, "s d"))
        for pick, plugin, (left, _) in zip(picks, PICKED, heads):
            names = BROUGHT[plugin][kind] or ["-"]
            each = 1 if len(names) < 4 else -(-len(names) // 3)
            stack = [names[i : i + each] for i in range(0, len(names), each)]
            low = row_y + high / 2 + 4 - 8 * (len(stack) - 1)
            for i, group in enumerate(stack):
                at = left
                for name in group:
                    part(name, at, low + 16 * i, pick + 0.5, beat)
                    at += (len(name) + 1) * letter
    pic.add(*under)
    pic.write(
        "how-it-works",
        end + (12 if phone else 20),
        "One marketplace, single plugins, each part at its moment",
        f"The marketplace is added once and lists {len(SHELF)} plugins, {OWN} of them in repos of "
        f"their own. Three are picked: {', '.join(PICKED)}. In the session each part runs at its "
        "moment. "
        + " ".join(
            f"{moment}: the {kind} {used} runs." for moment, kind, _, used in MOMENTS
        )
        + " The force push is blocked.",
        sizes,
    )


def install_one(theme: str, phone: bool) -> None:
    install(INSTALL, theme, phone)


draw(install_one, how_it_works)
