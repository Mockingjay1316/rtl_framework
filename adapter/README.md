# rtlbench adapter: generating and validating SKY130 physical-design tasks for Harbor

This directory turns research outputs (failure classification, composition, pipelining oracles in
`research/task_gen/`) into Harbor tasks, and validates every task through Harbor before it ships. It follows
Harbor's adapter pattern: a generator fills a template per task; tasks are plain Harbor task directories.

## Layout

```
adapter/
├── generate.py          # CLI: generate.py {closure,pipeline,compose} ... --out <dataset dir>
├── families/            # one module per task family + shared writer
│   ├── common.py        #   writes a task dir (task.toml, instruction, README, environment/, solution/, tests/)
│   ├── closure.py       #   fixed RTL/SDC/tile, agent tunes the flow config
│   ├── pipeline.py      #   tightened clock, agent rewrites RTL with <= L cycles of extra latency
│   ├── compose.py       #   two-clock macro, agent writes the SDC from a spec (+ tunes the flow)
│   ├── recipes.py       #   R1/R3/R4/R5 flow recipes (oracles and controls)
│   ├── sdc.py           #   LibreLane base.sdc with a design's values written in (reference SDC)
│   ├── texts.py         #   shared instruction / README text, rubric rows
│   └── tt.py            #   reading prepared Tiny Tapeout projects
├── grader/              # copied into every task's tests/grader/ (and tests/test.sh)
│   ├── grade.py         #   the verifier: rebuild design, rules, flow, reference STA, gate-level, reward
│   ├── rules.py         #   config allowlist + SDC (Tcl) command allowlist
│   ├── ref_sta.py       #   OpenSTA re-timing at 9 corners with a given SDC
│   ├── latency.py       #   latency-L equivalence miter (RTL or gate-level), Icarus
│   ├── metrics.py       #   reading LibreLane final/metrics.json and check_setup warnings
│   ├── runner.py        #   run as unprivileged user with a wall cap; LibreLane; cocotb gate-level tests
│   └── test.sh          #   Harbor entry point: writes reward 0, then runs grade.py
├── workspace_tools/     # copied into every task's environment/tools/ (= /opt/task in the agent container)
│   ├── tasktool.py      #   flow / check / gltest / equiv, using the grader's own modules
│   └── bin/             #   the four wrappers on the agent's PATH
├── oracles/             # oracle configs that are not a named recipe (random-search configs)
├── harbor.sh            # Harbor CLI from the rtlbench/harbor-runner image (no host install)
├── validate.py          # oracle x2, nop, controls through Harbor; writes validation.json + README section
├── dataset_index.py     # writes <dataset>/README.md (one row per task, from task.toml + validation.json)
├── direct_grade.py      # grade a solution with plain Docker (what Harbor's oracle trial does), e.g. on a 2nd machine
├── cross_arch.py        # compare a 2nd machine's oracle record with validation.json, note it in the README
├── build_pilot.sh       # the exact generator calls behind datasets/sky130-pd-pilot
├── build_batch1.sh      # ... and behind datasets/sky130-pd (batch 1: closure + compose)
├── build_batch2.sh      # ... batch 2: pipelining tasks from research/task_gen/pipeline/pipe_search.py
├── build_batch3.sh      # ... batch 3: composite tasks from the later pairing rounds (compose/select.py output)
├── build_batch4.sh      # ... batch 4: pipelining tasks from sequential designs
├── build_batch5.sh      # ... batch 5: closure at a tightened clock (pipeline/tighten.py) and unresolved designs
└── build_batch6.sh      # ... batch 6: closure tasks from classification round 2 (classify/round2.py)
```

## One task directory

```
<task>/
├── task.toml            # Harbor config: 4 CPUs, 8 GB, no network, agent user `agent`, separate verifier
├── instruction.md       # what the agent sees (spec, editable files, rules, grading, tools)
├── README.md            # objective, provenance, structure, verification, grading, oracle + recorded results
├── validation.json      # raw records of the validation runs (written by validate.py)
├── environment/         # agent image: FROM rtlbench/sky130-eda; workspace/ -> /work, tools/ -> /opt/task
├── solution/            # solve.sh + oracle/ and control dirs (files copied over /work; SOLUTION=<name>)
└── tests/               # verifier image: grader/, spec.json (rules, seeds), hidden/design (pristine), hidden/ref.sdc
```

## Workflow

```
images: docker build -t rtlbench/sky130-eda:3.0.17-r1 images/sky130-eda
        docker build -t rtlbench/harbor-runner:0.29.0 images/harbor-runner
generate: adapter/build_pilot.sh            (or adapter/generate.py ... for one task)
validate: python3 adapter/validate.py datasets/sky130-pd-pilot/* --parallel 4
index:    python3 adapter/dataset_index.py datasets/sky130-pd-pilot datasets/sky130-pd
          (--validated-only and --tracked-only leave out tasks still being validated or not yet committed)
run a model: adapter/harbor.sh run -p datasets/sky130-pd-pilot -a terminus-2 -m <model> --jobs-dir jobs/<name>
```

A task ships only when `validate.py` reports every run as expected: oracle = 1 (twice, with identical reward
values apart from wall times), nop = 0, every control = 0.

## Release copies (`adapter/publish.py`)
```
publish:  python3 adapter/publish.py --out ~/research/rtl_publish datasets/sky130-pd/*
check:    HARBOR_MOUNTS=$HOME/research/rtl_publish python3 adapter/validate.py --publish --jobs-dir jobs/validate_publish <tasks>
```
`publish.py` copies finished tasks into the release layout; the tasks here are not changed. The release layout:
- `starter/` (the agent's `/work`): `config.json`, `rtl/` (was `src/`), `tb/` (was `test/`), `constraints/` (compose:
  an empty `constraints.sdc` placeholder), `floorplan/` (was `tt_def/`), `docs/info.yaml`, `licenses/`;
- `environment/libs/` (was `environment/tools/`, still `/opt/task` in the container), `environment/docker-compose.yaml`
  (build context = the task folder), `environment/Dockerfile.dockerignore`;
- both Dockerfiles start with the toolchain recipe of `images/sky130-eda/Dockerfile` (instructions unchanged, final
  stage named `toolchain`), so a release task needs no prebuilt image; on a machine that built the image, the stage
  comes from Docker's cache with the same image id;
- every path naming a design file is rewritten; READMEs keep upstream project links but no paths into this
  repository (recipes are defined in each README); `validation*.json` are kept, without Harbor job paths, as records
  of the same files in the earlier layout, and the README says so. `validate.py --publish` re-validates a release
  task in its own layout.

## Design decisions

- **Reward:** binary, 1 only when every rubric item passes. Items and raw numbers are extra keys in
  `reward.json` for analysis.
- **Re-run, don't trust:** the verifier rebuilds the design from its pristine copy, overlays only the editable
  files, and re-runs the whole flow. LibreLane results are bit-identical across runs and across arm64/amd64
  (research/REPORT.md §3b), so this is reproducible. Of 269 tasks whose oracle was also graded on amd64
  (`cross_arch.py`), every rubric item and reward matches; one (compose-d_monteiro-electom_cla_4bits) differs in
  `power_total_w`, a measurement that is not graded, by 1e-7 relative.
- **Reference constraints:** closure and pipelining tasks are graded with LibreLane's base.sdc values (public as
  `/opt/task/reference.sdc`); composite tasks with a hidden two-clock SDC written by construction.
- **Anti-hacking:** separate verifier container; `/tests` root-only; untrusted inputs (flow, simulations) run
  as user `flow` and every process of that user is killed after each step; `test.sh` writes reward 0 first;
  config allowlist (no file paths, no step skipping, no `meta`); SDC Tcl command allowlist that also blocks
  string-built commands through `expr` double substitution; the latency miter prints a random nonce so design
  output cannot fake a pass.
