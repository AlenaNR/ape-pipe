function [analysisData, groupMembership, scaleVariables] = ape_prepare_analysis_data( ...
    dataRoot, files, groupingMode, groupDefinitions, excludedIDs)
% Load participant/subscale data and assign participants to analysis groups.
if nargin < 4 || isempty(groupDefinitions)
    groupDefinitions = table();
end
if nargin < 5
    excludedIDs = strings(0, 1);
end

participantPath = fullfile(dataRoot, files.participants);
scalePath = fullfile(dataRoot, files.scales);
participantData = readtable(participantPath);
scaleData = readtable(scalePath);

requiredParticipantVariables = ["apeID", "Gender", "Age", "EducationYears", "PsychMed"];
missingVariables = requiredParticipantVariables( ...
    ~ismember(requiredParticipantVariables, string(participantData.Properties.VariableNames)));
if ~isempty(missingVariables)
    error("Missing participant column(s) in %s: %s", participantPath, ...
        strjoin(missingVariables, ", "));
end

% TO-DO: can't this be pulled dynamically from the dictionary I just created?

scaleVariables = ["ASIsum", "BDI_2", "OCI_R", "PSQ_Gesamt", "BIS", ...
    "BAS_Antrieb", "BAS_Spasssuche", "BAS_Belohnungsempfaenglichkeit", ...
    "STAI_T", "STAI_S", "PSWQ", "IUS12_Gesamt"];
requiredScaleVariables = ["apeID", scaleVariables, "RS11_Gesamt", "RS13_Gesamt"];
missingVariables = requiredScaleVariables( ...
    ~ismember(requiredScaleVariables, string(scaleData.Properties.VariableNames)));
if ~isempty(missingVariables)
    error("Missing subscale column(s) in %s: %s", scalePath, ...
        strjoin(missingVariables, ", "));
end

participantData.apeID = string(participantData.apeID);
scaleData.apeID = string(scaleData.apeID);
if any(ismissing(participantData.apeID)) || any(strlength(participantData.apeID) == 0)
    error("Participant IDs must not be missing or empty.");
end
if numel(unique(participantData.apeID)) ~= height(participantData)
    error("Participant IDs are not unique in %s.", participantPath);
end
if numel(unique(scaleData.apeID)) ~= height(scaleData)
    error("Participant IDs are not unique in %s.", scalePath);
end

excludedIDs = string(excludedIDs(:));
excludedIDs(ismissing(excludedIDs) | strlength(excludedIDs) == 0) = [];
if ~isempty(excludedIDs)
    participantData(ismember(participantData.apeID, excludedIDs), :) = [];
end

groupingMode = string(groupingMode);
if groupingMode == "project" && ...
        ~ismember("Project", string(participantData.Properties.VariableNames))
    projectPath = fullfile(dataRoot, "ape_all_participant_data.csv");
    projectData = readtable(projectPath);
    if ismember("ID", string(projectData.Properties.VariableNames))
        projectIDs = string(projectData.ID);
    elseif ismember("apeID", string(projectData.Properties.VariableNames))
        projectIDs = string(projectData.apeID);
    else
        error("Project table must contain ID or apeID: %s.", projectPath);
    end
    if ~ismember("Project", string(projectData.Properties.VariableNames))
        error("Missing Project column in %s.", projectPath);
    end
    projectLookup = table(projectIDs, string(projectData.Project), ...
        'VariableNames', {'apeID', 'Project'});
    projectLookup = unique(projectLookup, 'rows', 'stable');
    if numel(unique(projectLookup.apeID)) ~= height(projectLookup)
        error("Participant IDs map to multiple projects in %s.", projectPath);
    end
    participantData = outerjoin(participantData, projectLookup, ...
        'Keys', 'apeID', 'MergeKeys', true, 'Type', 'left');
end

scaleData = scaleData(:, cellstr(["apeID", scaleVariables]));
analysisData = outerjoin(participantData, scaleData, ...
    'Keys', 'apeID', 'MergeKeys', true, 'Type', 'left');

switch groupingMode
    case "project"
        if ~ismember("Project", string(analysisData.Properties.VariableNames))
            error("Project grouping requires a Project column in %s.", participantPath);
        end
        projectNames = unique(string(analysisData.Project), 'stable');
        projectNames(ismissing(projectNames) | strlength(projectNames) == 0) = [];
        groupMembership = table(strings(0, 1), strings(0, 1), ...
            'VariableNames', {'Group', 'ParticipantID'});
        for groupIndex = 1:numel(projectNames)
            ids = analysisData.apeID(string(analysisData.Project) == projectNames(groupIndex));
            groupMembership = appendGroup(groupMembership, projectNames(groupIndex), ids);
        end
    case "clinical"
        masksPath = fullfile(dataRoot, "participants", "groupMasks.csv");
        masks = readtable(masksPath);
        requiredMaskVariables = ["ID", "superHealthy", "ANX", "OCD"];
        missingVariables = requiredMaskVariables( ...
            ~ismember(requiredMaskVariables, string(masks.Properties.VariableNames)));
        if ~isempty(missingVariables)
            error("Missing group mask column(s) in %s: %s", masksPath, ...
                strjoin(missingVariables, ", "));
        end

        groupMembership = table(strings(0, 1), strings(0, 1), ...
            'VariableNames', {'Group', 'ParticipantID'});
        maskIDs = string(masks.ID);
        groupMembership = appendGroup(groupMembership, "HC", ...
            maskIDs(masks.superHealthy == 1));
        groupMembership = appendGroup(groupMembership, "ANX", ...
            maskIDs(masks.ANX == 1 & masks.OCD == 0));
        groupMembership = appendGroup(groupMembership, "OCD", ...
            maskIDs(masks.ANX == 0 & masks.OCD == 1));
        groupMembership = appendGroup(groupMembership, "ANX+OCD", ...
            maskIDs(masks.ANX == 1 & masks.OCD == 1));
    case "custom"
        if ~all(ismember(["Group", "ParticipantID"], ...
                string(groupDefinitions.Properties.VariableNames)))
            error("Custom grouping requires a table with Group and ParticipantID columns.");
        end
        groupMembership = table(string(groupDefinitions.Group(:)), ...
            string(groupDefinitions.ParticipantID(:)), ...
            'VariableNames', {'Group', 'ParticipantID'});
        if any(groupMembership.Group == "TOTAL")
            error("TOTAL is reserved for the full analysis sample.");
        end
    otherwise
        error("Unknown grouping mode '%s'. Choose clinical, project, or custom.", groupingMode);
end

analysisIDs = analysisData.apeID;
groupMembership(ismissing(groupMembership.Group) | ...
    ismissing(groupMembership.ParticipantID) | ...
    ~ismember(groupMembership.ParticipantID, analysisIDs), :) = [];
groupMembership = unique(groupMembership, 'rows', 'stable');
groupMembership = [appendGroup( ...
    table(strings(0, 1), strings(0, 1), ...
    'VariableNames', {'Group', 'ParticipantID'}), ...
    "TOTAL", analysisIDs); groupMembership];
end

function memberships = appendGroup(memberships, groupName, participantIDs)
participantIDs = string(participantIDs(:));
participantIDs(ismissing(participantIDs) | strlength(participantIDs) == 0) = [];
newRows = table(repmat(string(groupName), numel(participantIDs), 1), ...
    participantIDs, 'VariableNames', {'Group', 'ParticipantID'});
memberships = [memberships; newRows];
end
