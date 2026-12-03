% Analisis Karakteristik EEG Benar vs Salah per Subjek
clear; 
clc; 
close all;

% Memilih file csv gabungan sebagai input analisis
[fileA, pathA] = uigetfile('*.csv', 'Pilih Data Gabungan Addicted');
if isequal(fileA, 0)
    error('File Addicted tidak dipilih.');
end

[fileN, pathN] = uigetfile('*.csv', 'Pilih Data Gabungan Non-Addicted');
if isequal(fileN, 0)
    error('File Non-Addicted tidak dipilih.');
end

TA = readtable(fullfile(pathA, fileA));
TN = readtable(fullfile(pathN, fileN));

% Menambahkan isi folder besar dengan nama kelompok berdasarkan file yang dipilih.
TA.Kelompok = repmat("Addicted", height(TA), 1);
TN.Kelompok = repmat("Non-Addicted", height(TN), 1);
T = [TA; TN];

% Memriksa kolom yang ada di dalam csv gabungan data
kolomWajib = {'Subjek','Segmen','Jawaban','Kanal', ...
    'PowerAlpha','PowerBeta','BandPowerTotal', ...
    'RelativeAlpha','RelativeBeta','RatioAlphaBeta', ...
    'Activity','Mobility','Complexity'};
kolomAda = T.Properties.VariableNames;
for k = 1:numel(kolomWajib)
    if ~ismember(kolomWajib{k}, kolomAda)
        error('Kolom wajib "%s" tidak ditemukan dalam CSV.', kolomWajib{k});
    end
end

T.Subjek = string(T.Subjek);
T.Jawaban = strtrim(string(T.Jawaban));
T.Kanal = string(T.Kanal);
T.Jawaban(strcmpi(T.Jawaban, "Benar")) = "Benar";
T.Jawaban(strcmpi(T.Jawaban, "Salah")) = "Salah";
if any(~ismember(T.Jawaban, ["Benar","Salah"]))
    error('Kolom Jawaban harus hanya berisi Benar atau Salah.');
end

%Fitur yang terhitung dan tersimpan dalam CSV gabungan
fitur = {'PowerAlpha','PowerBeta','BandPowerTotal', ...
    'RelativeAlpha','RelativeBeta','RatioAlphaBeta', ...
    'Activity','Mobility','Complexity'};

% Fitur yang ditampilkan dalam gambar.
fiturPlot = {'PowerAlpha','PowerBeta', ...
    'RelativeAlpha','RelativeBeta','RatioAlphaBeta', ...
    'Activity','Mobility','Complexity'};

% Membuat folder output
folderOutput = fullfile(pwd, 'Analisis Karakteristik Benar Salah');
if ~exist(folderOutput, 'dir')
    mkdir(folderOutput);
end
kelompokList = ["Addicted","Non-Addicted"];

% Memproses per kelompok, kemudian per subjek
for g = 1:numel(kelompokList)
    namaKelompok = kelompokList(g);
    folderKelompok = fullfile(folderOutput, char(namaKelompok));
    if ~exist(folderKelompok, 'dir')
        mkdir(folderKelompok);
    end

    Tg = T(T.Kelompok == namaKelompok, :);
    subjekList = sort(unique(Tg.Subjek));
    fprintf('\n========================================\n');
    fprintf('Kelompok: %s\n', char(namaKelompok));
    fprintf('Jumlah subjek: %d\n', numel(subjekList));
    fprintf('========================================\n');
    ringkasanKelompok = table();
    for s = 1:numel(subjekList)
        idSubjek = subjekList(s);
        Ts = Tg(Tg.Subjek == idSubjek, :);
        folderSubjek = fullfile(folderKelompok, char(idSubjek));
        if ~exist(folderSubjek, 'dir')
            mkdir(folderSubjek);
        end
        fprintf('Memproses %s (%s)...\n', char(idSubjek), char(namaKelompok));

        % Rata-rata kanal di setiap segmen 
        segmenList = unique(Ts.Segmen);
        dataSegmen = table();
        for j = 1:numel(segmenList)
            idSegmen = segmenList(j);
            Tseg = Ts(Ts.Segmen == idSegmen, :);

            % Memastikan label segmen konsisten antar-kanal  
            labelUnik = unique(Tseg.Jawaban);
            if numel(labelUnik) ~= 1
                warning('Subjek %s segmen %g memiliki label tidak konsisten; dilewati.', ...
                    char(idSubjek), idSegmen);
                continue;
            end
            row = table(idSubjek, idSegmen, labelUnik(1), ...
                numel(unique(Tseg.Kanal)), ...
                'VariableNames', {'Subjek','Segmen','Jawaban','JumlahKanal'});
            for f = 1:numel(fitur)
                namaFitur = fitur{f};
                vals = Tseg.(namaFitur);
                vals = vals(isfinite(vals));
                if isempty(vals)
                    row.(namaFitur) = NaN;
                else
                    row.(namaFitur) = mean(vals);
                end
            end
            dataSegmen = [dataSegmen; row]; %#ok<AGROW>
        end
        if isempty(dataSegmen)
            warning('Tidak ada segmen valid untuk subjek %s.', char(idSubjek));
            continue;
        end
        writetable(dataSegmen, fullfile(folderSubjek, 'Fitur per Segmen.csv'));

        % Ringkasan deskriptif Benar vs Salah per subjek
        idxBenar = dataSegmen.Jawaban == "Benar";
        idxSalah = dataSegmen.Jawaban == "Salah";
        nBenar = sum(idxBenar);
        nSalah = sum(idxSalah);
        namaFitur = strings(numel(fitur),1);
        meanBenar = nan(numel(fitur),1);
        sdBenar = nan(numel(fitur),1);
        medianBenar = nan(numel(fitur),1);
        meanSalah = nan(numel(fitur),1);
        sdSalah = nan(numel(fitur),1);
        medianSalah = nan(numel(fitur),1);
        selisihMean = nan(numel(fitur),1);
        selisihMedian = nan(numel(fitur),1);
        for f = 1:numel(fitur)
            namaFitur(f) = string(fitur{f});
            xb = dataSegmen.(fitur{f})(idxBenar);
            xs = dataSegmen.(fitur{f})(idxSalah);
            xb = xb(isfinite(xb));
            xs = xs(isfinite(xs));
            if ~isempty(xb)
                meanBenar(f) = mean(xb);
                sdBenar(f) = std(xb);
                medianBenar(f) = median(xb);
            end
            if ~isempty(xs)
                meanSalah(f) = mean(xs);
                sdSalah(f) = std(xs);
                medianSalah(f) = median(xs);
            end
            selisihMean(f) = meanBenar(f) - meanSalah(f);
            selisihMedian(f) = medianBenar(f) - medianSalah(f);
        end

        % Interpretasi berdasarkan arah perbedaan deskriptif.
        interpretasiMean = strings(numel(fitur),1);
        interpretasiMedian = strings(numel(fitur),1);
        narasiFitur = strings(numel(fitur),1);
        for f = 1:numel(fitur)
            if isnan(meanBenar(f)) || isnan(meanSalah(f))
                interpretasiMean(f) = "Data Benar/Salah tidak lengkap";
            elseif meanBenar(f) > meanSalah(f)
                interpretasiMean(f) = "Mean lebih tinggi pada Benar";
            elseif meanBenar(f) < meanSalah(f)
                interpretasiMean(f) = "Mean lebih tinggi pada Salah";
            else
                interpretasiMean(f) = "Mean sama pada kedua kondisi";
            end

            if isnan(medianBenar(f)) || isnan(medianSalah(f))
                interpretasiMedian(f) = "Data Benar/Salah tidak lengkap";
            elseif medianBenar(f) > medianSalah(f)
                interpretasiMedian(f) = "Median lebih tinggi pada Benar";
            elseif medianBenar(f) < medianSalah(f)
                interpretasiMedian(f) = "Median lebih tinggi pada Salah";
            else
                interpretasiMedian(f) = "Median sama pada kedua kondisi";
            end

            if isnan(meanBenar(f)) || isnan(meanSalah(f))
                narasiFitur(f) = sprintf('%s: data pada salah satu kondisi tidak cukup untuk dibandingkan.', fitur{f});
            else
                narasiFitur(f) = sprintf('%s: mean Benar = %.6g, mean Salah = %.6g, selisih (Benar-Salah) = %.6g. %s.', ...
                    fitur{f}, meanBenar(f), meanSalah(f), selisihMean(f), char(interpretasiMean(f)));
            end
        end

        Ringkasan = table( ...
            repmat(idSubjek,numel(fitur),1), ...
            repmat(namaKelompok,numel(fitur),1), ...
            namaFitur, ...
            repmat(nBenar,numel(fitur),1), ...
            repmat(nSalah,numel(fitur),1), ...
            meanBenar, sdBenar, medianBenar, ...
            meanSalah, sdSalah, medianSalah, ...
            selisihMean, selisihMedian, interpretasiMean, interpretasiMedian, ...
            'VariableNames', {'Subjek','Kelompok','Fitur', ...
            'JumlahSegmenBenar','JumlahSegmenSalah', ...
            'Mean_Benar','SD_Benar','Median_Benar', ...
            'Mean_Salah','SD_Salah','Median_Salah', ...
            'SelisihMean_BenarMinusSalah','SelisihMedian_BenarMinusSalah', ...
            'InterpretasiMean','InterpretasiMedian'});
        writetable(Ringkasan, fullfile(folderSubjek, 'Ringkasan Benar vs Salah.csv'));
        writetable(Ringkasan(:, {'Subjek','Kelompok','Fitur','Mean_Benar','Mean_Salah', ...
            'SelisihMean_BenarMinusSalah','InterpretasiMean','InterpretasiMedian'}), ...
            fullfile(folderSubjek, 'Tabel Interpretasi Fitur.csv'));
        ringkasanKelompok = [ringkasanKelompok; Ringkasan]; %#ok<AGROW>

        % Narasi deskriptif otomatis berdasarkan angka aktual.
        fileNarasi = fullfile(folderSubjek, 'Narasi Hasil.txt');
        fid = fopen(fileNarasi, 'w', 'n', 'UTF-8');
        if fid == -1
            warning('Tidak dapat membuat file narasi untuk subjek %s.', char(idSubjek));
        else
            fprintf(fid, 'NARASI DESKRIPTIF ANALISIS 1\n');
            fprintf(fid, 'Subjek: %s\nKelompok: %s\n', char(idSubjek), char(namaKelompok));
            fprintf(fid, 'Jumlah segmen Benar: %d\nJumlah segmen Salah: %d\n\n', nBenar, nSalah);
            fprintf(fid, ['Perbandingan berikut bersifat deskriptif. Nilai yang lebih tinggi tidak dengan sendirinya membuktikan fokus lebih tinggi atau perbedaan signifikan secara statistik.\n\n']);
            for f = 1:numel(narasiFitur)
                fprintf(fid, '%s\n', char(narasiFitur(f)));
                if ~isnan(medianBenar(f)) && ~isnan(medianSalah(f))
                    fprintf(fid, '  Median Benar = %.6g; median Salah = %.6g; selisih median (Benar-Salah) = %.6g. %s.\n', ...
                        medianBenar(f), medianSalah(f), selisihMedian(f), char(interpretasiMedian(f)));
                end
            end
            fprintf(fid, ['\nCatatan metodologis: narasi ini merangkum arah perbedaan deskriptif antarsegmen. ' ...
                'Jangan menyimpulkan signifikansi statistik tanpa uji yang sesuai dengan rancangan data. ' ...
                'Label Benar/Salah adalah indikator operasional penelitian, bukan pengukuran langsung fokus.\n']);
            fclose(fid);
        end

        % Menyimpan output gambar dalam 1 gambar
        fig = figure('Visible','off','Color','w', ...
            'Units','pixels','Position',[50 50 1800 1050]);
        for f = 1:numel(fiturPlot)
            namaPlot = fiturPlot{f};
            xb = dataSegmen.(namaPlot)(idxBenar);
            xs = dataSegmen.(namaPlot)(idxSalah);
            xb = xb(isfinite(xb));
            xs = xs(isfinite(xs));
            subplot(2,4,f);
            if isempty(xb) || isempty(xs)
                text(0.5,0.5, ...
                    sprintf('Data Benar/Salah tidak lengkap\n%s',namaPlot), ...
                    'HorizontalAlignment','center');
                axis off;
                continue;
            end

            vals = [xb; xs];
            groups = [repmat({'Benar'},numel(xb),1); ...
                      repmat({'Salah'},numel(xs),1)];
            hold on;

            % Boxplot manual: Q1, median, Q3, whisker 1.5*IQR.
            dataKelompok = {xb(:), xs(:)};
            posisiX = [1 2];

            for g = 1:2
                d = sort(dataKelompok{g});
                q = prctile(d,[25 50 75]);
                iqrVal = q(3) - q(1);
                batasBawah = q(1) - 1.5*iqrVal;
                batasAtas = q(3) + 1.5*iqrVal;
                dDalam = d(d >= batasBawah & d <= batasAtas);

                if isempty(dDalam)
                    whiskerBawah = q(1);
                    whiskerAtas = q(3);
                else
                    whiskerBawah = min(dDalam);
                    whiskerAtas = max(dDalam);
                end

                rectangle('Position',[posisiX(g)-0.25 q(1) 0.5 q(3)-q(1)], ...
                    'EdgeColor','k','LineWidth',1.1);
                plot([posisiX(g)-0.25 posisiX(g)+0.25],[q(2) q(2)], ...
                    'k-','LineWidth',1.5);
                plot([posisiX(g) posisiX(g)],[whiskerBawah q(1)], ...
                    'k-','LineWidth',1.1);
                plot([posisiX(g) posisiX(g)],[q(3) whiskerAtas], ...
                    'k-','LineWidth',1.1);
                plot(posisiX(g)+[-0.12 0.12],[whiskerBawah whiskerBawah], ...
                    'k-','LineWidth',1.1);
                plot(posisiX(g)+[-0.12 0.12],[whiskerAtas whiskerAtas], ...
                    'k-','LineWidth',1.1);

                pencilan = d(d < whiskerBawah | d > whiskerAtas);
                if ~isempty(pencilan)
                    scatter(posisiX(g)*ones(size(pencilan)),pencilan,20,'k','o');
                end
            end

            % Titik nilai setiap segmen
            jitterAmount = 0.08;
            xBenar = 1 + (rand(size(xb))-0.5)*2*jitterAmount;
            xSalah = 2 + (rand(size(xs))-0.5)*2*jitterAmount;
            scatter(xBenar, xb, 20, 'filled');
            scatter(xSalah, xs, 20, 'filled');

            set(gca,'XTick',[1 2],'XTickLabel',{'Benar','Salah'}, ...
                'FontSize',9);
            title(namaPlot, 'Interpreter','none', ...
                'FontSize',10,'FontWeight','bold');
            ylabel('Nilai fitur', 'Interpreter','none','FontSize',9);
            xlim([0.5 2.5]);
            grid on;
            box on;
            hold off;
        end

        sgtitle(sprintf('%s | %s: Perbandingan Fitur EEG Benar vs Salah', ...
            char(idSubjek), char(namaKelompok)), ...
            'Interpreter','none','FontSize',13,'FontWeight','bold');

        % Menyimpan resolusi gambar agar judul dan label tetap terbaca.
        set(fig,'PaperPositionMode','auto');
        print(fig, fullfile(folderSubjek, ...
            'Boxplot Fitur Benar Salah.png'), '-dpng','-r200');
        close(fig);

        % Menyimpan hasil dalam bentuk gambar barchart
        figBar = figure('Visible','off','Color','w', ...
            'Units','pixels','Position',[50 50 1800 1050]);
        tlBar = tiledlayout(figBar,2,4, ...
            'TileSpacing','loose','Padding','loose');

        for f = 1:numel(fiturPlot)
            namaPlot = fiturPlot{f};
            xb = dataSegmen.(namaPlot)(idxBenar);
            xs = dataSegmen.(namaPlot)(idxSalah);
            xb = xb(isfinite(xb));
            xs = xs(isfinite(xs));

            nexttile(tlBar);
            if isempty(xb) || isempty(xs)
                text(0.5,0.5, ...
                    sprintf('Data Benar/Salah tidak lengkap\\n%s',namaPlot), ...
                    'HorizontalAlignment','center');
                axis off;
                continue;
            end

            meanVals = [mean(xb), mean(xs)];
            sdVals = [std(xb), std(xs)];
            bar(1:2, meanVals);
            hold on;
            errorbar(1:2, meanVals, sdVals, ...
                'k','LineStyle','none','LineWidth',1.2,'CapSize',8);
            set(gca,'XTick',1:2,'XTickLabel',{'Benar','Salah'}, ...
                'FontSize',9);
            title(namaPlot,'Interpreter','none', ...
                'FontSize',10,'FontWeight','bold');
            ylabel('Rata-rata fitur (± SD)','Interpreter','none','FontSize',9);
            grid on;
            box on;
            hold off;
        end

        title(tlBar,sprintf('%s | %s: Bar Chart Fitur EEG Benar vs Salah (Mean ± SD)', ...
            char(idSubjek), char(namaKelompok)), ...
            'Interpreter','none','FontSize',13,'FontWeight','bold');
        set(figBar,'PaperPositionMode','auto');
        print(figBar, fullfile(folderSubjek, ...
            'BarChart Benar Salah Mean-+SD.png'), '-dpng','-r200');
        close(figBar);
    end

    % Menyimpan ringkasan data seluruh subjek dalam folder kelompok
    if ~isempty(ringkasanKelompok)
        namaRingkasan = ['Ringkasan Seluruh Subjek_' ...
            strrep(char(namaKelompok),'-','') '.csv'];
        writetable(ringkasanKelompok, fullfile(folderKelompok, namaRingkasan));

        % Ringkasan dan interpretasi tingkat kelompok
        % Menggunakan ringkasan per subjek agar setiap subjek berkontribusi
        nF = numel(fitur);
        fiturKelompok = strings(nF,1);
        jumlahSubjekValid = zeros(nF,1);
        meanSubjekBenar = nan(nF,1);
        sdAntarSubjekBenar = nan(nF,1);
        medianSubjekBenar = nan(nF,1);
        meanSubjekSalah = nan(nF,1);
        sdAntarSubjekSalah = nan(nF,1);
        medianSubjekSalah = nan(nF,1);
        meanSelisihSubjek = nan(nF,1);
        medianSelisihSubjek = nan(nF,1);
        jumlahSubjekBenarLebihTinggi = zeros(nF,1);
        jumlahSubjekSalahLebihTinggi = zeros(nF,1);
        jumlahSubjekSama = zeros(nF,1);
        interpretasiKelompok = strings(nF,1);
        narasiKelompok = strings(nF,1);

        for f = 1:nF
            fiturKelompok(f) = string(fitur{f});
            idxFitur = ringkasanKelompok.Fitur == string(fitur{f});
            Rf = ringkasanKelompok(idxFitur,:);
            valid = isfinite(Rf.Mean_Benar) & isfinite(Rf.Mean_Salah);
            rb = Rf.Mean_Benar(valid);
            rs = Rf.Mean_Salah(valid);
            rd = Rf.SelisihMean_BenarMinusSalah(valid);
            jumlahSubjekValid(f) = numel(rd);

            if ~isempty(rb)
                meanSubjekBenar(f) = mean(rb);
                sdAntarSubjekBenar(f) = std(rb);
                medianSubjekBenar(f) = median(rb);
                meanSubjekSalah(f) = mean(rs);
                sdAntarSubjekSalah(f) = std(rs);
                medianSubjekSalah(f) = median(rs);
                meanSelisihSubjek(f) = mean(rd);
                medianSelisihSubjek(f) = median(rd);
                jumlahSubjekBenarLebihTinggi(f) = sum(rd > 0);
                jumlahSubjekSalahLebihTinggi(f) = sum(rd < 0);
                jumlahSubjekSama(f) = sum(rd == 0);

                if meanSelisihSubjek(f) > 0
                    interpretasiKelompok(f) = "Rata-rata per-subjek cenderung lebih tinggi pada Benar";
                elseif meanSelisihSubjek(f) < 0
                    interpretasiKelompok(f) = "Rata-rata per-subjek cenderung lebih tinggi pada Salah";
                else
                    interpretasiKelompok(f) = "Rata-rata per-subjek sama pada kedua kondisi";
                end

                narasiKelompok(f) = sprintf(['%s: rerata nilai per-subjek pada kondisi Benar = %.6g ' ...
                    '(SD antar-subjek = %.6g), sedangkan pada kondisi Salah = %.6g ' ...
                    '(SD antar-subjek = %.6g). Rerata selisih per-subjek (Benar-Salah) = %.6g; ' ...
                    'median selisih = %.6g. Mean Benar lebih tinggi pada %d subjek, ' ...
                    'Mean Salah lebih tinggi pada %d subjek, dan sama pada %d subjek. %s.'], ...
                    fitur{f}, meanSubjekBenar(f), sdAntarSubjekBenar(f), ...
                    meanSubjekSalah(f), sdAntarSubjekSalah(f), ...
                    meanSelisihSubjek(f), medianSelisihSubjek(f), ...
                    jumlahSubjekBenarLebihTinggi(f), jumlahSubjekSalahLebihTinggi(f), ...
                    jumlahSubjekSama(f), char(interpretasiKelompok(f)));
            else
                interpretasiKelompok(f) = "Data Benar/Salah tidak lengkap pada subjek";
                narasiKelompok(f) = sprintf('%s: tidak ada subjek dengan ringkasan Benar dan Salah yang lengkap.', fitur{f});
            end
        end

        RingkasanInterpretasiKelompok = table(fiturKelompok, jumlahSubjekValid, ...
            meanSubjekBenar, sdAntarSubjekBenar, medianSubjekBenar, ...
            meanSubjekSalah, sdAntarSubjekSalah, medianSubjekSalah, ...
            meanSelisihSubjek, medianSelisihSubjek, ...
            jumlahSubjekBenarLebihTinggi, jumlahSubjekSalahLebihTinggi, jumlahSubjekSama, ...
            interpretasiKelompok, ...
            'VariableNames', {'Fitur','JumlahSubjekValid', ...
            'MeanAntarSubjek_Benar','SDAntarSubjek_Benar','MedianAntarSubjek_Benar', ...
            'MeanAntarSubjek_Salah','SDAntarSubjek_Salah','MedianAntarSubjek_Salah', ...
            'MeanSelisihSubjek_BenarMinusSalah','MedianSelisihSubjek_BenarMinusSalah', ...
            'JumlahSubjekMeanBenarLebihTinggi','JumlahSubjekMeanSalahLebihTinggi', ...
            'JumlahSubjekMeanSama','InterpretasiDeskriptif'});
        writetable(RingkasanInterpretasiKelompok, ...
            fullfile(folderKelompok, 'Tabel Interpretasi Seluruh Subjek.csv'));

        % Simpan narasi interpretasi otomatis tingkat kelompok.
        fileNarasiKelompok = fullfile(folderKelompok, 'Narasi Interpretasi Seluruh Subjek.txt');
        fidKelompok = fopen(fileNarasiKelompok, 'w', 'n', 'UTF-8');
        if fidKelompok == -1
            warning('Tidak dapat membuat file narasi tingkat kelompok: %s.', char(namaKelompok));
        else
            fprintf(fidKelompok, 'NARASI DESKRIPTIF ANALISIS 1 - KELOMPOK %s\n\n', char(namaKelompok));
            fprintf(fidKelompok, ['Ringkasan dihitung dari nilai ringkasan setiap subjek sehingga ' ...
                'setiap subjek memberi kontribusi yang sama. Ini adalah deskripsi kelompok, bukan uji signifikansi.\n\n']);
            for f = 1:numel(narasiKelompok)
                fprintf(fidKelompok, '%s\n\n', char(narasiKelompok(f)));
            end
            fprintf(fidKelompok, ['Catatan: nilai fitur yang lebih tinggi tidak otomatis berarti fokus lebih tinggi. ' ...
                'Label Benar/Salah merupakan indikator operasional penelitian. Interpretasi ini tidak menyatakan ' ...
                'signifikansi statistik dan tidak menggantikan pengujian inferensial yang sesuai.\n']);
            fclose(fidKelompok);
        end
    end
end