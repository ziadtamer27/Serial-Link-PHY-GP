function out = ctle_lut(query, val, f_nyq, fp1, fp2, adc_dB)
% CTLE_LUT Hybrid A+D digital parameter mapping for the 1-zero / 2-pole CTLE.
%
%   Maps between:
%     - Mode D (4-bit preset code: 0..15)  -> target Nyquist boost 0..30 dB (2 dB steps)
%     - Mode A (8-bit fz_code:     0..255) -> log-spaced zero frequency fz in [10, 500] MHz
%
%   CTLE Transfer Function:
%     H_CTLE(s) = A_dc * (1 + s/wz) / ((1 + s/wp1) * (1 + s/wp2))
%
%   Usage:
%     info   = ctle_lut('preset', 12)              % Lookup preset 12 (0..15)
%     fz_hz  = ctle_lut('code2fz', 46)             % Decode 8-bit fz_code (0..255) -> Hz
%     code   = ctle_lut('fz2code', 28.16e6)        % Encode fz (Hz) -> 8-bit fz_code
%     tbl    = ctle_lut('table')                   % Return full 16-row preset struct array
%     params = ctle_lut('config')                  % Return range & default pole constants
%
%   Optional trailing arguments: f_nyq, fp1, fp2, adc_dB (defaults below).

    if nargin < 3 || isempty(f_nyq),  f_nyq  = 500e6;   end   % 1 Gb/s -> 500 MHz Nyquist
    if nargin < 4 || isempty(fp1),    fp1    = f_nyq;   end   % 1st pole at 500 MHz
    if nargin < 5 || isempty(fp2),    fp2    = 3*f_nyq; end   % 2nd pole at 1.5 GHz
    if nargin < 6 || isempty(adc_dB), adc_dB = 0;       end   % 0 dB DC gain (A_dc = 1)

    % 8-bit log-spaced zero-frequency range (covers 0..30 dB Nyquist boost cleanly)
    n_bits_fz  = 8;
    code_max   = 2^n_bits_fz - 1;   % 255
    f_min      = 10e6;              % 10 MHz  (code = 0)
    f_max      = 500e6;             % 500 MHz (code = 255)
    adc_lin    = 10^(adc_dB / 20);

    % Helper anonymous functions (log-spaced quantization)
    code2fz = @(c) f_min * (f_max / f_min).^(double(clamp(round(c), 0, code_max)) / code_max);
    fz2code = @(fz) round(code_max * log(clamp(fz, f_min, f_max) / f_min) / log(f_max / f_min));

    % Magnitude of H_CTLE at f_nyq (relative to DC)
    mag_at_fnyq_dB = @(fz) 20*log10(adc_lin * ...
        sqrt(1 + (f_nyq/fz)^2) / (sqrt(1 + (f_nyq/fp1)^2) * sqrt(1 + (f_nyq/fp2)^2)));

    % Exact fz that achieves target_boost_dB at f_nyq (given adc_lin, fp1, fp2)
    den_nyq = sqrt(1 + (f_nyq/fp1)^2) * sqrt(1 + (f_nyq/fp2)^2);
    boost2fz = @(g_dB) f_nyq / sqrt(max((den_nyq * (10^(g_dB/20) / adc_lin))^2 - 1, 1e-12));

    switch lower(query)
        case 'config'
            out = struct( ...
                'n_bits_preset', 4, ...
                'n_bits_fz',     n_bits_fz, ...
                'code_max',      code_max, ...
                'f_min_hz',      f_min, ...
                'f_max_hz',      f_max, ...
                'f_nyq_hz',      f_nyq, ...
                'fp1_hz',        fp1, ...
                'fp2_hz',        fp2, ...
                'adc_dB',        adc_dB, ...
                'adc_lin',       adc_lin);

        case 'code2fz'
            out = code2fz(val);

        case 'fz2code'
            out = fz2code(val);

        case 'boost2fz'
            out = boost2fz(val);

        case 'preset'
            p = round(val);
            if p < 0 || p > 15
                error('ctle_lut:InvalidPreset', 'Preset must be an integer in 0..15 (got %g).', val);
            end
            target_boost_dB = 2 * p;                         % 0, 2, 4, ..., 30 dB
            ideal_fz_hz     = boost2fz(target_boost_dB);
            fz_code         = fz2code(ideal_fz_hz);
            actual_fz_hz    = code2fz(fz_code);
            actual_boost_dB = mag_at_fnyq_dB(actual_fz_hz);

            out = struct( ...
                'preset',          p, ...
                'preset_bin',      dec2bin(p, 4), ...
                'target_boost_dB', target_boost_dB, ...
                'ideal_fz_hz',     ideal_fz_hz, ...
                'fz_code',         fz_code, ...
                'fz_bin',          dec2bin(fz_code, n_bits_fz), ...
                'fz_hz',           actual_fz_hz, ...
                'actual_boost_dB', actual_boost_dB, ...
                'fp1_hz',          fp1, ...
                'fp2_hz',          fp2, ...
                'adc_dB',          adc_dB, ...
                'adc_lin',         adc_lin);

        case 'table'
            rows = repmat(ctle_lut('preset', 0, f_nyq, fp1, fp2, adc_dB), 16, 1);
            for k = 0:15
                rows(k+1) = ctle_lut('preset', k, f_nyq, fp1, fp2, adc_dB);
            end
            out = rows;

        otherwise
            error('ctle_lut:UnknownQuery', 'Unknown query ''%s''.', query);
    end
end

function y = clamp(x, lo, hi)
    y = min(max(x, lo), hi);
end
