function plot_peak_lag_and_corr_summary(PeakLagData, PeakCorrData, treatments, extinctionSessions, numTones)
    % Define unique colors for each treatment
    colorMap = lines(length(treatments));  % or use custom colormap

    % Create figures for Peak Lag and Peak Correlation
    metrics = {'Lag', 'Corr'};
    yLabels = {'Peak Lag (frames)', 'Peak Correlation (r)'};
    dataStructs = {PeakLagData, PeakCorrData};

    % Initialize structure to hold all subject averages
    ExportedSubjectAverages = struct();

    for m = 1:2
        metric = metrics{m};
        dataStruct = dataStructs{m};

        figure('Name', ['Peak ' metric ' Summary'], 'Color', 'w'); hold on;

        % Create nested structure for this metric
        ExportedSubjectAverages.(metric) = struct();

        % Loop over treatments
        for trtIdx = 1:length(treatments)
            trt = treatments{trtIdx};
            color = colorMap(trtIdx, :);  % Assign color for this treatment
            trtMeans = [];
            trtSEMs = [];
            subjAvgsPerSess = {};

            % Initialize export structure for this treatment
            ExportedSubjectAverages.(metric).(trt) = struct();

            for sessIdx = 1:length(extinctionSessions)
                sessLabel = extinctionSessions{sessIdx};
                allSubjectsTones = [];

                % Concatenate across tones
                for toneIdx = 1:numTones
                    toneField = ['Tone' num2str(toneIdx)];
                    if isfield(dataStruct.(trt).(sessLabel), toneField)
                        allSubjectsTones = [allSubjectsTones, ...
                            dataStruct.(trt).(sessLabel).(toneField)];
                    end
                end

                % Average across tones per subject
                subjAvgs = mean(allSubjectsTones, 2, 'omitnan');
                subjAvgsPerSess{sessIdx} = subjAvgs;

                % Save per-subject averages for export
                ExportedSubjectAverages.(metric).(trt).(sessLabel) = subjAvgs;

                % Compute group mean and SEM
                trtMeans(sessIdx) = mean(subjAvgs, 'omitnan');
                trtSEMs(sessIdx) = std(subjAvgs, 'omitnan') / sqrt(sum(~isnan(subjAvgs)));
            end

            % Plot: Mean ± SEM
            x = 1:length(extinctionSessions);
            errorbar(x, trtMeans, trtSEMs, '-o', ...
                'Color', color, ...
                'MarkerFaceColor', color, ...
                'LineWidth', 1.5, ...
                'DisplayName', trt);

            % Overlay subject averages with matching color
            for sessIdx = 1:length(extinctionSessions)
                subjAvgs = subjAvgsPerSess{sessIdx};
                scatter(sessIdx * ones(size(subjAvgs)), subjAvgs, 36, ...
                    'MarkerFaceColor', color, ...
                    'MarkerEdgeColor', 'k', ...
                    'MarkerFaceAlpha', 0.5, ...
                    'DisplayName', '');
            end
        end

        % Formatting
        xticks(1:length(extinctionSessions));
        xticklabels(extinctionSessions);
        xlabel('Session');
        ylabel(yLabels{m});
        legend('show', 'Location', 'best');
        title(['Treatment Group Mean ± SEM - Peak ' metric]);
        grid on;
    end

    % === Export Subject Averages to .mat ===
    save('SubjectAverages.mat', 'ExportedSubjectAverages');

    % === Optional: Export to .csv format ===
    export_subject_averages_to_csv(ExportedSubjectAverages, extinctionSessions);
end