% ------------------------------------------------------------
% Prony method applied to a waveform/curve
% Example: damping oscillation fitting
% ------------------------------------------------------------

clear; clc; close all;

addpath([pwd '/vfit3'])
%% available at https://www.sintef.no/en/software/vector-fitting/downloads/vfit3/
% ------------------------------------------------------------
% Read curve data from a MATLAB .fig file
% ------------------------------------------------------------

%% Open figure invisibly
fig = openfig('EHV-QMD-Zcuves', 'invisible');
fig2 = openfig('EHV-QMD-Eigens-Cmp');
fig_num = fig2.Number;

%% Find all axes (subplots)
ax = findobj(fig, 'Type', 'axes');

% Reverse order (MATLAB usually returns them backwards)
ax = flipud(ax);

%% Loop through subplots
for i = 1:length(ax)

    % fprintf('\n====================\n');
    % fprintf(' Subplot %d\n', i);
    % fprintf('====================\n');

    % Get ALL children
    children = allchild(ax(i));

    for k = 1: length(children)

        obj = children(k);

        % Display object type
        %disp(class(obj));

        try
            xData = get(obj, 'XData');
            yData = get(obj, 'YData');

            % fprintf('Object %d: %d points found\n', ...
            %         k, length(xData));

            % Store data
            data(i).obj(k).x = xData;
            data(i).obj(k).y = yData;

        catch
            %fprintf('Object %d has no XData/YData\n', k);
        end

    end
end
%% ++++++++++++++++++++++++ Case Setting +++++++++++++++++++++++
SCL_vec = [0.0 0.1 0.2 0.3 0.4];
for scl_idx = 1:5
SCL = SCL_vec(scl_idx); %% or SCR, varied within 0 - 0.4, in step of 0.1
CASE_NO = 1 + SCL*10; % s
Z_NUM = 8;
%% ++++++++++++++++++++++++ Case Setting +++++++++++++++++++++++

%% plot extracted data
if scl_idx == 1

figure;
nSub = length(ax);
for i = 1:nSub
    subplot(nSub,1,i);
    hold on;
    for k = 1:Z_NUM
        k_case = k+(CASE_NO-1)*Z_NUM;
        plot(data(i).obj(k_case).x,data(i).obj(k_case).y,'LineWidth',1.5);
        set(gca, 'XScale', 'log'), 
        %semilogx(data(i).obj(k_case).x,data(i).obj(k_case).y,'LineWidth',1.5);
    end
    grid on;
    title(['Extracted Subfig. ', num2str(i)]);
    xlabel('f in Hz')
    if i == 1
        ylabel('Mag.'); set(gca, 'YScale', 'log'); ylim([1e-2 1e2])
    elseif i == 2
        ylabel('Real');
    else
        ylabel('Imag.');
    end
end

end

x = data(2).obj(1).x;
for zm_idx=1:Z_NUM
    y_real(zm_idx,:) = data(2).obj(zm_idx+(CASE_NO-1)*Z_NUM).y;
    y_imag(zm_idx,:) = data(3).obj(zm_idx+(CASE_NO-1)*Z_NUM).y;
end

% % Step 1: prepare complex data
Z = y_real + 1j * y_imag;   % assume already complex
w = 2*pi*x;%(:);  % frequency in rad/s
s = 1j*w;

%% Step 2: vector fitting (SINTEF vectfit3 required)
% Initial model order
n_poles = 22;
% % Log-spaced initial poles (stable start guess)
poles = -logspace(1, 4, n_poles);

% VF options
opts.relax = 1;
opts.stable = 0;
opts.asymp = 3;
opts.spy2 = 0;
% opts.skip_pole = 0;
% opts.skip_res = 0;
opts.weight = [];
weight = ones(Z_NUM, length(w));
% Run vector fitting (1 iteration call)
[SER, poles, res, sys_fit] = vectfit3(Z, s, poles, weight, opts);

% figure,
% nSub = length(ax);
% for i = 1:nSub
%     subplot(nSub,1,i);
%     hold on;
%     for k = 1:Z_NUM
%         k_case = k+(CASE_NO-1)*Z_NUM;
%         if i == 1
%             plot(data(i).obj(k_case).x,abs(sys_fit(k,:)),'LineWidth',1.5);
%             xlabel('f in Hz'); ylabel('Mag.'); set(gca, 'YScale', 'log'), ylim([1e-2 1e2])
%         elseif i == 2
%             plot(data(i).obj(k_case).x,real(sys_fit(k,:)),'LineWidth',1.5);
%             xlabel('f in Hz'); ylabel('Real');
%         else
%             plot(data(i).obj(k_case).x,imag(sys_fit(k,:)),'LineWidth',1.5);
%             xlabel('f in Hz'); ylabel('Imag.');
%         end
%         set(gca, 'XScale', 'log')
%         %semilogx(data(i).obj(k_case).x,data(i).obj(k_case).y,'LineWidth',1.5);
%     end
%     grid on;
%     title(['Fitted Subfigure ', num2str(i)]);
% end


% tf_fit = tf(sys_fit);
% disp(tf_fit);

%% Pole analysis
% disp('Estimated poles:');
% disp(poles);

poles = poles(imag(poles)>0); %% get conjugate complex poles
%% Damping and frequency estimation
sigma = real(poles);
freq = imag(poles)/(2*pi);
zeta = -real(poles)./abs(poles); %% = -(-zeta*wn) / wn
%zeta = -sigma_new ./ sqrt(sigma_new.^2 + (2*pi*freq_new).^2);
idx = (abs(zeta) <= 0.3);
freq_new = freq(idx).';
sigma_new = sigma(idx).';
zeta_new = zeta(idx).';

disp('Estimated modal frequencies [Hz]:');
disp(freq_new);

disp('Estimated damping ratios:');
disp(zeta_new);
figure(fig_num), hold on,
plot(freq_new,zeta_new,'bo'), hold on, grid on
set(gca, 'XScale', 'log')
%semilogx(fn,damping,'b+', fd,damping,'bsquare'), hold on, grid on
%plot(sigma, wd,'rx'), hold on, grid on
%legend('Eigenvalues (QMD)','Eigenvalues (VF)')
legend('Eigenvalues (QMD)','','','','','Eigenvalues (VF)')

%xlabel('{\it f} in Hz'), ylabel(['\zeta in pu']);
%test_cases_ieee
end