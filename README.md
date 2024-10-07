# v4a
Analyze and visualize data from the vision4action project (drawing, landing, and co-draw tasks)

The folder is organized as follows:
- data          : raw data files (not synched on git)
- docs          : documentation related to the project
- utils         : functions used to process/compute the data
- scripts       : scripts used to analyze/visualize the data 
- figs          : figures resulting from "scripts"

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

## TRIAL INFO
- nMove         : [double] number of constrained movements per trial
- nReach        : [double] number of target-to-target hand reaches per trial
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
        - .nSacc      : [double] number of saccades detected in the trial
        - .tStart     : [1 x nSacc] time of saccade start (in s, rel. to start event)
        - .tEnd       : [1 x nSacc] time of saccade end (in s, rel. to start event)
        - .time       : [1 x nSacc] time of saccade (in s, rel. to start event) - by convention is the saccade end
        - .xStart     : [1 x nSacc] x position of saccade start (in cm)
        - .yStart     : [1 x nSacc] y position of saccade start (in cm)
        - .xEnd       : [1 x nSacc] x position of saccade end (in cm)
        - .yEnd       : [1 x nSacc] y position of saccade end (in cm)
        - .xDist      : [1 x nSacc] x distance of saccade (in cm)
        - .yDist      : [1 x nSacc] y distance of saccade (in cm)
        - .euclidDist : [1 x nSacc] euclidean distance of saccade (in cm)
        - .peakVel    : [1 x nSacc] peak velocity of the saccade(in cm/s)

## NEURAL INFO
- neural_t      : [1 x nTimeNeural] time vector between (start+win(1);stop+win(2)) sampled at neural_wbin
- wbin          : [double] size of the time bin (in s) for neural_t
- wkernel       : [double] std of Gaussian kernel used to smooth neural data in GPFA 
- id_clust      : [nNeuron x 1] 
- ch            : contains two fields .m and .v resp. for motor and visual areas
- ch_map        :
- rates         : [nTimeNeural x nNeuron]
- factors       : [nTimeNeural x nFactors x nTrial]


