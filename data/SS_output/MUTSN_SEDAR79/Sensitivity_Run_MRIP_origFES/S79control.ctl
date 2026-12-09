#V3.30.22.1				The #V is for future implementation of version specific file formatting																																				
#C this is an example control file setup				Lines at top of file beginning with #C will be retained and included in output									Key																											
#_data_and_control_files: data.ss // control.ss														Input value																										
# Beginning of Control File Inputs														Comment in SS file																										
0	# 0 means do not read wtatage.ss; 1 means read and use wtatage.ss and also read and use growth parameters													Guidance to other tabs and notes																										
1	#_N_Growth_Patterns													Note regarding a specific line (mouse over)																										
1	#_N_platoons_Within_GrowthPattern						Cond indicates that input in the line is only needed given a previous input; 																																	
#_Cond	 #_Morph_between/within_stdev_ratio (no read if N_morphs=1)						in this case, only need to include lines 7 and 8 if N_platoons was >1.																																	
#_Cond  	#vector_Morphdist_(-1_in_first_val_gives_normal_approx)																																							
# RECRUITMENT DISTRIBUTION AND TIMING----------------------------------------------------------------------------------------------------				See Rec_dist tab for more information these options. Best practice: method 4 should be used when there is 1 growth pattern, 1 settlement event, and 1 area.																																				
4	# recr_dist_method for parameters: 2=main effects for GP, Area, Settle timing; 3=each Settle entity; 4=none (only when N_GP*Nsettle*pop==1)																																							
1	# not yet implemented; Future usage: Spawner-Recruitment: 1=global; 2=by area							For now, only option is to use a 1 on this line																																
1	#  number of recruitment settlement assignments 							Denotes # of lines to read under the line: #GPat month  area age (for each settlement assignment)																																
0	# unused option							Value should always be 0																																
#Gpat	 month 	 area	 age (for each settlement assignment)																																					
1	13	1	1																																					
#	Additional lines are added depending on the number of recruitment settlement events (see Recruitment Timing and Distribution in the SS user manual for more details)																																							
#																																								
# MOVEMENT-------------------------------------------------------------------------------------------------------------------------------																																								
#_Cond 1 # N_movement_definitions goes here if Nareas > 1	# N_movement_definitions goes here if N_areas > 1									Movement: For more information, see the movement sheet and the movement section of the user manual																														
#_Cond 1.0 # first age that moves (real age at begin of season, not integer) also cond on do_migration>0	# first age that moves (real age at begin of season, not integer) also cond on do_migration>0																																							
#_Cond 1 1 1 2 4 10 # example move definition for seas=1, morph=1, source=1 dest=2, age1=4, age2=10		# example move definition for seas=1, morph=1, source=1 dest=2, age1=4, age2=10																																						
#																																								
# BLOCK SETUP----------------------------------------------------------------------------------------------------------------------------																																								
3	#_Nblock_Patterns				For control file setup with block patterns, see Blocks&Time-varying sheet and Time Blocks section of the user manual																																			
2	2	2	#_blocks_per_pattern																																					
# begin and end years of blocks																																								
1992	2017	#COM OTH RETENTION -Beginning and ending years for blocks in design 1; years not assigned to a block period retain the baseline value for a parameter that uses thispattern																																						
2018	2024	#COM OTH RETENTION																																						
1995	2017	#REC EAST&WEST RETENTION																																						
2018	2024	#REC EAST&WEST RETENTION																																						
2016	2019	#GOM Video Index - FWRI and SRFV																																						
2020	2024	#GOM Video Index - change with GFISHER survey																																						
# Controls for all timevarying parameters				See the Blocks&Time-varying sheet for other controls for all time varying param setups								For more information, see the Time varying parameter controls and Using time-varying parameter sections of the user manual																												
1	#_env/block/dev_adjust_method for all time-vary parms (1=warn relative to base parm bounds; 3=no bound check)																																							
# AUTOGEN																																								
1 1 1 1 1	# autogen: 1st element for biology, 2nd for SR, 3rd for Q, 4th reserved, 5th for selex																																							
# where: 0 = autogen all time-varying parms; 1 = read each time-varying parm line; 2 = read then autogen if parm min==-12345																																								
#_Available timevary codes																																								
#_Block types: 0: P_block=P_base*exp(TVP); 1: P_block=P_base+TVP; 2: P_block=TVP; 3: P_block=P_block(-1) + TVP																																								
#_Block_trends: -1: trend bounded by base parm min-max and parms in transformed units (beware); -2: endtrend and infl_year direct values; -3: end and infl as fraction of base range																																								
#_EnvLinks:  1: P(y)=P_base*exp(TVP*env(y));  2: P(y)=P_base+TVP*env(y);  3: null;  4: P(y)=2.0/(1.0+exp(-TVP1*env(y) - TVP2))																																								
#_DevLinks:  1: P(y)*=exp(dev(y)*dev_se;  2: P(y)+=dev(y)*dev_se;  3: random walk;  4: zero-reverting random walk with rho;  21-24 keep last dev for rest of years																																								
#																																								
# MORTALITY, GROWTH, MATURITY, FECUNDITY*************************************************************************************************																																								
# NATURAL MORTALITY OPTIONS------------------------------------------------------------------------																																								
6	 #_natMort_type: 0=single parameter;  1=N_breakpoints; 2=Lorenzen with  1 age;_3=agespecific_no seasonal interpolation;_4=agespec_withseasinterpolate; 5  = age-specific M linked to age-specific length and maturity (Experimental); 6 = Age Range Lorenzen																																							
3	#_Minimum age of average M range for calculating Lorenzen natural mortality.														15	16	17	18	19	20																				
40	#_Maximum age of average M range for calculating Lorenzen natural mortality.																																							
#Age0	1	2	3	4	5	6	7	8	9	10	11	12	13	14	15	16	17	18	19	20	21	22	23	24	25	26	27	28	29	30	31	32	33	34	35	36	37	38	39	40
#0.690909301510741	0.394	0.288	0.235	0.203	0.182	0.167	0.157	0.148	0.142	0.137	0.133	0.130	0.128	0.126	0.124	0.122	0.121	0.120	0.119	0.119	0.118	0.118	0.117	0.117	0.116	0.116	0.116	0.116	0.116	0.116	0.115	0.115	0.115	0.115	0.115	0.115	0.115	0.115	0.115	0.115
#_no additional input for selected M option; read 1P per morph																																								
# GROWTH OPTIONS-----------------------------------------------------------------------------------																																								
1	# GrowthModel: 1=vonBert with L1&L2; 2=Richards with L1&L2; 3=age_specific_K_incr; 4=age_specific_K_decr; 5=age_specific_K_each; 6=NA; 7=NA; 8=growth cessation																																							
0	#_Age(post-settlement)_for_L1;linear growth below this																																							
999	#_Growth Age for L2 (enter 999 to use as Linf)																																							
-998	#decay for growth above maxage (value should approx initial Z; -999 replicates 3.24; -998 to not allow growth above maxage)																																							
0	#_placeholder for future growth feature																																							
0	#_SD add to LAA (set to 0.1 for SS2 v1.x compatibility)																																							
0	#_CV_Growth_Pattern:  0 CV=f(LAA); 1 CV=F(A); 2 SD=F(LAA); 3 SD=F(A); 4 logSD=F(A)																																							
#MATURITY OPTIONS------------------------------------------------------------------------------------																																								
2	#_maturity_option:  1=length logistic; 2=age logistic; 3=read age-maturity matrix by growth_pattern; 4=read age-fecundity; 5=disabled; 6=read length-maturity																																							
#Age0	1	2	3	4	5	6	7	8	9	10	11	12	13	14	15	16	17	18	19	20																				
#0.01	0.130	0.690	0.971	0.998	1.000	1.000	1.000	1.000	1.000	1.000	1.000	1.000	1.000	1.000	1.000	1.000	1.000	1.000	1.000	1.000																				
2	#_First_Mature_Age			This feature is useful when maturity is size-specific and young fish need to be excluded from mature group. No fish will be considered mature below this age																																				
5	#_fecundity option:(1)eggs=Wt*(a+b*Wt);(2)eggs=a*L^b;(3)eggs=a*Wt^b; (4)eggs=a+b*L; (5)eggs=a+b*W																																							
0	#_hermaphroditism option; 0=none; 1=age-specific fxn																																							
1	#_parameter_offset_approach (1=none, 2=M,G,CV_G as offset from female GP1, 2=like SS2 v1.x)									With option 1, setting a male parameter value to 0.0 and not estimating makes it the same as the  female value																														
#																																								
#		Biological (MG) Parameter Setup: Direct parameter setup for a two sex model.  Males can be estimated as an offset from female parameters if specified with option #2 in the offset approach above (not implemented here).																																						
#																																								
#																																								
#		See the Growth sheet for control file setup for a model with multiple morph groups.																																						
# MG parameter initialization******************** 																																								
# BIOLOGICAL (MG) PARAMETERS-----------------------------------------------------------------------------------------------------																																								
#_LO	HI	INIT	PRIOR	PR_SD	PR_type	PHASE	env-var&link	dev_link	dev_minyr	dev_maxyr	dev_PH	Block	Block_Fxn	Label			Parameter labels are automatically created by SS. You can use different labels in your model, but be cautious, as ss_new version of the control file will include the default SS labels, not your custom ones.																							
# Sex: 1  BioPattern: 1  NatMort																																								
0.1	0.4	0.129	0.203	0.31	0	-99	0	0	0	0	0	0	0	#_NatM_p_1_Fem_GP_1																										
# Sex: 1  BioPattern: 1  Growth																																								
2	40	14.9755	20	10	0	1	0	0	0	0	0	0	0	#_L_at_Amin_Fem_GP_1																										
50	105	85.2927	84.7	10	0	2	0	0	0	0	0	0	0	#_L_at_Amax_Fem_GP_1																										
0.05	0.5	0.160162	0.163	0.8	0	2	0	0	0	0	0	0	0	#_VonBert_K_Fem_GP_1																										
0.1	0.5	0.204353	0.15	0.8	0	3	0	0	0	0	0	0	0	#_CV_young_Fem_GP_1																										
0.005	0.4	0.116099	0.05	0.8	0	3	0	0	0	0	0	0	0	#_CV_old_Fem_GP_1																										
# Sex: 1  BioPattern: 1  WtLen																																								
0	3	6.630E-06	6.630E-06	0.8	0	-99	0	0	0	0	0	0	0	#_Wtlen_1_Fem																										
1	4	3.1601	3.1601	0.8	0	-99	0	0	0	0	0	0	0	#_Wtlen_2_Fem																										
# Sex: 1  BioPattern: 1  Maturity&Fecundity																																								
1	4	3.5	3.5	1.1	0	-99	0	0	0	0	0	0	0	#_Mat50%_Fem																										
-3	-0.05	-2.535	-2.535	0.787	0	-99	0	0	0	0	0	0	0	#_Mat_slope_Fem																										
-3	3	0	0	0.8	0	-99	0	0	0	0	0	0	0	#_Eggs/kg_inter_Fem																										
-3	3	1	1	0.8	0	-99	0	0	0	0	0	0	0	#_Eggs/kg_slope_wt_Fem																										
# Hermaphoditisim				See MG optional parms sheet for example setups for hermaphroditism																																				
# Recruitment distribution				See Rec_dist tab for more information. No parameters needed for Recruitment distribution if recr_dist_method = 4.																																				
# Cohort growth dev base																																								
#_LO	HI	INIT	PRIOR	PR_SD	PR_type	PHASE	env-var&link	dev_link	dev_minyr	dev_maxyr	dev_PH	Block	Block_Fxn	Label																										
0	1	1	0	0	0	-99	0	0	0	0	0	0	0	#_CohortGrowDev		Always should = 1 and not estimated.																								
#  Movement				Movement and aging error are optional setups that are not included here. 																																				
#  Age Error from parameters				See MG optional parms sheet for details on how to set up.																																				
# catch multiplier																	Only would include if catch multiplier field in the data file is set to 1 for a fleet. Have N lines for N fleets with catch mult. Set to 1.																							
#COND   0	2	1.2	1.2	-1	0.2	5	0	0	0	0	0	0	0	# Catch_Multiplier_Fishery1																										
# fraction female, by GP																																								
#_LO	HI	INIT	PRIOR	PR_SD	PR_type	PHASE	env-var&link	dev_link	dev_minyr	dev_maxyr	dev_PH	Block	Block_Fxn	Label																										
0.5	0.5	0.5	0.5	0	0	-99	0	0	0	0	0	0	0	# FracFemale_GP_1																										
#_no timevary MG parameters				In this case, there were no time varying MG parameters.					 See Blocks&Time-varying sheet for options on including time varying MG parameters																															
#_seasonal_effects_on_biology_parms				In this case, there were no seasonal effects.				 See MG optional Pars on how to set up.																																
0	0	0	0	0	0	0	0	0	0	#_femwtlen1,femwtlen2,mat1,mat2,fec1,fec2,Malewtlen1,malewtlen2,L1,K																														
#_	 LO	HI	INIT	PRIOR	PR_SD	PR_type	PHASE																																	
#_Cond	-2	2	0	0	99	0	-2	#_Placeholder when no seasonal MG  parameters																																
#																																								
# SPAWNER-RECRUITMENT SETUP********************************************************************************																																								
3	#_Spawner-Recruitment; Options: 2=Ricker; 3=std_B-H; 4=SCAA; 5=Hockey; 6=B-H_flattop; 7=survival_3Parm; 8=Shepard_3Parm; 9=RickerPower_3Parm															Spawner Recruitment Setup. Can select among alternative spawner-recuitment options.																								
0	# 0/1 to use steepness in initial equ recruitment calculation																																							
0	#  future feature:  0/1 to make realized sigmaR a function of SR curvature															Please see the Spawner-Recruit sheet for information on alternative spawner-recruitment curves available within SS. 																								
#_LO	HI	INIT	PRIOR	PR_SD	PR_type	PHASE	env-var	use_dev	dev_minyr	dev_maxyr	dev_PH	Block	Blk_Fxn	#  parm_name																										
7	11	9	7	10	0	3	0	0	0	0	0	0	0	#_SR_LN(R0)																										
0.41	0.99	0.788672	0.7	0.9	0	3	0	0	0	0	0	0	0	#_SR_BH_steep		The spawner recruit section in the user manual also has more details.																								
0.1	0.8	0.520931	0.6	0.2	0	6	0	0	0	0	0	0	0	#_SR_sigmaR																										
-5	5	0	0	0	0	-99	0	0	0	0	0	0	0	#_SR_regime																										
0	0	0	0	0	0	-99	0	0	0	0	0	0	0	#_SR_autocorr																										
#If any time-varying (i.e., env-var, devs, or blocks) stock recruitment parameters are used, then the short parameter lines go here.											 See Blocks&Time-varying sheet for options on including time varying SR parameters.																													
# RECRUITMENT DEVIATIONS-----------------------------------------------------------------------------------																																								
2	#do_recdev: 0=none; 1=devvector (R=F(SSB)+dev); 2=deviations (R=F(SSB)+dev); 3=deviations (R=R0*dev; dev2=R-f(SSB)); 4=like 3 with sum(dev2) adding penalty																																							
1986	#_first year of the main recr_devs; early devs can preceed this era																																							
2022	#_last year of the main recr_devs; forecast devs start in following year																																							
4	#_recdev phase																																							
1	#_(0/1) to read 13 advanced options. 0 uses default values. (if 0, do not neet to put input for next 13 lines)																																							
1970	#_recdev_early_start (0=none; negative value makes relative to the recdev_start)								Spawner Recruitment Deviation (recdev): The example estimates recruitment devaitions from the SR curve. The advanced recruitment deviation setup below needs to be set up to adjust the bias due to having incomplete information about recruitment deviations, including a ramp in and ramp down period should be selected based on the available data and then adjusted accordingly.  See Methot and Taylor 2011. 																															
6	#_recdev_early_phase																																							
0	#_forecast_recruitment phase (include late recruitment) (0 value rests to maxphase +1)																																							
1	#_lambda for Fcast_recr_like occuring before endyr +1																																							
1966.8   #_last_early_yr_nobias_adj_in_MPD 	#_last_early_yr_nobias_adj_in_MPD																																							
1986.5   #_first_yr_fullbias_adj_in_MPD 	#_first_yr_fullbias_adj_in_MPD																																							
2018.4   #_last_yr_fullbias_adj_in_MPD 	#_last_yr_fullbias_adj_in_MPD																																							
2029.7   #_first_recent_yr_nobias_adj_in_MPD 	#_first_recent_yr_nobias_adj_in_MPD							or	the	SS	user	manual.																												
0.9102  #_max_bias_adj_in_MPD (1.0 to mimic pre-2009 models)	#_max_bias_adj_in_MPD	(1.0	to		mimic	pre-2009	models)																																	
0	#_period of cycles in recruitment (N parms read below)																																							
-4	#min rec_dev																																							
4	#max rec_dev																																							
0	#_read_recdevs																																							
#_end of advanced SR options																																								
# Placeholders for options SR inputs:																																								
#_placeholder for full parameter lines for recuitment cycles						If N recruitment cycle >0, enter N param lines for N periods of recruitment cycle																																		
#_read specified_recr_devs			N lines go here if read_recdevs>0																																					
#_Yr Input_value			Input format for a read recdevs. E.g., 1990 3.0																																					
#																																								
# FISHING MORTALITY INFO--------------------------------------------------------------------------------------										F Setup:  Three options are available for F method; Pope's approximation, continous F, and a hybrid method.  The hybrid method allows F's to be tuning coefficients to match the input catches. For more information, see the  Fishing Mortality Method section of the user manual..																														
0.3	#_F ballpark for tuning early phases																																							
-2001	#_F ballpark year (negative value to disable)																																							
4	#_F method: 1= Pope; 2= Instantanous F; 3= Hybrid Method; 4 = Fleet-specific parameter/hybrid F (recommended)																																							
3	#_max F or harvest rate depending on the F method																																							
	# For Fmethod=4																																							
#Fleet	Parameter Value	Phase		Fleet																																				
1	0.01	99	#	Comm_LL																																				
2	0.05	99	#	Comm_OTH																																				
3	0.3	3	#	Rec_EAST																																				
4	0.3	3	#	Rec_WEST																																				
-9999	1	1	#							See F sheet for details on alternative setups.																														
#_No additional F input need for Fmethod = 1																																								
#_if F method =2 read overal start F value; overall phase; N detailed inputs to read																																								
#COND 0.10 1 0																																								
#_if F method = 3 or 4, N iteration for tuning for F method 3																																								
4	# N iterations for tuning F in hybrid method (recommend 3 to 7)						COND: Line required for hybrid (F=3) option. Do not include for 1 or 2 F methods.																																	
#_initial_F_parms;	count	=	3																																					
#_	LO	HI	INIT	PRIOR	PR_SD	PR_type	PHASE																																	
	0.0001	0.3	0.0777797	0.01	0.5	1	1	#	InitF_flt_1_Comm_LL																															
	0.001	0.3	0.00631963	0.05	0.5	1	1	#	InitF_flt_1_Comm_OTH																															
	0.05	0.6	0.193548	0.1	0.5	1	1	#	InitF_flt_1_Rec_EAST																															
	0.05	0.4	0.164809	0.1	0.5	1	1	#	InitF_flt_1_Rec_WEST																															
#_Q_setup for fleets with CPUE or survey data					See the Catchability section of the user manual for more information.						 See the catchability sheet for other example q setups																													
#_1: fleet number																																								
#_2:  link type: (1=simple q, 1 parm; 2=mirror simple q, 1 mirrored parm; 3=q and power, 2 parm; 4=mirror with offset, 2 parm)																																								
#_3:  extra input for link, i.e. mirror fleet# or dev index number																																								
#_4:  0/1 to select extra sd parameter																																								
#_5:  0/1 for biasadj or not																																								
#_6:  0/1 to float			If float = 1, then analytical solution is used, although the parameter line is still required																																					
#Fleet	link	link info	extra se	bias adj	float	# fleetname																																		
1	1	0	0	1	1	#COM_LL_CPUE						Q Setup. One row needed per survey or fleet. 																												
5	1	0	0	1	1	#RVC_DT																																		
6	1	0	0	1	1	#RVC_KEYS																																		
7	1	0	0	1	1	#RVC_SEFL																																		
8	1	0	0	1	1	#FIM_YOY																																		
9	1	0	0	1	0	#GOM_VID																																		
10	1	0	0	1	1	#SERFS_VID																																		
-9999	0	0	0	0	0																																			
#_Cond	0	#_If q has random component then 0=read one parm for each fleet with random q; 1=read a parm for each year of index																																						
#_Q_parms(if_any)																																								
#_LO	HI	INIT	PRIOR	PR_SD	PR_TYPE	PHASE	env-var	use_dev	dev_minyr	dev_maxyr	dev_PH	Block	Block_Fxn	Parameter label																										
-18	5	-7.73298	-7	1	0	-2	0	0	0	0	0	0	0	#LnQ_base_Com_LL_CPUE																										
-18	5	-7.31477	-8	1	0	-1	0	0	0	0	0	0	0	#LnQ_base_RVC_DT_CPUE																										
-18	5	-7.73824	-8	1	0	-1	0	0	0	0	0	0	0	#LnQ_base_RVC_KEYS_CPUE																										
-18	5	-8.13651	-8	1	0	-1	0	0	0	0	0	0	0	#LnQ_base_RVC_SEFL_CPUE																										
-18	5	-7.77187	-8	1	0	-1	0	0	0	0	0	0	0	#LnQ_base_FIM_YOY_CPUE																										
-15	5	-7.85597	-8	1	0	3	0	0	0	0	0	3	0	#LnQ_base_GOM_VID_CPUE																										
-18	5	-7.92078	-8	1	0	-1	0	0	0	0	0	0	0	#LnQ_base_SERFS_VID_CPUE																										
#_timevary Q parameters			See Blocks&Time-varying sheet for options on including time varying catchability parameters																																					
#_LO	HI	INIT	PRIOR	PR_SD	PR_type	PHASE	#Parm name																																	
-2	2	0.2	-2	1	0	4	# Parm for block pattern 3, block 1 (2016-2019)					One parameter line needed for each of the block in the pattern for each parameter using  blocks																												
-2	2	0.4	-2	1	0	4	# Parm for block pattern 3, block 2 (2020-2022)					One parameter line needed for each of the block in the pattern for each parameter using  blocks																												
#_size_selex_types																																								
#_discard_options:_0=none;_1=define_retention;_2=retention&mortality;_3=all_discarded_dead;_4=define_dome-shaped_retention																																								
#_Pattern	Discard	Male	Special	Label																																				
1	0	0	0	#COM_LL	#1	Selectivity Setup: The current setup shows an age-based selectivity. The user must set both length selectivity and age selectivity for each fishery and survey with parameter inputs below.  A fleet can have both size and age selectivity.  For alternative setups see SizeSelex, AgeSelex, and Discard sheets (links below) or the Selectivity and Discard section of the user manual.																																		
1	2	0	0	#COM_OTH	#2																																			
24	2	0	0	#REC_EAST	#3																																			
24	2	0	0	#REC_WEST	#4																																			
24	0	0	0	#RVC_DT	#5																																			
24	0	0	0	#RVC_KEYS	#6																																			
1	0	0	0	#RVC_SEFL	#7																																			
0	0	0	0	#FIM_YOY	#8																																			
1	0	0	0	#GOM_VID	#9																																			
0	0	0	0	#SERFS	#10																																			
0	0	0	0	#FI_OTHER	#11																																			
#																																								
#_age_selex_types																																								
#_Pattern	Discard	Male	Special	Label																																				
10	0	0	0	#COM_LL	#1																																			
10	0	0	0	#COM_OTH	#2	Go to SizeSelex sheet		Go to AgeSelex sheet		Go to Discard sheet																														
10	0	0	0	#REC_EAST	#3																																			
10	0	0	0	#REC_WEST	#4																																			
10	0	0	0	#RVC_DT	#5																																			
10	0	0	0	#RVC_KEYS	#6																																			
10	0	0	0	#RVC_SEFL	#7																																			
0	0	0	0	#FIM_YOY	#8																																			
10	0	0	0	#GOM_VID	#9																																			
11	0	0	0	#SERFS	#10																																			
0	0	0	0	#FI_OTHER	#11																																			
#_LO	HI	INIT	PRIOR	SD	PR_TYPE	PHASE	env-var	use_dev	dev_minyr	dev_maxyr	dev_stddev	Use_Block	Block_type	# parm_name																										
#Commercial_LL simple logistic																																								
50.0	90.0	63.7254	60.0	1	0	1	0	0	0	0	0	0	0	#size/age at inflection																										
1.0	40.0	15.925	10.0	1	0	2	0	0	0	0	0	0	0	#width for 95% selection; a negative width causes a descending curve.ote that with a large p2 parameter, selectivity may not reach 1.0 at the largest size bin																										
#Commercial_OTHER single logistic																																								
8.0	70.0	38.8218	30.0	1	0	1	0	0	0	0	0	0	0	#size/age at inflection																										
-2.0	66.0	11.0628	3.0	1	0	2	0	0	0	0	0	0	0	#width for 95% selection; a negative width causes a descending curve.ote that with a large p2 parameter, selectivity may not reach 1.0 at the largest size bin																										
#followed immediately by retention parameters for this fleet																																								
0	60	10	36	1	0	-1	0	0	0	0	0	1	1	#_inflection_for_retention				Usually a fixed parameter, but can estimate if discard and retained size comp available																						
0.00001	25	1	2.5	1	0	-3	0	0	0	0	0	1	1	#_slope_for_logistic function																										
-15	15	9	9	1	0	-3	0	0	0	0	0	0	0	#_asymptotic_retention					this	annual	dev	to	track	trip	limit	related	discard													
-1	1	0	0	99	0	-99	0	0	0	0	0	0	0	#_male_offset_on_inflection																										
#followed immediately by discard parameters for this fleet																																								
0.5	1.5	1	1	1	0	-99	0	0	0	0	0	0	0	#_inflection_for_discard_mortality																										
10000	100000000	1000000	1000000	1	0	-99	0	0	0	0	0	0	0	#_slope_for_logistic function																										
-1.5	0	-0.4	-0.4	1	0	-99	0	0	0	0	0	0	0	#_asymptotic_discard M for lg fish				Small fish have discard mortality of 1.0																						
-1	2	0	0	99	0	-99	0	0	0	0	0	0	0	#_male_offset_on_inflection																										
#REC EAST double normal																																								
28.0	45.0	35	35.0	1	0	3	0	0	0	0	0	0	0	#PEAK: beginning size for the plateau (in cm)		value	peak=sp(1)																							
-25.0	3.0	-8	-3.0	1	0	3	0	0	0	0	0	0	0	#TOP: width of plateau, as logistic between PEAK and MAXLEN		logistic	peak2=sp(1)+ (0.99*len_bins(nlength)-sp(1))/(1.+mfexp(-sp(2)))																							
-40.0	20.0	-10	2.0	1	0	3	0	0	0	0	0	0	0	#ASC-WIDTH: parameter value is ln(width)		exp	upselex=mfexp(sp(3))																							
-2.0	10.0	7.81869	5	1	0	3	0	0	0	0	0	0	0	#DESC-WIDTH: parameter value is ln(width)		exp	downselex=mfexp(sp(4))																							
-20	15	-2.81918	-5	1	0	3	0	0	0	0	0	0	0	#INIT: selectivity at first bin, as logistic between 0 and 1.		logistic	init=1./(1.+mfexp(-sp(5)))		selectivity at first bin, as logistic between 0 and 1.																					
-15	5	-3.69493	0	1	0	3	0	0	0	0	0	0	0	#FINAL: selectivity at last bin, as logistic between 0 and 1.		logistic	final=1./(1.+mfexp(-sp(6)))		selectivity at last bin, as logistic between 0 and 1. (for pattern 24) or																					
#followed immediately by retention parameters for this fleet																																								
10	50	37.8504	42	1	0	2	0	0	0	0	0	2	0	#_inflection_for_retention				Usually a fixed parameter, but can estimate if discard and retained size comp available																						
0	30	4.67422	2	1	0	2	0	0	0	0	0	2	0	#_slope_for_logistic function																										
-15	15	7	9	1	0	-3	0	0	0	0	0	0	0	#_asymptotic_retention																										
-1	1	0	0	99	0	-99	0	0	0	0	0	0	0	#_male_offset_on_inflection																										
#followed immediately by discard parameters for this fleet																																								
0.5	1.5	1	1	1	0	-99	0	0	0	0	0	0	0	#_inflection_for_discard_mortality																										
10000	100000000	1000000	1000000	1	0	-99	0	0	0	0	0	0	0	#_slope_for_logistic function																										
-1.5	0	-0.4	-0.4	1	0	-99	0	0	0	0	0	0	0	#_asymptotic_discard M for lg fish				Small fish have discard mortality of 1.0																						
-1	2	0	0	99	0	-99	0	0	0	0	0	0	0	#_male_offset_on_inflection																										
#REC WEST double normal																																								
20.0	42.0	38	37.0	1	0	3	0	0	0	0	0	0	0	#PEAK: beginning size for the plateau (in cm)		value	peak=sp(1)																							
-35.0	3.0	-10	-5.0	1	0	3	0	0	0	0	0	0	0	#TOP: width of plateau, as logistic between PEAK and MAXLEN		logistic	peak2=sp(1)+ (0.99*len_bins(nlength)-sp(1))/(1.+mfexp(-sp(2)))																							
-16.0	18.0	-5	3.0	1	0	3	0	0	0	0	0	0	0	#ASC-WIDTH: parameter value is ln(width)		exp	upselex=mfexp(sp(3))																							
-40.0	20.0	-5.0	-5.0	1	0	3	0	0	0	0	0	0	0	#DESC-WIDTH: parameter value is ln(width)		exp	downselex=mfexp(sp(4))																							
-15	5	-5	-10	1	0	3	0	0	0	0	0	0	0	#INIT: selectivity at first bin, as logistic between 0 and 1.		logistic	init=1./(1.+mfexp(-sp(5)))		selectivity at first bin, as logistic between 0 and 1.																					
-15	10	-1.5	-1	1	0	3	0	0	0	0	0	0	0	#FINAL: selectivity at last bin, as logistic between 0 and 1.		logistic	final=1./(1.+mfexp(-sp(6)))		selectivity at last bin, as logistic between 0 and 1. (for pattern 24) or																					
#REC WEST single logistic																																								
#20	50.0	28.6098	37.0	1	0	2	0	0	0	0	0	0	0	#size/age at inflection		value	peak=sp(1)																							
#0.001	10.0	4.71162	2.5	1	0	3	0	0	0	0	0	0	0	#width for 95% selection; a negative width causes a descending curve.ote that with a large p2 parameter, selectivity may not reach 1.0 at the largest size bin		logistic	peak2=sp(1)+ (0.99*len_bins(nlength)-sp(1))/(1.+mfexp(-sp(2)))																							
#followed immediately by retention parameters for this fleet																																								
15	60	36.3767	40	1	0	2	0	0	0	0	0	2	0	#_inflection_for_retention				Usually a fixed parameter, but can estimate if discard and retained size comp available																						
0.1	20	9.04185	2	1	0	2	0	0	0	0	0	2	0	#_slope_for_logistic function																										
-15	15	9	9	1	0	-3	0	0	0	0	0	0	0	#_asymptotic_retention																										
-1	1	0	0	99	0	-99	0	0	0	0	0	0	0	#_male_offset_on_inflection																										
#followed immediately by discard parameters for this fleet																																								
0.5	1.5	1	1	1	0	-99	0	0	0	0	0	0	0	#_inflection_for_discard_mortality																										
10000	100000000	1000000	1000000	1	0	-99	0	0	0	0	0	0	0	#_slope_for_logistic function																										
-1.5	0	-0.4	-0.4	1	0	-99	0	0	0	0	0	0	0	#_asymptotic_discard M for lg fish				Small fish have discard mortality of 1.0																						
-1	2	0	0	99	0	-99	0	0	0	0	0	0	0	#_male_offset_on_inflection																										
#RVC DRY TORTUGAS - double normal																																								
5.00	94.00	61.3749	40.00	1	0	2	0	0	0	0	0	0	0	#PEAK: beginning size for the plateau (in cm)		value	peak=sp(1)																							
-12.00	25.00	0	-1.00	1	0	3	0	0	0	0	0	0	0	#TOP: width of plateau, as logistic between PEAK and MAXLEN		logistic	peak2=sp(1)+ (0.99*len_bins(nlength)-sp(1))/(1.+mfexp(-sp(2)))																							
-10.00	10.00	5.55053	4.00	1	0	3	0	0	0	0	0	0	0	#ASC-WIDTH: parameter value is ln(width)		exp	upselex=mfexp(sp(3))																							
-20.00	35.00	3.34374	5.00	1	0	3	0	0	0	0	0	0	0	#DESC-WIDTH: parameter value is ln(width)		exp	downselex=mfexp(sp(4))																							
-15.00	5.00	-7	-10.00	1	0	3	0	0	0	0	0	0	0	#INIT: selectivity at first bin, as logistic between 0 and 1.		logistic	init=1./(1.+mfexp(-sp(5)))		selectivity at first bin, as logistic between 0 and 1.																					
-35	20	-0.629933	0	1	0	4	0	0	0	0	0	0	0	#FINAL: selectivity at last bin, as logistic between 0 and 1.		logistic	final=1./(1.+mfexp(-sp(6)))		selectivity at last bin, as logistic between 0 and 1. (for pattern 24) or																					
#RVC DRY TORTUGAS - single logistic																																								
#	16.00	70.00	45.00	40.00	1	0	1	0	0	0	0	0	0	0	#size/age at inflection		value	peak=sp(1)																						
#	0.00	20.00	3.00	3.00	1	0	2	0	0	0	0	0	0	0	#width for 95% selection; a negative width causes a descending curve.ote that with a large p2 parameter, selectivity may not reach 1.0 at the largest size bin		logistic	peak2=sp(1)+ (0.99*len_bins(nlength)-sp(1))/(1.+mfexp(-sp(2)))																						
#RVC FL Keys- double normal																																								
17.00	55.00	42.6842	40.00	1	0	2	0	0	0	0	0	0	0	#PEAK: beginning size for the plateau (in cm)		value	peak=sp(1)																							
-30.00	0.00	-5	-2.00	1	0	2	0	0	0	0	0	0	0	#TOP: width of plateau, as logistic between PEAK and MAXLEN		logistic	peak2=sp(1)+ (0.99*len_bins(nlength)-sp(1))/(1.+mfexp(-sp(2)))																							
-30.00	30.00	-5	5.00	1	0	3	0	0	0	0	0	0	0	#ASC-WIDTH: parameter value is ln(width)		exp	upselex=mfexp(sp(3))																							
-20.00	30.00	11.4364	5.00	1	0	3	0	0	0	0	0	0	0	#DESC-WIDTH: parameter value is ln(width)		exp	downselex=mfexp(sp(4))																							
-15.00	35.00	-5	-10.00	1	0	3	0	0	0	0	0	0	0	#INIT: selectivity at first bin, as logistic between 0 and 1.		logistic	init=1./(1.+mfexp(-sp(5)))		selectivity at first bin, as logistic between 0 and 1.																					
-15	10	-1.91847	-2	1	0	4	0	0	0	0	0	0	0	#FINAL: selectivity at last bin, as logistic between 0 and 1.		logistic	final=1./(1.+mfexp(-sp(6)))		selectivity at last bin, as logistic between 0 and 1. (for pattern 24) or																					
#RVC SE FL - double normal																																								
#	-2.00	50.00	37.3303	30.00	1	0	1	0	0	0	0	0	0	0	#	PEAK	value	peak=sp(1)																						
#	-40.00	5.00	4.0128	-2.00	1	0	2	0	0	0	0	0	0	0	#	TOP	logistic	peak2=sp(1)+ (0.99*len_bins(nlength)-sp(1))/(1.+mfexp(-sp(2)))																						
#	-4.00	10.00	4.4235	4.00	1	0	3	0	0	0	0	0	0	0	#	WIDTH	exp	upselex=mfexp(sp(3))																						
#	0.50	10.00	4.48781	4.00	1	0	3	0	0	0	0	0	0	0	#	WIDTH	exp	downselex=mfexp(sp(4))																						
#	-15.00	0.00	-4.57151	-3.00	1	0	3	0	0	0	0	0	0	0	#	INIT	logistic	init=1./(1.+mfexp(-sp(5)))		selectivity at first bin, as logistic between 0 and 1.																				
#	-25	5	-3.73832	-5	1	0	4	0	0	0	0	0	0	0	#	FINAL	logistic	final=1./(1.+mfexp(-sp(6)))		selectivity at last bin, as logistic between 0 and 1. (for pattern 24) or																				
#RVC SE FL - simple logistic																																								
15.0	70.0	20	50.0	1	0	1	0	0	0	0	0	0	0	#size/age at inflection																										
-25.0	5.0	-10	10.0	1	0	2	0	0	0	0	0	0	0	#width for 95% selection; a negative width causes a descending curve.ote that with a large p2 parameter, selectivity may not reach 1.0 at the largest size bin																										
#GOM VID simple logistic																																								
0.0	95.0	51.2025	50.0	1	0	4	0	0	0	0	0	0	0	#size/age at inflection																										
-2.0	60.0	23.1272	10.0	1	0	4	0	0	0	0	0	0	0	#width for 95% selection; a negative width causes a descending curve.ote that with a large p2 parameter, selectivity may not reach 1.0 at the largest size bin																										
#FIM YOY Pattern #11; Selectivity = 1.0 for a specified age range																																								
#LO	HI	INIT	PRIOR	SD	PR_type	PHASE	env-var&link	dev_link	dev_minyr	dev_maxyr	dev_PH	Block	Block_Fxn	#	Parameter Label																									
#1	1	1	1	99	0	-3	0	0	0	0	0	0	0	#	minage@sel=1_fleet1																									
#1	1	1	1	99	0	-3	0	0	0	0	0	0	0	#	maxage@sel=1_fleet1																									
#SERFS Pattern #11; Selectivity = 1.0 for a specified age range																																								
#LO	HI	INIT	PRIOR	SD	PR_type	PHASE	env-var&link	dev_link	dev_minyr	dev_maxyr	dev_PH	Block	Block_Fxn	#	Parameter Label																									
3	3	3	3	99	0	-3	0	0	0	0	0	0	0	#	minage@sel=1_fleet1																									
40	40	40	40	99	0	-3	0	0	0	0	0	0	0	#	maxage@sel=1_fleet1																									
#FI OTHER Pattern #11; Selectivity = 1.0 for a specified age range																																								
#LO	HI	INIT	PRIOR	SD	PR_type	PHASE	env-var&link	dev_link	dev_minyr	dev_maxyr	dev_PH	Block	Block_Fxn	#	Parameter Label																									
#1	1	1	1	99	0	-3	0	0	0	0	0	0	0	#	minage@sel=1_fleet1																									
#38	38	38	38	99	0	-3	0	0	0	0	0	0	0	#	maxage@sel=1_fleet1																									
#_timevarying parameters			See Blocks&Time-varying sheet for options on including time varying selectivity parameters																																					
#LO	HI	INIT	PRIOR	PR_SD	PR_type	PHASE	#Parm name																																	
10	45	28.5325	0	1	0	3	#_inflection_for_retention			#COM OTHER 1993-2017																														
25	50	36.5	0	1	0	3	#_inflection_for_retention			#COM OTHER 2018-2022																														
-5	15	5.50476	0	1	0	3	#_slope_for_logistic function			#COM OTHER 1993-2017																														
-5	6	-0.963226	0	1	0	3	#_slope_for_logistic function			#COM OTHER 2018-2022																														
-1	4	0.1	0	1	0	3	#_inflection_for_retention			#REC EAST 1995 - 2017																														
-2	5	0.2	0	1	0	3	#_inflection_for_retention			#REC EAST 2018 - 2023																														
-4	3	-0.5	0	1	0	3	#_slope_for_logistic function			#REC EAST 1995 - 2017																														
-3	2	-0.5	0	1	0	3	#_slope_for_logistic function			#REC EAST 2018 - 2023																														
-1	1	0.1	0	1	0	3	#_inflection_for_retention			#REC WEST 1995 - 2017																														
-1	1	0.2	0	1	0	3	#_inflection_for_retention			#REC WEST 2018 - 2023																														
-2.5	2	-0.5	0	1	0	3	#_slope_for_logistic function			#REC WEST 1995 - 2017																														
-3	2	-0.5	0	1	0	3	#_slope_for_logistic function			#REC WEST 2018 - 2023																														
#																																								
#																																								
0	#  use 2D_AR1 selectivity(0/1)			Note line not expected for exes before 3.30.03.02					See 2D_AR1 sheet for additional details about setup when using 2D_AR1																															
#_Tag loss and Tag reporting parameters go next																																								
0	#_TG_custom; 0=no read, 1=read if tags exist				For details on how tag-recapture data can be used within SS, see the Tag-Recapture Data section in the User Manual																																			
#_Cond	-6	6	1	1	2	0.01	-4	0	0	0	0	0	0	0	#_placeholder if no parameters																									
# no timevarying parameters					Note that time-varying is not yet implemented for Tag Recapture parameters as of 3.30.13 																																			
# Input variance adjustments factors: 					Variance Adjustments: The user can weight data (up or down) by fleet/survey or specify additional variance to be added. 																																			
 #_1=add_to_survey_CV																																								
 #_2=add_to_discard_stddev					See Var.Adj.&Lamdas tab for setups.																																			
 #_3=add_to_bodywt_CV																																								
 #_4=mult_by_lencomp_N																																								
 #_5=mult_by_agecomp_N																																								
 #_6=mult_by_size-at-age_N																																								
 #_7=mult_by_generalized_sizecomp																																								
#	#Factor	Fleet	New_Var_adj	hash	Old_Var_adj	hash	Old_Var_adj	New_Francis	New_MI	Francis_mult	Francis_lo	Francis_hi	MI_mult	Type	Name	Note																								
	4	1	0.531024	#	0.564817	0.476708	1.409682	0.953415	0.650641	1.633258	2.819363	len	COM_LL																											
	4	2	0.5	#	0.5																																			
	4	3	0.5	#	0.5																																			
	4	4	0.5	#	0.5																																			
#	42	2		#		0.142397	0.169225	0.284794	0.206109	0.480069	0.33845	len	COM_OTHER																											
#	42	3		#		0.268766	0.118163	0.537532	0.359471	1.134621	0.236325	len	REC_E																											
#	42	4		#		0.297444	0.170968	0.594888	0.398085	1.100464	0.341937	len	REC_W																											
#	41	2	0.5	#	0.5	0.142397	0.169225	0.284794	0.206109	0.480069	0.33845	len	COM_OTHER																											
#	41	3		#		0.268766	0.118163	0.537532	0.359471	1.134621	0.236325	len	REC_E																											
#	41	4		#		0.297444	0.170968	0.594888	0.398085	1.100464	0.341937	len	REC_W																											
	4	9	0.363569	#	0.370822	NA	0.363569	NA	NA	NA	0.980442	len	GOM_VID	No	Francis	weight--using	MI	value																						
	5	1	0.179678	#	0.147371	0.179678	0.410474	1.21922	0.830563	2.366147	2.785309	age	COM_LL																											
	5	2	0.094567	#	0.074389	0.094567	0.000708	1.271252	0.908969	2.14297	0.009515	age	COM_OTHER																											
	5	3	0.108131	#	0.106274	0.108131	0.089156	1.017472	0.659329	2.043212	0.838925	age	REC_E																											
	5	4	0.106845	#	0.09765	0.106845	0.21386	1.094163	0.796752	1.981058	2.190062	age	REC_W																											
	5	11	0.030405	#	0.029679	0.030405	0.000001	1.024448	0.714983	3.452924	0.000048	age	FI_AGE																											
	7	5	0.087615015	#	0.081539526	0.161412	0.706669	0.161412	0.0948	0.600259	0.706669	size	RVC_DT																											
	7	6	0.09279566	#	0.09987616	0.185943	0.68735	0.185943	0.128419	0.366898	0.68735	size	RVC_KEYS																											
	7	7	0.064327379	#	0.053717469	0.176434	0.573674	0.176434	0.125414	0.868128	0.573674	size	RVC_SEFL																											
-9999	1	0	# terminator																																					
#																																								
1	#_maxlambdaphase																																							
1	#_sd_offset; must be 1 if any growthCV, sigmaR, or survey extraSD is an estimated parameter																																							
#																																								
#_Like_comp codes: 1=survey, 2=discard, 3=mnwt, 4=length, 5=age, 6=Size Frequency, 7= Size-at-Age, 8=Catch,																																								
# 9=init equilibrium catch, 																																								
# 10=recrdev; 11=parm_prior; 12=parm_dev; 13=CrashPen; 14=Morphcomp; 15=Tag-comp; 16=Tag-negbin; 17=F_ballpark; 18=initEQregime																																								
#	Like_Comp	fleet/survey	phase	value	sizefreq_method																																			
	2	2	1	0.01	1	#																																		
	9	1	1	0	1	#	Additional stddev reporting: 			See Add. SD Reporting tab for setup.																														
	9	2	1	0	1	#	Lambdas																																	
	9	3	1	0	1	#																																		
	9	4	1	0	1	#																																		
-9999	1	1	1	1		#	See Var.Adj.&Lamdas tab for setups.																																	
1	# (0/1) read specs for more stddev reporting:  0 = skip, 1 = read specs for reporting stdev for selectivity, size, and numbers, 2 = add options for M,Dyn. Bzero, SmryBio																																							
 1 1 -1 5 # Selectivity: (1) 0 to skip or fleet, (2) 1=len/2=age/3=combined, (3) year, (4) N selex bins; NOTE: combined reports in age bins																																								
 1 5 # Growth: (1) 0 to skip or growth pattern, (2) growth ages; NOTE: does each sex																																								
 1 -1 5 # Numbers-at-age: (1) 0 or area(-1 for all), (2) year, (3) N ages;  NOTE: sums across morphs																																								
1 2 5 10 15 # vector with selex std bins (-1 in first bin to self-generate)																																								
 1 2 14 26 40 # vector with growth std ages picks (-1 in first bin to self-generate)																																								
 1 2 14 26 40 # vector with NatAge std ages (-1 in first bin to self-generate)																																								
999	# end of control file																																							