function descriptives = ape_group_descriptives(data, groupMembership, scaleVariables)
% Return formatted demographic and questionnaire summaries by group.
groupNames = unique(groupMembership.Group, 'stable');
rowLabels = ["N"; "Female, N (%)"; "Male, N (%)"; "Diverse, N (%)"; ...
    "Age, mean (SD)"; "Age, median"; "Age, range"; ...
    "Education, mean (SD)"; "Education, median"; "Education, range"; ...
    "Education, missing"; "Medication, N (%)"];
for scaleIndex = 1:numel(scaleVariables)
    scaleName = scaleVariables(scaleIndex);
    rowLabels = [rowLabels; scaleName + ", mean (SD)"; scaleName + ", median"; ...
        scaleName + ", range"; scaleName + ", missing"]; %#ok<AGROW>
end

values = cell(numel(rowLabels), numel(groupNames) + 1);
values(:, 1) = cellstr(rowLabels);

for groupIndex = 1:numel(groupNames)
    ids = groupMembership.ParticipantID(groupMembership.Group == groupNames(groupIndex));
    groupData = data(ismember(data.apeID, ids), :);
    count = height(groupData);
    outputColumn = groupIndex + 1;
    values{1, outputColumn} = sprintf('%d', count);

    gender = groupData.Gender;
    values{2, outputColumn} = formatCountPercent(sum(gender == 0), count);
    values{3, outputColumn} = formatCountPercent(sum(gender == 1), count);
    values{4, outputColumn} = formatCountPercent(sum(gender == 3), count);
    values{5, outputColumn} = formatMeanSD(groupData.Age);
    values{6, outputColumn} = formatStatistic(groupData.Age, "median");
    values{7, outputColumn} = formatRange(groupData.Age);
    values{8, outputColumn} = formatMeanSD(groupData.EducationYears);
    values{9, outputColumn} = formatStatistic(groupData.EducationYears, "median");
    values{10, outputColumn} = formatRange(groupData.EducationYears);
    values{11, outputColumn} = sprintf('%d', sum(isnan(groupData.EducationYears)));
    values{12, outputColumn} = formatCountPercent(sum(groupData.PsychMed == 1), count);

    rowIndex = 13;
    for scaleIndex = 1:numel(scaleVariables)
        scaleValues = groupData.(char(scaleVariables(scaleIndex)));
        values{rowIndex, outputColumn} = formatMeanSD(scaleValues);
        values{rowIndex + 1, outputColumn} = formatStatistic(scaleValues, "median");
        values{rowIndex + 2, outputColumn} = formatRange(scaleValues);
        values{rowIndex + 3, outputColumn} = sprintf('%d', sum(isnan(scaleValues)));
        rowIndex = rowIndex + 4;
    end
end

columnNames = ["Variable", string(matlab.lang.makeValidName(cellstr(groupNames)))'];
descriptives = cell2table(values, 'VariableNames', cellstr(columnNames));
end

function formatted = formatCountPercent(value, denominator)
if denominator == 0
    formatted = sprintf('%d (NA)', value);
else
    formatted = sprintf('%d (%.1f%%)', value, value / denominator * 100);
end
end

function formatted = formatMeanSD(values)
values = values(~isnan(values));
if isempty(values)
    formatted = "NaN";
else
    formatted = sprintf('%.2f (%.2f)', mean(values), std(values));
end
end

function formatted = formatStatistic(values, statistic)
values = values(~isnan(values));
if isempty(values)
    formatted = "NaN";
elseif statistic == "median"
    formatted = sprintf('%.2f', median(values));
else
    error("Unknown statistic '%s'.", statistic);
end
end

function formatted = formatRange(values)
values = values(~isnan(values));
if isempty(values)
    formatted = "NaN-NaN";
else
    formatted = sprintf('%.2f-%.2f', min(values), max(values));
end
end
