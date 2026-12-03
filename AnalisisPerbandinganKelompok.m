% Analisis Perbandingan Kelompok
clear; 
clc; 
close all;

[fileA,pathA]=uigetfile('*.csv','Pilih CSV Addicted');
if isequal(fileA,0), error('File Addicted tidak dipilih'); 
end

[fileN,pathN]=uigetfile('*.csv','Pilih CSV Non-Addicted');
if isequal(fileN,0), error('File Non-Addicted tidak dipilih'); 
end

out=fullfile(pathA,'Analisis Perbandingan Kelompok');
outA=fullfile(out,'Addicted'); outN=fullfile(out,'Non-Addicted');
if ~exist(outA,'dir'), mkdir(outA); 
end
if ~exist(outN,'dir'), mkdir(outN); 
end

A=readtable(fullfile(pathA,fileA)); N=readtable(fullfile(pathN,fileN));

% Samakan variasi nama fitur rasio
if ismember('RatioAlphaBeta',A.Properties.VariableNames), A.Properties.VariableNames{strcmp(A.Properties.VariableNames,'RatioAlphaBeta')}='AlphaBetaRatio'; 
end
if ismember('RatioAlphaBeta',N.Properties.VariableNames), N.Properties.VariableNames{strcmp(N.Properties.VariableNames,'RatioAlphaBeta')}='AlphaBetaRatio'; 
end

features={'PowerAlpha','PowerBeta','RelativeAlpha','RelativeBeta','AlphaBetaRatio','Activity','Mobility','Complexity'};
labels={'Power Alpha','Power Beta','Relative Alpha','Relative Beta','Alpha/Beta Ratio','Hjorth Activity','Hjorth Mobility','Hjorth Complexity'};
keepFeature = ismember(features,A.Properties.VariableNames) & ismember(features,N.Properties.VariableNames);
features = features(keepFeature);
labels = labels(keepFeature);

if isempty(features), error('Nama kolom fitur tidak cocok. Periksa kolom CSV.'); 
end
for v={'Subjek','Segmen','Jawaban'}
 if ~ismember(v{1},A.Properties.VariableNames)||~ismember(v{1},N.Properties.VariableNames), error('Kolom %s tidak ditemukan.',v{1}); 
 end
end

SA=makeSummary(A,features,'Addicted'); SN=makeSummary(N,features,'Non-Addicted');
writetable(SA,fullfile(outA,'Ringkasan Fitur per Subjek.csv'));
writetable(SN,fullfile(outN,'Ringkasan Fitur per Subjek.csv'));
writetable([descriptives(SA,features);descriptives(SN,features)],fullfile(out,'Statistik Deskriptif.csv'));
plots(SA,features,labels,'Addicted',outA); plots(SN,features,labels,'Non-Addicted',outN);

if exist('swtest','file')~=2
 error(['Fungsi Shapiro-Wilk swtest.m tidak ditemukan pada MATLAB path. ' ...
 'Tambahkan swtest.m, lalu jalankan ulang. MATLAB tidak memiliki swtest sebagai fungsi bawaan standar.']);
end

R=table();
for j=1:numel(features)
 f=features{j};
 [ab,as]=paired(SA,f); [nb,ns]=paired(SN,f);
 R=[R;pairedTest(ab,as,'Addicted','Benar vs Salah',f)];
 R=[R;pairedTest(nb,ns,'Non-Addicted','Benar vs Salah',f)];
 R=[R;indTest(ab,nb,'Addicted vs Non-Addicted pada Benar',f)];
 R=[R;indTest(as,ns,'Addicted vs Non-Addicted pada Salah',f)];
 R=[R;indTest(ab-as,nb-ns,'Delta Benar-Salah antar kelompok',f)];
end

writetable(R,fullfile(out,'Hasil Perbandingan.csv'));
fprintf('Selesai. Hasil tersimpan di %s\n',out);

function S=makeSummary(T,F,Gname)
 jaw=cellstr(string(T.Jawaban));
 for i=1:numel(jaw)
  jaw{i}=strtrim(jaw{i});
  if strcmpi(jaw{i},'benar'), jaw{i}='Benar'; elseif strcmpi(jaw{i},'salah'), jaw{i}='Salah'; else, jaw{i}=''; end
 end
 
 T.Jawaban=jaw; T=T(strcmp(jaw,'Benar')|strcmp(jaw,'Salah'),:);
 sub=cellstr(string(T.Subjek));
 [g,su,se,co]=findgroups(sub,T.Segmen,T.Jawaban);
 X=nan(max(g),numel(F));
 
 for k=1:numel(F), X(:,k)=splitapply(@(x) mean(x(~isnan(x))),T.(F{k}),g); end
 Q=table(su,se,co,'VariableNames',{'Subjek','Segmen','Jawaban'});
 
 for k=1:numel(F), Q.(F{k})=X(:,k); end
 [g2,su2,co2]=findgroups(Q.Subjek,Q.Jawaban); Y=nan(max(g2),numel(F));
 
 for k=1:numel(F), Y(:,k)=splitapply(@(x) mean(x(~isnan(x))),Q.(F{k}),g2); end
 S=table(su2,co2,repmat({Gname},numel(su2),1),'VariableNames',{'Subjek','Jawaban','Kelompok'});
 
 for k=1:numel(F), S.(F{k})=Y(:,k); end
end

function D=descriptives(S,F)
 D=table();
 for k=1:numel(F)
  for c={'Benar','Salah'}
   x=S.(F{k})(strcmp(S.Jawaban,c{1})); x=x(~isnan(x));
   if isempty(x), m=NaN; sd=NaN; mn=NaN; mx=NaN; else, m=mean(x); sd=std(x); mn=min(x); mx=max(x); end
   t=table(S.Kelompok(1),c,F(k),numel(x),m,sd,mn,mx,'VariableNames',{'Kelompok','Kondisi','Fitur','N','Mean','SD','Minimum','Maksimum'});
   D=[D;t];
  end
 end
end

function [b,s]=paired(S,featureName)
 % featureName diterima sebagai teks/char, misalnya 'PowerAlpha'
 ids=unique(S.Subjek); b=nan(numel(ids),1); s=b;
 for i=1:numel(ids)
  ib=strcmp(S.Subjek,ids{i})&strcmp(S.Jawaban,'Benar');
  is=strcmp(S.Subjek,ids{i})&strcmp(S.Jawaban,'Salah');
  if any(ib), b(i)=S.(featureName)(find(ib,1)); end
  if any(is), s(i)=S.(featureName)(find(is,1)); end
 end
 ok=~isnan(b)&~isnan(s); b=b(ok); s=s(ok);
end

function T=pairedTest(x,y,G,cmp,F)
 ok=~isnan(x)&~isnan(y); x=x(ok); y=y(ok); d=x-y;
 pn=NaN; p=NaN; st=NaN; method='Tidak diuji';
 if numel(d)>=3
  [~,pn]=swtest(d,0.05);
  if pn>=0.05
   [~,p,~,z]=ttest(x,y); method='Paired t-test'; st=z.tstat;
  else
   [p,~,z]=signrank(x,y); method='Wilcoxon signed-rank'; if isfield(z,'signedrank'), st=z.signedrank; end
  end
 end
 T=resultRow(G,cmp,F,numel(d),pn,method,st,p,mean(x),mean(y));
end

function T=indTest(x,y,cmp,F)
 x=x(~isnan(x)); y=y(~isnan(y)); pn1=NaN; pn2=NaN; p=NaN; st=NaN; method='Tidak diuji';
 if numel(x)>=3 && numel(y)>=3
  [~,pn1]=swtest(x,0.05); [~,pn2]=swtest(y,0.05);
  if pn1>=0.05 && pn2>=0.05
   [~,p,~,z]=ttest2(x,y,'Vartype','equal'); method='Student independent t-test'; st=z.tstat;
  else
   [p,~,z]=ranksum(x,y); method='Mann-Whitney U'; if isfield(z,'ranksum'), st=z.ranksum; end
  end
 end
 T=resultRow('Kedua kelompok',cmp,F,numel(x)+numel(y),min(pn1,pn2),method,st,p,mean(x),mean(y));
end

function T=resultRow(G,cmp,F,n,pn,method,stat,p,m1,m2)
 if isnan(p), dec='Tidak dapat ditentukan'; elseif p<0.05, dec='Berbeda signifikan'; else, dec='Tidak berbeda signifikan'; end
 T=table({G},{cmp},{F},n,pn,{method},stat,p,m1,m2,{dec},'VariableNames', ...
 {'Kelompok','Perbandingan','Fitur','N','P_Normalitas','Metode_Uji','Statistik_Uji','P_Value','Mean_1','Mean_2','Keputusan'});
end

function plots(S,F,L,Gname,folder)
 safe=strrep(Gname,'-','');
 fig=figure('Color','w','Position',[50 50 1450 900]);
 for k=1:numel(F)
  subplot(3,3,k); b=S.(F{k})(strcmp(S.Jawaban,'Benar')); s=S.(F{k})(strcmp(S.Jawaban,'Salah'));
  boxplot([b;s],[repmat({'Benar'},numel(b),1);repmat({'Salah'},numel(s),1)]);
  title(L{k}); ylabel('Nilai fitur'); grid on;
 end

 % Sisakan ruang di bagian atas agar judul utama tidak bertabrakan dengan panel Power Alpha.
 axAll = findall(fig,'Type','axes');
 for axIdx = 1:numel(axAll)
  pos = get(axAll(axIdx),'Position');
  pos(2) = pos(2) - 0.025;
  pos(4) = pos(4) - 0.015;
  set(axAll(axIdx),'Position',pos);
 end
 
 if exist('sgtitle','file'), sgtitle(['Boxplot Benar vs Salah - ' Gname],'FontWeight','bold','FontSize',14); end
 set(findall(fig,'Type','axes'),'TitleFontSizeMultiplier',0.9);
 set(fig,'PaperPositionMode','auto');
 print(fig,fullfile(folder,['Boxplot Benar vs Salah_' safe '.png']),'-dpng','-r220'); 
 close(fig);
 fig=figure('Color','w','Position',[50 50 1450 900]);
 for k=1:numel(F)
  subplot(3,3,k); b=S.(F{k})(strcmp(S.Jawaban,'Benar')); s=S.(F{k})(strcmp(S.Jawaban,'Salah'));
  m=[mean(b) mean(s)]; sd=[std(b) std(s)]; bar(1:2,m); hold on; errorbar(1:2,m,sd,'k.','LineWidth',1.2);
  set(gca,'XTick',1:2,'XTickLabel',{'Benar','Salah'}); title(L{k}); ylabel('Mean +/- SD'); grid on;
 end

 if exist('sgtitle','file'), sgtitle(['Grafik Batang Mean +/- SD - ' Gname]); end
 print(fig,fullfile(folder,['Grafik Batang ErrorBar_' safe '.png']),'-dpng','-r220'); close(fig);
end

function [H, pValue, W] = swtest(x, alpha)
%SWTEST Shapiro-Wilk parametric hypothesis test of composite normality.
%   [H, pValue, SWstatistic] = SWTEST(X, ALPHA) performs the
%   Shapiro-Wilk test to determine if the null hypothesis of
%   composite normality is a reasonable assumption regarding the
%   population distribution of a random sample X. The desired significance 
%   level, ALPHA, is an optional scalar input (default = 0.05).
%
%   The Shapiro-Wilk and Shapiro-Francia null hypothesis is: 
%   "X is normal with unspecified mean and variance."
%
%   This is an omnibus test, and is generally considered relatively
%   powerful against a variety of alternatives.
%   Shapiro-Wilk test is better than the Shapiro-Francia test for
%   Platykurtic sample. Conversely, Shapiro-Francia test is better than the
%   Shapiro-Wilk test for Leptokurtic samples.
%
%   When the series 'X' is Leptokurtic, SWTEST performs the Shapiro-Francia
%   test, else (series 'X' is Platykurtic) SWTEST performs the
%   Shapiro-Wilk test.
% 
%    [H, pValue, SWstatistic] = SWTEST(X, ALPHA)
%
% Inputs:
%   X - a vector of deviates from an unknown distribution. The observation
%     number must exceed 3 and less than 5000.
%
% Optional inputs:
%   ALPHA - The significance level for the test (default = 0.05).
%  
% Outputs:
%  SWstatistic - The test statistic (non normalized).
%
%   pValue - is the p-value, or the probability of observing the given
%     result by chance given that the null hypothesis is true. Small values
%     of pValue cast doubt on the validity of the null hypothesis.
%
%     H = 0 => Do not reject the null hypothesis at significance level ALPHA.
%     H = 1 => Reject the null hypothesis at significance level ALPHA.
%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%                Copyright (c) 17 March 2009 by Ahmed Ben Saïda          %
%                 Department of Finance, IHEC Sousse - Tunisia           %
%                       Email: ahmedbensaida@yahoo.com                   %
%                    $ Revision 3.0 $ Date: 18 Juin 2014 $               %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%


%
% References:
%
% - Royston P. "Remark AS R94", Applied Statistics (1995), Vol. 44,
%   No. 4, pp. 547-551.
%   AS R94 -- calculates Shapiro-Wilk normality test and P-value
%   for sample sizes 3 <= n <= 5000. Handles censored or uncensored data.
%   Corrects AS 181, which was found to be inaccurate for n > 50.
%   Subroutine can be found at: http://lib.stat.cmu.edu/apstat/R94
%
% - Royston P. "A pocket-calculator algorithm for the Shapiro-Francia test
%   for non-normality: An application to medicine", Statistics in Medecine
%   (1993a), Vol. 12, pp. 181-184.
%
% - Royston P. "A Toolkit for Testing Non-Normality in Complete and
%   Censored Samples", Journal of the Royal Statistical Society Series D
%   (1993b), Vol. 42, No. 1, pp. 37-43.
%
% - Royston P. "Approximating the Shapiro-Wilk W-test for non-normality",
%   Statistics and Computing (1992), Vol. 2, pp. 117-119.
%
% - Royston P. "An Extension of Shapiro and Wilk's W Test for Normality
%   to Large Samples", Journal of the Royal Statistical Society Series C
%   (1982a), Vol. 31, No. 2, pp. 115-124.
%

%
% Ensure the sample data is a VECTOR.
%

if numel(x) == length(x)
    x  =  x(:);               % Ensure a column vector.
else
    error(' Input sample ''X'' must be a vector.');
end

%
% Remove missing observations indicated by NaN's and check sample size.
%

x  =  x(~isnan(x));

if length(x) < 3
   error(' Sample vector ''X'' must have at least 3 valid observations.');
end

if length(x) > 5000
    warning('Shapiro-Wilk test might be inaccurate due to large sample size ( > 5000).');
end

%
% Ensure the significance level, ALPHA, is a 
% scalar, and set default if necessary.
%

if (nargin >= 2) && ~isempty(alpha)
   if ~isscalar(alpha)
      error(' Significance level ''Alpha'' must be a scalar.');
   end
   if (alpha <= 0 || alpha >= 1)
      error(' Significance level ''Alpha'' must be between 0 and 1.'); 
   end
else
   alpha  =  0.05;
end

% First, calculate the a's for weights as a function of the m's
% See Royston (1992, p. 117) and Royston (1993b, p. 38) for details
% in the approximation.

x       =   sort(x); % Sort the vector X in ascending order.
n       =   length(x);
mtilde  =   norminv(((1:n)' - 3/8) / (n + 1/4));
weights =   zeros(n,1); % Preallocate the weights.

if kurtosis(x) > 3
    
    % The Shapiro-Francia test is better for leptokurtic samples.
    
    weights =   1/sqrt(mtilde'*mtilde) * mtilde;

    %
    % The Shapiro-Francia statistic W' is calculated to avoid excessive
    % rounding errors for W' close to 1 (a potential problem in very
    % large samples).
    %

    W   =   (weights' * x)^2 / ((x - mean(x))' * (x - mean(x)));

    % Royston (1993a, p. 183):
    nu      =   log(n);
    u1      =   log(nu) - nu;
    u2      =   log(nu) + 2/nu;
    mu      =   -1.2725 + (1.0521 * u1);
    sigma   =   1.0308 - (0.26758 * u2);

    newSFstatistic  =   log(1 - W);

    %
    % Compute the normalized Shapiro-Francia statistic and its p-value.
    %

    NormalSFstatistic =   (newSFstatistic - mu) / sigma;
    
    % Computes the p-value, Royston (1993a, p. 183).
    pValue   =   1 - normcdf(NormalSFstatistic, 0, 1);
    
else
    
    % The Shapiro-Wilk test is better for platykurtic samples.

    c    =   1/sqrt(mtilde'*mtilde) * mtilde;
    u    =   1/sqrt(n);

    % Royston (1992, p. 117) and Royston (1993b, p. 38):
    PolyCoef_1   =   [-2.706056 , 4.434685 , -2.071190 , -0.147981 , 0.221157 , c(n)];
    PolyCoef_2   =   [-3.582633 , 5.682633 , -1.752461 , -0.293762 , 0.042981 , c(n-1)];

    % Royston (1992, p. 118) and Royston (1993b, p. 40, Table 1)
    PolyCoef_3   =   [-0.0006714 , 0.0250540 , -0.39978 , 0.54400];
    PolyCoef_4   =   [-0.0020322 , 0.0627670 , -0.77857 , 1.38220];
    PolyCoef_5   =   [0.00389150 , -0.083751 , -0.31082 , -1.5861];
    PolyCoef_6   =   [0.00303020 , -0.082676 , -0.48030];

    PolyCoef_7   =   [0.459 , -2.273];

    weights(n)   =   polyval(PolyCoef_1 , u);
    weights(1)   =   -weights(n);
    
    if n > 5
        weights(n-1) =   polyval(PolyCoef_2 , u);
        weights(2)   =   -weights(n-1);
    
        count  =   3;
        phi    =   (mtilde'*mtilde - 2 * mtilde(n)^2 - 2 * mtilde(n-1)^2) / ...
                (1 - 2 * weights(n)^2 - 2 * weights(n-1)^2);
    else
        count  =   2;
        phi    =   (mtilde'*mtilde - 2 * mtilde(n)^2) / ...
                (1 - 2 * weights(n)^2);
    end
        
    % Special attention when n = 3 (this is a special case).
    if n == 3
        % Royston (1992, p. 117)
        weights(1)  =   1/sqrt(2);
        weights(n)  =   -weights(1);
        phi = 1;
    end

    %
    % The vector 'WEIGHTS' obtained next corresponds to the same coefficients
    % listed by Shapiro-Wilk in their original test for small samples.
    %

    weights(count : n-count+1)  =  mtilde(count : n-count+1) / sqrt(phi);

    %
    % The Shapiro-Wilk statistic W is calculated to avoid excessive rounding
    % errors for W close to 1 (a potential problem in very large samples).
    %

    W   =   (weights' * x) ^2 / ((x - mean(x))' * (x - mean(x)));

    %
    % Calculate the normalized W and its significance level (exact for
    % n = 3). Royston (1992, p. 118) and Royston (1993b, p. 40, Table 1).
    %

    newn    =   log(n);

    if (n >= 4) && (n <= 11)
    
        mu      =   polyval(PolyCoef_3 , n);
        sigma   =   exp(polyval(PolyCoef_4 , n));    
        gam     =   polyval(PolyCoef_7 , n);
    
        newSWstatistic  =   -log(gam-log(1-W));
    
    elseif n > 11
    
        mu      =   polyval(PolyCoef_5 , newn);
        sigma   =   exp(polyval(PolyCoef_6 , newn));
    
        newSWstatistic  =   log(1 - W);
    
    elseif n == 3
        mu      =   0;
        sigma   =   1;
        newSWstatistic  =   0;
    end

    %
    % Compute the normalized Shapiro-Wilk statistic and its p-value.
    %

    NormalSWstatistic   =   (newSWstatistic - mu) / sigma;
    
    % NormalSWstatistic is referred to the upper tail of N(0,1),
    % Royston (1992, p. 119).
    pValue       =   1 - normcdf(NormalSWstatistic, 0, 1);
    
    % Special attention when n = 3 (this is a special case).
    if n == 3
        pValue  =   6/pi * (asin(sqrt(W)) - asin(sqrt(3/4)));
        % Royston (1982a, p. 121)
    end
    
end

%
% To maintain consistency with existing Statistics Toolbox hypothesis
% tests, returning 'H = 0' implies that we 'Do not reject the null 
% hypothesis at the significance level of alpha' and 'H = 1' implies 
% that we 'Reject the null hypothesis at significance level of alpha.'
%

H  = (alpha >= pValue);
end