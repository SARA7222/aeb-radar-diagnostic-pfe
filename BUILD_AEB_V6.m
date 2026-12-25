function BUILD_AEB_V6()
% BUILD_AEB_V6 : fabrique un nouveau fichier Simulink a partir de la V5.
% Ne modifie JAMAIS la V5 originale. Le radar reste purement SIMULE.
% La detection d'un defaut N'IMPLIQUE PAS le freinage automatique.
root=fileparts(mfilename('fullpath'));
addpath(fullfile(root,'matlab'));
mdl='AEB_PFE_V6_SIL'; old='AEB_PFE_V5_SIL';
out=fullfile(root,[mdl '.slx']);

% Preferer la V5 corrigee/enregistree par l'utilisatrice.
local=fullfile(getenv('USERPROFILE'),'Downloads', ...
    'AEB_PFE_V5_ROBUSTESSE_COMPLET','AEB_PFE_V5_ROBUSTESSE',[old '.slx']);
packaged=fullfile(root,'base_v5',[old '.slx']);
if isfile(local)
    src=local;
    fprintf('Source V5 locale (corrigee de preference) : %s\n',src);
elseif isfile(packaged)
    src=packaged;
    fprintf('Source V5 du ZIP : %s\n',src);
    fprintf('NOTE : les trois connexions Radar_Jump_Hold seront verifiees/reparees.\n');
else
    [fn,pp]=uigetfile('*.slx','Selectionner le fichier V5 corrige AEB_PFE_V5_SIL.slx');
    assert(~isequal(fn,0),'Selection du fichier V5 annulee.');
    src=fullfile(pp,fn);
end
assert(isfile(src),'Source V5 introuvable.');
if bdIsLoaded(old)
    assert(strcmp(get_param(old,'Dirty'),'off'), ...
      'V5 ouverte avec des modifications non enregistrees : faire Ctrl+S dans Simulink, puis relancer.');
    close_system(old,0);
end
if bdIsLoaded(mdl)
    assert(strcmp(get_param(mdl,'Dirty'),'off'), ...
      'V6 ouverte avec des modifications non enregistrees : les sauvegarder avant de reconstruire.');
    close_system(mdl,0);
end
load_system(src);
assert(bdIsLoaded(old),'Source selectionnee : le modele interne n''est pas AEB_PFE_V5_SIL.');
% Changement de nom AVANT toute modification. Ne sauvegarder JAMAIS old.
if isfile(out)
   warning('V6 existante : une copie de sauvegarde est creee avant reconstruction.');
   copyfile(out,fullfile(root,'AEB_PFE_V6_SIL_SAUVEGARDE.slx'));
end
save_system(old,out);
if bdIsLoaded(old),close_system(old,0);end
if ~bdIsLoaded(mdl),load_system(out);end
assert(bdIsLoaded(mdl),'La copie V6 n''a pas pu etre chargee.');

% Reparation preventive des trois ports V5 qui avaient donne DstPort invalide.
h=get_param([mdl '/Radar_Jump_Hold'],'PortHandles');
assert(numel(h.Inport)==5,'Radar_Jump_Hold devrait comporter 5 entrees.');
for k=3:5
    if get_param(h.Inport(k),'Line')==-1
        srcB=[mdl sprintf('/Radar_Jump_Memory_%d',k-1)];
        connect(mdl,srcB,1,[mdl '/Radar_Jump_Hold'],k);
        fprintf('Reparation V5 : Radar_Jump_Hold entree %d reconnectee.\n',k);
    end
end

% Radar_Health_Monitor : sous-systeme compact, 3 inports / 2 outports.
sub=[mdl '/Radar_Health_Monitor'];
assert(getSimulinkBlockHandle(sub)<0,'Radar_Health_Monitor existe deja. Reconstruire depuis V5.');
add_block('simulink/Ports & Subsystems/Subsystem',sub,...
    'Position',[1070,1370,1250,1500]);
% Supprimer le passage In1-Out1 fourni par defaut.
% Le test des blocs empeche de cacher un probleme de ports derriere un catch.
if getSimulinkBlockHandle([sub '/In1'])>=0
    try
        delete_line(sub,'In1/1','Out1/1');
    catch
        % Certaines versions n'ont plus cette ligne : inspecter les blocs ensuite.
    end
    delete_block([sub '/In1']);
end
if getSimulinkBlockHandle([sub '/Out1'])>=0
    delete_block([sub '/Out1']);
end
assert(getSimulinkBlockHandle([sub '/In1'])<0 && ...
       getSimulinkBlockHandle([sub '/Out1'])<0,...
       'Impossible de supprimer les ports par defaut du sous-systeme.');
ab=@(lib,name,pos) add_block(lib,[sub '/' name],'Position',pos);
ab('simulink/Ports & Subsystems/In1','Observed_Delta_m',[25,35,55,49]);
ab('simulink/Ports & Subsystems/In1','Closing_Speed_mps',[25,145,55,159]);
ab('simulink/Ports & Subsystems/In1','Jump_Hold',[25,270,55,284]);
set_param([sub '/Observed_Delta_m'],'Port','1');
set_param([sub '/Closing_Speed_mps'],'Port','2');
set_param([sub '/Jump_Hold'],'Port','3');
ab('simulink/Sources/Constant','Max_Step_m',[75,80,120,105]);
set_param([sub '/Max_Step_m'],'Value','0.25');
ab('simulink/Sources/Constant','Min_Closing_mps',[75,190,120,215]);
set_param([sub '/Min_Closing_mps'],'Value','2.0');
ab('simulink/Logic and Bit Operations/Relational Operator','Stable_Step',[170,50,220,90]);
set_param([sub '/Stable_Step'],'Operator','<=');
ab('simulink/Logic and Bit Operations/Relational Operator','Expected_Change',[170,150,220,190]);
set_param([sub '/Expected_Change'],'Operator','>');
ab('simulink/Logic and Bit Operations/Logical Operator','Stable_While_Closing',[270,105,310,145]);
set_param([sub '/Stable_While_Closing'],'Operator','AND','Inputs','2');
ab('simulink/Discrete/Unit Delay','Persistence_Delay_1',[350,170,390,205]);
set_param([sub '/Persistence_Delay_1'],'InitialCondition','0','SampleTime','0.1');
ab('simulink/Discrete/Unit Delay','Persistence_Delay_2',[435,170,475,205]);
set_param([sub '/Persistence_Delay_2'],'InitialCondition','0','SampleTime','0.1');
ab('simulink/Logic and Bit Operations/Logical Operator','Three_Consecutive_Samples',[520,115,570,175]);
set_param([sub '/Three_Consecutive_Samples'],'Operator','AND','Inputs','3');
ab('simulink/Logic and Bit Operations/Logical Operator','Health_Fault_OR',[640,185,690,235]);
set_param([sub '/Health_Fault_OR'],'Operator','OR','Inputs','2');
ab('simulink/Ports & Subsystems/Out1','Health_Fault',[775,199,805,213]);
ab('simulink/Ports & Subsystems/Out1','Stuck_Persistent',[775,128,805,142]);
set_param([sub '/Health_Fault'],'Port','1');
set_param([sub '/Stuck_Persistent'],'Port','2');

links={ ...
 'Observed_Delta_m',1,'Stable_Step',1;...
 'Max_Step_m',1,'Stable_Step',2;...
 'Closing_Speed_mps',1,'Expected_Change',1;...
 'Min_Closing_mps',1,'Expected_Change',2;...
 'Stable_Step',1,'Stable_While_Closing',1;...
 'Expected_Change',1,'Stable_While_Closing',2;...
 'Stable_While_Closing',1,'Persistence_Delay_1',1;...
 'Persistence_Delay_1',1,'Persistence_Delay_2',1;...
 'Stable_While_Closing',1,'Three_Consecutive_Samples',1;...
 'Persistence_Delay_1',1,'Three_Consecutive_Samples',2;...
 'Persistence_Delay_2',1,'Three_Consecutive_Samples',3;...
 'Three_Consecutive_Samples',1,'Stuck_Persistent',1;...
 'Three_Consecutive_Samples',1,'Health_Fault_OR',1;...
 'Jump_Hold',1,'Health_Fault_OR',2;...
 'Health_Fault_OR',1,'Health_Fault',1;...
};
for k=1:size(links,1)
    connect(sub,[sub '/' links{k,1}],links{k,2},[sub '/' links{k,3}],links{k,4});
end

% Branchements vers les signaux V5 : aucune mesure ideale/ground-truth
% n'entre dans le moniteur (uniquement radar delta, closing speed, saut).
connect(mdl,[mdl '/Radar_Delta_Abs'],1,sub,1);
connect(mdl,[mdl '/Radar_ClosingSpeed'],1,sub,2);
connect(mdl,[mdl '/Radar_Jump_Hold'],1,sub,3);

% Le nouveau diagnostic remplace seulement la condition de rejet temporel.
% Le controle du TTC et le bloc AEB_Controller restent inchanges.
gate=get_param([mdl '/Radar_Temporal_Gate'],'PortHandles');
assert(numel(gate.Inport)>=2,'Radar_Temporal_Gate manquant.');
prior=get_param(gate.Inport(2),'Line');
if prior~=-1,delete_line(prior);end
ct=[mdl '/Radar_Health_Double'];
add_block('simulink/Signal Attributes/Data Type Conversion',ct,...
    'Position',[1300,1390,1400,1425],'OutDataTypeStr','double');
connect(mdl,sub,1,ct,1);
connect(mdl,ct,1,[mdl '/Radar_Temporal_Gate'],2);

% Disponibilite ESTIMEE : mesure valide ET pas de defaut temporel.
notB=[mdl '/Radar_Health_Not'];
andB=[mdl '/Radar_Sensor_Available'];
add_block('simulink/Logic and Bit Operations/Logical Operator',notB,...
    'Position',[1300,1480,1360,1515],'Operator','NOT');
add_block('simulink/Logic and Bit Operations/Logical Operator',andB,...
    'Position',[1440,1480,1500,1520],'Operator','AND','Inputs','2');
connect(mdl,sub,1,notB,1);
connect(mdl,notB,1,andB,1);
connect(mdl,[mdl '/MATLAB Function'],1,andB,2);

loggers={ ...
 'Log_radar_stuck_persistent','log_radar_stuck_persistent',sub,2;...
 'Log_radar_health_fault','log_radar_health_fault',sub,1;...
 'Log_sensor_available','log_sensor_available',andB,1;...
 'Log_fault_injected','log_fault_injected',[mdl '/Fault_Mask'],1;...
};
for k=1:size(loggers,1)
    name=loggers{k,1}; variable=loggers{k,2};
    logBlock=[mdl '/' name];
    add_block('simulink/Sinks/To Workspace',logBlock,...
      'Position',[1640,1300+65*k,1820,1330+65*k],...
      'VariableName',variable,'SaveFormat','Timeseries');
    connect(mdl,loggers{k,3},loggers{k,4},logBlock,1);
end

% Compilation AVANT sauvegarde finale, puis verification des points critiques.
try
    set_param(mdl,'SimulationCommand','update');
catch ME
    fprintf(2,'ERREUR DE COMPILATION V6 : %s\n',ME.message);
    fprintf(2,'La V5 source n''a pas ete modifiee.\n');
    rethrow(ME);
end
p=get_param([mdl '/Radar_Health_Monitor'],'PortHandles');
for k=1:3
 assert(get_param(p.Inport(k),'Line')~=-1,'Radar_Health_Monitor : entree non connectee.');
end
for k=1:5
 assert(get_param(h.Inport(k),'Line')~=-1,'Radar_Jump_Hold : entree non connectee.');
end
assert(get_param(gate.Inport(2),'Line')~=-1,'Radar_Temporal_Gate non reconnecte.');
save_system(mdl);
fprintf('\nV6 construite et compilee : %s\n',out);
fprintf('Lancer VALIDATION_AEB_V6 pour les scenarios SIL.\n');
open_system(mdl);
end

function connect(sys,from,portA,to,portB)
% Branche proprement une sortie vers une entree Simulink (y compris branche).
a=get_param(from,'PortHandles');b=get_param(to,'PortHandles');
assert(numel(a.Outport)>=portA&&numel(b.Inport)>=portB,...
       'Ports absents : %s -> %s.',from,to);
target=b.Inport(portB);
assert(get_param(target,'Line')==-1,'Entree deja connectee : %s port %d.',to,portB);
add_line(sys,a.Outport(portA),target,'autorouting','on');
end
