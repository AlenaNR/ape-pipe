function comparisons = ape_group_statistics(data, groupMembership, comparisonGroups, ...
    medicationGroups, scaleVariables)
% Run the configured continuous-variable and medication group comparisons.
comparisonGroups = string(comparisonGroups(:));
medicationGroups = string(medicationGroups(:));
availableGroups = unique(groupMembership.Group, 'stable');
unknownGroups = setdiff([comparisonGroups; medicationGroups], availableGroups);
if ~isempty(unknownGroups)
    error("Comparison group(s) are not defined: %s", strjoin(unknownGroups, ", "));
end

continuousVariables = ["Age", "EducationYears", scaleVariables(:)'];
comparisonCount = numel(continuousVariables) + 1;
variableNames = strings(comparisonCount, 1);
tests = strings(comparisonCount, 1);
pValues = nan(comparisonCount, 1);
anovaPValues = nan(comparisonCount, 1);
kruskalPValues = nan(comparisonCount, 1);
fStatistics = nan(comparisonCount, 1);
degreesFreedom = nan(comparisonCount, 1);
skewValues = nan(comparisonCount, 1);
varianceRatios = nan(comparisonCount, 1);

for variableIndex = 1:numel(continuousVariables)
    variableName = continuousVariables(variableIndex);
    variableValues = data.(char(variableName));
    [values, labels] = valuesForGroups(data, groupMembership, variableValues, comparisonGroups);
    skewValue = NaN;
    varianceRatio = NaN;
    anovaP = NaN;
    kruskalP = NaN;
    fStatistic = NaN;
    df = NaN;
    testName = "Not run: fewer than two groups with data";

    groupsWithData = unique(labels, 'stable');
    if numel(groupsWithData) >= 2
        if numel(values) >= 3
            skewValue = skewness(values);
        end
        groupVariances = nan(numel(groupsWithData), 1);
        for groupIndex = 1:numel(groupsWithData)
            groupVariances(groupIndex) = var(values(labels == groupsWithData(groupIndex)));
        end
        minimumVariance = min(groupVariances);
        if minimumVariance == 0
            varianceRatio = Inf;
        elseif ~isempty(groupVariances)
            varianceRatio = max(groupVariances) / minimumVariance;
        end

        [anovaP, anovaTable] = anova1(values, cellstr(labels), 'off');
        kruskalP = kruskalwallis(values, cellstr(labels), 'off');
        fStatistic = anovaTable{2, 5};
        df = anovaTable{2, 3};
        if skewValue > 1
            testName = "Kruskal-Wallis";
            selectedP = kruskalP;
        else
            testName = "One-way ANOVA";
            selectedP = anovaP;
        end
    else
        selectedP = NaN;
    end

    variableNames(variableIndex) = variableName;
    tests(variableIndex) = testName;
    pValues(variableIndex) = selectedP;
    anovaPValues(variableIndex) = anovaP;
    kruskalPValues(variableIndex) = kruskalP;
    fStatistics(variableIndex) = fStatistic;
    degreesFreedom(variableIndex) = df;
    skewValues(variableIndex) = skewValue;
    varianceRatios(variableIndex) = varianceRatio;
end

[medicationValues, medicationLabels] = valuesForGroups( ...
    data, groupMembership, data.PsychMed, medicationGroups);
validMedication = ismember(medicationValues, [0 1]);
medicationValues = medicationValues(validMedication);
medicationLabels = medicationLabels(validMedication);
medicationP = NaN;
medicationChiSquare = NaN;
if numel(unique(medicationLabels)) >= 2 && numel(unique(medicationValues)) >= 2
    [~, medicationChiSquare, medicationP] = crosstab( ...
        medicationValues, cellstr(medicationLabels));
end

medicationIndex = comparisonCount;
variableNames(medicationIndex) = "PsychMed";
tests(medicationIndex) = "Chi-square";
pValues(medicationIndex) = medicationP;
fStatistics(medicationIndex) = medicationChiSquare;

comparisons = table(variableNames, tests, pValues, anovaPValues, ...
    kruskalPValues, fStatistics, degreesFreedom, skewValues, varianceRatios, ...
    'VariableNames', {'Variable', 'Test', 'PValue', 'AnovaPValue', ...
    'KruskalWallisPValue', 'FOrChiSquare', 'DegreesFreedom', ...
    'Skewness', 'VarianceRatio'});
end

function [values, labels] = valuesForGroups(data, groupMembership, variableValues, groups)
values = zeros(0, 1);
labels = strings(0, 1);
for groupIndex = 1:numel(groups)
    ids = groupMembership.ParticipantID(groupMembership.Group == groups(groupIndex));
    inGroup = ismember(data.apeID, ids);
    groupValues = variableValues(inGroup);
    valid = ~isnan(groupValues);
    values = [values; groupValues(valid)]; %#ok<AGROW>
    labels = [labels; repmat(groups(groupIndex), sum(valid), 1)]; %#ok<AGROW>
end
end
