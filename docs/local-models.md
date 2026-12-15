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

| Machine | Hardware | smart | fast |
|---------|----------|-------|------|
| MacBook (odo) | M4 Max, 128 GB unified memory | `flash-large` | `qwen4-35b-low` |
| Desktop | NVIDIA RTX 3070, 8 GB VRAM | `external` (Strata): Qwen3.8-Flash-Next-Coder IQ1_M | `external` (Strata): Qwen4-35B-A3B UD-Q4_K_XL |

Context must be 128k: 64k proved too small for real agentic work.

The `external` tier uses whichever model a separately run server has loaded
(here Strata, at `server_url`), so on the desktop the role is picked by
loading that model in Strata. Its smart
model is a far smaller quant (IQ1_M, about 1.75 bits per weight) than the
MacBook's UD-Q3_K_XL, so the two smart roles are not equivalent.

MacBook measurements (2026-12-14)
---------------------------------

Speed, median of 3 (generation tok/s; prompt processing tok/s; memory).
Reasoning effort does not change these rates, only how many tokens are spent:

| Tier | gen, short | gen, 100k | prompt, 4k | prompt, 100k | 100k request | RSS |
|------|-----------:|----------:|-----------:|-------------:|-------------:|----:|
| flash-large | 43 | 37 | 440 | 383 | 282 s | 69 GiB |
| qwen4-35b | 85 | 73 | 778 | 716 | 150 s | 33 GiB |
| large | 60 | 33 | 1185 | 356 | 303 s | 68 GiB |

Quality: the `clever-roman` exam in agentic mode (Qwen Code with tools,
no human, 60 minutes per attempt), 3 attempts per tier:

| Tier | Mean score | Fully correct | Minutes | Tokens | Lint findings |
|------|-----------:|--------------:|--------:|-------:|--------------:|
| flash-large | 100% | 3/3 | 20.5 | 38k | 1.0 |
| qwen4-35b | 33% | 1/3 | 10.5 | 45k | 2.0 |
| large | 59% | 1/3 | 32.6 | 94k | 15.5 |
| qwen4-35b-low | 100% | 3/3 | 9.4 | 39k | 4.0 |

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

Desktop measurements (2026-12-15)
---------------------------------

Strata, short chat prompts, measured by hand:

| Model | Effort | Generation | Reply time |
|-------|--------|-----------:|-----------:|
| Qwen4-35B-A3B | low | 55–58 tok/s | |
| Qwen4-35B-A3B | medium | 54–55 tok/s | ~15 s + 8 s |
| Qwen4-35B-A3B | high | 59 tok/s | |
| Qwen3.8-Flash-Next | medium | 21 tok/s | 66 s |
| Qwen3.8-Flash-Next | low | 22 tok/s | 60 s |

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

The shoehorn tiers (`large`, `medium`, `small`) remain in qcode for machines
without Strata, but no machine's roles use them any more.
