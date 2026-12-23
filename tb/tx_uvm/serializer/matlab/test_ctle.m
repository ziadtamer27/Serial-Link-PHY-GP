% TEST_CTLE
% Verification & demonstration script for the Hybrid A+D CTLE (1-zero, 2-pole).
%
% Connects directly to the existing channel_effect.m (no existing files modified)
% and demonstrates all requirements from the Dec 16, 2026 Teams meeting:
%   1) Multi-attenuation sweep (3, 10, 15, 20, 25, 30 dB @ f_nyq = 500 MHz)
%      comparing Raw Channel vs. Best Preset (Mode D) vs. Exact fz=fc (Mode A).
%   2) 25 dB Channel Demo: Raw vs. Under-equalized vs. Optimal vs. Over-equalized
%      (Bode response, time waveform, and eye diagrams).
%   3) Control Sweep: Eye Height vs. Preset (0..15) and vs. 8-bit fz_code (0..255)
%      showing the clean tuning peak for future Phase 2 digital adaptation.
%   4) Full 16-row Hybrid A+D Lookup Table printout (for Verilog/UVM teammates).
%   5) Optional check with reflections enabled (uses total_tx_p/n from channel_effect).

clc;
clear;
close all;

%% 1. Simulation Configuration (matches existing repo conventions)
rng(42);                          % Reproducible random NRZ bit stream
num_bits        = 240;            % Enough UIs for clean, statistical eye diagrams
skip_bits       = 30;             % Ignore initial filter settling bits in eye metrics
samples_per_bit = 50;             % Same as calc_diff2.m
time_per_bit    = 1.0;            % 1 ns/bit -> 1 Gb/s -> f_nyq = 500 MHz
v_cm            = 1.2;            % Same as calc_diff2.m
v_od            = 0.4;            % Same as calc_diff2.m (differential +/- 0.4 V)

bit_rate = 1 / (time_per_bit * 1e-9);
f_nyq    = bit_rate / 2;          % 500 MHz
Fs       = samples_per_bit / (time_per_bit * 1e-9); % 50 GHz

% Random NRZ bits {0, 1} -> {-1, +1} (no TX FFE: proves RX CTLE works independently)
bits    = randi([0 1], 1, num_bits);
nrz     = 2 * bits - 1;
raw_p   = v_cm + (v_od / 2) * repelem(nrz, samples_per_bit);
raw_n   = v_cm - (v_od / 2) * repelem(nrz, samples_per_bit);
t_ns    = (0:length(raw_p)-1) * (time_per_bit / samples_per_bit);

% Output directory for saved figures & summary CSV
out_dir = fullfile(fileparts(mfilename('fullpath')), 'saved_plots', 'ctle');
if ~exist(out_dir, 'dir')
    mkdir(out_dir);
end

%% 2. Print the Complete 16-Row Hybrid A+D Lookup Table
fprintf('====================================================================================\n');
fprintf('  HYBRID A+D CTLE LOOKUP TABLE (1-zero, 2-pole | fp1 = %.0f MHz, fp2 = %.0f MHz)\n', ...
        f_nyq/1e6, 3*f_nyq/1e6);
fprintf('====================================================================================\n');
fprintf('  Preset | 4-bit | Target | Ideal fz (MHz) | fz_code | 8-bit    | Actual fz | Boost@fnyq\n');
fprintf('------------------------------------------------------------------------------------\n');
lut_tbl = ctle_lut('table', [], f_nyq, f_nyq, 3*f_nyq, 0);
for k = 1:16
    r = lut_tbl(k);
    fprintf('    P%-2d  | %s  | %2d dB  |     %6.2f     |   %3d   | %s | %6.2f MHz|  +%5.2f dB\n', ...
            r.preset, r.preset_bin, r.target_boost_dB, r.ideal_fz_hz/1e6, ...
            r.fz_code, r.fz_bin, r.fz_hz/1e6, r.actual_boost_dB);
end
fprintf('====================================================================================\n\n');

%% 3. Test 1 — Multi-Attenuation Sweep (3, 10, 15, 20, 25, 30 dB)
atten_list = [3, 10, 15, 20, 25, 30];
n_att      = length(atten_list);

raw_eh   = zeros(1, n_att);
raw_ew   = zeros(1, n_att);
raw_er   = zeros(1, n_att);
bestD_p  = zeros(1, n_att);
bestD_eh = zeros(1, n_att);
bestD_ew = zeros(1, n_att);
bestD_er = zeros(1, n_att);
bestD_fz = zeros(1, n_att);
bestD_c  = zeros(1, n_att);
pzA_eh   = zeros(1, n_att);
pzA_ew   = zeros(1, n_att);
pzA_er   = zeros(1, n_att);
pzA_c    = zeros(1, n_att);
fc_list  = zeros(1, n_att);

fprintf('================================================================================================================\n');
fprintf('  TEST 1: MULTI-ATTENUATION RESULTS (Without Reflections — Best Preset Chosen by Normalized EyeH/Vpp)\n');
fprintf('================================================================================================================\n');
fprintf('  Loss  | fc (MHz) | Raw EyeH (Ratio) | Best Preset (D) | Mode D EyeH (Ratio) | fz=fc (A) Code | Mode A EyeH (Ratio)\n');
fprintf('----------------------------------------------------------------------------------------------------------------\n');

for i = 1:n_att
    att = atten_list(i);
    fc  = f_nyq / sqrt(10^(att/10) - 1);
    fc_list(i) = fc;

    % Pass through existing channel_effect.m
    [ch_p, ch_n, ch_vd] = channel_effect(raw_p, raw_n, v_cm, samples_per_bit, time_per_bit, att);
    m_raw = ctle_eye_metrics(ch_vd, samples_per_bit, skip_bits);
    raw_eh(i) = m_raw.eye_height_V;
    raw_ew(i) = m_raw.eye_width_UI;
    raw_er(i) = m_raw.eye_ratio;

    % Sweep all 16 Presets (Mode D) and pick maximum NORMALIZED eye opening (EyeH / Vpp).
    % Using EyeH/Vpp prevents artificial gain blow-up from over-boosting presets!
    best_r = -1;
    for pr = 0:15
        [~, ~, eq_vd, info_d] = ctle_effect(ch_p, ch_n, v_cm, samples_per_bit, time_per_bit, 'preset', pr);
        m_d = ctle_eye_metrics(eq_vd, samples_per_bit, skip_bits);
        if m_d.eye_ratio > best_r
            best_r       = m_d.eye_ratio;
            bestD_p(i)   = pr;
            bestD_eh(i)  = m_d.eye_height_V;
            bestD_ew(i)  = m_d.eye_width_UI;
            bestD_er(i)  = m_d.eye_ratio;
            bestD_fz(i)  = info_d.fz_hz;
            bestD_c(i)   = info_d.fz_code;
        end
    end

    % Mode A: Exact quantized pole-zero cancellation (fz_code nearest to fc)
    c_fc = ctle_lut('fz2code', fc, f_nyq, f_nyq, 3*f_nyq, 0);
    [~, ~, eq_vd_a] = ctle_effect(ch_p, ch_n, v_cm, samples_per_bit, time_per_bit, 'fz_code', c_fc);
    m_a = ctle_eye_metrics(eq_vd_a, samples_per_bit, skip_bits);
    pzA_c(i)  = c_fc;
    pzA_eh(i) = m_a.eye_height_V;
    pzA_ew(i) = m_a.eye_width_UI;
    pzA_er(i) = m_a.eye_ratio;

    fprintf('  %2d dB |  %6.2f  | %0.3fV (%5.1f%%)  |   P%-2d (c=%3d)   | %0.3fV (%5.1f%%)     |  c=%3d (%5.1f) | %0.3fV (%5.1f%%)\n', ...
            att, fc/1e6, raw_eh(i), 100*raw_er(i), bestD_p(i), bestD_c(i), bestD_eh(i), 100*bestD_er(i), ...
            c_fc, ctle_lut('code2fz', c_fc, f_nyq, f_nyq, 3*f_nyq, 0)/1e6, pzA_eh(i), 100*pzA_er(i));
end
fprintf('================================================================================================================\n\n');

%% 4. Test 2 — Professor's 25 dB Demo (Raw vs. Under vs. Best vs. Over)
att_demo = 25;
fc_demo  = f_nyq / sqrt(10^(att_demo/10) - 1);
[ch_p25, ch_n25, ch_vd25, tot_p25, tot_n25, tot_vd25] = ...
    channel_effect(raw_p, raw_n, v_cm, samples_per_bit, time_per_bit, att_demo);

% Pick best preset for 25 dB from sweep results
idx25 = find(atten_list == att_demo, 1);
p_opt   = bestD_p(idx25);
p_under = max(0, p_opt - 6);
p_over  = min(15, p_opt + 3);
if p_over == p_opt, p_under = max(0, p_opt - 8); p_over = min(15, p_opt); end
p_under_demo = 4;    % 8 dB boost (clearly under-equalized on 25 dB)
p_over_demo  = 15;   % 30 dB boost (over-equalized if p_opt < 15)
c_exact25    = ctle_lut('fz2code', fc_demo, f_nyq, f_nyq, 3*f_nyq, 0);

[~, ~, eq_under, info_under] = ctle_effect(ch_p25, ch_n25, v_cm, samples_per_bit, time_per_bit, 'preset', p_under_demo);
[~, ~, eq_opt,   info_opt]   = ctle_effect(ch_p25, ch_n25, v_cm, samples_per_bit, time_per_bit, 'preset', p_opt);
[~, ~, eq_exact, info_exact] = ctle_effect(ch_p25, ch_n25, v_cm, samples_per_bit, time_per_bit, 'fz_code', c_exact25);
[~, ~, eq_over,  info_over]  = ctle_effect(ch_p25, ch_n25, v_cm, samples_per_bit, time_per_bit, 'preset', p_over_demo);

m_raw25   = ctle_eye_metrics(ch_vd25,  samples_per_bit, skip_bits);
m_under25 = ctle_eye_metrics(eq_under, samples_per_bit, skip_bits);
m_opt25   = ctle_eye_metrics(eq_opt,   samples_per_bit, skip_bits);
m_exact25 = ctle_eye_metrics(eq_exact, samples_per_bit, skip_bits);
m_over25  = ctle_eye_metrics(eq_over,  samples_per_bit, skip_bits);

% Also show mistuned Mode A left/right (shift fz_code by -20 / +40 around exact)
c_left  = max(0,   c_exact25 - 25);
c_right = min(255, c_exact25 + 45);
[~, ~, eq_left,  info_left]  = ctle_effect(ch_p25, ch_n25, v_cm, samples_per_bit, time_per_bit, 'fz_code', c_left);
[~, ~, eq_right, info_right] = ctle_effect(ch_p25, ch_n25, v_cm, samples_per_bit, time_per_bit, 'fz_code', c_right);
m_left25  = ctle_eye_metrics(eq_left,  samples_per_bit, skip_bits);
m_right25 = ctle_eye_metrics(eq_right, samples_per_bit, skip_bits);

fprintf('====================================================================================\n');
fprintf('  TEST 2: 25 dB CHANNEL DEMO (fc = %.2f MHz | TX Vod = +/-%.2f V = %.2f Vpp)\n', ...
        fc_demo/1e6, v_od, 2*v_od);
fprintf('====================================================================================\n');
fprintf('  Raw Channel (no CTLE)                  : EyeH = %0.3f V | Vpp = %0.3f V | EyeH/Vpp = %5.1f%%\n', m_raw25.eye_height_V,   m_raw25.v_pp_V,   100*m_raw25.eye_ratio);
fprintf('  Under-equalized  P%-2d (c=%3d, %5.1fMHz) : EyeH = %0.3f V | Vpp = %0.3f V | EyeH/Vpp = %5.1f%%\n', p_under_demo, info_under.fz_code, info_under.fz_hz/1e6, m_under25.eye_height_V, m_under25.v_pp_V, 100*m_under25.eye_ratio);
fprintf('  Optimal Preset   P%-2d (c=%3d, %5.1fMHz) : EyeH = %0.3f V | Vpp = %0.3f V | EyeH/Vpp = %5.1f%%\n', p_opt,        info_opt.fz_code,   info_opt.fz_hz/1e6,   m_opt25.eye_height_V,   m_opt25.v_pp_V,   100*m_opt25.eye_ratio);
fprintf('  Exact fz=fc (A)  c=%-3d (%5.1f MHz)    : EyeH = %0.3f V | Vpp = %0.3f V | EyeH/Vpp = %5.1f%%\n', c_exact25,    info_exact.fz_hz/1e6,                     m_exact25.eye_height_V, m_exact25.v_pp_V, 100*m_exact25.eye_ratio);
fprintf('  Mistuned LOW (A) c=%-3d (%5.1f MHz)    : EyeH = %0.3f V | Vpp = %0.3f V | EyeH/Vpp = %5.1f%%\n', c_left,       info_left.fz_hz/1e6,                      m_left25.eye_height_V,  m_left25.v_pp_V,  100*m_left25.eye_ratio);
fprintf('  Mistuned HIGH(A) c=%-3d (%5.1f MHz)    : EyeH = %0.3f V | Vpp = %0.3f V | EyeH/Vpp = %5.1f%%\n', c_right,      info_right.fz_hz/1e6,                     m_right25.eye_height_V, m_right25.v_pp_V, 100*m_right25.eye_ratio);
fprintf('  Over-equalized   P15 (c=%3d, %5.1fMHz) : EyeH = %0.3f V | Vpp = %0.3f V | EyeH/Vpp = %5.1f%%\n', info_over.fz_code, info_over.fz_hz/1e6, m_over25.eye_height_V, m_over25.v_pp_V, 100*m_over25.eye_ratio);
fprintf('====================================================================================\n\n');

% Quick reflection test on 25 dB channel
m_refl_raw = ctle_eye_metrics(tot_vd25, samples_per_bit, skip_bits);
[~, ~, eq_refl_opt]   = ctle_effect(tot_p25, tot_n25, v_cm, samples_per_bit, time_per_bit, 'preset', p_opt);
[~, ~, eq_refl_exact] = ctle_effect(tot_p25, tot_n25, v_cm, samples_per_bit, time_per_bit, 'fz_code', c_exact25);
m_refl_opt   = ctle_eye_metrics(eq_refl_opt,   samples_per_bit, skip_bits);
m_refl_exact = ctle_eye_metrics(eq_refl_exact, samples_per_bit, skip_bits);

fprintf('  TEST 4 (With Reflections on 25 dB, gamma_L=0.6, gamma_S=0.5):\n');
fprintf('    Raw Channel + Reflections          : EyeH = %0.3f V | EyeW = %0.2f UI\n', m_refl_raw.eye_height_V,   m_refl_raw.eye_width_UI);
fprintf('    After CTLE P%-2d + Reflections       : EyeH = %0.3f V | EyeW = %0.2f UI\n', p_opt, m_refl_opt.eye_height_V, m_refl_opt.eye_width_UI);
fprintf('    After CTLE fz=fc (c=%d) + Refl.    : EyeH = %0.3f V | EyeW = %0.2f UI\n\n', c_exact25, m_refl_exact.eye_height_V, m_refl_exact.eye_width_UI);

%% 5. Plot 1 — 25 dB Eye Diagrams (Raw vs Under vs Best Preset vs Over-Equalized)
fig1 = figure('Name', 'CTLE 25dB Eye Diagrams', 'Color', 'w', 'Position', [80 80 1200 720]);
tiledlayout(2, 2, 'TileSpacing', 'compact', 'Padding', 'compact');

plot_eye_panel(ch_vd25,  samples_per_bit, time_per_bit, skip_bits, ...
    sprintf('1. Raw 25 dB Channel (No CTLE)\nEyeH = %.3f V | EyeH/Vpp = %.1f%%', m_raw25.eye_height_V, 100*m_raw25.eye_ratio), [0.75 0.25 0.20], 0.55);
plot_eye_panel(eq_under, samples_per_bit, time_per_bit, skip_bits, ...
    sprintf('2. Under-Equalized — P%d (fz=%.1f MHz)\nEyeH = %.3f V | EyeH/Vpp = %.1f%%', p_under_demo, info_under.fz_hz/1e6, m_under25.eye_height_V, 100*m_under25.eye_ratio), [0.85 0.50 0.05], 0.55);
plot_eye_panel(eq_opt,   samples_per_bit, time_per_bit, skip_bits, ...
    sprintf('3. Best Preset (Mode D) — P%d (c=%d, fz=%.1f MHz)\nEyeH = %.3f V | EyeH/Vpp = %.1f%%', p_opt, info_opt.fz_code, info_opt.fz_hz/1e6, m_opt25.eye_height_V, 100*m_opt25.eye_ratio), [0.06 0.46 0.43], 0.65);
plot_eye_panel(eq_exact, samples_per_bit, time_per_bit, skip_bits, ...
    sprintf('4. Exact fz = fc (Mode A) — c=%d (fz=%.1f MHz)\nEyeH = %.3f V | EyeH/Vpp = %.1f%%', c_exact25, info_exact.fz_hz/1e6, m_exact25.eye_height_V, 100*m_exact25.eye_ratio), [0.12 0.35 0.62], 0.55);

sgtitle('25 dB Channel (fc = 28.2 MHz, 1 Gb/s NRZ) — RX CTLE Eye Diagram Comparison', 'FontWeight', 'bold', 'FontSize', 13);
disable_toolbars(fig1);
exportgraphics(fig1, fullfile(out_dir, 'CTLE_25dB_Eye_Comparison.png'), 'Resolution', 200);

%% 6. Plot 2 — Bode Response + Time-Domain Waveform (25 dB)
fig2 = figure('Name', 'CTLE 25dB Bode and Waveform', 'Color', 'w', 'Position', [100 100 1220 500]);
tiledlayout(1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');

% Bode magnitude
nexttile;
f_vec = logspace(6, log10(3e9), 800);
s_vec = 1j * 2 * pi * f_vec;
wc25  = 2 * pi * fc_demo;
H_ch  = wc25 ./ (s_vec + wc25);
H_opt = polyval(info_opt.num_s, s_vec) ./ polyval(info_opt.den_s, s_vec);
H_ex  = polyval(info_exact.num_s, s_vec) ./ polyval(info_exact.den_s, s_vec);

semilogx(f_vec/1e6, 20*log10(abs(H_ch)),         '--', 'LineWidth', 1.6, 'Color', [0.5 0.5 0.5], 'DisplayName', 'Channel H_{ch} (-25 dB @ 500 MHz)'); hold on;
semilogx(f_vec/1e6, 20*log10(abs(H_opt)),        '-',  'LineWidth', 1.6, 'Color', [0.06 0.46 0.43], 'DisplayName', sprintf('CTLE P%d (fz=%.1f MHz)', p_opt, info_opt.fz_hz/1e6));
semilogx(f_vec/1e6, 20*log10(abs(H_ch.*H_opt)),  '-',  'LineWidth', 2.0, 'Color', [0.09 0.17 0.29], 'DisplayName', sprintf('Combined (P%d)', p_opt));
semilogx(f_vec/1e6, 20*log10(abs(H_ch.*H_ex)),   '-.', 'LineWidth', 1.8, 'Color', [0.12 0.35 0.62], 'DisplayName', sprintf('Combined (fz=fc, c=%d)', c_exact25));
xline(f_nyq/1e6, ':', 'Color', [0.71 0.33 0.04], 'LineWidth', 1.3, 'DisplayName', 'f_{nyq} = 500 MHz');
yline(0, '-', 'Color', [0.8 0.8 0.8], 'HandleVisibility', 'off');
grid on; xlim([5 3000]); ylim([-35 32]);
xlabel('Frequency (MHz)'); ylabel('Magnitude (dB)');
title('Frequency Response: Channel, CTLE & Combined');
legend('Location', 'southwest', 'FontSize', 8);

% Time-domain slice (30 UIs after settling)
nexttile;
ui_start = skip_bits + 1;
ui_end   = ui_start + 30;
idx_s    = (ui_start - 1)*samples_per_bit + 1;
idx_e    = ui_end * samples_per_bit;
plot(t_ns(idx_s:idx_e), raw_p(idx_s:idx_e) - raw_n(idx_s:idx_e), ':', 'LineWidth', 1.1, 'Color', [0.6 0.6 0.6], 'DisplayName', 'Ideal TX V_{diff}'); hold on;
plot(t_ns(idx_s:idx_e), ch_vd25(idx_s:idx_e),  '-', 'LineWidth', 1.4, 'Color', [0.75 0.25 0.20], 'DisplayName', 'After 25 dB Channel');
plot(t_ns(idx_s:idx_e), eq_exact(idx_s:idx_e), '-', 'LineWidth', 1.6, 'Color', [0.12 0.35 0.62], 'DisplayName', sprintf('After CTLE (fz=fc, c=%d)', c_exact25));
plot(t_ns(idx_s:idx_e), eq_opt(idx_s:idx_e),   '-', 'LineWidth', 1.6, 'Color', [0.06 0.46 0.43], 'DisplayName', sprintf('After CTLE (P%d)', p_opt));
grid on; ylim([-0.6 0.6]);
xlabel('Time (ns)'); ylabel('Differential Voltage (V)');
title('Time-Domain Recovery (30 UI Window, 25 dB Channel)');
legend('Location', 'best', 'FontSize', 8);

sgtitle('Hybrid A+D CTLE — Frequency & Time-Domain Validation (25 dB)', 'FontWeight', 'bold', 'FontSize', 13);
disable_toolbars(fig2);
exportgraphics(fig2, fullfile(out_dir, 'CTLE_25dB_Bode_and_Waveform.png'), 'Resolution', 200);

%% 7. Plot 3 — Adaptation Sweep (Normalized EyeH/Vpp vs Preset & vs 8-bit fz_code)
presets_vec = 0:15;
er_preset   = zeros(size(presets_vec));
for k = 1:length(presets_vec)
    [~, ~, eq_k] = ctle_effect(ch_p25, ch_n25, v_cm, samples_per_bit, time_per_bit, 'preset', presets_vec(k));
    mk = ctle_eye_metrics(eq_k, samples_per_bit, skip_bits);
    er_preset(k) = 100 * mk.eye_ratio;
end

codes_vec = 0:4:255;
er_code   = zeros(size(codes_vec));
for k = 1:length(codes_vec)
    [~, ~, eq_k] = ctle_effect(ch_p25, ch_n25, v_cm, samples_per_bit, time_per_bit, 'fz_code', codes_vec(k));
    mk = ctle_eye_metrics(eq_k, samples_per_bit, skip_bits);
    er_code(k) = 100 * mk.eye_ratio;
end

fig3 = figure('Name', 'CTLE Control Sweep', 'Color', 'w', 'Position', [120 120 1220 460]);
tiledlayout(1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');

nexttile;
bar(presets_vec, er_preset, 'FaceColor', [0.06 0.46 0.43], 'EdgeColor', 'none'); hold on;
yline(100*m_raw25.eye_ratio, '--r', 'LineWidth', 1.4, 'Label', 'Raw Channel', 'LabelHorizontalAlignment', 'left');
grid on; xticks(0:15);
xlabel('4-bit Preset Code (Mode D)'); ylabel('Normalized Eye Opening: EyeH / Vpp (%)');
title('Coarse Sweep: Eye Opening vs. Preset (25 dB Channel)');
ylim([0, 100]);

nexttile;
plot(codes_vec, er_code, '-', 'LineWidth', 2.0, 'Color', [0.12 0.35 0.62], 'DisplayName', 'EyeH / Vpp (Mode A)'); hold on;
yline(100*m_raw25.eye_ratio, '--r', 'LineWidth', 1.4, 'DisplayName', 'Raw Channel');
xline(c_exact25, ':', 'Color', [0.71 0.33 0.04], 'LineWidth', 1.6, 'DisplayName', sprintf('fz = fc (code %d)', c_exact25));
grid on; xlim([0 255]); ylim([0, 100]);
xlabel('8-bit Digital Code fz\_code (Mode A)'); ylabel('Normalized Eye Opening: EyeH / Vpp (%)');
title('Fine Sweep: Eye Opening vs. 8-bit fz\_code (25 dB Channel)');
legend('Location', 'northeast', 'FontSize', 8);

sgtitle('Unimodal Tuning Curve for Future Phase 2 Digital Adaptation (25 dB Channel)', 'FontWeight', 'bold', 'FontSize', 13);
disable_toolbars(fig3);
exportgraphics(fig3, fullfile(out_dir, 'CTLE_25dB_Tuning_Sweep.png'), 'Resolution', 200);

%% 8. Plot 4 — Multi-Attenuation Summary (Normalized EyeH/Vpp across 3–30 dB)
fig4 = figure('Name', 'CTLE Multi-Attenuation Summary', 'Color', 'w', 'Position', [140 140 900 470]);
bdata = 100 * [raw_er(:), pzA_er(:), bestD_er(:)];
bh = bar(atten_list, bdata);
bh(1).FaceColor = [0.75 0.25 0.20];
bh(2).FaceColor = [0.12 0.35 0.62];
bh(3).FaceColor = [0.06 0.46 0.43];
grid on;
xlabel('Channel Attenuation at Nyquist = 500 MHz (dB)');
ylabel('Normalized Eye Opening: EyeH / Vpp (%)');
title('CTLE Normalized Eye Opening Across Full Channel Loss Range (3–30 dB, 1 Gb/s NRZ)');
legend('Raw Channel (No CTLE)', 'Mode A (fz = fc exact)', 'Mode D (Best Preset 0–15)', ...
       'Location', 'north', 'Orientation', 'horizontal', 'FontSize', 9);
ylim([0, 116]);

% Annotate best preset above teal bars
for i = 1:n_att
    text(atten_list(i) + 1.15, 100*bestD_er(i) + 2.5, sprintf('P%d', bestD_p(i)), ...
         'HorizontalAlignment', 'center', 'FontSize', 8.5, 'FontWeight', 'bold', 'Color', [0.06 0.46 0.43]);
end
disable_toolbars(fig4);
exportgraphics(fig4, fullfile(out_dir, 'CTLE_MultiAttenuation_Summary.png'), 'Resolution', 200);

%% 9. Save Summary Table as CSV (handy for thesis & teammates)
summary_tbl = table(atten_list(:), fc_list(:)/1e6, raw_eh(:), 100*raw_er(:), ...
    bestD_p(:), bestD_c(:), bestD_fz(:)/1e6, bestD_eh(:), 100*bestD_er(:), ...
    pzA_c(:), pzA_eh(:), 100*pzA_er(:), ...
    'VariableNames', {'Atten_dB', 'fc_MHz', 'Raw_EyeH_V', 'Raw_EyeRatio_Pct', ...
    'Best_Preset_D', 'Best_D_fz_code', 'Best_D_fz_MHz', 'Best_D_EyeH_V', 'Best_D_EyeRatio_Pct', ...
    'Exact_A_fz_code', 'Exact_A_EyeH_V', 'Exact_A_EyeRatio_Pct'});
writetable(summary_tbl, fullfile(out_dir, 'CTLE_Summary_Results.csv'));

fprintf('All CTLE plots and summary CSV saved to: %s\n', out_dir);

%% ========================================================================
%  Local Helper: Plot 2-UI Eye Diagram
%  ========================================================================
function plot_eye_panel(sig, spb, time_per_bit, skip_bits, title_str, col, ylim_abs)
    if nargin < 7 || isempty(ylim_abs), ylim_abs = 0.55; end
    nexttile;
    ui_len = 2 * spb;
    start_idx = skip_bits * spb + 1;
    seg = sig(start_idx:end);
    n_traces = floor((length(seg) - ui_len) / spb);
    t_eye = (0:ui_len-1) * (time_per_bit / spb);
    hold on;
    for k = 0:n_traces-1
        idx = k * spb + (1:ui_len);
        plot(t_eye, seg(idx), 'Color', [col, 0.22], 'LineWidth', 0.8);
    end
    yline(0, '--', 'Color', [0.4 0.4 0.4], 'LineWidth', 0.8);
    grid on;
    xlim([0, 2*time_per_bit]);
    ylim([-ylim_abs, ylim_abs]);
    xlabel('Time (ns) [2 UI]');
    ylabel('V_{diff} (V)');
    title(title_str, 'FontSize', 9.5, 'FontWeight', 'bold');
end

function disable_toolbars(fig_handle)
    axs = findall(fig_handle, 'Type', 'axes');
    for k = 1:length(axs)
        if isprop(axs(k), 'Toolbar') && ~isempty(axs(k).Toolbar)
            axs(k).Toolbar.Visible = 'off';
        end
    end
end
