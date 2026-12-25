function rapport=run_sil_AEB_V6()
% AEB PFE V6 -- 26 essais SIL, exigences explicites et characterization.
% Ne modifie ni le modele sur disque ni le fichier V4. Simulations LABO uniquement.
% PAS une validation de securite d'un systeme de freinage reel.
mdl='AEB_PFE_V6_SIL';
root=fileparts(fileparts(mfilename('fullpath')));
if ~bdIsLoaded(mdl),load_system(fullfile(root,[mdl '.slx']));end
assert(numel(find_system(mdl,'SearchDepth',1,'Type','Block'))>=75,...
    'Modele non charge ou incomplet. Executer START_HERE_V6.');
outdir=fullfile(root,'results','matlab');
if ~exist(outdir,'dir'),mkdir(outdir);end

% Le SLX reprend le modele V4 COMPILE chez l'utilisateur; aucune modification
% de commande TTC / AEB. Les variations portent sur les conditions d'essai.
S=[ ...
  sc('01_NOMINAL_120m',       'ARRET',   120,20, 0, 0, 0,-5,3,3.6,.01,10, -5,.2,4); ...
  sc('02_OBSTACLE_30m',      'DANGER',    30,20, 0, 0, 0,-5,3,3.6,.01,10, -5,.2,4); ...
  sc('03_CIBLE_MOBILE',      'SANS_FREIN',150,20,10, 0, 0,-5,3,3.6,.01,10,-5,.2,4); ...
  sc('04_DISTANCE_180m',     'ARRET',   180,20, 0, 0, 0,-5,3,3.6,.01,14, -5,.2,4); ...
  sc('05_RADAR_INVALIDE',    'PLAGE',   120,20, 0, 0, 1,-5,2,2.6,.01,10,-5,.2,4); ...
  sc('06_RADAR_HORS_PLAGE',  'PLAGE',   120,20, 0, 0, 1,300,2,2.6,.01,10,-5,.2,4); ...
  sc('07_RADAR_SAUT',        'SAUT',    120,20, 0, 0, 1,20,2,2.2,.01,10,-5,.2,4); ...
  sc('08_BRUIT_ACCENTUE',    'BRUIT',   120,20, 0, 0, 0,-5,3,3.6,.25,10,-5,.2,4); ...
  sc('09_EGO_15mps',         'ROBUST',  100,15, 0, 0, 0,-5,3,3.6,.01,12,-5,.2,4); ...
  sc('10_EGO_25mps',         'ROBUST',  180,25, 0, 0, 0,-5,3,3.6,.01,15,-5,.2,4); ...
  sc('11_CIBLE_FREINE',      'ROBUST',  140,20,12,-1, 0,-5,3,3.6,.01,10,-5,.2,4); ...
  sc('12_CIBLE_ACCELERE',    'ROBUST',  140,20, 8,.5, 0,-5,3,3.6,.01,10,-5,.2,4); ...
  sc('13_FREINAGE_FAIBLE',   'ROBUST',  120,20, 0, 0, 0,-5,3,3.6,.01,12,-3.5,.2,4); ...
  sc('14_FREINAGE_FORT',     'ROBUST',  120,20, 0, 0, 0,-5,3,3.6,.01,12,-6,.2,4); ...
  sc('15_ACTIONNEUR_LENT',   'ROBUST',  120,20, 0, 0, 0,-5,3,3.6,.01,12,-5,.5,4); ...
  sc('16_BRUIT_TRES_ELEVE',  'ROBUST',  120,20, 0, 0, 0,-5,3,3.6,.9,12,-5,.2,4); ...
  sc('17_PERTURBATION_COURTE','PLAGE', 120,20,0,0,1,-5,3,3.2,.01,11,-5,.2,4); ...
  sc('18_PANNE_PROLONGEE',   'PLAGE',   120,20, 0, 0, 1,-5,2,8,.01,14,-5,.2,4); ...
  sc('19_CIBLE_S_ELOIGNE',   'SANS_FREIN',80,20,22,0, 0,-5,3,3.6,.01,10,-5,.2,4); ...
  sc('20_SEUIL_SAUT_STRICT', 'SAUT',    120,20, 0, 0, 1,20,2,2.2,.01,10,-5,.2,1.5); ...
  sc('21_RADAR_ZERO_FIGE_6S', 'PERSIST',  120,20,0,0,1,0,2,8,.01,14,-5,.2,4); ...
  sc('22_RADAR_60M_FIGE_6S', 'PERSIST',   120,20,0,0,1,60,2,8,.01,14,-5,.2,4); ...
  sc('23_ZERO_FIGE_COURT', 'COURT',       120,20,0,0,1,0,2,2.2,.01,10,-5,.2,4); ...
  sc('24_VITESSES_EGALES', 'STATIQUE',    120,20,20,0,0,0,3,3.6,.01,10,-5,.2,4); ...
  sc('25_APPROCHE_SANS_FAUTE', 'APPROCHE',120,20,10,0,0,0,3,3.6,.01,10,-5,.2,4); ...
  sc('26_ZERO_FIGE_SANS_CLOTURE', 'OBS_LIMIT',120,20,20,0,1,0,2,8,.01,12,-5,.2,4) ...
  ];
N=numel(S); rows=cell(N,1);
for k=1:N
 s=S(k);
 fprintf('\n=== V6 SIL %s (%d/%d) ===\n',s.name,k,N);
 try
  si=Simulink.SimulationInput(mdl);
  si=si.setModelParameter('StopTime',num2str(s.horizon),'ReturnWorkspaceOutputs','on');
  si=si.setBlockParameter([mdl '/Target_Position'],'InitialCondition',num2str(s.d));
  si=si.setBlockParameter([mdl '/Ego_Velocity'],'InitialCondition',num2str(s.ego));
  si=si.setBlockParameter([mdl '/Target_Velocity'],'InitialCondition',num2str(s.target));
  si=si.setBlockParameter([mdl '/Target_Acceleration'],'Value',num2str(s.targetAccel));
  si=si.setBlockParameter([mdl '/Brake_Deceleration'],'Gain',num2str(s.brakeGain));
  f=find_system(mdl,'SearchDepth',1,'BlockType','DiscreteTransferFcn');
  assert(numel(f)==1,'Filtre radar discret introuvable ou ambigu.');
  si=si.setBlockParameter(f{1},'InitialStates',num2str(2*s.d));
  si=si.setBlockParameter([mdl '/Radar_Previous_Measure'],'InitialCondition',num2str(s.d));
  si=si.setBlockParameter([mdl '/Fault_Enable'],'Value',num2str(s.enable));
  si=si.setBlockParameter([mdl '/Fault_Value'],'Value',num2str(s.fault));
  si=si.setBlockParameter([mdl '/Fault_Start'],'Time',num2str(s.a));
  si=si.setBlockParameter([mdl '/Fault_End'],'Time',num2str(s.z));
  si=si.setBlockParameter([mdl '/Radar_Noise'],'Variance',num2str(s.noise));
  si=si.setBlockParameter([mdl '/Radar_Noise_Tolerance'],'Value',num2str(s.jumpTolerance));
  act=find_system(mdl,'SearchDepth',1,'BlockType','TransferFcn');
  assert(numel(act)==1,'Actionneur de freinage introuvable ou ambigu.');
  si=si.setBlockParameter(act{1},'Denominator',sprintf('[%.9g 1]',s.actuatorTau));
  so=sim(si);
  [td,d]=ts(so,'distance_true');
  [tv,v]=ts(so,'speed_ego');
  [tt,ttc]=ts(so,'ttc');
  [tb,b]=ts(so,'brake_request');
  [tr,rv]=ts(so,'radar_valid');
  [tc,collisionLog]=ts(so,'collision');
  [tj,jump]=ts(so,'radar_jump_event');
  [th,jhold]=ts(so,'radar_jump_hold');
  [ts_,state]=ts(so,'aeb_state');
  [tf,faulted]=ts(so,'faulted_distance');
  [tst,stuck]=ts(so,'radar_stuck_persistent');
  [thealth,healthFault]=ts(so,'radar_health_fault');
  [tavail,sensorAvailable]=ts(so,'sensor_available');
  [ttruth,faultTruth]=ts(so,'fault_injected');
  [tvt,targetSpeed]=ts(so,'speed_target');
  firstBrake=NaN;ttcBrake=NaN;
  ix=find(b>=.5,1,'first');
  if ~isempty(ix)
    firstBrake=tb(ix);
    ttcBrake=interp1(tt,ttc,firstBrake,'previous','extrap');
  end
  minGap=min(d); coll=any(collisionLog>=.5)||minGap<=0;
  invalid=(rv<.5); jumpB=(jump>=.5);
  win=tr>=s.a-.05 & tr<=s.z+.05;
  winJump=tj>=s.a-.05 & tj<=s.z+.05;
  detected=false; detectionDelay=NaN; recoveryDelay=NaN;
  if s.enable~=0
    invalidTimes=tr(win & invalid);
    detected=~isempty(invalidTimes);
    if detected, detectionDelay=max(0,invalidTimes(1)-s.a);end
    validAfter=tr(tr>=s.z & rv>=.5);
    if ~isempty(validAfter),recoveryDelay=validAfter(1)-s.z;end
  end
  jumpInWindow=any(jumpB(winJump));
  jumpOutside=jumpB & ~(tj>=s.a-.15 & tj<=s.z+.7);
  if s.enable==0, jumpOutside=jumpB;end
  falseJumpCount=sum(jumpOutside);
  invalidCount=sum(invalid);
  stuckActive=(stuck>=.5);healthActive=(healthFault>=.5);
  stuckDetected=any(stuckActive & tst>=s.a & tst<=s.z);
  stuckDelay=NaN;
  jj=find(stuckActive & tst>=s.a & tst<=s.z,1,'first');
  if ~isempty(jj),stuckDelay=max(0,tst(jj)-s.a);end
  falseStuck=sum(stuckActive & (s.enable==0 | tst<s.a-.1 | tst>s.z+.7));
  % Couverture de panne MESUREE sur la zone longue, sans confondre le transitoire.
  core=(thealth>=s.a+.6 & thealth<=s.z-.1);
  healthCoverage=NaN; availableCore=NaN;
  if s.enable~=0 && any(core)
      healthCoverage=mean(healthActive(core));
      availableCore=mean(holdValue(tavail,sensorAvailable,thealth(core))>=.5);
  end
  % Le premier passage de d<=0 represente l'evenement collision du modele.
  collisionTime=NaN;
  ci=find(d<=0,1,'first');
  if ~isempty(ci),collisionTime=td(ci);end
  % Verifier le masque injecte, independamment du diagnostic operationnel.
  truthObserved=any(faultTruth>=.5 & ttruth>=s.a & ttruth<s.z);
  finalSpeed=v(end);
  stop=finalSpeed<=.1;
  noCollision=~coll && minGap>0 && all(v>=-1e-8);
  timeOK=isfinite(td(end)) && abs(td(end)-s.horizon)<.2;
  outcome='';requirement='';
  switch s.kind
   case 'ARRET'
    requirement='REQ-01 distance positive, arret, TTC 3+/-0.35 s, radar valide';
    ok=timeOK&&noCollision&&stop&&~isnan(firstBrake)&& ...
         abs(ttcBrake-3)<=.35&&invalidCount==0;
    outcome=choose(ok,'PASS_EXIGENCE','FAIL_EXIGENCE');
   case 'DANGER'
    requirement='REQ-02 collision modelisee et freinage detecte (pas evitement)';
    ok=timeOK&&coll&&~isnan(firstBrake);
    outcome=choose(ok,'PASS_DETECTION_DANGER','FAIL_DETECTION_DANGER');
   case 'SANS_FREIN'
    requirement='REQ-03 pas de freinage injustifie sans fermeture';
    ok=timeOK&&noCollision&&isnan(firstBrake)&&abs(finalSpeed-s.ego)<.3;
    outcome=choose(ok,'PASS_EXIGENCE','FAIL_EXIGENCE');
   case 'PLAGE'
    requirement='REQ-04/05 defaut invalide pendant injection; reprise <=1.5 s';
    ok=timeOK&&detected&&~isnan(recoveryDelay)&&recoveryDelay<=1.5;
    if coll
        outcome='DANGER_OBSERVE';
    else
        outcome=choose(ok,'PASS_DIAGNOSTIC','FAIL_DIAGNOSTIC');
    end
   case 'SAUT'
    requirement='REQ-06 saut radar detecte, invalide, reprise <=1.5 s, pas de collision';
    ok=timeOK&&detected&&jumpInWindow&&~isnan(recoveryDelay)&& ...
         recoveryDelay<=1.5&&noCollision;
    outcome=choose(ok,'PASS_DIAGNOSTIC','FAIL_DIAGNOSTIC');
   case 'BRUIT'
    requirement='REQ-07 arret, aucune collision, <=2 fausses detections saut';
    ok=timeOK&&noCollision&&stop&&falseJumpCount<=2;
    outcome=choose(ok,'PASS_EXIGENCE','FAIL_EXIGENCE');
   case 'PERSIST'
    requirement='REQ-V6-01 capteur fige en approche, alarme persistante >=70%% en regime etabli';
    passDiag=truthObserved&&detected&&stuckDetected&& ...
             ~isnan(healthCoverage)&&healthCoverage>=.70&& ...
             ~isnan(availableCore)&&availableCore<=.30&& ...
             ~isnan(recoveryDelay)&&recoveryDelay<=1.5;
    if coll
       outcome=choose(passDiag,'DANGER_AVEC_DIAGNOSTIC','DANGER_ET_DIAGNOSTIC_ECHEC');
    else
       outcome=choose(passDiag,'PASS_DIAGNOSTIC_PERSISTANT','FAIL_DIAGNOSTIC_PERSISTANT');
    end
   case 'COURT'
    requirement='REQ-V6-02 perturbation courte : saut detecte, pas de faux blocage durable';
    passDiag=truthObserved&&jumpInWindow&&noCollision;
    outcome=choose(passDiag,'PASS_DIAGNOSTIC_COURT','FAIL_DIAGNOSTIC_COURT');
   case 'STATIQUE'
    requirement='REQ-V6-03 cible et ego a meme vitesse : pas de fausse alarme figee';
    passDiag=timeOK&&noCollision&&~any(stuckActive)&&isnan(firstBrake);
    outcome=choose(passDiag,'PASS_NON_REGRESSION','FAIL_FAUSSE_ALARME');
   case 'APPROCHE'
    requirement='REQ-V6-04 vitesse de rapprochement non nulle : pas de fausse alarme radar';
    passDiag=timeOK&&noCollision&&~any(stuckActive);
    outcome=choose(passDiag,'PASS_NON_REGRESSION','FAIL_FAUSSE_ALARME');
   case 'OBS_LIMIT'
    requirement='Limite physique : sans rapprochement, une mesure figee seule est difficile a diagnostiquer';
    outcome=choose(~any(stuckActive)&&~coll,'LIMITE_OBSERVABILITE','OBSERVATION_INATTENDUE');
   case 'ROBUST'
    requirement='REQ-08 caracterisation seulement : aucun seuil de securite certifie';
    if ~timeOK
        outcome='FAIL_EXECUTION';
    elseif coll
        outcome='DANGER_OBSERVE';
    else
        outcome='OBSERVATION_ROBUSTESSE';
    end
   otherwise
    error('Type de test inconnu : %s',s.kind);
  end
  % Exporter une grille de temps coherente, avec echantillonnage hold.
  t=td;
  T=table(t,d,holdValue(tv,v,t),holdValue(tvt,targetSpeed,t),...
    holdValue(tt,ttc,t),holdValue(tb,b,t),holdValue(tr,rv,t),...
    holdValue(tj,jump,t),holdValue(th,jhold,t),...
    holdValue(tc,collisionLog,t),holdValue(ts_,state,t),...
    holdValue(tf,faulted,t),holdValue(tst,stuck,t),...
    holdValue(thealth,healthFault,t),holdValue(tavail,sensorAvailable,t),...
    holdValue(ttruth,faultTruth,t),...
    'VariableNames',{'time_s','distance_true_m','speed_ego_mps',...
    'speed_target_mps','ttc_s','brake_request','radar_valid',...
    'radar_jump_event','radar_jump_hold','collision','aeb_state',...
    'distance_radar_input_m','radar_stuck_persistent',...
    'radar_health_fault','sensor_available','fault_injected'});
  writetable(T,fullfile(outdir,[s.name '.csv']));
  rows{k}=row(s,outcome,minGap,finalSpeed,firstBrake,ttcBrake,coll,...
    invalidCount,sum(jumpB),falseJumpCount,detected,detectionDelay,...
    recoveryDelay,jumpInWindow,requirement,'',...
    stuckDetected,stuckDelay,falseStuck,healthCoverage,availableCore,collisionTime,truthObserved);
  fprintf(' %s | dist.min %.2f m | v.fin %.2f m/s | defect %.2f s\n',...
     outcome,minGap,finalSpeed,detectionDelay);
 catch ME
  fprintf(2,' ECHEC MATLAB %s: %s\n',s.name,ME.message);
  rows{k}=row(s,'ERREUR_MATLAB',NaN,NaN,NaN,NaN,false,NaN,...
    NaN,NaN,false,NaN,NaN,false,'Execution du modele',ME.message,...
    false,NaN,NaN,NaN,NaN,NaN,false);
 end
end
rapport=struct2table([rows{:}]');
writetable(rapport,fullfile(outdir,'SIL_RAPPORT_V6.csv'));
save(fullfile(outdir,'SIL_RAPPORT_V6.mat'),'rapport','S');
% Chaque scenario garde son statut : les dangers et les observations ne
% sont jamais transformes en PASS.
disp(rapport(:,{'Scenario','Statut','MinDistance_m','VitesseFinale_mps',...
                  'DetectionDefaut_s','DelaiStuck_s','CouverturePannePersiste','Collision'}));
fprintf('\nRapport : %s\n',fullfile(outdir,'SIL_RAPPORT_V6.csv'));
if any(startsWith(string(rapport.Statut),'FAIL')) || any(strcmp(rapport.Statut,'ERREUR_MATLAB'))
 fprintf(2,'ATTENTION : certains tests ont echoue; lire les colonnes Erreur et Exigence.\n');
end
if any(contains(string(rapport.Statut),'DANGER')) || any(rapport.Collision)
 fprintf(2,'ATTENTION : collision(s) simulee(s) dans la campagne.\n');
end
end

function s=sc(name,kind,d,ego,target,targetAccel,enable,fault,a,z,noise,horizon,brakeGain,actuatorTau,jumpTolerance)
s=struct('name',name,'kind',kind,'d',d,'ego',ego,'target',target,...
 'targetAccel',targetAccel,'enable',enable,'fault',fault,'a',a,'z',z,...
 'noise',noise,'horizon',horizon,'brakeGain',brakeGain,...
 'actuatorTau',actuatorTau,'jumpTolerance',jumpTolerance);
end
function x=choose(tf,a,b)
if tf,x=a;else,x=b;end
end
function r=row(s,status,minD,v,brake,ttc,collision,invalidN,jumpN,falseJump,detected,delay,recovery,jumpIn,req,errorText,stuckDetected,stuckDelay,falseStuck,healthCoverage,availableCore,collisionTime,truthObserved)
if strcmp(s.kind,'SANS_FREIN')
    fauxFreinage=double(~isnan(brake));
else
    fauxFreinage=NaN; % indicateur non applicable a ce scenario
end
r=struct('Scenario',s.name,'Famille',s.kind,'Statut',status,...
 'MinDistance_m',minD,'VitesseFinale_mps',v,'PremierFreinage_s',brake,...
 'TTCauFreinage_s',ttc,'Collision',logical(collision),...
 'RadarInvalides',invalidN,'SautsTotal',jumpN,'SautsHorsInjection',falseJump,...
 'FreinageIntempestif',fauxFreinage,...
 'DefautDetecte',logical(detected),'DetectionDefaut_s',delay,...
 'RepriseRadar_s',recovery,'SautDetecteDansFenetre',logical(jumpIn),...
 'StuckPersistantDetecte',logical(stuckDetected),...
 'DelaiStuck_s',stuckDelay,'EchantillonsFausseAlarmeStuck',falseStuck,...
 'CouverturePannePersiste',healthCoverage,'DisponibilitePendantPanne',availableCore,...
 'InstantCollision_s',collisionTime,'InjectionConfirmee',logical(truthObserved),...
 'Exigence',req,'Erreur',errorText);
end
function [t,x]=ts(so,name)
obj=so.get(['log_' name]);
if isa(obj,'timeseries')
 t=double(obj.Time(:));x=double(squeeze(obj.Data));x=x(:);
elseif isstruct(obj) && isfield(obj,'time') && isfield(obj,'signals')
 t=double(obj.time(:));x=double(obj.signals.values(:));
else
 error('Log absent ou type incompatible : log_%s',name);
end
assert(~isempty(t)&&numel(t)==numel(x),'Log %s vide ou incoherent.',name);
end
function y=holdValue(t,x,dest)
[t,ix]=unique(t,'last');x=x(ix);
y=interp1(t,x,dest,'previous','extrap');
end
