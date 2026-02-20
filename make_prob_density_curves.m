%% Fiber Photometry Z-Score Distribution Analysis
% This script creates:
% 1. Relative frequency histograms (AIE vs AIR side-by-side for each session)
% 2. Best-fit distribution curves (AIE vs AIR overlaid for each session)
% 3. All sessions overlaid for AIR
% 4. All sessions overlaid for AIE

%% Parameters
treatments = {'AIR', 'AIE'};
extinctionSessions = {'ExtD1', 'ExtD2', 'ExtD3', 'ExtD4', 'ExtD5'};
numTones = 10;

% Color schemes
colors_AIR = [0.2 0.4 0.8]; % Blue for AIR
colors_AIE = [0.8 0.2 0.2]; % Red for AIE
sessionColors = lines(5); % Different color for each session

%% Collect all z-score data for each treatment and session
zScoreData = struct();

for trtIdx = 1:length(treatments)
    trt = treatments{trtIdx};
    
    for sessIdx = 1:length(extinctionSessions)
        sessLabel = extinctionSessions{sessIdx};
        
        % Collect all data points across all tones
        allData = [];
        
        for toneIdx = 1:numTones
            toneLabel = ['Tone' num2str(toneIdx)];
            toneData = zFP_BinnedData.(trt).(sessLabel).(toneLabel);
            
            % Flatten to a single vector
            allData = [allData; toneData(:)];
        end
        
        % Remove NaN values
        allData = allData(~isnan(allData));
        
        % Store in structure
        zScoreData.(trt).(sessLabel) = allData;
    end
end

%% 1. Create Relative Frequency Histograms (Side-by-side bars)
% Determine global bin edges for consistency
allDataCombined = [];
for trtIdx = 1:length(treatments)
    trt = treatments{trtIdx};
    for sessIdx = 1:length(extinctionSessions)
        sessLabel = extinctionSessions{sessIdx};
        allDataCombined = [allDataCombined; zScoreData.(trt).(sessLabel)];
    end
end

% Create bin edges
numBins = 30;
binEdges = linspace(min(allDataCombined), max(allDataCombined), numBins+1);
binCenters = (binEdges(1:end-1) + binEdges(2:end)) / 2;
binWidth = binEdges(2) - binEdges(1);

% Create figure for histograms
figure('Position', [100, 100, 1600, 800]);

for sessIdx = 1:length(extinctionSessions)
    sessLabel = extinctionSessions{sessIdx};
    
    subplot(2, 3, sessIdx);
    
    % Calculate relative frequencies for both treatments
    countsAIR = histcounts(zScoreData.AIR.(sessLabel), binEdges);
    countsAIE = histcounts(zScoreData.AIE.(sessLabel), binEdges);
    
    relFreqAIR = countsAIR / sum(countsAIR);
    relFreqAIE = countsAIE / sum(countsAIE);
    
    % Create side-by-side bars
    hold on;
    bar(binCenters - binWidth/4, relFreqAIR, binWidth/2.2, ...
        'FaceColor', colors_AIR, 'EdgeColor', 'none', 'FaceAlpha', 0.7);
    bar(binCenters + binWidth/4, relFreqAIE, binWidth/2.2, ...
        'FaceColor', colors_AIE, 'EdgeColor', 'none', 'FaceAlpha', 0.7);
    hold off;
    
    % Labels and formatting
    xlabel('Z-Score', 'FontSize', 11);
    ylabel('Relative Frequency', 'FontSize', 11);
    title(sessLabel, 'FontSize', 12, 'FontWeight', 'bold');
    legend({'AIR', 'AIE'}, 'Location', 'best');
    grid on;
    box on;
end

sgtitle('Relative Frequency Histograms: Fiber Photometry Z-Scores', ...
    'FontSize', 14, 'FontWeight', 'bold');

% Save histogram figure
saveas(gcf, 'FP_RelativeFrequency_Histograms.png');
saveas(gcf, 'FP_RelativeFrequency_Histograms.fig');

%% 2. Best-Fit Distribution Curves (AIE vs AIR for each session)
figure('Position', [100, 100, 1600, 800]);

for sessIdx = 1:length(extinctionSessions)
    sessLabel = extinctionSessions{sessIdx};
    
    subplot(2, 3, sessIdx);
    
    % Fit normal distributions
    dataAIR = zScoreData.AIR.(sessLabel);
    dataAIE = zScoreData.AIE.(sessLabel);
    
    pdAIR = fitdist(dataAIR, 'Normal');
    pdAIE = fitdist(dataAIE, 'Normal');
    
    % Create x values for plotting smooth curves
    xRange = linspace(min(allDataCombined), max(allDataCombined), 200);
    
    % Plot PDFs
    hold on;
    plot(xRange, pdf(pdAIR, xRange), 'Color', colors_AIR, ...
        'LineWidth', 2.5, 'DisplayName', sprintf('AIR (μ=%.2f, σ=%.2f)', ...
        pdAIR.mu, pdAIR.sigma));
    plot(xRange, pdf(pdAIE, xRange), 'Color', colors_AIE, ...
        'LineWidth', 2.5, 'DisplayName', sprintf('AIE (μ=%.2f, σ=%.2f)', ...
        pdAIE.mu, pdAIE.sigma));
    hold off;
    
    % Labels and formatting
    xlabel('Z-Score', 'FontSize', 11);
    ylabel('Probability Density', 'FontSize', 11);
    title(sessLabel, 'FontSize', 12, 'FontWeight', 'bold');
    legend('Location', 'best', 'FontSize', 9);
    grid on;
    box on;
end

sgtitle('Best-Fit Distribution Curves: AIE vs AIR by Session', ...
    'FontSize', 14, 'FontWeight', 'bold');

% Save distribution comparison figure
saveas(gcf, 'FP_Distributions_AIE_vs_AIR_BySession.png');
saveas(gcf, 'FP_Distributions_AIE_vs_AIR_BySession.fig');

%% 3. All Sessions Overlaid - AIR Only
figure('Position', [100, 100, 900, 600]);

hold on;
for sessIdx = 1:length(extinctionSessions)
    sessLabel = extinctionSessions{sessIdx};
    
    % Fit distribution
    dataAIR = zScoreData.AIR.(sessLabel);
    pdAIR = fitdist(dataAIR, 'Normal');
    
    % Create x values
    xRange = linspace(min(allDataCombined), max(allDataCombined), 200);
    
    % Plot with session-specific color
    plot(xRange, pdf(pdAIR, xRange), 'Color', sessionColors(sessIdx, :), ...
        'LineWidth', 2.5, 'DisplayName', sprintf('%s (μ=%.2f)', ...
        sessLabel, pdAIR.mu));
end
hold off;

% Labels and formatting
xlabel('Z-Score', 'FontSize', 12);
ylabel('Probability Density', 'FontSize', 12);
title('AIR: Distribution Changes Across Extinction Sessions', ...
    'FontSize', 14, 'FontWeight', 'bold');
legend('Location', 'best', 'FontSize', 10);
grid on;
box on;

% Save AIR overlay figure
saveas(gcf, 'FP_Distributions_AIR_AllSessions.png');
saveas(gcf, 'FP_Distributions_AIR_AllSessions.fig');

%% 4. All Sessions Overlaid - AIE Only
figure('Position', [100, 100, 900, 600]);

hold on;
for sessIdx = 1:length(extinctionSessions)
    sessLabel = extinctionSessions{sessIdx};
    
    % Fit distribution
    dataAIE = zScoreData.AIE.(sessLabel);
    pdAIE = fitdist(dataAIE, 'Normal');
    
    % Create x values
    xRange = linspace(min(allDataCombined), max(allDataCombined), 200);
    
    % Plot with session-specific color
    plot(xRange, pdf(pdAIE, xRange), 'Color', sessionColors(sessIdx, :), ...
        'LineWidth', 2.5, 'DisplayName', sprintf('%s (μ=%.2f)', ...
        sessLabel, pdAIE.mu));
end
hold off;

% Labels and formatting
xlabel('Z-Score', 'FontSize', 12);
ylabel('Probability Density', 'FontSize', 12);
title('AIE: Distribution Changes Across Extinction Sessions', ...
    'FontSize', 14, 'FontWeight', 'bold');
legend('Location', 'best', 'FontSize', 10);
grid on;
box on;

% Save AIE overlay figure
saveas(gcf, 'FP_Distributions_AIE_AllSessions.png');
saveas(gcf, 'FP_Distributions_AIE_AllSessions.fig');

%% 5. Summary Statistics Table
% Create table with distribution parameters
summaryTable = table();

for trtIdx = 1:length(treatments)
    trt = treatments{trtIdx};
    
    for sessIdx = 1:length(extinctionSessions)
        sessLabel = extinctionSessions{sessIdx};
        
        data = zScoreData.(trt).(sessLabel);
        pd = fitdist(data, 'Normal');
        
        % Calculate additional statistics
        n = length(data);
        meanVal = mean(data);
        medianVal = median(data);
        stdVal = std(data);
        semVal = stdVal / sqrt(n);
        
        % Add row to table
        newRow = table({trt}, {sessLabel}, n, meanVal, medianVal, stdVal, semVal, ...
            pd.mu, pd.sigma, ...
            'VariableNames', {'Treatment', 'Session', 'N', 'Mean', 'Median', ...
            'StdDev', 'SEM', 'FitMu', 'FitSigma'});
        
        summaryTable = [summaryTable; newRow];
    end
end

% Display and save summary table
disp('=== Distribution Summary Statistics ===');
disp(summaryTable);

writetable(summaryTable, 'FP_Distribution_Statistics.xlsx');

%% 6. Optional: Test different distributions and report best fit
% You can test multiple distribution types and select the best
fprintf('\n=== Testing Alternative Distributions ===\n');

distTypes = {'Normal', 'Kernel', 'tLocationScale'};

for trtIdx = 1:length(treatments)
    trt = treatments{trtIdx};
    fprintf('\n%s Treatment:\n', trt);
    
    for sessIdx = 1:length(extinctionSessions)
        sessLabel = extinctionSessions{sessIdx};
        data = zScoreData.(trt).(sessLabel);
        
        fprintf('  %s: ', sessLabel);
        
        bestAIC = inf;
        bestDist = '';
        
        for d = 1:length(distTypes)
            try
                pd = fitdist(data, distTypes{d});
                aic = -2 * sum(log(pdf(pd, data))) + 2 * pd.NumParameters;
                
                if aic < bestAIC
                    bestAIC = aic;
                    bestDist = distTypes{d};
                end
            catch
                % Skip if distribution doesn't fit
                continue;
            end
        end
        
        fprintf('Best fit = %s (AIC = %.2f)\n', bestDist, bestAIC);
    end
end

%% Completion message
fprintf('\n=== Distribution Analysis Complete ===\n');
fprintf('Generated files:\n');
fprintf('  - FP_RelativeFrequency_Histograms.png/.fig\n');
fprintf('  - FP_Distributions_AIE_vs_AIR_BySession.png/.fig\n');
fprintf('  - FP_Distributions_AIR_AllSessions.png/.fig\n');
fprintf('  - FP_Distributions_AIE_AllSessions.png/.fig\n');
fprintf('  - FP_Distribution_Statistics.xlsx\n');