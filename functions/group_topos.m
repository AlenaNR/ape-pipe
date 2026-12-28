%% COMPARABLE TOPOS
% make this into function! doesn't work yet

function out = group_topos()

 %% ---------- Shared color scales ----------
    % Absolute: min .. 95th percentile (winsorize top 5%)
    absVals = cell2mat(struct2cell(grpMean));
    absMin  = min(absVals(:));
    abs95   = prctile(absVals(:),95);
    absLim  = [absMin abs95];

    % Raw differences: symmetric 95% of abs across all pair diffs
    diffVals = [];
    for p = 1:size(pairs,1)
        diffVals = [diffVals; grpMean.(pairs{p,1}) - grpMean.(pairs{p,2})]; %#ok<AGROW>
    end
    diffLimAbs = prctile(abs(diffVals(:)),95);
    diffLim    = [-diffLimAbs diffLimAbs];

    %% ---------- Plot mean topos (same scale) ----------
    for g = groups
        fig = figure('Visible','off','Color','none');
        ax  = axes(fig); %#ok<NASGU>
        topoplot(grpMean.(g), chanlocs, 'maplimits', absLim, 'electrodes','on');
        cb=colorbar; ylabel(cb,'Aperiodic exponent');
        title(sprintf('%s mean exponent (%s) | N=%d', g, cond_to_use, sum(T.Group==g)), 'Interpreter','none');

        apply_style_current_axes(STYLE, cb);

        baseName = fullfile(outTopo, sprintf('meanTopo_%s_%s', g, cond_to_use));
        safe_export_png(fig, [baseName '.png']);
        safe_export_svg(fig, [baseName '.svg']);
        close(fig);
    end

end