function AFFICHER_COURBES_V6(scenario)
% Visualiser uniquement un scenario deja simule par VALIDATION_AEB_V6.
% Exemple : AFFICHER_COURBES_V6('21_RADAR_ZERO_FIGE_6S')
root=fileparts(mfilename('fullpath'));
if nargin<1 || isempty(scenario),scenario='18_PANNE_PROLONGEE';end
scenario=char(scenario);
assert(isempty(regexp(scenario,'[\\/]', 'once')), 'Nom de scenario invalide.');
path=fullfile(root,'results','matlab',[scenario '.csv']);
assert(isfile(path),'CSV absent : lancer VALIDATION_AEB_V6 avant les courbes.');
T=readtable(path);t=T.time_s;
f=figure('Name',['AEB V6 - ' scenario],'NumberTitle','off','Color','w',...
         'Position',[100,70,1190,900]);
tiledlayout(5,1,'TileSpacing','compact','Padding','compact');
nexttile;
plot(t,T.distance_true_m,'b','LineWidth',1.5);hold on;
plot(t,T.distance_radar_input_m,'r--','LineWidth',1.1);
yline(0,'k:','collision si distance <= 0');
ylabel('Distance (m)');legend('Distance vraie','Radar injecte','Location','best');grid on;
title(['AEB V6 : ' strrep(scenario,'_',' ')]);
nexttile;
plot(t,T.speed_ego_mps,'b','LineWidth',1.5);hold on;
plot(t,T.speed_target_mps,'r--','LineWidth',1.1);
ylabel('Vitesse (m/s)');legend('Ego','Cible','Location','best');grid on;
nexttile;
ttc=T.ttc_s;ttc(ttc>=100)=NaN;
plot(t,ttc,'b','LineWidth',1.5);hold on;yline(3,'k:','seuil TTC');
ylabel('TTC (<100 s)');legend('TTC calcule','Location','best');grid on;
nexttile;
stairs(t,T.brake_request,'Color',[0 .4 .7],'LineWidth',1.4);
ylim([-.15,1.15]);ylabel('Freinage (0/1)');grid on;
nexttile;
stairs(t,T.radar_valid,'b','LineWidth',1.2);hold on;
stairs(t,T.radar_stuck_persistent,'Color',[.85 .2 .2],'LineWidth',1.2);
stairs(t,T.radar_health_fault,'Color',[.6 .2 .6],'LineWidth',1.2);
stairs(t,T.sensor_available,'Color',[0 .55 .3],'LineWidth',1.2);
stairs(t,T.fault_injected,'k:','LineWidth',1.5);
ylim([-.15,1.15]);ylabel('Diagnostic 0/1');xlabel('Temps (s)');grid on;
legend('Validite mesure','Radar fige persistant','Defaut sante','Disponibilite estimee','Injection (verite test)',...
       'Location','eastoutside');
outdir=fullfile(root,'results','matlab','plots');
if ~exist(outdir,'dir'),mkdir(outdir);end
saveas(f,fullfile(outdir,[scenario '.png']));
fprintf('Figure V6 enregistree : %s\n',fullfile(outdir,[scenario '.png']));
end
