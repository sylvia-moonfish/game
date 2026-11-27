#!/usr/bin/env python3
"""Run and drive the game from the command line. Python 3.9+, standard library only.

  python tools/gd.py which                      show the Godot binary in use
  python tools/gd.py import                     import assets and rebuild the class cache
  python tools/gd.py test [FILTER] [-v]         run the headless unit and UI tests (-v: every line)
  python tools/gd.py check-data                 run the game's checks on data/*.csv and locale/*.csv
  python tools/gd.py shot [SCENARIO] [-a ACTION]... [-t TICKS] [--screen S] [-o OUT.png] [--scale N]
                                                one-shot screenshot (no scenario: the main menu)
  python tools/gd.py state [SCENARIO] [-a ACTION]... [--path queue/0]
                                                print the state after a scenario (headless)
  python tools/gd.py start [SCENARIO] [--live]  launch the game in the background with the bridge
  python tools/gd.py cmd CMD [JSON | key=value ...]
                                                send one command to the running game
  python tools/gd.py act TYPE [key=value ...]   shorthand for: cmd action type=TYPE args={...}
  python tools/gd.py stop                       quit the running game
  python tools/gd.py log [-n LINES]             show the running game's log
  python tools/gd.py run [GODOT_ARGS...] [-- FLAGS...]
                                                run the game in the foreground
  python tools/gd.py editor                     open the project in the Godot editor

ACTION is TYPE or TYPE:key=value,key=value (e.g. wait:ticks=5). Godot is found from
$GODOT_BIN, then tools/godot_path.txt, then PATH, then common install folders.
"""

import argparse
import json
import os
import re
import shutil
import socket
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "out"
IMPORT_STAMP = ROOT / ".godot" / "claude_import.stamp"
DEFAULT_PORT = 7777
SKIP_DIRS = {".godot", ".git", "out", "tools", "build", "export"}


def ensure_out():
    OUT.mkdir(exist_ok=True)
    (OUT / ".gdignore").touch()


def _version_key(path):
    return [int(n) for n in re.findall(r"\d+", path.name)]


def find_godot():
    env = os.environ.get("GODOT_BIN")
    if env:
        return env
    local = ROOT / "tools" / "godot_path.txt"
    if local.exists():
        configured = local.read_text(encoding="utf-8").strip().strip('"')
        if configured:
            return configured
    for name in ("godot_console", "godot4", "godot"):
        found = shutil.which(name)
        if found:
            return found
    home = Path.home()
    folders = [
        Path("C:/Godot"), home / "Godot", home / "Desktop", home / "Downloads", home / "Documents",
        Path("C:/Program Files/Godot"), home / "AppData/Local/Programs/Godot",
        home / "scoop/apps/godot/current",
    ]
    found = []
    for folder in folders:
        if folder.is_dir():
            for depth in ("", "*/", "*/*/"):
                found += folder.glob(depth + "Godot_v4*.exe")
    if not found:
        sys.exit(
            "Godot 4 not found. Download it from https://godotengine.org/download/windows/, "
            "extract it to C:\\Godot, or put the full path of Godot_v4.x_win64_console.exe in "
            "tools/godot_path.txt (or set GODOT_BIN)."
        )
    console = [p for p in found if p.stem.endswith("_console")]
    return str(max(console or found, key=_version_key))


def godot_cmd(godot_args=(), flags=()):
    cmd = [find_godot(), "--path", str(ROOT), *godot_args]
    if flags:
        cmd += ["--", *flags]
    return cmd


def project_files():
    for path in ROOT.rglob("*"):
        rel = path.relative_to(ROOT)
        if rel.parts and rel.parts[0] in SKIP_DIRS:
            continue
        if path.is_file() and path.suffix not in (".import", ".uid"):
            yield path


def ensure_imported(force=False):
    """Godot only resolves class_name scripts and new assets after an import pass."""
    if not force and IMPORT_STAMP.exists():
        stamp = IMPORT_STAMP.stat().st_mtime
        if all(p.stat().st_mtime <= stamp for p in project_files()):
            return
    print("[gd] importing project...", flush=True)
    r = subprocess.run(godot_cmd(["--headless", "--import"]), capture_output=True, text=True,
                       encoding="utf-8", errors="replace", timeout=600)
    if r.returncode != 0:
        # Older builds lack --import; an editor pass that quits does the same job.
        r = subprocess.run(godot_cmd(["--headless", "--editor", "--quit"]), capture_output=True,
                           text=True, encoding="utf-8", errors="replace", timeout=600)
    errors = [l for l in (r.stdout + r.stderr).splitlines() if "ERROR" in l or "Parse Error" in l]
    for line in errors:
        print("[gd] " + line)
    IMPORT_STAMP.parent.mkdir(exist_ok=True)
    IMPORT_STAMP.touch()


def scripted_flags(a):
    flags = []
    if a.scenario:
        flags.append(f"--scenario={a.scenario}")
    if a.seed is not None:
        flags.append(f"--seed={a.seed}")
    flags += [f"--action={x}" for x in a.action]
    if a.ticks:
        flags.append(f"--ticks={a.ticks}")
    if getattr(a, "screen", None):
        flags.append(f"--screen={a.screen}")
    if getattr(a, "lang", None):
        flags.append(f"--lang={a.lang}")
    return flags + ["--paused", "--no-bridge"]


def run_checked(cmd, timeout, echo=True):
    """Runs Godot, echoes its output (unless `echo` is off) and returns (exit code, output).
    Script errors count as failure."""
    r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace",
                       timeout=timeout)
    output = r.stdout + r.stderr
    if echo:
        sys.stdout.write(output)
    code = r.returncode
    if code == 0 and ("SCRIPT ERROR" in output or "Parse Error" in output):
        code = 1
    return code, output


# --- Bridge client ----------------------------------------------------------------------

def send(cmd, args=None, port=DEFAULT_PORT, timeout=60):
    with socket.create_connection(("127.0.0.1", port), timeout=timeout) as s:
        s.sendall((json.dumps({"id": 1, "cmd": cmd, "args": args or {}}) + "\n").encode())
        buf = b""
        while b"\n" not in buf:
            chunk = s.recv(65536)
            if not chunk:
                break
            buf += chunk
    if not buf:
        raise ConnectionError("The game closed the connection without replying.")
    return json.loads(buf.split(b"\n", 1)[0])


def ping(port):
    try:
        return send("ping", port=port, timeout=1).get("ok", False)
    except (OSError, ValueError):
        return False


def parse_kv(items):
    """['{"a": 1}'] -> {"a": 1}; ['a=1', 'b=x'] -> {"a": 1, "b": "x"} (values parsed as JSON if possible)."""
    if len(items) == 1 and items[0].lstrip().startswith("{"):
        return json.loads(items[0])
    out = {}
    for item in items:
        key, sep, value = item.partition("=")
        if not sep:
            sys.exit(f"Expected key=value, got '{item}'.")
        try:
            out[key] = json.loads(value)
        except ValueError:
            out[key] = value
    return out


def print_reply(reply):
    print(json.dumps(reply, indent=2, ensure_ascii=False))
    result = reply.get("result")
    if isinstance(result, dict) and str(result.get("path", "")).endswith(".png"):
        print(f"SCREENSHOT {result['path']}")
    sys.exit(0 if reply.get("ok") else 1)


# --- Commands ---------------------------------------------------------------------------

def cmd_which(_a):
    godot = find_godot()
    print(godot)
    subprocess.run([godot, "--version"])


def cmd_import(_a):
    ensure_imported(force=True)


def cmd_check_data(_a):
    # Only the first run needs an import: this reads the CSVs itself.
    if not IMPORT_STAMP.exists():
        ensure_imported()
    code, _ = run_checked(godot_cmd(["--headless", "--script", "res://tools/check_data.gd"]), 180)
    sys.exit(code)


def report_tests(label, code, output, filtered, quiet):
    """One suite's run. Returns its exit code, or None when the filter left it without tests (which
    is not a failure). Unless `quiet` is off (the output was echoed already), says it in short:
    the count when it passed; when it failed, everything but the tests that passed."""
    lines = [line for line in output.splitlines() if line.strip()]
    counts = [line for line in lines if re.fullmatch(r"\d+ passed, \d+ failed", line.strip())]
    count = counts[-1].strip() if counts else "no count (the run did not finish)"
    if code != 0 and filtered and count == "0 passed, 0 failed" and "ERROR" not in output:
        return None
    if quiet:
        print(f"[gd] {label}: {count}")
        if code != 0:
            for line in lines:
                if not line.startswith(("ok    ", "Godot Engine v")) and line not in counts:
                    print(line)
        sys.stdout.flush()
    return code


def cmd_test(a):
    ensure_imported()
    quiet = not a.verbose
    filtered = bool(a.filter)
    if a.verbose:
        print("[gd] unit tests", flush=True)
    code, out = run_checked(godot_cmd(["--headless", "--script", "res://tests/run_tests.gd"],
                                      [a.filter] if a.filter else []), a.timeout, a.verbose)
    unit = report_tests("unit tests", code, out, filtered, quiet)
    if a.verbose:
        print("\n[gd] UI tests", flush=True)
    ui_flag = f"--test-ui={a.filter}" if a.filter else "--test-ui"
    code, out = run_checked(godot_cmd(["--headless"], [ui_flag]), a.timeout, a.verbose)
    ui = report_tests("UI tests", code, out, filtered, quiet)
    ran = [result for result in (unit, ui) if result is not None]
    if not ran:
        print(f"[gd] no test matches '{a.filter}'")
    sys.exit(1 if not ran or any(ran) else 0)


def cmd_shot(a):
    ensure_out()
    ensure_imported()
    name = Path(a.scenario).stem if a.scenario else (a.screen or "menu")
    out = Path(a.out).resolve() if a.out else OUT / "screenshots" / f"{name}.png"
    flags = scripted_flags(a) + [f"--screenshot={out}", "--quit"]
    if a.scale > 1:
        flags.append(f"--shot-scale={a.scale}")
    code, output = run_checked(godot_cmd([], flags), a.timeout)
    if code == 0 and "SCREENSHOT " not in output and out.exists():
        print(f"SCREENSHOT {out}")
    sys.exit(code)


def cmd_state(a):
    ensure_out()
    ensure_imported()
    out = OUT / "state.json"
    flags = scripted_flags(a) + [f"--dump-state={out}", "--quit"]
    r = subprocess.run(godot_cmd(["--headless"], flags), capture_output=True, text=True,
                       encoding="utf-8", errors="replace", timeout=a.timeout)
    output = r.stdout + r.stderr
    if r.returncode != 0 or "SCRIPT ERROR" in output or not out.exists():
        sys.stdout.write(output)
        sys.exit(r.returncode or 1)
    for line in output.splitlines():
        if "FAILED" in line or "WARNING" in line:
            print(line)
    value = json.loads(out.read_text(encoding="utf-8"))["state"]
    for part in filter(None, re.split(r"[/.]", a.path or "")):
        value = value[int(part)] if isinstance(value, list) else value[part]
    print(json.dumps(value, indent=2, ensure_ascii=False))


def cmd_start(a):
    if ping(a.port):
        print(f"A game is already running with the bridge on port {a.port}. Use 'stop' first.")
        return
    ensure_out()
    ensure_imported()
    flags = [f"--bridge-port={a.port}"]
    if a.scenario:
        flags.append(f"--scenario={a.scenario}")
    if not a.live:
        flags.append("--paused")
    if a.lang:
        flags.append(f"--lang={a.lang}")
    log = open(OUT / "game.log", "w", encoding="utf-8")
    kwargs = {"stdout": log, "stderr": subprocess.STDOUT, "stdin": subprocess.DEVNULL}
    if os.name == "nt":
        base = subprocess.DETACHED_PROCESS | subprocess.CREATE_NEW_PROCESS_GROUP
        try:
            proc = subprocess.Popen(godot_cmd([], flags), creationflags=base | 0x01000000, **kwargs)
        except OSError:  # CREATE_BREAKAWAY_FROM_JOB not allowed here
            proc = subprocess.Popen(godot_cmd([], flags), creationflags=base, **kwargs)
    else:
        proc = subprocess.Popen(godot_cmd([], flags), start_new_session=True, **kwargs)
    (OUT / "game.pid").write_text(str(proc.pid))
    deadline = time.time() + a.timeout
    while time.time() < deadline:
        if proc.poll() is not None:
            print((OUT / "game.log").read_text(encoding="utf-8", errors="replace"))
            sys.exit(f"The game exited during startup (code {proc.returncode}).")
        if ping(a.port):
            print(f"Game running (pid {proc.pid}), bridge on 127.0.0.1:{a.port}, log in out/game.log.")
            return
        time.sleep(0.25)
    sys.exit("The game started but the bridge did not answer in time. See out/game.log.")


def cmd_stop(a):
    pid_file = OUT / "game.pid"
    if ping(a.port):
        send("quit", port=a.port)
        pid_file.unlink(missing_ok=True)
        print("Asked the game to quit.")
        return
    if not pid_file.exists():
        print("No running game found.")
        return
    pid = pid_file.read_text().strip()
    pid_file.unlink()
    # The game may have exited already and its pid been reused, so only kill a Godot process.
    if os.name == "nt":
        listed = subprocess.run(["tasklist", "/FI", f"PID eq {pid}", "/FO", "CSV", "/NH"],
                                capture_output=True, text=True, errors="replace").stdout
        if "godot" not in listed.lower():
            print("No running game found.")
            return
        subprocess.run(["taskkill", "/PID", pid, "/F"], capture_output=True)
    else:
        listed = subprocess.run(["ps", "-p", pid, "-o", "comm="], capture_output=True, text=True).stdout
        if "godot" not in listed.lower():
            print("No running game found.")
            return
        subprocess.run(["kill", pid], capture_output=True)
    print(f"Stopped pid {pid}.")


def cmd_cmd(a):
    try:
        print_reply(send(a.name, parse_kv(a.args), port=a.port, timeout=a.timeout))
    except OSError as e:
        sys.exit(f"Could not reach the game on port {a.port} ({e}). Start it with: python tools/gd.py start")


def cmd_act(a):
    try:
        print_reply(send("action", {"type": a.type, "args": parse_kv(a.args)}, port=a.port, timeout=a.timeout))
    except OSError as e:
        sys.exit(f"Could not reach the game on port {a.port} ({e}). Start it with: python tools/gd.py start")


def cmd_log(a):
    path = OUT / "game.log"
    if not path.exists():
        sys.exit("No out/game.log yet.")
    lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    print("\n".join(lines[-a.lines:]))


def cmd_run(a):
    ensure_imported()
    extra = list(a.rest)
    flags = []
    if "--" in extra:
        i = extra.index("--")
        extra, flags = extra[:i], extra[i + 1:]
    sys.exit(subprocess.call(godot_cmd(extra, flags)))


def cmd_editor(_a):
    subprocess.Popen(godot_cmd(["--editor"]), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print("Opening the Godot editor.")


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="command", required=True)

    def scripted(sp, default_scenario):
        sp.add_argument("scenario", nargs="?", default=default_scenario,
                        help="scenario name in scenarios/ or a path to a JSON file")
        sp.add_argument("--screen", choices=["menu", "gameplay"],
                        help="screen to show (default: gameplay when a game state is set up, else menu)")
        sp.add_argument("-a", "--action", action="append", default=[], help="TYPE or TYPE:key=value,...")
        sp.add_argument("-t", "--ticks", type=int, default=0, help="ticks to advance after the actions")
        sp.add_argument("--seed", type=int)
        sp.add_argument("--lang", help="language to show: ko, en, ... or pseudo (default: the system's)")
        sp.add_argument("--timeout", type=float, default=120)

    sub.add_parser("which").set_defaults(fn=cmd_which)
    sub.add_parser("import").set_defaults(fn=cmd_import)
    sub.add_parser("check-data").set_defaults(fn=cmd_check_data)

    sp = sub.add_parser("test")
    sp.add_argument("filter", nargs="?")
    sp.add_argument("-v", "--verbose", action="store_true",
                    help="echo everything Godot prints, with a line for each test that passed")
    sp.add_argument("--timeout", type=float, default=300)
    sp.set_defaults(fn=cmd_test)

    sp = sub.add_parser("shot")
    scripted(sp, None)
    sp.add_argument("-o", "--out")
    sp.add_argument("--scale", type=int, default=1)
    sp.set_defaults(fn=cmd_shot)

    sp = sub.add_parser("state")
    scripted(sp, "new_game")
    sp.add_argument("--path", help="part of the state, e.g. queue/0 or money")
    sp.set_defaults(fn=cmd_state)

    sp = sub.add_parser("start")
    sp.add_argument("scenario", nargs="?")
    sp.add_argument("--live", action="store_true", help="let the clock run (default: paused)")
    sp.add_argument("--lang", help="language to show: ko, en, ... or pseudo (default: the system's)")
    sp.add_argument("--port", type=int, default=DEFAULT_PORT)
    sp.add_argument("--timeout", type=float, default=60)
    sp.set_defaults(fn=cmd_start)

    sp = sub.add_parser("stop")
    sp.add_argument("--port", type=int, default=DEFAULT_PORT)
    sp.set_defaults(fn=cmd_stop)

    sp = sub.add_parser("cmd")
    sp.add_argument("name")
    sp.add_argument("args", nargs="*")
    sp.add_argument("--port", type=int, default=DEFAULT_PORT)
    sp.add_argument("--timeout", type=float, default=60)
    sp.set_defaults(fn=cmd_cmd)

    sp = sub.add_parser("act")
    sp.add_argument("type")
    sp.add_argument("args", nargs="*")
    sp.add_argument("--port", type=int, default=DEFAULT_PORT)
    sp.add_argument("--timeout", type=float, default=60)
    sp.set_defaults(fn=cmd_act)

    sp = sub.add_parser("log")
    sp.add_argument("-n", "--lines", type=int, default=40)
    sp.set_defaults(fn=cmd_log)

    sp = sub.add_parser("run")
    sp.add_argument("rest", nargs=argparse.REMAINDER)
    sp.set_defaults(fn=cmd_run)

    sub.add_parser("editor").set_defaults(fn=cmd_editor)

    a = p.parse_args()
    a.fn(a)


if __name__ == "__main__":
    main()
