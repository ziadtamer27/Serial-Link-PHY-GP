function plotting(t, raw_tx_p_ffe, raw_tx_n_ffe, v_cm, ...
                  ch_tx_p_ffe, ch_tx_n_ffe, ch_v_diff_ffe, ...
                  ch_tx_p_no_ffe, ch_tx_n_no_ffe, ch_v_diff_no_ffe, ...
                  samples_per_bit, time_per_bit, ...
                  total_tx_p_ffe, total_tx_n_ffe, total_v_diff_ffe, ...
                  total_v_diff_no_ffe, refl_p_ffe, refl_n_ffe, ...
                  gamma_L, gamma_S, one_way_ns, delay_ns, ...
                  preset, atten_dB, fig_num, show_all_figs)
% PLOTTING Centralized visualization module for SerDes TX, Channel, Reflections & Eye Diagrams.
%
%   Each plot displays an in-plot badge indicating the active Preset and Reflection status.
%
%   Also supports legacy 4-argument call from calc_differential.m:
%     plotting(t, raw_tx_p, raw_tx_n, v_cm)

    if nargin < 23 || isempty(preset)
        preset = 'P4';
    end
    if nargin < 24 || isempty(atten_dB)
        atten_dB = 3;
    end
    if nargin < 25
        fig_num = [];
    end
    if nargin < 26 || isempty(show_all_figs)
        show_all_figs = true;
    end

    % Determine figure window IDs
    if isempty(fig_num)
        fig1_id = 1;
        fig2_id = 2;
        fig3_id = 3;
    else
        fig2_id = fig_num;
        fig1_id = 100 + fig_num;
        fig3_id = 200 + fig_num;
    end

    % 1. Pre-Channel Transmitter Waveforms
    if nargin < 12 || show_all_figs
        plot_tx_waveforms(fig1_id, t, raw_tx_p_ffe, raw_tx_n_ffe, v_cm, preset);
    end

    % 2. Channel & Eye Diagrams (With & Without FFE, With & Without Reflections)
    if nargin >= 12
        if nargin < 22
            total_v_diff_ffe    = [];
            total_v_diff_no_ffe = [];
        end
        plot_channel_and_eyes(fig2_id, t, v_cm, ...
                              ch_tx_p_ffe, ch_tx_n_ffe, ch_v_diff_ffe, ...
                              ch_tx_p_no_ffe, ch_tx_n_no_ffe, ch_v_diff_no_ffe, ...
                              total_v_diff_ffe, total_v_diff_no_ffe, ...
                              samples_per_bit, time_per_bit, preset, atten_dB);
    end

    % 3. Reflection Analysis
    if nargin >= 22 && show_all_figs
        plot_reflections(fig3_id, t, v_cm, ch_tx_p_ffe, ch_tx_n_ffe, ...
                         refl_p_ffe, refl_n_ffe, total_tx_p_ffe, total_tx_n_ffe, ...
                         gamma_L, gamma_S, one_way_ns, delay_ns, preset, atten_dB);
    end

    drawnow;
    shg;
end

%% ========================================================================
%  Sub-function 1: Pre-Channel Transmitter Waveforms
%  ========================================================================
function plot_tx_waveforms(fig_id, t, raw_tx_p, raw_tx_n, v_cm, preset)
    raw_v_diff = raw_tx_p - raw_tx_n;

    fig1 = figure(fig_id);
    if isempty(get(fig1, 'UserData'))
        set(fig1, 'Name', sprintf('TX Pre-Channel Waveforms — Preset %s', upper(preset)), ...
                  'NumberTitle', 'off', ...
                  'Color', [0.95 0.95 0.97], ...
                  'Units', 'normalized', ...
                  'OuterPosition', [0.01 0.06 0.32 0.86], ...
                  'UserData', true);
    end

    % Subplot 1: Single-Ended Outputs (TX+ and TX-)
    subplot(2, 1, 1);
    plot(t, raw_tx_p, 'r-', 'LineWidth', 2.0);
    hold on;
    plot(t, raw_tx_n, 'b-', 'LineWidth', 2.0);
    yline(v_cm, 'k--', 'V_{CM} = 1.2 V', 'LineWidth', 1.2);
    hold off;
    grid on;
    ylim([0.8 1.6]);
    title('Equalized Differential Outputs (TX+ and TX-)', 'FontSize', 11, 'FontWeight', 'bold');
    xlabel('Time (ns)');
    ylabel('Voltage (V)');
    legend('TX+', 'TX-', 'Location', 'northeast');
    add_plot_badge(sprintf('Preset: %s | Without Reflections (Pre-Channel)', upper(preset)));

    % Subplot 2: Equalized Differential Voltage (V_diff)
    subplot(2, 1, 2);
    plot(t, raw_v_diff, 'm-', 'LineWidth', 2.2);
    yline(0, 'k-', 'LineWidth', 1.0);
    grid on;
    ylim([-0.6 0.6]);
    title('Equalized Differential Voltage (V_{diff} = TX+ - TX-)', 'FontSize', 11, 'FontWeight', 'bold');
    xlabel('Time (ns)');
    ylabel('Differential Voltage (V)');
    legend(sprintf('V_{diff} (%s)', upper(preset)), 'Location', 'northeast');
    add_plot_badge(sprintf('Preset: %s | Without Reflections (Pre-Channel)', upper(preset)));

    sgtitle(sprintf('SerDes TX Pre-Channel Waveforms — Preset %s', upper(preset)), 'FontWeight', 'bold');
end

%% ========================================================================
%  Sub-function 2: Post-Channel Waveforms & Side-by-Side Eyes
%  ========================================================================
function plot_channel_and_eyes(fig_id, t, v_cm, ...
                               ch_tx_p_ffe, ch_tx_n_ffe, ch_v_diff_ffe, ...
                               ch_tx_p_no_ffe, ch_tx_n_no_ffe, ch_v_diff_no_ffe, ...
                               total_v_diff_ffe, total_v_diff_no_ffe, ...
                               samples_per_bit, time_per_bit, preset, atten_dB)
    p_str = upper(preset);
    fig2 = figure(fig_id);
    if isempty(get(fig2, 'UserData'))
        set(fig2, 'Name', sprintf('Preset %s (%g dB): Channel & Eye Diagrams', p_str, atten_dB), ...
                  'NumberTitle', 'off', ...
                  'Color', [0.95 0.95 0.97], ...
                  'Units', 'pixels', ...
                  'Position', [100 40 1280 900], ...
                  'UserData', true);
    end

    has_reflections = ~isempty(total_v_diff_ffe) && ~isempty(total_v_diff_no_ffe);
    num_rows = 2 + double(has_reflections);

    % Row 1, Left: Post-Channel Single-Ended TX+ and TX- (WITHOUT FFE)
    subplot(num_rows, 2, 1);
    plot(t, ch_tx_p_no_ffe, 'r-', 'LineWidth', 1.8);
    hold on;
    plot(t, ch_tx_n_no_ffe, 'b-', 'LineWidth', 1.8);
    yline(v_cm, 'k--', 'V_{CM} = 1.2 V', 'LineWidth', 1.0);
    hold off;
    grid on;
    ylim([0.8 1.6]);
    title('Post-Channel TX+/TX- (Without FFE)', 'FontSize', 10, 'FontWeight', 'bold');
    xlabel('Time (ns)');
    ylabel('Voltage (V)');
    legend('TX+', 'TX-', 'Location', 'northeast');
    add_plot_badge(sprintf('No FFE (Baseline for %s) | Without Reflections', p_str));

    % Row 1, Right: Post-Channel Single-Ended TX+ and TX- (WITH FFE)
    subplot(num_rows, 2, 2);
    plot(t, ch_tx_p_ffe, 'r-', 'LineWidth', 1.8);
    hold on;
    plot(t, ch_tx_n_ffe, 'b-', 'LineWidth', 1.8);
    yline(v_cm, 'k--', 'V_{CM} = 1.2 V', 'LineWidth', 1.0);
    hold off;
    grid on;
    ylim([0.8 1.6]);
    title(sprintf('Post-Channel TX+/TX- (With FFE: %s)', p_str), 'FontSize', 10, 'FontWeight', 'bold');
    xlabel('Time (ns)');
    ylabel('Voltage (V)');
    legend('TX+', 'TX-', 'Location', 'northeast');
    add_plot_badge(sprintf('Preset: %s | Without Reflections', p_str));

    % Row 2, Left: Eye Diagram After Channel, No Reflections (WITHOUT FFE)
    subplot(num_rows, 2, 3);
    draw_eye_diagram(ch_v_diff_no_ffe, samples_per_bit, time_per_bit, ...
                     'Eye: After Channel (WITHOUT FFE)', [0.85 0.33 0.10], [-0.8, 0.8], ...
                     sprintf('No FFE (Baseline for %s) | Without Reflections', p_str));

    % Row 2, Right: Eye Diagram After Channel, No Reflections (WITH FFE)
    subplot(num_rows, 2, 4);
    draw_eye_diagram(ch_v_diff_ffe, samples_per_bit, time_per_bit, ...
                     sprintf('Eye: After Channel (WITH FFE: %s)', p_str), [0.00 0.45 0.74], [-0.8, 0.8], ...
                     sprintf('Preset: %s | Without Reflections', p_str));

    % Row 3: Receiver End Eye Diagrams (Channel + Reflections)
    if has_reflections
        % Row 3, Left: Receiver Eye with Reflections (WITHOUT FFE)
        subplot(num_rows, 2, 5);
        draw_eye_diagram(total_v_diff_no_ffe, samples_per_bit, time_per_bit, ...
                         'Eye: RX Channel + Reflections (WITHOUT FFE)', [0.85 0.33 0.10], [-0.8, 0.8], ...
                         sprintf('No FFE (Baseline for %s) | With Reflections', p_str));

        % Row 3, Right: Receiver Eye with Reflections (WITH FFE)
        subplot(num_rows, 2, 6);
        draw_eye_diagram(total_v_diff_ffe, samples_per_bit, time_per_bit, ...
                         sprintf('Eye: RX Channel + Reflections (WITH FFE: %s)', p_str), [0.00 0.45 0.74], [-0.8, 0.8], ...
                         sprintf('Preset: %s | With Reflections', p_str));
    end

    sgtitle(sprintf('Preset %s | Channel Loss = %g dB (Left: No FFE, Right: %s)', p_str, atten_dB, p_str), ...
            'FontSize', 12, 'FontWeight', 'bold');
end

%% ========================================================================
%  Sub-function 3: Reflection Analysis Waveforms
%  ========================================================================
function plot_reflections(fig_id, t, v_cm, smooth_tx_p, smooth_tx_n, ...
                          refl_p, refl_n, total_tx_p, total_tx_n, ...
                          gamma_L, gamma_S, one_way_ns, delay_ns, preset, atten_dB)
    p_str = upper(preset);
    fig3 = figure(fig_id);
    if isempty(get(fig3, 'UserData'))
        set(fig3, 'Name', sprintf('Reflection Analysis — Preset %s (%g dB)', p_str, atten_dB), ...
                  'NumberTitle', 'off', ...
                  'Color', [0.95 0.95 0.97], ...
                  'Units', 'normalized', ...
                  'OuterPosition', [0.68 0.06 0.31 0.86], ...
                  'UserData', true);
    end

    x_max = max(t(end), eps);

    % Subplot 1: Transmitted Waveform (After Channel, Before Reflection)
    subplot(3, 1, 1);
    plot(t, smooth_tx_p, 'r-', 'LineWidth', 1.8); hold on;
    plot(t, smooth_tx_n, 'b-', 'LineWidth', 1.8);
    yline(v_cm, 'k--');
    hold off; grid on;
    ylim([0.6 1.8]); xlim([0 x_max]);
    title('Transmitted Waveform (TX+ and TX-)', 'FontWeight', 'bold');
    xlabel('Time (ns)'); ylabel('Voltage (V)');
    legend('TX+', 'TX-', 'Location', 'northeast');
    add_plot_badge(sprintf('Preset: %s | Without Reflections', p_str));

    % Subplot 2: Net Reflection Contribution
    subplot(3, 1, 2);
    plot(t, refl_p, 'r-', 'LineWidth', 1.8); hold on;
    plot(t, refl_n, 'b-', 'LineWidth', 1.8);
    yline(0, 'k--');
    if delay_ns <= t(end)
        xline(delay_ns, 'g--', 'First echo arrives (2T)', 'LineWidth', 1.2, ...
              'LabelVerticalAlignment', 'bottom');
    end
    hold off; grid on;
    ylim([-0.4 0.4]); xlim([0 x_max]);
    title(sprintf('Net Reflection Contribution (\\Gamma_L = %.2f, \\Gamma_S = %.2f, T = %.2f ns)', ...
          gamma_L, gamma_S, one_way_ns), 'FontWeight', 'bold');
    xlabel('Time (ns)'); ylabel('Reflected Voltage (V)');
    legend('Reflection on TX+', 'Reflection on TX-', 'Location', 'northeast');
    add_plot_badge(sprintf('Preset: %s | With Reflections (Echo Only)', p_str));

    % Subplot 3: Total Receiver Waveform (Transmitted + Reflected)
    subplot(3, 1, 3);
    plot(t, total_tx_p, 'r-', 'LineWidth', 1.8); hold on;
    plot(t, total_tx_n, 'b-', 'LineWidth', 1.8);
    yline(v_cm, 'k--');
    hold off; grid on;
    ylim([0.6 1.8]); xlim([0 x_max]);
    title('Total Waveform at Receiver = Transmitted + Reflected', 'FontWeight', 'bold');
    xlabel('Time (ns)'); ylabel('Voltage (V)');
    legend('TX+ total', 'TX- total', 'Location', 'northeast');
    add_plot_badge(sprintf('Preset: %s | With Reflections', p_str));

    sgtitle(sprintf('Reflection Analysis — Preset %s | Channel Loss = %g dB', p_str, atten_dB), 'FontWeight', 'bold');
end

%% ========================================================================
%  Sub-function 4: Reusable 2-UI Eye Diagram Renderer
%  ========================================================================
function draw_eye_diagram(v_diff_signal, samples_per_bit, time_per_bit, plot_title, trace_color, y_limits, badge_text)
    samples_per_eye = 2 * samples_per_bit; % 2 Unit Intervals (2 UI) per eye trace
    num_traces = floor((length(v_diff_signal) - samples_per_eye) / samples_per_bit) + 1;
    eye_t = (0:samples_per_eye-1) * (time_per_bit / samples_per_bit);

    cla;
    hold on;
    for k = 1:num_traces
        start_idx = (k - 1) * samples_per_bit + 1;
        end_idx   = start_idx + samples_per_eye - 1;
        eye_segment = v_diff_signal(start_idx:end_idx);
        plot(eye_t, eye_segment, 'Color', trace_color, 'LineWidth', 0.9);
    end
    yline(0, 'k--', 'LineWidth', 1.0);
    hold off;
    grid on;
    xlim([0, 2 * time_per_bit]);
    ylim(y_limits);
    title(plot_title, 'FontSize', 10, 'FontWeight', 'bold');
    xlabel('Time (ns) [2 UI Window]');
    ylabel('V_{diff} (V)');
    if nargin >= 7 && ~isempty(badge_text)
        add_plot_badge(badge_text);
    end
end

%% ========================================================================
%  Sub-function 5: In-Plot Label Badge (Preset & Reflection Status)
%  ========================================================================
function add_plot_badge(label_text)
    text(0.02, 0.95, label_text, ...
         'Units', 'normalized', ...
         'VerticalAlignment', 'top', ...
         'HorizontalAlignment', 'left', ...
         'BackgroundColor', [1 1 1], ...
         'EdgeColor', [0.35 0.35 0.35], ...
         'Margin', 2, ...
         'FontSize', 8, ...
         'FontWeight', 'bold');
end
