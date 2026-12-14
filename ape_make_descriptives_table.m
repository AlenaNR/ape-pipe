%% DESCRIPTIVES TABLE

SDroot = "Z:\pb\KPP_KPN_joined\Aperiodic\Alena\Data\allApe";

filePath = fullfile(SDroot, "ape_all_participant_data_save.csv");
opts = detectImportOptions(filePath);
opts.SelectedVariableNames = ["apeID", "Gender", "Age", "EducationYears", "PsychMed", "OnlyStimulants"];

SDTable = readtable(filePath, opts);

ScalesData = readtable(fullfile(SDroot, "allApe_subscale_data.csv"));

Masks = readtable(fullfile(SDroot, "participants", "groupMasks.csv"));

% assumption test: skewed age distribution?

