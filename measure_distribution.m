%% Extract z-score statistics for each rat per session
% This code calculates IQR, 1st/99th percentiles, and max/min values
% for z-scored photometry data

% Initialize containers for statistics
extinctionSessions = {'ExtD1', 'ExtD2', 'ExtD3', 'ExtD4', 'ExtD5'};
treatments = {'AIR', 'AIE'};

% Create table to store results
statsTable = table();

%% Process Extinction Data
fprintf('Processing Extinction Sessions...\n');

for trtIdx = 1:length(treatments)
    trt = treatments{trtIdx};
    
    for sessIdx = 1:length(extinctionSessions)
        sessLabel = extinctionSessions{sessIdx};
        
        % Get indices for current session and treatment
        matchIdx = DATA.rawDeltaF_Ext.Session == sessLabel & ...
                   DATA.rawDeltaF_Ext.Treatment == trt;
        
        % Get subject IDs
        subjIDs = DATA.rawDeltaF_Ext.SubjID(matchIdx);
        
        % Get z-scored photometry data
        zData = DATA.rawDeltaF_Ext.zDeltaF(matchIdx, :);
        
        % Convert to numeric matrix if needed
        if iscell(zData)
            zData = cell2mat(zData);
        end
        
        % Calculate statistics for each rat
        for ratIdx = 1:size(zData, 1)
            ratData = zData(ratIdx, :);
            
            % Calculate statistics
            iqr_val = iqr(ratData);
            p1 = prctile(ratData, 1);
            p99 = prctile(ratData, 99);
            max_val = max(ratData);
            min_val = min(ratData);
            range_val = max_val - min_val;
            std_val = std(ratData, 'omitnan');
            
            % Create row for this rat/session
            newRow = table({char(subjIDs(ratIdx))}, {trt}, {sessLabel}, ...
                          iqr_val, p1, p99, max_val, min_val, range_val, std_val, ...
                          'VariableNames', {'SubjectID', 'Treatment', 'Session', ...
                          'IQR', 'Percentile_1st', 'Percentile_99th', 'Max', 'Min', 'Range', 'StdDev'});
            
            % Append to results table
            statsTable = [statsTable; newRow];
        end
    end
end

%% Process Retention Data (if needed)
fprintf('Processing Retention Session...\n');

retentionSession = 'Retention';  % Label for retention session

for trtIdx = 1:length(treatments)
    trt = treatments{trtIdx};
    
    % Get indices for retention session and treatment
    matchIdx = DATA.rawDeltaF_ret.Treatment == trt;
    
    % Get subject IDs
    subjIDs = DATA.rawDeltaF_ret.SubjID(matchIdx);
    
    % Get z-scored photometry data
    zData = DATA.rawDeltaF_ret.zDeltaF(matchIdx, :);
    
    % Convert to numeric matrix if needed
    if iscell(zData)
        zData = cell2mat(zData);
    end
    
    % Calculate statistics for each rat
    for ratIdx = 1:size(zData, 1)
        ratData = zData(ratIdx, :);
        
        % Calculate statistics
        iqr_val = iqr(ratData);
        p1 = prctile(ratData, 1);
        p99 = prctile(ratData, 99);
        max_val = max(ratData);
        min_val = min(ratData);
        range_val = max_val - min_val;
        std_val = std(ratData, 'omitnan');
        
        % Create row for this rat/session
        newRow = table({char(subjIDs(ratIdx))}, {trt}, {retentionSession}, ...
                      iqr_val, p1, p99, max_val, min_val, range_val, std_val, ...
                      'VariableNames', {'SubjectID', 'Treatment', 'Session', ...
                      'IQR', 'Percentile_1st', 'Percentile_99th', 'Max', 'Min', 'Range', 'StdDev'});
        
        % Append to results table
        statsTable = [statsTable; newRow];
    end
end

%% Display summary
fprintf('\n=== Summary Statistics ===\n');
fprintf('Total records: %d\n', height(statsTable));
fprintf('Unique subjects: %d\n', length(unique(statsTable.SubjectID)));
fprintf('Sessions: %s\n', strjoin(unique(statsTable.Session), ', '));

% Display first few rows
disp('First 10 rows of statistics:');
disp(statsTable(1:min(10, height(statsTable)), :));

%% Export to Excel
outputFile = 'ZScore_Statistics_PerRat_PerSession.xlsx';
writetable(statsTable, outputFile);
fprintf('\nStatistics exported to: %s\n', outputFile);

%% Optional: Create summary statistics by treatment and session
fprintf('\n=== Group Averages by Treatment and Session ===\n');
summaryStats = grpstats(statsTable, {'Treatment', 'Session'}, ...
                        {'mean', 'std'}, 'DataVars', {'IQR', 'Percentile_1st', 'Percentile_99th', 'Max', 'Min', 'Range', 'StdDev'});
disp(summaryStats);

% Export summary statistics
writetable(summaryStats, 'ZScore_Statistics_Summary.xlsx');
fprintf('Summary statistics exported to: ZScore_Statistics_Summary.xlsx\n');