function exportToneXCorr(RawFreezingData, zFP_BinnedData, DATA, outFile)
% exportToneXCorr  Cross-correlate freezing & FP across tones on ExtD1, export & plot.
%
%   exportToneXCorr(RawFreezingData, zFP_BinnedData, DATA, outFile)
%
% Inputs:
%   RawFreezingData - either:
%       (A) struct: .AIR/.AIE.(session).ToneX with fields .Data (subjects×bins), .SubjID
%       (B) numeric: .AIR/.AIE.(session).ToneX is a numeric matrix (subjects×bins)
%   zFP_BinnedData  - same A/B flexibility as RawFreezingData
%   DATA            - struct with:
%         DATA.excel.Tbl          (table): SubjectID, Sex, Treatment, Session, DurationPerFrz
%         DATA.rawDeltaF_Ext      (table): SubjID, Sex, Treatment, Session, zDeltaF (if present)
%   outFile         - Excel filename for export
%
% Output:
%   - Excel file with:
%       * "PerSubject": SubjectID, Sex, Treatment, Session, Tone, PeakCorrelation, PeakLag
%       * "PerToneAvg": Treatment, Session, Tone, MeanCorrelation, SEMCorrelation, MeanLag, SEMLag, N
%   - Figure with two subplots: mean (±SEM) peak correlation and peak lag vs tone by treatment
%
% Notes:
%   - Assumes 1-Hz binned inputs (40 bins: 10 s pre + 30 s tone).
%   - Lags restricted to [-1, 3] seconds. If peak correlation is NaN, lag is set to NaN.

    % ------------ Config ------------
    sessionLabel = 'ExtD1';      % first extinction day
    numTones     = 10;
    maxLagSec    = 3;            % for xcorr; we then keep [-1,3]
    keepLagMin   = -1;            % seconds
    keepLagMax   =  3;

    % Derive available treatments from the structs:
    treatments = intersect( fieldnamesSafe(RawFreezingData), fieldnamesSafe(zFP_BinnedData) );
    if isempty(treatments)
        error('No overlapping treatments found in RawFreezingData and zFP_BinnedData.');
    end

    subjRows = {};   % Per-subject rows
    avgRows  = {};   % Per-tone averages with SEM

    % Precompute categorical tokens to match table rows reliably
    sessCat = categorical({sessionLabel});

    % ------------ Main loops ------------
    for t = 1:numel(treatments)
        trt = treatments{t};
        trtCat = categorical({trt});

        for toneIdx = 1:numTones
            toneField = ['Tone' num2str(toneIdx)];
            % ---- Fetch freezing node (either struct or numeric) ----
            if ~isfieldSafe(RawFreezingData, trt, sessionLabel, toneField)
                continue
            end
            frzNode = RawFreezingData.(trt).(sessionLabel).(toneField);
            [frzData, frzIDs] = unpackNode(frzNode, ...
                DATA.excel.Tbl.SubjectID(DATA.excel.Tbl.Session==sessCat & DATA.excel.Tbl.Treatment==trtCat));

            % ---- Fetch photometry node (either struct or numeric) ----
            if ~isfieldSafe(zFP_BinnedData, trt, sessionLabel, toneField)
                continue
            end
            fpNode = zFP_BinnedData.(trt).(sessionLabel).(toneField);
            [fpData, fpIDs] = unpackNode(fpNode, ...
                DATA.rawDeltaF_Ext.SubjID(DATA.rawDeltaF_Ext.Session==sessCat & DATA.rawDeltaF_Ext.Treatment==trtCat));

            % Sanity: both are subject×time
            if isempty(frzData) || isempty(fpData)
                continue
            end
            if size(frzData,2) ~= size(fpData,2)
                warning('Tone %d %s %s: data width mismatch (frz=%d, fp=%d). Skipping.', ...
                    toneIdx, trt, sessionLabel, size(frzData,2), size(fpData,2));
                continue
            end

            % ---- Align subjects by ID ----
            frzIDs_c = cellstr(frzIDs);    % categorical -> cellstr
            fpIDs_c  = cellstr(fpIDs);
            [commonIDs, iF, iP] = intersect(frzIDs_c, fpIDs_c, 'stable');

            if isempty(commonIDs)
                warning('Tone %d %s %s: no overlapping subjects. Skipping.', toneIdx, trt, sessionLabel);
                continue
            end

            F = frzData(iF,:);   % subj × bins (1-Hz; expect 40)
            Z = fpData(iP,:);

            % ---- Per-subject xcorrs ----
            peakCorrs = NaN(numel(commonIDs),1);
            peakLags  = NaN(numel(commonIDs),1);

            for s = 1:numel(commonIDs)
                f = F(s,:) - mean(F(s,:),'omitnan');
                z = Z(s,:) - mean(Z(s,:),'omitnan');

                [xc, lags] = xcorr(f, z, maxLagSec, 'coeff');   % lags are -3:3
                keep = (lags >= keepLagMin) & (lags <= keepLagMax);
                xc = xc(keep); lags = lags(keep);

                if isempty(xc) || all(isnan(xc))
                    peakCorr = NaN; peakLag = NaN;
                else
                    [~, k]  = max(abs(xc));   % strongest magnitude (signed value reported)
                    peakCorr = xc(k);
                    peakLag  = double(lags(k));
                    if isnan(peakCorr)
                        peakLag = NaN;        % enforce rule: NaN lag if corr is NaN
                    end
                end

                peakCorrs(s) = peakCorr;
                peakLags(s)  = peakLag;

                sexVal = lookupSex(commonIDs{s}, DATA);
                subjRows(end+1,:) = {commonIDs{s}, sexVal, trt, sessionLabel, toneIdx, peakCorr, peakLag}; %#ok<AGROW>
            end

            % ---- Per-tone averages & SEM ----
            Ncorr = sum(~isnan(peakCorrs));
            Nlag  = sum(~isnan(peakLags));
            meanCorr = mean(peakCorrs, 'omitnan');
            meanLag  = mean(peakLags,  'omitnan');
            semCorr  = nan;
            semLag   = nan;
            if Ncorr > 0
                semCorr = std(peakCorrs, 0, 'omitnan') / sqrt(Ncorr);
            end
            if Nlag > 0
                semLag = std(peakLags, 0, 'omitnan') / sqrt(Nlag);
            end

            avgRows(end+1,:) = {trt, sessionLabel, toneIdx, meanCorr, semCorr, meanLag, semLag, max(Ncorr,Nlag)}; %#ok<AGROW>
        end
    end

    % ------------ Build tables & export ------------
    Tsubj = cell2table(subjRows, ...
        'VariableNames', {'SubjectID','Sex','Treatment','Session','Tone','PeakCorrelation','PeakLag'});

    Tavg  = cell2table(avgRows, ...
        'VariableNames', {'Treatment','Session','Tone','MeanCorrelation','SEMCorrelation','MeanLag','SEMLag','N'});

    writetable(Tsubj, outFile, 'Sheet', 'PerSubject');
    writetable(Tavg,  outFile, 'Sheet', 'PerToneAvg');

    % ------------ Plot with SEM error bars ------------
    if ~isempty(Tavg)
        treatmentsU = unique(Tavg.Treatment, 'stable');
        tonesAll = unique(Tavg.Tone);

        figure('Name','XCorr Freezing vs FP — ExtD1');
        % --- Mean correlation subplot ---
        subplot(1,2,1); hold on
        for t = 1:numel(treatmentsU)
            trt = treatmentsU{t};
            m   = strcmp(Tavg.Treatment, trt);
            % Ensure tones are plotted in numeric order
            [tones, order] = sort(Tavg.Tone(m));
            mc = Tavg.MeanCorrelation(m); mc = mc(order);
            sc = Tavg.SEMCorrelation(m);  sc = sc(order);
            errorbar(tones, mc, sc, '-o', 'DisplayName', trt, 'LineWidth', 1.5);
        end
        xlim([min(tonesAll)-0.2, max(tonesAll)+0.2]);
        xlabel('Tone #'); ylabel('Mean Peak Correlation');
        title(sprintf('Freezing vs FP (xcorr) — %s', sessionLabel));
        legend('Location','best'); grid on

        % --- Mean lag subplot ---
        subplot(1,2,2); hold on
        for t = 1:numel(treatmentsU)
            trt = treatmentsU{t};
            m   = strcmp(Tavg.Treatment, trt);
            [tones, order] = sort(Tavg.Tone(m));
            ml = Tavg.MeanLag(m);  ml = ml(order);
            sl = Tavg.SEMLag(m);   sl = sl(order);
            errorbar(tones, ml, sl, '-o', 'DisplayName', trt, 'LineWidth', 1.5);
        end
        xlim([min(tonesAll)-0.2, max(tonesAll)+0.2]);
        xlabel('Tone #'); ylabel('Mean Lag (s)');
        title(sprintf('Lag at Peak Correlation — %s', sessionLabel));
        legend('Location','best'); grid on
    end
end

% ---------- Helpers ----------
function tf = isfieldSafe(S, f1, f2, f3)
    tf = isfield(S, f1) && isfield(S.(f1), f2) && isfield(S.(f1).(f2), f3);
end

function L = fieldnamesSafe(S)
    if isstruct(S)
        L = fieldnames(S);
    else
        L = {};
    end
end

function [M, ids] = unpackNode(node, fallbackIDs)
% Returns matrix M (subjects×bins) and corresponding subject ids (categorical)
% node can be a struct with .Data and .SubjID or a numeric matrix.
    if isstruct(node) && isfield(node, 'Data')
        M = node.Data;
        ids = node.SubjID;
        if iscell(ids), ids = categorical(ids); end
    else
        M = node;
        ids = fallbackIDs;  % categorical from table mask
    end
    % Ensure row count matches id count if possible
    if ~isempty(ids) && heightOrLen(ids) ~= size(M,1)
        warning('Row count (%d) does not match ID count (%d); proceeding but alignment may be off.', ...
            size(M,1), heightOrLen(ids));
    end
end

function n = heightOrLen(x)
    if istable(x)
        n = height(x);
    else
        n = numel(x);
    end
end

function sexVal = lookupSex(subjID, DATA)
% Returns a scalar string for subject sex, searching excel first then FP table.
    s = string(subjID);
    sexVal = "";
    try
        subjExcel = cellstr(DATA.excel.Tbl.SubjectID);
        m = strcmp(subjExcel, s);
        if any(m), sexVal = string(DATA.excel.Tbl.Sex(find(m,1,'first'))); end
        if sexVal == "" && ismember('Sex', DATA.rawDeltaF_Ext.Properties.VariableNames)
            subjFP = cellstr(DATA.rawDeltaF_Ext.SubjID);
            m2 = strcmp(subjFP, s);
            if any(m2), sexVal = string(DATA.rawDeltaF_Ext.Sex(find(m2,1,'first'))); end
        end
    catch
        % leave as ""
    end
end
