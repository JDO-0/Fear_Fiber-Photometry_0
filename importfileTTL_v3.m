function importfileTTL_v3(FileLocation)
%IMPORTFILE(FILETOREAD1)
%  Imports data from the specified file
%  FILETOREAD1:  file to read
%  CORRECTED VERSION - Fixes bugs that caused subject data loss

files=what(FileLocation,'.mat');
DATA.FileNames=files.mat; 
clear files

fileToRead=DATA.FileNames{1,1};
newData1 = load('-mat', fileToRead);
freq=newData1.data.streams.x90B.fs; %find frequency

%premake the tables that will hold extinction & retention data
% FIX: Use cell arrays instead of pre-allocated sizes to handle variable lengths
tempExt = table('Size', [0, 4], ...
    'VariableTypes', {'cell', 'cell', 'cell', 'cell'}, ...
    'VariableNames', {'SubjID', 'Session', 'TTLtone', 'rawDeltaF'});

tempRet = table('Size', [0, 4], ...
    'VariableTypes', {'cell', 'cell', 'cell', 'cell'}, ...
    'VariableNames', {'SubjID', 'Session', 'TTLtone', 'rawDeltaF'});

extsub=1;
retsub=1;
excludedFiles = {};
excludedReasons = {};

fprintf('\n=== Starting Import Process ===\n');
fprintf('Total files to process: %d\n\n', length(DATA.FileNames));

% Import the files
for num=1:length(DATA.FileNames)
    fileToRead=DATA.FileNames{num,1};
    fprintf('Processing file %d/%d: %s\n', num, length(DATA.FileNames), fileToRead);
    
    try
        newData1 = load('-mat', fileToRead);

        %determine which TTL pulse was used and if it was set:
        % high-> low or low-> high
        sumTTL1=sum(newData1.data.streams.Any1.data);
        sumTTL2=sum(newData1.data.streams.Any2.data);

        toneON = [];
        
        if sumTTL1 > 0 && sumTTL1 < length(newData1.data.streams.Any1.data)
            if newData1.data.streams.Any1.data(1,1)==1 %if high--> low
                temptoneTTL=find(newData1.data.streams.Any1.data~=1); %find where the TTL is on
            elseif newData1.data.streams.Any1.data(1,1)==0 %if low--> high
                temptoneTTL=find(newData1.data.streams.Any1.data~=0); %find where the TTL is on
            end
            toneON=[temptoneTTL(1,1) temptoneTTL(1,(find(diff(temptoneTTL)~=1))+1)]; %find where the start of different series are
            if toneON(1,1)==1 %this is if the file had no start TTL.... I think...
                toneON(:,1)=[];
            end

        elseif sumTTL2 > 0 && sumTTL2 < length(newData1.data.streams.Any2.data) %its the same thing if TTL is from data stream 2
            if newData1.data.streams.Any2.data(1,1)==1 %if high--> low
                temptoneTTL=find(newData1.data.streams.Any2.data~=1); %find where the TTL is on
            elseif newData1.data.streams.Any2.data(1,1)==0 %if low--> high
                temptoneTTL=find(newData1.data.streams.Any2.data~=0); %find where the TTL is on
            end
            toneON=[temptoneTTL(1,1) temptoneTTL(1,(find(diff(temptoneTTL)~=1))+1)]; %find where the start of different series are
        end
        
        % FIX 1: Check if TTL detection completely failed
        if isempty(toneON) || sum(toneON)==0
            fprintf('  WARNING: No valid TTL detected - EXCLUDING\n');
            excludedFiles{end+1} = fileToRead;
            excludedReasons{end+1} = 'No TTL detected';
            continue
        end
        
        % FIX 2: Handle unexpected TTL counts with warning but continue
        if length(toneON)~=11 && length(toneON)~=2
            fprintf('  WARNING: Unexpected TTL count (%d) - attempting to process anyway\n', length(toneON));
            % Note: Original code would call manual correction GUI here
            % For automated processing, we'll try to use what we have
        end

        %extract subject ID and Session information here...
        % FIX 3: IMPROVED LOGIC - Find underscore to determine subject ID length
        firstUnderscore = strfind(fileToRead, '_');
        
        if ~isempty(firstUnderscore)
            % Subject ID is everything before first underscore
            subjnum = fileToRead(1:firstUnderscore(1)-1);
            
            % Session starts after first underscore
            % Find second underscore (if it exists) to get clean session name
            remainingPart = fileToRead(firstUnderscore(1)+1:end);
            secondUnderscore = strfind(remainingPart, '_');
            
            if ~isempty(secondUnderscore)
                % Session is between first and second underscore
                subjday = remainingPart(1:secondUnderscore(1)-1);
            else
                % No second underscore, try to get 7 characters or until end
                if length(remainingPart) >= 7
                    subjday = remainingPart(1:7);
                else
                    subjday = remainingPart;
                end
            end
        else
            % Fallback: No underscores found, use original fixed-position logic
            % but handle variable-length subject IDs
            subjnum = fileToRead(1:6);
            subjday = fileToRead(8:14);
        end
        
        % Clean up any remaining underscores or extensions from subjday
        subjday = strrep(subjday, '_', '');
        subjday = strrep(subjday, '.mat', '');

        %based on the TTLs & file type define start and end of each recording file
        if contains('Ret',subjday,'IgnoreCase',true)==0 %for non-retention days ==Ext
            start=toneON(1,1); %this should be the start TTL (if there is no start TTL - this will be the first toneON)
            last=toneON(1,1) + round(freq*460); %extinction files are 10 repeats of 30sec tones +10sec intervals after 60 sec
        elseif contains('Ret',subjday,'IgnoreCase',true)==1 %for retention days
            start=toneON(1,1); %this should be the start TTL (if there is no start TTL - this will be the first toneON)
            last=toneON(1,1) + round(freq*160); %ret is 120sec followed by 30sec tone and 10sec interval
        end
        toneON=toneON - (toneON(1,1)-1); %b/c re-aligning data to start tone is first column, need to re-align TTL pulses to reflect this.

        %extract data
        if last > max(size(newData1.data.streams.x90B.data))
            last=max(size(newData1.data.streams.x90B.data));
            fprintf('  WARNING: Truncating recording (requested end beyond data length)\n');
        end
        
        x90=newData1.data.streams.x90B.data(:, start:last); %pull out 490 signal
        x05=newData1.data.streams.x05B.data(:, start:last); %pull out 405 signal

        %do some pre-processing on the signal...
        reg = polyfit(x05, x90, 1);  %fit the data to a first order polynomial
        a = reg(1);
        b = reg(2);
        controlFit = a.*x05 + b;

        normDat = (x90 - controlFit)./ controlFit; %this gives deltaF/F
        normDat = normDat * 100; % get %
        deltaF = detrend(normDat); %detrend: fixes drift in the mean

        %put it all into tables
        %ret & ext will need their own tables as deltaF is different size
        if contains('Ret',subjday,'IgnoreCase',true)==0 %for non-retention days ==Ext
            % FIX: Add new row instead of pre-allocated position
            newRow = table({subjnum}, {subjday}, {toneON}, {deltaF}, ...
                'VariableNames', {'SubjID', 'Session', 'TTLtone', 'rawDeltaF'});
            tempExt = [tempExt; newRow];
            fprintf('  SUCCESS: Added to extinction data (subject %s, session %s, %d TTLs, %d samples)\n', ...
                subjnum, subjday, length(toneON), length(deltaF));
            extsub=extsub+1;
        elseif contains('Ret',subjday,'IgnoreCase',true)==1 %for retention days
            % FIX: Add new row instead of pre-allocated position
            newRow = table({subjnum}, {subjday}, {toneON}, {deltaF}, ...
                'VariableNames', {'SubjID', 'Session', 'TTLtone', 'rawDeltaF'});
            tempRet = [tempRet; newRow];
            fprintf('  SUCCESS: Added to retention data (subject %s, session %s, %d TTLs, %d samples)\n', ...
                subjnum, subjday, length(toneON), length(deltaF));
            retsub=retsub+1;
        end

        clear deltaF
        
    catch err
        fprintf('  ERROR processing file: %s\n', err.message);
        excludedFiles{end+1} = fileToRead;
        excludedReasons{end+1} = err.message;
        continue
    end
end

DATA.frequency=freq;%store freq data
DATA.rawDeltaF_Ext=tempExt;
DATA.rawDeltaF_ret=tempRet; %save tables to variable DATA

% Create new variables in the base workspace from those fields.
assignin('base', 'DATA', DATA);

% FIX 4: Report summary statistics
fprintf('\n=== Import Complete ===\n');
fprintf('Total files processed: %d\n', length(DATA.FileNames));
fprintf('Successfully imported:\n');
fprintf('  Extinction records: %d\n', height(DATA.rawDeltaF_Ext));
fprintf('  Retention records: %d\n', height(DATA.rawDeltaF_ret));

% Report unique subjects
uniqueSubj_Ext = unique(DATA.rawDeltaF_Ext.SubjID);
uniqueSubj_Ret = unique(DATA.rawDeltaF_ret.SubjID);
fprintf('  Unique subjects (Extinction): %d\n', length(uniqueSubj_Ext));
fprintf('  Unique subjects (Retention): %d\n', length(uniqueSubj_Ret));

if ~isempty(excludedFiles)
    fprintf('\nExcluded files: %d\n', length(excludedFiles));
    for i = 1:length(excludedFiles)
        fprintf('  %s - Reason: %s\n', excludedFiles{i}, excludedReasons{i});
    end
    assignin('base', 'excludedFiles', excludedFiles);
    assignin('base', 'excludedReasons', excludedReasons);
else
    fprintf('\nNo files were excluded.\n');
end

fprintf('\n');

end