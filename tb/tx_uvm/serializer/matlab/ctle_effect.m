function [eq_p, eq_n, eq_v_diff, info] = ctle_effect(rx_p, rx_n, v_cm, samples_per_bit, time_per_bit, varargin)
% CTLE_EFFECT Continuous-Time Linear Equalizer (1-zero, 2-pole) — Hybrid A+D model.
%
%   Analog Transfer Function:
%     H_CTLE(s) = A_dc * (1 + s/wz) / ((1 + s/wp1) * (1 + s/wp2))
%
%   Digital Control Interface (two ways to drive the EXACT SAME CTLE core):
%     Mode D (4-bit Preset Button, 0..15, ~2 dB steps):
%       [eq_p, eq_n, eq_v_diff, info] = ctle_effect(rx_p, rx_n, v_cm, ...
%           samples_per_bit, time_per_bit, 'preset', 12);
%
%     Mode A (8-bit Direct Frequency Control, 0..255, log-spaced 10..500 MHz):
%       [eq_p, eq_n, eq_v_diff, info] = ctle_effect(rx_p, rx_n, v_cm, ...
%           samples_per_bit, time_per_bit, 'fz_code', 46);
%
%     Mode A (continuous Hz override — useful for ideal pole-zero cancellation tests):
%       [eq_p, eq_n, eq_v_diff, info] = ctle_effect(rx_p, rx_n, v_cm, ...
%           samples_per_bit, time_per_bit, 'fz_hz', 28.16e6);
%
%   Optional Name-Value Pairs:
%     'preset'  : integer 0..15 (Mode D; maps via ctle_lut to 8-bit fz_code)
%     'fz_code' : integer 0..255 (Mode A; log-spaced in [10, 500] MHz)
%     'fz_hz'   : continuous zero frequency in Hz (Mode A; bypasses quantization)
%     'fp1'     : 1st pole frequency in Hz (default: f_nyq = 500 MHz at 1 Gb/s)
%     'fp2'     : 2nd pole frequency in Hz (default: 3*f_nyq = 1.5 GHz)
%     'adc_dB'  : DC gain in dB (default: 0 dB -> A_dc = 1.0)
%
%   Notes:
%     - Filters the AC swing around v_cm (matches channel_effect.m convention).
%     - Uses bilinear transform prewarped at f_nyq so the digital filter matches
%       the continuous-time analog response accurately at Nyquist.

    % Sampling & Nyquist parameters (matches channel_effect.m)
    Fs       = samples_per_bit / (time_per_bit * 1e-9);  % Hz
    bit_rate = 1 / (time_per_bit * 1e-9);                % bit/s
    f_nyq    = bit_rate / 2;                             % Hz (e.g. 1 ns/bit -> 500 MHz)

    % Parse optional name-value arguments
    p = inputParser;
    addParameter(p, 'preset',  [],       @(x) isempty(x) || (isnumeric(x) && isscalar(x)));
    addParameter(p, 'fz_code', [],       @(x) isempty(x) || (isnumeric(x) && isscalar(x)));
    addParameter(p, 'fz_hz',   [],       @(x) isempty(x) || (isnumeric(x) && isscalar(x) && x > 0));
    addParameter(p, 'fp1',     f_nyq,    @(x) isnumeric(x) && isscalar(x) && x > 0);
    addParameter(p, 'fp2',     3*f_nyq,  @(x) isnumeric(x) && isscalar(x) && x > 0);
    addParameter(p, 'adc_dB',  0,        @(x) isnumeric(x) && isscalar(x));
    parse(p, varargin{:});
    opt = p.Results;

    fp1    = opt.fp1;
    fp2    = opt.fp2;
    adc_dB = opt.adc_dB;
    adc_lin = 10^(adc_dB / 20);

    % Count how many primary fz selectors were given
    n_sel = ~isempty(opt.preset) + ~isempty(opt.fz_code) + ~isempty(opt.fz_hz);
    if n_sel > 1
        error('ctle_effect:ConflictingInputs', ...
              'Specify only ONE of ''preset'', ''fz_code'', or ''fz_hz''.');
    end

    % Default: Preset 0 (0 dB boost at Nyquist)
    if n_sel == 0
        opt.preset = 0;
    end

    % Resolve Layer 2 (Option D) -> Layer 1 (Option A) parameters
    preset_used = NaN;
    preset_bin  = '----';
    quantized   = true;

    if ~isempty(opt.preset)
        % Mode D: 4-bit preset code -> LUT -> 8-bit fz_code -> fz_hz
        entry       = ctle_lut('preset', opt.preset, f_nyq, fp1, fp2, adc_dB);
        mode_str    = 'D (Preset LUT)';
        preset_used = entry.preset;
        preset_bin  = entry.preset_bin;
        fz_code     = entry.fz_code;
        fz_hz       = entry.fz_hz;
    elseif ~isempty(opt.fz_code)
        % Mode A: Direct 8-bit quantized frequency code
        mode_str = 'A (8-bit fz_code)';
        fz_code  = round(opt.fz_code);
        if fz_code < 0 || fz_code > 255
            error('ctle_effect:InvalidFzCode', 'fz_code must be an integer in 0..255 (got %g).', opt.fz_code);
        end
        fz_hz = ctle_lut('code2fz', fz_code, f_nyq, fp1, fp2, adc_dB);
    else
        % Mode A (unquantized continuous frequency — for reference/ideal cancellation)
        mode_str  = 'A (Continuous fz_hz)';
        fz_hz     = opt.fz_hz;
        fz_code   = ctle_lut('fz2code', fz_hz, f_nyq, fp1, fp2, adc_dB);
        quantized = false;
    end

    % Build continuous-time analog transfer function:
    %   H_CTLE(s) = A_dc * (s/wz + 1) / ((s/wp1 + 1) * (s/wp2 + 1))
    wz  = 2 * pi * fz_hz;
    wp1 = 2 * pi * fp1;
    wp2 = 2 * pi * fp2;

    num_s = adc_lin * [1/wz, 1];
    den_s = conv([1/wp1, 1], [1/wp2, 1]);

    % Convert analog s-domain filter to discrete-time filter for time-domain simulation.
    % Normalize frequencies by f_nyq before calling bilinear() so coefficients are O(1)
    % (avoids ill-conditioned matrices from GHz-scale 1/(wp1*wp2) ~ 1e-20).
    % Prewarping at f_nyq makes discrete response match analog response exactly at Nyquist.
    wz_n  = 2 * pi * (fz_hz / f_nyq);
    wp1_n = 2 * pi * (fp1   / f_nyq);
    wp2_n = 2 * pi * (fp2   / f_nyq);
    num_n = adc_lin * [1/wz_n, 1];
    den_n = conv([1/wp1_n, 1], [1/wp2_n, 1]);
    [b, a] = bilinear(num_n, den_n, Fs / f_nyq, 1);

    % Filter AC swing around v_cm (prevents startup DC ramp artifact)
    eq_p = filter(b, a, rx_p - v_cm) + v_cm;
    eq_n = filter(b, a, rx_n - v_cm) + v_cm;
    eq_v_diff = eq_p - eq_n;

    % Compute actual boost achieved at f_nyq (in dB)
    boost_nyq_dB = 20 * log10(adc_lin * ...
        sqrt(1 + (f_nyq / fz_hz)^2) / (sqrt(1 + (f_nyq / fp1)^2) * sqrt(1 + (f_nyq / fp2)^2)));

    % Return rich metadata struct for plotting, metrics, and Verilog LUT export
    info = struct( ...
        'mode',          mode_str, ...
        'preset',        preset_used, ...
        'preset_bin',    preset_bin, ...
        'fz_code',       fz_code, ...
        'fz_bin',        dec2bin(fz_code, 8), ...
        'quantized',     quantized, ...
        'fz_hz',         fz_hz, ...
        'fp1_hz',        fp1, ...
        'fp2_hz',        fp2, ...
        'f_nyq_hz',      f_nyq, ...
        'Fs_hz',         Fs, ...
        'adc_dB',        adc_dB, ...
        'adc_lin',       adc_lin, ...
        'boost_nyq_dB',  boost_nyq_dB, ...
        'num_s',         num_s, ...
        'den_s',         den_s, ...
        'b',             b, ...
        'a',             a);
end
