#!/usr/bin/env python3
"""Structural lint for the Luau sources (NOT a type checker, NOT a compiler).

Checks per file: block balance (function/if/do ... end, repeat ... until), bracket balance,
duplicate local names in one scope is NOT checked. Also greps for known Roblox pitfalls.
Usage: python3 tools/lint.py [files...]   (defaults to src/*.lua and dist/Library.lua)
"""
import glob
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

KEYWORDS = {"function", "if", "elseif", "then", "else", "end", "do", "while", "for", "repeat", "until", "return"}
EXPR_PREV = {"=", "(", ",", "{", "..", "+", "-", "*", "/", "%", "^", "==", "~=", "<", ">", "<=", ">=", "return", "and", "or", "not", ":", "[", "+=", "-=", "..="}


def strip(src: str):
    """Replace comments and string contents with spaces, preserving newlines."""
    out, i, n = [], 0, len(src)
    while i < n:
        c = src[i]
        if src.startswith("--", i):
            m = re.match(r"--\[(=*)\[", src[i:])
            if m:
                close = "]" + m.group(1) + "]"
                j = src.find(close, i)
                j = n if j < 0 else j + len(close)
            else:
                j = src.find("\n", i)
                j = n if j < 0 else j
            out.append(re.sub(r"[^\n]", " ", src[i:j]))
            i = j
        elif c in "\"'":
            j = i + 1
            while j < n and src[j] != c:
                if src[j] == "\\":
                    j += 1
                if j < n and src[j] == "\n":
                    break
                j += 1
            out.append(c + "_" * max(j - i - 1, 1) + c)
            i = j + 1
        elif src.startswith("[[", i) or re.match(r"\[=+\[", src[i:i + 6] or ""):
            m = re.match(r"\[(=*)\[", src[i:])
            close = "]" + m.group(1) + "]"
            j = src.find(close, i)
            j = n if j < 0 else j + len(close)
            out.append(re.sub(r"[^\n]", " ", src[i:j]))
            i = j
        else:
            out.append(c)
            i += 1
    return "".join(out)


TOKEN = re.compile(r"[A-Za-z_][A-Za-z_0-9]*|\.\.=|\.\.\.|\.\.|==|~=|<=|>=|\+=|-=|\*=|/=|[(){}\[\]=,:+\-*/%^<>]|\d+\.?\d*")


def check(path: str):
    src = open(path, encoding="utf-8").read()
    clean = strip(src)
    problems = []
    stack = []  # (kind, line)
    brackets = []
    prev = None
    for ln, line in enumerate(clean.split("\n"), 1):
        for tok in TOKEN.findall(line):
            if tok in ("(", "{", "["):
                brackets.append((tok, ln))
            elif tok in (")", "}", "]"):
                want = {")": "(", "}": "{", "]": "["}[tok]
                if not brackets or brackets[-1][0] != want:
                    problems.append(f"{path}:{ln}: unmatched '{tok}'")
                else:
                    brackets.pop()
            elif tok == "function":
                stack.append(("function", ln))
            elif tok == "if":
                if prev in EXPR_PREV:
                    pass  # if-expression, has no `end`
                else:
                    stack.append(("if", ln))
            elif tok == "do":
                stack.append(("do", ln))
            elif tok == "repeat":
                stack.append(("repeat", ln))
            elif tok == "until":
                if not stack or stack[-1][0] != "repeat":
                    problems.append(f"{path}:{ln}: 'until' without repeat")
                else:
                    stack.pop()
            elif tok == "end":
                if not stack or stack[-1][0] == "repeat":
                    problems.append(f"{path}:{ln}: unexpected 'end'")
                else:
                    stack.pop()
            prev = tok
    for kind, ln in stack:
        problems.append(f"{path}:{ln}: '{kind}' block never closed")
    for tok, ln in brackets:
        problems.append(f"{path}:{ln}: '{tok}' never closed")

    # Roblox / Luau pitfalls
    for ln, line in enumerate(src.split("\n"), 1):
        code = line.split("--")[0]
        if re.search(r"\b(wait|spawn|delay)\(", code) and not re.search(r"task\.(wait|spawn|delay)", code):
            problems.append(f"{path}:{ln}: deprecated global scheduler call")
        if re.search(r"\.Stepped\b|RenderStepped", code):
            problems.append(f"{path}:{ln}: Stepped/RenderStepped (use PreSimulation/PreRender)")
        if re.search(r"collectgarbage\(", code):
            problems.append(f"{path}:{ln}: collectgarbage is restricted in Roblox")
        if re.search(r"\b(localStorage|sessionStorage)\b", code):
            problems.append(f"{path}:{ln}: browser storage API")
    return problems


def main():
    files = sys.argv[1:] or sorted(glob.glob(os.path.join(ROOT, "src", "*.lua"))) + [os.path.join(ROOT, "dist", "Library.lua")]
    bad = 0
    for f in files:
        if not os.path.exists(f):
            continue
        probs = check(f)
        status = "ok " if not probs else "BAD"
        print(f"[{status}] {os.path.relpath(f, ROOT)}")
        for p in probs:
            print("   ", p)
        bad += len(probs)
    print(f"{bad} problem(s)")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
