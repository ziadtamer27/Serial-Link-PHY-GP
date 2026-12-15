function [total_tx_p, total_tx_n, total_v_diff, refl_p, refl_n, gamma_L, gamma_S, one_way_ns, delay_ns] = reflection_effect(smooth_tx_p, smooth_tx_n, v_cm, samples_per_bit, time_per_bit, b, a)
% REFLECTION_EFFECT Pure mathematical receiver-end reflection model.
%
%   Model (observed AT THE RECEIVER, time referenced to the arrival of the main wave):
%     V_rx(t) = (1+gamma_L) * sum_{k=0..N} (gamma_L*gamma_S)^k * H^(2k){ x_ch(t - 2kT) }
%     - k = 0 : main wave; the load reflection adds on top of it at the same instant,
%               so the incident wave is scaled by (1 + gamma_L).
%     - k >= 1: echoes that bounced load -> source -> load. Each arrives 2T later than
%               the previous one (T = one-way delay) and has crossed the lossy channel
%               2 more times, so the channel filter H is applied 2k extra times.
%     x_ch is the signal after the channel (smooth_tx_p / smooth_tx_n).
%     b, a are the channel filter coefficients passed from channel_effect.m.

    if nargin < 7
        b = 1; a = 1;        % no channel loss applied to the echoes
    end

    % --- Reflection parameters (edit these) ---
    gamma_L      = 0.6;    % Receiver mismatch (typically ~0.1 to 0.3)
    gamma_S      = 0.5;    % Driver mismatch (typically ~0 to 0.1)
    one_way_ns   = 1;      % ONE-WAY propagation delay T of the trace (ns); round trip = 2T
    num_bounces  = 2;      % Number of echoes (k = 1..num_bounces) added on top of the main wave
    delay_ns     = 2 * one_way_ns;   % Round-trip delay: arrival time of the first echo (ns)

    % Convert delay from ns to samples
    dt = time_per_bit / samples_per_bit;      % time per sample (ns)
    d  = round(delay_ns / dt);                % round-trip delay in samples (2T)

    % Helper: delay a signal by n samples, padding with zeros at the start
    delay_sig = @(x, n) [zeros(1, min(n, numel(x))), x(1:end-min(n, numel(x)))];

    % Reflect only the swing around V_CM
    ac_p = smooth_tx_p - v_cm;
    ac_n = smooth_tx_n - v_cm;

    % Main wave (k = 0)
    sum_p = ac_p;
    sum_n = ac_n;

    % Echoes (k >= 1): extra channel loss (2 more passes per round trip), delay of 2kT, weight (gL*gS)^k
    echo_p = ac_p;
    echo_n = ac_n;
    for k = 1:num_bounces
        echo_p = filter(b, a, filter(b, a, echo_p));   % 2 more channel passes
        echo_n = filter(b, a, filter(b, a, echo_n));
        coef   = (gamma_L * gamma_S)^k;
        sum_p  = sum_p + coef * delay_sig(echo_p, k*d);
        sum_n  = sum_n + coef * delay_sig(echo_n, k*d);
    end

    % Load reflection adds to the incident wave at the receiver: scale by (1 + gamma_L)
    rx_p = (1 + gamma_L) * sum_p;
    rx_n = (1 + gamma_L) * sum_n;

    % Total = transmitted + reflected
    total_tx_p   = v_cm + rx_p;
    total_tx_n   = v_cm + rx_n;
    total_v_diff = total_tx_p - total_tx_n;

    % Net contribution of reflections (everything added on top of the transmitted waveform)
    refl_p = total_tx_p - smooth_tx_p;
    refl_n = total_tx_n - smooth_tx_n;
end
