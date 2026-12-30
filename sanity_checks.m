%% RS-11 / RS-13 comparability sanity check
clear

DataRoot = "Z:\pb\KPP_KPN_joined\Aperiodic\Alena\Data\allApe";
subscaleData = readtable(fullfile(DataRoot, "allApe_subscale_data.csv"));
participantData = readtable(fullfile(DataRoot, "ape_all_participant_data.csv"));

if ismember("ID", string(participantData.Properties.VariableNames))
    participantIDs = string(participantData.ID);
elseif ismember("apeID", string(participantData.Properties.VariableNames))
    participantIDs = string(participantData.apeID);
else
    error("Participant table must contain ID or apeID.");
end
if ~ismember("Project", string(participantData.Properties.VariableNames))
    error("Participant table must contain Project.");
end
if ~all(ismember(["apeID", "RS11_Gesamt", "RS13_Gesamt"], ...
        string(subscaleData.Properties.VariableNames)))
    error("Subscale table must contain apeID, RS11_Gesamt, and RS13_Gesamt.");
end

projectLookup = table(participantIDs, string(participantData.Project), ...
    'VariableNames', {'apeID', 'Project'});
subscaleData.apeID = string(subscaleData.apeID);
projectLookup = unique(projectLookup, 'rows', 'stable');
matchedData = innerjoin(subscaleData, projectLookup, 'Keys', 'apeID');
projectsWithBothScales = ["AD1", "AD2", "ESA"];
resultProjects = strings(numel(projectsWithBothScales), 1);
participantCounts = zeros(size(resultProjects));
correlations = nan(size(resultProjects));

for projectIndex = 1:numel(projectsWithBothScales)
    project = projectsWithBothScales(projectIndex);
    projectRows = string(matchedData.Project) == project;
    rs11 = matchedData.RS11_Gesamt(projectRows);
    rs13 = matchedData.RS13_Gesamt(projectRows);
    validRows = ~isnan(rs11) & ~isnan(rs13);
    rs11 = rs11(validRows);
    rs13 = rs13(validRows);

    resultProjects(projectIndex) = project;
    participantCounts(projectIndex) = numel(rs11);
    if numel(rs11) >= 2
        correlations(projectIndex) = corr(zscore(rs11), zscore(rs13), ...
            'Rows', 'complete');
    end
    fprintf("Project %s: N = %d, normalized RS-11/RS-13 correlation = %.3f\n", ...
        project, participantCounts(projectIndex), correlations(projectIndex));
end

sanityChecks = table(resultProjects, participantCounts, correlations, ...
    'VariableNames', {'Project', 'CompleteParticipants', 'RS11_RS13_Correlation'});
writetable(sanityChecks, fullfile(DataRoot, "sanity_checks.csv"));
