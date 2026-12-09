%% read SD variables from PsychEQ and LimeSurvey
% PsychEQ variables: ESA004EG (EducationYears), ESA008EG (Medication, binary), ESA009EG (MedicationComment)
% LimeSurvey variables: EducationYears, EDU. (highest diploma: 9 steps, plus "other"), Medication
% (binary yes/no), MedicationComment (free text which meds, why, which
% dose)
clear

DataRoot = "Z:\pb\KPP_KPN_joined\Aperiodic\Alena\Data";
participantsTable = readtable(fullfile(DataRoot, "allApe\ape_all_participant_data.csv"));
QuestDir = fullfile(DataRoot, "Questionnaires/raw/");

EduYears = nan(height(participantsTable),1);
medicationTable = table(strings(0,1), strings(0,1), zeros(0,1), ...
    'VariableNames', {'EEG_ID', 'MedicationText', 'PsychMed'});
prev_proj = [];
check_subs = [];

for P = 1:height(participantsTable)
    project = string(participantsTable.Project{P});

    if ~strcmp(project, prev_proj)
        prev_proj = project;
        fprintf('Starting with project: %s, \n\tParticipantIndex: %d\n', project, P)
        if exist('EduTable', 'var'); clear EduTable; end
        if strcmp(project, "AD1")
            filePath = fullfile(QuestDir, "AD1_final_psychoEQExport.csv");
            opts = detectImportOptions(filePath);
            opts.SelectedVariableNames = ["Pbn_CODE", "ESA004EG", "ESA008EG"];
            opts.MissingRule = 'omitrow';
            EduTable = readtable(filePath, opts);
    
        elseif strcmp(project, "AD2")
            filePath = fullfile(QuestDir, "AD2_PsychEQ_export.xlsx");
            opts = detectImportOptions(filePath);
            opts.SelectedVariableNames = ["VP_Code", "ESA005EG", "ESA009EG"];
            opts.MissingRule = 'omitrow';
            EduTable = readtable(filePath, opts);
    
        elseif strcmp(project, "ESA")
            filePath = fullfile(QuestDir, "ESA_psychoEQExport_1.7.2025_11.21.xlsx");
            opts = detectImportOptions(filePath);
            opts.SelectedVariableNames = ["EEG_Code", "ESA005EG", "ESA009EG"];
            opts.MissingRule = 'omitrow';
            EduTable = readtable(filePath, opts);
    
        elseif strcmp(project, "ESA2")
            filePath = fullfile(QuestDir, "ES2_PsychoEQExport_21.8.2026.csv");
            opts = detectImportOptions(filePath);
            opts.SelectedVariableNames = ["EEG_ID", "ESA005EG", "ESA009EG"];
            opts.MissingRule = 'omitrow';
            EduTable = readtable(filePath, opts);
    
        elseif strcmp(project, "GRK")
            QuestPath = fullfile(QuestDir, "GRK_raw");
            PsychEQopts = detectImportOptions(fullfile(QuestPath, "GRK_psychEQ.xlsx"));
            PsychEQopts.SelectedVariableNames = ["EEG_Code", "ESA005EG", "ESA009EG"];
            PsychEQopts.MissingRule = 'omitrow';

            LimeSuropts = detectImportOptions(fullfile(QuestPath, "GRK_LimeSurvey.xlsx"));
            LimeSuropts.SelectedVariableNames = [LimeSuropts.VariableNames(1), LimeSuropts.VariableNames(15), LimeSuropts.VariableNames(23)];
            LimeSuropts.MissingRule = 'omitrow';
            LimeSuropts.VariableNamingRule = 'preserve';

            LimeSurRestopts = detectImportOptions(fullfile(QuestPath, "GRK_LimeSurvey_rest.xlsx"));
            LimeSurRestopts.SelectedVariableNames = [LimeSurRestopts.VariableNames(1), LimeSurRestopts.VariableNames(16), LimeSurRestopts.VariableNames(24)];
            LimeSurRestopts.MissingRule = 'omitrow';
            LimeSurRestopts.VariableNamingRule = 'preserve';

            PsychEQ     = readtable(fullfile(QuestDir, "GRK_raw", "GRK_psychEQ.xlsx"), PsychEQopts);
            LimeSur     = readtable(fullfile(QuestDir, "GRK_raw", "GRK_LimeSurvey.xlsx"), LimeSuropts);
            LimeSurRest = readtable(fullfile(QuestDir, "GRK_raw", "GRK_LimeSurvey_rest.xlsx"), LimeSurRestopts);
            
            PsychEQ.Properties.VariableNames = {'EEG_ID', 'EduYears', 'MedicationText'};
            LimeSur.Properties.VariableNames = {'EEG_ID', 'EduYears', 'MedicationText'};
            LimeSurRest.Properties.VariableNames = {'EEG_ID', 'EduYears', 'MedicationText'};
            
            EduTable = [PsychEQ; LimeSur; LimeSurRest];
        end
    end
    EduTable.Properties.VariableNames = {'EEG_ID', 'EduYears', 'MedicationText'};
    EduTable = unique(EduTable, 'rows', 'stable');

    entries = find(strcmp(EduTable.EEG_ID, participantsTable.ID{P}));
    medicationTable = [medicationTable; table( ...
        string(EduTable.EEG_ID(entries)), ...
        string(EduTable.MedicationText(entries)), ...
        zeros(numel(entries),1), ...
        'VariableNames', {'EEG_ID', 'MedicationText', 'PsychMed'})];
    if numel(entries) ~= 1
        check_subs(end+1) = strjoin([string(participantsTable.ID{P}) num2str(numel(entries))], ': ');
        continue
    end
    EduYears(P) = EduTable.EduYears(find(strcmp(EduTable.EEG_ID, participantsTable.ID{P})));
end

% add Education Column to Participants table
participantsTable.EducationYears = EduYears;

writetable(participantsTable, fullfile(DataRoot, "allApe\ape_all_participant_data.csv"), 'WriteMode', 'overwrite');
%writetable(medicationTable, fullfile(DataRoot, "allApe\allApe_medication_docu.csv"), 'WriteMode', 'overwrite');