% Inspect FOOOF results and collect parameters and GOF in table
% pull epochs retained (also in percent from preproc logs), fit error/R² from the specparam fits, exponent, offset

clear
addpath("functions\")

dateParams = struct('date_today', string(datetime('today', 'Format', 'yyyy-MM-dd')), ...
    'format', 'dd-MMM-yyyy HH:mm:ss', 'locale', 'de_DE');

DataRoot = "Z:\pb\KPP_KPN_joined\Aperiodic\Alena\Data\allApe\preproc";
cond = "open";

specRoot = fullfile(DataRoot, "spectral\");%sub-10005\eyesopen\sub-10005"
qcRoot   = fullfile(DataRoot, "derivatives\qc");

OutDir = fullfile(specRoot, "QC");

filePattern_EpochQC = "*summary_all_subjects.csv";
vars_EpochQC = {'subject_id', 'condition', 'status' 'n_epochs_total', 'n_rejected_total', 'n_epochs_kept', 'prop_rejected_total'};

filePattern_SpecParam_Log = "*"+cond+"_ApeIntSpecparam_log*";
vars_SpecParamLog = {'Subject', 'Status', 'Message'};

filePattern_SpecParam = "*_timefreq_psd_average_specparam.mat";

%% RESOLVE FILES AND FOLDERS
epoching_log = getLatestFile(fullfile(qcRoot, "06_epoch_rej"), filePattern_EpochQC, dateParams);
specparam_log = getLatestFile(specRoot, filePattern_SpecParam_Log, dateParams);

epoching_info = readVariablesFromTable(epoching_log, vars_EpochQC);
epoching_info = epoching_info(contains(lower(epoching_info.condition), cond), :);
specparam_info = readVariablesFromTable(specparam_log, vars_SpecParamLog);

Subjects = dir(fullfile(specRoot, 'sub*'));
Subjects = Subjects([Subjects.isdir]);

variableTypes = {'string', 'double', 'string', 'double', 'double', 'double', 'logical'};
variableNames = {'subLabel', 'n_epochs_kept', 'percent_rejected', ...
                 'meanExponent', 'meanOffset', 'fitError', 'excluded'};

main_table = table('Size', [0, numel(variableNames)], ...
                   'VariableTypes', variableTypes, ...
                   'VariableNames', variableNames);

%% LOOP OVER SUBJECTS

for sub = 1%:numel(Subjects)
    excluded = false;
    plotDataAvailable = false;
    subLabel = Subjects(sub).name;

    % check in logs
    epochRow = epoching_info(strcmp(epoching_info.subject_id, subLabel), :);
    specRow = specparam_info(strcmp(specparam_info.Subject, subLabel), :);

    if isempty(epochRow)
        warning('[WARNING] No epoching info found for %s\n', subLabel)
        continue
    else
        n_epochs_kept = epochRow.n_epochs_kept;
        prop_rejected_total = epochRow.prop_rejected_total;
        percent_rejected = sprintf('%.3f', prop_rejected_total);
        if epochRow.status ~= "saved"
            excluded = true;
        end
    end
    if isempty(specRow) || specRow.Status == "ERROR"
        warning('[WARNING] No specparam info found for %s\n', subLabel)
        excluded = true;
        meanExponent = NaN;
        meanOffset = NaN;
        fitError = NaN;
    else
        % load specparam file
        if contains(cond, "open")
            condFolder = "eyesopen";
        elseif contains(cond, "close")
            condFolder = "eyesclosed";
        else
            error('unknown condition specified: %s', cond)
        end
        subFolder = fullfile(specRoot, subLabel);
        subFile = string(subLabel)+filePattern_SpecParam;
        subFile = erase(subFile, '*');

        files = dir(fullfile(subFolder, condFolder, subFile));

        if ~isempty(files)
            load(fullfile(files(1).folder, files(1).name), 'Options')
            FooofData = Options.FOOOF.data;
            freqs = Options.FOOOF.freqs;
            meanExponent = mean([Options.FOOOF.aperiodics.exponent]);
            meanOffset = mean([Options.FOOOF.aperiodics.offset]);
            fitError = mean([Options.FOOOF.stats.r_squared]);
            plotDataAvailable = true;
        else
            warning('[WARNING] No SpecParam file found for %s\n', subLabel)
            excluded = true;
            meanExponent = NaN;
            meanOffset = NaN;
            fitError = NaN;
        end
    end

    newRow = table(string(subLabel), double(n_epochs_kept), string(percent_rejected), ...
                double(meanExponent), double(meanOffset), double(fitError), logical(excluded), ...
                'VariableNames', variableNames);
    
    % collect parameters in table
    main_table = [main_table; newRow]; %# AGROW

    % plot PSD and aperiodic fit

    if plotDataAvailable
        cfg = plot_config(2, true);
        cfg.Title = sprintf('%s: Spectrum and fit (nEpochs = %d/%d)', subLabel, n_epochs_kept, epochRow.n_epochs_total);
        cfg.Save = true;
        if prop_rejected_total > 0.75
            cfg.OutputFile = fullfile(OutDir, "plots", condFolder, sprintf('Check_spectrum_fit_%s.png', subLabel));
        else
            cfg.OutputFile = fullfile(OutDir, "plots", condFolder, sprintf('spectrum_fit_%s.png', subLabel));
        end

        %cfg.fig.visible = 'on';
        cfg.SE = false;
        cfg.plot_observations = true; % will not be done if SE = true

        [PSD, Fit] = getSpecParamArray(FooofData, freqs);

        plot_spectra_and_fit(freqs, PSD, Fit, cfg);

        close;
    end

    writetable(main_table, fullfile(OutDir, 'all_subs_specparam_and_GOF.csv'))

end


function filename = getLatestFile(folder, pattern, dateParams)
    files = dir(fullfile(folder, pattern));
    if isempty(files)
        filename = '';
        return
    elseif numel(files) > 1
        logDates = {files.date};
        logTimes = datetime(logDates, ...
            'InputFormat', dateParams.format, ...
            'Locale', dateParams.locale);
        
        [~, latestLogIdx] = max(logTimes);
        filename = fullfile(files(latestLogIdx).folder, files(latestLogIdx).name);
        warning('Multiple files found for %s: using latest log from %s', pattern, files(latestLogIdx).date);
    else
        filename = fullfile(files(1).folder, files(1).name);
    end
end


function tableData = readVariablesFromTable(filepath, vars)
    if ~isfile(filepath)
        error('File not found: %s', filepath);
    end
    opts = detectImportOptions(filepath);
    opts.SelectedVariableNames = vars;
    tableData = readtable(filepath, opts);
end

function [PSD, Fit] = getSpecParamArray(data, freqs)
    % Input: struct of fooof output, freqs vector
    nChannels = numel(data);
    nFreqs = numel(freqs);
    
    PSD = zeros(nChannels, nFreqs);
    Fit = zeros(nChannels, nFreqs);
    
    for ch = 1:nChannels
        psdVector = data(ch).fooofed_spectrum(:);
        fitVector = data(ch).ap_fit(:);
    
        if numel(psdVector) ~= nFreqs
            error('Channel %d has %d PSD values; expected %d.', ...
                ch, numel(psdVector), nFreqs);
        end
        if numel(fitVector) ~= nFreqs
            error('Channel %d has %d fit values; expected %d.', ...
                ch, numel(fitVector), nFreqs);
        end
    
        PSD(ch, :) = psdVector.';
        Fit(ch, :) = fitVector.';
    end
    
    assert(all(size(PSD) == [nChannels nFreqs]) & all(size(Fit) == [nChannels nFreqs]), ...
        sprintf('PSD and Fit arrays should be [%d %d], are [%d %d]', nChannels, nFreqs, size(PSD,1), size(PSD,2)))

end