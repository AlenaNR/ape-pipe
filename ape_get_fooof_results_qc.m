% Inspect FOOOF results and collect parameters and GOF in table
clear

DataRoot = "Z:\pb\KPP_KPN_joined\Aperiodic\Alena\Data\allApe\";
specRoot = fullfile(DataRoot, "preproc\spectral\");%sub-10005\eyesopen\sub-10005"

cond = "open";

fileEnd = "*_timefreq_psd_average_specparam.mat";

Subjects = dir(fullfile(specRoot, 'sub*'));
Subjects = Subjects([Subjects.isdir]);

for sub = 1:numel(Subjects)
    subLabel = Subjects(sub).name;
    if contains(cond, 'open')
        conditionFolder = 'eyesopen';
    elseif contains(cond, 'close')
        conditionFolder = 'eyesclosed';
    else
        error('condition not recognised: %s', cond)
    end

    subFolder = fullfile(specRoot, subLabel);
    subFile = string(subLabel)+fileEnd;
    subFile = erase(subFile, '*');

    files = dir(fullfile(subFolder, conditionFolder, subFile));

    if ~isempty(files)
        load(fullfile(files(1).folder, files(1).name), 'Options')
    else
        warning('[WARNING] No SpecParam file found for %s\n', subLabel)
        continue
    end

    freqs = Options.FOOOF.freqs;
    data = Options.FOOOF.data;

    % plot PSD and aperiodic fit (fooofResults.data)

    % collect parameters in table with columns: subLabel, meanExponent, 

end

