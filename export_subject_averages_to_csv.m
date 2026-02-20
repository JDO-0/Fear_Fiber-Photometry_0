function export_subject_averages_to_csv(dataStruct, extinctionSessions)
    % Export to CSV for each metric
    metrics = fieldnames(dataStruct);

    for m = 1:length(metrics)
        metric = metrics{m};
        treatments = fieldnames(dataStruct.(metric));
        T = table();

        for trtIdx = 1:length(treatments)
            trt = treatments{trtIdx};
            for sessIdx = 1:length(extinctionSessions)
                sess = extinctionSessions{sessIdx};
                if isfield(dataStruct.(metric).(trt), sess)
                    subjData = dataStruct.(metric).(trt).(sess);
                    numSubjects = length(subjData);
                    Ttemp = table( ...
                        repmat({metric}, numSubjects, 1), ...
                        repmat({trt}, numSubjects, 1), ...
                        repmat({sess}, numSubjects, 1), ...
                        subjData(:), ...
                        'VariableNames', {'Metric', 'Treatment', 'Session', 'SubjectAverage'} ...
                    );
                    T = [T; Ttemp];
                end
            end
        end

        % Write to CSV
        filename = ['SubjectAverages_' metric '.csv'];
        writetable(T, filename);
    end
end
