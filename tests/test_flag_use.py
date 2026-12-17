"""C175: every flag in Flags.luau is read somewhere in src outside Flags.luau (no dead flags)."""
import glob
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


class FlagUseTest(unittest.TestCase):
    def test_every_flag_is_read(self):
        flags_path = os.path.join(ROOT, "src", "server", "Flags.luau")
        names = re.findall(r"^\t(\w+) = (?:true|false),", open(flags_path, encoding="utf-8").read(), re.M)
        self.assertGreater(len(names), 50)
        other = ""
        for p in glob.glob(os.path.join(ROOT, "src", "**", "*.luau"), recursive=True):
            if os.path.abspath(p) != os.path.abspath(flags_path):
                other += open(p, encoding="utf-8").read()
        # tradingKill is read inside Flags.luau itself (KILLED_BY), reviewed exception.
        dead = [n for n in names if n != "tradingKill" and not re.search(r"\b" + n + r"\b", other)]
        self.assertEqual(dead, [], "flags nothing reads")


if __name__ == "__main__":
    unittest.main()
