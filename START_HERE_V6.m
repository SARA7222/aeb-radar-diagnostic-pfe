% AEB V6 : construire si necessaire, puis verifier.
root=fileparts(mfilename('fullpath'));
addpath(fullfile(root,'matlab'));
cd(root);
mdl='AEB_PFE_V6_SIL';
if ~isfile(fullfile(root,[mdl '.slx']))
    fprintf('Premiere utilisation : creation de V6 depuis la V5 ...\n');
    BUILD_AEB_V6;
else
    if ~bdIsLoaded(mdl),load_system(fullfile(root,[mdl '.slx']));end
    set_param(mdl,'SimulationCommand','update');
    open_system(mdl);
    fprintf('Modele V6 deja cree : mise a jour du diagramme OK.\n');
end
fprintf('Ensuite : VALIDATION_AEB_V6, puis VALIDATION_CAN_V6.\n');
