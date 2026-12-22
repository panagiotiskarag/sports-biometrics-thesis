function KARAGIANNIS_SPORTS_BIOMETRICS_v1_0()


clc;
close all;
rng(21,'twister');

%% 1. GLOBAL PARAMETERS
Nathletes = 24;
Ndays = 42;                 % 6 weeks
Nweeks = Ndays/7;

% Readiness-adaptive thresholds
TH_MAINTAIN = 75;           % readiness >= 75: keep planned session
TH_RECOVERY = 60;           % readiness < 60: recovery-oriented session

% Evaluation thresholds
TH_LOW_READINESS = 55;
TH_HIGH_FATIGUE = 0.65;
TH_HIGH_INTENSITY = 0.70;

% Readiness component weights (sum = 1)
wHRV = 0.35;
wRHR = 0.25;
wHRR = 0.20;
wLOAD = 0.20;

% Six-week weekly microcycle: sessions on days 1, 2, 4 and 6
weekIntensity = zeros(1,7);
weekDuration = zeros(1,7);
weekIntensity([1 2 4 6]) = [0.62 0.78 0.58 0.83];
weekDuration([1 2 4 6]) = [50 60 45 75];  % minutes
nominalWeeklyLoad = sum(weekIntensity .* weekDuration);

plannedIntensity = repmat(weekIntensity,1,Nweeks);
plannedDuration = repmat(weekDuration,1,Nweeks);

% Output directory
outDir = fullfile(pwd,'KARAGIANNIS_RESULTS_v1_0');
if ~exist(outDir,'dir')
    mkdir(outDir);
end

%% 2. SYNTHETIC ATHLETE PROFILES
AthleteID = (1:Nathletes)';
Profile = cell(Nathletes,1);
BaseRestHR_bpm = zeros(Nathletes,1);
BaseHRV_ms = zeros(Nathletes,1);
HRmax_bpm = zeros(Nathletes,1);
FitnessFactor = zeros(Nathletes,1);
HRRref_bpm = zeros(Nathletes,1);

u = rand(Nathletes,1);
for i = 1:Nathletes
    if u(i) < 0.40
        Profile{i} = 'Endurance';
        BaseRestHR_bpm(i) = 50 + 3*randn;
        BaseHRV_ms(i) = 70 + 8*randn;
        FitnessFactor(i) = 1.15 + 0.05*randn;
        HRRref_bpm(i) = 38 + 4*randn;
    elseif u(i) < 0.75
        Profile{i} = 'Mixed';
        BaseRestHR_bpm(i) = 56 + 3*randn;
        BaseHRV_ms(i) = 57 + 7*randn;
        FitnessFactor(i) = 1.00 + 0.05*randn;
        HRRref_bpm(i) = 33 + 4*randn;
    else
        Profile{i} = 'Recreational';
        BaseRestHR_bpm(i) = 62 + 4*randn;
        BaseHRV_ms(i) = 43 + 6*randn;
        FitnessFactor(i) = 0.88 + 0.05*randn;
        HRRref_bpm(i) = 28 + 4*randn;
    end

    HRmax_bpm(i) = clip_value(192 + 7*randn,175,205);
    BaseRestHR_bpm(i) = clip_value(BaseRestHR_bpm(i),42,72);
    BaseHRV_ms(i) = clip_value(BaseHRV_ms(i),25,95);
    FitnessFactor(i) = clip_value(FitnessFactor(i),0.75,1.25);
    HRRref_bpm(i) = clip_value(HRRref_bpm(i),20,48);
end

athletes = table(AthleteID,Profile,BaseRestHR_bpm,BaseHRV_ms,HRmax_bpm,FitnessFactor,HRRref_bpm);
writetable(athletes,fullfile(outDir,'karagiannis_athlete_profiles.csv'));

%% 3. COMMON RANDOM INPUTS FOR A FAIR POLICY COMPARISON
% The same exogenous stress and measurement-noise realizations are used in
% both policies. The policies differ only because their delivered training
% changes the subsequent fatigue/recovery state.
externalStress = clip_array(0.40 + 0.20*randn(Nathletes,Ndays),0,1);
noiseRHR = randn(Nathletes,Ndays);
noiseHRV = randn(Nathletes,Ndays);
noiseHRR = randn(Nathletes,Ndays);
noiseAvgHR = randn(Nathletes,Ndays);
noisePeakHR = randn(Nathletes,Ndays);
initialFatigue = clip_array(0.17 + 0.04*randn(Nathletes,1),0.08,0.30);

simParams.TH_MAINTAIN = TH_MAINTAIN;
simParams.TH_RECOVERY = TH_RECOVERY;
simParams.TH_LOW_READINESS = TH_LOW_READINESS;
simParams.TH_HIGH_FATIGUE = TH_HIGH_FATIGUE;
simParams.TH_HIGH_INTENSITY = TH_HIGH_INTENSITY;
simParams.wHRV = wHRV;
simParams.wRHR = wRHR;
simParams.wHRR = wHRR;
simParams.wLOAD = wLOAD;
simParams.nominalWeeklyLoad = nominalWeeklyLoad;

common.externalStress = externalStress;
common.noiseRHR = noiseRHR;
common.noiseHRV = noiseHRV;
common.noiseHRR = noiseHRR;
common.noiseAvgHR = noiseAvgHR;
common.noisePeakHR = noisePeakHR;
common.initialFatigue = initialFatigue;

%% 4. RUN THE TWO POLICIES
Tfixed = simulate_policy('Fixed-Plan',athletes,plannedIntensity,plannedDuration,common,simParams);
Tadaptive = simulate_policy('Readiness-Adaptive',athletes,plannedIntensity,plannedDuration,common,simParams);
Tall = [Tfixed; Tadaptive];
writetable(Tall,fullfile(outDir,'karagiannis_daily_biometrics.csv'));

%% 5. ATHLETE-LEVEL AND POLICY-LEVEL SUMMARIES
athleteSummary = build_athlete_summary(Tfixed,Tadaptive,athletes,TH_LOW_READINESS,TH_HIGH_FATIGUE);
writetable(athleteSummary,fullfile(outDir,'karagiannis_athlete_summary.csv'));

policySummary = build_policy_summary(Tfixed,Tadaptive,TH_LOW_READINESS,TH_HIGH_FATIGUE);
writetable(policySummary,fullfile(outDir,'karagiannis_policy_summary.csv'));

%% 6. FIGURE 4.1 - ATHLETE PROFILE BASELINES
profileNames = {'Endurance','Mixed','Recreational'};
meanRHR = zeros(1,3);
meanHRV = zeros(1,3);
for p = 1:3
    idx = strcmp(athletes.Profile,profileNames{p});
    meanRHR(p) = mean(athletes.BaseRestHR_bpm(idx));
    meanHRV(p) = mean(athletes.BaseHRV_ms(idx));
end

figure('Color','w');
subplot(1,2,1);
bar(meanRHR);
set(gca,'XTick',1:3,'XTickLabel',profileNames);
ylabel('Baseline resting HR (bpm)');
title('Resting heart rate');
grid on;
subplot(1,2,2);
bar(meanHRV);
set(gca,'XTick',1:3,'XTickLabel',profileNames);
ylabel('Baseline HRV (ms)');
title('HRV baseline');
grid on;
set(gcf,'Position',[100 100 1000 420]);
saveas(gcf,fullfile(outDir,'Figure_4_1_Athlete_Profile_Baselines.png'));

%% 7. FIGURE 4.2 - PLANNED WEEKLY MICROCYCLE
figure('Color','w');
subplot(2,1,1);
stem(1:7,weekIntensity,'filled');
xlim([0.5 7.5]); ylim([0 1]);
ylabel('Planned intensity');
title('Figure 4.2 - Planned Weekly Training Microcycle');
grid on;
subplot(2,1,2);
stem(1:7,weekDuration,'filled');
xlim([0.5 7.5]);
xlabel('Day of week'); ylabel('Duration (min)');
grid on;
set(gcf,'Position',[100 100 850 620]);
saveas(gcf,fullfile(outDir,'Figure_4_2_Planned_Training_Microcycle.png'));

%% Select one representative mixed-profile athlete for time-series plots
idxMixed = find(strcmp(athletes.Profile,'Mixed'),1,'first');
if isempty(idxMixed)
    idxMixed = 1;
end
exampleAthlete = athletes.AthleteID(idxMixed);
exF = Tfixed(Tfixed.AthleteID == exampleAthlete,:);
exA = Tadaptive(Tadaptive.AthleteID == exampleAthlete,:);

%% 8. FIGURE 4.3 - READINESS TRAJECTORY
figure('Color','w');
plot(exF.Day,exF.ReadinessScore,'-o','LineWidth',1.1,'MarkerSize',3); hold on;
plot(exA.Day,exA.ReadinessScore,'-s','LineWidth',1.1,'MarkerSize',3);
yline(TH_MAINTAIN,'--','Maintain threshold');
yline(TH_RECOVERY,'--','Recovery threshold');
xlabel('Day'); ylabel('Readiness score (0-100)');
title(sprintf('Figure 4.3 - Readiness Trajectory (Athlete %d)',exampleAthlete));
legend('Fixed-Plan','Readiness-Adaptive','Location','best');
grid on;
set(gcf,'Position',[100 100 900 500]);
saveas(gcf,fullfile(outDir,'Figure_4_3_Readiness_Trajectory.png'));

%% 9. FIGURE 4.4 - SESSION LOAD AND FATIGUE FOR THE EXAMPLE ATHLETE
figure('Color','w');
subplot(2,1,1);
plot(exF.Day,exF.SessionLoad_AU,'-o','LineWidth',1.0,'MarkerSize',3); hold on;
plot(exA.Day,exA.SessionLoad_AU,'-s','LineWidth',1.0,'MarkerSize',3);
ylabel('Session load (a.u.)');
title(sprintf('Figure 4.4 - Delivered Load and Fatigue (Athlete %d)',exampleAthlete));
legend('Fixed-Plan','Readiness-Adaptive','Location','best');
grid on;
subplot(2,1,2);
plot(exF.Day,exF.FatigueState,'-o','LineWidth',1.0,'MarkerSize',3); hold on;
plot(exA.Day,exA.FatigueState,'-s','LineWidth',1.0,'MarkerSize',3);
yline(TH_HIGH_FATIGUE,'--','High-fatigue threshold');
xlabel('Day'); ylabel('Fatigue state (0-1)');
grid on;
set(gcf,'Position',[100 100 900 650]);
saveas(gcf,fullfile(outDir,'Figure_4_4_Load_and_Fatigue_Trajectory.png'));

%% 10. FIGURE 4.5 - POPULATION READINESS DISTRIBUTION
figure('Color','w');
histogram(Tfixed.ReadinessScore,0:5:100,'Normalization','probability'); hold on;
histogram(Tadaptive.ReadinessScore,0:5:100,'Normalization','probability');
xlabel('Readiness score'); ylabel('Probability');
title('Figure 4.5 - Population Distribution of Readiness');
legend('Fixed-Plan','Readiness-Adaptive','Location','best');
grid on;
set(gcf,'Position',[100 100 850 500]);
saveas(gcf,fullfile(outDir,'Figure_4_5_Readiness_Distribution.png'));

%% 11. FIGURE 4.6 - STRAIN / FATIGUE INDICATORS
fixedLow = 100*mean(Tfixed.ReadinessScore < TH_LOW_READINESS);
adaptLow = 100*mean(Tadaptive.ReadinessScore < TH_LOW_READINESS);
fixedHighFat = 100*mean(Tfixed.FatigueState > TH_HIGH_FATIGUE);
adaptHighFat = 100*mean(Tadaptive.FatigueState > TH_HIGH_FATIGUE);
fixedExcess = 100*sum(Tfixed.ExcessStrainFlag)/max(sum(Tfixed.IsSession),1);
adaptExcess = 100*sum(Tadaptive.ExcessStrainFlag)/max(sum(Tadaptive.IsSession),1);

figure('Color','w');
bar([fixedLow adaptLow; fixedHighFat adaptHighFat; fixedExcess adaptExcess]);
set(gca,'XTickLabel',{'Low-readiness days','High-fatigue days','Excess-strain sessions'});
ylabel('Percentage (%)');
title('Figure 4.6 - Population Strain Indicators');
legend('Fixed-Plan','Readiness-Adaptive','Location','best');
grid on;
set(gcf,'Position',[100 100 950 500]);
saveas(gcf,fullfile(outDir,'Figure_4_6_Population_Strain_Indicators.png'));

%% 12. FIGURE 4.7 - TRAINING STIMULUS VS READINESS TRADE-OFF
cumFixed = sum(Tfixed.SessionLoad_AU);
cumAdaptive = sum(Tadaptive.SessionLoad_AU);
loadRetention = 100*cumAdaptive/cumFixed;
meanReadyFixed = mean(Tfixed.ReadinessScore);
meanReadyAdaptive = mean(Tadaptive.ReadinessScore);

figure('Color','w');
subplot(1,2,1);
bar([cumFixed cumAdaptive]);
set(gca,'XTick',1:2,'XTickLabel',{'Fixed','Adaptive'});
ylabel('Cumulative training load (a.u.)');
title('Training stimulus');
grid on;
subplot(1,2,2);
bar([meanReadyFixed meanReadyAdaptive]);
set(gca,'XTick',1:2,'XTickLabel',{'Fixed','Adaptive'});
ylabel('Mean readiness score');
title(sprintf('Readiness (load retained: %.1f%%)',loadRetention));
grid on;
set(gcf,'Position',[100 100 950 430]);
saveas(gcf,fullfile(outDir,'Figure_4_7_Load_Readiness_Tradeoff.png'));

%% 13. FIGURE 4.8 - ADAPTIVE RECOMMENDATIONS BY ATHLETE PROFILE
recLabels = {'Maintain','Reduce','Recovery'};
recPct = zeros(3,3);
for p = 1:3
    pIdx = strcmp(Tadaptive.Profile,profileNames{p}) & Tadaptive.IsSession;
    denom = max(sum(pIdx),1);
    for r = 1:3
        recPct(p,r) = 100*sum(pIdx & strcmp(Tadaptive.Recommendation,recLabels{r}))/denom;
    end
end

figure('Color','w');
bar(recPct,'stacked');
set(gca,'XTick',1:3,'XTickLabel',profileNames);
ylabel('Adaptive sessions (%)');
title('Figure 4.8 - Readiness-Adaptive Decisions by Athlete Profile');
legend(recLabels,'Location','best');
ylim([0 100]);
grid on;
set(gcf,'Position',[100 100 850 500]);
saveas(gcf,fullfile(outDir,'Figure_4_8_Adaptive_Recommendations_by_Profile.png'));

%% 14. FIGURE 4.9 - ATHLETE-LEVEL LOAD / FATIGUE TRADE-OFF
figure('Color','w');
scatter(athleteSummary.LoadRetention_pct,athleteSummary.HighFatigueReduction_days,55,'filled');
xline(85,'--','85% load retention');
yline(0,'--');
xlabel('Adaptive load retained relative to fixed plan (%)');
ylabel('Reduction in high-fatigue days');
title('Figure 4.9 - Athlete-Level Training Load / Fatigue Trade-Off');
grid on;
set(gcf,'Position',[100 100 850 500]);
saveas(gcf,fullfile(outDir,'Figure_4_9_Athlete_Level_Tradeoff.png'));

%% 15. COMMAND WINDOW SUMMARY
fprintf('\n============================================================\n');
fprintf('KARAGIANNIS SPORTS-BIOMETRICS CASE STUDY v1.0\n');
fprintf('============================================================\n');
fprintf('Athletes: %d | Days: %d | Weeks: %d\n',Nathletes,Ndays,Nweeks);
fprintf('Nominal weekly fixed-plan load: %.2f a.u.\n',nominalWeeklyLoad);
fprintf('Adaptive thresholds: Maintain >= %d, Recovery < %d\n',TH_MAINTAIN,TH_RECOVERY);
fprintf('\n=== POLICY SUMMARY ===\n');
disp(policySummary);
fprintf('\n=== INTERPRETATION AIDS ===\n');
fprintf('1) Fixed-Plan delivers the same programmed session irrespective of readiness.\n');
fprintf('2) Readiness-Adaptive uses HRV, resting HR, prior HR recovery and recent load.\n');
fprintf('3) A lower adaptive training load is not automatically a worse result: the key question\n');
fprintf('   is how much training stimulus is retained while low-readiness/high-fatigue exposure falls.\n');
fprintf('4) The adaptive policy is designed to reduce training stress when readiness is low;\n');
fprintf('   therefore the simulation evaluates the magnitude of the trade-off, not clinical efficacy.\n');
fprintf('5) All thresholds and weights are thesis-specific modelling assumptions.\n');
fprintf('\nResults saved in: %s\n',outDir);
fprintf('============================================================\n\n');

end

% =========================================================================
% LOCAL FUNCTIONS
% =========================================================================

function T = simulate_policy(scheme,athletes,plannedIntensity,plannedDuration,common,P)
N = height(athletes);
D = numel(plannedIntensity);
M = N*D;

% State variables
fatigue = common.initialFatigue(:);
previousHRR = 0.90*athletes.HRRref_bpm;
loadMatrix = zeros(N,D);

% Preallocation for long-format output
AthleteID = zeros(M,1);
Profile = cell(M,1);
Day = zeros(M,1);
Week = zeros(M,1);
DayOfWeek = zeros(M,1);
Scheme = cell(M,1);
IsSession = false(M,1);
PlannedIntensity = zeros(M,1);
PlannedDuration_min = zeros(M,1);
Recommendation = cell(M,1);
DeliveredIntensity = zeros(M,1);
DeliveredDuration_min = zeros(M,1);
RestHR_bpm = zeros(M,1);
HRV_ms = zeros(M,1);
ReadinessScore = zeros(M,1);
AvgSessionHR_bpm = nan(M,1);
PeakHR_bpm = nan(M,1);
HRR1_bpm = nan(M,1);
SessionLoad_AU = zeros(M,1);
Recent7dLoad_AU = zeros(M,1);
FatigueState = zeros(M,1);
ExternalStress = zeros(M,1);
ExcessStrainFlag = false(M,1);

row = 0;
for d = 1:D
    for i = 1:N
        row = row + 1;
        F = fatigue(i);

        % Pre-session observable biometrics: synthetic functions of the
        % current latent fatigue state plus common measurement noise.
        rhr = athletes.BaseRestHR_bpm(i) * ...
            (1 + 0.102*F + 0.016*common.noiseRHR(i,d));
        hrv = athletes.BaseHRV_ms(i) * clip_value(...
            1 - 0.33*F + 0.043*common.noiseHRV(i,d),0.53,1.15);

        hrvRatio = hrv/athletes.BaseHRV_ms(i);
        rhrRatio = rhr/athletes.BaseRestHR_bpm(i);

        hrvScore = clip_value((hrvRatio - 0.61)/0.43,0,1);
        rhrScore = clip_value(1 - (rhrRatio - 1)/0.145,0,1);
        hrrScore = clip_value(previousHRR(i)/athletes.HRRref_bpm(i),0,1);

        if d == 1
            recentLoad = 0;
        else
            firstDay = max(1,d-7);
            recentLoad = sum(loadMatrix(i,firstDay:d-1));
        end

        targetWeeklyLoad = P.nominalWeeklyLoad * athletes.FitnessFactor(i);
        loadScore = clip_value(1 - (recentLoad/targetWeeklyLoad - 0.73)/0.60,0,1);

        readiness = 100*(P.wHRV*hrvScore + P.wRHR*rhrScore + ...
            P.wHRR*hrrScore + P.wLOAD*loadScore);
        readiness = clip_value(readiness,0,100);

        isSession = plannedIntensity(d) > 0;
        deliveredIntensity = 0;
        deliveredDuration = 0;
        recommendation = 'Rest';
        avgHR = NaN;
        peakHR = NaN;
        hrr1 = NaN;
        sessionLoad = 0;

        if isSession
            if strcmp(scheme,'Fixed-Plan')
                deliveredIntensity = plannedIntensity(d);
                deliveredDuration = plannedDuration(d);
                recommendation = 'Fixed';
            else
                if readiness >= P.TH_MAINTAIN
                    deliveredIntensity = plannedIntensity(d);
                    deliveredDuration = plannedDuration(d);
                    recommendation = 'Maintain';
                elseif readiness >= P.TH_RECOVERY
                    deliveredIntensity = 0.88*plannedIntensity(d);
                    deliveredDuration = 0.90*plannedDuration(d);
                    recommendation = 'Reduce';
                else
                    deliveredIntensity = min(0.52,0.68*plannedIntensity(d));
                    deliveredDuration = 0.65*plannedDuration(d);
                    recommendation = 'Recovery';
                end
            end

            % Internal training-load index (thesis-specific, arbitrary units)
            sessionLoad = deliveredDuration * deliveredIntensity;

            % Synthetic session HR responses
            avgHR = rhr + deliveredIntensity*(athletes.HRmax_bpm(i)-rhr) ...
                + 2.5*common.noiseAvgHR(i,d);
            avgHR = clip_value(avgHR,rhr+5,athletes.HRmax_bpm(i)-4);

            peakHR = avgHR + 0.18*(athletes.HRmax_bpm(i)-avgHR) ...
                + 1.5*common.noisePeakHR(i,d);
            peakHR = clip_value(peakHR,avgHR+2,athletes.HRmax_bpm(i));

            hrr1 = athletes.HRRref_bpm(i)*(1 - 0.50*F) ...
                + 2.0*common.noiseHRR(i,d);
            hrr1 = clip_value(hrr1,8,55);
            previousHRR(i) = hrr1;

            % Dynamic fatigue update. The delivered session affects the next
            % day's state, while the fitness factor moderates response.
            stimulus = sessionLoad/targetWeeklyLoad;
            nextFatigue = 0.78*F + ...
                0.69*(stimulus/athletes.FitnessFactor(i)) + ...
                0.065*common.externalStress(i,d);
        else
            % Rest day: prior HR recovery gradually returns toward reference.
            previousHRR(i) = previousHRR(i) + ...
                0.25*(athletes.HRRref_bpm(i)-previousHRR(i));
            nextFatigue = 0.69*F + 0.065*common.externalStress(i,d);
        end

        nextFatigue = clip_value(nextFatigue,0,1);
        loadMatrix(i,d) = sessionLoad;

        excessStrain = isSession && readiness < 60 && ...
            deliveredIntensity >= P.TH_HIGH_INTENSITY;

        % Write row
        AthleteID(row) = athletes.AthleteID(i);
        Profile{row} = athletes.Profile{i};
        Day(row) = d;
        Week(row) = ceil(d/7);
        DayOfWeek(row) = mod(d-1,7)+1;
        Scheme{row} = scheme;
        IsSession(row) = isSession;
        PlannedIntensity(row) = plannedIntensity(d);
        PlannedDuration_min(row) = plannedDuration(d);
        Recommendation{row} = recommendation;
        DeliveredIntensity(row) = deliveredIntensity;
        DeliveredDuration_min(row) = deliveredDuration;
        RestHR_bpm(row) = rhr;
        HRV_ms(row) = hrv;
        ReadinessScore(row) = readiness;
        AvgSessionHR_bpm(row) = avgHR;
        PeakHR_bpm(row) = peakHR;
        HRR1_bpm(row) = hrr1;
        SessionLoad_AU(row) = sessionLoad;
        Recent7dLoad_AU(row) = recentLoad;
        FatigueState(row) = F;
        ExternalStress(row) = common.externalStress(i,d);
        ExcessStrainFlag(row) = excessStrain;

        fatigue(i) = nextFatigue;
    end
end

T = table(AthleteID,Profile,Day,Week,DayOfWeek,Scheme,IsSession, ...
    PlannedIntensity,PlannedDuration_min,Recommendation,DeliveredIntensity, ...
    DeliveredDuration_min,RestHR_bpm,HRV_ms,ReadinessScore, ...
    AvgSessionHR_bpm,PeakHR_bpm,HRR1_bpm,SessionLoad_AU, ...
    Recent7dLoad_AU,FatigueState,ExternalStress,ExcessStrainFlag);
end

function S = build_athlete_summary(Tf,Ta,athletes,lowReadyThr,highFatThr)
N = height(athletes);
AthleteID = athletes.AthleteID;
Profile = athletes.Profile;
FixedCumLoad = zeros(N,1);
AdaptiveCumLoad = zeros(N,1);
LoadRetention_pct = zeros(N,1);
FixedMeanReadiness = zeros(N,1);
AdaptiveMeanReadiness = zeros(N,1);
FixedLowReadinessDays = zeros(N,1);
AdaptiveLowReadinessDays = zeros(N,1);
FixedHighFatigueDays = zeros(N,1);
AdaptiveHighFatigueDays = zeros(N,1);
HighFatigueReduction_days = zeros(N,1);

for i = 1:N
    f = Tf(Tf.AthleteID == AthleteID(i),:);
    a = Ta(Ta.AthleteID == AthleteID(i),:);

    FixedCumLoad(i) = sum(f.SessionLoad_AU);
    AdaptiveCumLoad(i) = sum(a.SessionLoad_AU);
    LoadRetention_pct(i) = 100*AdaptiveCumLoad(i)/max(FixedCumLoad(i),eps);
    FixedMeanReadiness(i) = mean(f.ReadinessScore);
    AdaptiveMeanReadiness(i) = mean(a.ReadinessScore);
    FixedLowReadinessDays(i) = sum(f.ReadinessScore < lowReadyThr);
    AdaptiveLowReadinessDays(i) = sum(a.ReadinessScore < lowReadyThr);
    FixedHighFatigueDays(i) = sum(f.FatigueState > highFatThr);
    AdaptiveHighFatigueDays(i) = sum(a.FatigueState > highFatThr);
    HighFatigueReduction_days(i) = FixedHighFatigueDays(i) - AdaptiveHighFatigueDays(i);
end

S = table(AthleteID,Profile,FixedCumLoad,AdaptiveCumLoad,LoadRetention_pct, ...
    FixedMeanReadiness,AdaptiveMeanReadiness,FixedLowReadinessDays, ...
    AdaptiveLowReadinessDays,FixedHighFatigueDays,AdaptiveHighFatigueDays, ...
    HighFatigueReduction_days);
end

function S = build_policy_summary(Tf,Ta,lowReadyThr,highFatThr)
Scheme = {'Fixed-Plan';'Readiness-Adaptive'};
MeanReadiness = [mean(Tf.ReadinessScore); mean(Ta.ReadinessScore)];
LowReadinessDays_pct = [100*mean(Tf.ReadinessScore < lowReadyThr); ...
    100*mean(Ta.ReadinessScore < lowReadyThr)];
HighFatigueDays_pct = [100*mean(Tf.FatigueState > highFatThr); ...
    100*mean(Ta.FatigueState > highFatThr)];
CumulativeLoad_AU = [sum(Tf.SessionLoad_AU); sum(Ta.SessionLoad_AU)];
LoadRetention_pct = [100; 100*CumulativeLoad_AU(2)/CumulativeLoad_AU(1)];
MeanHRR1_bpm = [mean_no_nan(Tf.HRR1_bpm); mean_no_nan(Ta.HRR1_bpm)];
ExcessStrainSessions = [sum(Tf.ExcessStrainFlag); sum(Ta.ExcessStrainFlag)];
TotalSessions = [sum(Tf.IsSession); sum(Ta.IsSession)];

S = table(Scheme,MeanReadiness,LowReadinessDays_pct,HighFatigueDays_pct, ...
    CumulativeLoad_AU,LoadRetention_pct,MeanHRR1_bpm, ...
    ExcessStrainSessions,TotalSessions);
end

function y = clip_value(x,lo,hi)
y = min(max(x,lo),hi);
end

function y = clip_array(x,lo,hi)
y = min(max(x,lo),hi);
end

function m = mean_no_nan(x)
x = x(~isnan(x));
if isempty(x)
    m = NaN;
else
    m = mean(x);
end
end
