function [smooth_tx_p, smooth_tx_n, smooth_v_diff, ...
          total_tx_p, total_tx_n, total_v_diff, ...
          refl_p, refl_n, gamma_L, gamma_S, one_way_ns, delay_ns] = channel_effect(raw_tx_p, raw_tx_n, v_cm, samples_per_bit, time_per_bit, atten_dB)
% CHANNEL_EFFECT Pure channel filter & reflection model.
%   ATTEN_DB (optional) = channel attenuation in dB at the Nyquist frequency (half the bit rate).
%   Example: atten_dB = 3 -> -3 dB at Nyquist, atten_dB = 4 -> -4 dB at Nyquist.

    if nargin < 6
        atten_dB = 3;   % default attenuation (dB) at Nyquist
    end

    % Sampling parameters
    Fs = samples_per_bit / (time_per_bit * 1e-9); % Hz

    % Nyquist frequency = half the bit rate (time_per_bit is in ns)
    bit_rate = 1 / (time_per_bit * 1e-9);   % bits/s
    f_nyq    = bit_rate / 2;                % Hz  (e.g. 1 ns/bit -> 1 Gb/s -> 0.5 GHz)

    % First-order low-pass filter whose cutoff is chosen to give atten_dB at f_nyq
    % ==============================================
    fc = channel_cutoff(atten_dB, f_nyq);   % Hz (Inf means no filtering)
    wc = 2*pi*fc;                           % rad/s
    % H1(s) = wc / (s + wc)
    num1 = wc;
    den1 = [1, wc];

    % Convert continuous-time filter into a digital filter.
    % Prewarping at f_nyq makes the digital response match the analog one exactly there.
    if isinf(fc)
        b = 1; a = 1;                       % 0 dB requested: pass-through
    else
        [b, a] = bilinear(num1, den1, Fs, f_nyq);
    end

    % Filter AC swing around V_CM to avoid initial DC ramp artifact
    smooth_tx_p = filter(b, a, raw_tx_p - v_cm) + v_cm;
    smooth_tx_n = filter(b, a, raw_tx_n - v_cm) + v_cm;

    % Calculate differential voltage after the channel (before reflections)
    smooth_v_diff = smooth_tx_p - smooth_tx_n;

    % Add reflections (b, a are passed so echoes also suffer channel loss on extra round trips)
    [total_tx_p, total_tx_n, total_v_diff, refl_p, refl_n, gamma_L, gamma_S, one_way_ns, delay_ns] = ...
        reflection_effect(smooth_tx_p, smooth_tx_n, v_cm, samples_per_bit, time_per_bit, b, a);
end

function fc = channel_cutoff(atten_dB, f_nyq)
    % CHANNEL_CUTOFF Cutoff frequency (Hz) of a first-order low-pass filter that
    % attenuates by atten_dB at frequency f_nyq (Hz).
    %
    % |H(f)|^2 = 1 / (1 + (f/fc)^2)   ->   atten_dB = 10*log10(1 + (f_nyq/fc)^2)
    %   =>  fc = f_nyq / sqrt(10^(atten_dB/10) - 1)
    %
    % atten_dB = 3 gives fc ~= f_nyq (the classic -3 dB point).
    atten_dB = abs(atten_dB);   % accept 3 or -3
    if atten_dB == 0
        fc = Inf;               % no attenuation
    else
        fc = f_nyq / sqrt(10^(atten_dB/10) - 1);
    end
end
