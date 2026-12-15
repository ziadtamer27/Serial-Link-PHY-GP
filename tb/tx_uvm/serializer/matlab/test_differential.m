% TEST_DIFFERENTIAL
% Test script for calc_diff2 across all 10 PCIe FFE presets (P0-P9).

clc;
clear;
close all;

% Seed-controlled randomized input bit stream (uncomment to use random bits)
% seed = 1;
% num_bits = 30;
% rng(seed);
% test_bits = randi([0 1], 1, num_bits);

% Test input bit stream
% test_bits = [1 1 1 0 0 0 1 0 1 0 1 1 0 0 1 0];
test_bits = [0 1 0 0 1 0 0 1 0 0 1 0 0 1 0 0 1 0 1 1 0 0 1 0 1 0 1 0 1 1 0 1 1 0];

% Channel attenuation at Nyquist (dB)
atten_dB = 20;

% Set true to also open & save TX Pre-Channel and Reflection Analysis figures for each preset
% (false opens & saves 1 Channel & Eye Diagram figure per preset: Figures 1..10)
show_all_figs = false;

% Local output folder for saved plot images
save_plots = true;
out_dir = fullfile(pwd, 'saved_plots', sprintf('atten_%gdB', atten_dB));
if save_plots && ~exist(out_dir, 'dir')
    mkdir(out_dir);
end

fprintf('Starting Differential Transmitter Test Across All 10 Presets (atten_dB = %g dB)\n', atten_dB);
if save_plots
    fprintf('Saving plots locally to: %s\n', out_dir);
end
fprintf('================================================================================\n');

% Manually run all 10 PCIe presets (P0 to P9)
run_preset(test_bits, 'P0', atten_dB, 1,  show_all_figs, save_plots, out_dir);
run_preset(test_bits, 'P1', atten_dB, 2,  show_all_figs, save_plots, out_dir);
run_preset(test_bits, 'P2', atten_dB, 3,  show_all_figs, save_plots, out_dir);
run_preset(test_bits, 'P3', atten_dB, 4,  show_all_figs, save_plots, out_dir);
run_preset(test_bits, 'P4', atten_dB, 5,  show_all_figs, save_plots, out_dir);
run_preset(test_bits, 'P5', atten_dB, 6,  show_all_figs, save_plots, out_dir);
run_preset(test_bits, 'P6', atten_dB, 7,  show_all_figs, save_plots, out_dir);
run_preset(test_bits, 'P7', atten_dB, 8,  show_all_figs, save_plots, out_dir);
run_preset(test_bits, 'P8', atten_dB, 9,  show_all_figs, save_plots, out_dir);
run_preset(test_bits, 'P9', atten_dB, 10, show_all_figs, save_plots, out_dir);

fprintf('================================================================================\n');
fprintf('All 10 preset tests completed successfully!\n');
if save_plots
    fprintf('All PNG plots saved to: %s\n', out_dir);
end

%% ========================================================================
%  Local Helper: Reset persistent states, run one preset, and save PNG(s)
%  ========================================================================
function run_preset(test_bits, preset, atten_dB, fig_num, show_all_figs, save_plots, out_dir)
    % Reset persistent variables inside calc_diff2 and FFE for a clean run
    clear calc_diff2 FFE;

    fprintf('\n--- Testing Preset %s (Figure %d) ---\n', preset, fig_num);
    num_bits = length(test_bits);

    for k = 1:num_bits
        bit_val = test_bits(k);
        is_last = (k == num_bits);
        [tx_p, tx_n, v_diff, valid] = calc_diff2(bit_val, preset, atten_dB, is_last, fig_num, show_all_figs);
        fprintf('  [%s] Cycle %2d | bit_in = %d | valid = %d | TX+ = %0.3f V | TX- = %0.3f V | Vdiff = %+0.3f V\n', ...
                preset, k, bit_val, valid, tx_p, tx_n, v_diff);
    end

    if save_plots
        % Save main Channel & Eye Diagrams figure (with & without FFE, with & without reflections)
        eye_png = fullfile(out_dir, sprintf('%s_%gdB_Channel_and_Eyes.png', upper(preset), atten_dB));
        exportgraphics(figure(fig_num), eye_png, 'Resolution', 200);
        fprintf('  -> Saved: %s\n', eye_png);

        if show_all_figs
            tx_png = fullfile(out_dir, sprintf('%s_%gdB_TX_PreChannel.png', upper(preset), atten_dB));
            exportgraphics(figure(100 + fig_num), tx_png, 'Resolution', 200);

            refl_png = fullfile(out_dir, sprintf('%s_%gdB_Reflections.png', upper(preset), atten_dB));
            exportgraphics(figure(200 + fig_num), refl_png, 'Resolution', 200);
        end
    end
end
