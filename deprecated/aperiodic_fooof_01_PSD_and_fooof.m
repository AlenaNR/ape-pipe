%% extracts aperiodic parameters without the need for extra python script, as fooof is called from brainstorm toolbox from within matlab
% dependencies: fieldtrip toolbox
% ANR, October 2026
clear

addpath Z:pb\KPP_KPN_joined\DynBU\analyses\toolboxes\fieldtrip-lite-20260518\fieldtrip-20260518\
%addpath("C:Users\bbe0557\HomeOffice\toolboxes\brainstorm3\")
addpath("C:\Users\bbe0557\HomeOffice\toolboxes\fooof_mat-main\fooof_mat\")

pyversion('C:\Users\bbe0557\.conda\envs\spectral_analyses\python.exe')  % path to where numpy is installed
% using fieldtrip, which in turn calls brainstorm? or just fallback to the
% python implementation
ft_defaults;

project = "ApeInt";

if project == "ApeInt"
    DataRoot = "Z:\pb\KPP_KPN_joined\Aperiodic\Alena\Data";
    OutDir = "Z:\pb\KPP_KPN_joined\Aperiodic\Alena\Data\allApe";
    SubjectInfo = readtable(fullfile(OutDir, 'ape_all_participant_data.csv'));
else
    error("project needs to be defined!\n")
end

% 
% subs = dir(fullfile(EEGroot, 'sub-*'));
% subs = {subs.name};
specparamSettings = struct( ...
'peak_width_limits',[2 16], ...
'peak_threshold', 2);
%settings.peak_width_limts
%       settings.max_n_peaks
%       settings.min_peak_height
%       settings.peak_threshold
%       settings.aperiodic_mode
%       settings.verbose
cond = "open";

% mne.read_epochs_eeglab ?to read data into brainstorm?

% for i = 1: height(SubjectInfo)
%     ID = SubjectInfo.apeID(i);
%     project = SubjectInfo.Project(i);
%     subNum = string(extractAfter(SubjectInfo.ID(i), '_'));
subNum = "185";
    subfolderName = strjoin(["sub"  subNum], '-');

    %filepath = fullfile(DataRoot, project, "derivatives\preprocessed_eeg_baseline\06_epoched_runica", subfolderName);
    filepath = "C:\Users\bbe0557\HomeOffice\tempData\eeg\AD2\derivatives\06_epoched_runica\sub-185";
    filename = sprintf("sub-%s_ses-01_task-baseline_eeg_cond-%s_epoched_final.set", subNum, cond);
    
    cfg = []; 
    cfg.dataset = fullfile(filepath, filename);
    cfg.channel = {'all', '-SCR', '-Startle', '-ECG', '-EKG', '-IO1', '-IO2', '-LO1', '-LO2'};
    try
        data = ft_preprocessing(cfg);
    catch
        warning('%s: no EEG data found for Cond %s. Skipping...', subfolderName, cond)
%        continue
    end
    
    % settings from fieldtrip tutorial: to be revisited! specifically regarding
    % method settings
    cfg               = [];
    %cfg.taper         = 'hanning';
    cfg.tapsmofrq     = 1;
    %cfg.pad           = 5; % Default cfg.pad='maxperlen' can run slowly. Consider using cfg.pad='nextpow2' for more efficient FFT computation.
    cfg.method        = 'mtmfft';
    % cfg.output        = 'fooof_aperiodic';
    % aperiodic         = ft_freqanalysis(cfg, data);
    cfg.output        = 'pow';
    PSD               = ft_freqanalysis(cfg, data);

    specparams = fooof_group(PSD.freq, PSD.powspctrm', [0.1 100], specparamSettings);

    saveDir = fullfile(OutDir, "PSD", subfolderName, cond);
    if ~exist("saveDir", "dir")
        mkdir(saveDir)
    end
    fprintf("Saving PSD and aperiodic parameters for %d ...", ID)
    save(fullfile(outDir, subs{i}, "PSD_and_ApeParam.mat"), 'PSD', 'aperiodic')
%end