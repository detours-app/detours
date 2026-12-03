"""Verify batch selection and actual concurrent process supervision."""

import asyncio
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "resources/scripts"))
from test_batches import Batch, batch_command, execute_batches, make_plan, select_batches, source_hash, validate_inputs  # noqa: E402


class TestBatchPlanTests(unittest.TestCase):
    def setUp(self):
        self.inventory = [
            "DetoursTests.PaneTabTests/testRestoredTab",
            "DetoursTests.WindowsPathTests/testDriveRoot",
            "DetoursTests.WindowsRemoteLiveTests/testConnect",
            "DetoursTests.RemoteHostSessionLiveTests/testWindowsReconnect",
            "DetoursTests.RemoteHostSessionLiveTests/testUnixReconnect",
            "DetoursTests.RemoteIntegrationTests/testIntelMacListDirectory",
            "DetoursProcessTests.PipeDrainTests/testDrain",
            "DetoursTests.DirectoryLoaderTests/loadsDirectory()",
            "DetoursTests.ClipboardManagerTests/testCopy",
            "DetoursTests.WindowsArchiveScriptTests/testRarCapabilitiesDoNotChangeOtherFormats",
        ]

    def testEveryDiscoveredTestHasOneAssignment(self):
        assigned = [test for batch in make_plan(self.inventory) for test in batch.tests]
        self.assertCountEqual(assigned, self.inventory)
        self.assertEqual(len(assigned), len(set(assigned)))

    def testNormalExcludesWindowsSpecificTestsAndGUI(self):
        batches = select_batches(make_plan(self.inventory), "normal")
        selected = {test for batch in batches for test in batch.tests}
        self.assertNotIn("DetoursTests.WindowsPathTests/testDriveRoot", selected)
        self.assertIn("DetoursTests.RemoteHostSessionLiveTests/testUnixReconnect", selected)
        self.assertFalse(any("testWindowsReconnect" in test for test in selected))
        self.assertFalse(any("WindowsRemoteLiveTests" in test or "ClipboardManagerTests" in test for test in selected))

    def testWindowsExplicitSelectionIncludesMixedClassMethods(self):
        batches = select_batches(make_plan(self.inventory), "windows")
        self.assertEqual(len(batches), 2)
        self.assertCountEqual([test for batch in batches for test in batch.tests],
                              [self.inventory[1], self.inventory[2], self.inventory[3], self.inventory[9]])

    def testMalformedOrDuplicateInventoryCannotLoseCoverage(self):
        for rows in [["not a test"], [], [self.inventory[0], self.inventory[0]]]:
            with self.subTest(rows=rows), self.assertRaises(ValueError):
                make_plan(rows)

    def testCompiledHashTracksAccentAssetsButIgnoresDocs(self):
        with tempfile.TemporaryDirectory() as scratch:
            root = Path(scratch)
            subprocess.run(["git", "init", "--quiet", str(root)], check=True)
            asset = root / "resources/icons/Assets.xcassets/AccentColor.colorset/Contents.json"
            asset.parent.mkdir(parents=True)
            asset.write_text('{"colors": []}')
            document = root / "README.md"
            document.write_text("First document")
            subprocess.run(["git", "add", "resources", "README.md"], cwd=root, check=True)
            original = source_hash(root)
            document.write_text("Changed document")
            self.assertEqual(original, source_hash(root))
            asset.write_text('{"colors": [{"color": "teal"}]}')
            self.assertNotEqual(original, source_hash(root))

    def testFilterRetainsOnlyNamedTests(self):
        batches = select_batches(make_plan(self.inventory), "normal", "PaneTabTests/")
        self.assertEqual([test for batch in batches for test in batch.tests], [self.inventory[0]])
        with self.assertRaises(ValueError):
            select_batches(make_plan(self.inventory), "core", "doesNotExist")

    def testSwiftTestingSelectionUsesItsRuntimeIdentifier(self):
        import re
        command = batch_command(Batch("swift-testing", [self.inventory[7]], "swift-testing"))
        self.assertIn("--enable-swift-testing", command)
        self.assertRegex("DetoursTests.DirectoryLoaderTests/loadsDirectory()/Fixture.swift:12:3", command[-1])
        self.assertIsNone(re.search(command[-1], "DetoursTests.DirectoryLoaderTests/anotherMethod()"))

    def testMissingReferenceIsRefusedOnlyForTheSelectedFixtureCheck(self):
        validate_inputs([Batch("core", [self.inventory[0]])], {})
        required = Batch("core", ["DetoursTests.RarFixtureTests/testPinnedInputsMatchIndependentReferences"])
        with self.assertRaisesRegex(ValueError, "DETOURS_RAR_REFERENCE_7ZZ"):
            validate_inputs([required], {})
        validate_inputs([required], {"DETOURS_RAR_REFERENCE_7ZZ": "/usr/bin/true"})


class TestBatchExecutionTests(unittest.TestCase):
    def run_batches(self, batches, directory, factory, jobs=2):
        return asyncio.run(execute_batches(batches, directory, jobs=jobs, command_factory=factory,
                                           emit=lambda *args, **kwargs: None, timeout=5))

    @staticmethod
    def command(source):
        return ["uv", "run", "--no-project", "python", "-u", "-c", source]

    def testIndependentBatchesReallyOverlap(self):
        with tempfile.TemporaryDirectory() as temporary:
            directory = Path(temporary)

            def factory(batch):
                peer = "second" if batch.name == "first" else "first"
                return self.command(
                    "import pathlib,time\n"
                    f"root=pathlib.Path({temporary!r})\n"
                    f"(root/{batch.name!r}).touch()\n"
                    "deadline=time.monotonic()+2\n"
                    f"while not (root/{peer!r}).exists():\n"
                    " if time.monotonic()>deadline: raise RuntimeError('Batches did not overlap')\n"
                    " time.sleep(0.01)\n"
                    "print(\"Test Case 'fixture' passed (0.010 seconds).\",flush=True)\n"
                )

            result = self.run_batches([Batch("first", ["one"]), Batch("second", ["two"])], directory, factory)
            self.assertTrue(result["passed"])
            self.assertEqual(sum(row["passed"] for row in result["batches"]), 2)

    def testSharedResourcesDoNotOverlap(self):
        with tempfile.TemporaryDirectory() as temporary:
            directory = Path(temporary)

            def factory(batch):
                return self.command(
                    "import os,pathlib,time\n"
                    f"lock=pathlib.Path({str(directory / 'exclusive')!r})\n"
                    "fd=os.open(lock,os.O_CREAT|os.O_EXCL|os.O_WRONLY)\n"
                    "time.sleep(0.05)\nos.close(fd)\nlock.unlink()\n"
                    "print(\"Test Case 'fixture' passed (0.050 seconds).\",flush=True)\n"
                )

            batches = [Batch("one", ["one"], resource="shared"), Batch("two", ["two"], resource="shared")]
            self.assertTrue(self.run_batches(batches, directory, factory)["passed"])

    def testFailureIsVisibleBeforeTheProcessCanFinish(self):
        with tempfile.TemporaryDirectory() as temporary:
            directory = Path(temporary)
            result = self.run_batches([Batch("failed", ["one"]), Batch("later", ["two"])], directory,
                                      lambda batch: self.command(
                                          "import time\nprint(\"Test Case 'fixture' failed (0.010 seconds).\",flush=True)\n"
                                          f"time.sleep(2)\nopen({str(directory / 'hidden-finish')!r},'w').close()\n"
                                      ), jobs=1)
            self.assertFalse(result["passed"])
            self.assertEqual(result["notRun"], ["later"])
            self.assertFalse((directory / "hidden-finish").exists())
            self.assertIn("failed", result["batches"][0]["diagnostic"])

    def testZeroExitWithoutTestResultsCannotPass(self):
        with tempfile.TemporaryDirectory() as temporary:
            result = self.run_batches([Batch("empty", ["one"])], Path(temporary),
                                      lambda batch: self.command("print('nothing ran')"))
            self.assertFalse(result["passed"])
            self.assertEqual(result["batches"][0]["passed"], 0)
            self.assertEqual(json.loads((Path(temporary) / "result.json").read_text())["passed"], False)

    def testFailureReapsAChildInAnotherProcessGroup(self):
        with tempfile.TemporaryDirectory() as temporary:
            directory = Path(temporary)
            child_file = directory / "child.pid"
            result = self.run_batches([Batch("failed", ["one"])], directory,
                                      lambda batch: self.command(
                                          "import subprocess,pathlib,time\n"
                                          "child=subprocess.Popen(['/bin/sleep','60'],start_new_session=True)\n"
                                          f"pathlib.Path({str(child_file)!r}).write_text(str(child.pid))\n"
                                          "print(\"Test Case 'fixture' failed (0.010 seconds).\",flush=True)\n"
                                          "time.sleep(2)\n"
                                      ))
            self.assertFalse(result["passed"])
            child = int(child_file.read_text())
            with self.assertRaises(ProcessLookupError):
                os.kill(child, 0)


if __name__ == "__main__":
    unittest.main()
