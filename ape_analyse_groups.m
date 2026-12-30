function results = ape_analyze_groups(config)
% Run descriptives, group comparisons, and reliability for configured groups.
% groupingMode can be clinical, project, or custom. Custom mode requires a
% groupDefinitions table with Group and ParticipantID columns.
% Optional config fields: comparisonGroups, medicationComparisonGroups,
% excludedIDs, saveTables and outputSuffix.
if nargin < 1
    config = struct();
end

% set defaults, if not passed
if ~isfield(config, 'dataRoot')
    config.dataRoot = "Z:\pb\KPP_KPN_joined\Aperiodic\Alena\Data\allApe";
end
if ~isfield(config, 'files')
    config.files = struct();
    config.files.rawQuestFile = "allApe_raw_quest_data.csv";
    config.files.participants = "ape_all_participant_data_save.csv";
    config.files.scales       = "allApe_subscale_data.csv";
end
if ~isfield(config, 'groupingMode')
    config.groupingMode = "clinical";
end
if ~isfield(config, 'outputSuffix')
    config.outputSuffix = string(config.groupingMode) + "_groups";
end
if ~isfield(config, 'groupDefinitions')
    config.groupDefinitions = table();
end
if ~isfield(config, 'saveTables')
    config.saveTables = false;
end
if ~isfield(config, 'excludedIDs')
    % TODO: Finalize participant exclusion criteria; currently no IDs are excluded.
    config.excludedIDs = strings(0, 1);
end


[analysisData, groupMembership, scaleVariables] = ape_prepare_analysis_data( ...
    config.dataRoot, config.files, config.groupingMode, config.groupDefinitions, config.excludedIDs);
groupNames = unique(groupMembership.Group, 'stable');
comparisonGroups = getConfigGroups(config, 'comparisonGroups', groupNames(groupNames ~= "TOTAL"));

% this determines which groups are included in the chi-square test
if isfield(config, 'medicationComparisonGroups')
    medicationGroups = string(config.medicationComparisonGroups);
elseif string(config.groupingMode) == "clinical"
    medicationGroups = comparisonGroups(comparisonGroups ~= "HC");
else
    medicationGroups = comparisonGroups;
end

% calculate descriptives, group comparisons and cronbach's alpha per group
descriptives = ape_group_descriptives(analysisData, groupMembership, scaleVariables);
comparisons = ape_group_statistics(analysisData, groupMembership, ...
    comparisonGroups, medicationGroups, scaleVariables);
reliability = ape_group_reliability( ...
    fullfile(config.dataRoot, config.files.rawQuestFile), groupMembership);

if config.makeTables
    outputSuffix = matlab.lang.makeValidName(char(config.outputSuffix));
    writetable(descriptives, fullfile(config.dataRoot, ...
        "allApe_descriptives_by_" + outputSuffix + ".csv"));
    writetable(comparisons, fullfile(config.dataRoot, ...
        "allApe_group_comparisons_by_" + outputSuffix + ".csv"));
    writetable(reliability, fullfile(config.dataRoot, ...
        "allApe_cronbach_alpha_by_" + outputSuffix + ".csv"));
end

results = struct( ...
    'AnalysisData', analysisData, ...
    'GroupMembership', groupMembership, ...
    'Descriptives', descriptives, ...
    'Comparisons', comparisons, ...
    'Reliability', reliability);
end

function groups = getConfigGroups(config, fieldName, defaultGroups)
if isfield(config, fieldName)
    groups = string(config.(fieldName));
else
    groups = string(defaultGroups);
end

if any(groups == "TOTAL")
    error("The TOTAL group is descriptive only and cannot be a comparison group.");
end
end
