% Import Data
clear; clc;

% menentukan nama file
subjek_file = 'S1.EDF'; 

% mendapatkan nama subjek untuk otomatisasi penamaan file
[~, subjek] = fileparts(subjek_file); 
disp(['Membaca file ', subjek_file, '...']);

% membaca file menggunakan fungsi readEDF milikmu
[sig, hdr] = readEDF(subjek_file);

% frekuensi sampling yang terbaca dari header EDF
fs_header = hdr.numSamples(1) / hdr.recordDuration;

% nilai awal frekuensi sampling
fs = fs_header;

% Penyesuaian apabila terjadi ketidaksesuaian metadata hasil ekspor EDF
if abs(fs_header - 200) < 1
    warning(['Metadata EDF menunjukkan fs = ' num2str(fs_header) ...
        ' Hz. Berdasarkan spesifikasi sistem akuisisi EEG dan hasil verifikasi data, digunakan fs = 400 Hz untuk proses selanjutnya.']);
    fs = 400;
end

% menggabungkan sinyal ke dalam matriks numerik
data = cell2mat(sig);

% mengambil dan merapikan nama kanal
labels_kanal = matlab.lang.makeValidName(hdr.label);

% menghapus suffix referensi (_A1, _A2, dan _)
labels_kanal = regexprep(labels_kanal,'_A1$','');
labels_kanal = regexprep(labels_kanal,'_A2$','');
labels_kanal = regexprep(labels_kanal,'_$','');

num_channels = length(labels_kanal);

% menampilkan informasi ke Command Window
fprintf('    Jumlah kanal : %d\n', num_channels);
fprintf('    Laju cuplik  : %g Hz\n', fs);
fprintf('    Durasi       : %.1f detik\n', size(data,1)/fs);
fprintf('    Ukuran data  : %d x %d (Sampel x Kanal)\n\n', size(data,1), num_channels);

% proses penyimpanan ke dalam format mat dan .csv
disp('Menyimpan data...');

% menyimpan data dalam format .mat 
nama_mat = [subjek '.mat'];
save(nama_mat, 'data', 'fs', 'labels_kanal', '-v7.3');
fprintf('    Tersimpan: %s\n', nama_mat);

% menyimpan data dalam format .csv
nama_csv = [subjek '.csv'];
T_out = array2table(data, 'VariableNames', labels_kanal);
writetable(T_out, nama_csv);
fprintf('    Tersimpan: %s\n', nama_csv);

% menyimpan data dalam format .png (memvisualisasi 10 detik pertama)
nama_png = [subjek '.png'];
durasi_plot = 10; 
n_plot = min(round(durasi_plot * fs), size(data, 1));
t_plot = (0:n_plot-1)' / fs;

figure('Color', 'w', 'Position', [100 100 900 400]);
plot(t_plot, data(1:n_plot, 1), 'r', 'LineWidth', 1);
grid on;
xlabel('Waktu (s)');
ylabel('Amplitudo (\muV)');
title(sprintf('Sinyal Mentah Kanal %s - %s', labels_kanal{1}, subjek), 'Interpreter', 'none');

% mengekspor ke file PNG
exportgraphics(gcf, nama_png, 'Resolution', 150);
close(gcf);
fprintf('    Tersimpan: %s\n', nama_png);
disp('Tahap Import Data Selesai');

%% ==========================================================
% Sinyal Raw

% identitas subjek
subjek = 'S1';

% Membaca Data
subjek_file = [subjek '.mat'];
load(subjek_file);

% Informasi data
[num_samples, num_channels] = size(data);
fprintf('Jumlah Sampel : %d\n', num_samples);
fprintf('Jumlah Kanal  : %d\n', num_channels);
fprintf('Sampling Rate : %.0f Hz\n\n', fs);

% Desain Bandpass Butterworth
lowFreq  = 1;      % Hz
highFreq = 35;     % Hz
order    = 2;      % orde efektif menjadi 4 untuk bandpass

[b_bp, a_bp] = butter(order,...
                     [lowFreq highFreq]/(fs/2),...
                     'bandpass');

f0 = 50;      % Frekuensi PLN
Q  = 35;      % Quality Factor

wo = f0/(fs/2);
bw = wo/Q;

[b_notch,a_notch] = iirnotch(wo,bw);

% Filtering Seluruh Kanal
disp('Melakukan Filtering...');
data_filtered = zeros(size(data));
for ch = 1:num_channels
    % Ambil satu channel
    x = double(data(:,ch));
    % Bandpass 1–35 Hz
    x = filtfilt(b_bp,a_bp,x);
    % Notch 50 Hz
    x = filtfilt(b_notch,a_notch,x);
    % Simpan hasil
    data_filtered(:,ch) = x;
end
disp('Filtering selesai.');

% Menyimpan Data
% Simpan matlab
nama_mat = [subjek '_raw.mat'];
save(nama_mat,...
    'data',...
    'data_filtered',...
    'fs',...
    'labels_kanal',...
    '-v7.3');

fprintf('File MAT berhasil disimpan : %s\n', nama_mat);

% Simpan CSV
nama_csv = [subjek '_raw.csv'];
T = array2table(data_filtered,...
    'VariableNames',labels_kanal);

writetable(T,nama_csv);
fprintf('File CSV berhasil disimpan : %s\n', nama_csv);
disp('Tahap Filtering Frekuensi Selesai.');

% VISUALISASI PERBANDINGAN FILTERING
nama_png = [subjek '_raw 1 kanal.png'];

channel = 1;          % Kanal yang ditampilkan
durasi_plot = 5;     % Detik

n_plot = min(round(durasi_plot*fs), size(data,1));

t = (0:n_plot-1)/fs;

figure('Color','w',...
       'Position',[100 100 1000 600]);

subplot(2,1,1)
plot(t,data(1:n_plot,channel),...
    'r','LineWidth',1);
title(['Raw EEG - ' labels_kanal{channel}]);
ylabel('Amplitudo (\muV)');
grid on;

subplot(2,1,2)
plot(t,data_filtered(1:n_plot,channel),...
    'b','LineWidth',1);
title(['Raw EEG - ' labels_kanal{channel}]);

xlabel('Waktu (s)');
ylabel('Amplitudo (\muV)');
grid on;
exportgraphics(gcf,nama_png,'Resolution',150);

fprintf('Visualisasi berhasil disimpan : %s\n',nama_png);

% VISUALISASI 32 KANAL
nama_png = [subjek '_raw 32 kanal.png'];

durasi_plot = 5;
n_plot = min(round(durasi_plot*fs), size(data_filtered,1));
t = (0:n_plot-1)/fs;

figure('Color','w',...
       'Position',[50 50 1400 900]);
hold on

% Menentukan offset antar kanal
offset = 100;
for ch = 1:num_channels
    y = data_filtered(1:n_plot,ch) + (num_channels-ch)*offset;
    plot(t,...
         y,...
         'k',...
         'LineWidth',0.7);
end

% Label Kanal
yticks((0:num_channels-1)*offset);
yticklabels(flip(labels_kanal));
xlabel('Waktu (s)','FontSize',12);
ylabel('Kanal EEG','FontSize',12);
title('Raw Data',...
      'FontWeight','bold');
grid on
box on

xlim([0 durasi_plot]);
set(gca,'FontSize',10);
exportgraphics(gcf,...
               nama_png,...
               'Resolution',150);
fprintf('Visualisasi berhasil disimpan : %s\n',nama_png);

%% ==========================================================
% Filtering Domain Waktu [Median Filter]

% identitas subjek
subjek = 'S1';

% Membaca Data
subjek_file = [subjek '_raw.mat'];
load(subjek_file);

% Informasi Data
[num_samples, num_channels] = size(data_filtered);

fprintf('Jumlah Sampel : %d\n', num_samples);
fprintf('Jumlah Kanal  : %d\n', num_channels);
fprintf('Sampling Rate : %.0f Hz\n\n', fs);

% Parameter Median Filter
window_size = 5;

% Filtering Seluruh Kanal
data_median = zeros(size(data_filtered));

for ch = 1:num_channels
    % Ambil satu kanal
    x = data_filtered(:, ch);

    % Median Filter
    x = medfilt1(x, window_size);

    % Simpan hasil
    data_median(:, ch) = x;
end

% Menyimpan Data
% Simpan MAT
nama_mat = [subjek '_median.mat'];
save(nama_mat,...
    'data',...
    'data_filtered',...
    'data_median',...
    'fs',...
    'labels_kanal',...
    '-v7.3');
fprintf('File MAT berhasil disimpan : %s\n', nama_mat);

% Simpan CSV
nama_csv = [subjek '_median.csv'];
T = array2table(data_median,...
    'VariableNames', labels_kanal);

writetable(T, nama_csv);
fprintf('File CSV berhasil disimpan : %s\n', nama_csv);
disp('Tahap Filtering Domain Waktu Selesai.');

% VISUALISASI PERBANDINGAN
nama_png = [subjek '_median filter 1 kanal.png'];
channel = 1;
durasi_plot = 10;
n_plot = min(round(durasi_plot * fs), size(data_filtered,1));
t = (0:n_plot-1) / fs;

figure('Color','w',...
       'Position',[100 100 1000 800]);

subplot(3,1,1)
plot(t, data(1:n_plot,channel),...
    'r','LineWidth',1);
title(['Raw EEG - ' labels_kanal{channel}]);
ylabel('Amplitudo (\muV)');
grid on;

subplot(3,1,2)
plot(t, data_filtered(1:n_plot,channel),...
    'b','LineWidth',1);
title('Raw Data');
ylabel('Amplitudo (\muV)');
grid on;

subplot(3,1,3)
plot(t, data_median(1:n_plot,channel),...
    'k','LineWidth',1);
title('Median Filter');
xlabel('Waktu (s)');
ylabel('Amplitudo (\muV)');
grid on;

exportgraphics(gcf, nama_png, 'Resolution',150);
fprintf('Visualisasi berhasil disimpan : %s\n', nama_png);

% VISUALISASI 32 KANAL
nama_png = [subjek '_median filter 32 kanal.png'];
durasi_plot = 10;
n_plot = min(round(durasi_plot * fs), size(data_median,1));
t = (0:n_plot-1) / fs;

figure('Color','w',...
       'Position',[50 50 1400 900]);
hold on

offset = 100;
for ch = 1:num_channels
    y = data_median(1:n_plot,ch) + (num_channels-ch)*offset;
    plot(t,...
         y,...
         'k',...
         'LineWidth',0.7);
end

yticks((0:num_channels-1)*offset);
yticklabels(flip(labels_kanal));

xlabel('Waktu (s)','FontSize',12);
ylabel('Kanal EEG','FontSize',12);

title('Median Filter EEG',...
      'FontWeight','bold');

grid on;
box on;

xlim([0 durasi_plot]);
set(gca,'FontSize',10);

exportgraphics(gcf,...
               nama_png,...
               'Resolution',150);
fprintf('Visualisasi berhasil disimpan : %s\n', nama_png);

%% ==========================================================
% Bandpass Filter 8-30 Hz

% identitas subjek
subjek = 'S1';

% Membaca Data
subjek_file = [subjek '_median.mat'];
load(subjek_file);

% Menggunakan hasil Median Filter
data_input = data_median;
[num_samples, num_channels] = size(data_input);

fprintf('Jumlah Sampel : %d\n', num_samples);
fprintf('Jumlah Kanal  : %d\n', num_channels);
fprintf('Sampling Rate : %.0f Hz\n\n', fs);

% Desain Bandpass Butterworth
lowFreq  = 8;
highFreq = 30;
order    = 2;

[b_bp,a_bp] = butter(order,...
    [lowFreq highFreq]/(fs/2),...
    'bandpass');

% Desain Notch Filter
f0 = 50;
Q  = 35;

wo = f0/(fs/2);
bw = wo/Q;
[b_notch,a_notch] = iirnotch(wo,bw);

% Filtering
data_bandpass2 = zeros(size(data_input));

for ch = 1:num_channels
    x = double(data_input(:,ch));
    % Bandpass 8-30 Hz
    x = filtfilt(b_bp,a_bp,x);
    % Notch 50 Hz
    x = filtfilt(b_notch,a_notch,x);
    data_bandpass2(:,ch) = x;

end

% Menyimpan MAT
nama_mat = [subjek '_bandpass.mat'];
save(nama_mat,...
    'data',...
    'data_filtered',...
    'data_median',...
    'data_bandpass2',...
    'fs',...
    'labels_kanal',...
    '-v7.3');

fprintf('MAT tersimpan : %s\n',nama_mat);

% Menyimpan CSV
nama_csv = [subjek '_bandpass.csv'];
T = array2table(data_bandpass2,...
    'VariableNames',labels_kanal);

writetable(T,nama_csv);
fprintf('CSV tersimpan : %s\n',nama_csv);

% Visualisasi 1 Kanal
nama_png = [subjek '_bandpas 1 kanal.png'];
channel = 1;
durasi_plot = 5;
n_plot = min(round(durasi_plot*fs),size(data_input,1));
t = (0:n_plot-1)/fs;

figure('Color','w',...
       'Position',[100 100 1000 600]);

subplot(2,1,1)
plot(t,...
    data_input(1:n_plot,channel),...
    'r',...
    'LineWidth',1);

title(['Sinyal Sebelum Bandpass 8-30 Hz - ' labels_kanal{channel}])
ylabel('Amplitudo (\muV)')
grid on

subplot(2,1,2)
plot(t,...
    data_bandpass2(1:n_plot,channel),...
    'b',...
    'LineWidth',1);

title(['Sinyal Setelah Bandpass 8-30 Hz - ' labels_kanal{channel}])
xlabel('Waktu (s)')
ylabel('Amplitudo (\muV)')
grid on

exportgraphics(gcf,nama_png,'Resolution',150);
fprintf('PNG tersimpan : %s\n',nama_png);

% Visualisasi 32 Kanal
nama_png = [subjek '_bandpass 32 kanal.png'];
figure('Color','w',...
       'Position',[50 50 1400 900]);
hold on

offset = 100;
for ch = 1:num_channels
    y = data_bandpass2(1:n_plot,ch) + (num_channels-ch)*offset;
    plot(t,...
         y,...
         'k',...
         'LineWidth',0.7);
end

yticks((0:num_channels-1)*offset)
yticklabels(flip(labels_kanal))

xlabel('Waktu (s)')
ylabel('Kanal EEG')
title('Sinyal EEG Setelah Bandpass 8-30 Hz')

grid on
box on

xlim([0 durasi_plot])
set(gca,'FontSize',10)

exportgraphics(gcf,...
               nama_png,...
               'Resolution',150);

fprintf('PNG tersimpan : %s\n',nama_png);
disp('Tahap Filtering Kedua Selesai.');

% Visualisasi Domain Frekuensi (FFT)
nama_png = [subjek '_fft bandpass 1 kanal.png'];
channel = 1;
x = data_bandpass2(:,channel);
N = length(x);
Y = fft(x);
P2 = abs(Y/N);
P1 = P2(1:floor(N/2)+1);
P1(2:end-1) = 2*P1(2:end-1);
f = fs*(0:floor(N/2))/N;

figure('Color','w',...
       'Position',[100 100 1000 500]);
plot(f,...
     P1,...
     'b',...
     'LineWidth',1.2);

xlabel('Frekuensi (Hz)');
ylabel('Magnitude');
title(['Spektrum Frekuensi - ' labels_kanal{channel}]);
grid on;

xlim([8 30]);
exportgraphics(gcf,...
               nama_png,...
               'Resolution',150);
fprintf('PNG tersimpan : %s\n',nama_png);

% Visualisasi FFT 32 Kanal
nama_png = [subjek '_fft bandpass 32 kanal.png'];
figure('Color','w',...
       'Position',[50 50 1400 900]);
hold on
offset = 0.15;    % Jarak antar kanal

for ch = 1:num_channels
    % Data tiap kanal
    x = data_bandpass2(:,ch);

    % FFT
    N = length(x);
    Y = fft(x);

    P2 = abs(Y/N);
    P1 = P2(1:floor(N/2)+1);
    P1(2:end-1) = 2*P1(2:end-1);

    f = fs*(0:floor(N/2))/N;
    % Plot dengan offset
    plot(f,...
         P1 + (num_channels-ch)*offset,...
         'k',...
         'LineWidth',0.8);
end

yticks((0:num_channels-1)*offset)
yticklabels(flip(labels_kanal))

xlabel('Frekuensi (Hz)')
ylabel('Kanal EEG')
title('Spektrum Frekuensi EEG Setelah Bandpass')
grid on
box on

xlim([8 30])
set(gca,'FontSize',10)
exportgraphics(gcf,...
               nama_png,...
               'Resolution',150);
fprintf('PNG tersimpan : %s\n',nama_png);

%% ==========================================================
% Penghapusan Kanal O1, O2, PG1, dan PG2

% identitas subjek
subjek = 'S1';

% Membaca Data
subjek_file = [subjek '_bandpass.mat'];
load(subjek_file);

% Daftar kanal yang akan dihapus
channel_hapus = {'O1','O2','PG1','PG2'};

% Mencari indeks kanal
idx_hapus = ismember(labels_kanal,channel_hapus);

disp('Kanal yang dihapus :');
disp(labels_kanal(idx_hapus));

% Menghapus kanal dari data
data_selected = data_bandpass2(:,~idx_hapus);

% Menghapus label kanal
labels_selected = labels_kanal(~idx_hapus);

% Informasi hasil
num_channels = size(data_selected,2);

fprintf('\nJumlah kanal sebelum seleksi : %d\n',length(labels_kanal));
fprintf('Jumlah kanal setelah seleksi : %d\n',num_channels);
disp('Daftar kanal yang digunakan :');
disp(labels_selected');

% Menyimpan File MAT
nama_mat = [subjek '_selected_channel.mat'];
save(nama_mat,...
    'data_selected',...
    'labels_selected',...
    'fs',...
    '-v7.3');
fprintf('\nMAT tersimpan : %s\n',nama_mat);

% Menyimpan CSV
nama_csv = [subjek '_selected_channel.csv'];
T = array2table(data_selected,...
    'VariableNames',labels_selected);

writetable(T,nama_csv);
fprintf('CSV tersimpan : %s\n',nama_csv);
disp('Penghapusan kanal selesai.');

% Visualisasi 28 Kanal
nama_png = [subjek '_selected channel 28.png'];

figure('Color','w',...
       'Position',[50 50 1400 900]);
hold on

offset = 100;
durasi_plot = 5;
n_plot = min(round(durasi_plot*fs),size(data_selected,1));
t = (0:n_plot-1)/fs;

for ch = 1:num_channels
    y = data_selected(1:n_plot,ch) + (num_channels-ch)*offset;
    plot(t,...
         y,...
         'k',...
         'LineWidth',0.7);
end

yticks((0:num_channels-1)*offset)
yticklabels(flip(labels_selected))
xlabel('Waktu (s)')
ylabel('Kanal EEG')
title('Sinyal EEG Setelah Penghapusan Kanal O1, O2, PG1, dan PG2')
grid on
box on

xlim([0 durasi_plot])
set(gca,'FontSize',10)
exportgraphics(gcf,...
               nama_png,...
               'Resolution',150);
fprintf('PNG tersimpan : %s\n',nama_png);

%% ==========================================================
% Segmentasi EEG Berdasarkan Stimulus Digit Span

% identitas subjek
subjek = 'S1';

% Membaca Data
subjek_file = [subjek '_selected_channel.mat'];
load(subjek_file);

data_segmentasi = data_selected;
[num_samples,num_channels] = size(data_segmentasi);

fprintf('Jumlah Sampel : %d\n',num_samples);
fprintf('Jumlah Kanal  : %d\n',num_channels);
fprintf('Sampling Rate : %.0f Hz\n\n',fs);

% Parameter Digit Span
durasi_level = [1 1.5 2 2.5 3 3.5 4 4.5];
baseline = 3;
jeda = 0.5;
finish = 0.5;

% Segmentasi
segmen = struct;
T = table();
t = baseline;
nomor_segmen = 1;

for level = 1:8
    for percobaan = 1:2
        mulai = t;
        selesai = mulai + durasi_level(level);
        sample_awal = floor(mulai*fs)+1;
        sample_akhir = floor(selesai*fs);
        data_segmen = data_segmentasi(sample_awal:sample_akhir,:);

        % Simpan ke Struct
        segmen(nomor_segmen).segmen = nomor_segmen;
        segmen(nomor_segmen).level = level;
        segmen(nomor_segmen).percobaan = percobaan;
        segmen(nomor_segmen).fase = "Stimulus";
        segmen(nomor_segmen).mulai = mulai;
        segmen(nomor_segmen).selesai = selesai;
        segmen(nomor_segmen).durasi = durasi_level(level);
        segmen(nomor_segmen).jumlah_sample = size(data_segmen,1);
        segmen(nomor_segmen).sample_awal = sample_awal;
        segmen(nomor_segmen).sample_akhir = sample_akhir;
        segmen(nomor_segmen).data = data_segmen;

        % Membuat CSV
        n = size(data_segmen,1);
        meta = table(...
            repmat(nomor_segmen,n,1),...
            repmat(level,n,1),...
            repmat(percobaan,n,1),...
            repmat("Stimulus",n,1),...
            repmat(mulai,n,1),...
            repmat(selesai,n,1),...
            (1:n)',...
            'VariableNames',...
            {'Segmen','Level','Percobaan','Fase',...
             'Mulai','Selesai','Sampel'});

        eeg = array2table(data_segmen,...
            'VariableNames',labels_selected);
        T = [T; [meta eeg]];

        % Update Waktu
        t = selesai;

        % Waktu menjawab
        t = t + durasi_level(level);

        % NEXT / Finish
        if ~(level==8 && percobaan==2)
            t = t + jeda;
        else
            t = t + finish;
        end
        nomor_segmen = nomor_segmen + 1;
    end
end
disp('Segmentasi selesai.');

% Simpan MAT
nama_mat = [subjek '_segmentasi.mat'];
save(nama_mat,...
    'segmen',...
    'fs',...
    'labels_selected',...
    '-v7.3');
fprintf('MAT tersimpan : %s\n',nama_mat);

% Simpan CSV
nama_csv = [subjek '_segmentasi.csv'];
writetable(T,nama_csv);
fprintf('CSV tersimpan : %s\n',nama_csv);

% Visualisasi Segmentasi
nama_png = [subjek '_segmentasi.png'];
channel = find(strcmp(labels_selected,'Fp1'));

if isempty(channel)
    channel = 1;
end

figure('Color','w',...
       'Position',[100 100 1600 500]);
hold on

t = (0:size(data_segmentasi,1)-1)/fs;
plot(t,...
     data_segmentasi(:,channel),...
     'b',...
     'LineWidth',0.8);

yl = ylim;
t_plot = baseline;
nomor = 1;

for level = 1:8
    for percobaan = 1:2
        xline(t_plot,...
            'r',...
            'LineWidth',1.2);

        text(t_plot,...
            yl(2)*0.92,...
            num2str(nomor),...
            'Color','r',...
            'FontSize',10,...
            'HorizontalAlignment','center');
        akhir = t_plot + durasi_level(level);

        xline(akhir,...
            'r',...
            'LineWidth',1.2);
        t_plot = akhir;

        % Waktu menjawab
        t_plot = t_plot + durasi_level(level);

        % NEXT / Finish
        if ~(level==8 && percobaan==2)
            t_plot = t_plot + jeda;
        else
            t_plot = t_plot + finish;
        end
        nomor = nomor + 1;
    end
end

xlabel('Waktu (s)',...
       'FontSize',12);
ylabel('Amplitudo (\muV)',...
       'FontSize',12);

title(sprintf('Segmentasi Stimulus Digit Span (%s) - %s',...
      labels_selected{channel},...
      subjek),...
      'FontWeight','bold',...
      'FontSize',16);

legend({'EEG','Batas Segmen'},...
       'Location','northeast');
grid on
box on
exportgraphics(gcf,...
               nama_png,...
               'Resolution',150);

fprintf('Visualisasi tersimpan : %s\n',nama_png);
disp('Tahap Segmentasi Selesai.');

%% ==========================================================
% Labeling Hasil Segmentasi EEG

% identitas subjek
subjek = 'S1';

% Membaca Data
subjek_file = [subjek '_segmentasi.mat'];
load(subjek_file);

disp(['Subjek : ' subjek]);
disp('File segmentasi berhasil dibaca');

% LABEL TES KOGNITIF
% 1 = Benar
% 0 = Salah
label = [
    1 1
    1 1
    1 0
    0 0
    0 0
    0 0
    0 0
    0 0
];

% Memberikan Label
for i = 1:length(segmen)
    lvl = segmen(i).level;
    prc = segmen(i).percobaan;
    status = label(lvl,prc);
    segmen(i).subjek = subjek;
    segmen(i).label = status;

    if status == 1
        segmen(i).jawaban = "Benar";
    else
        segmen(i).jawaban = "Salah";
    end
end
disp('Label berhasil ditambahkan.');

% Simpan MAT
nama_mat = [subjek '_segmentasi_labeled.mat'];
save(nama_mat,...
    'segmen',...
    'fs',...
    'labels_selected',...
    '-v7.3');
fprintf('MAT tersimpan : %s\n',nama_mat);

% Membuat CSV
T = table();
for i = 1:length(segmen)
    eeg = segmen(i).data;
    n = size(eeg,1);

    meta = table(...
        repmat(string(segmen(i).subjek),n,1),...
        repmat(segmen(i).segmen,n,1),...
        repmat(segmen(i).level,n,1),...
        repmat(segmen(i).percobaan,n,1),...
        repmat(string(segmen(i).jawaban),n,1),...
        repmat(segmen(i).label,n,1),...
        repmat(segmen(i).mulai,n,1),...
        repmat(segmen(i).selesai,n,1),...
        (1:n)',...
        'VariableNames',...
        {'Subjek',...
         'Segmen',...
         'Level',...
         'Percobaan',...
         'Jawaban',...
         'Label',...
         'Mulai',...
         'Selesai',...
         'Sampel'});
    dataEEG = array2table(eeg,...
        'VariableNames',labels_selected);
    T = [T; [meta dataEEG]];
end

% Simpan CSV
nama_csv = [subjek '_segmentasi_labeled.csv'];
writetable(T,nama_csv);
fprintf('CSV tersimpan : %s\n',nama_csv);

% Ringkasan
for i = 1:length(segmen)
    fprintf('Segmen %2d | Level %d | Percobaan %d | %-6s | Label = %d\n',...
        segmen(i).segmen,...
        segmen(i).level,...
        segmen(i).percobaan,...
        segmen(i).jawaban,...
        segmen(i).label);
end

% Visualisasi 16 Segmen
nama_png = [subjek '_segmentasi_labeled.png'];
figure('Color','w',...
       'Position',[100 50 1400 1200]);
channel = find(strcmp(labels_selected,'Fp1'));

if isempty(channel)
    channel = 1;
end

for i = 1:length(segmen)
    eeg = segmen(i).data;
    signal = eeg(:,channel);
    t = (0:length(signal)-1)/fs;

    subplot(8,2,i)
    plot(t,...
         signal,...
         'b',...
         'LineWidth',1);
    grid on
    box on

    xlabel('Waktu (s)')
    ylabel('Amplitudo (\muV)')
    huruf = char('a'+segmen(i).percobaan-1);

    if segmen(i).label == 1
        hasil = 'Benar';
    else
        hasil = 'Salah';
    end

    title(sprintf('Item %d%s | %s',...
        segmen(i).level,...
        huruf,...
        hasil),...
        'FontWeight','bold',...
        'FontSize',10);
end

sgtitle(sprintf('16 Segmen Stimulus Digit Span (%s) - %s',...
    labels_selected{channel},...
    subjek),...
    'FontSize',18,...
    'FontWeight','bold');

exportgraphics(gcf,...
               nama_png,...
               'Resolution',300);
fprintf('Visualisasi tersimpan : %s\n',nama_png);