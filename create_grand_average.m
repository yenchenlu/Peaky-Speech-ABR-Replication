% =========================================================================
%  STEP 2: Compute Grand Average (Load-then-Average Method)
% =========================================================================
clear; clc;

% 1. Setup Paths
base_path = pwd;
erp_folder = fullfile(base_path, 'derivatives', 'erps');

% Start ERPLAB and initialize an empty list
[ALLEEG, EEG, CURRENTSET, ALLCOM] = eeglab;
ALLERP = []; 

% 2. Load all available .erp files
subjects = 1:15;
count = 0;

fprintf('Loading individual ERPs...\n');

for s = subjects
    sub_id = sprintf('sub-%02d', s);
    filename = [sub_id, '.erp'];
    full_path = fullfile(erp_folder, filename);
    
    % Skip if file doesn't exist (e.g., sub-03)
    if ~exist(full_path, 'file')
        fprintf('  Skipping %s (File not found)\n', sub_id);
        continue;
    end
    
    % Load the ERP
    ERP = pop_loaderp('filename', filename, 'filepath', erp_folder);
    
    % Append to the ALLERP list
    if isempty(ALLERP)
        ALLERP = ERP;
    else
        ALLERP(end+1) = ERP;
    end
    
    count = count + 1;
end

if count == 0
    error('No ERP files were loaded! Check your folder paths.');
end

fprintf('\nSuccessfully loaded %d subjects.\n', count);

% 3. Run Grand Averager
% We pass 'ALLERP' as the first argument
fprintf('Computing Grand Average...\n');

ERP = pop_gaverager(ALLERP, ...
    'Erps', 1:count, ...          % Average indices 1 to 14 (or however many loaded)
    'Weighted', 'on', ...         % Weighted by number of trials
    'ExcludeNullBin', 'on', ...
    'SEM', 'on');                 % Calculate Standard Error

% 4. Save the Result
pop_savemyerp(ERP, ...
    'erpname', 'GrandAverage_PeakyPitch', ...
    'filename', 'GrandAverage.erp', ...
    'filepath', erp_folder, ...
    'Warning', 'off');

disp('Grand Average created successfully!');