function VERIFIER_MODELE_V6()
% Diagnostic de base uniquement : ne remplace pas une revue de sûreté.
root=fileparts(mfilename('fullpath'));
mdl='AEB_PFE_V6_SIL';
if ~bdIsLoaded(mdl),load_system(fullfile(root,[mdl '.slx']));end
blocks={...
 'Radar_Health_Monitor',3;...
 'Radar_Health_Double',1;...
 'Radar_Health_Not',1;...
 'Radar_Sensor_Available',2;...
 'Log_radar_stuck_persistent',1;...
 'Log_radar_health_fault',1;...
 'Log_sensor_available',1;...
 'Log_fault_injected',1;...
 'Radar_Temporal_Gate',3;...
 'Radar_Jump_Hold',5};
missing=0;
for k=1:size(blocks,1)
   nm=blocks{k,1}; n=blocks{k,2}; path=[mdl '/' nm];
   assert(getSimulinkBlockHandle(path)>=0,['Bloc absent : ' nm]);
   ph=get_param(path,'PortHandles');
   for i=1:n
      if numel(ph.Inport)<i || get_param(ph.Inport(i),'Line')==-1
         fprintf(2,'ENTREE DECONNECTEE : %s port %d\n',nm,i);
         missing=missing+1;
      end
   end
end
if missing==0
   fprintf('Tous les ports surveilles de la V6 sont connectes.\n');
else
   error('%d port(s) non connecte(s).',missing);
end
set_param(mdl,'SimulationCommand','update');
fprintf('Mise a jour Simulink V6 reussie.\n');
end
