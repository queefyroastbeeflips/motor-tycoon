"""C174: every one-line print() in src starts with a [Tag], so logs stay searchable."""
import glob
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


class PrintTagTest(unittest.TestCase):
    def test_prints_are_tagged(self):
        bad = []
        for path in glob.glob(os.path.join(ROOT, "src", "**", "*.luau"), recursive=True):
            for i, line in enumerate(open(path, encoding="utf-8"), 1):
                m = re.match(r"\s*print\((.+)", line)
                if m and not re.match(r'((string[.]format)?[(]){0,2}"[[]', m.group(1)):
                    bad.append(os.path.relpath(path, ROOT) + ":" + str(i))
        self.assertEqual(bad, [], "untagged print")


if __name__ == "__main__":
    unittest.main()
