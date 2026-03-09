%% Definition of control modes
GFM_VF = 0; GFL_APC = 1; GFL_DVC = 2; GFM_APC = 3;
SCL_STEP = 5*1e9;
Fnom=50; Vnom_prim=400e3;%400e3;       % Nominal primary voltage (V)
Pnom=1000e6; Vnom_sec=320e3; Vnom_dc=640e3;
%% GLOBAL TEST SETTINGS
Ts_Power=20e-6 * 2; %% RICOSO has 2 kHz Ts_Control
Ts_Control=Ts_Power*2; Ts=Ts_Control;
PhaseDelay = 1*0.5*Ts_Control*2*pi*50;%% This delay influence EMT Simulation stability
% Analytical modeling setup
Hmin = 0.1/50; Hstep = Hmin/100; Hmax = 40; % pu

MMC_Y_PORT_NUM = 2; %% 3 for hybrid AC-DC admittance matrix, 2 for AC admittance matrix, 1 for DC admittance
%GFL_Iref_IS_PQref = 1; %% setting types of PQ controllers when implemented
SIMU_Vinj_FLAG = 1;

fb=50; wb=2*pi*fb;%base angular frequency
%% --------------------------------------
%% setting grid conditions
f0=50/fb;
U_RMS_pu=1; %% furtherly reducing it for current-limiting stability analysis
%% end here
w0=f0;%wb*1.0000;
%% grid frequency that may deviate from 50 Hz Used in the Injection Toolbox !!!
f1_Hz_Vinj=f0*fb; 
%% initVSM %% mp=2%, Tm=1/(2*pi*1.5)=0.1s, (droop) <-> Ta=Tm/mp, kpf=1/mp (VSM)
VSM.Ta  = 10*0.5;   % Ta    Time required to spin up in [s]
VSM.kpf = 20*2.5;   % kpf = deltaP/deltaf  in  [pu/pu] (reasonable: 2.5) % mp=Kdroop=1/kpf=0.05, Tm=mp*Ta=0.5=1/(2*pi*0.32Hz)
%% dividing kdf by 10 greatly reduce damping, which can be used to create instability
VSM.kdf = 0.125*1;  % kdf = deltaPhi/deltaf in [rad/(rad/s)]
VSM.f0  = 50;   % f0  = nominal frequency  [Hz]
VSM.ku  = 0.1*0;  % ku  = deltaU/deltaQ  in  [pu/pu] %% correponds to the xv in VI
VSM.Tu  = 0.02;    % time constant of Q/U-loop (AVR equivalent Time Constant): default as 0.3
VSM.VC.tau_rv = 1/(20*2*pi);
VSM.VC.rv = 0.01; %% 0.13 as default
VSM.VC.xv = 0.1*1;%%  either xv or Q(U)-droop should be applied (same effect), 0.11 default
%VSM.PLL = CCCTRL.PLL;
VSM.VTFF.OmLead = 2*pi*50*0; VSM.VTFF.OmLag  = 2*pi*1100;
VSM.IPF.Deadband = 0.2/50;
VSM.Eref = 1.1;
%
%% ---------------- AC Grid Setting ----------------------
Psc = Pnom * 3;  % Short circuit power (MVA), used for measuring impedance, in Simulink only representing X-part
X_R = 10; % X/R ratio, in EHV grid generally > 10: as for Tr X_R >= 50, for lines X_R >= 10 (headline/cable ) 
%Psc2 = Pnom * 20;
%% -----------------DC Cable data ----------------------
R_cable = 0.5 * 1;    % ohm
L_cable = 15e-3 * 1;   % (H)
%% -------------------------------------------------------
% Sequencer timing:
Tbrk1_On=0.0;                 % Closing time of breaker 1 (converter energizing)
Tbrk2_On=0.1;                 % Closing time (s) of breaker 2 (across start-up resistor)
%
Tdeblock=0.1;                 % Converter de-block time (s)
Ton_VDCreg=Tdeblock;               % VDC regulator turn-on time (s) - VDC Regulation
Tramping_Vdc_ref=Ton_VDCreg+0.1;           % Start time Vdc_ref ramping to nominal (s)
Slope_Vdc_ref=Vnom_dc/2;      % Slope Vdc_ref ramping (V/s)
%
Ton_PQreg=0.2;                  % Preg & Qreg regulators turn-on time (s), Inherited also by Energy control and other control modes
Tramping_Pref=Ton_PQreg+0.2;  % Start time Pref ramping(s)
Slope_Pref=0.5;               % Slope Pref ramping (V/s)
Tramping_Qref=Ton_PQreg+0.2;  % Start time Qref ramping(s)
Slope_Qref=0.5;               % Slope Pref ramping (V/s)
Ton_CROSSreg=Ton_PQreg+3;
%
Ton_Converter2=Ton_PQreg;             % Converter 2 equivalent switched-on time (s)
%
Nb_PM = 400;                      % Number of power module per arm
C_PM = 10e-3; % Power module capacitor (F) 
% Energy in kJ/MVA
W_kJ_MVA= 0.5 * C_PM * (Vnom_dc/Nb_PM)^2 * Nb_PM * 6 / (Pnom/1e6)/1e3;
Wt_ref_pu= 0.5 * C_PM * (Vnom_dc/Nb_PM)^2 * Nb_PM * 6 / Pnom; %% Wt in pu is also defined as electrostatic constant Hdc (typically varying from 5ms to 40ms)
Vc0_PM=0;                     % Capacitors initial voltage (V)
% Transformer impedance
Lxfo= 0.16;         % Total Leakage inductance (pu), default setting is 0.12 (it is 0.18 in INELFE link)
Rxfo= 0.002;        % default value is 0.003, Total winding resistance (pu)
Zbase= Vnom_sec^2/Pnom; Ybase=1/Zbase;
%% default setting for Larm_pu is 0.15 pu (same as in INELFE link)
Larm_pu=0.15; Larm=Larm_pu*(Zbase/wb); Cf_pu = 0.0262; Rf_pu = 0.01; %% found Cf_pu values: 0.074, 0.0157, 0.0262...;
Rarm_pu=Larm_pu/100; Rarm=Rarm_pu*Zbase; %% Lpu=L/(Zb/wb)=L*wb/Zb=Xpu
%% DC base to be checked
Sbase=Pnom;
Ubase=sqrt(2/3)*Vnom_sec; 
Ibase=2*Sbase/(3*Ubase); %Ib = Sb / Ub;
Kpwm = 0.5;
%% As all control variables are pu values obtained using AC base system, DC base should be carefully used.
%%  Udc0=Vnom_dc/Udcb;%in pu value
%% DC BASE not used anymore. The whole system then employs the AC base
Udcb=2*Ubase; Idcb=Sbase/Udcb;%=3/4*Ib; %%% Sb=1.5*Ub*Ib=Udcb*Idcb;
Udc0=Vnom_dc/Udcb;%in pu value
Zdcb=Udcb/Idcb; %%% 8/3*Zb;
Ydcb=1/Zdcb; Cdcb = 1/Zdcb/wb; Ldcb = Zdcb/wb;
%% Multiple SM capacitors are not like the single C in TL-VSC DC side, instead every arm has an equivalent Carm (thus in abc phases) 
Cbase = 1/Zbase/wb; %% defined in the way of Yc_pu = s*Cpu/wb like Zl_pu = s*Lpu/wb
Csm_pu = C_PM / Cbase; %% in per unit value
%
%% dq and Vdc measurement filter cut-off frequency:
Fn_filter=1000; % in Hz
Zeta_filter=1;

%% PLL: slow PLL can induce startup instability
CCCTRL.PLL.T  = 0.04/4; % default 0.04 s
Kp_PLL = 2/CCCTRL.PLL.T; %% Kp=2/Tpll
Ki_PLL = 1/(CCCTRL.PLL.T^2); %% Ki=1/Tpll^2
%
%% Active power regulator (Preg) : tau=100 ms
Kp_Preg= 0.5/3*1;                % Proportional gain
Ki_Preg= 1.0*10;                  % Integral gain
Limits_Preg = [ 2, -2 ];   % Output (Vdc_ref) Upper/Lower limits (pu)
%
%% Reactive power regulator (Qreg): tau=100ms
Kp_Qreg= 0.5/3*1;                % Proportional gain
Ki_Qreg= 1.0*10;                  % Integral gain
Limits_Qreg = 2*[ 0.42, -0.42 ]; % Output (Iq_ref) Upper/Lower limit (pu)
%
%% VDC regulator (VDCreg): tau=100ms, high bandwidth can make impedance extraction from EMT simulation difficult
Limits_VDCreg= [ 2.0  -2.0];   % Output Idref [Upper Lower] limits (pu)
if 0
Kp_VDCreg=1;                   % Proportional gain
Ki_VDCreg=10;                 % Integral gain
else %% the following larger parameters have better performance (02.08.2024)
Kp_VDCreg=4;                   % Proportional gain
Ki_VDCreg=100;
end

%% VAC regulator for GFM-VF mode
Kp_VACreg = 0.01;
Ki_VACreg = 10;
Limits_VACreg= [ 1.3  -1.3];
%
%% VAC for GFL-PV mode: tau=100ms 
Kp_VAC_GFL = 0.5;
Ki_VAC_GFL = 50;
%
%% AC Current regulator (Ireg):tau=1ms, design principle: Kp=ωi*Lf/wb, Ki=ωi*Rf 
Limits_Ireg= [ 2.0  -2.0];     % Output Vdq_conv [Upper Lower] limits (pu)
CCCTRL.CC.design.SCR = 4;
CCCTRL.CC.design.XR = 10;
CCCTRL.CC.design.TCC = 1e-3; % default 0.001 s
CCCTRL.CC.design.LCL.PU.L2 = 1/CCCTRL.CC.design.SCR;% pu 
CCCTRL.CC.design.LCL.PU.R2 = 1/CCCTRL.CC.design.XR/CCCTRL.CC.design.SCR;% pu 
CCCTRL.CC.kp = (Larm_pu/2 + CCCTRL.CC.design.LCL.PU.L2) / wb / CCCTRL.CC.design.TCC; %% Kp=Lpu/wb/Tcc
CCCTRL.CC.ki = (Rarm_pu/2 + CCCTRL.CC.design.LCL.PU.R2) / CCCTRL.CC.design.TCC; %% Ki=Rpu/Tcc
Kp_Ireg = CCCTRL.CC.kp; %% 
Ki_Ireg = CCCTRL.CC.ki; %% 
%
%% ZSCC controller (icir_z):tau=1ms, updated on 17.09.2024 (Influencing LF passivity)
Kp_Izscc = 10;
Ki_Izscc = 100;

%% CCSC (icir_2dq):tau=5ms, Updated on 17.09.2024 -tuned by checking the time of arriving 0.66*Step_value
Kp_Iccsc = 0.21;
Ki_Iccsc = 5.15;

%% Energy Controller:tau=50ms, tuning criterion is 5*tau to reach 98% steady-state value for a 2nd-order system response
Kp_WtReg = 40;
Ki_WtReg = Kp_WtReg / 0.025;

%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% ZSCC active damping
Rad_ZSCC = 0.5;
Tad_ZSCC = 1/(2*pi*5);

%% Feedforward coefficients:
Lff=Larm_pu/2;
Rff= Rarm_pu/2;
%
%% GFM inner-loop AVC & CC Control: design principle is Gpi_CC = ωi*Lf/wb + ωi*Rf/s and Gpi_VC = ωv*Cf + ωv/Rc/s (alternative Kpv=Cf*wv,Kiv=Cf*wv^2),e.g. with X/R=10
%% Source for above tuning rules? Self derivation to do
Kpv_GFM = 1; %% Kpv = Cpu/Tvc, e.g. Tvc=0.02, Cpu=0.02 -> Kp = 0.02/0.02 = 1
Kiv_GFM = 30*0;%% Kiv = Cpu/Tvc^2 (alternatively 0.5Cpu/Tvc^2 or 0.2Cpu/Tvc^2), e.g. Tvc=0.02, Kiv=0.5*0.02/0.02^2=25
Kpi_GFM = Kp_Ireg; %% Kp=Lpu/wb/Tcc, e.g. wb=314, Tcc=0.001, Lpu=0.3 (including grid reactance) -> Kp = 0.3/314/0.001 = 1
Kii_GFM = Ki_Ireg*1; %% Ki=Rpu/Tcc, e.g. Tcc=0.001, Lpu=0.03 (including grid reactance) -> Ki = 0.03/0.001 = 30
%
%% GFL QU droop control
CCCTRL.QU.Deadband = 0.03; %% nach VDE AR-N 4105 for Q(U) control
CCCTRL.QU.k = -10*1; %with grid-following (GFL) control ; %% Grid Code schauen und überprüfen, ob es positiv oder negativ sein soll
CCCTRL.QU.T = 6/3; %% nach VDE AR-N 4105 zu parametrieren
%
%% Start up settings
P_Ld1 = Psc/30;   % load (primary bus) (MW)
R_startup = 400;   % Startup resistance (Ohm)
%
%% DC smoothing reactor
Ldc_r=25e-3; % H %% 60 mH replaced by 25 mH - Source: W.Wang's book from CEPRI
Rdc_r=Ldc_r*wb/10;
Length_DCA=100; % km
%% DC line/cable +/-320kV: parameters
DC_INDEX = 1;
switch DC_INDEX
    case 1 %% DC line, parameter source: INELFE_DC-Cable
    Rdc_perKm=1.39e-2; % Ohms
    Ldc_perKm=1.59e-4; % H
    Cdc_perKm=1.31e-7; % F
    case 2 %% paramter set from CIGRE TB604 for DC cable +/-400kV
    Rdc_perKm=1.1e-2; % Ohms
    Ldc_perKm=2.6e-3; % H
    Cdc_perKm=1.91e-8; % F
    case 3 %% Parameters from the Book "Analysis and Mitigation of Broadband Oscillation in Renewable Energy Generation and AC/DC Transmission Systems", W.Wang,2023.
    Rdc_perKm=3.3e-3; % Ohms
    Ldc_perKm=2e-4; % H
    Cdc_perKm=1.5e-8; % F
end
%% AC Cables: parameters from the EHV-Grid
Length_ACA = Length_DCA; % km
Rac_perKm=2.5e-2; % Ohms
Lac_perKm=7.96e-4; % H, practicability to be checked
Cac_perKm=1.4e-8; % F
%% Lines
EHV_line.X  = 0.25;          %[Ohm/km]      inductive reactance
EHV_line.R  = EHV_line.X/10;         %[Ohm/km]      resistance per unit length 
EHV_line.L  = EHV_line.X/(50*2*pi); %[H/km]        inductance per unit length
EHV_line.Lm = 0;              %[H/km]        inductance per unit length
EHV_line.C  = 14e-9;         %[F/km]        capacitance per unit length 
EHV_line.Cm = EHV_line.C*1e-6;         %[F/km[km]          length
EHV.Li.pi_num = 1; 
EHV_line.LengthA = 50; % km
EHV_line.LengthB = 100; % km
%
%% Including Transformation matrices
Tabc2pn = [1    exp(j*2*pi/3)   exp(j*4*pi/3);  1    exp(j*4*pi/3)  exp(j*2*pi/3)]/3;
Tpn2abc = [1    1; exp(j*4*pi/3)   exp(j*2*pi/3);  exp(j*2*pi/3)  exp(j*4*pi/3)];
Tp_abc = [1    exp(-j*2*pi/3)   exp(j*2*pi/3)].';
Tn_abc = [1    exp(j*2*pi/3)   exp(-j*2*pi/3)].';

Tabc2pnz = [1    exp(j*2*pi/3)   exp(j*4*pi/3);  1    exp(j*4*pi/3)  exp(j*2*pi/3); 1   1   1]/3;
Tabc2pn0 = [1    exp(j*2*pi/3)   exp(j*4*pi/3);  1    exp(j*4*pi/3)  exp(j*2*pi/3); 0   0   0]/3;
Tpnz2abc = [1    1  1; exp(j*4*pi/3)   exp(j*2*pi/3)    1;  exp(j*2*pi/3)  exp(j*4*pi/3)    1];

Tabc2z = [1   1   1]/3; Tz2abc = [1; 1; 1];

Tpn2dq = [1    1;  -j     j]; %% inversed matrix is Tdq2pn = [1    j;  1     -j]/2;
Tdq2pn = inv(Tpn2dq);