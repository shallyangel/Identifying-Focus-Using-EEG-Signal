% Penggabungan Data Ekstraksi Fitur per kelompok
clear; clc;

% Pilih folder utama pengolahan data
folderUtama = uigetdir(pwd, 'Pilih folder Pengolahan Data');

if isequal(folderUtama, 0)
    error('Folder tidak dipilih.');
end

% Lokasi file CSV berdasarkan kelompok
folderAddicted = fullfile(folderUtama, ...
    '[1] Addicted', 'Fitur_Addicted');

folderNonAddicted = fullfile(folderUtama, ...
    '[2] Non-Addicted', 'Fitur_NonAddicted');

% Gabungkan data masing-masing kelompok
[dataAddicted, jumlahAddicted] = gabungKelompok( ...
    folderAddicted, 'Addicted');

[dataNonAddicted, jumlahNonAddicted] = gabungKelompok( ...
    folderNonAddicted, 'Non-Addicted');

% Pastikan semua file berhasil dibaca
if jumlahAddicted ~= 8
    warning('Addicted: ditemukan %d file, seharusnya 8.', ...
        jumlahAddicted);
end

if jumlahNonAddicted ~= 7
    warning('Non-Addicted: ditemukan %d file, seharusnya 7.', ...
        jumlahNonAddicted);
end

if isempty(dataAddicted) || isempty(dataNonAddicted)
    error('Data salah satu kelompok kosong. Periksa lokasi CSV.');
end

% Simpan data gabungan per kelompok
writetable(dataAddicted, fullfile(folderUtama, ...
    'Data Gabungan_Addicted.csv'));

writetable(dataNonAddicted, fullfile(folderUtama, ...
    'Data Gabungan_NonAddicted.csv'));

% Ringkasan hasil
fprintf('\n===== HASIL PENGGABUNGAN =====\n');
fprintf('File Addicted terbaca     : %d\n', jumlahAddicted);
fprintf('File Non-Addicted terbaca : %d\n', jumlahNonAddicted);
fprintf('Baris data Addicted       : %d\n', height(dataAddicted));
fprintf('Baris data Non-Addicted   : %d\n', height(dataNonAddicted));

disp('Kolom data Addicted:');
disp(dataAddicted.Properties.VariableNames');

disp('Kolom data Non-Addicted:');
disp(dataNonAddicted.Properties.VariableNames');

fprintf('\nProses selesai. File disimpan di folder utama.\n');


% Fungsi Penggabungan Data
function [dataGabungan, jumlahFile] = gabungKelompok( ...
    folderKelompok, namaKelompok)

    daftarFile = dir(fullfile(folderKelompok, '*_fiturEEG.csv'));

    dataGabungan = table();
    jumlahFile = 0;
    daftarSubjek = {};

    if isempty(daftarFile)
        warning('Tidak ada CSV fitur di folder: %s', folderKelompok);
        return;
    end

    for k = 1:numel(daftarFile)

        namaFile = daftarFile(k).name;
        pathFile = fullfile(daftarFile(k).folder, namaFile);

        % Ambil ID subjek dari nama file
        token = regexp(namaFile, '^(S\d+)_fiturEEG\.csv$', ...
            'tokens', 'once');

        if isempty(token)
            warning('Nama file dilewati: %s', namaFile);
            continue;
        end

        idSubjek = token{1};

        % Cegah subjek yang sama terbaca dua kali
        if any(strcmp(daftarSubjek, idSubjek))
            warning('Subjek %s duplikat dalam folder %s.', ...
                idSubjek, namaKelompok);
            continue;
        end

        try
            T = readtable(pathFile);
        catch ME
            warning('Gagal membaca %s: %s', namaFile, ME.message);
            continue;
        end

        if isempty(T)
            warning('File kosong: %s', namaFile);
            continue;
        end

        % Tambahkan metadata kelompok
        T.Kelompok = repmat(string(namaKelompok), height(T), 1);

        % Pastikan ID subjek tersedia
        namaKolom = T.Properties.VariableNames;
        idxSubjek = find(strcmpi(namaKolom, 'Subjek'), 1);

        if isempty(idxSubjek)
            idxSubjek = find(strcmpi(namaKolom, 'Subject'), 1);
        end

        if isempty(idxSubjek)
            T.Subjek = repmat(string(idSubjek), height(T), 1);
        end

        % Tambahkan ke tabel gabungan
        if isempty(dataGabungan)
            dataGabungan = T;
        else
            if ~isequal(dataGabungan.Properties.VariableNames, ...
                    T.Properties.VariableNames)
                error(['Kolom file %s berbeda dari file sebelumnya. ' ...
                    'Periksa struktur CSV.'], namaFile);
            end

            dataGabungan = [dataGabungan; T];
        end

        jumlahFile = jumlahFile + 1;
        daftarSubjek{end+1} = idSubjek;

        fprintf('%s: %s terbaca (%d baris)\n', ...
            namaKelompok, namaFile, height(T));
    end
end