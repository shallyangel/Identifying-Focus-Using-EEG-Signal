% Ekstraksi Fitur EEG
% PSD Welch + Hjorth Parametee

% Identitas Subjek
subjek = 'S1';

% Membaca file segmen fokus
subjek_file = [subjek '_segmentasi_labeled.mat'];
disp(['Membaca file : ' subjek_file]);
load(subjek_file);

disp('        EKSTRAKSI FITUR EEG');
disp('     PSD WELCH + HJORTH');

disp(['Subjek          : ' subjek]);
disp(['Jumlah Segmen   : ' num2str(length(segmen))]);
disp(['Sampling Rate   : ' num2str(fs) ' Hz']);
disp('================================================');

% Parameter PSD Welch
window_length = 256;
window = hamming(window_length);
overlap = 128;
nfft = 512;

alpha_band = [8 13];
beta_band  = [13 30];
total_band = [8 30];

% Informasi Data
jumlahSegmen = length(segmen);
jumlahChannel = length(labels_selected);
fprintf('Jumlah Segmen  : %d\n',jumlahSegmen);
fprintf('Jumlah Kanal   : %d\n',jumlahChannel);

% Membuat tabel output
fiturEEG = table();

% Loop tiap segmen
for i = 1:jumlahSegmen
    fprintf('\n');
    fprintf('====================================================\n');
    fprintf('Memproses Segmen %d dari %d\n',i,jumlahSegmen);
    fprintf('====================================================\n');

    % Metadata
    subjekData  = string(segmen(i).subjek);
    nomorSegmen = segmen(i).segmen;
    level       = segmen(i).level;
    percobaan   = segmen(i).percobaan;
    jawaban     = string(segmen(i).jawaban);
    label       = segmen(i).label;
    mulai       = segmen(i).mulai;
    selesai     = segmen(i).selesai;
    durasi      = segmen(i).durasi;

    % Data EEG
    eeg = segmen(i).data;
    jumlahSample = size(eeg,1);

    % Loop semua kanal
    for ch = 1:jumlahChannel
        kanal = string(labels_selected{ch});
        signal = double(eeg(:,ch));

        % PSD Welch
        [Pxx,f] = pwelch(...
            signal,...
            window,...
            overlap,...
            nfft,...
            fs);

        % Indeks Frekuensi
        idx_alpha = (f>=alpha_band(1)) & (f<=alpha_band(2));
        idx_beta = (f>=beta_band(1)) & (f<=beta_band(2));
        idx_total = (f>=total_band(1)) & (f<=total_band(2));

        % Power Alpha
        power_alpha = trapz(...
            f(idx_alpha),...
            Pxx(idx_alpha));

        % Power beta
        power_beta = trapz(...
            f(idx_beta),...
            Pxx(idx_beta));

        % Total Power
        bandpower_total = trapz(...
            f(idx_total),...
            Pxx(idx_total));

        % Relative Power
        if bandpower_total > 0
            relative_alpha = power_alpha / bandpower_total;
            relative_beta = power_beta / bandpower_total;
        else
            relative_alpha = 0;
            relative_beta = 0;
        end

        % Alpha Beta Ratio
        if power_beta > 0
            ratio_alpha_beta = power_alpha / power_beta;
        else
            ratio_alpha_beta = 0;
        end

        % Activity
        activity = var(signal);

        % Mobility
        dx = diff(signal);
        if var(signal)==0
            mobility = 0;
        else
            mobility = sqrt(var(dx)/var(signal));
        end

        % Complexity
        ddx = diff(dx);
        if var(dx)==0 || mobility==0
            complexity = 0;
        else
            complexity = sqrt(var(ddx)/var(dx))/mobility;
        end

        % Membuat satu baris data
        row = table();

        % Metadata
        row.Subjek = subjekData;
        row.Segmen = nomorSegmen;
        row.Level = level;
        row.Percobaan = percobaan;
        row.Jawaban = jawaban;
        row.Label = label;
        row.Mulai = mulai;
        row.Selesai = selesai;
        row.Durasi = durasi;
        row.JumlahSample = jumlahSample;

        % Kanal
        row.Kanal = kanal;

        % PSD
        row.PowerAlpha = power_alpha;
        row.PowerBeta = power_beta;
        row.BandPowerTotal = bandpower_total;
        row.RelativeAlpha = relative_alpha;
        row.RelativeBeta = relative_beta;
        row.RatioAlphaBeta = ratio_alpha_beta;

        % Hjorth
        row.Activity = activity;
        row.Mobility = mobility;
        row.Complexity = complexity;

        % PSD Lengkap
        row.Frekuensi = {f};
        row.PSD = {Pxx};

        % Gabungkan ke tabel
        fiturEEG = [fiturEEG; row];
        fprintf('Segmen %2d | Kanal %-4s selesai\n',...
            nomorSegmen,...
            char(kanal));
    end
end

% Parameter Welch
parameterWelch = struct();
parameterWelch.window_length = window_length;
parameterWelch.window = window;
parameterWelch.overlap = overlap;
parameterWelch.nfft = nfft;
parameterWelch.alpha_band = alpha_band;
parameterWelch.beta_band = beta_band;
parameterWelch.total_band = total_band;

% Ringkasan
disp(' ');
disp('==============================================');
disp('Ekstraksi PSD dan Hjorth selesai.');
disp('==============================================');
fprintf('Jumlah Segmen  : %d\n',jumlahSegmen);
fprintf('Jumlah Kanal   : %d\n',jumlahChannel);
fprintf('Jumlah Baris   : %d\n',height(fiturEEG));
disp('==============================================');

% Mengurutkan data
fiturEEG = sortrows(...
    fiturEEG,...
    {'Segmen','Kanal'});

% Menampilkan data hasil ekstraksi
disp(' ');
disp('================================================');
disp('5 DATA PERTAMA HASIL EKSTRAKSI');
disp('================================================');
disp(fiturEEG(1:min(5,height(fiturEEG)),:));

% Menyimpan file .mat
nama_mat = [subjek '_fiturEEG.mat'];
save(...
    nama_mat,...
    'fiturEEG',...
    'parameterWelch',...
    'labels_selected',...
    'fs',...
    '-v7.3');
disp(' ');
fprintf('MAT berhasil disimpan : %s\n',nama_mat);

% Menyimpan file .csv
fiturCSV = fiturEEG;

% PSD lengkap tidak disimpan ke CSV
if any(strcmp("PSD",fiturCSV.Properties.VariableNames))
    fiturCSV.PSD = [];
end

if any(strcmp("Frekuensi",fiturCSV.Properties.VariableNames))
    fiturCSV.Frekuensi = [];
end

nama_csv = [subjek '_fiturEEG.csv'];
writetable(fiturCSV,nama_csv);
fprintf('CSV berhasil disimpan : %s\n',nama_csv);

% Membaca hasil ekstraksi fitur EEG
load(nama_mat);
disp(' ');
disp('==========================================');
disp('      VISUALISASI FITUR EEG');
disp('==========================================');

% Membuat output folder
folderOutput = [subjek '_Visualisasi_FiturEEG'];
if ~exist(folderOutput,'dir')
    mkdir(folderOutput);
end

% Daftar Fitur
fiturList = {
    'PowerAlpha'
    'PowerBeta'
    'BandPowerTotal'
    'RelativeAlpha'
    'RelativeBeta'
    'RatioAlphaBeta'
    'Activity'
    'Mobility'
    'Complexity'
};

% Visualisasi Setiap Fitur
for i = 1:length(fiturList)
    namaFitur = fiturList{i};

    % Hitung nilai rata-rata setiap kanal
    dataMean = groupsummary(...
        fiturEEG,...
        "Kanal",...
        "mean",...
        namaFitur);
    nilai = dataMean.("mean_" + namaFitur);
    kanal = string(dataMean.Kanal);

    % Urutkan
    [nilai,idx] = sort(nilai,'descend');
    kanal = kanal(idx);

    % Membuat figure
    fig = figure;
    fig.Color = 'w';
    fig.Position = [100 100 1200 600];
    bar(nilai);
    grid on;
    box on;

    xticks(1:length(kanal));
    xticklabels(kanal);
    xtickangle(45);

    xlabel('Kanal EEG',...
        'FontSize',12,...
        'FontWeight','bold');
    ylabel(['Mean ' namaFitur],...
        'FontSize',12,...
        'FontWeight','bold');
    title(['Mean ' namaFitur ' Setiap Kanal'],...
        'FontSize',14,...
        'FontWeight','bold');
    set(gca,...
        'FontSize',11,...
        'LineWidth',1.2);

    % Simpan gambar
    nama_png = fullfile(...
        folderOutput,...
        [subjek '_' namaFitur '.png']);

    exportgraphics(...
        fig,...
        nama_png,...
        'Resolution',300);
    close(fig);
    fprintf('%-20s selesai\n',namaFitur);
end

% Ringkasan hasil ekstraksi
disp(' ');
disp('==========================================');
disp('RINGKASAN HASIL EKSTRAKSI');
disp('==========================================');

fprintf('Subjek               : %s\n',subjek);
fprintf('Jumlah Segmen        : %d\n',jumlahSegmen);
fprintf('Jumlah Kanal         : %d\n',jumlahChannel);
fprintf('Jumlah Fitur         : %d\n',height(fiturEEG));
fprintf('Folder Visualisasi   : %s\n',folderOutput);