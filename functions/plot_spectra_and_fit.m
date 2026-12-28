function plot_spectra_and_fit(freqs, PSD, fit, cfg)
% this function plots average PSDs (+/-SE) and the aperiodic fit
% Input: freqs (row vector for x-axis), PSDs (matrix freq x
% channel/subjects), fit (same shape as PSDs)

% If no config is passed, use defaults.
defaults = struct( ...
    'Title', sprintf('Mean PSD (N = %d)', size(PSD, 2)), ...
    'xlabel', 'Frequency (Hz)', ...
    'ylabel', 'Power', ...
    'PSDCol', 'k', ...
    'FitCol', 'b', ...
    'XScale', 'log', ...
    'YScale', 'log', ...
    'PSDLineWidth', 2.2, ...
    'FitLineWidth', 2.0, ...
    'SEFaceAlpha', 0.25, ...
    'Save', false, ...
    'OutputFile', [], ...
    'Resolution', 220);

if nargin < 4 || isempty(cfg)
    cfg = defaults;
else
    if ~isstruct(cfg)
        error('cfg must be a struct.');
    end

    defaultNames = fieldnames(defaults);
    for i = 1:numel(defaultNames)
        name = defaultNames{i};
        if ~isfield(cfg, name)
            cfg.(name) = defaults.(name);
        end
    end
    if isfield(cfg, 'Titel') && ~isfield(cfg, 'Title')
        cfg.Title = cfg.Titel;
    end
end

if isfield(cfg, 'Titel') && ~isfield(cfg, 'Title')
    cfg.Title = cfg.Titel;
end

if ~isvector(freqs)
    error('freqs must be a vector.');
end
freqs = freqs(:);

if ~ismatrix(PSD) || ~ismatrix(fit)
    error('PSD and fit must be matrices.');
end
if size(PSD, 1) ~= numel(freqs)
    error('The first PSD dimension must match the number of frequencies.');
end
if ~isequal(size(PSD), size(fit))
    error('PSD and fit must have the same dimensions.');
end

PSDMean = mean(PSD, 2, 'omitnan');
FitMean = mean(fit, 2, 'omitnan');
nValid = sum(~isnan(PSD), 2);
PSDSE = std(PSD, 0, 2, 'omitnan') ./ sqrt(nValid);
PSDSE(nValid == 0) = NaN;

lowerSE = PSDMean - PSDSE;
upperSE = PSDMean + PSDSE;

hold on;
validSE = freqs > 0 & lowerSE > 0 & upperSE > 0 & ...
    ~isnan(lowerSE) & ~isnan(upperSE);
if any(validSE)
    fill([freqs(validSE); flipud(freqs(validSE))], ...
        [lowerSE(validSE); flipud(upperSE(validSE))], ...
        cfg.PSDCol, 'EdgeColor', 'none', 'FaceAlpha', cfg.SEFaceAlpha);
end

loglog(freqs, PSDMean, 'Color', cfg.PSDCol, 'LineWidth', cfg.PSDLineWidth);
loglog(freqs, FitMean, '--', 'Color', cfg.FitCol, 'LineWidth', cfg.FitLineWidth);

set(gca, 'XScale', cfg.XScale, 'YScale', cfg.YScale);
xlabel(cfg.xlabel);
ylabel(cfg.ylabel);
title(cfg.Title);
hold off;

if cfg.Save
    if isempty(cfg.OutputFile)
        error('cfg.OutputFile must be set when cfg.Save is true.');
    end

    outputFolder = fileparts(cfg.OutputFile);
    if ~isempty(outputFolder) && ~isfolder(outputFolder)
        mkdir(outputFolder);
    end

    fig = ancestor(gca, 'figure');
    try
        exportgraphics(fig, cfg.OutputFile, 'Resolution', cfg.Resolution, 'BackgroundColor', 'none');
    catch
        set(fig, 'Color', 'none');
        print(fig, cfg.OutputFile, '-dpng', sprintf('-r%d', cfg.Resolution));
    end
end
end