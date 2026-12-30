function alphaResults = ape_group_reliability(rawQuestionnairePath, groupMembership)
% Calculate Cronbach's alpha for each configured group and defined scale.
rawData = readtable(rawQuestionnairePath);
if ~ismember("ID", string(rawData.Properties.VariableNames))
    error("Missing ID column in %s.", rawQuestionnairePath);
end

definitionsPath = fullfile(fileparts(mfilename('fullpath')), "dictionaries");
if isempty(which("scaleDefinitions"))
    addpath(definitionsPath);
    pathCleanup = onCleanup(@() rmpath(definitionsPath));
end
[definitions, scaleOrder] = scaleDefinitions();
groupNames = unique(groupMembership.Group, 'stable');
resultCount = numel(groupNames) * numel(scaleOrder);
resultGroups = strings(resultCount, 1);
resultScales = strings(resultCount, 1);
germanNames = strings(resultCount, 1);
englishNames = strings(resultCount, 1);
completeSubjectCount = zeros(resultCount, 1);
alphaValues = nan(resultCount, 1);
rawIDs = string(rawData.ID);
resultIndex = 0;

for groupIndex = 1:numel(groupNames)
    participantIDs = groupMembership.ParticipantID( ...
        groupMembership.Group == groupNames(groupIndex));
    groupData = rawData(ismember(rawIDs, participantIDs), :);
    for scaleIndex = 1:numel(scaleOrder)
        scaleName = string(scaleOrder{scaleIndex});
        definition = definitions(char(scaleName));
        if isempty(definition.longFormItems)
            itemData = getItems(groupData, definition.questionnaire, definition.items);
        else
            itemData = getIUS12Items(groupData, definition.items, definition.longFormItems);
        end

        invalidValues = itemData < definition.minResponse | ...
            itemData > definition.maxResponse;
        itemData(invalidValues) = NaN;
        [alpha, completeSubjects] = cronbachAlpha(itemData);

        resultIndex = resultIndex + 1;
        resultGroups(resultIndex) = groupNames(groupIndex);
        resultScales(resultIndex) = scaleName;
        germanNames(resultIndex) = string(definition.nameDE);
        englishNames(resultIndex) = string(definition.nameEN);
        completeSubjectCount(resultIndex) = completeSubjects;
        alphaValues(resultIndex) = alpha;
    end
end

alphaResults = table(resultGroups, resultScales, germanNames, englishNames, ...
    completeSubjectCount, alphaValues, 'VariableNames', ...
    {'Group', 'Scale', 'GermanName', 'EnglishName', 'CompleteSubjects', 'CronbachAlpha'});
end

function data = getItems(rawData, questionnaire, items)
itemNames = questionnaire + "_Item_" + compose("%02d", items);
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

function [alpha, completeSubjects] = cronbachAlpha(items)
completeRows = all(~isnan(items), 2);
items = items(completeRows, :);
completeSubjects = size(items, 1);
itemCount = size(items, 2);
alpha = NaN;
if itemCount < 2 || completeSubjects < 2
    return;
end

itemVariances = var(items, 0, 1);
totalVariance = var(sum(items, 2), 0, 1);
if totalVariance == 0 || ~isfinite(totalVariance)
    return;
end
alpha = (itemCount / (itemCount - 1)) * ...
    (1 - sum(itemVariances) / totalVariance);
end
