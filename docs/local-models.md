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
until `qcode --stop`. `qbench` and `qexam` load a tier the same way, and by
default measure the machine's smart and fast roles. Earlier results for these
models are named `external-MODEL`. The `external` tier remains for other servers.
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
