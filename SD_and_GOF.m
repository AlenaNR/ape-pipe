%% descriptives & goodness of fit measures per project
clear

DataRoot = "Z:\pb\KPP_KPN_joined\Aperiodic\Alena\Data\allApe";
raw_quest_data = readtable(fullfile(DataRoot, "allApe_raw_quest_data.csv"));
subscale_data = readtable(fullfile(DataRoot, "allApe_subscale_data.csv"));
SD_data = readtable(fullfile(DataRoot, "ape_all_participant_data.csv"));

projects = ["AD1", "AD2", "GRK", "ESA", "ESA2"];

%% Descriptives
%loop over projects and output total N, percentage of female in sample, Age
%Mean, standard deviation and range

data = table2array(SD_data(:,6:7));
totalSD = extract_SD(data);
Sample = "Total";
SD_table = struct2table(totalSD);
SD_table.Sample = repmat(Sample, height(SD_table), 1);

for projectIndex = 1:numel(projects)
    project = projects(projectIndex);
    projectData = SD_data(startsWith(string(SD_data.Project), project), :);
    projectSD = extract_SD(table2array(projectData(:,6:7)));
    projectSD_table = struct2table(projectSD);
    projectSD_table.Sample = repmat(project, height(projectSD_table), 1);
    SD_table = [SD_table; projectSD_table];
end

SD_table = movevars(SD_table, "Sample", "Before", 1);

writetable(SD_table, fullfile(DataRoot, "allApe_descriptives_by_project.csv"));


%% Reliability
[scaleDefinitions, scaleOrder] = scaleDefinitions();

resultProjects = strings(numel(projects) * numel(scaleOrder), 1);
resultScales = strings(size(resultProjects));
resultGermanNames = strings(size(resultProjects));
resultEnglishNames = strings(size(resultProjects));
completeSubjectCount = zeros(size(resultProjects));
alphaValues = nan(size(resultProjects));
resultIndex = 0;

for projectIndex = 1:numel(projects)
    projectData = raw_quest_data(startsWith(string(raw_quest_data.ID), string(projectIndex)), :);
    for scaleIndex = 1:numel(scaleOrder)
        scaleName = scaleOrder{scaleIndex};
        definition = scaleDefinitions(scaleName);
        itemNumbers = definition.items;
        if isempty(definition.longFormItems)
            itemData = getItems(projectData, definition.questionnaire, itemNumbers);
        else
            itemData = getIUS12Items(projectData, itemNumbers, definition.longFormItems);
        end

        minResponse = definition.minResponse;
        maxResponse = definition.maxResponse;
        invalidValues = itemData < minResponse | itemData > maxResponse;
        itemData(invalidValues) = NaN;

        fprintf('calculating alpha for %s in %s\n', scaleName, projects(projectIndex))
        [alpha, completeSubjects] = cronbach_alpha(itemData);
        resultIndex = resultIndex + 1;
        resultProjects(resultIndex) = projects(projectIndex);
        resultScales(resultIndex) = scaleName;
        resultGermanNames(resultIndex) = definition.nameDE;
        resultEnglishNames(resultIndex) = definition.nameEN;
        completeSubjectCount(resultIndex) = completeSubjects;
        alphaValues(resultIndex) = alpha;
    end
end

alphaResults = table(resultProjects, resultScales, completeSubjectCount, alphaValues, ...
    'VariableNames', {'Project', 'Scale', 'CompleteSubjects', 'CronbachAlpha'});
alphaResults.GermanName = resultGermanNames;
alphaResults.EnglishName = resultEnglishNames;
alphaResults = movevars(alphaResults, {'GermanName', 'EnglishName'}, 'After', 'Scale');
disp(alphaResults)
writetable(alphaResults, fullfile(DataRoot, "allApe_cronbach_alpha_by_project.csv")); 

%% RS: comparability
% normalise RS-11 and RS-13 for projects where both are available and
% correlate

for P = [1,2,4]
    ids = startsWith(string(subscale_data.apeID), string(P));
    RS11 = subscale_data.RS11_Gesamt(ids);
    RS13 = subscale_data.RS13_Gesamt(ids);
    validRows = ~isnan(RS11) & ~isnan(RS13);
    RS11 = RS11(validRows);
    RS13 = RS13(validRows);
    if isempty(RS11) || isempty(RS13)
        continue;
    end
    RS11_z = zscore(RS11);
    RS13_z = zscore(RS13);
    corrCoeff = corr(RS11_z, RS13_z, 'Rows', 'complete');
    fprintf("Project %d: Correlation between normalized RS-11 and RS-13: %.3f\n", P, corrCoeff);
end

% Project 1: Correlation between normalized RS-11 and RS-13: 0.957
% Project 2: Correlation between normalized RS-11 and RS-13: 0.952
% Project 4: Correlation between normalized RS-11 and RS-13: 0.960

%% EEG
% comparison active-passive

% exponent: split-half

% specparam: model-fits per group

%% helper functions
function data = getItems(rawData, scale, items)
    itemNames = scale + "_Item_" + compose("%02d", items);
    data = getItemValues(rawData, itemNames);
end

function data = getIUS12Items(rawData, shortFormItems, longFormItems)
    shortNames = "IUS_12_Item_" + compose("%02d", shortFormItems);
    longNames = "IUS_27_Item_" + compose("%02d", longFormItems);
    shortValues = getItemValues(rawData, shortNames);
    longValues = getItemValues(rawData, longNames);

    data = longValues;
    hasShortFormData = any(~isnan(shortValues), 2);
    data(hasShortFormData, :) = shortValues(hasShortFormData, :);
end

function data = getItemValues(rawData, itemNames)
    missingItems = itemNames(~ismember(itemNames, string(rawData.Properties.VariableNames)));
    if ~isempty(missingItems)
        error("Missing item column(s): %s", strjoin(missingItems, ", "));
    end
    data = rawData{:, cellstr(itemNames)};
    if ~isnumeric(data)
        data = str2double(string(data));
    end
end

function [a, completeSubjects] = cronbach_alpha(X)
    completeRows = all(~isnan(X), 2);
    X = X(completeRows, :);
    completeSubjects = size(X, 1);
    itemCount = size(X, 2);
    a = NaN;
    if itemCount < 2 || completeSubjects < 2
        return;
    end

    itemVariances = var(X, 0, 1);
    totalVariance = var(sum(X, 2), 0, 1);
    if totalVariance == 0 || ~isfinite(totalVariance)
        return;
    end
    a = (itemCount / (itemCount - 1)) * (1 - sum(itemVariances) / totalVariance);
end

function SD = extract_SD(data)
    assert(all(~any(isnan(data))), "Nans detected, please check before calculationg SD for this dataset!")
    SD = struct();
    SD.N = size(data, 1);
    SD.Nfemale = numel(find(data(:,1)==0)); % female coded 0, male coded 1
    SD.AgeRange = [min(data(:,2)) max(data(:,2))];
    SD.AgeMean = round(mean(data(:,2)), 2);
    SD.AgeStd = round(std(data(:,2)), 2);
end