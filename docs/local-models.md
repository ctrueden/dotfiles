Local models
============

Each machine gets two roles, `qcode --tier smart` (the default) and
`qcode --tier fast`, pointing at named tiers. A tier is retired only when
another one beats it on every machine where it would be used. This file
records what was tried, and why it was kept or dropped.

Speed comes from `bin/agents/qbench` and quality from `bin/agents/qexam`;
their raw results are in `~/.local/state/qwen-local/{qbench,qexam}/`.

Machines
--------

| Machine       | Hardware                      | smart                                          | fast                                     |
|---------------|-------------------------------|------------------------------------------------|------------------------------------------|
| MacBook (odo) | M4 Max, 128 GB unified memory | `flash-large`                                  | `qwen4-35b-low`                          |
| Desktop       | NVIDIA RTX 3070, 8 GB VRAM    | `strata-coder`: Qwen3.8-Flash-Next-Coder IQ1_M | `strata-qwen4`: Qwen4-35B-A3B UD-Q4_K_XL |

Context must be 128k: 64k proved too small for real agentic work.

`qcode` starts and switches the desktop's models itself, through `strata
launch`. Switching takes about a minute, and Strata keeps serving afterwards,
until `qcode --stop`. The same two models are also available on Basalt, as
`basalt-coder` and `basalt-qwen4`, described [below](#basalt-2026-12-25).
`qbench` and `qexam` load a tier the same way, and by default measure the
machine's smart and fast roles. Earlier results for these models are named
`external-MODEL`. The `external` tier remains for other servers.
The desktop's smart model is a far smaller quant (IQ1_M, about 1.75 bits per
weight) than the MacBook's UD-Q3_K_XL, so the two smart roles are not equivalent.

`qcode --harness opencode` (or `QCODE_HARNESS=opencode`) runs OpenCode instead
of Qwen Code, on the same tiers, allowing it only the local model. Its opening
prompt is smaller (7.9k tokens against Qwen Code's 13k), which saves a few
seconds per session, but it is not measured by `qexam`. Its `--prompt` option
does not work there; `qcode --harness opencode -- run "..."` does.

`qcode` turns off Qwen Code's automatic memory. Before each prompt, it asked the
model which saved memories were relevant, for up to 30 seconds, while the prompt
waited, as these servers handle one request at a time. A 4B model used up the
limit in all three sessions checked; on Strata, it cost Qwen4 1 to 3 seconds and
Flash-Next-Coder 4 to 14.

MacBook measurements (2026-12-14)
---------------------------------

Speed, median of 3 (generation tok/s; prompt processing tok/s; memory).
Reasoning effort does not change these rates, only how many tokens are spent:

| Tier        | gen, short | gen, 100k | prompt, 4k | prompt, 100k | 100k request |    RSS |
|-------------|-----------:|----------:|-----------:|-------------:|-------------:|-------:|
| flash-large |         43 |        37 |        440 |          383 |        282 s | 69 GiB |
| qwen4-35b   |         85 |        73 |        778 |          716 |        150 s | 33 GiB |
| large       |         60 |        33 |       1185 |          356 |        303 s | 68 GiB |

These runs took their long prompts from a commit that a rebase later replaced.
`qbench` now pins a pushed one, whose text differs slightly.

Quality: the `clever-roman` exam in agentic mode (Qwen Code with tools,
no human, 60 minutes per attempt), 3 attempts per tier:

| Tier          | Mean score | Fully correct | Minutes | Tokens | Lint findings |
|---------------|-----------:|--------------:|--------:|-------:|--------------:|
| flash-large   |       100% |           3/3 |    20.5 |    38k |           1.0 |
| qwen4-35b     |        33% |           1/3 |    10.5 |    45k |           2.0 |
| large         |        59% |           1/3 |    32.6 |    94k |          15.5 |
| qwen4-35b-low |       100% |           3/3 |     9.4 |    39k |           4.0 |

Notes on those runs:

- qwen4-35b's two failures ended their first turn after 3–4 minutes of
  thinking without a tool call, so Qwen Code exited. Its success took 24.6
  minutes.
- One large failure was Qwen Code's 15-minute cap on a single response, since
  disabled (`QWEN_STREAM_MAX_LIFETIME_MS=0`); the other misread a rule.
- In chat mode (no tools, 64k tokens), only flash-large ever finished: 1/3.
- qwen4-35b-low (Qwen4 with `reasoning_effort` low) ran on 2026-12-15, after
  the response cap was lifted. It took 7–12 minutes per attempt, against
  flash-large's 16–28.

Desktop measurements (2026-12-15 to 2026-12-17)
-----------------------------------------------

Speed, from `qbench external` on 2026-12-16 with Strata engine 0.1.83 and no
other big programs open, median of 3 (generation tok/s; prompt processing
tok/s; seconds until the first token):

| Model                          | gen short | gen 100k | prompt 4k | prompt 32k | prompt 100k | first token 4k | first token 100k |
|--------------------------------|----------:|---------:|----------:|-----------:|------------:|---------------:|-----------------:|
| Qwen4-35B-A3B UD-Q4_K_XL       |        67 |       68 |      1625 |       1760 |        1671 |          2.5 s |             66 s |
| Qwen3.8-Flash-Next-Coder IQ1_M |        24 |       23 |       653 |        722 |         735 |          6.3 s |            150 s |

Strata cannot tokenize for `qbench`, so it estimates prompt sizes:
the 100k prompts here were really 110k tokens.

Prompt processing depends heavily on free RAM:

- Flash-Next-Coder's experts barely fit in the desktop's 31 GiB, and whatever
  does not stay cached is reread from disk. One 100k run that read 98 GB from
  disk fell to 518 tok/s.
- Qwen4 ran at 1270–1670 tok/s in two sessions on 2026-12-15, but at 590–740 in
  a third on the same engine (0.1.79). Only that third session logged "the CPU
  prefill share is not armed by default: only 3.2 GiB of RAM is free" at
  launch, which is the likely cause.
- So close big programs before launching Strata, and if prompts seem slow,
  check `~/.local/state/strata/launch/*.engine.log`, which records the speed
  and disk reads of each request.

Quality: the same exam as on the MacBook, with Strata serving each model at
128k context:

| Model                          | Effort | Attempts | Mean score | Fully correct | Minutes | Tokens | Lint findings |
|--------------------------------|--------|---------:|-----------:|--------------:|--------:|-------:|--------------:|
| Qwen4-35B-A3B UD-Q4_K_XL       | high   |        3 |        33% |           1/3 |    12.1 |    38k |           1.0 |
| Qwen4-35B-A3B UD-Q4_K_XL       | low    |        6 |        83% |           5/6 |    24.4 |    86k |           2.4 |
| Qwen3.8-Flash-Next-Coder IQ1_M | low    |        6 |       100% |           6/6 |    27.5 |    35k |           2.8 |

Where the time went, as means per attempt over the latest 3 attempts at low
effort (2026-12-17, Strata engine 0.1.83), from Qwen Code's request logs:

| Model                    | Reading prompts | Generating | Prompt tokens from cache |
|--------------------------|----------------:|-----------:|-------------------------:|
| Qwen4-35B-A3B            |         1.0 min |   18.3 min |                      94% |
| Qwen3.8-Flash-Next-Coder |         2.6 min |   26.8 min |                      95% |

Notes on those runs:

- The first 3 attempts of each row ran on 2026-12-15 with older Strata engines.
- The exam has no codebase to read, so it understates how much prompt speed
  matters in everyday work.
- All three Qwen4 failures were the one seen on the MacBook: it ended its first
  turn while still thinking, without a tool call, after 4 to 6 minutes. Low
  effort makes that rarer, but does not prevent it: it happened in 2 of 3
  attempts at high effort, and 1 of 6 at low. Failures also make the mean times
  look short.
- Times vary widely between attempts. Qwen4's successes at low effort took 15
  to 53 minutes, with 45k to 178k tokens, and Flash-Next-Coder's 16 to 47
  minutes, with 19k to 59k tokens.
- Flash-Next-Coder generates text at about a third of Qwen4's speed, but needed
  well under half as many tokens, so the two took about as long. Despite its
  very small quant, it has solved the exam every time, as `flash-large` did on
  the MacBook. It has not sat the exam at high effort.
- Strata serves API requests at high effort unless they ask otherwise. Qwen
  Code remembers the effort last chosen for each model, under
  `model.preferences` in `~/.qwen/settings.json`, and `qcode` preserves it.
  `qexam` runs Qwen Code in an empty home folder without that setting, so the
  low attempts used `qexam external --effort low` instead.

Basalt (2026-12-25)
-------------------

[Basalt-Ampere](https://github.com/dunkman/Basalt-Ampere) is another engine for
MoE models too big for the GPU. `qcode` offers it on the desktop as
`basalt-coder` and `basalt-qwen4`. The roles stay on Strata until Basalt has
proved itself in daily use; to switch, set `smart_tier=basalt-coder` or
`fast_tier=basalt-qwen4` in `~/.config/qwen-local/config`.

Speed at 128k context, with no other big programs open, median of 3. Strata was
measured again the same night, as `qcode` launches it, since its engines (0.1.91
for the Coder, 0.1.94 for Qwen4) were newer than in the table above:

| Tier         | gen prose | gen code | gen 100k | prompt 4k | prompt 32k | prompt 100k | first token 100k |
|--------------|----------:|---------:|---------:|----------:|-----------:|------------:|-----------------:|
| strata-qwen4 |        78 |       79 |       74 |      1785 |       2498 |        2361 |             47 s |
| basalt-qwen4 |        89 |       79 |       83 |      3270 |       4258 |        4146 |             27 s |
| strata-coder |        25 |       25 |       24 |       607 |        686 |         663 |            168 s |
| basalt-coder |        35 |       35 |       32 |       778 |       1140 |        1035 |            107 s |

Quality: `clever-roman` as above, at low effort, 3 attempts each:

| Tier         | Fully correct | Minutes | Tokens | Lint findings | gen tok/s in the exam |
|--------------|--------------:|--------:|-------:|--------------:|----------------------:|
| strata-qwen4 |           3/3 |    20.7 |    86k |          56.7 |                    77 |
| basalt-qwen4 |           3/3 |    15.7 |    50k |           1.0 |                    87 |
| strata-coder |           3/3 |    45.9 |    47k |           2.3 |                    26 |
| basalt-coder |           3/3 |    26.7 |    38k |           0.3 |                    33 |

Notes on those runs:

- Three attempts would show a badly broken engine, not a small difference in
  quality. The minutes, tokens and lint findings also vary too much between
  attempts to compare engines by.
- One strata-coder attempt ran into the 60-minute limit, but the solution it had
  saved was already correct.
- Several Basalt settings were tried, but Strata was not tuned, so the gap may
  overstate Basalt's lead.
- Qwen Code asks for up to 32,000 tokens per response, then 64,000 if one is cut
  off. It does not send the `maxOutputTokens` of 4096 that `qcode` and `qexam`
  configure.
- Basalt ends a response's thinking early enough to leave room for an answer,
  which it did once here, after 24k tokens. That may help with Qwen4's habit of
  ending its turn while still thinking.

Memory is the price of the speed:

- Basalt leaves only about 300 MiB of VRAM free, so other programs that use the
  GPU may slow it down or make it fail.
- It locks the experts in RAM, where Strata leaves the Coder's to the page
  cache: with the Coder loaded, 6 GiB of RAM was available, against 24 GiB on
  Strata. In one short test with other programs open, Qwen4 ran at 55 tok/s, as
  some experts had to be read from disk.
- The Coder never fits entirely, so it suffers first: with 27 GiB of RAM
  available before loading rather than 30, it read 4k prompts at about 500 tok/s
  and generated 28 to 35. Qwen4 still fit, and barely slowed down.

Why `qcode` uses the settings it does, from single short runs on the Coder
unless noted:

- `--kv-resident 20480 --vram-reserve-mib 200` keeps most of the KV cache in RAM
  and spends the VRAM on experts. By default, there was room for only 89k tokens
  of context. With just the smaller reserve, 125k fit, but a 100k prompt was
  read at 466 tok/s, against 1111 with both. On Qwen4, the defaults fit 128k and
  were about as fast up to 32k, but slower at 100k (3538 tok/s).
- `--mmap-experts`, which uses the page cache as Strata does, read a 4k prompt
  at 259 tok/s, against 667 without it.
- `--drafter mtp`: on Qwen4, `dflash2` was no faster. The Coder has only MTP.

### Making the model packs

`pack install --with ai` installs the engine, but Basalt needs models in its own
format, converted here from the files that Strata downloaded. The packs take 101
GB. `qcode` looks for them in `~/.local/share/basalt`, or in `basalt_packs` from
`~/.config/qwen-local/config`. Keep them on an NVMe drive, as Basalt reads from
them while running.

The converter is only in the source tree, not in the release:

```shell
git clone --branch v0.11.0-ampere.2 https://github.com/dunkman/Basalt-Ampere
cd Basalt-Ampere
convert() {
  script=$1
  shift
  ~/.local/opt/basalt-v0.11.0-ampere.2-linux-x64/.venv/bin/python "tools/convert/$script" "$@"
}
strata=~/Games/ai/strata
packs=~/Games/ai/basalt
```

For Qwen4, the converter leaves out the GGUF's own MTP layer, so that is fetched
separately. `--compat-bf16` is required; it rounds some Q8_0 weights to BF16:

```shell
convert mtp_fetch.py inventory --repo Qwen/Qwen4-35B-A3B --hidden 2048 --out $packs/qwen4-mtp
convert mtp_fetch.py fetch --repo Qwen/Qwen4-35B-A3B --hidden 2048 --out $packs/qwen4-mtp
python3 - data/draft-vocab/qwen4-mtp.txt $packs/qwen4-draft-vocab.bin <<'EOF'
import array, sys
lines = [l for l in open(sys.argv[1]) if not l.startswith("#")]
ids = array.array("i", [int(x) for l in lines for x in l.split()])
open(sys.argv[2], "wb").write(ids.tobytes())
EOF
model=$strata/Models/qwen4-35b-a3b
convert convert.py --gguf $model/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf \
  --mmproj $model/mmproj-BF16.gguf --compat-bf16 --mtp-source $packs/qwen4-mtp \
  --draft-vocab $packs/qwen4-draft-vocab.bin --name "Qwen4-35B-A3B UD-Q4_K_XL" \
  --out $packs/Qwen4-35B-A3B-UD-Q4_K_XL.basalt
```

The Coder uses the MTP layer that Strata prepared:

```shell
convert convert.py \
  --gguf $strata/Models/coder-IQ1_M/Qwen3.8-Flash-Next-GSQ-RCO-IQ1_M-00001-of-00002.gguf \
  --mmproj $strata/Models/mmproj-Qwen3.8-Flash-Next-BF16.gguf \
  --mtp-source $strata/mtp --mtp-dense $strata/mtp/rt/dense.bin \
  --draft-vocab $strata/mtp/rt/draft_vocab.bin --name "Qwen3.8-Flash-Next-Coder IQ1_M" \
  --out $packs/Qwen3.8-FN-Coder-IQ1_M.basalt
```

It also needs a profile of which experts to place on the GPU first, which Basalt
lacks for this model. Strata's has the same format after a 4-byte marker:

```shell
profile=$(ls ~/.local/share/strata/components/control/*/data/expert-profile-coder.bin | sort -V | tail -1)
tail -c +5 "$profile" > $packs/qwen4exp-48x256.prof
```

Dropped
-------

- **`qwen4-35b`** (Qwen4-35B-A3B at its default high reasoning effort): the
  same model and files as `qwen4-35b-low`, which solved the exam every time in
  about half the time, where high effort solved it once in three.
- **`flash-medium`** (Qwen3.8-Flash-Next at 64k context): the same model and
  files as `flash-large` with half the context, which is too small, and the
  machine has the memory for 128k.
- **`large` on the MacBook** (Qwen3.8-35B-A3B-Distill, shoehorn fit, 128k):
  `qwen4-35b` beat it on every speed measure while using half the memory, and
  it did no better on the exam, with the most lint findings.
- **`medium` and `small` on the MacBook** (Qwen3.8 9B and 4B distills, 64k and
  32k context): too little context for real work, and the fast role is covered
  by a faster, stronger model. Not measured.
- **`large`, `medium` and `small` on the desktop** (Qwen3.8 4B, 4B and 2B
  distills, with 48k, 32k and 32k context): too little context, and too
  unreliable. Asked for a FizzBuzz variant, `small` printed only "FIZZBUZZ",
  `large` said 15 is divisible by 7, and `medium` was right once in two
  attempts. No other machine's roles used these tiers, so they are gone from
  `qcode`.

shoehorn, which fitted those tiers, budgets the KV cache as if every layer had
full attention. Only 1 in 4 does in these models, so at 48k it reserved 3.3 GiB
where about 0.8 was needed, which left half the desktop's card unused. Its
`--calibrate` option measures the real use instead, but was not tried.
