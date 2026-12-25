% Lancer la campagne SIL V6 avec instrumentation des defauts persistants.
root=fileparts(mfilename('fullpath'));
addpath(fullfile(root,'matlab'));
cd(root);
assert(isfile(fullfile(root,'AEB_PFE_V6_SIL.slx')), ...
 'V6 non construite : lancer START_HERE_V6.');
rapport=run_sil_AEB_V6();
