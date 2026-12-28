# AI Tuner (Omarchy plugin)

Pick what you want from a local AI model. The plugin loads the setup that delivers it.

![The AI Tuner panel](preview.png)

There are three choices and no engine settings:

- **What matters most:** Fastest, Balanced or Smartest.
- **How much it can read at once:** 200K, 256K, 500K or 1M tokens.
- **Keep room for other apps:** leaves about 8 GB of memory free.

The panel shows which setup it picked, why, and how fast it is. **Load this** switches to it, and
**Unload** gives the graphics card back for games or Blender. Arrow keys and Enter work too.

**The setups were measured on one PC:** an RTX 4080 16 GB with 32 GB RAM. On other hardware the
speeds will differ and some setups may not load. The evidence is in [RESULTS.md](RESULTS.md).

## Install

```bash
omarchy plugin add https://github.com/D05Col/omarchy-ai-tuner.git --enable
```

It switches between two models, which you install yourself (about 75 GB of downloads):

1. **Qwen4-35B-A3B** runs in [Strata](https://github.com/Niko1221/Strata#install):

   ```bash
   strata install --family qwen4-35b-a3b --model GSQ-RCO-Q4_K_S --context 262144 --yes --no-start
   ```

2. **Muse Glimmer 1.5 30B** runs in [LM Studio](https://lmstudio.ai), with llama.cpp engine 2.90.0 or
   newer. Put these files in `~/.lmstudio/models/<owner>/<repository>/`:

   | Repository | File |
   |---|---|
   | [ISTA-DASLab/Muse-Glimmer-1.5-30B-GSQ-RCO-GGUF](https://huggingface.co/ISTA-DASLab/Muse-Glimmer-1.5-30B-GSQ-RCO-GGUF) | `Muse-Glimmer-1.5-30B-GSQ-RCO-IQ3_S.gguf` |
   | same | `dflash-Muse-Glimmer-1.5-30B-Q4_K.gguf` (the drafter) |
   | [unsloth/Muse-Glimmer-1.5-30B-GGUF](https://huggingface.co/unsloth/Muse-Glimmer-1.5-30B-GGUF) | `Muse-Glimmer-1.5-30B-UD-Q4_K_XL.gguf` (only for Smartest at 200K) |

## What it picks

| | 200K | 256K | 500K | 1M |
|---|---|---|---|---|
| **Fastest** | Qwen4 256K | Qwen4 256K | Qwen4 512K | Qwen4 1M |
| **Balanced** | Muse Q3 200K | Muse Q3 256K | Qwen4 512K | Qwen4 1M |
| **Smartest** | Muse Q4 200K | Muse Q3 256K | Muse Q3 512K | Qwen4 1M |

"Balanced" is the most capable setup that writes code at 100 tokens a second or more. With room for
other apps turned off, Fastest uses all the memory at 200K and 256K. Qwen4 at 512K and 1M needs
other apps closed either way, and the panel says so.

## Good to know

- **Switching unloads whatever model is loaded** in Strata or LM Studio, including ones you loaded
  yourself. Only one fits on the card.
- It checks free memory first, and leaves the current model alone if the new one would not fit.
- Apps connect to the address shown in the panel: port 8080 for Qwen4, 1234 for Muse.
- If LM Studio's server is off, it is started for this PC only.
- It writes LM Studio entries named `local/muse-…` and Strata presets named `AI Tuner …`. Goals are
  kept in `~/.local/state/ai-tuner`. It downloads nothing and talks only to `127.0.0.1`.

The same choices work from a terminal:

```bash
bin/ai-tuner set priority=fastest context=500 room=off
bin/ai-tuner apply
```

To tune for other hardware, edit the `SETUPS` table in `bin/ai-tuner` with your own measurements.

## Tests

```bash
python3 -m unittest
```
