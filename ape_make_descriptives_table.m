% Analysis entry point. See ape_analyse_groups for config defaults.

config = struct();
config.groupingMode = "clinical";
config.saveTables = true;

ape_analyse_groups(config);
