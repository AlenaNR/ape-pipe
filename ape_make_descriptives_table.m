%% DESCRIPTIVES TABLE
clear

SDroot = "Z:\pb\KPP_KPN_joined\Aperiodic\Alena\Data\allApe";

SDPath = fullfile(SDroot, "ape_all_participant_data_save.csv");
SDopts = detectImportOptions(SDPath);
SDopts.SelectedVariableNames = ["apeID", "Gender", "Age", "EducationYears", "PsychMed", "OnlyStimulants"];
SDTable = readtable(SDPath, SDopts);

Scales = {'apeID', 'ASIsum', 'BDI_2', 'OCI_R', ...
    'PSQ_Gesamt', 'BIS', 'BAS_Antrieb', 'BAS_Spasssuche', ...
    'BAS_Belohnungsempfaenglichkeit', 'STAI_T', 'STAI_S', ...
    'PSWQ', 'RS11_Gesamt', 'RS13_Gesamt', 'IUS12_Gesamt'};
ScalesPath = fullfile(SDroot, "allApe_subscale_data.csv");
Scalesopts = detectImportOptions(ScalesPath);
Scalesopts.SelectedVariableNames = Scales;
ScalesData = readtable(ScalesPath, Scalesopts);

excludeIDs_quest = ScalesData.apeID(sum(isnan(table2array(ScalesData)),2)>10);

SDTable = join(SDTable, ScalesData, 'Keys', 'apeID');
SDTable(ismember(SDTable.apeID, excludeIDs_quest),:) = [];

Masks = readtable(fullfile(SDroot, "participants", "groupMasks.csv"));

Groups = {'TOTAL', 'HC', 'ANX', 'OCD', 'ANX+OCD'};

HC_mask = Masks.ID(Masks.superHealthy == 1);
ANX_mask = Masks.ID(Masks.ANX == 1 & Masks.OCD == 0); 
OCD_mask = Masks.ID(Masks.ANX == 0 & Masks.OCD == 1);
ANXOCD_mask = Masks.ID(Masks.ANX == 1 & Masks.OCD == 1);

groupDataByGroup = []; % cell(numel(Groups)-1,1);
groupLabels = [];
descriptives = struct([]);
G = 1;

for g = 1:numel(Groups)   
    Group = Groups{g};
    if strcmp(Group, "TOTAL")
        groupData = SDTable;
        groupScales = ScalesData;
    else
        if strcmp(Group, "HC")
            mask = HC_mask;
        elseif strcmp(Group, "ANX")
            mask = ANX_mask;
        elseif strcmp(Group, "OCD")
            mask = OCD_mask;
        elseif strcmp(Group, "ANX+OCD")
            mask = ANXOCD_mask;
        end     
        groupData = SDTable(ismember(SDTable.apeID, mask), :);
        groupLabels = [groupLabels; repmat({Group}, height(groupData), 1)];
        groupDataByGroup = [groupDataByGroup; table2array(groupData)];
        G = G+1;
    end

    % Covariates
    % N (%f), medication (N)
    N = height(groupData);
    nF = sum(groupData.Gender == 0); %(0 female, 1 male, 3 diverse)
    nM = sum(groupData.Gender == 1);
    nD = sum(groupData.Gender == 3);
    fprintf('Group %s:\n\tN = %d (%.2f %%f)\n', Group, N, nF/N*100)

    % age (mean, SD, range)
    ageMean = mean(groupData.Age); % assumption test: skewed age distribution?
    ageMedian = median(groupData.Age);
    ageSD = std(groupData.Age);
    ageRange = [min(groupData.Age), max(groupData.Age)];
    fprintf('\tAge: %.2f ± %.2f (%.2f - %.2f)\n', ageMean, ageSD, ageRange(1), ageRange(2))

    % education (mean, SD, range)
    meanEdu = mean(groupData.EducationYears, 'omitnan');
    medianEdu = median(groupData.EducationYears, 'omitnan');
    sdEdu = std(groupData.EducationYears, 'omitnan');
    eduRange = [min(groupData.EducationYears), max(groupData.EducationYears)];
    fprintf('\tEducation: %.2f ± %.2f (%.2f - %.2f), omitted %d missing values\n', meanEdu, sdEdu, eduRange(1), eduRange(2), sum(isnan(groupData.EducationYears)))

    % medication status
    nMed = sum(groupData.PsychMed == 1);
    fprintf('\tMedication: %d (%.2f%%)\n', nMed, nMed/N*100)

    descriptives(g).Group = string(Group);
    descriptives(g).N = N;
    descriptives(g).nF = nF;
    descriptives(g).nM = nM;
    descriptives(g).nD = nD;
    descriptives(g).age.Mean = ageMean;
    descriptives(g).age.SD = ageSD;
    descriptives(g).age.Min = ageRange(1);
    descriptives(g).age.Max = ageRange(2);
    descriptives(g).age.Median = ageMedian;
    descriptives(g).Edu.mean = meanEdu;
    descriptives(g).Edu.sd = sdEdu;
    descriptives(g).Edu.min = eduRange(1);
    descriptives(g).Edu.max = eduRange(2);
    descriptives(g).Edu.Median = medianEdu;
    descriptives(g).Edu.nMiss = sum(isnan(groupData.EducationYears));
    descriptives(g).nMed = nMed;
    
    % Questionnaire Scales

    for Q = 2:numel(Scales)
        % remember to add rule for RS13 vs. RS11
        ScaleName = Scales{Q};
        if contains(ScaleName, 'RS')
            continue
        end

        missings = find(isnan(groupData.(ScaleName)));
        meanScore = mean(groupData.(ScaleName), 'omitnan');
        medianScore = median(groupData.(ScaleName), 'omitnan');
        sdScore = std(groupData.(ScaleName), 'omitnan');
        scoreRange = [min(groupData.(ScaleName)), max(groupData.(ScaleName))];

        descriptives(g).(ScaleName).mean = meanScore;
        descriptives(g).(ScaleName).median = medianScore;
        descriptives(g).(ScaleName).sd = sdScore;
        descriptives(g).(ScaleName).min = scoreRange(1);
        descriptives(g).(ScaleName).max = scoreRange(2);
        descriptives(g).(ScaleName).nMiss = numel(missings);
    end

end

%% group comparisons & statistics

% ANOVA for age, education, and questionnaire scales
dataIndeces = [3 4 7:17 20];
groupStats = struct();
for i = dataIndeces
    varName = groupData.Properties.VariableNames{i};
    data = groupDataByGroup(:,i);
    % check variances
    g = unique(groupLabels);
    for i = 1:numel(g)
        v(i) = var(data(strcmp(groupLabels, g{i})), 'omitmissing');
    end
    if max(v)/min(v) > 4
        warning('%s: big variance difference --> consider alternative test!', varName);
    end
    if skewness(data)>1
        warning('%s: Data is skewed --> consider alternative test!', varName);
    end
    p_kw = kruskalwallis(data, groupLabels, 'off'); %kruskall-wallis for skewed age variable?
    [p, tbl] = anova1(data, groupLabels, 'off');
    groupStats.(varName).p = p;
    groupStats.(varName).F = tbl{2,5};
    groupStats.(varName).df = tbl{2,3};
    groupStats.(varName).skew = skewness(data);
    groupStats.(varName).varianceRatio = max(v)/min(v);
    groupStats.(varName).p_kw = p_kw;
end

% medication: only add in clinical groups
meds = groupDataByGroup(:,5);
HC_idx = find(strcmp(groupLabels, 'HC'));
groupLabels(HC_idx) = [];
meds(HC_idx) = [];
[tbl_med, chi2_med, p_med] = crosstab(meds, groupLabels);

groupStats.medication.p = p_med;
groupStats.medication.chi2 = chi2_med;


%% put it all in a table
% Columns: Total, HC, ANX, OCD, ANX+OCD, Group Comparisons, Rows: N, gender, age, education, medication, questionnaire scales
 % this does not yet yield the right format for the table.
tableRows = {'N'; 'Female, N (%)'; 'Male, N (%)'; 'Diverse, N (%)'; ...
    'Age, mean (SD)'; 'Age, median'; 'Age, range'; ...
    'Education, mean (SD)'; 'Education, median'; 'Education, range'; ...
    'Education, missing'; 'Medication, N (%)'};
scaleRows = {};
for Q = 2:numel(Scales)
    ScaleName = Scales{Q};
    if contains(ScaleName, 'RS')
        continue
    end
    scaleRows = [scaleRows; ...
        {sprintf('%s, mean (SD)', ScaleName); ...
        sprintf('%s, median', ScaleName); ...
        sprintf('%s, range', ScaleName); ...
        sprintf('%s, missing', ScaleName)}]; %#ok<AGROW>
end
tableRows = [tableRows; scaleRows];

descriptiveTable = cell(numel(tableRows), 7);
descriptiveTable(:,1) = tableRows;

for g = 1:numel(Groups)
    d = descriptives(g);
    descriptiveTable{1,g+1} = sprintf('%d', d.N);
    descriptiveTable{2,g+1} = sprintf('%d (%.1f%%)', d.nF, d.nF/d.N*100);
    descriptiveTable{3,g+1} = sprintf('%d (%.1f%%)', d.nM, d.nM/d.N*100);
    descriptiveTable{4,g+1} = sprintf('%d (%.1f%%)', d.nD, d.nD/d.N*100);
    descriptiveTable{5,g+1} = sprintf('%.2f (%.2f)', d.age.Mean, d.age.SD);
    descriptiveTable{6,g+1} = sprintf('%.2f', d.age.Median);
    descriptiveTable{7,g+1} = sprintf('%.2f-%.2f', d.age.Min, d.age.Max);
    descriptiveTable{8,g+1} = sprintf('%.2f (%.2f)', d.Edu.mean, d.Edu.sd);
    descriptiveTable{9,g+1} = sprintf('%.2f', d.Edu.Median);
    descriptiveTable{10,g+1} = sprintf('%.2f-%.2f', d.Edu.min, d.Edu.max);
    descriptiveTable{11,g+1} = sprintf('%d', d.Edu.nMiss);
    descriptiveTable{12,g+1} = sprintf('%d (%.1f%%)', d.nMed, d.nMed/d.N*100);

    row = 13;
    for Q = 2:numel(Scales)
        ScaleName = Scales{Q};
        if contains(ScaleName, 'RS')
            continue
        end
        descriptiveTable{row,g+1} = sprintf('%.2f (%.2f)', ...
            d.(ScaleName).mean, d.(ScaleName).sd);
        descriptiveTable{row+1,g+1} = sprintf('%.2f', d.(ScaleName).median);
        descriptiveTable{row+2,g+1} = sprintf('%.2f-%.2f', ...
            d.(ScaleName).min, d.(ScaleName).max);
        descriptiveTable{row+3,g+1} = sprintf('%d', d.(ScaleName).nMiss);
        row = row + 4;
    end
end

comparisonRows = {'Age'; 'Education'};
comparisonRowIndices = [5; 8];
scaleRow = 13;
for Q = 2:numel(Scales)
    ScaleName = Scales{Q};
    if contains(ScaleName, 'RS')
        continue
    end
    comparisonRows = [comparisonRows; ScaleName]; %#ok<AGROW>
    comparisonRowIndices = [comparisonRowIndices; scaleRow]; %#ok<AGROW>
    scaleRow = scaleRow + 4;
end

for i = 1:numel(comparisonRows)
    varName = comparisonRows{i};
    if strcmp(varName, 'Age')
        statsName = 'Age';
    elseif strcmp(varName, 'Education')
        statsName = 'EducationYears';
    else
        statsName = varName;
    end

    if groupStats.(statsName).skew > 1
        descriptiveTable{comparisonRowIndices(i),7} = ...
            sprintf('%.3f*', groupStats.(statsName).p_kw);
    else
        descriptiveTable{comparisonRowIndices(i),7} = ...
            sprintf('%.3f', groupStats.(statsName).p);
    end
end
descriptiveTable{12,7} = sprintf('%.3f', groupStats.medication.chi2);

descriptivesTable = cell2table(descriptiveTable, 'VariableNames', ...
    {'Variable', 'Total', 'HC', 'ANX', 'OCD', 'ANX_OCD', 'GroupComparison'});

writetable(descriptivesTable, fullfile(SDroot, 'descriptives_per_group_and group_comparisons.csv'))