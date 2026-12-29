function plot_spectra_and_fit(freqs, PSD, fit, cfg)
% this function plots average PSDs (+/-SE) and the aperiodic fit
% Input: freqs (row vector for x-axis), PSDs (matrix freq x
% channel/subjects), fit (same shape as PSDs)

% If no config is passed, use defaults.
defaults = struct( ...
    'nGroups', 1, ...
    'Title', sprintf('Mean PSD (N = %d)', size(PSD, 2)), ...
    'SE', true, ...
    'plot_observations', false, ...
    'xlabel', 'Frequency (Hz)', ...
    'ylabel', 'Power', ...
    'XScale', 'log', ...
    'YScale', 'log', ...  
    'SEFaceAlpha', 0.25, ...
    'Save', false, ...
    'OutputFile', [], ...
    'Resolution', 220);

if nargin < 4 || isempty(cfg)
    cfg = defaults;
    PSDCol = 'k'; 
    PSDLineWidth = 2.2;
    FitCol = 'b'; 
    FitLineWidth = 2.0;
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
    PSDCol = cfg.colours.primary(1,:);
    PSDSECol = cfg.colours.secondary(1,:);
    PSDLineWidth = cfg.lines.primary.width;
    FitCol = cfg.colours.primary(2,:); 
    FitLineWidth = cfg.lines.secondary.width;
end

if ~isvector(freqs)
    error('freqs must be a vector.');
end

if ~ismatrix(PSD) || ~ismatrix(fit)
    error('PSD and fit must be matrices.');
end
if size(PSD, 2) ~= numel(freqs)
    error('The first PSD dimension must match the number of frequencies.');
end
if ~isequal(size(PSD), size(fit))
    error('PSD and fit must have the same dimensions.');
end

PSDMean = mean(PSD, 1, 'omitnan');
FitMean = mean(fit, 1, 'omitnan');
nValid = sum(~isnan(PSD), 1);

if cfg.SE
    PSDSE = std(PSD, 0, 1, 'omitnan') ./ sqrt(nValid);
    PSDSE(nValid == 0) = NaN;
    
    lowerSE = PSDMean - PSDSE;
    upperSE = PSDMean + PSDSE;
end

xt = [1 2 3 5 8 10 15 20 30 40 60 100];
xt = xt(xt>=min(freqs) & xt<=max(freqs));

hold on;

if cfg.SE
    validSE = freqs > 0 & lowerSE > 0 & upperSE > 0 & ...
        ~isnan(lowerSE) & ~isnan(upperSE);
    if any(validSE)
        fill([freqs(validSE); flipud(freqs(validSE))], ...
            [lowerSE(validSE); flipud(upperSE(validSE))], ...
            PSDSECol, 'EdgeColor', 'none');
    end
    
elseif cfg.plot_observations
    plot(freqs, PSD, 'Color', PSDSECol, 'LineWidth', 1);
end

plot(freqs, PSDMean, 'Color', PSDCol, 'LineWidth', PSDLineWidth);
plot(freqs, FitMean, '--', 'Color', FitCol, 'LineWidth', FitLineWidth);

set(gcf, 'Visible', cfg.fig.visible, 'Color', cfg.fig.col, 'Position',cfg.fig.pos, 'Theme', cfg.fig.theme);
set(gca, 'XScale', cfg.XScale, 'YScale', cfg.YScale, 'XTick', xt, 'XTickLabel', string(xt), 'XLim', [0 max(freqs)]);
if isfield(cfg.ylim); set(gca, 'YLim', cfg.ylim); end
xlabel(cfg.xlabel);
ylabel(cfg.ylabel);
title(cfg.Title);
% set(ax,'XScale','log','YScale','log');
% xlabel(ax,'Frequency (Hz)');
% ylabel(ax,'PSD');
% grid(ax,'on');

% legend(ax, { ...
%     sprintf('%s PSD', groups2(1)), sprintf('%s fit', groups2(1)), ...
%     sprintf('%s PSD', groups2(2)), sprintf('%s fit', groups2(2))}, ...
%     'Location','southwest');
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