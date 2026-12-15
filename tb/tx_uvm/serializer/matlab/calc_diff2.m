function [tx_p, tx_n, v_diff, valid] = calc_diff2(bit_val, preset, atten_dB, do_plot, fig_num, show_all_figs)
% CALC_DIFF2 Converts serialized bit stream into equalized & un-equalized
% differential signals, passes both through the channel & reflection models,
% and plots pre-channel waveforms and post-channel eye diagrams (With vs. Without FFE).

    if nargin < 2 || isempty(preset)
        preset = 'P7';
    end
    if nargin < 3 || isempty(atten_dB)
        atten_dB = 3; % Default channel attenuation (dB) at Nyquist
    end
    if nargin < 4 || isempty(do_plot)
        do_plot = true;
    end
    if nargin < 5
        fig_num = []; % Empty -> default figures (1, 2, 3)
    end
    if nargin < 6 || isempty(show_all_figs)
        show_all_figs = true;
    end

    persistent raw_tx_p_ffe raw_tx_n_ffe raw_tx_p_no_ffe raw_tx_n_no_ffe

    % Voltage parameters
    v_cm = 1.2;
    v_od = 0.4;

    % Call the 3-tap FFE model in FFE.m (get_bit_multiplier)
    [bit_multiplier, valid, bit_multiplier_no_ffe] = FFE(bit_val, preset);

    % First call: 1-UI pipeline lookahead delay (no valid output yet)
    if ~valid
        tx_p = v_cm;
        tx_n = v_cm;
        v_diff = 0;
        return;
    end

    % Equalized transmitter outputs (With FFE)
    tx_p = v_cm + (v_od / 2) * bit_multiplier;
    tx_n = v_cm - (v_od / 2) * bit_multiplier;
    v_diff = tx_p - tx_n;

    % Un-equalized transmitter outputs (Without FFE, for baseline comparison)
    tx_p_no_ffe = v_cm + (v_od / 2) * bit_multiplier_no_ffe;
    tx_n_no_ffe = v_cm - (v_od / 2) * bit_multiplier_no_ffe;

    % Oversampling parameters
    samples_per_bit = 50;
    time_per_bit = 1.0; % 1 ns per bit

    % Append current UI samples to persistent waveform histories
    raw_tx_p_ffe    = [raw_tx_p_ffe,    repmat(tx_p,        1, samples_per_bit)];
    raw_tx_n_ffe    = [raw_tx_n_ffe,    repmat(tx_n,        1, samples_per_bit)];
    raw_tx_p_no_ffe = [raw_tx_p_no_ffe, repmat(tx_p_no_ffe, 1, samples_per_bit)];
    raw_tx_n_no_ffe = [raw_tx_n_no_ffe, repmat(tx_n_no_ffe, 1, samples_per_bit)];

    if ~do_plot
        return;
    end

    total_samples = length(raw_tx_p_ffe);
    t = (0:total_samples-1) * (time_per_bit / samples_per_bit);

    % Pass both With-FFE and Without-FFE waveforms through the channel & reflection models
    [ch_tx_p_ffe, ch_tx_n_ffe, ch_v_diff_ffe, ...
     total_tx_p_ffe, total_tx_n_ffe, total_v_diff_ffe, ...
     refl_p_ffe, refl_n_ffe, gamma_L, gamma_S, one_way_ns, delay_ns] = ...
        channel_effect(raw_tx_p_ffe, raw_tx_n_ffe, v_cm, samples_per_bit, time_per_bit, atten_dB);

    [ch_tx_p_no_ffe, ch_tx_n_no_ffe, ch_v_diff_no_ffe, ...
     ~, ~, total_v_diff_no_ffe] = ...
        channel_effect(raw_tx_p_no_ffe, raw_tx_n_no_ffe, v_cm, samples_per_bit, time_per_bit, atten_dB);

    % Render plots (labels include preset name and reflection status inside each plot)
    plotting(t, raw_tx_p_ffe, raw_tx_n_ffe, v_cm, ...
             ch_tx_p_ffe, ch_tx_n_ffe, ch_v_diff_ffe, ...
             ch_tx_p_no_ffe, ch_tx_n_no_ffe, ch_v_diff_no_ffe, ...
             samples_per_bit, time_per_bit, ...
             total_tx_p_ffe, total_tx_n_ffe, total_v_diff_ffe, ...
             total_v_diff_no_ffe, refl_p_ffe, refl_n_ffe, ...
             gamma_L, gamma_S, one_way_ns, delay_ns, ...
             preset, atten_dB, fig_num, show_all_figs);

end
