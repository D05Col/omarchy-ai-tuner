import importlib.machinery
import importlib.util
import itertools
import json
import tempfile
import unittest
from pathlib import Path

loader = importlib.machinery.SourceFileLoader("ai_tuner", str(Path(__file__).parent / "bin/ai-tuner"))
t = importlib.util.module_from_spec(importlib.util.spec_from_loader("ai_tuner", loader))
loader.exec_module(t)


def goals(p, c, r):
    return {"priority": p, "context": c, "room": r}


class Pick(unittest.TestCase):
    def test_every_combination_reads_enough(self):
        for combo in itertools.product(*t.GOALS.values()):
            key, why = t.pick(goals(*combo))
            self.assertGreaterEqual(t.SETUPS[key]["ctx"], t.CONTEXT_TOKENS[combo[1]], combo)
            self.assertTrue(why)

    def test_room_is_kept_or_the_user_is_told(self):
        for p, c in itertools.product(t.GOALS["priority"], t.GOALS["context"]):
            key, why = t.pick(goals(p, c, "on"))
            self.assertTrue(t.SETUPS[key]["left"] >= t.ROOM_GB or "close them" in why, (p, c, key))

    def test_expected_choices(self):
        for combo, want in {
            ("fastest", "256", "on"): "qwen-256k", ("fastest", "256", "off"): "qwen-256k-max",
            ("balanced", "200", "on"): "muse-q3-200k", ("balanced", "256", "on"): "muse-q3-256k",
            ("balanced", "500", "on"): "qwen-512k", ("balanced", "1000", "off"): "qwen-1m",
            ("smartest", "200", "on"): "muse-q4-200k", ("smartest", "500", "on"): "muse-q3-512k",
        }.items():
            self.assertEqual(t.pick(goals(*combo))[0], want, combo)


class State(unittest.TestCase):
    def test_bad_state_falls_back_to_defaults(self):
        with tempfile.TemporaryDirectory() as d:
            t.STATE = Path(d)
            for text in ("not json", '{"priority": "<img src=x>", "context": 5}'):
                (t.STATE / "state.json").write_text(text)
                self.assertEqual(t.read_state()[0], t.DEFAULTS)

    def test_probe_only_trusts_what_is_loaded(self):
        real = t.get_json
        try:
            t.get_json = lambda url: [{"id": t.QWEN_ID, "context_length": 262144}] if "8080" in url else []
            self.assertEqual(t.probe("qwen-256k-max"), "qwen-256k-max")
            self.assertEqual(t.probe("muse-q3-256k"), "qwen-256k")
            t.get_json = lambda url: [{"id": "someone/else", "state": "loaded"}] if "1234" in url else []
            self.assertEqual(t.probe("muse-q3-256k"), "other")
            t.get_json = lambda url: []
            self.assertIsNone(t.probe("muse-q3-256k"))
        finally:
            t.get_json = real


class VirtualModel(unittest.TestCase):
    def test_settings_reach_lm_studio(self):
        with tempfile.TemporaryDirectory() as d:
            t.LMS = Path(d)
            for key in (k for k, s in t.SETUPS.items() if s["engine"] == "lms"):
                t.write_virtual_model(key)
                text = (t.LMS / "hub/models/local" / key / "model.yaml").read_text()
                m = json.loads(text.split("\n", 1)[1])
                load = {f["key"]: f["value"] for f in m["config"]["load"]["fields"]}
                self.assertEqual(load["llm.load.contextLength"], t.SETUPS[key]["ctx"])
                flags = [p["key"] for p in load["llm.load.llama.argumentsOverride"]["overrideParameters"]]
                self.assertEqual("--spec-type" in flags, t.SETUPS[key]["draft"])


if __name__ == "__main__":
    unittest.main()
