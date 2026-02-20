%%% This is a program written specifically to handle Kristen's data and
%%% should not be used for other purposes. I will expressly note when I
%%% begin my own code versus code that Kristen had developed herself.


%% Import data into MATLAB
foldercontainingfiles='E:\Toolkit\Imported Files\JDO PVIN FP Fear\FPmatDatafilesforAnalysis';
foldercontainingexcellfiles='E:\Toolkit\Imported Files\JDO PVIN FP Fear\FPmatDatafilesforAnalysis\FPexcell';
folderwithfxnandapp='E:\Toolkit\Imported Files\2023-06-17_16.34.53_Kristin Data Drive\FiberPhotometry_All';

addpath(foldercontainingfiles)
addpath(foldercontainingexcellfiles)
addpath(folderwithfxnandapp)

%use this custom function to import the data from those data files:
importfileTTL_v3(foldercontainingfiles)

disp('=== Subjects in DATA.rawDeltaF_Ext after import ===');
disp(unique(DATA.rawDeltaF_Ext.SubjID));
disp(['Number of subjects: ' num2str(length(unique(DATA.rawDeltaF_Ext.SubjID)))]);

%% Make SubjID and Session categorical variables
DATA.rawDeltaF_Ext.SubjID=categorical(DATA.rawDeltaF_Ext.SubjID); DATA.rawDeltaF_Ext.Session=categorical(DATA.rawDeltaF_Ext.Session);
DATA.rawDeltaF_ret.SubjID=categorical(DATA.rawDeltaF_ret.SubjID); DATA.rawDeltaF_ret.Session=categorical(DATA.rawDeltaF_ret.Session);

disp('=== Subjects in DATA.rawDeltaF_Ext after import ===');
disp(unique(DATA.rawDeltaF_Ext.SubjID));
disp(['Number of subjects: ' num2str(length(unique(DATA.rawDeltaF_Ext.SubjID)))]);

%% Import freezing data into MATLAB
% Rename the session days
DATA.rawDeltaF_Ext.Session(DATA.rawDeltaF_Ext.Session=='ExtDay1')=categorical(cellstr('ExtD1'));
DATA.rawDeltaF_Ext.Session(DATA.rawDeltaF_Ext.Session=='ExtDay2')=categorical(cellstr('ExtD2'));
DATA.rawDeltaF_Ext.Session(DATA.rawDeltaF_Ext.Session=='ExtDay3')=categorical(cellstr('ExtD3'));
DATA.rawDeltaF_Ext.Session(DATA.rawDeltaF_Ext.Session=='ExtDay4')=categorical(cellstr('ExtD4'));
DATA.rawDeltaF_Ext.Session(DATA.rawDeltaF_Ext.Session=='ExtDay5')=categorical(cellstr('ExtD5'));

%% Set row names
rownames=1:1:size(DATA.rawDeltaF_ret,1);
rownames=num2cell(rownames);

for r=1:length(rownames)
    rownames{1,r}=num2str(rownames{1,r});
end

DATA.rawDeltaF_ret.Properties.RowNames = rownames;
rownames=1:1:size(DATA.rawDeltaF_Ext,1);
rownames=num2cell(rownames);

for r=1:length(rownames)
    rownames{1,r}=num2str(rownames{1,r});
end

DATA.rawDeltaF_Ext.Properties.RowNames = rownames;

%% Import Excel file data into MATLAB
%IMPORT the file information - if there is more than one file, I combined
%them into one here
exfiles=dir(foldercontainingexcellfiles);
filenum=1;
for numfiles=1:size(exfiles,1)
    lookfor='AllData';
    exname=exfiles(numfiles).name;
    if strfind(exname,lookfor)==1
        if filenum==1 %if its the first file
            [num,txt,raw]=xlsread(exname);
            DATA.excel.raw=raw(7:size(raw,1),1:467);
            filenum=filenum+1; clear num txt raw
        elseif filenum~=1 %if it is not the first file
            [num,txt,raw]=xlsread(exname);
            DATA.excel.raw=[DATA.excel.raw ; raw(8:size(raw,1),1:467)];
            filenum=filenum+1; clear num txt raw
        end
        continue
    end
end
clear exfiles exname filenum numfiles lookfor

%turn it into a table b/c I've become table crazy...
durperdata=DATA.excel.raw(2:size(DATA.excel.raw,1),8:size(DATA.excel.raw,2));
pp=cellfun('isclass',durperdata,'char');
durperdata(pp)= mat2cell(0,[1]); %fill the empty character nums with 0
for rows=1:size(durperdata,1)
    durperdata_cell(rows,:)={durperdata(rows,:)}; %turn it into a cell array sunj num by 1
end
bestdata={DATA.excel.raw{2:size(DATA.excel.raw,1),4}; DATA.excel.raw{2:size(DATA.excel.raw,1),5}; ...
    DATA.excel.raw{2:size(DATA.excel.raw,1),6}; DATA.excel.raw{2:size(DATA.excel.raw,1),2}}';
bestdatat=[bestdata, durperdata_cell ]  ;
varnames={'SubjectID','Session',DATA.excel.raw{1,6},DATA.excel.raw{1,2}, 'DurationPerFrz'};
DATA.excel.Tbl=cell2table(bestdatat,'VariableNames',varnames);

%turn subjectID and phase/sesion into categorical data
DATA.excel.Tbl.SubjectID=categorical(DATA.excel.Tbl.SubjectID);
DATA.excel.Tbl.Session=categorical(DATA.excel.Tbl.Session);

clear dur* varnames best* pp

%% Assign Treatments
Subjects=unique(DATA.excel.Tbl.SubjectID);

TrtAIR = ["57-20" "42-20" "59-20" "245-20" "74-20" "110-19" "111-19" "115-19" "45-19" "47-19" "72-20" "108-19" "119-18" "122-18" "123-18" "126-18"];
TrtAIE = ["173-20" "51-20" "60-20" "159-20" "236-20" "241-20" "248-20"];

temp=DATA.excel.Tbl.SubjectID;
temp_ext=DATA.rawDeltaF_Ext.SubjID;
temp_ret=DATA.rawDeltaF_ret.SubjID;
for trts=1:2
    if trts==1
        for num=1:size(TrtAIR,2)
            temp(temp==TrtAIR{1,num},2)='AIR';
            temp_ext(temp_ext==TrtAIR{1,num},2)='AIR';
            temp_ret(temp_ret==TrtAIR{1,num},2)='AIR';
        end
    elseif trts==2
        for num=1:size(TrtAIE,2)
            temp(temp==TrtAIE{1,num},2)='AIE';
            temp_ext(temp_ext==TrtAIE{1,num},2)='AIE';
            temp_ret(temp_ret==TrtAIE{1,num},2)='AIE';
        end
    end

    %if ran other animals in addition to AIE/AIR that don't want to keep in
    %analysis (in excel 'temp' variable only)
    nontrt=logical( temp(:,2)~='AIR' & temp(:,2)~='AIE');
    temp(nontrt==1,2)=categorical(cellstr('toremove'));

end

% Display subjects after treatment assignment
disp('=== Subjects after treatment assignment ===');
disp(unique(DATA.excel.Tbl.SubjectID));

%add to table, turninto categorical variable and rename heading
Treatment=cellstr(temp(:,2));
DATA.excel.Tbl=[Treatment DATA.excel.Tbl];
DATA.excel.Tbl.Var1=categorical(DATA.excel.Tbl.Var1);
DATA.excel.Tbl.Properties.VariableNames{'Var1'}='Treatment';
%delete rows that are not in analysis
DATA.excel.Tbl(DATA.excel.Tbl.Treatment=='toremove',:)=[];

% Display subjects after treatment assignment
disp('=== Subjects after first removal treatment assignment ===');
disp(unique(DATA.excel.Tbl.SubjectID));

%more table stuff
Treatment_Ext=cellstr(temp_ext(:,2));
DATA.rawDeltaF_Ext=[Treatment_Ext DATA.rawDeltaF_Ext];
DATA.rawDeltaF_Ext.Var1=categorical(DATA.rawDeltaF_Ext.Var1);
DATA.rawDeltaF_Ext.Properties.VariableNames{'Var1'}='Treatment';

%even more table stuff
Treatment_ret=cellstr(temp_ret(:,2));
DATA.rawDeltaF_ret=[Treatment_ret DATA.rawDeltaF_ret];
DATA.rawDeltaF_ret.Var1=categorical(DATA.rawDeltaF_ret.Var1);
DATA.rawDeltaF_ret.Properties.VariableNames{'Var1'}='Treatment';

%also save this stuff
DATA.treatmentlist.AIE=TrtAIE;
DATA.treatmentlist.AIR=TrtAIR;


clear temp* Treatment*  trts*

Subjects=unique(DATA.excel.Tbl.SubjectID);

FEMALE = ["74-20" "110-19" "111-19" "115-19" "57-20" "173-20" "123-18" "126-18"];
MALE = ["45-19" "47-19" "72-20" "108-19" "42-20" "59-20" "245-20" "51-20" "60-20" "159-20" "236-20" "241-20" "248-20" "119-18" "122-18"];

temp=DATA.excel.Tbl.SubjectID;
temp_ext=DATA.rawDeltaF_Ext.SubjID;
temp_ret=DATA.rawDeltaF_ret.SubjID;
for trts=1:2
    if trts==1
        for num=1:size(FEMALE,2)
            temp(temp==FEMALE{1,num},2)='FEMALE';
            temp_ext(temp_ext==FEMALE{1,num},2)='FEMALE';
            temp_ret(temp_ret==FEMALE{1,num},2)='FEMALE';
        end
    elseif trts==2
        for num=1:size(MALE,2)
            temp(temp==MALE{1,num},2)='MALE';
            temp_ext(temp_ext==MALE{1,num},2)='MALE';
            temp_ret(temp_ret==MALE{1,num},2)='MALE';
        end
    end

    %if ran other animals in addition to FEMALE/MALE that don't want to keep in
    %analysis (in excel 'temp' variable only)
    nontrt=logical( temp(:,2)~='FEMALE' & temp(:,2)~='MALE');
    temp(nontrt==1,2)=categorical(cellstr('toremove'));

end

%add to table, turninto categorical variable and rename heading
Treatment=cellstr(temp(:,2));
DATA.excel.Tbl=[Treatment DATA.excel.Tbl];
DATA.excel.Tbl.Var1=categorical(DATA.excel.Tbl.Var1);
DATA.excel.Tbl.Properties.VariableNames{'Var1'}='Sex';
%delete rows that are not in analysis
DATA.excel.Tbl(DATA.excel.Tbl.Sex=='toremove',:)=[];

% Display subjects after sex assignment
disp('=== Subjects after sex assignment ===');
disp(unique(DATA.excel.Tbl.SubjectID));

%more table stuff
Treatment_Ext=cellstr(temp_ext(:,2));
DATA.rawDeltaF_Ext=[Treatment_Ext DATA.rawDeltaF_Ext];
DATA.rawDeltaF_Ext.Var1=categorical(DATA.rawDeltaF_Ext.Var1);
DATA.rawDeltaF_Ext.Properties.VariableNames{'Var1'}='Sex';

%even more table stuff
Treatment_ret=cellstr(temp_ret(:,2));
DATA.rawDeltaF_ret=[Treatment_ret DATA.rawDeltaF_ret];
DATA.rawDeltaF_ret.Var1=categorical(DATA.rawDeltaF_ret.Var1);
DATA.rawDeltaF_ret.Properties.VariableNames{'Var1'}='Sex';

clear temp* Treatment*  trts*

% %% LEGACY ANALYSIS REPLICATION - SUBJECT REMOVAL
% % This code removes specific subjects to replicate a legacy analysis
% % Add this section AFTER treatment and sex assignments but BEFORE z-scoring
% 
% %% ========================================================================
% %% TEMPORARY: Remove subjects for legacy analysis replication
% %% ========================================================================
% 
% % List of subjects to REMOVE for legacy replication
% % 57-20 and 173-20 are removed because they were the only remaining
% % females.
% SubjectsToRemove = ["74-20" "110-19" "111-19" "115-19" "123-18" "126-18" ...
%                     "45-19" "47-19" "72-20" "108-19" "119-18" "122-18" ...
%                     "57-20" "173-20"];
% 
% disp('=================================================================');
% disp('WARNING: LEGACY ANALYSIS MODE - REMOVING SUBJECTS');
% disp('=================================================================');
% disp('Subjects being removed:');
% disp(SubjectsToRemove');
% 
% % Display subject counts BEFORE removal
% disp(' ');
% disp('=== BEFORE REMOVAL ===');
% disp(['Total subjects in Excel table: ' num2str(length(unique(DATA.excel.Tbl.SubjectID)))]);
% disp(['Total subjects in Extinction photometry: ' num2str(length(unique(DATA.rawDeltaF_Ext.SubjID)))]);
% disp(['Total subjects in Retention photometry: ' num2str(length(unique(DATA.rawDeltaF_ret.SubjID)))]);
% 
% % Count by treatment
% AIR_before = sum(DATA.excel.Tbl.Treatment == 'AIR' & ismember(DATA.excel.Tbl.SubjectID, unique(DATA.excel.Tbl.SubjectID)));
% AIE_before = sum(DATA.excel.Tbl.Treatment == 'AIE' & ismember(DATA.excel.Tbl.SubjectID, unique(DATA.excel.Tbl.SubjectID)));
% disp(['AIR subjects: ' num2str(length(unique(DATA.excel.Tbl.SubjectID(DATA.excel.Tbl.Treatment == 'AIR'))))]);
% disp(['AIE subjects: ' num2str(length(unique(DATA.excel.Tbl.SubjectID(DATA.excel.Tbl.Treatment == 'AIE'))))]);
% 
% % Analyze which treatment groups are affected
% AIR_removed = intersect(SubjectsToRemove, DATA.treatmentlist.AIR);
% AIE_removed = intersect(SubjectsToRemove, DATA.treatmentlist.AIE);
% 
% disp(' ');
% disp('Breakdown by treatment:');
% disp(['AIR subjects to remove: ' num2str(length(AIR_removed)) ' - ' strjoin(AIR_removed, ', ')]);
% disp(['AIE subjects to remove: ' num2str(length(AIE_removed)) ' - ' strjoin(AIE_removed, ', ')]);
% 
% % Remove from Excel/Freezing table
% removeIdx_Excel = ismember(DATA.excel.Tbl.SubjectID, SubjectsToRemove);
% DATA.excel.Tbl(removeIdx_Excel, :) = [];
% 
% % Remove from Extinction photometry table
% removeIdx_Ext = ismember(DATA.rawDeltaF_Ext.SubjID, SubjectsToRemove);
% DATA.rawDeltaF_Ext(removeIdx_Ext, :) = [];
% 
% % Remove from Retention photometry table
% removeIdx_ret = ismember(DATA.rawDeltaF_ret.SubjID, SubjectsToRemove);
% DATA.rawDeltaF_ret(removeIdx_ret, :) = [];
% 
% % Display subject counts AFTER removal
% disp(' ');
% disp('=== AFTER REMOVAL ===');
% disp(['Total subjects in Excel table: ' num2str(length(unique(DATA.excel.Tbl.SubjectID)))]);
% disp(['Total subjects in Extinction photometry: ' num2str(length(unique(DATA.rawDeltaF_Ext.SubjID)))]);
% disp(['Total subjects in Retention photometry: ' num2str(length(unique(DATA.rawDeltaF_ret.SubjID)))]);
% 
% disp(['AIR subjects: ' num2str(length(unique(DATA.excel.Tbl.SubjectID(DATA.excel.Tbl.Treatment == 'AIR'))))]);
% disp(['AIE subjects: ' num2str(length(unique(DATA.excel.Tbl.SubjectID(DATA.excel.Tbl.Treatment == 'AIE'))))]);
% 
% % List remaining subjects
% disp(' ');
% disp('Remaining subjects in analysis:');
% disp('AIR:');
% disp(unique(DATA.excel.Tbl.SubjectID(DATA.excel.Tbl.Treatment == 'AIR')));
% disp('AIE:');
% disp(unique(DATA.excel.Tbl.SubjectID(DATA.excel.Tbl.Treatment == 'AIE')));
% 
% disp('=================================================================');
% disp('SUBJECT REMOVAL COMPLETE - PROCEED WITH LEGACY ANALYSIS');
% disp('=================================================================');
% disp(' ');
% 
% % Clean up temporary variables
% clear SubjectsToRemove removeIdx_Excel removeIdx_Ext removeIdx_ret
% clear AIR_before AIE_before AIR_removed AIE_removed
% 
% %% ========================================================================
% %% END OF LEGACY ANALYSIS SUBJECT REMOVAL
% %% ========================================================================

%% Z-score the data.
%% Kristin used all of the data for the Z-score (not a single animal).

% FIX: Convert cell arrays to matrices for z-scoring
% First, we need to handle variable-length recordings by padding or truncating

% Determine the expected lengths
expectedExtLength = round(DATA.frequency * 460) + 1;
expectedRetLength = round(DATA.frequency * 160) + 1;

% Convert extinction data from cell to matrix (pad/truncate as needed)
numExtRows = height(DATA.rawDeltaF_Ext);
tempExtMatrix = NaN(numExtRows, expectedExtLength);

for row = 1:numExtRows
    rawData = DATA.rawDeltaF_Ext.rawDeltaF{row};
    actualLength = length(rawData);
    
    if actualLength >= expectedExtLength
        % Truncate if too long
        tempExtMatrix(row, :) = rawData(1:expectedExtLength);
    else
        % Pad with NaN if too short
        tempExtMatrix(row, 1:actualLength) = rawData;
        % remaining values stay as NaN
    end
end

% Convert retention data from cell to matrix
numRetRows = height(DATA.rawDeltaF_ret);
tempRetMatrix = NaN(numRetRows, expectedRetLength);

for row = 1:numRetRows
    rawData = DATA.rawDeltaF_ret.rawDeltaF{row};
    actualLength = length(rawData);
    
    if actualLength >= expectedRetLength
        % Truncate if too long
        tempRetMatrix(row, :) = rawData(1:expectedRetLength);
    else
        % Pad with NaN if too short
        tempRetMatrix(row, 1:actualLength) = rawData;
        % remaining values stay as NaN
    end
end

% Now calculate z-score using the baseline period (as in original code)
tempExt = tempExtMatrix(:, round(DATA.frequency*60):end);
tempret = tempRetMatrix(:, round(DATA.frequency*120):end);

% Calculate mean and std (using nanmean/nanstd to handle NaN values)
tempsamplemeanExt = nanmean(nanmean(tempExt, 2), 1); %mean first over time, then over subjects
tempsamplemeanret = nanmean(nanmean(tempret, 2), 1);
samplemean = mean([tempsamplemeanret tempsamplemeanExt]); %take the mean of the two

tempsampleSTDEVext = nanmean(nanstd(tempExt, [], 2), 1); %stdev over time then mean that btwn subj
tempsampleSTDEVret = nanmean(nanstd(tempret, [], 2), 1);
sampleSTDEV = mean([tempsampleSTDEVret tempsampleSTDEVext]); %find the mean stdev
clear tempExt tempret tempsamplemeanExt tempsamplemeanret tempsampleSTDEVext tempsampleSTDEVret

% Calculate the Z score and then save back into the table under zDeltaF
% For extinction data
zDeltaF_Ext = cell(numExtRows, 1);
for row = 1:numExtRows
    rawData = DATA.rawDeltaF_Ext.rawDeltaF{row};
    zScored = (rawData - samplemean) ./ sampleSTDEV;
    zDeltaF_Ext{row} = zScored;
end
DATA.rawDeltaF_Ext.zDeltaF = zDeltaF_Ext;

% For retention data
zDeltaF_Ret = cell(numRetRows, 1);
for row = 1:numRetRows
    rawData = DATA.rawDeltaF_ret.rawDeltaF{row};
    zScored = (rawData - samplemean) ./ sampleSTDEV;
    zDeltaF_Ret{row} = zScored;
end
DATA.rawDeltaF_ret.zDeltaF = zDeltaF_Ret;

clear zDeltaF_Ext zDeltaF_Ret samplemean sampleSTDEV

% Make some plots to see how Z-score compares to non-Z-scored:
% *note: if it changes significantly then its not a good baseline choice
figure
subplot(1,2,1)
hold on

% Create time vectors that match data length
timeExt = linspace(0, 460, size(tempExtMatrix, 2));
timeRet = linspace(0, 160, size(tempRetMatrix, 2));

% Convert cell arrays to matrices for plotting (use the matrices we created)
plot(timeExt, nanmean(tempExtMatrix, 1), 'k')

% For z-scored data, need to convert cells to matrix
zExtMatrix = NaN(numExtRows, expectedExtLength);
for row = 1:numExtRows
    zData = DATA.rawDeltaF_Ext.zDeltaF{row};
    actualLength = length(zData);
    if actualLength >= expectedExtLength
        zExtMatrix(row, :) = zData(1:expectedExtLength);
    else
        zExtMatrix(row, 1:actualLength) = zData;
    end
end
plot(timeExt, nanmean(zExtMatrix, 1), 'b')

title('Raw vs. z-score DeltaF/F Extinction')
ylabel('deltaF/F')
xlabel('time (s)')

subplot(1,2,2)
hold on

plot(timeRet, nanmean(tempRetMatrix, 1), 'k')

% For z-scored retention data
zRetMatrix = NaN(numRetRows, expectedRetLength);
for row = 1:numRetRows
    zData = DATA.rawDeltaF_ret.zDeltaF{row};
    actualLength = length(zData);
    if actualLength >= expectedRetLength
        zRetMatrix(row, :) = zData(1:expectedRetLength);
    else
        zRetMatrix(row, 1:actualLength) = zData;
    end
end
plot(timeRet, nanmean(zRetMatrix, 1), 'b')

title('Raw vs. z-score DeltaF/F Retention')
ylabel('deltaF/F')
xlabel('time (s)')
legend({'raw', 'z-score'})

% Clean up temporary variables (keep matrices for plotting)
clear zExtMatrix zRetMatrix numExtRows numRetRows expectedExtLength expectedRetLength

%%% THIS IS WHERE THE CODE I WROTE BEGINS %%%

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%% SEX FILTER CONTROL - CHANGE THIS VARIABLE TO FILTER BY SEX %%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Options: 'All', 'MALE', 'FEMALE'
SEX_FILTER = 'MALE';  % <<< CHANGE THIS VARIABLE TO FILTER DATA BY SEX
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% Display current filter setting
disp('===========================================');
disp(['SEX FILTER ACTIVE: ' SEX_FILTER]);
disp('===========================================');

% Apply sex filter to all data tables
if ~strcmp(SEX_FILTER, 'All')
    % Filter excel table
    DATA.excel.Tbl = DATA.excel.Tbl(DATA.excel.Tbl.Sex == SEX_FILTER, :);
    
    % Filter extinction photometry data
    DATA.rawDeltaF_Ext = DATA.rawDeltaF_Ext(DATA.rawDeltaF_Ext.Sex == SEX_FILTER, :);
    
    % Filter retention photometry data
    DATA.rawDeltaF_ret = DATA.rawDeltaF_ret(DATA.rawDeltaF_ret.Sex == SEX_FILTER, :);
    
    disp(['Filtered to ' SEX_FILTER ' subjects only']);
    disp(['Remaining subjects in excel table: ' num2str(length(unique(DATA.excel.Tbl.SubjectID)))]);
    disp(['Remaining subjects in extinction data: ' num2str(length(unique(DATA.rawDeltaF_Ext.SubjID)))]);
    disp(['Remaining subjects in retention data: ' num2str(length(unique(DATA.rawDeltaF_ret.SubjID)))]);
else
    disp('No sex filtering applied - analyzing all subjects');
    disp(['Total subjects in excel table: ' num2str(length(unique(DATA.excel.Tbl.SubjectID)))]);
    disp(['Total subjects in extinction data: ' num2str(length(unique(DATA.rawDeltaF_Ext.SubjID)))]);
    disp(['Total subjects in retention data: ' num2str(length(unique(DATA.rawDeltaF_ret.SubjID)))]);
end
disp('===========================================');

%Generate 1-second bins of fiber photometry z-scores by animal

% Parameters
samplingRate = 1017.3;
samplesPerSecond = round(samplingRate);  % Samples per second
toneDuration = 30;    % Tone duration in seconds
preToneDuration = 10; % Duration before tone in seconds
interToneGap = 10;    % Gap between tones in seconds
numTones = 10;        % Number of tones per extinction session
extinctionSessions = {'ExtD1', 'ExtD2', 'ExtD3', 'ExtD4', 'ExtD5'};
treatments = {'AIR', 'AIE'};

% Container to hold binned photometry data
zFP_BinnedData = struct();

% Determine expected length for extinction recordings
expectedExtLength = round(DATA.frequency * 460) + 1;

for trtIdx = 1:length(treatments)
    trt = treatments{trtIdx};
    
    for sessIdx = 1:length(extinctionSessions)
        sessLabel = extinctionSessions{sessIdx};
        
        % Get indices for current session and treatment
        matchIdx = DATA.rawDeltaF_Ext.Session == sessLabel & DATA.rawDeltaF_Ext.Treatment == trt;
        
        % Get the subject IDs
        subjIDs = DATA.rawDeltaF_Ext.SubjID(matchIdx);
        
        % Get the full photometry cell array
        fullFPCell = DATA.rawDeltaF_Ext.zDeltaF(matchIdx, :);
        
        % Convert cell array to matrix with padding/truncation
        numSubjects = length(fullFPCell);
        fullFPMatrix = NaN(numSubjects, expectedExtLength);
        
        for subjIdx = 1:numSubjects
            zData = fullFPCell{subjIdx};
            actualLength = length(zData);
            
            if actualLength >= expectedExtLength
                % Truncate if too long
                fullFPMatrix(subjIdx, :) = zData(1:expectedExtLength);
            else
                % Pad with NaN if too short
                fullFPMatrix(subjIdx, 1:actualLength) = zData;
            end
        end
        
        % Loop over tones
        toneStart = 60 * samplesPerSecond; % Convert to sample index
        for toneIdx = 1:numTones
            % Compute pre-tone start and tone end
            preToneStart = toneStart - preToneDuration * samplesPerSecond;
            toneEnd = toneStart + toneDuration * samplesPerSecond - 1;

            % Check bounds
            if preToneStart < 1
                fprintf('Skipping Tone %d for %s %s: preToneStart < 1 (%d samples)\n', ...
                    toneIdx, trt, sessLabel, preToneStart);
                toneStart = toneEnd + (interToneGap * samplesPerSecond) + 1;
                continue
            end
            
            if toneEnd > size(fullFPMatrix, 2)
                fprintf('Skipping Tone %d for %s %s: toneEnd exceeds data length (%d > %d)\n', ...
                    toneIdx, trt, sessLabel, toneEnd, size(fullFPMatrix, 2));
                toneStart = toneEnd + (interToneGap * samplesPerSecond) + 1;
                continue
            end
            
            % Extract full segment (10s pre + 30s tone)
            segmentData = fullFPMatrix(:, preToneStart:toneEnd);
            
            % Bin into 1-second intervals
            totalDuration = preToneDuration + toneDuration; % 40 seconds
            numBins = totalDuration;
            binnedData = NaN(size(segmentData, 1), numBins);
            
            for binIdx = 1:numBins
                binStart = (binIdx - 1) * samplesPerSecond + 1;
                binEnd = binStart + samplesPerSecond - 1;
                
                % Make sure we don't exceed segment bounds
                if binEnd > size(segmentData, 2)
                    binEnd = size(segmentData, 2);
                end
                
                binnedData(:, binIdx) = nanmean(segmentData(:, binStart:binEnd), 2);
            end
            
            % Store in structured format
            zFP_BinnedData.(trt).(sessLabel).(['Tone' num2str(toneIdx)]) = binnedData;
            
            % Move to next tone
            toneStart = toneEnd + (interToneGap * samplesPerSecond) + 1;
        end
    end
end

%%% Code to create 1-sec bins of freezing data (during 30 s tones and 10 s pretone).

% Parameters
preToneDuration = 10; % Duration before tone in seconds
toneDuration = 30;   % Duration of tone in seconds
interToneGap = 10;   % Gap between tones
numTones = 10;       % Number of tones per extinction session
extinctionSessions = {'ExtD1', 'ExtD2', 'ExtD3', 'ExtD4', 'ExtD5'};
treatments = {'AIR', 'AIE'};

% Container to hold binned freezing data
RawFreezingData = struct();

for trtIdx = 1:length(treatments)
    trt = treatments{trtIdx};
    
    for sessIdx = 1:length(extinctionSessions)
        sessLabel = extinctionSessions{sessIdx};
        
        % Get indices for current session and treatment
        matchIdx = DATA.excel.Tbl.Session == sessLabel & DATA.excel.Tbl.Treatment == trt;
        
        % Get the subject IDs
        subjIDs = DATA.excel.Tbl.SubjectID(matchIdx);
        disp(['Subjects included in photometry for ' trt ' ' sessLabel ':']);
        disp(unique(subjIDs));

        
        % Get the full freezing matrix for those subjects
        fullFrzMatrix = DATA.excel.Tbl.DurationPerFrz(matchIdx, :);
        
        % Convert to numeric matrix if it's in cell format
        if iscell(fullFrzMatrix)
            fullFrzMatrix = cell2mat(fullFrzMatrix);
        end
        
        % Loop over tones
        toneStart = 60; % Starting time (adjust as needed)
        for toneIdx = 1:numTones
			preToneStart = toneStart - preToneDuration;
            toneEnd = toneStart + toneDuration - 1;
            toneData = fullFrzMatrix(:, preToneStart:toneEnd); % Get unaveraged data

            % Ensure indices are within bounds
            if preToneStart < 1
                warning('Skipping Tone %d for %s %s due to insufficient pre-tone data.', ...
                        toneIdx, trt, sessLabel);
                toneStart = toneEnd + interToneGap + 1;
                continue
            end

            % Store in structured format
            RawFreezingData.(trt).(sessLabel).(['Tone' num2str(toneIdx)]) = toneData;
            
            % Update start time for next tone
            toneStart = toneEnd + interToneGap + 1;
        end
        disp(['Subjects included in freezing for ' trt ' ' sessLabel ':']);
        disp(unique(subjIDs));
    end
end

%% clear toneDuration interToneGap numTones extinctionSessions treatments trt sessLabel matchIdx subjIDs fullFrzMatrix toneStart toneEnd toneData

%%% Export binned fiber photometry data
% Initialize a cell array to collect rows for export
numTimePoints = 40; %Number of seconds recorded
timePointHeaders = arrayfun(@(x) sprintf('T%d', x), 1:numTimePoints, 'UniformOutput', false);
headers = [{'Treatment', 'Session', 'SubjectID', 'Tone'}, timePointHeaders];
exportData = {};  % Start with empty, we'll add headers after

% Loop through structured data
for trtIdx = 1:length(treatments)
    trt = treatments{trtIdx};

    for sessIdx = 1:length(extinctionSessions)
        sessLabel = extinctionSessions{sessIdx};
        
        % Get subject data for this treatment and session
        matchIdx = DATA.excel.Tbl.Session == sessLabel & DATA.excel.Tbl.Treatment == trt;
        subjIDs = DATA.excel.Tbl.SubjectID(matchIdx);
        
        for toneIdx = 1:numTones
            toneLabel = ['Tone' num2str(toneIdx)];
            
            % Check if this tone exists in the data structure
            if ~isfield(zFP_BinnedData.(trt).(sessLabel), toneLabel)
                continue;
            end
            
            toneMatrix = zFP_BinnedData.(trt).(sessLabel).(toneLabel);
            
            for subjIdx = 1:size(toneMatrix, 1)
                row = [{trt, sessLabel, subjIDs(subjIdx), toneLabel}, num2cell(toneMatrix(subjIdx, :))];
                exportData(end+1, :) = row;  % Append to exportData
            end
        end
    end
end

% Export to Excel with sex filter in filename
if strcmp(SEX_FILTER, 'All')
    photometryFilename = 'Photometry_BinnedData.xlsx';
else
    photometryFilename = ['Photometry_BinnedData_' SEX_FILTER '.xlsx'];
end

T = cell2table(exportData, 'VariableNames', headers);
writetable(T, photometryFilename);
disp(['Photometry data exported to: ' photometryFilename]);

%% clear samplingRate samplesPerSecond toneDuration preToneDuration interToneGap numTones extinctionSessions treatments trt sessLabel matchIdx subjIDs fullFPMatrix toneStart preToneStart toneEnd segmentData totalDuration numBins binStart binEnd binnedData

%% Export binned freezing data
% Initialize headers
numTimePoints = toneDuration + preToneDuration;
timePointHeaders = arrayfun(@(x) sprintf('T%d', x), 1:numTimePoints, 'UniformOutput', false);
headers = [{'Treatment', 'Session', 'SubjectID', 'Tone'}, timePointHeaders];
exportData = {};  % Start with empty, we'll add headers after

for trtIdx = 1:length(treatments)
    trt = treatments{trtIdx};

    for sessIdx = 1:length(extinctionSessions)
        sessLabel = extinctionSessions{sessIdx};
        
        % Get subject data for this treatment and session
        matchIdx = DATA.excel.Tbl.Session == sessLabel & DATA.excel.Tbl.Treatment == trt;
        subjIDs = DATA.excel.Tbl.SubjectID(matchIdx);
        
        for toneIdx = 1:numTones
            toneLabel = ['Tone' num2str(toneIdx)];
            
            % Check if this tone exists in the data structure
            if ~isfield(RawFreezingData.(trt).(sessLabel), toneLabel)
                continue;
            end
            
            toneMatrix = RawFreezingData.(trt).(sessLabel).(toneLabel);
            
            for subjIdx = 1:size(toneMatrix, 1)
                row = [{trt, sessLabel, subjIDs(subjIdx), toneLabel}, num2cell(toneMatrix(subjIdx, :))];
                exportData(end+1, :) = row;  % Append to exportData
            end
        end
    end
end

% Convert to table and export to Excel with sex filter in filename
if strcmp(SEX_FILTER, 'All')
    freezingFilename = 'FreezingDataExport_Flattened.xlsx';
else
    freezingFilename = ['FreezingDataExport_Flattened_' SEX_FILTER '.xlsx'];
end

T = cell2table(exportData, 'VariableNames', headers);
writetable(T, freezingFilename);
disp(['Freezing data exported to: ' freezingFilename]);


%% Generate heatmap of the z-scored data by treatment group and session --- Optional
%% Create heatmaps for z-scored photometry data
% This script generates 10 heatmaps (2 treatments x 5 sessions)
% Each heatmap shows all 10 tones with time on x-axis and trials on y-axis

% Parameters
treatments = {'AIR', 'AIE'};
extinctionSessions = {'ExtD1', 'ExtD2', 'ExtD3', 'ExtD4', 'ExtD5'};
numTones = 10;
timePoints = 40; % 10 sec pre-tone + 30 sec tone
toneOnset = 10; % Tone starts at second 10

% Create figure with subplots
figure('Position', [100, 100, 1600, 1000]);

plotIdx = 1;
for trtIdx = 1:length(treatments)
    trt = treatments{trtIdx};
    
    for sessIdx = 1:length(extinctionSessions)
        sessLabel = extinctionSessions{sessIdx};
        
        % Collect all tone data for this treatment/session combination
        allTonesData = [];
        
        for toneIdx = 1:numTones
            toneLabel = ['Tone' num2str(toneIdx)];
            
            % Check if this tone exists in the data structure
            if ~isfield(zFP_BinnedData.(trt).(sessLabel), toneLabel)
                continue;
            end
            
            % Get data for this tone (subjects x timepoints)
            toneData = zFP_BinnedData.(trt).(sessLabel).(toneLabel);
            
            % Append to combined matrix
            allTonesData = [allTonesData; toneData];
        end
        
        % Skip if no data for this treatment/session combination
        if isempty(allTonesData)
            continue;
        end
        
        % Create subplot
        subplot(2, 5, plotIdx);
        
        % Create heatmap
        imagesc(1:timePoints, 1:size(allTonesData, 1), allTonesData);
        
        % Customize colormap and colorbar
        colormap(jet);
        c = colorbar;
        c.Label.String = 'Z-score';
        
        % Set color limits for consistency across plots
        clim([-2 4]); % Adjust these values based on your data range
        
        % Add vertical line at tone onset
        hold on;
        plot([toneOnset toneOnset], ylim, 'w--', 'LineWidth', 2);
        hold off;
        
        % Labels and title
        xlabel('Time (seconds)');
        ylabel('Trial (Subject x Tone)');
        title(sprintf('%s - %s', trt, sessLabel));
        
        % X-axis: show time relative to tone onset
        xticks([1, 10, 20, 30, 40]);
        xticklabels({'-10', '0', '10', '20', '30'});
        
        % Add tone number markers on y-axis
        numSubjects = size(toneData, 1);
        yticks(numSubjects/2:numSubjects:size(allTonesData, 1));
        yticklabels(1:numTones);
        
        % Add grid lines to separate tones
        ax = gca;
        ax.YGrid = 'on';
        ax.GridLineStyle = '-';
        ax.GridColor = 'w';
        ax.GridAlpha = 0.5;
        set(ax, 'YTick', 0.5:numSubjects:size(allTonesData, 1)+0.5);
        
        plotIdx = plotIdx + 1;
    end
end

% Add overall title with sex filter information
if strcmp(SEX_FILTER, 'All')
    titleStr = 'Fiber Photometry Z-Scores Across Extinction Training (All Subjects)';
    figFilename = 'FP_Heatmaps_AllSessions';
else
    titleStr = sprintf('Fiber Photometry Z-Scores Across Extinction Training (%s Only)', SEX_FILTER);
    figFilename = ['FP_Heatmaps_AllSessions_' SEX_FILTER];
end

sgtitle(titleStr, 'FontSize', 14, 'FontWeight', 'bold');

% Save figure
saveas(gcf, [figFilename '.png']);
saveas(gcf, [figFilename '.fig']);
disp(['Heatmap overview saved as: ' figFilename]);

%% Optional: Create individual high-resolution figures for each session
for trtIdx = 1:length(treatments)
    trt = treatments{trtIdx};
    
    for sessIdx = 1:length(extinctionSessions)
        sessLabel = extinctionSessions{sessIdx};
        
        % Collect all tone data
        allTonesData = [];
        subjectLabels = {};
        
        for toneIdx = 1:numTones
            toneLabel = ['Tone' num2str(toneIdx)];
            
            % Check if this tone exists
            if ~isfield(zFP_BinnedData.(trt).(sessLabel), toneLabel)
                continue;
            end
            
            toneData = zFP_BinnedData.(trt).(sessLabel).(toneLabel);
            allTonesData = [allTonesData; toneData];
            
            % Get subject IDs for labeling
            matchIdx = DATA.rawDeltaF_Ext.Session == sessLabel & ...
                       DATA.rawDeltaF_Ext.Treatment == trt;
            subjIDs = DATA.rawDeltaF_Ext.SubjID(matchIdx);
            
            for s = 1:length(subjIDs)
                subjectLabels{end+1} = sprintf('T%d-%s', toneIdx, char(subjIDs(s)));
            end
        end
        
        % Skip if no data
        if isempty(allTonesData)
            continue;
        end
        
        % Create individual figure
        figure('Position', [100, 100, 1200, 800]);
        
        imagesc(1:timePoints, 1:size(allTonesData, 1), allTonesData);
        colormap(jet);
        c = colorbar;
        c.Label.String = 'Z-score';
        c.Label.FontSize = 12;
        clim([-2 4]);
        
        % Add tone onset line
        hold on;
        plot([toneOnset toneOnset], ylim, 'w--', 'LineWidth', 2);
        
        % Add tone boundary lines
        numSubjects = size(toneData, 1);
        for t = 1:numTones-1
            plot(xlim, [t*numSubjects t*numSubjects]+0.5, 'w-', 'LineWidth', 1.5);
        end
        hold off;
        
        % Labels
        xlabel('Time relative to tone onset (seconds)', 'FontSize', 12);
        ylabel('Trial (Subject x Tone)', 'FontSize', 12);
        
        if strcmp(SEX_FILTER, 'All')
            titleStr = sprintf('Fiber Photometry Z-Scores: %s - %s', trt, sessLabel);
        else
            titleStr = sprintf('Fiber Photometry Z-Scores: %s - %s (%s Only)', trt, sessLabel, SEX_FILTER);
        end
        title(titleStr, 'FontSize', 14, 'FontWeight', 'bold');
        
        % X-axis
        xticks([1, 10, 20, 30, 40]);
        xticklabels({'-10', '0', '10', '20', '30'});
        
        % Y-axis with tone markers
        yticks(numSubjects/2:numSubjects:size(allTonesData, 1));
        yticklabels(arrayfun(@(x) sprintf('Tone %d', x), 1:numTones, 'UniformOutput', false));
        
        % Save individual figure
        if strcmp(SEX_FILTER, 'All')
            filename = sprintf('FP_Heatmap_%s_%s.png', trt, sessLabel);
        else
            filename = sprintf('FP_Heatmap_%s_%s_%s.png', trt, sessLabel, SEX_FILTER);
        end
        saveas(gcf, filename);
        saveas(gcf, strrep(filename, '.png', '.fig'));
        
        close(gcf);
    end
end

disp('===========================================');
disp('Heatmap generation complete!');
disp(['Saved: ' figFilename '.png (overview)']);
disp('Saved: Individual session heatmaps for each treatment/session combination');
disp('===========================================');

% Just Commented out while running heatmap stuff for NADIA GRANT %%
%% Cross-correlate the freezing and neuronal activity.
%% Store the highest correlation and corresponding lag.
%% Lag is restricted to [-3,3]-sec
% Parameters
maxLagSec = 3; % Maximum lag in seconds
lags = -maxLagSec:maxLagSec; % Lag vector (in seconds)

% Containers to store results
PeakLagData = struct();
PeakCorrData = struct();

for trtIdx = 1:length(treatments)
    trt = treatments{trtIdx};

    for sessIdx = 1:length(extinctionSessions)
        sessLabel = extinctionSessions{sessIdx};

        PeakLagData.(trt).(sessLabel) = struct();
        PeakCorrData.(trt).(sessLabel) = struct();

        for toneIdx = 1:numTones
            % Get freezing and photometry data
            frzData = RawFreezingData.(trt).(sessLabel).(['Tone' num2str(toneIdx)]);
            fpData = zFP_BinnedData.(trt).(sessLabel).(['Tone' num2str(toneIdx)]);

            % Assuming both RawFreezingData and zFP_BinnedData are indexed by subjID
            % You need to retrieve the actual subject IDs for both datasets
            % and intersect them to get matched rows

            % Subject IDs
            frzSubjIDs = DATA.excel.Tbl.SubjectID(DATA.excel.Tbl.Session == sessLabel & DATA.excel.Tbl.Treatment == trt);
            fpSubjIDs = DATA.rawDeltaF_Ext.SubjID(DATA.rawDeltaF_Ext.Session == sessLabel & DATA.rawDeltaF_Ext.Treatment == trt);

            % Ensure both are cell arrays of strings
            if ~iscell(frzSubjIDs), frzSubjIDs = cellstr(frzSubjIDs); end
            if ~iscell(fpSubjIDs), fpSubjIDs = cellstr(fpSubjIDs); end

            % Find common subjects
            [commonSubjIDs, frzIdx, fpIdx] = intersect(frzSubjIDs, fpSubjIDs);

            % Subset the data for matching subjects
            frzDataMatched = frzData(frzIdx, :);
            fpDataMatched = fpData(fpIdx, :);

            numSubjects = size(frzDataMatched, 1);
            tonePeakLags = NaN(numSubjects, 1);
            tonePeakCorrs = NaN(numSubjects, 1);
            nanCount = 0;

            for subjIdx = 1:numSubjects
                f = frzDataMatched(subjIdx, :);
                z = fpDataMatched(subjIdx, :);

                % Remove mean
                f = f - mean(f, 'omitnan');
                z = z - mean(z, 'omitnan');

                % Cross-correlation
                % Positive lag means FP leads Freezing
                % Negative lag means FP trails Freezing
                [xc, lagsOut] = xcorr(f, z, maxLagSec, 'coeff');
                % Limit lags to [-1,3]-sec
                xc(1:2) = [];
                lagsOut(1:2) = [];

                [~, maxIdx] = max(abs(xc));
                peakCorr = xc(maxIdx);
                if isnan(peakCorr)
                    peakLag = NaN;
                    nanCount = nanCount + 1;
                else
                    peakLag = lagsOut(maxIdx);
                end

                tonePeakLags(subjIdx) = peakLag;
                tonePeakCorrs(subjIdx) = peakCorr;

                % Save output into a structure or table for export
                ToneResults = table(commonSubjIDs, tonePeakCorrs, tonePeakLags, ...
                    'VariableNames', {'SubjectID', 'PeakCorrelation', 'PeakLag'});

                % Save it in a new structure for export
                PerSubjectCorrLag.(trt).(sessLabel).(['Tone' num2str(toneIdx)]) = ToneResults;

            end


            % Store per-tone results
            PeakLagData.(trt).(sessLabel).(['Tone' num2str(toneIdx)]) = tonePeakLags;
            PeakCorrData.(trt).(sessLabel).(['Tone' num2str(toneIdx)]) = tonePeakCorrs;
            PeakCorrNan.(trt).(sessLabel).(['Tone' num2str(toneIdx)]) = nanCount;
        end
        fprintf('Cross-correlation %s %s: freezing=%d, photometry=%d, matched=%d subjects\n', ...
            trt, sessLabel, length(frzSubjIDs), length(fpSubjIDs), length(commonSubjIDs));
        disp('Subjects dropped (if any):');
        disp(setdiff(union(frzSubjIDs, fpSubjIDs), commonSubjIDs));
    end
end

% Create one combined table for all treatments and sessions
exportAll = table();

for trtIdx = 1:length(treatments)
    trt = treatments{trtIdx};

    for sessIdx = 1:length(extinctionSessions)
        sessLabel = extinctionSessions{sessIdx};

        for toneIdx = 1:numTones
            toneLabel = ['Tone' num2str(toneIdx)];

            % Get per-subject correlation/lag data
            T = PerSubjectCorrLag.(trt).(sessLabel).(toneLabel);

            % Add metadata columns
            T.Treatment = repmat({trt}, height(T), 1);
            T.Session = repmat({sessLabel}, height(T), 1);
            T.Tone = repmat({toneLabel}, height(T), 1);

            % Reorder columns for clarity
            T = movevars(T, {'Treatment', 'Session', 'Tone', 'SubjectID'}, 'Before', 1);

            % Append to master table
            exportAll = [exportAll; T];
        end
    end
end

% Write the full table to a single sheet in Excel
writetable(exportAll, 'CorrLag_SubjectLevel_Combined.xlsx', 'Sheet', 1);

%% Graph the session averages by treatment group
plot_peak_lag_and_corr_summary(PeakLagData, PeakCorrData, treatments, extinctionSessions, numTones);

%% Graph the first extinction session by tone
exportToneXCorr(RawFreezingData, zFP_BinnedData, DATA, 'ToneXCorr_ExtD1.xlsx');