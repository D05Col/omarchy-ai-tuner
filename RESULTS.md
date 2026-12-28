# Results behind the choices

Measured on 27 and 28 December 2026. Every setup in `bin/ai-tuner` comes from these tables.

**PC:** RTX 4080 16 GB (driver 620.85), Ryzen 7 7700X, 32 GB RAM, Omarchy.
**Engines:** Strata 0.1.96 (engine 0.1.94) and LM Studio's llama.cpp 2.90.0 (build b13632).

**Method:** one model and one request at a time. "Code" is 700 tokens of a game in HTML, "prose" is 400
tokens of advice, both timed after the first token. Most figures are one or two runs, so treat gaps under
about 10% as noise. The desktop was otherwise idle.

## The eight setups

Speeds are tokens per second. "Reading" is a long prompt read for the first time. "Free RAM" is what was left.

| Setup | Weights | Context memory | Drafter | Code | Prose | Reading | GPU memory | Free RAM |
|---|---|---|---|---|---|---|---|---|
| Qwen4 256K | Q4_K_S | 8-bit | built in | 188 | 138 | 6,000 | 14.9 GB | 8 GB |
| Qwen4 256K, all memory | Q4_K_S | 8-bit | built in | 248 | 176 | 5,900 | 15.4 GB | 2.5 GB |
| Qwen4 512K | Q4_K_S | 8-bit | built in | 178 | 136 | 4,600–4,900 | 14.9 GB | 5 GB |
| Qwen4 1M | Q4_K_S | 4-bit | built in | 134 | 115 | 3,200–3,300 | 14.9 GB | 4.5 GB |
| Muse 200K | IQ3_S | 8-bit | DFlash | 147 | 73 | 1,520 | 15.7 GB | 25 GB |
| Muse 256K | IQ3_S | 4-bit | DFlash | 150 | 72 | 1,400 | 15.3 GB | 25 GB |
| Muse 512K | IQ3_S | 4-bit | none | 53 | 54 | 2,000 | 14.5 GB | 25 GB |
| Muse Q4 200K | Q4_K_XL | 4-bit | none | 15 | 16 | 980 | 15.2 GB | 26 GB |

GPU memory includes about 0.9 GB for the desktop. The last two reading speeds are from a 53,000-token
prompt; the others are from prompts that nearly filled the window. Every setup found one fact hidden in
its long prompt.

## Does it still get things right in a long document?

A harder test: 40 look-ups among thousands of near-identical records, and the final value of 10 numbers
that each change 12 times through the document.

| Model | Tokens | Context memory | Drafter | Look-ups | Changing values |
|---|---|---|---|---|---|
| Muse Q3 | 78,000 | 8-bit | on | 40/40 | 9/10 |
| Muse Q3 | 183,000 | 8-bit | on | 37/40 | 8/10 |
| Muse Q3 | 183,000 | 8-bit keys, 4-bit values | on | 38/40 | 5/10 |
| Muse Q3 | 183,000 | 4-bit | on | 39/40 | 9/10 |
| Muse Q3 | 183,000 | 8-bit | off | 37/40 | 8/10 |
| Muse Q3 | 183,000 | 4-bit | off | 37/40 | 4/10 |
| Qwen4 Q4 | 55,000 | 4-bit | on | 40/40 | 9/10 |
| Qwen4 Q4 | 180,000 | 4-bit | on | 40/40 | 9/10 |
| Qwen4 Q4 | 466,000 | 4-bit | on | 40/40 | 8/10 |
| Qwen4 Q4 | 466,000 | 8-bit | on | 40/40 | 8/10 |
| Qwen4 Q4 | 948,000 | 4-bit | on | 39/40 | 6/10 |

- **4-bit context memory and the drafter did no visible harm.** The changing-values score is only out of
  10 and jumps around, so it cannot separate settings that are close.
- **Finding things holds up to nearly 1M tokens in Qwen4.** Keeping track of things that change does not
  hold up as well.
- This tests recall, not reasoning. The Muse and Qwen4 documents were built the same way but were not identical.

## What was tried and rejected

| Setup | Result | Lesson |
|---|---|---|
| Muse Q3 200K, no drafter | 49 code, 50 prose | The drafter triples code speed |
| Muse Q3 200K, drafter, default batch size | Ran out of GPU memory | Batches of 256 fixed it |
| Muse Q3 200K, drafter, 4 layers' feed-forward weights in RAM | 49 code, 23 prose | Keep every layer on the GPU |
| Muse Q3 200K, drafter, 6 in RAM | 38–43 code, 17 prose | Same |
| Muse Q4 200K, drafter, 11 or 16 in RAM | Ran out of GPU memory | Q4 and the drafter do not fit together |
| Muse Q4 200K, drafter, 22 in RAM | 22 code, 13 prose, 467 reading | Fits, but reads at half the speed |
| Muse Q4 200K, no drafter, 3 in RAM | Ran out of GPU memory | 6 is the least that worked; the plugin uses 7 |
| Muse Q4 200K, no drafter, 6 / 9 in RAM | 14 / 13 code, 16 / 13 prose | Q4 costs about 90% of the speed |
| Qwen4 512K, 10 GB kept free | 115 code, 102 prose | Too little RAM: parts were read from the SSD |
| Qwen4 1M, 8-bit context memory | 36 code, 25 prose, long prompt timed out | 1M needs 4-bit context memory |

The Muse Q3 rows here were timed while other files were downloading. The rest, and the eight chosen
setups, were timed afterwards.

## Published evidence

| Finding | Source |
|---|---|
| Muse 1.5 leads Qwen4 on the Artificial Analysis index (31 to 24) and Terminal-Bench 4.1 (35% to 22%) | [Artificial Analysis](https://artificialanalysis.ai/models/comparisons/muse-glimmer-1-5-vs-qwen4-35b-a3b) |
| Muse 1.5 leads on DeepSWE coding (74 to 63) and medical long-context reasoning (23.3 to 5.6); Qwen4 leads on factual reliability (2.0 to -5.9) | [Meta's model card](https://huggingface.co/meta-models/Muse-Glimmer-1.5-30B) |
| Muse IQ3_S keeps 98.8% of the full model's average score | [Quantiser's model card](https://huggingface.co/ISTA-DASLab/Muse-Glimmer-1.5-30B-GSQ-RCO-GGUF) |
| 4-bit context memory raised perplexity 8–12% on long documents (a different Qwen model) | [Strata docs](https://github.com/Niko1221/Strata/blob/main/docs/DETAILS.md) |
| 4-bit keys broke a small 1.5B model completely; 8-bit was lossless | [kvbits](https://github.com/v-code01/kvbits) |
| Muse's drafter can crash llama.cpp on 74K–190K prompts | [llama.cpp #36051](https://github.com/ggml-org/llama.cpp/issues/36051) |
| Muse's drafter sometimes corrupted tool calls on a Mac; another user could not reproduce it | [llama.cpp #35393](https://github.com/ggml-org/llama.cpp/issues/35393) |

No published benchmark was found for Muse at Q3 with 4-bit context memory and a drafter together, which
is why the recall test was run. The drafter did not crash in about a dozen prompts of 53,000 to 256,000
tokens here.

## Why the plugin chooses what it does

- **Muse ranks above Qwen4 for capability** because of the published scores. Within Muse, Q4 ranks above
  Q3, and 8-bit context memory above 4-bit. That order follows the published evidence; the recall test
  could not tell the two context formats apart.
- **Balanced needs at least 100 tokens a second on code.** Muse at 512K misses that, so Balanced moves to
  Qwen4 at 500K.
- **Qwen4 is the only choice at 1M.** Muse supports 1M, but that was not tried on this card.
- **Keep room for other apps** needs 7.5 GB of RAM left over.

## Not tested

Answer quality on real work, image input, several requests at once, and speed with a normal set of apps open.
Results that turned out to be invalid (a test that reached the wrong server, one that reused a document
saved by an earlier run, and prompts that were too long) were rerun and are not listed.
