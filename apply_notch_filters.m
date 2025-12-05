% ---------------------------------------------------------
%  Replication Script: Multi-Harmonic Notch Filter (FIR)
%  Method: Uses 'PMnotch' (Parks-McClellan) based on user GUI
% ---------------------------------------------------------

% 1. Define frequencies (Odd multiples of 60)
freqs_to_notch = [180 300 420 540 660 780 900 1020 1140 1260 1380 1500 1620 1740 1860 1980];

fprintf('Starting PMnotch Filtering loop...\n');

% 2. Loop through the list
for f = freqs_to_notch
    
    fprintf('Notching at %d Hz...\n', f);
    
    % 3. Apply the Filter
    % Uses exactly your syntax: Design='notch', Filter='PMnotch', Order=180
    EEG = pop_basicfilter(EEG, 1:EEG.nbchan, ...
        'Boundary', 'boundary', ...
        'Cutoff', f, ...             % Dynamic Frequency
        'Design', 'notch', ...
        'Filter', 'PMnotch', ...     % The working FIR type
        'Order', 180, ...            % High order (standard for FIR)
        'RemoveDC', 'off');          
end

% 4. Update the GUI
[ALLEEG, EEG, CURRENTSET] = eeg_store(ALLEEG, EEG, CURRENTSET);
eeglab redraw;
fprintf('Done! All 16 frequencies filtered using PMnotch.\n');