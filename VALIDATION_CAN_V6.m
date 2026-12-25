% Validation CAN V6 : relance REELLEMENT les 9 tests offline sous Python.
root=fileparts(mfilename('fullpath'));
addpath(fullfile(root,'matlab'));
cd(root);
script=fullfile(root,'can','can_campaign_v6.py');
[status,output]=system(sprintf('py -3 "%s"',script));
if status~=0
    [status,output]=system(sprintf('python "%s"',script));
end
fprintf('%s\n',output);
assert(status==0,'Execution Python CAN en echec : aucune validation recente.');
rapportCAN=run_can_report_V6();
