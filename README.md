# v4a
Analyze and visualize data from the vision4action project (drawing, landing, and co-draw tasks)

The folder is organized as follows:
- data          : processed data, one subfolder per session (not synched on git)
- docs          : documentation related to the project
- utils         : functions used to process/compute the data
  - `v4a_config.m` : all paths and the default list of sessions
  - `io/`       : reading the raw task files (readNEV, preprocessV4A)
  - `behavior/` : task structure, hand/eye signals, reaction times, saccades
  - `neural/`   : GPFA, prep subspace, neural turns, initial conditions, IC manifold, PSTHs, dimensionality, neural vs hand direction
  - `helpers/`  : small shared tools (loading/saving sessions, time indices, alignment times, bootstrap bounds, figure saving)
  - `plotting/` : shared plotting helpers (mean + CI time course, vertical lines, direction color wheel inset, violin plot)
  - `gpfa/`, `spikes/` : bundled third-party toolboxes
- scripts       : scripts used to analyze/visualize the data (`scripts/archive` holds superseded versions)
- figs          : figures resulting from "scripts" (not synched on git)

Every function in `utils/` starts with a header that says what it computes, which `data` fields it REQUIRES and which fields it ADDS.

## SETUP
1. Add `utils/` (with its subfolders) to the MATLAB path, e.g. `addpath(genpath('utils'))` from the repository root.
2. Check the paths in `utils/v4a_config.m` (shared defaults). It is the single place where folders are defined; change them for your machine in `v4a_config_local.m` (see GETTING CODE UPDATES):
   - `datadir` / `figdir` : `data/` and `figs/` inside the repository (scripts can be run from any folder)
   - `rawdir_v4a`, `rawdir_cout`, `ks2dir` : raw Blackrock files and Kilosort2 outputs on the lab server
   - `sessions` : default list of sessions used by the batch scripts
3. External dependencies that are **not** in this repository and must be on the MATLAB path:
   - Blackrock NPMK (`openNEV`, `openNSx`) and npy-matlab (`readNPY`) - only for `save_data`
   - CircStat (`circ_mean`, `circ_r`, `circ_corrcc`)
   - `brewermap`, `phasemap`, `interparc`, `interppolygon`, `tightfig`, `ciplot` (MATLAB File Exchange)
   - personal helpers: `ccc` (clear/close/clc), `fixTicks`, `fig_fullscreen`, `plotReg`, `center_subplot2x2_horizontal`
   - toolboxes: Statistics & Machine Learning, Signal Processing, Image Processing (`fitgeotform2d`, R2022b+), Mapping (`wrapTo360`)
4. Third-party code bundled in `utils/`: `gpfa/` (Yu et al., GPFA toolbox; results are written to `data/gpfa_runs/`) and `spikes/` (cortex-lab spikes toolbox).

## GETTING CODE UPDATES
This refactored code lives in its own repository, `nmrghe/v4a-refactor` (the original `nmrghe/v4a` is left unchanged). New code is pushed there; the data never leaves your machine (`data/`, `figs/` and `v4a_config_local.m` are ignored by git).

First time, on your machine:
1. Clone the repository into a new folder, e.g. `git clone https://github.com/nmrghe/v4a-refactor.git ~/v4a-refactor`.
2. Copy `v4a_config_local_example.m` to `v4a_config_local.m` and point it to your existing data, e.g. `cfg.datadir = '/Users/<you>/v4a/data/';` and `cfg.figdir = '/Users/<you>/v4a/figs/';` (nothing needs to be copied). Do not edit `utils/v4a_config.m`, which is shared.
3. In MATLAB, remove the original v4a folders from the path (its functions have the same names), then `addpath(genpath('~/v4a-refactor/utils'))`.

Then, to get the latest code: run `v4a_update` in MATLAB, or add `addpath('~/v4a-refactor'); v4a_update` to your `startup.m` to update every time MATLAB starts. It does nothing if you modified tracked files, and tells you which ones.

To send your own code changes: `v4a_push('what you changed')` in MATLAB. It commits the files you changed or added (data, figures, videos and `v4a_config_local.m` are never included), gets the changes pushed in the meantime (e.g. by Claude), puts yours on top, and pushes. Pushing needs your machine to be authenticated on GitHub, once (an SSH key, no extra software needed):
1. In Terminal: `ssh-keygen -t ed25519` (press Enter at every question), then `pbcopy < ~/.ssh/id_ed25519.pub`.
2. On GitHub: Settings > SSH and GPG keys > New SSH key, paste, save.
3. In Terminal, in the repository folder: `git remote set-url origin git@github.com:nmrghe/v4a-refactor.git`.

If `v4a_push` reports a conflict (you and someone else changed the same lines), nothing is pushed and your commit stays on your machine. Either ask Claude to integrate your change (it is in your commit), or, in Terminal in the repository folder: `git pull --rebase`, edit the listed files to keep the right version (between the `<<<<<<<` and `>>>>>>>` markers), then `git add <file>`, `git rebase --continue`, and `v4a_push` again.

## PIPELINE
Each step reads the output of the previous one (files in `data/<session>/`, loaded with `loadSession(session, stage)`):

| Step | Script | Input | Output |
|------|--------|-------|--------|
| 1 | `save_data(session, array)` | raw nev/ns2/ns6 + KS2 outputs | `<session>.mat` (stage `'raw'`) |
| 2 | `save_behavior` | `<session>.mat` | `<session>_behavior.mat` (stage `'behavior'`: task info, hand/eye kinematics, RT, saccades) |
| 3 | `save_neural` | `<session>_behavior.mat` | `<session>_gpfa.mat` (stage `'gpfa'`: GPFA factors, prep subspace, turns, IC manifold, PSTHs, PR, OTL) |

Partial updates without re-running a full step: `save_RT` (re-detects saccades in `_behavior.mat`), `append_neural` (recomputes the prep subspace and aligned states in `_gpfa.mat`).

## SCRIPTS
Every script starts with a header describing what it does and the figures it produces, followed by a `%% Parameters` section (sessions, `savefig`, and `plots.<name> = true/false` flags for the optional figures), the main loop, and the local functions used only by that script.

| Script | What it does |
|--------|--------------|
| `plot_behavior` | hand speed/acceleration per trial, RT distributions, hand paths (per condition, per trial, and per trial cut into segments at the hand speed minima with `getHandSegments`), eye heatmap |
| `plot_psth_raster` | single-unit PSTHs + rasters and GPFA factors per condition, aligned to target or movement onset |
| `plot_dimensionality` | participation ratio and variance explained over time |
| `analysis_handVSneural_dir` | lag between neural (decoded) and hand direction; optional DTW and decoded hand path |
| `analysis_decoding_mismatch` | decoding error along the hand path, data vs null |
| `analysis_neuralVShandTurns` | synchrony between neural and hand turns |
| `analysis_turnCounts` | correlation across trials between the number of hand turns and neural turns (raw and controlling for duration), affine fit (OLS and TLS) to test slope = 1 and offset = 0, and comparison of the hand and neural turn rates (violin plots, paired test) |
| `analysis_neuralTurnsManifold` | position of the neural turns relative to the IC manifold, and prediction of the next hand segment direction by the direction decoded at the neural turn |
| `analysis_neuralTurnsHandPhase` | do neural turns lock to hand speed minima AND maxima (and only to them)? Lag probabilities of the closest hand min / max, hand speed phase at the neural turns vs a trial-shuffled null |
| `analysis_directionModels` | is the decoded neural direction a continuous, lagged copy of the hand direction, or updated discretely at neural turns to the direction of the next submovement? Model errors and rotation within the intervals between neural turns |
| `analysis_neuralSegmentGeometry` | decoder-free: between synchronized neural/hand turns (anchors, +/-60 ms), is the 2D neural trajectory from neural turn N-1 to N a copy of the next hand submovement (hand turn N to N+1, self-similar) or a straight jump (discrete)? Straightness, rotation within segments and corners, neural vs hand, with shuffled-pair nulls (`getSegmentGeometry`) Part 2: at every neural turn (all, or only those synchronized with a hand turn), does the decoded direction point to H1 the hand position at the next turn, H2 the initial hand direction (3 bins), H3 the center or H4 the tangent of a circle fitted to the two joined segments? Correlations (Fisher-Lee), errors relative to chance, pairwise tests, delay sweep (`getNeuralTurnHandDir`) |
| `analysis_neuralHeading` | between neural turns, when does the neural trajectory start heading toward the upcoming turn (angle between its instantaneous direction and the start-end vector; straight vs curved segments), and how early can the upcoming hand direction be decoded from its position (closest manifold point) or its heading (extrapolated to the manifold)? (`getNeuralHeading`) |
| `analysis_missedTargets` | detection of near passes, where the hand passed close to a target without touching it and had to come back ("error trials"), per-trial hand paths with the misses highlighted, and miss statistics |
| `analysis_trajectoryClusters` | k-means clustering of the hand trajectories (2D path shape, path with timing, or speed profile), nominal trajectory of every cluster and variability around it |
| `analysis_neural_velocity` | neural vs hand speed per trial, with their turns |
| `analysis_expansion_rotation` | expansion (area) and scaling/rotation of the condition states over time |
| `analysis_land_manifold` | goodness of fit of the IC manifold, for different predictors of the reach direction |
| `analysis_correlRTvsIC` | does the baseline-to-IC distance predict the RT? |
| `analysis_GLM_handVSneural` | (work in progress) GLM between hand direction and factors at different lags |
| `analysis_handVSneural_instantdir` | (to do) |
| `analysis_recording_sessions` | calendar of the recording sessions of a monkey |
| `video_neuralTraj_singleTrial` | single-trial video; options: decoded direction shown either at the neural turns (arrows pinned on the hand path and an inset compass) or as one arrow at the current hand position updated every frame; decoder: closest manifold point, or vote of the center-out ICs weighted by inverse distance (`getNeuralDirection(data, 'IC')`, `decodeDirIC`: direction + norm, map of the decoded directions in the neural panel); figure drawn once per trial and frames written directly to the video (fast); bottom panels = hand vs decoded direction + raster, or PC3/PC4 |
| `video_neuralTraj_trialAvg` | condition-averaged video, in the prep subspace or in local PCs |
| `load_session`, `test_saccade_detection`, `save_data_Julio` | utilities / quick checks |
| `template_analysis` | starting point for a new analysis |

Figures are exported with `saveFigure(gcf, data, filename, append)` (pdf in `data.savepath` and a vectorized copy in `data.savepath/vectorized/`), after `data = initFigureOutput(data, session, subfolder, savefig)` has set and created the folders.

## ADDING AN ANALYSIS
1. Copy `scripts/template_analysis.m` to `scripts/analysis_<name>.m`.
2. Put computations that other scripts could reuse in `utils/behavior/` or `utils/neural/` as `data = getSomething(data, ...)`, with a header listing the fields it requires and adds (see e.g. `utils/neural/getOTL.m`). If the result should be stored with the session, call it from `save_neural` (or `append_neural`).
3. Keep figure-specific code as local functions at the end of the script.

## DATA STRUCT
data is a matlab struct with the following fields:

## DATA INFO
- fname         : [str] original file containing the raw data
- datapath      : [str] path of the original raw data file
- monkey        : [str] initial of the monkey (e.g., "j")
- task          : [str] short name of the task (e.g., "land") 

## PLOTTING INFO
- cmap          : [12 x 3] colormap (in RGB) for plotting all conditions
- cmap2         : [360 x 3] colormap (in RGB) for plotting all angles
- savepath      : [str] path where to save figures

## TASK INFO
- params        : [struct] parameters used in the task
- header        : [struct] original header containing target/TP info
- TP            : [nTrial x 1] trial protocol # for every trial
- nTP           : [double] number of unique TP
- dir           : [nTrial x 1] center-out direction for every trial
- nDir          : [double] number of unique center-out directions
- cond          : [nTrial x 1] condition # for every trial (TP sorted by centerout direction - see target_pos)
- nCond         : [double] number of unique conditions
- TP2cond       : [1 x nTP] TP #iTP corresponds to cond #TP2cond(iTP)
- cond2TP       : [1 x nCond] cond #iCond corresponds to TP #cond2TP(iCond)
- nTarg         : [double] number of targets displayed in the task
- nTrial        : [double] number of trials
- target_x    	: [1 x nTarg] x coordinate of every target
- target_y     	: [1 x nTarg] y coordinate of every target
- target_rvis  	: [1 x nTarg] visual radius of every target
- target_rlogic	: [1 x nTarg] logical radius of every target
- target_num   	: [1 x nTarg] target number of every target
- target_pos  	: [1 x nTarg] target position of every target
(convention for target_pos: 1 is central target, 2 is 0° or closest to >0°, i.e., rightward, then counterclockwise)

## SESSION INFO
- nMove         : [double] number of constrained movements per trial
- nReach        : [double] number of target-to-target hand reaches per trial
- attempts      : [nTrial x 1] number of attempts per trial including the final successful attempt
- target_seq  	: [nTrial x nReach+1] list of target NUMBER in the order they were reached in the trial (but they could be presented together)
- targon_times  : [nTrial x nReach+1] time of target on events (in s, rel. to session start) 
- targoff_times : [nTrial x nReach+1] time of target off events (in s, rel. to session start) 
- targreached_times : [nTrial x nReach+1] time of target reached events (in s, rel. to session start) - sometimes missing for target 1...
- reach_dir	    : [nTrial x nReach] reach direction (in deg)
- reach_dist	: [nTrial x nReach] reach distance (in cm)
- reach_xstart	: [nTrial x nReach] reach x start position (in cm)
- reach_ystart	: [nTrial x nReach] reach y start position (in cm)
- reach_xend	: [nTrial x nReach] reach x end position (in cm)
- reach_yend	: [nTrial x nReach] reach y end position (in cm)

## TRIAL INFO
- start_label   : [str] event label used to align trial data (start)
- stop_label    : [str] event label used to align trial data (stop)
- win           : [1 x 2] offsets in s around start and stop events for slicing data
- targoff_t     : [nTrial x nReach+1] time of current target offset (in s, rel. to start event)
- targon_t      : [nTrial x nReach+1] time of next target onset (in s, rel. to start event)
- targreached_t : [nTrial x nReach+1] time of next target reached (in s, rel. to start event) for each reach
- RT            : [nTrial x nMove] reaction time (in s) following each target offset
- move_t        : [nTrial x nMove] time of movement onset (in s, rel. to start event) following each target onset
- maxVel_t      : [nTrial x nMove] time of max velocity (in s, rel. to start event) following each target onset
- rew_t         : [nTrial x 1] time of reward (in s, rel. to start event)
- rew_times     : [nTrial x 1] time of reward (in s, rel. to session start)
- trial_id      : [nTrial x 1] trial # in the session

## BEHAVIORAL INFO
- behav_t       : [1 x nTimeBehav] time vector between (start+win(1);stop+win(2)) sampled at behav_wbin
- behav_wbin    : [double] size of the time bin (in s) for behav_t
- eye_x         : [nTrial x nTimeBehav] eye x coord. (in cm) for every trial and time point
- eye_y         : [nTrial x nTimeBehav] eye y coord. (in cm) for every trial and time point
- hand_x        : [nTrial x nTimeBehav] hand x coord. (in cm) for every trial and time point
- hand_y        : [nTrial x nTimeBehav] hand y coord. (in cm) for every trial and time point
- hand_dir      : [nTrial x nTimeBehav] hand direction (in deg) for every trial and time point
- hand_vel      : [nTrial x nTimeBehav] hand speed (in cm/s) for every trial and time point
- hand_accel    : [nTrial x nTimeBehav] hand speed (in cm/s^2) for every trial and time point
- hand_jerk     : [nTrial x nTimeBehav] hand speed (in cm/s^3) for every trial and time point
- saccade       : [1 x nTrial struct] saccade information for every trial
    * .nSacc      : [double] number of saccades detected in the trial
    * .tStart     : [1 x nSacc] time of saccade start (in s, rel. to start event)
    * .tEnd       : [1 x nSacc] time of saccade end (in s, rel. to start event)
    * .time       : [1 x nSacc] time of saccade (in s, rel. to start event) - by convention is the saccade end
    * .xStart     : [1 x nSacc] x position of saccade start (in cm)
    * .yStart     : [1 x nSacc] y position of saccade start (in cm)
    * .xEnd       : [1 x nSacc] x position of saccade end (in cm)
    * .yEnd       : [1 x nSacc] y position of saccade end (in cm)
    * .xDist      : [1 x nSacc] x distance of saccade (in cm)
    * .yDist      : [1 x nSacc] y distance of saccade (in cm)
    * .euclidDist : [1 x nSacc] euclidean distance of saccade (in cm)
    * .peakVel    : [1 x nSacc] peak velocity of the saccade(in cm/s)

## NEURAL INFO
- neural_t      : [nTimeNeural x 1] time vector between (start+win(1);stop+win(2)) sampled at neural_wbin
- neural_wbin   : [double] size of the time bin (in s) for neural_t
- neural_wkernel: [double] std of Gaussian kernel used to smooth neural data in GPFA 
- recordings    : [nRec x 1] name of each recording (e.g., one per cerebus)
- nRec          : [double] number of simultaneous recordings
- ch            : [nCluster x 3] for each recording : sorted cluster number | associated channel | associated array
- ch_map        : [nArray x nChPerArray] for multi-array recordings only, identified which channels is on which array
(convention: for V4A data, there are 2 recordings: .m and .v - for .m only 1 array, for .v 4 arrays: 1=V1, 2=V2, 3=DP, 4=7a) 
- id_clust      : [nUnit x 1] for each recording : cluster number associated with units that had at least 1 spike in the entire session
- gpfa_clust2keep : [nUnit x 1] for each recording : boolean indicating if the unit was kept for GPFA (only those that had at least 1 spike in the trial period of interest)
- gpfa_clust    : [nNeuron x 1] for each recording : cluster number associated with neurons kept by GPFA
- gpfa_loadings : [nNeuron x nFactor] for each recording : orthonormal basis mapping factors to neurons kept by GPFA
- factors       : [nTimeNeural x nFactor x nTrial] for each recording : smooth GPFA factors for every trial
- spike_counts  : [nMs x nNeuron x nTrial] for each recording : spike counts binned at 1-ms resolution 

- state_prep    : [nTrial x nFactor] preparatory state for every trial in full factor space
- avg_state_prep: [nCond x nFactor] averaged prep state for every condition in full factor space  
- mean_prep     : [1 x nFactor] grand mean across conditions of prep states in the full factor space
- coeff_prep    : [nFactor x nPC] loading matrix mapping factors onto PCs
- coeff2D_prep  : [nFactor x 2] reduced loading matrix including only 2 PCs
- proj2D_avg_state_prep     : [nCond x 2] projection of average prep state in 2D PC space
- proj2D_state_prep         : [nTrial x 2] projection of single-trial state in 2D PC space
- proj2D_singletrial_state  : [nTimeNeural x 2 x nTrial] projection of single trial factors in 2D PC space

- psth_perTarg_win          : [1 x 2] offsets in s relative to target or movement onset
- psth_perTarg_t            : [1 x nTime] time vector for psth aligned target or movement onset
- psth_perTarg              : {nMove}[nTime x nUnit x nCond] smoothed condition-specific trial-averaged psth aligned to all targ/move onsets
- psth_perTarg_bootstrap    : {nMove}{nCond}[nTime x nUnit x nBootstrap] bootstrapped psth aligned to all targ/move onsets
- psth_perTarg_lowCI        : {nMove}[nTime x nUnit x nCond] 98% CI lower bound for psth aligned to all targ/move onsets
- psth_perTarg_highCI       : {nMove}[nTime x nUnit x nCond] 98% CI upper bound for psth aligned to all targ/move onsets

- factors_perTarg_win       : [1 x 2] offsets in s relative to target or movement onset
- factors_perTarg_t         : [1 x nTime] time vector for factors aligned target or movement onset
- factors_perTarg           : {nMove}[nTime x nUnit x nCond] factors aligned to all targ/move onsets
- factors_perTarg_bootstrap : {nMove}{nCond}[nTime x nUnit x nBootstrap] bootstrapped factors aligned to all targ/move onsets 
- factors_perTarg_lowCI     : {nMove}[nTime x nUnit x nCond] 98% CI lower bound for factors aligned to all targ/move onsets
- factors_perTarg_highCI    : {nMove}[nTime x nUnit x nCond] 98% CI upper bound for factors aligned to all targ/move onsets