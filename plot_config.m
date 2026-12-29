%% Settings for plotting
function plot_cfg = plot_config(numColours, secondaries)
addpath("K:\PhD\tools\birdmap-matlab-main\")
plot_cfg = struct();

%defaults: numColours = 1, secondaries = true
% if numColours <= 5 get main birdmap colours with second argument
% numCoulours, otherwise only use gradient with second argument 256

%% STYLE AND COLOURS
bird = "robin";
colours = struct();
colours.primary = birdmap(bird, numColours);
colours.gradient = birdmap(bird, 256);

if secondaries
    colours.secondary = brighten(colours.primary, 0.8);
end

lines = struct();
lines.primary.width = 2.2;
lines.secondary. width = 2.0;

markers = struct();

text = struct();

%% FIGURE SETTINGS

fig = struct();
fig.theme = 'light';
fig.pos = [100 100 1050 480];
fig.visible = 'off';
fig.col = 'none';

plot_cfg.colours = colours;
plot_cfg.lines = lines;
plot_cfg.markers = markers;
plot_cfg.text = text;
plot_cfg.fig = fig;

end
