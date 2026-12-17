"""C176: every remote in Remotes.NAMES has a row in docs/REMOTES.md."""
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


class DocsRemotesTest(unittest.TestCase):
    def test_documented(self):
        text = open(os.path.join(ROOT, "src", "shared", "Remotes.luau"), encoding="utf-8").read()
        block = text[text.index("Remotes.NAMES = {"):]
        block = block[: block.index("\n}")]
        names = re.findall(r'^\s*"(\w+)",', block, re.M)
        doc = open(os.path.join(ROOT, "docs", "REMOTES.md"), encoding="utf-8").read()
        missing = [n for n in names if not re.search(r"\b" + n + r"\b", doc)]
        self.assertEqual(missing, [], "remotes missing from docs/REMOTES.md")


if __name__ == "__main__":
    unittest.main()
