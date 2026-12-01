#!/usr/bin/env python3
"""Compile and run every example in the guide, so none of them can rot.

Code blocks in guide/src/*.md follow these conventions (the part of the info
string after the language is a comma-separated list of flags):

  ```algol68            a complete program: must compile; if an output block
                        follows, it must also run and print exactly that
  ```algol68,fragment   a piece of a program: wrapped in `begin ... end`
                        and checked with -fsyntax-only
  ```algol68,error      must FAIL to compile (examples of mistakes)
  ```c / ```python      comparison programs, run against the example's output
  ```text,output        the expected output of one example: the Algol 68
                        program(s) before it, plus the C and Python versions
                        before or after it (the chapters put them after, in a
                        collapsed <details>); an example ends at the next
                        Algol 68 block, heading or output block. Every
                        program in it must print exactly this
  any block with ,nocheck is skipped (```console,nocheck for terminal sessions)

Environment: GA68 (default "ga68"), CC (default "cc"), PYTHON (default
"python3"). Programs built by ga68 are run with the compiler's lib64 on
LD_LIBRARY_PATH, so an uninstalled build tree works too.

Usage: check-examples.py [chapter.md ...]      (default: every chapter)
"""

import os
import pathlib
import shutil
import subprocess
import sys
import tempfile

GUIDE = pathlib.Path(__file__).resolve().parent / "src"
GA68 = os.environ.get("GA68", "ga68")
CC = os.environ.get("CC", "cc")
PYTHON = os.environ.get("PYTHON", "python3")


def ga68_env():
    env = dict(os.environ)
    ga68 = shutil.which(GA68) or GA68
    lib64 = pathlib.Path(ga68).resolve().parent.parent / "lib64"
    if lib64.is_dir():
        env["LD_LIBRARY_PATH"] = f"{lib64}:{env.get('LD_LIBRARY_PATH', '')}"
    return env


ENV = ga68_env()


class Block:
    def __init__(self, path, line, info, code):
        parts = [p.strip() for p in info.split(",")]
        self.path, self.line = path, line
        self.lang, self.flags = parts[0], set(parts[1:])
        self.code = code

    def where(self):
        return f"{self.path.name}:{self.line}"


def blocks(path):
    """Yields ('heading', None) and ('code', Block) events in order."""
    lines = path.read_text().split("\n")
    i = 0
    while i < len(lines):
        line = lines[i]
        stripped = line.strip()
        if stripped.startswith("```") and len(stripped) > 3:
            info = stripped[3:].strip()
            indent = len(line) - len(line.lstrip())
            body = []
            start = i + 1
            i += 1
            while i < len(lines) and lines[i].strip() != "```":
                body.append(lines[i][indent:] if lines[i][:indent].isspace() else lines[i])
                i += 1
            yield "code", Block(path, start, info, "\n".join(body) + "\n")
        elif line.startswith("#"):
            yield "heading", None
        i += 1


def run(cmd, cwd, env=None, stdin=None):
    return subprocess.run(cmd, cwd=cwd, env=env, capture_output=True, text=True,
                          timeout=60, input=stdin)


def ga68_source(block):
    return f"begin\n{block.code}end\n" if "fragment" in block.flags else block.code


def check_algol68(block, tmp, expected):
    src = tmp / "prog.a68"
    src.write_text(ga68_source(block))
    if "error" in block.flags:
        r = run([GA68, "-fsyntax-only", src.name], tmp, ENV)
        return None if r.returncode != 0 else "expected a compile error, but it compiled"
    if expected is None or "fragment" in block.flags:
        # Fragments are only syntax-checked, never run against an output.
        r = run([GA68, "-fsyntax-only", src.name], tmp, ENV)
        return None if r.returncode == 0 else f"does not compile:\n{r.stderr}"
    r = run([GA68, src.name, "-o", "prog"], tmp, ENV)
    if r.returncode != 0:
        return f"does not compile:\n{r.stderr}"
    return compare(run(["./prog"], tmp, ENV), expected)


def check_c(block, tmp, expected):
    src = tmp / "prog.c"
    src.write_text(block.code)
    if expected is None and "main" not in block.code:
        return None
    r = run([CC, "-std=c11", "-Wall", "-Werror", src.name, "-o", "cprog", "-lm"], tmp)
    if r.returncode != 0:
        return f"does not compile:\n{r.stderr}"
    return None if expected is None else compare(run(["./cprog"], tmp), expected)


def check_python(block, tmp, expected):
    src = tmp / "prog.py"
    src.write_text(block.code)
    if expected is None:
        r = run([PYTHON, "-m", "py_compile", src.name], tmp)
        return None if r.returncode == 0 else f"does not compile:\n{r.stderr}"
    return compare(run([PYTHON, src.name], tmp), expected)


def compare(result, expected):
    if result.returncode != 0:
        return f"exited with {result.returncode}:\n{result.stdout}{result.stderr}"
    if result.stdout != expected:
        return f"output differs.\n--- expected\n{expected}--- got\n{result.stdout}"
    return None


CHECKERS = {"algol68": check_algol68, "c": check_c, "python": check_python}


def check_file(path):
    failures, count = [], 0
    group = []          # code blocks sharing one expected output
    expected = None     # that output, once its block has been seen

    def flush():
        nonlocal count, expected
        for block in group:
            with tempfile.TemporaryDirectory() as d:
                count += 1
                problem = CHECKERS[block.lang](block, pathlib.Path(d), expected)
                if problem:
                    failures.append(f"{block.where()} ({block.lang}): {problem}")
        group.clear()
        expected = None

    for kind, block in blocks(path):
        if kind == "heading":
            flush()
        elif block.lang == "text" and "output" in block.flags:
            if expected is not None:
                flush()
            expected = block.code
        elif block.lang in CHECKERS and "nocheck" not in block.flags:
            # An Algol 68 block after an output starts the next example; C and
            # Python blocks after the output belong to the same example.
            if block.lang == "algol68" and expected is not None:
                flush()
            group.append(block)
    flush()
    return count, failures


def main():
    paths = [pathlib.Path(p).resolve() for p in sys.argv[1:]] or sorted(GUIDE.glob("*.md"))
    total, failures = 0, []
    for path in paths:
        count, problems = check_file(path)
        total += count
        failures += problems
        print(f"{path.name}: {count} examples, {len(problems)} failed")
    for f in failures:
        print(f"\nFAIL {f}")
    print(f"\n{total} examples checked, {len(failures)} failed")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
