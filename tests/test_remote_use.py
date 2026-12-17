"""C173: every name in Remotes.NAMES is used by at least one server and one client script (no dead remotes)."""
import glob
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def read_all(pattern):
    return "".join(open(f, encoding="utf-8").read() for f in glob.glob(os.path.join(ROOT, pattern), recursive=True))


class RemoteUseTest(unittest.TestCase):
    def test_every_remote_is_used(self):
        text = open(os.path.join(ROOT, "src", "shared", "Remotes.luau"), encoding="utf-8").read()
        block = text[text.index("Remotes.NAMES = {"):]
        block = block[: block.index("\n}")]
        names = re.findall(r'^\s*"(\w+)",', block, re.M)
        self.assertGreater(len(names), 40)
        server = read_all("src/server/**/*.luau")
        client = read_all("src/client/**/*.luau")
        dead = [n for n in names if n not in server and n not in client]
        self.assertEqual(dead, [], "remotes nobody uses")

    def test_names_unique(self):
        text = open(os.path.join(ROOT, "src", "shared", "Remotes.luau"), encoding="utf-8").read()
        block = text[text.index("Remotes.NAMES = {"):]
        block = block[: block.index("\n}")]
        names = re.findall(r'^\s*"(\w+)",', block, re.M)
        self.assertEqual(len(names), len(set(names)))


if __name__ == "__main__":
    unittest.main()
