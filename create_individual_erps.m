% =========================================================================
%  STEP 1: Compute Individual Subject Averages (.set -> .erp)
% =========================================================================
clear; clc;

% 1. Setup
base_path = pwd; % Assumes you run this from 'ds005340-download'
set_folder = fullfile(base_path, 'derivatives', 'preprocessed');
erp_folder = fullfile(base_path, 'derivatives', 'erps');

if ~exist(erp_folder, 'dir'); mkdir(erp_folder); end

% Start ERPLAB
[ALLEEG, EEG, CURRENTSET, ALLCOM] = eeglab;
subjects = 1:15;

for s = subjects
    sub_id = sprintf('sub-%02d', s);
    fprintf('Averaging %s...\n', sub_id);
    

    
    % Define filenames
    set_filename = [sub_id, '_final_preprocessed.set'];
    erp_filename = [sub_id, '.erp'];

    % --- SMART SKIP CHECK ---
    % Check if the output .erp file already exists
    if exist(fullfile(erp_folder, erp_filename), 'file')
        fprintf('Subject %s ERP already exists. Skipping.\n', sub_id);
        continue;
    end
    % ------------------------
    
    % Check if input file exists
    if ~exist(fullfile(set_folder, set_filename), 'file')
        warning('File %s not found. Skipping.', set_filename);
        continue;
    end
    
    % A. Load Data
    EEG = pop_loadset('filename', set_filename, 'filepath', set_folder);
    
    % B. Compute Average (The magic step)
    % This creates the ERP structure from the EEG epochs
    ERP = pop_averager(EEG, ...
        'Criterion', 'good', ...      % Only use good trials
        'DSindex', 1, ...
        'ExcludeBoundary', 'on', ...
        'SEM', 'on');                 % Calculate Standard Error (for plotting)
        
    % C. Save .erp File
    ERP = pop_savemyerp(ERP, ...
        'erpname', sub_id, ...
        'filename', erp_filename, ...
        'filepath', erp_folder, ...
        'Warning', 'off');
        
    % Cleanup
    EEG = []; ERP = [];
end

disp('Individual ERPs created successfully!');