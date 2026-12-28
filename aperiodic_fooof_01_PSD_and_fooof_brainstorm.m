%% BRAINSTORM TOOLBOX PSD/SPECPARAM PIPELINE: EEGLAB epochs -> direct PSD -> SpecParam
%
% This script intentionally does not use a Brainstorm Protocol or database.
% Source data are read directly from DataRoot and results are written to OutDir.

clearvars;
clc;

date_today = string(datetime('today', 'Format', 'yyyy-MM-dd'));
%% ================= USER SETTINGS ==============================
project = "ApeInt";
cond = "open";

protocolName = "ApeIntSpecparam"; %#ok<NASGU>

% Selection: 'all', 'one', or 'list'
selectionMode = 'all';
oneSubject = 'sub-10005';
subjectList = {'sub-10002', 'sub-30003'};

skipExistingSubjects = true;
testOnlyFirst = false;

if project == "ApeInt"
    DataRoot = "Z:\pb\KPP_KPN_joined\Aperiodic\Alena\Data\allApe\preproc";
    OutDir = fullfile(DataRoot, "spectral");
    eeglabDir = "C:\Users\bbe0557\HomeOffice\toolboxes\eeglab2026.0.0";
    fieldtripDir = "Z:\pb\KPP_KPN_joined\DynBU\analyses\toolboxes\fieldtrip-lite-20260518\fieldtrip-20260518";
    brainstormDir = "C:\Users\bbe0557\HomeOffice\toolboxes\brainstorm3";
elseif project == "HO"
    DataRoot = "C:\Users\bbe0557\HomeOffice\tempData\eeg\AD2\";
    OutDir = fullfile(DataRoot, "preproc", "spectral");
    eeglabDir = "C:\Users\bbe0557\HomeOffice\toolboxes\eeglab2026.0.0";
    fieldtripDir = "Z:\pb\KPP_KPN_joined\DynBU\analyses\toolboxes\fieldtrip-lite-20260518\fieldtrip-20260518";
    brainstormDir = "C:\Users\bbe0557\HomeOffice\toolboxes\brainstorm3";
else
    error("project needs to be defined!")
end

% addpath(genpath(eeglabDir));
% addpath(fieldtripDir);
% addpath(brainstormDir);
ft_defaults;

% if ~brainstorm('status')
%     brainstorm nogui;
% end

sourceRoot = fullfile(DataRoot, "derivatives", "06_epoched_runica");

logDir = OutDir;
logName = strjoin([date_today cond protocolName "log"], "_");
logFile = fullfile(logDir, logName+".csv");
if exist(fullfile(logDir, logName), 'file')
    logCount = numel(dir(fullfile(logDir, logName+"*.csv")));
    logName = sprintf('%s_%03d.csv', logName, logCount+1);
end

%% ================= SAFETY & SETUP =============================

if ~isfolder(sourceRoot)
    error('Source folder not found: %s', sourceRoot);
end
% if exist('pop_loadset', 'file') ~= 2
%     error('EEGLAB pop_loadset not found. Add EEGLAB to the MATLAB path.');
% end
if exist('ft_freqanalysis', 'file') ~= 2
    error('FieldTrip ft_freqanalysis not found. Add FieldTrip to the MATLAB path.');
end
if exist('process_fooof', 'file') ~= 2
    error('process_fooof not found. Add Brainstorm to the MATLAB path.');
end
if ~isfolder(logDir)
    mkdir(logDir);
end

%% ================= SELECT PARTICIPANTS ========================
sourceDirs = dir(fullfile(sourceRoot, 'sub-*'));
sourceDirs = sourceDirs([sourceDirs.isdir]);
available = sort(string({sourceDirs.name}));

switch lower(selectionMode)
    case 'all'
        selected = available;
    case 'one'
        selected = string(oneSubject);
    case 'list'
        selected = string(subjectList);
    otherwise
        error('selectionMode must be all, one, or list.');
end
selected = unique(selected, 'stable');

if isempty(selected)
    error('No subjects selected.');
end

if any(~ismember(selected, available))
    disp(selected(~ismember(selected, available)));
    error('Some selected subjects have no source folder.');
end

if testOnlyFirst && numel(selected) > 1
    fprintf('TEST MODE: only first of %d selected subjects will run.\n', numel(selected));
    selected = selected(1);
end

fprintf('\nSelected subjects: %d (direct DataRoot processing)\n', numel(selected));

%% ================= PROCESS EACH SUBJECT =======================
logSubject = strings(0,1);
logEpochs = nan(0,1);
logFinalPSD = strings(0,1);
logSpecParam = strings(0,1);
logStatus = strings(0,1);
logMessage = strings(0,1);

for i = 1:numel(selected)
    subjectID = selected(i);
    nEpochs = NaN;
    finalPSD = "";
    specFile = "";
    status = "ERROR";
    message = "";
    fprintf('\n[%d/%d] %s\n', i, numel(selected), subjectID);

    try
        if isempty(cond)
            error('Pipeline not yet adjusted for combining conditions.');
        end

        sourceDir = fullfile(sourceRoot, char(subjectID));
        setFiles = dir(fullfile(sourceDir, sprintf('*%s_epoched_final.set', cond)));
        if numel(setFiles) ~= 1
            error('Expected exactly one set for condition %s; found %d.', cond, numel(setFiles));
        end
        setPath = fullfile(setFiles(1).folder, setFiles(1).name);

        conditionName = cond;
        if strcmpi(cond, "open")
            conditionName = "eyesopen";
        elseif strcmpi(cond, "closed")
            conditionName = "eyesclosed";
        end

        outSubjectDir = fullfile(OutDir, char(subjectID));
        conditionDir = fullfile(outSubjectDir, conditionName);

        finalPSD = fullfile(conditionDir, sprintf('%s_timefreq_psd_average.mat', subjectID));
        specFile = fullfile(conditionDir, sprintf('%s_timefreq_psd_average_specparam.mat', subjectID));

        if isfolder(conditionDir) && isfile(finalPSD) && isfile(specFile) && skipExistingSubjects
            status = "SKIPPED_EXISTING";
            message = "Existing PSD and SpecParam outputs found; no changes made";
            fprintf('  SKIP: existing outputs found.\n');
        else
            if ~isfolder(conditionDir)
                mkdir(conditionDir);
            end

            cfg = []; 
            cfg.dataset = setPath;
            cfg.channel = {'all', '-SCR', '-Startle', '-ECG', '-EKG', '-IO1', '-IO2', '-LO1', '-LO2', '-GSR_MR_100_xx'};
            try
                ftData = ft_preprocessing(cfg);
            catch
                warning('%s: no EEG data found for Cond %s. Skipping...', subfolderName, cond)
                continue
            end
            
            nEpochs = ftData.trials; % check if this is the right field!
            
            cfg = [];
            cfg.method = 'mtmfft';
            cfg.taper = 'hanning';
            cfg.output = 'pow';
            cfg.pad = 'nextpow2';
            cfg.foilim = [0.1 60];
            PSD = ft_freqanalysis(cfg, ftData);

            if isfield(PSD, 'powspctrm')
                if ndims(PSD.powspctrm) == 3
                    PSD.powspctrm = squeeze(mean(PSD.powspctrm, 1));
                end
                if size(PSD.powspctrm, 1) ~= numel(PSD.label)
                    PSD.powspctrm = squeeze(mean(PSD.powspctrm, 1));
                end
            end

            PsdMat = struct();
            PsdMat.Type = 'timefreq';
            PsdMat.Comment = 'PSD';
            PsdMat.Time = 0;
            PsdMat.TimeBands = [];
            PsdMat.Freqs = PSD.freq;
            PsdMat.TF = reshape(PSD.powspctrm, [size(PSD.powspctrm, 1), 1, numel(PSD.freq)]);
            PsdMat.RowNames = string(PSD.label);
            PsdMat.ColNames = {};
            PsdMat.DataType = 'power';
            PsdMat.Options = struct();
            save(finalPSD, '-struct', 'PsdMat');

            sProcess = process_fooof('GetDescription');
            sProcess.options.implementation.Value = 'matlab';
            sProcess.options.freqrange.Value = {[0.1 60], 'Hz', 1};
            sProcess.options.powerline.Value = '50';
            sProcess.options.method.Value = 'leastsquare';
            sProcess.options.peakwidth.Value = {[1.5 12], 'Hz', 1};
            sProcess.options.maxpeaks.Value = {3, '', 0};
            sProcess.options.minpeakheight.Value = {3, 'dB', 1};
            sProcess.options.proxthresh.Value = {2, 'stdev of peak model', 2};
            sProcess.options.apermode.Value = 'fixed'; % options: 'fixed' or 'knee'
            sProcess.options.guessweight.Value = 'weak';
            sProcess.options.sorttype.Value = 'param';
            sProcess.options.sortparam.Value = 'frequency';

            sInputs = struct('FileName', {char(finalPSD)}, 'iStudy', []);
            outputFiles = process_fooof('Run', sProcess, sInputs);
            if numel(outputFiles) ~= 1
                error('Brainstorm process_fooof returned %d files (expected one).', numel(outputFiles));
            end
            specFile = string(outputFiles{1});

            status = "OK";
            message = "Direct EEGLAB/FieldTrip PSD and SpecParam completed";
            fprintf('  OK: %s\n', subjectID);
        end
    catch ME
        status = "ERROR";
        message = string(ME.message);
        fprintf(2, '  ERROR %s: %s\n', subjectID, ME.message);
    end

    logSubject(end+1,1) = subjectID;
    logEpochs(end+1,1) = nEpochs;
    logFinalPSD(end+1,1) = finalPSD;
    logSpecParam(end+1,1) = specFile;
    logStatus(end+1,1) = status;
    logMessage(end+1,1) = message;

    PipelineLog = table(logSubject, logEpochs, logFinalPSD, logSpecParam, logStatus, logMessage, ...
        'VariableNames', {'Subject','NEpochs','FinalPSD','SpecParamFile','Status','Message'});
    writetable(PipelineLog, fullfile(logDir, logName), 'WriteMode', 'overwrite');
end

fprintf('\nFinished: %d OK, %d errors, %d skipped.\n', ...
    sum(PipelineLog.Status == "OK"), ...
    sum(PipelineLog.Status == "ERROR"), ...
    sum(PipelineLog.Status == "SKIPPED_EXISTING"));
fprintf('Log: %s\n', fullfile(logDir, logName));
