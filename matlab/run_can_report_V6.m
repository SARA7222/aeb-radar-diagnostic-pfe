function T=run_can_report_V6()
% Charger la campagne Python pre-generee ; la rejouer independamment avec :
% py -3 can\can_campaign_v6.py  (dans le dossier projet)
root=fileparts(fileparts(mfilename('fullpath')));
p=fullfile(root,'results','can','CAN_RAPPORT_V6.csv');
if ~exist(p,'file')
    error(['Rapport CAN absent. Dans PowerShell/Invite de commandes, executer : ' ...
           'py -3 can\can_campaign_v6.py']);
end
T=readtable(p,'TextType','string');
fprintf('\n=== Validation CAN hors ligne (independante du SIL) ===\n');
disp(T);
fprintf('Source %s\n',p);
fprintf('Important : ce rapport ne constitue pas une integration CAN/Simulink.\n');
end
