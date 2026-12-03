"""Run existing Detours tests in bounded batches on Foundry."""

import argparse
import asyncio
import hashlib
import json
import os
import re
import signal
import socket
import subprocess
import sys
import time
from dataclasses import dataclass, field
from pathlib import Path

PROJECT = Path(__file__).resolve().parents[2]
STORAGE = PROJECT / ".build" / "test-batches"
GUI_CLASSES = {"ClipboardManagerTests", "DroppablePathControlTests"}
WINDOWS_CLASSES = {
    "WindowsAcceptedOperationLiveTests", "WindowsRemoteLiveTests",
    "WindowsOperationFilesystemLiveTests", "WindowsOperationJournalLiveTests",
    "WindowsOperationManifestLiveTests",
}
WINDOWS_METHODS = {"WindowsArchiveScriptTests/testRarCapabilitiesDoNotChangeOtherFormats"}
PROVIDER_CLASSES = {"RemoteIntegrationTests", "RemoteHostSessionLiveTests", "NonUTF8FilenameTests"}
NORMAL = {"core", "support", "swift-testing", "mac-linux", "intel-mac"}
CASE = re.compile(r"^([\w.]+)/([^\s]+)$")
PASSED = re.compile(r"Test Case '([^']+)' passed \(([\d.]+) seconds\)")
FAILED = re.compile(r"Test Case .* (?:failed|skipped)|:[0-9]+: error:|✘.*(?:failed|skipped)")
SWIFT_PASSED = re.compile(r"Test run with (\d+) tests? .*passed")


@dataclass
class Batch:
    name: str
    tests: list[str] = field(default_factory=list)
    library: str = "xctest"
    resource: str = ""


def make_plan(lines):
    """Assign every discovered test once with Windows coverage separate."""
    batches = {name: Batch(name) for name in [
        "core", "support", "swift-testing", "mac-linux", "intel-mac", "windows-unit", "windows", "gui",
    ]}
    batches["swift-testing"].library = "swift-testing"
    batches["mac-linux"].resource = "unix-hosts"
    batches["intel-mac"].resource = "intel-host"
    batches["windows"].resource = "windows-host"
    batches["gui"].library = "gui"
    seen = set()
    for line in lines:
        identifier = line.strip()
        match = CASE.fullmatch(identifier)
        if not match:
            if identifier and not identifier.startswith(("Building", "Build ", "[", "◇", "↳")):
                raise ValueError(f"Unrecognized test inventory entry {identifier}")
            continue
        if identifier in seen:
            raise ValueError(f"Duplicate test inventory entry {identifier}")
        seen.add(identifier)
        suite, method = match.groups()
        module, _, class_name = suite.partition(".")
        if not class_name:
            raise ValueError(f"Missing test module in {identifier}")
        if method.endswith(")"):
            name = "swift-testing"
        elif class_name in GUI_CLASSES:
            name = "gui"
        elif class_name in WINDOWS_CLASSES or f"{class_name}/{method}" in WINDOWS_METHODS or (
            class_name == "RemoteHostSessionLiveTests" and "Windows" in method
        ):
            name = "windows"
        elif class_name.startswith(("Windows", "PowerShell")) or "Windows" in method:
            name = "windows-unit"
        elif module == "DetoursProcessTests":
            name = "support"
        elif class_name in PROVIDER_CLASSES:
            name = "intel-mac" if "IntelMac" in method else "mac-linux"
        else:
            name = "core"
        batches[name].tests.append(identifier)
    if not seen:
        raise ValueError("No discovered tests")
    return [batch for batch in batches.values() if batch.tests]


def source_hash(project):
    paths = subprocess.check_output(["git", "ls-files", "-z"], cwd=project).split(b"\0")
    digest = hashlib.sha256()
    for raw in sorted(path for path in paths if path):
        path = os.fsdecode(raw)
        compiled = path.endswith((".swift", ".c", ".cpp", ".h", ".m", ".mm", ".entitlements"))
        runtime_asset = path.startswith(("resources/PreviewAssets/", "resources/icons/Detours.icon/", "resources/icons/Assets.xcassets/"))
        build_input = path in {"VERSION", "resources/scripts/build.sh", "resources/scripts/build-server-linux.sh",
                               "resources/scripts/build-server-darwin.sh", "resources/scripts/server-cache-hash.sh"}
        if not (compiled or runtime_asset or build_input):
            continue
        file = project / path
        if file.is_file():
            digest.update(raw + b"\0" + file.read_bytes())
    return digest.hexdigest()


def select_batches(plan, profile, pattern=None):
    selected = NORMAL if profile == "normal" else {profile}
    if profile == "windows":
        selected = {"windows-unit", "windows"}
    if profile == "all":
        selected = NORMAL | {"windows-unit", "windows"}
    matcher = re.compile(pattern) if pattern else None
    result = []
    for batch in plan:
        if batch.name not in selected:
            continue
        tests = [test for test in batch.tests if matcher is None or matcher.search(test)]
        if tests:
            result.append(Batch(batch.name, tests, batch.library, batch.resource))
    if not result:
        raise ValueError("The selection contains no tests")
    return result


def batch_command(batch, project=PROJECT):
    if batch.library == "swift-testing":
        pattern = "^(?:" + "|".join(re.escape(test) for test in batch.tests) + ")(?:/|$)"
        return ["swift", "test", "--skip-build", "--disable-xctest", "--enable-swift-testing", "--filter", pattern]
    modules = {test.split(".", 1)[0] for test in batch.tests}
    if len(modules) != 1:
        raise ValueError(f"Mixed XCTest products in {batch.name}")
    bundle = project / ".build" / "debug" / (next(iter(modules)) + ".xctest")
    if not bundle.is_dir():
        raise ValueError(f"Missing compiled test bundle {bundle}")
    return ["xcrun", "xctest", "-XCTest", ",".join(batch.tests), str(bundle)]


def validate_inputs(batches, environment):
    selected = {test for batch in batches for test in batch.tests}
    if any("RarFixtureTests/testPinnedInputsMatchIndependentReferences" in test for test in selected):
        reference = environment.get("DETOURS_RAR_REFERENCE_7ZZ")
        if not reference or not Path(reference).is_file() or not os.access(reference, os.X_OK):
            raise ValueError("Set DETOURS_RAR_REFERENCE_7ZZ to the qualified full 7-Zip executable before this selection")


async def terminate_tree(process):
    rows = subprocess.check_output(["ps", "-Ao", "pid=,ppid="], text=True).splitlines()
    parents = {int(row.split()[0]): int(row.split()[1]) for row in rows}
    owned = [process.pid]
    for parent in owned:
        owned.extend(pid for pid, ancestor in parents.items() if ancestor == parent and pid not in owned)
    for child in reversed(owned):
        for action in (signal.SIGTERM, signal.SIGCONT):
            try:
                os.kill(child, action)
            except ProcessLookupError:
                pass
    try:
        await asyncio.wait_for(process.wait(), timeout=3)
    except TimeoutError:
        pass
    for child in reversed(owned):
        try:
            os.kill(child, signal.SIGKILL)
        except ProcessLookupError:
            pass
    await process.wait()


async def execute_batches(batches, directory, jobs=2, command_factory=batch_command, emit=print, timeout=600):
    """Run independent products concurrently and keep shared host work serial."""
    semaphore = asyncio.Semaphore(jobs)
    locks = {}
    results = []
    failed = asyncio.Event()
    started = time.monotonic()

    async def execute(batch):
        async with semaphore:
            if failed.is_set():
                return
            lock = locks.setdefault(batch.resource, asyncio.Lock()) if batch.resource else asyncio.Lock()
            async with lock:
                if failed.is_set():
                    return
                began = time.monotonic()
                emit(f"RUN {batch.name} {len(batch.tests)} tests", flush=True)
                command = command_factory(batch)
                log = directory / (batch.name + ".log")
                environment = os.environ.copy()
                for key in list(environment):
                    if key.startswith(("DOPPLER_", "CODESIGN_", "NOTARY_", "APPLE_DEVELOPER_")):
                        del environment[key]
                process = await asyncio.create_subprocess_exec(
                    *command, cwd=PROJECT, env=environment, stdout=asyncio.subprocess.PIPE,
                    stderr=asyncio.subprocess.STDOUT, stdin=asyncio.subprocess.DEVNULL, start_new_session=True,
                )
                cases = []
                diagnostic = None
                swift_count = 0

                async def heartbeat():
                    while process.returncode is None:
                        await asyncio.sleep(30)
                        if process.returncode is None:
                            elapsed = time.monotonic() - began
                            emit(f"PROGRESS {batch.name} {len(cases)} passed {elapsed:.0f}s", flush=True)

                async def read_output():
                    nonlocal diagnostic, swift_count
                    with log.open("w") as output:
                        async for raw in process.stdout:
                            line = raw.decode(errors="replace").rstrip()
                            output.write(line + "\n")
                            output.flush()
                            passed = PASSED.search(line)
                            if passed:
                                cases.append({"test": passed[1], "seconds": float(passed[2])})
                            swift_passed = SWIFT_PASSED.search(line)
                            if swift_passed:
                                swift_count = int(swift_passed[1])
                            if FAILED.search(line) and diagnostic is None:
                                diagnostic = line
                                failed.set()
                                emit(f"FAIL {batch.name} {line}", flush=True)
                                await terminate_tree(process)
                            elif batch.library == "swift-testing" and "Test run with" in line:
                                emit(f"{batch.name} {line}", flush=True)

                ticker = asyncio.create_task(heartbeat())
                try:
                    await asyncio.wait_for(read_output(), timeout=timeout)
                    code = await process.wait()
                except (TimeoutError, asyncio.CancelledError):
                    await terminate_tree(process)
                    failed.set()
                    raise
                finally:
                    ticker.cancel()
                    await asyncio.gather(ticker, return_exceptions=True)
                seconds = round(time.monotonic() - began, 3)
                completed = swift_count if batch.library == "swift-testing" else len(cases)
                if not diagnostic and (completed < len(batch.tests) or (batch.library == "xctest" and completed != len(batch.tests))):
                    diagnostic = f"Selected {len(batch.tests)} tests but recorded {completed} passes"
                    emit(f"FAIL {batch.name} {diagnostic}", flush=True)
                if code or diagnostic:
                    failed.set()
                result = {"batch": batch.name, "selected": len(batch.tests), "passed": completed, "code": code,
                          "seconds": seconds, "cases": cases, "diagnostic": diagnostic}
                results.append(result)
                emit(f"{'FAIL' if code or diagnostic else 'PASS'} {batch.name} {seconds:.3f}s", flush=True)

    normal = [batch for batch in batches if not batch.name.startswith("windows")]
    windows = [batch for batch in batches if batch.name.startswith("windows")]
    await asyncio.gather(*(execute(batch) for batch in normal))
    if not failed.is_set():
        await asyncio.gather(*(execute(batch) for batch in windows))
    summary = {"passed": not failed.is_set(), "seconds": round(time.monotonic() - started, 3),
               "batches": results, "notRun": [batch.name for batch in batches
                                             if batch.name not in {row["batch"] for row in results}]}
    (directory / "result.json").write_text(json.dumps(summary, indent=2) + "\n")
    return summary


def prepare_build():
    STORAGE.mkdir(parents=True, exist_ok=True)
    subprocess.run([str(PROJECT / "resources/scripts/build.sh"), "--debug", "--no-install"], cwd=PROJECT, check=True)
    result = subprocess.run(["swift", "test", "list"], cwd=PROJECT, check=True, stdout=subprocess.PIPE, text=True)
    inventory = result.stdout
    make_plan(inventory.splitlines())
    (STORAGE / "tests.list").write_text(inventory)
    (STORAGE / "build.json").write_text(json.dumps({"sourceHash": source_hash(PROJECT)}) + "\n")
    print("PASS one shared build and complete test inventory", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=["build", "plan", "run"])
    parser.add_argument("--profile", choices=sorted(NORMAL | {"normal", "windows-unit", "windows", "all"}), default="normal")
    parser.add_argument("--filter", help="Select existing tests by regular expression")
    parser.add_argument("--jobs", type=int, default=2, help="Maximum independent batches, default 2")
    args = parser.parse_args(None if len(sys.argv) > 1 else ["--help"])
    if socket.gethostname().split(".")[0].lower() != "foundry":
        parser.error("Builds and test execution belong on Foundry")
    if not 1 <= args.jobs <= 4:
        parser.error("Choose between one and four concurrent batches")
    if args.command == "build":
        prepare_build()
        return 0
    manifest = json.loads((STORAGE / "build.json").read_text())
    if manifest["sourceHash"] != source_hash(PROJECT):
        parser.error("The compiled tests are stale. Run the build command once")
    plan = make_plan((STORAGE / "tests.list").read_text().splitlines())
    batches = select_batches(plan, args.profile, args.filter)
    chosen = {batch.name for batch in batches}
    for batch in plan:
        print(f"{'SELECT' if batch.name in chosen else 'SEPARATE'} {batch.name} {len(batch.tests)} tests", flush=True)
    if args.command == "plan":
        return 0
    validate_inputs(batches, os.environ)
    directory = STORAGE / (time.strftime("%Y%m%d-%H%M%S") + f"-{os.getpid()}")
    directory.mkdir()
    result = asyncio.run(execute_batches(batches, directory, jobs=args.jobs))
    print(f"RESULT {'PASS' if result['passed'] else 'FAIL'} {result['seconds']:.3f}s {directory / 'result.json'}", flush=True)
    return 0 if result["passed"] else 1


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        print(f"ERROR {error}", file=sys.stderr)
        sys.exit(1)
