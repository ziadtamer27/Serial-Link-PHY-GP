function m = ctle_eye_metrics(v_diff, samples_per_bit, skip_bits)
% CTLE_EYE_METRICS Quantitative vertical/horizontal eye-opening metrics.
%
%   Computes eye height, eye width (in UI), optimal sampling phase, and Vpp
%   from a differential waveform after skipping startup transient bits.
%
%   Usage:
%     m = ctle_eye_metrics(v_diff, samples_per_bit)
%     m = ctle_eye_metrics(v_diff, samples_per_bit, skip_bits)

    if nargin < 3 || isempty(skip_bits)
        skip_bits = 10; % Discard initial filter settling UIs
    end

    spb = samples_per_bit;
    total_bits = floor(length(v_diff) / spb);

    if total_bits <= skip_bits + 4
        skip_bits = max(0, floor(total_bits * 0.2));
    end

    start_idx = skip_bits * spb + 1;
    end_idx   = total_bits * spb;
    seg       = v_diff(start_idx:end_idx);

    n_ui = floor(length(seg) / spb);
    eyes = reshape(seg(1:n_ui*spb), spb, n_ui); % [sample_phase x UI_index]

    % Decision threshold around 0 V (differential NRZ)
    eye_h_per_phase = zeros(1, spb);
    for ph = 1:spb
        col = eyes(ph, :);
        hi  = col(col > 0);
        lo  = col(col <= 0);
        if ~isempty(hi) && ~isempty(lo)
            eye_h_per_phase(ph) = min(hi) - max(lo);
        else
            eye_h_per_phase(ph) = 0; % Eye closed (wrong polarity / missing transition)
        end
    end

    [eye_height, best_ph] = max(eye_h_per_phase);
    eye_height = max(0, eye_height);

    % Eye width: fraction of UI where the eye stays strictly open (> 0 V)
    % Count the longest contiguous open run (handles wrap-around gracefully)
    open_mask = eye_h_per_phase > 0;
    eye_width_ui = max_contiguous_run(open_mask) / spb;

    % Vertical levels at best sampling phase
    best_col = eyes(best_ph, :);
    hi_best  = best_col(best_col > 0);
    lo_best  = best_col(best_col <= 0);
    if ~isempty(hi_best) && ~isempty(lo_best)
        min_high = min(hi_best);
        max_low  = max(lo_best);
    else
        min_high = NaN;
        max_low  = NaN;
    end

    v_pp = max(seg) - min(seg);
    if v_pp > 0
        eye_ratio = eye_height / v_pp; % Normalized eye opening (0..1); penalizes over-boost/overshoot
    else
        eye_ratio = 0;
    end

    m = struct( ...
        'eye_height_V',  eye_height, ...
        'eye_width_UI',  eye_width_ui, ...
        'eye_ratio',     eye_ratio, ...
        'best_phase',    best_ph, ...
        'best_phase_UI', (best_ph - 1) / spb, ...
        'min_high_V',    min_high, ...
        'max_low_V',     max_low, ...
        'v_pp_V',        v_pp, ...
        'n_ui_measured', n_ui);
end

function best = max_contiguous_run(mask)
    if ~any(mask)
        best = 0;
        return;
    end
    if all(mask)
        best = length(mask);
        return;
    end
    % Duplicate to handle wrap-around across UI boundary
    ext = [mask, mask];
    cur = 0;
    best = 0;
    for i = 1:length(ext)
        if ext(i)
            cur = cur + 1;
            if cur > best
                best = cur;
            end
        else
            cur = 0;
        end
    end
    best = min(best, length(mask));
end
