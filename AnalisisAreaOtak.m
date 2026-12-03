% ANALISIS AREA OTAK
clear; 
clc; 
close all;

fileAddicted    = 'Data Gabungan_Addicted.csv';
fileNonAddicted = 'Data Gabungan_NonAddicted.csv';
outputFolder    = 'Analisis Area Otak';

% Nama fitur yang digunakan harus sesuai dengan data csv yang dimiliki
features = {'PowerAlpha','PowerBeta','RelativeAlpha','RelativeBeta', ...
            'RatioAlphaBeta','Activity','Mobility','Complexity'};

% Label fitur pada grafik
featureLabels = {'Power Alpha','Power Beta','Relative Alpha','Relative Beta', ...
                 'Rasio Alpha/Beta','Hjorth Activity','Hjorth Mobility','Hjorth Complexity'};

% Nama kolom CSV
colSubject = 'Subjek';
colSegment = 'Segmen';
colAnswer  = 'Jawaban';
colChannel = 'Kanal';

if ~exist(outputFolder,'dir')
    mkdir(outputFolder);
end

% Membaca dan menyiapkan data
assert(isfile(fileAddicted), ...
    'File Addicted tidak ditemukan: %s. Periksa fileAddicted di bagian pengaturan.', fileAddicted);
assert(isfile(fileNonAddicted), ...
    'File Non-Addicted tidak ditemukan: %s. Periksa fileNonAddicted di bagian pengaturan.', fileNonAddicted);

TA = readtable(fileAddicted, 'VariableNamingRule','preserve');
TN = readtable(fileNonAddicted, 'VariableNamingRule','preserve');

TA.Kelompok = repmat("Addicted", height(TA), 1);
TN.Kelompok = repmat("Non-Addicted", height(TN), 1);

T = [TA; TN];

required = [{colSubject,colSegment,colAnswer,colChannel}, features];
missing = required(~ismember(required, T.Properties.VariableNames));
if ~isempty(missing)
    error('Kolom berikut tidak ditemukan di CSV: %s\nPeriksa nama kolom atau ubah pengaturan kolom/fitur di awal kode.', ...
        strjoin(missing, ', '));
end

% Normalisasi tipe data
T.(colSubject) = string(T.(colSubject));
T.(colChannel) = upper(strtrim(string(T.(colChannel))));
T.Kelompok = string(T.Kelompok);
T.Jawaban = normalizeAnswer(T.(colAnswer));

% Buang baris dengan label kondisi tidak dikenal
validAnswer = T.Jawaban == "Benar" | T.Jawaban == "Salah";
if any(~validAnswer)
    warning('%d baris diabaikan karena label Jawaban tidak dikenali sebagai Benar/Salah atau 1/0.', sum(~validAnswer));
    T = T(validAnswer,:);
end

% Konversi kolom fitur ke numerik bila terbaca sebagai teks
for k = 1:numel(features)
    nm = features{k};
    if ~isnumeric(T.(nm))
        T.(nm) = str2double(string(T.(nm)));
    end
end

% Buat area anatomi dari nama kanal
T.Area = strings(height(T),1);
for r = 1:height(T)
    T.Area(r) = channelArea(T.(colChannel)(r));
end

% Ringkasan per area
areaNames = ["Frontal","Central","Temporal","Parietal"];
areaRows = table('Size',[0 7], ...
    'VariableTypes',{'string','string','string','string','double','double','double'}, ...
    'VariableNames',{'Kelompok','Kondisi','Area','Fitur','RataRata','SimpanganBaku','JumlahSubjek'});

for g = ["Addicted","Non-Addicted"]
    for answ = ["Benar","Salah"]
        for a = areaNames
            subT = T(T.Kelompok==g & T.Jawaban==answ & T.Area==a,:);
            if isempty(subT), continue; end
            grpKeys = {colSubject, colSegment};
            tmp = groupsummary(subT, grpKeys, 'mean', features);
            
            % Ganti nama mean fitur menjadi nama fitur asli agar konsisten
            for k = 1:numel(features)
                oldName = "mean_" + features{k};
                if ismember(oldName, string(tmp.Properties.VariableNames))
                    tmp.(features{k}) = tmp.(char(oldName));
                end
            end
            % Rata-rata antarsegmen per subjek
            subj = groupsummary(tmp, colSubject, 'mean', features);
            for k = 1:numel(features)
                oldName = "mean_" + features{k};
                if ismember(oldName, string(subj.Properties.VariableNames))
                    subj.(features{k}) = subj.(char(oldName));
                end
            end
            for k = 1:numel(features)
                vals = subj.(features{k});
                vals = vals(isfinite(vals));
                if isempty(vals), mu = NaN; sd = NaN; n = 0;
                else, mu = mean(vals); sd = std(vals,0); n = numel(vals); end
                newRow = table(g, answ, a, string(features{k}), mu, sd, n, ...
                    'VariableNames', {'Kelompok','Kondisi','Area','Fitur','RataRata','SimpanganBaku','JumlahSubjek'});
                areaRows = [areaRows; newRow]; %#ok<AGROW>
            end
        end
    end
end

if ~isempty(areaRows)
    writetable(areaRows, fullfile(outputFolder,'Ringkasan_Barchart_Area.csv'));
end

% Membuat barchart dari masing masing fitur sesuai dengan kondisi jawaban
for g = ["Addicted","Non-Addicted"]
    for answ = ["Benar","Salah"]
        fig = figure('Color','w','Position',[80 80 1500 850], 'Visible','off');
        tl = tiledlayout(fig,2,4,'TileSpacing','compact','Padding','compact');
        title(tl, sprintf('Average EEG Features by Area in Each Group %s - %s', g, answ), ...
            'Interpreter','none','FontWeight','bold');

        for k = 1:numel(features)
            ax = nexttile(tl);
            vals = nan(1,numel(areaNames));
            errs = nan(1,numel(areaNames));
            for ai = 1:numel(areaNames)
                idx = areaRows.Kelompok==g & areaRows.Kondisi==answ & ...
                      areaRows.Area==areaNames(ai) & areaRows.Fitur==string(features{k});
                if any(idx)
                    vals(ai) = areaRows.RataRata(find(idx,1));
                    errs(ai) = areaRows.SimpanganBaku(find(idx,1));
                end
            end
            bar(ax,1:numel(areaNames),vals);
            hold(ax,'on');
            errorbar(ax,1:numel(areaNames),vals,errs,'k.','LineWidth',1);
            hold(ax,'off');
            set(ax,'XTick',1:numel(areaNames),'XTickLabel',cellstr(areaNames));
            xtickangle(ax,25);
            title(ax,featureLabels{k},'Interpreter','none');
            ylabel(ax,'Cross-subject average');
            grid(ax,'on');
        end
        exportgraphics(fig,fullfile(outputFolder,sprintf('Barchart %s %s 8 Fitur.png', ...
            safeName(g),safeName(answ))),'Resolution',200);
        close(fig);
    end
end

% Topomap dari masing-masing fitur sesuai dengan kondisi jawaban
coords = channelCoordinates();

% Simpan ringkasan kanal untuk seluruh kombinasi kelompok-kondisi
allConditionChannelSummary = table('Size',[0 6], ...
    'VariableTypes',{'string','string','string','string','double','double'}, ...
    'VariableNames',{'Kelompok','Kondisi','Kanal','Fitur','RataRata','JumlahSubjek'});

for g = ["Addicted","Non-Addicted"]
    for answ = ["Benar","Salah"]
        subT = T(T.Kelompok==g & T.Jawaban==answ,:);
        if isempty(subT)
            warning('Tidak ada data untuk kondisi %s - %s.',g,answ);
            continue;
        end

        % Rata-rata segmen per subjek-kanal
        subjectChannel = groupsummary(subT, {colSubject,colChannel}, 'mean', features);

        % Rata-rata antar-subjek untuk setiap kanal
        channelSummary = table('Size',[0 6], ...
            'VariableTypes',{'string','string','string','string','double','double'}, ...
            'VariableNames',{'Kelompok','Kondisi','Kanal','Fitur','RataRata','JumlahSubjek'});
        chList = unique(subT.(colChannel));
        for ci = 1:numel(chList)
            ch = chList(ci);
            idxCh = string(subjectChannel.(colChannel)) == ch;
            if ~any(idxCh), continue; end
            for k = 1:numel(features)
                v = subjectChannel.(char("mean_" + features{k}))(idxCh);
                v = v(isfinite(v));
                if isempty(v), mu = NaN; n = 0;
                else, mu = mean(v); n = numel(v); end
                rr = table(g,answ,ch,string(features{k}),mu,n, ...
                    'VariableNames',{'Kelompok','Kondisi','Kanal','Fitur','RataRata','JumlahSubjek'});
                channelSummary = [channelSummary; rr]; %#ok<AGROW>
            end
        end

        % Gabungkan ringkasan kanal kondisi ini untuk topomap ringkasan tambahan.
        allConditionChannelSummary = [allConditionChannelSummary; channelSummary]; %#ok<AGROW>

        % Membuat Satu gambar berisi 8 topomap untuk setiap kelompok-kondisi.
        fig = figure('Color','w','Position',[50 50 1800 950],'Visible','off');
        tl = tiledlayout(fig,2,4,'TileSpacing','compact','Padding','compact');
        title(tl,sprintf('Distribusi Spasial Delapan Fitur EEG pada Kelompok %s dalam Kondisi Jawaban %s',g,answ), ...
            'Interpreter','none','FontWeight','bold');

        for k = 1:numel(features)
            ax = nexttile(tl);
            featRows = channelSummary(channelSummary.Fitur==string(features{k}),:);
            [x,y,z,labels] = getMappedChannels(featRows,coords);
            if numel(z) < 3
                axis(ax,'off');
                text(ax,0.5,0.5,sprintf('%s\\nKanal berkoordinat kurang dari 3',featureLabels{k}), ...
                    'HorizontalAlignment','center','Units','normalized','Interpreter','none');
                warning('Topomap %s - %s - %s tidak dapat dibuat: kurang dari 3 kanal dengan koordinat yang dikenali.', ...
                    g,answ,features{k});
                continue;
            end
            drawTopomap(ax,x,y,z,labels,featureLabels{k});
        end

        exportgraphics(fig,fullfile(outputFolder,sprintf('Topomap 8Fitur %s %s.png', ...
            safeName(g),safeName(answ))),'Resolution',220);
        close(fig);
    end
end

% Topomap 4 kondisi dalam 1 gambar dari masing-masing fitur
conditionOrder = ["Addicted|Benar","Addicted|Salah", ...
                  "Non-Addicted|Benar","Non-Addicted|Salah"];
conditionTitles = ["Addicted - Benar","Addicted - Salah", ...
                   "Non-Addicted - Benar","Non-Addicted - Salah"];

for k = 1:numel(features)
    rowsThisFeature = allConditionChannelSummary( ...
        allConditionChannelSummary.Fitur==string(features{k}),:);
    allVals = rowsThisFeature.RataRata(isfinite(rowsThisFeature.RataRata));
    if isempty(allVals)
        commonClim = [0 1];
    else
        commonClim = [min(allVals), max(allVals)];
        if commonClim(1) == commonClim(2)
            pad = max(abs(commonClim(1))*0.05, 1e-6);
            commonClim = commonClim + [-pad pad];
        end
    end

    fig = figure('Color','w','Position',[50 50 1400 1100],'Visible','off');
    tl = tiledlayout(fig,2,2,'TileSpacing','compact','Padding','compact');
    title(tl,sprintf('Perbandingan Distribusi Spasial Fitur %s Berdasarkan Kondisi Jawaban',featureLabels{k}), ...
        'Interpreter','none','FontWeight','bold');

    for ci = 1:4
        ax = nexttile(tl);
        parts = split(conditionOrder(ci),"|");
        gNow = parts(1);
        ansNow = parts(2);
        featRows = allConditionChannelSummary( ...
            allConditionChannelSummary.Kelompok==gNow & ...
            allConditionChannelSummary.Kondisi==ansNow & ...
            allConditionChannelSummary.Fitur==string(features{k}),:);

        [x,y,z,labels] = getMappedChannels(featRows,coords);
        if numel(z) < 3
            axis(ax,'off');
            text(ax,0.5,0.5,sprintf('%s\nKanal berkoordinat kurang dari 3',conditionTitles(ci)), ...
                'HorizontalAlignment','center','Units','normalized','Interpreter','none');
            continue;
        end
        drawTopomap(ax,x,y,z,labels,conditionTitles(ci),commonClim);
    end

    exportgraphics(fig,fullfile(outputFolder,sprintf('Topomap Perbandingan 4 Kondisi %s.png', ...
        features{k})),'Resolution',220);
    close(fig);
end

% Simpan ringkasan kanal
allChannelRows = table('Size',[0 6], ...
    'VariableTypes',{'string','string','string','string','double','double'}, ...
    'VariableNames',{'Kelompok','Kondisi','Kanal','Fitur','RataRata','JumlahSubjek'});
for g = ["Addicted","Non-Addicted"]
    for answ = ["Benar","Salah"]
        subT = T(T.Kelompok==g & T.Jawaban==answ,:);
        if isempty(subT), continue; end
        subjectChannel = groupsummary(subT,{colSubject,colChannel},'mean',features);
        chList = unique(subT.(colChannel));
        for ci = 1:numel(chList)
            ch = chList(ci);
            idxCh = string(subjectChannel.(colChannel))==ch;
            for k = 1:numel(features)
                v = subjectChannel.(char("mean_" + features{k}))(idxCh);
                v = v(isfinite(v));
                if isempty(v), mu=NaN; n=0; else, mu=mean(v); n=numel(v); end
                rr = table(g,answ,ch,string(features{k}),mu,n, ...
                    'VariableNames',{'Kelompok','Kondisi','Kanal','Fitur','RataRata','JumlahSubjek'});
                allChannelRows = [allChannelRows;rr]; %#ok<AGROW>
            end
        end
    end
end
if ~isempty(allChannelRows)
    writetable(allChannelRows,fullfile(outputFolder,'Ringkasan Nilai Topomap per Kanal.csv'));
end

% Fungsi
function answ = normalizeAnswer(raw)
    s = lower(strtrim(string(raw)));
    answ = strings(size(s));
    answ(s=="benar" | s=="correct" | s=="1" | s=="true") = "Benar";
    answ(s=="salah" | s=="incorrect" | s=="0" | s=="false") = "Salah";
end

function area = channelArea(ch)
    ch = upper(strtrim(string(ch)));
    area = "";
    % Pemetaan kasar berdasarkan awalan kanal 10-20/10-10.
    % Urutan penting: kanal perbatasan dipetakan lebih dahulu.
    % FT/TP/T -> Temporal; CP/P/PO -> Parietal; FC/FP/AF/F -> Frontal; C -> Central.
    if startsWith(ch,"FT") || startsWith(ch,"TP") || startsWith(ch,"T")
        area = "Temporal";
    elseif startsWith(ch,"CP") || startsWith(ch,"P")
        area = "Parietal";
    elseif startsWith(ch,"FC") || startsWith(ch,"FP") || startsWith(ch,"AF") || startsWith(ch,"F")
        area = "Frontal";
    elseif startsWith(ch,"C")
        area = "Central";
    end
end

function nm = safeName(s)
    nm = char(string(s));
    nm = strrep(nm,' ','_');
    nm = strrep(nm,'-','_');
end

function coords = channelCoordinates()
    % Koordinat 2D perkiraan tampak atas. x negatif=kiri, x positif=kanan,
    % y positif=depan, y negatif=belakang. Sesuaikan dengan montage aktual.
    names = ["FP1","FPZ","FP2","AF7","AF3","AFZ","AF4","AF8", ...
             "F7","F5","F3","F1","FZ","F2","F4","F6","F8", ...
             "FT7","FC5","FC3","FC1","FCZ","FC2","FC4","FC6","FT8", ...
             "T7","C5","C3","C1","CZ","C2","C4","C6","T8", ...
             "TP7","CP5","CP3","CP1","CPZ","CP2","CP4","CP6","TP8", ...
             "P7","P5","P3","P1","PZ","P2","P4","P6","P8", ...
             "PO7","PO3","POZ","PO4","PO8","O1","OZ","O2"];
    xy = [-0.34 0.91; 0 0.94; 0.34 0.91; -0.62 0.78; -0.30 0.77; 0 0.80; 0.30 0.77; 0.62 0.78; ...
          -0.82 0.48; -0.62 0.52; -0.43 0.58; -0.20 0.62; 0 0.65; 0.20 0.62; 0.43 0.58; 0.62 0.52; 0.82 0.48; ...
          -0.94 0.22; -0.68 0.30; -0.48 0.34; -0.23 0.38; 0 0.40; 0.23 0.38; 0.48 0.34; 0.68 0.30; 0.94 0.22; ...
          -0.98 0; -0.72 0; -0.49 0; -0.24 0; 0 0; 0.24 0; 0.49 0; 0.72 0; 0.98 0; ...
          -0.91 -0.24; -0.68 -0.28; -0.48 -0.32; -0.23 -0.36; 0 -0.38; 0.23 -0.36; 0.48 -0.32; 0.68 -0.28; 0.91 -0.24; ...
          -0.82 -0.48; -0.62 -0.52; -0.43 -0.58; -0.20 -0.62; 0 -0.65; 0.20 -0.62; 0.43 -0.58; 0.62 -0.52; 0.82 -0.48; ...
          -0.55 -0.72; -0.29 -0.77; 0 -0.80; 0.29 -0.77; 0.55 -0.72; -0.25 -0.91; 0 -0.94; 0.25 -0.91];
    coords = table(names(:),xy(:,1),xy(:,2),'VariableNames',{'Kanal','X','Y'});
end

function [x,y,z,labels] = getMappedChannels(rows,coords)
    x=[]; y=[]; z=[]; labels=strings(0,1);
    for i = 1:height(rows)
        ch = upper(strtrim(string(rows.Kanal(i))));
        idx = find(coords.Kanal==ch,1);
        if isempty(idx) || ~isfinite(rows.RataRata(i)), continue; end
        x(end+1,1)=coords.X(idx); %#ok<AGROW>
        y(end+1,1)=coords.Y(idx); %#ok<AGROW>
        z(end+1,1)=rows.RataRata(i); %#ok<AGROW>
        labels(end+1,1)=ch; %#ok<AGROW>
    end
end

function drawTopomap(ax,x,y,z,labels,featureLabel,clim)
    % Interpolasi topografi 2D dengan masking lingkaran kepala.
    hold(ax,'on');
    radius = 1;
    gridv = linspace(-1,1,180);
    [X,Y] = meshgrid(gridv,gridv);
    F = scatteredInterpolant(x,y,z,'natural','none');
    Z = F(X,Y);
    inside = (X.^2 + Y.^2) <= radius^2;
    Z(~inside) = NaN;

    % Bila interpolasi natural menghasilkan lubang kecil, coba nearest hanya
    % untuk mengisi area dalam kepala; nilai di luar kepala tetap NaN.
    if all(isnan(Z(:)))
        F = scatteredInterpolant(x,y,z,'linear','nearest');
        Z = F(X,Y);
        Z(~inside) = NaN;
    else
        holes = isnan(Z) & inside;
        if any(holes(:))
            Fn = scatteredInterpolant(x,y,z,'nearest','nearest');
            Zn = Fn(X,Y);
            Z(holes) = Zn(holes);
        end
    end

    contourf(ax,X,Y,Z,18,'LineColor','none');
    axis(ax,'equal'); axis(ax,[-1.12 1.12 -1.12 1.12]); axis(ax,'off');
    colormap(ax,parula(256));
    if nargin >= 7 && ~isempty(clim)
        caxis(ax,clim);
    end
    colorbar(ax);
    % Kontur kepala
    th = linspace(0,2*pi,300);
    plot(ax,cos(th),sin(th),'k','LineWidth',1.8);
    % Hidung
    plot(ax,[-0.10 0 0.10],[0.995 1.10 0.995],'k','LineWidth',1.8);
    % Telinga
    plot(ax,[-1 -1.07 -1.08 -1.04 -1],[-0.18 -0.12 0 0.12 0.18],'k','LineWidth',1.5);
    plot(ax,[1 1.07 1.08 1.04 1],[0.18 0.12 0 -0.12 -0.18],'k','LineWidth',1.5);
    scatter(ax,x,y,38,'k','filled','MarkerFaceColor','w','LineWidth',0.8);
    for i=1:numel(labels)
        text(ax,x(i),y(i),char(labels(i)),'FontSize',7,'HorizontalAlignment','center', ...
            'VerticalAlignment','middle','Color','k','FontWeight','bold');
    end
    title(ax,featureLabel,'Interpreter','none');
    hold(ax,'off');
end
