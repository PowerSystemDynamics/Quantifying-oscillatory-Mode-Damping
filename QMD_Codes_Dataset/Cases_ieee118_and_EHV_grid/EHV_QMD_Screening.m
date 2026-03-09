%% Mainly for contructing the Ykk 
EHV_initSimu %% loading the parameters for EHV
my_MMC_param %% loading the parameters of EHV and MMC/TL-VSC

ANALYTICAL_FLAG = 1;
MEAS_FLAG = 1;

fb=50;
wb=2*pi*fb;%base angular frequency

VSC_TYPE = 2; %% 1 for MMC, 2 for TL-VSC
if 0
MMC=MMC1; mStru1 = my_GetZ_VSC(MMC); %% getZ() only applies to "MMC"!!!
MMC=MMC2; mStru2 = my_GetZ_VSC(MMC); %% getZ() only applies to "MMC"!!!
MMC=MMC3; mStru3 = my_GetZ_VSC(MMC); %% getZ() only applies to "MMC"!!!
MMC=MMC4; mStru4 = my_GetZ_VSC(MMC); %% getZ() only applies to "MMC"!!!
end

if 0
    PLOT_Y_OR_Z_FLAG = 2; %% 1 for Y, 2 for Z
    MMC=MMC3; mStru = my_GetZ_VSC(MMC);
    %% Plot MMC analytical impedances/admittances
    plot_analytical_fun(mStru.f_buf,mStru.Zmmc_pu_buf,mStru.Ymmc_pu_buf,PLOT_Y_OR_Z_FLAG);
    %% Get and Plot measured impedances/admittances
    plot_meas_fun(mStru.mMeas.Zmeas_pu_buf,mStru.mMeas.Ymeas_pu_buf,PLOT_Y_OR_Z_FLAG);
    return;
end

if ANALYTICAL_FLAG == 0 && MEAS_FLAG == 1
    f_buf = mStru1.mMeas.Ymeas_pu_buf(:, 1);
    Yvsc1_buf = mStru1.mMeas.Ymeas_pu_buf(:, 2:end);
    Yvsc2_buf = mStru2.mMeas.Ymeas_pu_buf(:, 2:end);
    Yvsc3_buf = mStru3.mMeas.Ymeas_pu_buf(:, 2:end);
    Yvsc4_buf = mStru4.mMeas.Ymeas_pu_buf(:, 2:end);
else
    f_buf = mStru1.f_buf;
    Yvsc1_buf = mStru1.Ymmc_pu_buf;
    Yvsc2_buf = mStru2.Ymmc_pu_buf;
    Yvsc3_buf = mStru3.Ymmc_pu_buf;
    Yvsc4_buf = mStru4.Ymmc_pu_buf;
end
[~, k_by_k] = size(Yvsc1_buf);
kk_val = sqrt(k_by_k);

%% Grid-level Modelling and RMA Study (4 AC buses, each has dq ports)
for k=1:1:length(f_buf)
    
    f=f_buf(k); % Hz
    w=2*pi*f;
    s=j*w;

    %% +++++++++++++++++++++++++++++++++++++++
    %Pac1 = 3.2*Pnom; %% CSCR=2.0 for P=0.8 & Q=0.15
    %% ++++++++++++++++++++++++++++++++++++++++
    Zbase_sys = Vnom_prim^2/Pnom;
    %% Simulink calculates the L-based SCL, resulting Xgrid = Zg_mag
    Xg = Vnom_prim^2/Pac1 * X_R/sqrt(X_R^2+1^2);
    %Xg = Vnom_prim^2/Pac1;
    Rg = Xg/X_R; Lg = Xg/wb; %% abs
    Zgac = [Rg+(s+1j*wb)*Lg            0
                0                   Rg+(s-1j*wb)*Lg]/Zbase_sys;
    %Zgac=Zgac/Zbase*Vnom_sec^2/Vnom_prim^2;
    Ygac=inv(Zgac);
    %% VSCs
    Ztr = [Rxfo+(s+1j*wb)*Lxfo/wb            0
                0                   Rxfo+(s-1j*wb)*Lxfo/wb];
    Yvsc1 = reshape(Yvsc1_buf(k, :),[kk_val,kk_val]).';
    Yvsc2 = reshape(Yvsc2_buf(k, :),[kk_val,kk_val]).';
    Yvsc3 = reshape(Yvsc3_buf(k, :),[kk_val,kk_val]).';
    Yvsc4 = reshape(Yvsc4_buf(k, :),[kk_val,kk_val]).';
    %% adapting measured converter impedance: mMeas.Zsiso only valid for the Zgrid used in impedance-scan
    f_idx = 0; f_meas = mStru1.mMeas.Zmeas_pu_buf(:,1);
    f_idx = abs(f_meas-f)<1e-12; f_idx = find(f_idx==1); %f_meas(f_idx),
    if 0
        %% If merging VSC-transfomer into grid impedance
        Ygac = inv(Zgac+Ztr); Zgac=inv(Ygac);
    else       
    %% Merging MMC-transformer into MMC impedance: updated on 02.2026, pu does not change with voltage level,e.g. for transformer
        Zvsc1 = (inv(Yvsc1)+Ztr); Yvsc1 = inv(Zvsc1); 
        Zvsc2 = (inv(Yvsc2)+Ztr); Yvsc2 = inv(Zvsc2); 
        Zvsc3 = (inv(Yvsc3)+Ztr); Yvsc3 = inv(Zvsc3); 
        Zvsc4 = (inv(Yvsc4)+Ztr); Yvsc4 = inv(Zvsc4); 
        if ANALYTICAL_FLAG == 1
            Zmmc1_pu_buf(k,:) = reshape(Zvsc1.',1,[]);
            Zmmc2_pu_buf(k,:) = reshape(Zvsc2.',1,[]);
            Zmmc3_pu_buf(k,:) = reshape(Zvsc3.',1,[]);
            Zmmc4_pu_buf(k,:) = reshape(Zvsc4.',1,[]);
        end
        if f_idx ~= 0
            Zmeas_vec = mStru1.mMeas.Zmeas_pu_buf(f_idx,2:5);
            Zmeas_vsc1 = reshape(Zmeas_vec,[2,2]).' + Ztr;
        end
    end
    if f_idx ~= 0
        mStru1.mMeas.Zsiso_pu_buf(f_idx,2) = Zmeas_vsc1(1,1)-Zmeas_vsc1(1,2)*Zmeas_vsc1(2,1) / (Zmeas_vsc1(2,2)+Zgac(2,2));
        mStru1.mMeas.Zsiso_pu_buf(f_idx,3) = Zmeas_vsc1(2,2)-Zmeas_vsc1(2,1)*Zmeas_vsc1(1,2) / (Zmeas_vsc1(1,1)+Zgac(1,1));
        %mStru1.mMeas.Zsiso_pu_buf(f_idx,2)=mStru1.mMeas.Zsiso_pu_buf(f_idx,2)+Rxfo+j*(2*pi*f_meas(f_idx)+wb)*Lxfo/wb;
        %mStru1.mMeas.Zsiso_pu_buf(f_idx,3)=mStru1.mMeas.Zsiso_pu_buf(f_idx,3)+Rxfo+j*(2*pi*f_meas(f_idx)-wb)*Lxfo/wb;
    end

    %% Load Modelling
    Zload_f1 = Vnom_prim^2/Pload/(1-j*tan(acos(pf)));
    % Rload = real(Vnom_prim^2/Pload/(1+j*tan(acos(pf))));
    % Lload = -imag(Vnom_prim^2/Pload/(1+j*tan(acos(pf)))) / wb;
    Rload = real(Zload_f1); Lload = imag(Zload_f1)/wb;
    Zload = [Rload+(s+1j*wb)*Lload            0
                0                   Rload+(s-1j*wb)*Lload]/Zbase_sys;
    Yload = inv(Zload);
       
    %% parallel AC lines: nominal pi model
    Rline = EHV_line.R * EHV_line.LengthA / 2 ;%  = 0.025;         %[Ohm/km]      resistance per unit length 
    Lline = EHV_line.L * EHV_line.LengthA / 2;%  = EHV_line.X/(50*2*pi)*1e3;%[mH/km]        inductance per unit length
    Cline = EHV_line.C * EHV_line.LengthA * 2;%  = 14;         %[nF/km]
    ZsLi = [Rline + (s+1j*wb)*Lline     0
            0       Rline + (s-1j*wb)*Lline]/Zbase_sys;
    YsLiA = inv(ZsLi);
    YpLiA = [(s+1j*wb)*Cline/2     0
                0     (s-1j*wb)*Cline/2 ]*Zbase_sys;
    %% Line B
    Rline = EHV_line.R * EHV_line.LengthB / 2 ;%  = 0.025;         %[Ohm/km]      resistance per unit length 
    Lline = EHV_line.L * EHV_line.LengthB / 2;%  = EHV_line.X/(50*2*pi)*1e3;%[mH/km]        inductance per unit length
    Cline = EHV_line.C * EHV_line.LengthB * 2;%  = 14;         %[nF/km]
    ZsLi = [Rline + (s+1j*wb)*Lline     0
            0       Rline + (s-1j*wb)*Lline]/Zbase_sys;
    YsLiB = inv(ZsLi);
    YpLiB = [(s+1j*wb)*Cline/2     0
                0     (s-1j*wb)*Cline/2 ]*Zbase_sys;

    
    %% Nodal Admittance Matrix
    %% ++++++++++++++++++++++++++++++
    NODE_NUM = 4;
    %% ++++++++++++++++++++++++++++++
    nbus = 2*NODE_NUM; %% considering dq components

    if NODE_NUM == 4 %% CONV_CTRL_TYPE == 3 %% ConvN=CC, ConvS=VSM
        %%       EHV-W                               EHV-N               EHV-E                               EHV-S
        Ykk = [ 1*Yvsc1+Ygac+YsLiA+YpLiA+YsLiB+YpLiB   -YsLiA               zeros(2,2)                          -YsLiB
                -YsLiA                       Yvsc2+2*YsLiA+2*YpLiA          -YsLiA                            zeros(2,2)
                zeros(2,2)                           -YsLiA         1*Yvsc3+1*Yload+YsLiA+YpLiA+YsLiB+YpLiB     -YsLiB
                -YsLiB                               zeros(2,2)          -YsLiB                     Yvsc4+2*YsLiB+2*YpLiB];
    elseif NODE_NUM == 3
        %%     EHV-N                                EHV-W                                   EHV-S
        Ykk = [Yvsc2+YsLiA+YpLiA                    -YsLiA                              zeros(2,2)
                -YsLiA                       Ygac+YsLiB+YpLiB+YsLiA+YpLiA+Yvsc1         -YsLiB
               zeros(2,2)                           -YsLiB                          Yvsc4+YsLiB+YpLiB];
    elseif NODE_NUM == 2
        %%     EHV-W                                EHV-S 
        Ykk = [Ygac+YsLiB+YpLiB+Yvsc1*0               -YsLiB
               -YsLiB                               Yvsc4+YsLiB+YpLiB];
    elseif NODE_NUM == 1
        Ykk = Ygac+Yvsc1;
    end

    Ykk_buf(k,:)= reshape(Ykk.',1,[]);

    %% Save frequency-sweep results in buffers for further analysis
    Ygac_pu_buf(k, :)= reshape(Ygac.',1,[]);

    %% DC modeling by simplifying MMC2 as an ideal DC voltage source
    Zdc_r = 2*(Rdc_r+s*Ldc_r)/Zbase;
    YpDC = s*Cdc_perKm*Length_DCA/2/Ybase / 2;
    ZsDC = (Rdc_perKm+s*Ldc_perKm)*Length_DCA/Zbase * 2;
    Ygdc_pu = 1 / ( Zdc_r+1/(YpDC+1/(ZsDC+1/(YpDC+1/Zdc_r))) ) + s*12*C_PM/Nb_PM/2*Zbase;
    Ygdc_pu_buf(k) = Ygdc_pu;

    
end
%%%%%%%%%% END %%%%%%%%%%%%%%%%%
if 0
my_SISO_fun(f_buf,mStru1.Zmmc_pu_buf,Ygac_pu_buf,Ygdc_pu_buf,mStru1.mMeas);
return,
end
%% --------------------------------------------------------------------
RMA_CURVE_FLAG = 0;
RMAout = my_RMA_fun(f_buf,Ykk_buf,RMA_CURVE_FLAG);
if RMA_CURVE_FLAG == 1
    return,
end
fk_RMA = RMAout(:,5);
D_RMA = RMAout(:,6);
%fk_RMA2pole = RMAout(:,7);
if 0
    semilogx(fk_RMA, D_RMA,'rx'), hold on, grid on
    xlabel('{\it f} in Hz'), ylabel(['\zeta in pu']);
    %title('EHV Grid')
    %legend('Modes (Z-Curves)')
else
    sigma = -D_RMA.*fk_RMA*2*pi; wd = sqrt(1-D_RMA.^2).*fk_RMA*2*pi;
    plot(sigma, wd,'rx'), hold on, grid on
    %legend('Eigenvalues (Z-Curves)')
end
%my_ACDC_int(f_buf, Zmmc_pu_buf, Ygac_pu_buf, Ygdc_pu_buf, mMeas);
%det_stability_fun(f_buf,Ykk_sys_buf);
%% --------------------------------------------------------------------
