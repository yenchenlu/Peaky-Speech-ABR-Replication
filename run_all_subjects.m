% =========================================================================
%  MASTER PREPROCESSING SCRIPT: Peaky Speech ABR Replication
% =========================================================================

clear; clc; 

% -------------------------------------------------------------------------
% 1. SETUP PATHS
% -------------------------------------------------------------------------
% Get the folder where this script is currently saved
% (Assumes you saved this script inside 'ds005340-download')
base_path = pwd; 

% Define output folder
save_path = fullfile(base_path, 'derivatives', 'preprocessed');
if ~exist(save_path, 'dir'); mkdir(save_path); end

% Define Helper Files (Using names from your tree)
bin_file  = fullfile(base_path, 'f0_bdf.txt'); 
code_file = fullfile(base_path, 'event_code_convert.txt');

% Check if helper files exist before starting
if ~exist(bin_file, 'file') 
    error('Could not find f0_bdf.txt in %s', base_path);
end
if ~exist(code_file, 'file')
    error('Could not find event_code_convert.txt in %s', base_path);
end

% Start EEGLAB (No GUI)
[ALLEEG, EEG, CURRENTSET, ALLCOM] = eeglab;

% -------------------------------------------------------------------------
% 2. MAIN LOOP (Subjects 1 to 15)
% -------------------------------------------------------------------------
subjects = 1:15;  

for s = subjects
    
    % Create dynamic Subject ID
    sub_id = sprintf('sub-%02d', s);
    
    % --- SMART RESUME CHECK ---
    % Check if the final output file already exists
    final_file = fullfile(save_path, [sub_id, '_final_preprocessed.set']);
    
    if exist(final_file, 'file')
        fprintf('Subject %s already finished. Skipping.\n', sub_id);
        continue; % Jump to the next subject immediately
    end
    % --------------------------

    fprintf('\n\n========== PROCESSING %s ==========\n', sub_id);
    % Define specific file paths for this subject
    sub_folder = fullfile(base_path, sub_id, 'eeg');
    raw_file   = [sub_id, '_task-peakypitch_eeg.vhdr'];
    tsv_file   = [sub_id, '_task-peakypitch_events.tsv'];
    
    % Skip if subject folder/file doesn't exist
    if ~exist(fullfile(sub_folder, raw_file), 'file')
        warning('Data for %s not found. Skipping.', sub_id);
        continue;
    end
    
    % A. LOAD DATA
    % ---------------------------------------------------------------------
    % Load channels 1 and 2
    try
        EEG = pop_loadbv(sub_folder, raw_file, [], [1 2]);
    catch
        warning('Failed to load raw file for %s. Skipping.', sub_id);
        continue;
    end
    
    EEG.setname = sub_id;
    
    % --- SAFETY CHECK: IS THE DATA EMPTY? ---
    if isempty(EEG.data) || EEG.pnts == 0
        warning('Subject %s has empty data (0 timepoints). Skipping.', sub_id);
        continue; % Jump to the next subject
    end
    % ----------------------------------------
    
    % B. CHANNEL LOCATIONS
    % ---------------------------------------------------------------------
    % If standard_1005.elc is not found, it usually defaults correctly.
    EEG = pop_chanedit(EEG, {'lookup','standard_1005.elc'});
    
    % C. DELETE HARDWARE ARTIFACTS
    % ---------------------------------------------------------------------
    EEG.event = [];
    EEG = eeg_checkset(EEG);
    
    % D. IMPORT BIDS EVENTS (TSV)
    % ---------------------------------------------------------------------
    EEG = pop_importevent(EEG, 'event', fullfile(sub_folder, tsv_file), ...
        'fields',{'latency','duration','type','value','sample','token','EEG_trigger_start','EEG_trigger_end','stim_file'}, ...
        'skipline', 1, ...
        'timeunit', 1);
        
    % E. MANUAL EVENT CONVERSION (The "Popup Killer" Method)
    % ---------------------------------------------------------------------
    % We convert text -> numbers using MATLAB directly.
    % This bypasses the ERPLAB GUI popup entirely.
    
    fprintf('  Converting event codes manually...\n');
    
    for i = 1:length(EEG.event)
        label = EEG.event(i).type;
        
        % Only process if it is text (char or string)
        if ischar(label) || isstring(label)
            switch label
                % --- FEMALE ---
                case 'female_low', new_code = 101;
                case 'female_mid', new_code = 102;
                case 'female_high', new_code = 103;
                % --- MALE ---
                case 'male_low',   new_code = 104;
                case 'male_mid',   new_code = 105;
                case 'male_high',   new_code = 106;
                % --- CLICKS ---
                case 'clicks_low', new_code = 107;
                case 'clicks_mid', new_code = 108;
                case 'clicks_high', new_code = 109;
                % --- ARTIFACTS ---
                case 'boundary',     new_code = -99;
                otherwise,           new_code = 0; % Unknown event
            end
            
            % Apply the new code if valid
            if new_code ~= 0
                EEG.event(i).type = new_code;
            end
        end
    end

    % Now we just "Formalize" the list for ERPLAB.
    % Since events are already numbers, this function will NOT show a popup.
    EEG = pop_creabasiceventlist(EEG, ...
        'AlphanumericCleaning', 'on', ...
        'BoundaryNumeric', {-99}, ...
        'BoundaryString', {'boundary'}, ...
        'Warning', 'off');
        
    % F. ASSIGN BINS
    % ---------------------------------------------------------------------
    EEG = pop_binlister(EEG, ...
        'BDF', bin_file, ...
        'IndexEL', 1, ...
        'SendEL2', 'EEG&Text', ...
        'Voutput', 'EEG');
        
    % G. BANDPASS FILTER (150-2000 Hz, IIR)
    % ---------------------------------------------------------------------
    EEG = pop_basicfilter(EEG, 1:EEG.nbchan, ...
        'Boundary', 'boundary', ...
        'Cutoff', [150 2000], ...
        'Design', 'butter', ...
        'Filter', 'bandpass', ...
        'Order', 2, ...
        'RemoveDC', 'on');
        
    % H. MULTI-HARMONIC NOTCH LOOP (Custom Step)
    % ---------------------------------------------------------------------
    freqs_to_notch = [180 300 420 540 660 780 900 1020 1140 1260 1380 1500 1620 1740 1860 1980];
    
    fprintf('Starting Notch Loop...\n');
    for f = freqs_to_notch
        % Using the PMnotch (FIR) settings
        EEG = pop_basicfilter(EEG, 1:EEG.nbchan, ...
            'Boundary', 'boundary', ...
            'Cutoff', f, ...
            'Design', 'notch', ...
            'Filter', 'PMnotch', ...
            'Order', 180, ...
            'RemoveDC', 'off');
    end
    
    % I. EPOCHING (-1s to 11s)
    % ---------------------------------------------------------------------
    EEG = pop_epochbin(EEG, [-1000.0 11000.0], 'none');
    
    % J. SAVE FINAL DATASET
    % ---------------------------------------------------------------------
    out_name = [sub_id, '_final_preprocessed.set'];
    EEG = pop_saveset(EEG, 'filename', out_name, 'filepath', save_path);
    
    fprintf('Finished %s.\n', sub_id);
    
    % K. MEMORY CLEANUP
    EEG = []; 
end

disp('=========================================');
disp('  ALL SUBJECTS PROCESSED SUCCESSFULLY ');
disp('=========================================');