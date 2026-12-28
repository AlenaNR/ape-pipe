% Inspect FOOOF results and collect parameters and GOF in table
% pull epochs retained (also in percent from preproc logs), fit error/R² from the specparam fits, exponent, offset

clear

dateParams = struct('date_today', string(datetime('today', 'Format', 'yyyy-MM-dd')), ...
    'format', 'dd-MMM-yyyy HH:mm:ss', 'locale', 'de_DE');

DataRoot = "Z:\pb\KPP_KPN_joined\Aperiodic\Alena\Data\allApe\preproc";
cond = "open";

specRoot = fullfile(DataRoot, "spectral\");%sub-10005\eyesopen\sub-10005"
qcRoot   = fullfile(DataRoot, "derivatives\qc");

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

variableTypes = {'string', 'double', 'double', 'double', 'double', 'double', 'logical'};
variableNames = {'subLabel', 'n_epochs_kept', 'prop_rejected_total', ...
                 'meanExponent', 'meanOffset', 'fitError', 'excluded'};

main_table = table('Size', [0, numel(variableNames)], ...
                   'VariableTypes', variableTypes, ...
                   'VariableNames', variableNames);

%% LOOP OVER SUBJECTS

for sub = 1:numel(Subjects)
    excluded = false;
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
        if epochRow.status ~= "success"
            excluded = true;
        end
    end
    if isempty(specRow) || specRow.Status ~= "success"
        warning('[WARNING] No specparam info found for %s\n', subLabel)
        excluded = true;
        meanExponent = NaN;
        meanOffset = NaN;
        fitError = NaN;
    else
        % load specparam file
        subFolder = fullfile(specRoot, subLabel);
        subFile = string(subLabel)+filePattern_SpecParam;
        subFile = erase(subFile, '*');

        files = dir(fullfile(subFolder, cond, subFile));

        if ~isempty(files)
            load(fullfile(files(1).folder, files(1).name), 'Options')
            meanExponent = mean(Options.FOOOF.results.aperiodic_params(:, 2));
            meanOffset = mean(Options.FOOOF.results.aperiodic_params(:, 1));
            fitError = mean(Options.FOOOF.results.r_squared);
        else
            warning('[WARNING] No SpecParam file found for %s\n', subLabel)
            excluded = true;
            meanExponent = NaN;
            meanOffset = NaN;
            fitError = NaN;
        end
    end

    newRow = table(string(subLabel), double(n_epochs_kept), double(prop_rejected_total), ...
                double(meanExponent), double(meanOffset), double(fitError), logical(excluded), ...
                'VariableNames', main_table.VariableNames);
    
    main_table = [main_table; newRow]; %# AGROW

    % plot PSD and aperiodic fit (fooofResults.data)

    % collect parameters in table with columns: subLabel, meanExponent, 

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