# Instructions for Claude

MATLAB code to analyze the vision4action experiments (monkeys tracing paths through targets: landing `land`, drawing `draw` and co-drawing `codraw` tasks; hand, eye and neural data). See README.md for the organization, the pipeline and the `data` struct.

## Explaining changes (required)

Every time code is added or changed, explain it to the user in the reply:
- Start from the **algorithmic logic**: how the task was solved, step by step, as you would explain it to a colleague at the whiteboard (what is computed, in which order, with which criterion or threshold, and why this choice). Code details come second.
- Use the **names the user already knows** from the codebase, e.g. `data.hand_x`, `data.hand_y`, `data.hand_vel`, `data.behav_t`, `data.neural_t`, `data.targon_t`, `data.targreached_t`, `data.target_seq`, `data.cond`, `data.RT`, `data.proj2D_singletrial_state`, `data.manifold`, `data.neural_dir`, `data.hand_turnId_singleTrial`, `data.neural_turnId_singleTrial`, `iTrial`, `iMove`, `iCond`. When a new field or variable is introduced, say what it holds, in terms of these names.
- State the **choices that are the user's to make** (thresholds, windows, definitions) and their default values.
- Say how the code was **checked** (e.g. synthetic data with a known answer) and what could not be checked (real data, MATLAB-only functions).

## Code conventions

- Computations that other analyses can reuse go in `utils/behavior/` or `utils/neural/` as `data = getSomething(data, ...)`, with a header that says what is computed and lists the fields it REQUIRES and ADDS. Figure code stays in the script, as local functions at the end.
- Scripts follow `scripts/template_analysis.m`: header (question, input, figures), `%% Parameters` section (sessions, `savefig`, `plots.<name>` flags), main loop, local functions.
- Load and save sessions with `loadSession` / `saveSession`, set figure output with `initFigureOutput`, save figures with `saveFigure`.
- Paths come from `cfg = v4a_config()`. Never hard-code paths. Machine-specific settings go in `v4a_config_local.m` (ignored by git).
- Keep the existing names of the `data` fields: saved `.mat` files and other scripts depend on them.
- New scripts and functions are listed in the README.

## Repository

All changes are pushed to `nmrghe/v4a-refactor` (branch `main`), which the user pulls with `v4a_update`. The original `nmrghe/v4a` must not be modified. The user also pushes changes (with `v4a_push`): fetch `main` and start from it before every change, integrate the user's commits (never rewrite or force-push over them), and mention in the reply when the user's changes were integrated.

## Data stays on the user's machine

The data (`data/`, `figs/`, raw files) is never committed or uploaded. Code is tested on synthetic data in the cloud; the user runs it on the real data locally, after pulling the code with `v4a_update`.
