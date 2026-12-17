"""C172: every client script that uses TweenService must also honour reduced motion."""
import glob
import os
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


class ReducedMotionTest(unittest.TestCase):
    def test_tween_users_check_reduced_motion(self):
        bad = []
        for path in glob.glob(os.path.join(ROOT, "src", "client", "*.luau")):
            text = open(path, encoding="utf-8").read()
            if "TweenService" in text and "educed" not in text:
                bad.append(os.path.basename(path))
        self.assertEqual(bad, [], "uses TweenService without a reduced-motion check")


if __name__ == "__main__":
    unittest.main()
